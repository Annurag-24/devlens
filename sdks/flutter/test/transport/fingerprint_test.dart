import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

String computeFingerprint(List<int> der) {
  final digest = sha256.convert(der);
  return digest.bytes
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join(':')
      .toUpperCase();
}

bool constantTimeCompare(String a, String b) {
  if (a.length != b.length) return false;
  var result = 0;
  for (var i = 0; i < a.length; i++) {
    result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return result == 0;
}

void main() {
  group('computeFingerprint', () {
    test('produces correct SHA-256 hex for known input', () {
      final input = utf8.encode('hello');
      final fp = computeFingerprint(input);
      const expected =
          '2C:F2:4D:BA:5F:B0:A3:0E:26:E8:3B:2A:C5:B9:E2:9E:1B:16:1E:5C:1F:A7:42:5E:73:04:33:62:93:8B:98:24';
      expect(fp, equals(expected));
    });

    test('output is 95 characters (32 bytes * 2 hex + 31 colons)', () {
      final fp = computeFingerprint(utf8.encode('test'));
      expect(fp.length, equals(95));
    });

    test('output is uppercase', () {
      final fp = computeFingerprint(utf8.encode('devlens'));
      expect(fp, equals(fp.toUpperCase()));
    });
  });

  group('constantTimeCompare', () {
    test('returns true for equal strings', () {
      expect(constantTimeCompare('AABBCC', 'AABBCC'), isTrue);
    });

    test('returns false for different strings of same length', () {
      expect(constantTimeCompare('AABBCC', 'AABBCD'), isFalse);
    });

    test('returns false for different lengths', () {
      expect(constantTimeCompare('AABB', 'AABBCC'), isFalse);
    });

    test('returns false for empty vs non-empty', () {
      expect(constantTimeCompare('', 'A'), isFalse);
    });

    test('returns true for empty vs empty', () {
      expect(constantTimeCompare('', ''), isTrue);
    });
  });
}
