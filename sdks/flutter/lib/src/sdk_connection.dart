import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'devlens_config.dart';
import 'devlens_exceptions.dart';
import 'network/event_sink.dart';

enum SdkConnectionState { disconnected, connecting, handshaking, connected, reconnecting, error }

class SdkConnection implements NetworkEventSink, EventTransport {
  SdkConnection({
    required DevLensConfig config,
    required String deviceId,
    required String appId,
    required String sessionId,
    required Logger log,
  })  : _config = config,
        _deviceId = deviceId,
        _appId = appId,
        _sessionId = sessionId,
        _log = log;

  final DevLensConfig _config;
  final String _deviceId;
  final String _appId;
  final String _sessionId;
  final Logger _log;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _intentionalDisconnect = false;
  String? _currentSessionId;

  final _stateController = StreamController<SdkConnectionState>.broadcast();
  SdkConnectionState _currentState = SdkConnectionState.disconnected;

  SdkConnectionState get currentState => _currentState;
  Stream<SdkConnectionState> get stateStream => _stateController.stream;
  String? get sessionId => _currentSessionId;
  String get deviceId => _deviceId;

  Future<void> connect() async {
    if (_currentState != SdkConnectionState.disconnected &&
        _currentState != SdkConnectionState.error) {
      return;
    }
    _intentionalDisconnect = false;
    _reconnectAttempt = 0;
    await _connect();
  }

  Future<void> disconnect() async {
    _intentionalDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    _currentSessionId = null;
    _setState(SdkConnectionState.disconnected);
    _log.info('Disconnected intentionally');
  }

  Future<void> _connect() async {
    _setState(SdkConnectionState.connecting);
    _log.info('Connecting to ${_config.wsUri}');

    try {
      _channel = await _openWebSocket();
      await _channel!.ready;
    } catch (e) {
      _log.warning('WebSocket connect failed: $e');
      _setState(SdkConnectionState.error);
      await _scheduleReconnect();
      return;
    }

    _subscription = _channel!.stream.listen(
      _handleIncoming,
      onDone: () {
        _log.info('WebSocket closed');
        _channel = null;
        if (!_intentionalDisconnect) {
          _setState(SdkConnectionState.reconnecting);
          _scheduleReconnect();
        } else {
          _setState(SdkConnectionState.disconnected);
        }
      },
      onError: (Object err) {
        _log.warning('WebSocket error: $err');
        _setState(SdkConnectionState.error);
        if (!_intentionalDisconnect) _scheduleReconnect();
      },
      cancelOnError: true,
    );

    await _performHandshake();
  }

  Future<void> _performHandshake() async {
    _setState(SdkConnectionState.handshaking);
    _log.info('Sending session.hello');

    final hello = SessionHello(
      protocolVersion: ProtocolVersion.currentString,
      sdkVersion: '0.1.0',
      deviceId: _deviceId,
      appId: _appId,
      appName: _config.appName,
      appVersion: _config.appVersion,
      platform: 'flutter',
      osVersion: _platformOsVersion(),
      deviceModel: _platformDeviceModel(),
      sessionRequestId: _sessionId,
      pairingToken: _config.pairingToken,
      capabilities: const ['network', 'logs'],
    );

    _send(MessageEnvelope(type: MessageType.sessionHello, payload: hello.toJson()));
  }

  void _handleIncoming(dynamic data) {
    if (data is! String) return;
    MessageEnvelope envelope;
    try {
      envelope = MessageEnvelope.fromRaw(data);
    } catch (e) {
      _log.warning('Malformed message from server: $e');
      return;
    }

    switch (envelope.type) {
      case MessageType.sessionAck:
        _handleSessionAck(envelope);
      case MessageType.heartbeatPing:
        _send(MessageEnvelope(
            type: MessageType.heartbeatPong,
            payload: HeartbeatPong(timestamp: DateTime.now()).toJson()));
    }
  }

  void _handleSessionAck(MessageEnvelope envelope) {
    final ack = SessionAck.fromJson(envelope.payload);
    if (ack.result == SessionAckResult.accepted) {
      _currentSessionId = ack.sessionId;
      _reconnectAttempt = 0;
      _setState(SdkConnectionState.connected);
      _log.info('Handshake accepted — session ${ack.sessionId}');
    } else {
      _log.warning('Handshake rejected: ${ack.errorCode} ${ack.errorMessage}');
      _setState(SdkConnectionState.error);
      // Don't reconnect on auth rejection — it will keep failing
      if (ack.errorCode == SessionErrorCodes.invalidPairingToken ||
          ack.errorCode == SessionErrorCodes.expiredPairingToken ||
          ack.errorCode == SessionErrorCodes.pairingNotEnabled) {
        _intentionalDisconnect = true;
        throw DevLensConnectionException('Pairing rejected: ${ack.errorCode}');
      }
    }
  }

  Future<void> _scheduleReconnect() async {
    if (_intentionalDisconnect) return;
    if (_config.maxReconnectAttempts > 0 && _reconnectAttempt >= _config.maxReconnectAttempts) {
      _log.warning('Max reconnect attempts reached — giving up');
      _setState(SdkConnectionState.error);
      return;
    }

    final base = _config.initialReconnectDelayMs * pow(2, _reconnectAttempt).toInt();
    final capped = base.clamp(0, _config.maxReconnectDelayMs);
    final jitter = Random().nextInt(500);
    final delay = capped + jitter;

    _reconnectAttempt++;
    _log.info('Reconnecting in ${delay}ms (attempt $_reconnectAttempt)');

    _reconnectTimer = Timer(Duration(milliseconds: delay), () async {
      if (!_intentionalDisconnect) await _connect();
    });
  }

  void _send(MessageEnvelope envelope) {
    _channel?.sink.add(envelope.toRaw());
  }

  // NetworkEventSink implementation — sends an EventEnvelope over WebSocket
  @override
  void sendEvent(EventEnvelope envelope) {
    if (_channel == null || _currentState != SdkConnectionState.connected) {
      return;
    }
    _channel!.sink.add(jsonEncode(envelope.toJson()));
  }

  @override
  bool get isConnected => _currentState == SdkConnectionState.connected;

  void _setState(SdkConnectionState state) {
    _currentState = state;
    if (!_stateController.isClosed) _stateController.add(state);
  }

  static String _platformOsVersion() {
    try {
      return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
    } catch (_) {
      return 'unknown';
    }
  }

  Future<WebSocketChannel> _openWebSocket() async {
    if (_config.requiresTls) {
      final trustedFp = _config.trustedCertificateFingerprint!;
      final httpClient = HttpClient()
        ..badCertificateCallback = (X509Certificate cert, String host, int port) {
          // Explicit pinned trust — only accept when SHA-256 fingerprint matches.
          // This is NOT a global bypass; fingerprint must match the trusted value.
          final actualFp = _computeFingerprint(cert.der);
          return _constantTimeCompare(
            actualFp.toUpperCase().replaceAll(':', ''),
            trustedFp.toUpperCase().replaceAll(':', ''),
          );
        };
      return IOWebSocketChannel.connect(
        Uri.parse(_config.wsUri),
        customClient: httpClient,
      );
    }
    return WebSocketChannel.connect(Uri.parse(_config.wsUri));
  }

  static String _computeFingerprint(List<int> der) {
    final digest = sha256.convert(der);
    return digest.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join(':')
        .toUpperCase();
  }

  static bool _constantTimeCompare(String a, String b) {
    if (a.length != b.length) return false;
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }

  static String _platformDeviceModel() {
    try {
      return Platform.localHostname;
    } catch (_) {
      return 'unknown';
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
  }
}
