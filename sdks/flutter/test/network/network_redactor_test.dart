import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_flutter/src/network/network_redactor.dart';

void main() {
  group('NetworkRedactor.redactHeaders', () {
    test('redacts listed headers case-insensitively', () {
      final result = NetworkRedactor.redactHeaders(
        {'Authorization': 'Bearer abc', 'Content-Type': 'application/json'},
        ['authorization'],
      );
      expect(result['Authorization'], NetworkRedactor.redactedValue);
      expect(result['Content-Type'], 'application/json');
    });

    test('preserves headers not in redact list', () {
      final result = NetworkRedactor.redactHeaders(
        {'X-Custom': 'value'},
        ['authorization'],
      );
      expect(result['X-Custom'], 'value');
    });
  });

  group('NetworkRedactor.redactQueryParams', () {
    test('redacts listed query params', () {
      final result = NetworkRedactor.redactQueryParams(
        {'api_key': 'secret', 'page': '1'},
        ['api_key'],
      );
      expect(result['api_key'], NetworkRedactor.redactedValue);
      expect(result['page'], '1');
    });
  });

  group('NetworkRedactor.truncateBody', () {
    test('returns body unchanged when under limit', () {
      final (body, truncated) = NetworkRedactor.truncateBody('hello', 100);
      expect(body, 'hello');
      expect(truncated, isFalse);
    });

    test('truncates body exceeding limit', () {
      final (body, truncated) = NetworkRedactor.truncateBody('hello world', 5);
      expect(body, 'hello');
      expect(truncated, isTrue);
    });

    test('returns null unchanged', () {
      final (body, truncated) = NetworkRedactor.truncateBody(null, 100);
      expect(body, isNull);
      expect(truncated, isFalse);
    });
  });

  group('NetworkRedactor.isBinaryBody', () {
    test('text body is not binary', () {
      expect(NetworkRedactor.isBinaryBody('{"key":"value"}'), isFalse);
    });

    test('null body is not binary', () {
      expect(NetworkRedactor.isBinaryBody(null), isFalse);
    });
  });
}
