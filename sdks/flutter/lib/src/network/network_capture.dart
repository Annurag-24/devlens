import 'dart:collection';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import 'event_sink.dart';
import 'network_capture_config.dart';
import 'network_event_builder.dart';

class NetworkCapture {
  NetworkCapture._({
    required NetworkCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
    required String platform,
    required String appVersion,
  })  : _config = config,
        _sink = sink,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _sdkVersion = sdkVersion,
        _platform = platform,
        _appVersion = appVersion,
        _log = Logger('NetworkCapture');

  static NetworkCapture? _instance;
  static const int _maxQueueSize = 500;
  static const _uuid = Uuid();

  final NetworkCaptureConfig _config;
  final NetworkEventSink _sink;
  final String _sessionId;
  final String _deviceId;
  final Logger _log;
  final Queue<EventEnvelope> _queue = Queue();
  final String _sdkVersion;
  final String _platform;
  final String _appVersion;

  static void initialize({
    required NetworkCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
    required String platform,
    required String appVersion,
  }) {
    _instance = NetworkCapture._(
      config: config,
      sink: sink,
      sessionId: sessionId,
      deviceId: deviceId,
      sdkVersion: sdkVersion,
      platform: platform,
      appVersion: appVersion,
    );
  }

  static void dispose() {
    _instance = null;
  }

  static NetworkCapture? get instance => _instance;

  NetworkEventBuilder builderFor(String captureAdapter) {
    return NetworkEventBuilder(
      config: _config,
      sdkVersion: _sdkVersion,
      platform: _platform,
      appVersion: _appVersion,
      captureAdapter: captureAdapter,
    );
  }

  void captureRequest(NetworkRequestEvent event) {
    if (!_config.enabled) return;
    _enqueue(_wrapRequest(event));
  }

  void captureResponse(NetworkResponseEvent event) {
    if (!_config.enabled) return;
    _enqueue(_wrapResponse(event));
  }

  void captureFailure(NetworkFailureEvent event) {
    if (!_config.enabled) return;
    _enqueue(_wrapFailure(event));
  }

  void _enqueue(EventEnvelope envelope) {
    if (_sink.isConnected) {
      _drainQueue();
      _sink.sendEvent(envelope);
      return;
    }
    if (_queue.length >= _maxQueueSize) {
      _queue.removeFirst();
      _log.fine('Network event queue full — dropped oldest event');
    }
    _queue.add(envelope);
  }

  void _drainQueue() {
    while (_queue.isNotEmpty && _sink.isConnected) {
      _sink.sendEvent(_queue.removeFirst());
    }
  }

  EventEnvelope _wrapRequest(NetworkRequestEvent event) {
    return EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      module: EventModule.network,
      eventType: NetworkEventType.requestStarted,
      timestamp: event.requestTimestamp,
      payload: event.toJson(),
    );
  }

  EventEnvelope _wrapResponse(NetworkResponseEvent event) {
    return EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      correlationId: event.requestId,
      module: EventModule.network,
      eventType: NetworkEventType.responseReceived,
      timestamp: event.responseTimestamp,
      payload: event.toJson(),
    );
  }

  EventEnvelope _wrapFailure(NetworkFailureEvent event) {
    return EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      correlationId: event.requestId,
      module: EventModule.network,
      eventType: NetworkEventType.requestFailed,
      timestamp: event.failureTimestamp,
      payload: event.toJson(),
    );
  }
}
