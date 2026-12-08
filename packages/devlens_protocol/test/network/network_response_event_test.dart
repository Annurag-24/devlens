import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('NetworkResponseEvent', () {
    test('serializes and deserializes', () {
      final event = NetworkResponseEvent(
        requestId: 'req-001',
        statusCode: 200,
        responseHeaders: {'content-type': 'application/json'},
        responseBody: '{"ok":true}',
        responseBodyTruncated: false,
        responseBodySize: 11,
        responseTimestamp: DateTime.utc(2024, 6, 1, 10, 0, 1),
        durationMs: 234,
      );

      final json = event.toJson();
      expect(json['requestId'], equals('req-001'));
      expect(json['statusCode'], equals(200));
      expect(json['durationMs'], equals(234));
      expect(json['responseBody'], equals('{"ok":true}'));

      final restored = NetworkResponseEvent.fromJson(json);
      expect(restored.requestId, equals(event.requestId));
      expect(restored.statusCode, equals(200));
      expect(restored.durationMs, equals(234));
      expect(
          restored.responseHeaders['content-type'], equals('application/json'));
    });

    test('handles all 2xx/4xx/5xx status codes', () {
      for (final code in [200, 201, 204, 301, 400, 401, 403, 404, 500, 503]) {
        final e = NetworkResponseEvent(
          requestId: 'req-$code',
          statusCode: code,
          responseTimestamp: DateTime.now(),
          durationMs: 100,
        );
        final restored = NetworkResponseEvent.fromJson(e.toJson());
        expect(restored.statusCode, equals(code));
      }
    });

    test('omits null body from JSON', () {
      final event = NetworkResponseEvent(
        requestId: 'req-no-body',
        statusCode: 204,
        responseTimestamp: DateTime.now(),
        durationMs: 50,
      );
      expect(event.toJson().containsKey('responseBody'), isFalse);
    });

    test('defaults to empty headers when missing', () {
      final event = NetworkResponseEvent.fromJson({
        'requestId': 'req-min',
        'statusCode': 200,
        'responseTimestamp': DateTime.now().toUtc().toIso8601String(),
        'durationMs': 100,
      });
      expect(event.responseHeaders, isEmpty);
    });
  });
}
