import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('MessageEnvelope', () {
    test('round-trips through JSON', () {
      const env = MessageEnvelope(
        type: MessageType.sessionHello,
        payload: {'foo': 'bar', 'count': 42},
      );
      final restored = MessageEnvelope.fromJson(env.toJson());
      expect(restored.type, equals(MessageType.sessionHello));
      expect(restored.payload['foo'], equals('bar'));
      expect(restored.payload['count'], equals(42));
    });

    test('round-trips through raw string', () {
      const env = MessageEnvelope(
        type: MessageType.heartbeatPing,
        payload: {'timestamp': '2024-01-01T00:00:00.000Z'},
      );
      final restored = MessageEnvelope.fromRaw(env.toRaw());
      expect(restored.type, equals(MessageType.heartbeatPing));
    });

    test('fromRaw throws on invalid JSON', () {
      expect(() => MessageEnvelope.fromRaw('not json'), throwsA(anything));
    });
  });
}
