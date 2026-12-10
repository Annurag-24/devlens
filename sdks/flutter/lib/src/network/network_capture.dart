import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import 'network_capture_config.dart';
import 'network_event_builder.dart';

class NetworkCapture {
  NetworkCapture._({
    required NetworkCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
    required String platform,
    required String appVersion,
  })  : _config = config,
        _ingress = ingress,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _sdkVersion = sdkVersion,
        _platform = platform,
        _appVersion = appVersion;

  static NetworkCapture? _instance;
  static const _uuid = Uuid();

  final NetworkCaptureConfig _config;
  final EventIngress _ingress;
  final String _sessionId;
  final String _deviceId;
  final String _sdkVersion;
  final String _platform;
  final String _appVersion;

  static void initialize({
    required NetworkCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
    required String platform,
    required String appVersion,
  }) {
    _instance = NetworkCapture._(
      config: config,
      ingress: ingress,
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
    _ingress.submit(_wrapRequest(event));
  }

  void captureResponse(NetworkResponseEvent event) {
    if (!_config.enabled) return;
    _ingress.submit(_wrapResponse(event));
  }

  void captureFailure(NetworkFailureEvent event) {
    if (!_config.enabled) return;
    _ingress.submit(_wrapFailure(event));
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
