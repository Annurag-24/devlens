import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import 'custom_redactor.dart';

class CustomEventCapture {
  CustomEventCapture({
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  })  : _ingress = ingress,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _sdkVersion = sdkVersion;

  static const _uuid = Uuid();

  final EventIngress _ingress;
  final String _sessionId;
  final String _deviceId;
  final String _sdkVersion;
  final _redactor = CustomRedactor();

  void track(
    String eventName, {
    String? category,
    String? description,
    Map<String, Object?>? attributes,
    String? correlationId,
  }) {
    _capture(
      eventName: eventName,
      eventType: CustomEventType.track,
      category: category,
      description: description,
      attributes: attributes,
      correlationId: correlationId,
    );
  }

  void breadcrumb(
    String message, {
    String? category,
    Map<String, Object?>? data,
    String? correlationId,
  }) {
    _capture(
      eventName: message,
      eventType: CustomEventType.breadcrumb,
      category: category,
      attributes: data,
      correlationId: correlationId,
    );
  }

  void _capture({
    required String eventName,
    required CustomEventType eventType,
    String? category,
    String? description,
    Map<String, Object?>? attributes,
    String? correlationId,
  }) {
    final eventId = _uuid.v4();
    final now = DateTime.now().toUtc();
    final redactedAttrs = _redactor.redactAttributes(attributes ?? {});

    final event = CustomEvent(
      eventId: eventId,
      eventName: eventName,
      eventType: eventType.toJson(),
      category: category,
      description: _redactor.redactString(description),
      attributes: redactedAttrs,
      correlationId: correlationId,
      sdkVersion: _sdkVersion,
      timestamp: now,
    );

    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      module: EventModule.custom,
      eventType: 'custom.${eventType.toJson()}',
      timestamp: now,
      payload: event.toJson(),
    );

    _ingress.submit(envelope);
  }
}
