import 'dart:convert';
import 'event_envelope.dart';

abstract final class EventSerializer {
  static String serialize(EventEnvelope envelope) {
    return jsonEncode(envelope.toJson());
  }

  static EventEnvelope deserialize(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return EventEnvelope.fromJson(map);
  }

  static EventEnvelope? tryDeserialize(String json) {
    try {
      return deserialize(json);
    } catch (_) {
      return null;
    }
  }
}
