import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig.validate', () {
    DevLensConfig valid() => const DevLensConfig(
          appName: 'Demo App',
          appVersion: '1.0.0',
          serverHost: '127.0.0.1',
          pairingToken: 'abc123',
        );

    test('passes valid config', () {
      expect(valid().validate(), isEmpty);
    });

    test('fails empty appName', () {
      const c = DevLensConfig(
          appName: '',
          appVersion: '1.0.0',
          serverHost: '127.0.0.1',
          pairingToken: 'tok');
      expect(c.validate(), isNotEmpty);
    });

    test('fails empty pairingToken for non-loopback host', () {
      const c = DevLensConfig(
          appName: 'App',
          appVersion: '1.0.0',
          serverHost: '192.168.1.100',
          pairingToken: '');
      expect(c.validate(), isNotEmpty);
    });

    test('passes empty pairingToken for loopback host', () {
      const c = DevLensConfig(
          appName: 'App',
          appVersion: '1.0.0',
          serverHost: '127.0.0.1',
          pairingToken: '');
      expect(c.validate(), isEmpty);
    });

    test('fails invalid port', () {
      const c = DevLensConfig(
          appName: 'App',
          appVersion: '1.0.0',
          serverHost: '127.0.0.1',
          pairingToken: 'tok',
          serverPort: 0);
      expect(c.validate(), isNotEmpty);
    });

    test('wsUri is correct', () {
      expect(valid().wsUri, equals('ws://127.0.0.1:8765'));
    });
  });
}
