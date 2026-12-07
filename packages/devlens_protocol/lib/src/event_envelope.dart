import 'event_module.dart';

class EventEnvelope {
  const EventEnvelope({
    required this.protocolVersion,
    required this.sessionId,
    required this.deviceId,
    required this.eventId,
    this.correlationId,
    required this.module,
    required this.eventType,
    required this.timestamp,
    required this.payload,
  });

  final String protocolVersion;
  final String sessionId;
  final String deviceId;
  final String eventId;
  final String? correlationId;
  final EventModule module;
  final String eventType;
  final DateTime timestamp;
  final Map<String, dynamic> payload;

  factory EventEnvelope.fromJson(Map<String, dynamic> json) {
    return EventEnvelope(
      protocolVersion: json['protocolVersion'] as String,
      sessionId: json['sessionId'] as String,
      deviceId: json['deviceId'] as String,
      eventId: json['eventId'] as String,
      correlationId: json['correlationId'] as String?,
      module: EventModule.fromString(json['module'] as String),
      eventType: json['eventType'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'protocolVersion': protocolVersion,
      'sessionId': sessionId,
      'deviceId': deviceId,
      'eventId': eventId,
      if (correlationId != null) 'correlationId': correlationId,
      'module': module.name,
      'eventType': eventType,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'payload': payload,
    };
  }
}
