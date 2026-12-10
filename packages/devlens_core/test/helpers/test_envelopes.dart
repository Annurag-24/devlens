import 'package:devlens_protocol/devlens_protocol.dart';

EventEnvelope makeEnvelope(
  Map<String, dynamic> payload, {
  String sessionId = 's1',
  String eventId = 'evt-default',
}) {
  return EventEnvelope(
    protocolVersion: '1.0.0',
    sessionId: sessionId,
    deviceId: 'd1',
    eventId: eventId,
    module: EventModule.logs,
    eventType: 'log',
    timestamp: DateTime.utc(2026),
    payload: payload,
  );
}
