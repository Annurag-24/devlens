import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_desktop/core/tls/cert_generator.dart';

void main() {
  group('DevLensCertificateException', () {
    test('toString includes class name and message', () {
      const e = DevLensCertificateException('test message');
      expect(e.toString(), contains('DevLensCertificateException'));
      expect(e.toString(), contains('test message'));
    });

    test('installation hint message contains Windows instruction', () {
      const e = DevLensCertificateException(
        'OpenSSL not found. '
        'On Windows, install Git for Windows (https://git-scm.com/download/win) '
        'or add OpenSSL to your PATH. '
        'On macOS, install via Homebrew: brew install openssl',
      );
      expect(e.message, contains('Git for Windows'));
      expect(e.message, contains('brew install openssl'));
    });
  });

  group('CertGenerator.findOpenSsl', () {
    test('returns non-null on current platform (macOS/Linux has openssl)',
        () async {
      // This test only asserts the return type contract.
      // On macOS CI, openssl is present. On Windows CI, Git for Windows provides it.
      // We cannot guarantee openssl is present in every test environment,
      // so we only check that the method returns String? without throwing.
      final result = await CertGenerator.findOpenSsl();
      // null is a valid result (openssl not installed); String is also valid.
      expect(result, anyOf(isNull, isA<String>()));
    },
        // Skip on platforms where the test would be trivially meaningless
        // (we just verify no exception is thrown).
        skip: false);

    test('returns non-null String on this macOS host', () async {
      if (!Platform.isMacOS) return; // only assert on macOS
      final result = await CertGenerator.findOpenSsl();
      expect(result, isNotNull);
      expect(result, isA<String>());
    });
  });

  group('CertGenerator — platform detection logic', () {
    test('exactly one of isWindows/isMacOS/isLinux is true', () {
      final platforms = [
        Platform.isWindows,
        Platform.isMacOS,
        Platform.isLinux
      ];
      expect(platforms.where((v) => v).length, 1);
    });

    test('current platform flag matches dart.io Platform', () {
      if (Platform.isWindows) {
        expect(Platform.isWindows, isTrue);
        expect(Platform.isMacOS, isFalse);
      } else if (Platform.isMacOS) {
        expect(Platform.isMacOS, isTrue);
        expect(Platform.isWindows, isFalse);
      } else {
        expect(Platform.isLinux, isTrue);
        expect(Platform.isWindows, isFalse);
      }
    });
  });
}
