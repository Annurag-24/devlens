import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('NetworkFailureEvent', () {
    test('serializes and deserializes', () {
      final event = NetworkFailureEvent(
        requestId: 'req-001',
        failureType: NetworkFailureType.timeout,
        errorMessage: 'Connection timed out after 30s',
        failureTimestamp: DateTime.utc(2024, 6, 1, 10, 0, 30),
        durationMs: 30000,
      );

      final json = event.toJson();
      expect(json['requestId'], equals('req-001'));
      expect(json['failureType'], equals('timeout'));
      expect(json['errorMessage'], equals('Connection timed out after 30s'));
      expect(json['durationMs'], equals(30000));

      final restored = NetworkFailureEvent.fromJson(json);
      expect(restored.failureType, equals(NetworkFailureType.timeout));
      expect(restored.requestId, equals('req-001'));
    });

    test('all failure types round-trip', () {
      for (final type in NetworkFailureType.values) {
        final event = NetworkFailureEvent(
          requestId: 'req-${type.name}',
          failureType: type,
          errorMessage: 'error',
          failureTimestamp: DateTime.now(),
        );
        final restored = NetworkFailureEvent.fromJson(event.toJson());
        expect(restored.failureType, equals(type));
      }
    });

    test('falls back to unknown for unrecognized failure type', () {
      final event = NetworkFailureEvent.fromJson({
        'requestId': 'req-x',
        'failureType': 'some_future_type',
        'errorMessage': 'unknown error',
        'failureTimestamp': DateTime.now().toUtc().toIso8601String(),
      });
      expect(event.failureType, equals(NetworkFailureType.unknown));
    });

    test('omits null duration from JSON', () {
      final event = NetworkFailureEvent(
        requestId: 'req-no-dur',
        failureType: NetworkFailureType.cancelled,
        errorMessage: 'cancelled',
        failureTimestamp: DateTime.now(),
      );
      expect(event.toJson().containsKey('durationMs'), isFalse);
    });
  });
}
