import 'dart:collection';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import '../network/event_sink.dart';
import 'custom_redactor.dart';

class CustomEventCapture {
  CustomEventCapture({
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  })  : _sink = sink,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _sdkVersion = sdkVersion;

  static const int _maxQueueSize = 500;
  static const _uuid = Uuid();

  final NetworkEventSink _sink;
  final String _sessionId;
  final String _deviceId;
  final String _sdkVersion;
  final _redactor = CustomRedactor();
  final Queue<EventEnvelope> _queue = Queue();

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

    _enqueue(envelope);
  }

  void _enqueue(EventEnvelope envelope) {
    if (_sink.isConnected) {
      _drainQueue();
      _sink.sendEvent(envelope);
      return;
    }
    if (_queue.length >= _maxQueueSize) {
      _queue.removeFirst();
    }
    _queue.add(envelope);
  }

  void _drainQueue() {
    while (_queue.isNotEmpty && _sink.isConnected) {
      _sink.sendEvent(_queue.removeFirst());
    }
  }
}
