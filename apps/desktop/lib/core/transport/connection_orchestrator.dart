import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import '../custom/custom_event_processor.dart';
import '../database/database_event_processor.dart';
import '../device/device_event_processor.dart';
import '../log_inspector/log_event_processor.dart';
import '../network/network_event_processor.dart';
import '../performance/performance_event_processor.dart';
import '../pairing/pairing_service.dart';
import '../session/debug_session.dart';
import '../session/session_manager.dart';
import 'client_event.dart';
import 'connected_client.dart';
import 'transport_server.dart';

class ConnectionOrchestrator {
  ConnectionOrchestrator({
    required DevLensTransportServer server,
    required PairingService pairingService,
    required SessionManager sessionManager,
    required NetworkEventProcessor networkEventProcessor,
    required LogEventProcessor logEventProcessor,
    required PerformanceEventProcessor performanceEventProcessor,
    required DeviceEventProcessor deviceEventProcessor,
    required DatabaseEventProcessor databaseEventProcessor,
    required CustomEventProcessor customEventProcessor,
    required Logger log,
  })  : _server = server,
        _pairingService = pairingService,
        _sessionManager = sessionManager,
        _networkEventProcessor = networkEventProcessor,
        _logEventProcessor = logEventProcessor,
        _performanceEventProcessor = performanceEventProcessor,
        _deviceEventProcessor = deviceEventProcessor,
        _databaseEventProcessor = databaseEventProcessor,
        _customEventProcessor = customEventProcessor,
        _log = log,
        _desktopInstanceId = const Uuid().v4();

  final DevLensTransportServer _server;
  final PairingService _pairingService;
  final SessionManager _sessionManager;
  final NetworkEventProcessor _networkEventProcessor;
  final LogEventProcessor _logEventProcessor;
  final PerformanceEventProcessor _performanceEventProcessor;
  final DeviceEventProcessor _deviceEventProcessor;
  final DatabaseEventProcessor _databaseEventProcessor;
  final CustomEventProcessor _customEventProcessor;
  final Logger _log;
  final String _desktopInstanceId;

  final _clients = <String, ConnectedClient>{};
  final _clientsController =
      StreamController<List<ConnectedClient>>.broadcast();

  StreamSubscription<ClientEvent>? _eventSubscription;

  List<ConnectedClient> get connectedClients =>
      List.unmodifiable(_clients.values);
  Stream<List<ConnectedClient>> get clientsStream => _clientsController.stream;

  void start() {
    _eventSubscription = _server.clientEvents.listen(_handleClientEvent);
    _log.info('ConnectionOrchestrator started');
  }

  void stop() {
    _eventSubscription?.cancel();
    _eventSubscription = null;
    _clients.clear();
    _log.info('ConnectionOrchestrator stopped');
  }

  Future<void> _handleClientEvent(ClientEvent event) async {
    switch (event) {
      case ClientConnected(:final clientId, :final connectedAt):
        _clients[clientId] = ConnectedClient(
          clientId: clientId,
          connectedAt: connectedAt,
        );
        _notifyClients();

      case ClientDisconnected(:final clientId):
        _clients.remove(clientId);
        _notifyClients();
        await _sessionManager.handleClientDisconnect(clientId);

      case ClientMessageReceived(:final clientId, :final envelope):
        await _handleMessage(clientId, envelope);

      case ClientError(:final clientId, :final error):
        _log.warning('Client error $clientId: $error');
        _clients.remove(clientId);
        _notifyClients();

      case ClientEventEnvelopeReceived(:final clientId, :final eventEnvelope):
        final client = _clients[clientId];
        if (client == null ||
            client.pairingState != ClientPairingState.paired) {
          _log.warning(
              'EventEnvelope from unpaired client $clientId — ignoring');
          return;
        }
        await _routeEventEnvelope(eventEnvelope);
    }
  }

  Future<void> _routeEventEnvelope(EventEnvelope envelope) async {
    if (envelope.module == EventModule.network) {
      await _networkEventProcessor.process(envelope);
    } else if (envelope.module == EventModule.logs) {
      await _logEventProcessor.process(envelope);
    } else if (envelope.module == EventModule.performance) {
      await _performanceEventProcessor.process(envelope);
    } else if (envelope.module == EventModule.device) {
      await _deviceEventProcessor.process(envelope);
    } else if (envelope.module == EventModule.database) {
      await _databaseEventProcessor.process(envelope);
    } else if (envelope.module == EventModule.custom) {
      await _customEventProcessor.process(envelope);
    }
  }

  Future<void> _handleMessage(String clientId, MessageEnvelope envelope) async {
    switch (envelope.type) {
      case MessageType.sessionHello:
        await _handleSessionHello(clientId, envelope);
      case MessageType.heartbeatPing:
        await _handleHeartbeat(clientId);
      case MessageType.sessionBye:
        final sessionId = _clients[clientId]?.sessionId;
        if (sessionId != null) {
          await _sessionManager.terminateSession(sessionId,
              reason: 'session_bye');
        }
      default:
        final client = _clients[clientId];
        if (client == null ||
            client.pairingState != ClientPairingState.paired) {
          _log.warning(
              'Received ${envelope.type} before handshake from $clientId — ignoring');
        }
    }
  }

  Future<void> _handleSessionHello(
      String clientId, MessageEnvelope envelope) async {
    SessionHello hello;
    try {
      hello = SessionHello.fromJson(envelope.payload);
    } catch (e) {
      _log.warning('Malformed session.hello from $clientId');
      await _rejectClient(
          clientId, SessionErrorCodes.internalError, 'Malformed hello');
      return;
    }

    final validationErrors = hello.validate();
    if (validationErrors.isNotEmpty) {
      await _rejectClient(clientId, SessionErrorCodes.internalError,
          'Validation failed: ${validationErrors.first}');
      return;
    }

    final errorCode = _pairingService.validatePairing(hello);
    if (errorCode != null) {
      await _rejectClient(clientId, errorCode, 'Pairing rejected');
      return;
    }

    _pairingService.consumeToken();
    _pairingService.markPaired();

    DebugSession session;
    try {
      session =
          await _sessionManager.createSession(hello: hello, clientId: clientId);
    } catch (e) {
      _log.severe('Failed to create session for $clientId: $e');
      await _rejectClient(
          clientId, SessionErrorCodes.internalError, 'Session creation failed');
      return;
    }

    _clients[clientId] = _clients[clientId]!.copyWith(
      deviceId: hello.deviceId,
      sessionId: session.sessionId,
      pairingState: ClientPairingState.paired,
    );
    _notifyClients();

    final ack = SessionAck(
      result: SessionAckResult.accepted,
      sessionId: session.sessionId,
      desktopInstanceId: _desktopInstanceId,
      negotiatedProtocolVersion: ProtocolVersion.currentString,
      acceptedCapabilities: hello.capabilities,
      serverTimestamp: DateTime.now(),
    );

    await _server.sendTo(
      clientId,
      MessageEnvelope(type: MessageType.sessionAck, payload: ack.toJson()),
    );
    _log.info('Handshake complete for session ${session.sessionId}');
  }

  Future<void> _handleHeartbeat(String clientId) async {
    final pong = HeartbeatPong(timestamp: DateTime.now());
    await _server.sendTo(
      clientId,
      MessageEnvelope(type: MessageType.heartbeatPong, payload: pong.toJson()),
    );
  }

  Future<void> _rejectClient(
      String clientId, String errorCode, String message) async {
    _log.warning('Rejecting client $clientId: $errorCode');
    final ack = SessionAck(
      result: SessionAckResult.rejected,
      desktopInstanceId: _desktopInstanceId,
      negotiatedProtocolVersion: ProtocolVersion.currentString,
      serverTimestamp: DateTime.now(),
      errorCode: errorCode,
      errorMessage: message,
    );
    await _server.sendTo(
      clientId,
      MessageEnvelope(type: MessageType.sessionAck, payload: ack.toJson()),
    );
    _clients[clientId] = _clients[clientId]!.copyWith(
      pairingState: ClientPairingState.rejected,
    );
    _notifyClients();
  }

  void _notifyClients() {
    _clientsController.add(connectedClients);
  }

  void dispose() {
    stop();
    _clientsController.close();
  }
}
