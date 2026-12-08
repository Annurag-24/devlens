import 'package:devlens_flutter/src/network/network_capture_config.dart';
import 'package:devlens_flutter/src/network/network_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NetworkCaptureConfig default redaction coverage', () {
    final config = const NetworkCaptureConfig();
    final sensitiveHeaders = config.redactedHeaders;

    test('all required auth headers are in the default list', () {
      const required = [
        'authorization',
        'cookie',
        'set-cookie',
        'x-api-key',
        'x-auth-token',
        'x-access-token',
        'x-refresh-token',
        'api-key',
        'api_key',
        'token',
        'password',
        'x-csrf-token',
      ];
      for (final h in required) {
        expect(sensitiveHeaders.map((s) => s.toLowerCase()), contains(h),
            reason: 'Header "$h" must be in the default redaction list');
      }
    });

    test('at least 12 headers are redacted by default', () {
      expect(sensitiveHeaders.length, greaterThanOrEqualTo(12));
    });
  });

  group('NetworkRedactor.redactHeaders', () {
    test('redacts authorization header case-insensitively', () {
      const redactedKeys = ['authorization'];
      final result = NetworkRedactor.redactHeaders(
        {'Authorization': 'Bearer secret-token'},
        redactedKeys,
      );
      expect(result['Authorization'], NetworkRedactor.redactedValue);
    });

    test('redacts cookie header', () {
      final result = NetworkRedactor.redactHeaders(
        {'Cookie': 'session=abc123'},
        const ['cookie'],
      );
      expect(result['Cookie'], NetworkRedactor.redactedValue);
    });

    test('preserves non-sensitive headers unchanged', () {
      final result = NetworkRedactor.redactHeaders(
        {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer token',
          'X-Request-Id': 'req-123',
        },
        const ['authorization'],
      );
      expect(result['Content-Type'], 'application/json');
      expect(result['X-Request-Id'], 'req-123');
      expect(result['Authorization'], NetworkRedactor.redactedValue);
    });

    test('empty headers map returns empty map', () {
      final result =
          NetworkRedactor.redactHeaders({}, const ['authorization']);
      expect(result, isEmpty);
    });

    test('redaction is case-insensitive on key lookup', () {
      final variations = [
        'AUTHORIZATION',
        'Authorization',
        'authorization',
        'AuThOrIzAtIoN',
      ];
      for (final key in variations) {
        final result = NetworkRedactor.redactHeaders(
          {key: 'secret'},
          const ['authorization'],
        );
        expect(result[key], NetworkRedactor.redactedValue,
            reason: '$key must be redacted regardless of case');
      }
    });
  });

  group('NetworkRedactor.redactQueryParams', () {
    test('redacts sensitive query param', () {
      final result = NetworkRedactor.redactQueryParams(
        {'api_key': 'secret', 'page': '1'},
        const ['api_key'],
      );
      expect(result['api_key'], NetworkRedactor.redactedValue);
      expect(result['page'], '1');
    });

    test('no redaction when list is empty', () {
      final result = NetworkRedactor.redactQueryParams(
        {'token': 'abc', 'q': 'search'},
        const [],
      );
      expect(result['token'], 'abc');
    });
  });

  group('NetworkRedactor.truncateBody', () {
    test('short body is returned unchanged', () {
      final (body, truncated) = NetworkRedactor.truncateBody('hello', 1024);
      expect(body, 'hello');
      expect(truncated, isFalse);
    });

    test('long body is truncated to maxBytes', () {
      final long = 'x' * 2000;
      final (body, truncated) = NetworkRedactor.truncateBody(long, 1024);
      expect(body!.length, 1024);
      expect(truncated, isTrue);
    });

    test('null body returns null', () {
      final (body, truncated) = NetworkRedactor.truncateBody(null, 1024);
      expect(body, isNull);
      expect(truncated, isFalse);
    });
  });

  group('NetworkRedactor.isBinaryBody', () {
    test('JSON is not binary', () {
      expect(NetworkRedactor.isBinaryBody('{"key": "value"}'), isFalse);
    });

    test('null body is not binary', () {
      expect(NetworkRedactor.isBinaryBody(null), isFalse);
    });

    test('high non-printable ratio is binary', () {
      // Simulate binary by creating a string with mostly non-printable chars
      final binary = List<int>.generate(100, (i) => i < 80 ? 0 : 65)
          .map(String.fromCharCode)
          .join();
      expect(NetworkRedactor.isBinaryBody(binary), isTrue);
    });
  });
}
