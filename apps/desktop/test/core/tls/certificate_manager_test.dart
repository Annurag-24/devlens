import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_desktop/core/tls/certificate_manager.dart';

void main() {
  late Directory tempDir;
  late CertificateManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('devlens_cert_test_');
    manager = CertificateManager(tlsDirectory: tempDir.path);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('CertificateManager', () {
    test('getStatus returns missing when no cert exists', () async {
      final status = await manager.getStatus();
      expect(status, equals(CertificateStatus.missing));
    });

    test('ServerCertificate.isExpired is false for a future date', () {
      final cert = ServerCertificate(
        fingerprint: 'AA:BB:CC',
        validFrom: DateTime.now().subtract(const Duration(days: 1)),
        validUntil: DateTime.now().add(const Duration(days: 364)),
        certPath: '/tmp/server.crt',
        keyPath: '/tmp/server.key',
      );
      expect(cert.isExpired, isFalse);
    });

    test('ServerCertificate.isExpired is true for a past date', () {
      final cert = ServerCertificate(
        fingerprint: 'AA:BB:CC',
        validFrom: DateTime.now().subtract(const Duration(days: 400)),
        validUntil: DateTime.now().subtract(const Duration(days: 35)),
        certPath: '/tmp/server.crt',
        keyPath: '/tmp/server.key',
      );
      expect(cert.isExpired, isTrue);
    });

    test('getOrCreate generates cert when missing', () async {
      // Only run this test if openssl is available
      final which = await Process.run('which', ['openssl']);
      if (which.exitCode != 0) {
        return; // Skip — openssl not available in test environment
      }

      final cert = await manager.getOrCreate();
      expect(cert.fingerprint, isNotEmpty);
      expect(cert.fingerprint,
          matches(RegExp(r'^[0-9A-F]{2}(:[0-9A-F]{2}){31}$')));
      expect(cert.isExpired, isFalse);
      expect(File(manager.certPath).existsSync(), isTrue);
      expect(File(manager.keyPath).existsSync(), isTrue);
    }, timeout: const Timeout(Duration(seconds: 60)));

    test('rotate produces different fingerprint than original', () async {
      final which = await Process.run('which', ['openssl']);
      if (which.exitCode != 0) return;

      final cert1 = await manager.getOrCreate();
      final cert2 = await manager.rotate();
      expect(cert1.fingerprint, isNot(equals(cert2.fingerprint)));
    }, timeout: const Timeout(Duration(seconds: 120)));
  });
}
