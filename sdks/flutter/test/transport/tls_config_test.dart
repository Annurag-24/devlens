import 'package:flutter_test/flutter_test.dart';

import 'package:devlens_flutter/src/devlens_config.dart';

void main() {
  group('DevLensConfig TLS', () {
    test('loopback host is not loopback when empty', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
        pairingToken: 'token',
      );
      expect(config.isLoopback, isFalse);
    });

    test('127.0.0.1 is loopback', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'token',
      );
      expect(config.isLoopback, isTrue);
    });

    test('localhost is loopback', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: 'localhost',
        pairingToken: 'token',
      );
      expect(config.isLoopback, isTrue);
    });

    test('LAN host with enableTls=true requires TLS', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
        pairingToken: 'token',
        enableTls: true,
        trustedCertificateFingerprint: 'AA:BB',
      );
      expect(config.requiresTls, isTrue);
    });

    test('LAN host with enableTls=false does not require TLS', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
        pairingToken: 'token',
        enableTls: false,
      );
      expect(config.requiresTls, isFalse);
    });

    test('loopback host with enableTls=true does not require TLS', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'token',
        enableTls: true,
      );
      expect(config.requiresTls, isFalse);
    });

    test('wsUri uses wss:// when requiresTls', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
        serverPort: 8765,
        pairingToken: 'token',
        enableTls: true,
        trustedCertificateFingerprint: 'AA:BB',
      );
      expect(config.wsUri, startsWith('wss://'));
    });

    test('wsUri uses ws:// when not requiresTls', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        serverPort: 8765,
        pairingToken: 'token',
      );
      expect(config.wsUri, startsWith('ws://'));
    });

    test('validate returns error when LAN TLS missing fingerprint', () {
      const config = DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
        pairingToken: 'token',
        enableTls: true,
      );
      final errors = config.validate();
      expect(errors, isNotEmpty);
      expect(errors.first, contains('trustedCertificateFingerprint'));
    });
  });
}
