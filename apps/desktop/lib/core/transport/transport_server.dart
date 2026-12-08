import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'client_event.dart';
import 'transport_config.dart';
import 'transport_state.dart';

class DevLensTransportServer {
  DevLensTransportServer({required TransportConfig config, required Logger log})
      : _config = config,
        _log = log;

  final TransportConfig _config;
  final Logger _log;
  final _uuid = const Uuid();

  HttpServer? _httpServer;
  final _clients = <String, WebSocketChannel>{};

  final _stateController = StreamController<TransportState>.broadcast();
  final _eventController = StreamController<ClientEvent>.broadcast();

  TransportState _currentState = const TransportStopped();

  TransportConfig get config => _config;
  Stream<TransportState> get stateStream => _stateController.stream;
  Stream<ClientEvent> get clientEvents => _eventController.stream;
  TransportState get currentState => _currentState;
  int get connectedClientCount => _clients.length;

  void _setState(TransportState state) {
    _currentState = state;
    _stateController.add(state);
  }

  Future<void> start() async {
    if (_currentState is! TransportStopped) {
      _log.warning('Start called on non-stopped server — ignoring');
      return;
    }

    _setState(const TransportStarting());
    _log.info(
        'Transport server starting on ${_config.bindAddress}:${_config.port}');

    try {
      final handler = webSocketHandler(
        (WebSocketChannel ws, String? protocol) {
          final clientId = _uuid.v4();
          _clients[clientId] = ws;
          _log.info('Client connected: $clientId');
          _eventController.add(
              ClientConnected(clientId: clientId, connectedAt: DateTime.now()));

          ws.stream.listen(
            (data) {
              if (data is String) {
                _handleMessage(clientId, data);
              }
            },
            onDone: () {
              _clients.remove(clientId);
              _log.info('Client disconnected: $clientId');
              _eventController.add(ClientDisconnected(clientId: clientId));
            },
            onError: (Object err) {
              _clients.remove(clientId);
              _log.warning('Client error $clientId: $err');
              _eventController
                  .add(ClientError(clientId: clientId, error: err.toString()));
            },
            cancelOnError: true,
          );
        },
      );

      if (_config.enableTls) {
        _config.validate();
        final secCtx = SecurityContext()
          ..useCertificateChain(_config.certificatePemPath!)
          ..usePrivateKey(_config.privateKeyPemPath!);
        _httpServer = await shelf_io.serve(
          handler,
          InternetAddress(_config.bindAddress),
          _config.port,
          securityContext: secCtx,
        );
      } else {
        // Loopback-only dev mode — ALWAYS bind to loopback when TLS disabled.
        // LAN binding without TLS is rejected by TransportConfig.validate().
        _httpServer = await shelf_io.serve(
          handler,
          InternetAddress.loopbackIPv4,
          _config.port,
        );
      }

      final addr = '${_config.bindAddress}:${_config.port}';
      _log.info('Transport server listening on $addr');
      _setState(
          TransportListening(address: _config.bindAddress, port: _config.port));
    } catch (e) {
      _log.severe('Transport server failed to start: $e');
      _setState(TransportError(message: e.toString()));
    }
  }

  Future<void> stop() async {
    _log.info('Transport server stopping');
    await _httpServer?.close(force: true);
    _httpServer = null;
    _clients.clear();
    _setState(const TransportStopped());
    _log.info('Transport server stopped');
  }

  Future<void> sendTo(String clientId, MessageEnvelope message) async {
    final client = _clients[clientId];
    if (client == null) {
      _log.warning('sendTo: client $clientId not found');
      return;
    }
    client.sink.add(message.toRaw());
  }

  void _handleMessage(String clientId, String rawMessage) {
    if (rawMessage.length > _config.maxPayloadBytes) {
      _log.warning('Message from $clientId exceeds size limit — dropping');
      _eventController
          .add(ClientError(clientId: clientId, error: 'Payload too large'));
      return;
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(rawMessage) as Map<String, dynamic>;
    } catch (e) {
      _log.warning('Malformed JSON from $clientId — dropping');
      _eventController
          .add(ClientError(clientId: clientId, error: 'Malformed JSON'));
      return;
    }

    // EventEnvelope has "module"; MessageEnvelope has "type"
    if (json.containsKey('module')) {
      try {
        final eventEnvelope = EventEnvelope.fromJson(json);
        _eventController.add(ClientEventEnvelopeReceived(
          clientId: clientId,
          eventEnvelope: eventEnvelope,
        ));
      } catch (e) {
        _log.warning('Malformed EventEnvelope from $clientId: $e');
      }
      return;
    }

    MessageEnvelope envelope;
    try {
      envelope = MessageEnvelope(
        type: json['type'] as String? ?? '',
        payload: (json['payload'] as Map<String, dynamic>?) ?? {},
      );
    } catch (e) {
      _log.warning('Malformed MessageEnvelope from $clientId — dropping');
      _eventController
          .add(ClientError(clientId: clientId, error: 'Malformed JSON'));
      return;
    }

    _eventController
        .add(ClientMessageReceived(clientId: clientId, envelope: envelope));
  }

  Future<void> dispose() async {
    await stop();
    await _stateController.close();
    await _eventController.close();
  }
}
