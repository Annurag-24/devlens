import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_desktop/core/tls/fingerprint_calculator.dart';

void main() {
  group('FingerprintCalculator', () {
    test('fromDer produces colon-delimited uppercase SHA-256 hex', () {
      // Known input: "hello" -> known SHA-256
      final input = utf8.encode('hello');
      final fp = FingerprintCalculator.fromDer(input);

      // SHA-256 of "hello": 2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824
      const expected =
          '2C:F2:4D:BA:5F:B0:A3:0E:26:E8:3B:2A:C5:B9:E2:9E:1B:16:1E:5C:1F:A7:42:5E:73:04:33:62:93:8B:98:24';
      expect(fp, equals(expected));
    });

    test(
        'fingerprint has correct format: 95 chars (32 bytes * 2 hex + 31 colons)',
        () {
      final fp = FingerprintCalculator.fromDer(utf8.encode('test'));
      // 32 hex pairs + 31 colons = 95 chars
      expect(fp.length, equals(95));
      expect(fp, matches(RegExp(r'^[0-9A-F]{2}(:[0-9A-F]{2}){31}$')));
    });

    test('fromDer produces uppercase only', () {
      final fp = FingerprintCalculator.fromDer(utf8.encode('devlens'));
      expect(fp, equals(fp.toUpperCase()));
    });

    test('different inputs produce different fingerprints', () {
      final fp1 = FingerprintCalculator.fromDer(utf8.encode('a'));
      final fp2 = FingerprintCalculator.fromDer(utf8.encode('b'));
      expect(fp1, isNot(equals(fp2)));
    });
  });
}
