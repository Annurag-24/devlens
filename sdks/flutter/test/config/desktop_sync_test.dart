import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig desktop sync resolution', () {
    test('null (auto): empty host/token → desktopSyncEnabled false', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.desktopSyncEnabled, isFalse);
    });

    test('null (auto): host+token → desktopSyncEnabled true', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
      );
      expect(c.desktopSyncEnabled, isTrue);
    });

    test('false: host+token → desktopSyncEnabled false', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
        enableDesktopSync: false,
      );
      expect(c.desktopSyncEnabled, isFalse);
    });

    test('true: host+token → desktopSyncEnabled true', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
        enableDesktopSync: true,
      );
      expect(c.desktopSyncEnabled, isTrue);
    });

    test('true: empty host → validation error mentioning serverHost', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        pairingToken: 'tok',
        enableDesktopSync: true,
      );
      expect(c.validate(), anyElement(contains('serverHost')));
    });

    test('true: empty token → validation error mentioning pairingToken', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        enableDesktopSync: true,
      );
      expect(c.validate(), anyElement(contains('pairingToken')));
    });

    test('null (auto): non-loopback host but token empty → validation error', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '192.168.1.100',
      );
      expect(c.validate(), anyElement(contains('pairingToken')));
    });

    test('null (auto): loopback host with no token → passes validation', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
      );
      expect(c.validate(), isEmpty);
    });

    test('null (auto): host non-empty but token empty → desktopSyncEnabled false', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
      );
      expect(c.desktopSyncEnabled, isFalse);
    });

    test('null (auto): token non-empty but host empty → validation error', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        pairingToken: 'tok',
      );
      expect(c.validate(), anyElement(contains('serverHost')));
    });

    test('false: empty host/token → valid (sync explicitly off)', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        enableDesktopSync: false,
      );
      expect(c.validate(), isEmpty);
    });

    test('false: host+token provided → valid (sync explicitly off)', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
        enableDesktopSync: false,
      );
      expect(c.validate(), isEmpty);
    });
  });
}
