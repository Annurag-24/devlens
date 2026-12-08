import 'package:devlens_flutter/src/custom/custom_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CustomRedactor', () {
    final redactor = CustomRedactor();

    test('passes through non-sensitive keys', () {
      final result = redactor.redactAttributes({'name': 'Alice', 'amount': 100});
      expect(result['name'], 'Alice');
      expect(result['amount'], 100);
    });

    test('redacts password key', () {
      final result = redactor.redactAttributes({'password': 'secret123'});
      expect(result['password'], '[REDACTED]');
    });

    test('redacts api_key key', () {
      final result = redactor.redactAttributes({'api_key': 'sk-abc'});
      expect(result['api_key'], '[REDACTED]');
    });

    test('redacts key containing sensitive substring', () {
      final result = redactor.redactAttributes({'userToken': 'tok-xyz'});
      expect(result['userToken'], '[REDACTED]');
    });

    test('truncates long strings', () {
      final longStr = 'x' * 2000;
      final result = redactor.redactString(longStr);
      expect(result!.length, lessThanOrEqualTo(1011));
      expect(result, endsWith('[TRUNCATED]'));
    });

    test('passes through null', () {
      expect(redactor.redactString(null), isNull);
    });

    test('empty attributes returns empty', () {
      expect(redactor.redactAttributes({}), isEmpty);
    });

    test('short strings pass through unchanged', () {
      expect(redactor.redactString('hello'), 'hello');
    });

    test('preserves non-sensitive keys alongside sensitive', () {
      final result = redactor.redactAttributes({
        'username': 'alice',
        'password': 'secret',
        'amount': 42,
      });
      expect(result['username'], 'alice');
      expect(result['password'], '[REDACTED]');
      expect(result['amount'], 42);
    });
  });
}
