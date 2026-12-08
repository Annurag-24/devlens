import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('SessionHello', () {
    SessionHello valid() => const SessionHello(
          protocolVersion: '1.0.0',
          sdkVersion: '0.1.0',
          deviceId: 'dev-001',
          appId: 'com.example.app',
          appName: 'Demo App',
          appVersion: '1.0.0',
          platform: 'flutter',
          osVersion: 'iOS 18.0',
          deviceModel: 'iPhone 16 Pro',
          sessionRequestId: 'req-abc',
          pairingToken: 'tok-secret',
        );

    test('round-trips through JSON', () {
      final hello = valid();
      final restored = SessionHello.fromJson(hello.toJson());
      expect(restored.deviceId, equals(hello.deviceId));
      expect(restored.appName, equals(hello.appName));
      expect(restored.pairingToken, equals(hello.pairingToken));
      expect(restored.capabilities, isEmpty);
    });

    test('serializes capabilities', () {
      final hello = valid();
      const caps = ['network', 'logs'];
      final withCaps = SessionHello(
        protocolVersion: hello.protocolVersion,
        sdkVersion: hello.sdkVersion,
        deviceId: hello.deviceId,
        appId: hello.appId,
        appName: hello.appName,
        appVersion: hello.appVersion,
        platform: hello.platform,
        osVersion: hello.osVersion,
        deviceModel: hello.deviceModel,
        sessionRequestId: hello.sessionRequestId,
        pairingToken: hello.pairingToken,
        capabilities: caps,
      );
      final restored = SessionHello.fromJson(withCaps.toJson());
      expect(restored.capabilities, equals(caps));
    });

    test('validate returns empty for valid hello', () {
      expect(valid().validate(), isEmpty);
    });

    test('validate catches empty required fields', () {
      const bad = SessionHello(
        protocolVersion: '',
        sdkVersion: '',
        deviceId: '',
        appId: '',
        appName: '',
        appVersion: '',
        platform: '',
        osVersion: '',
        deviceModel: '',
        sessionRequestId: '',
        pairingToken: '',
      );
      final errors = bad.validate();
      expect(errors.length, greaterThan(5));
    });
  });
}
