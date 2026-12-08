import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  final base = DeviceInfoEvent(
    eventId: 'evt-1',
    sessionId: 'sess-1',
    timestamp: DateTime.utc(2024, 1, 15, 10, 30),
    deviceId: 'dev-1',
    platform: 'android',
    osVersion: 'Android 14',
    manufacturer: 'Google',
    model: 'Pixel 7',
    deviceName: 'my-pixel',
    physicalScreenWidth: 1080.0,
    physicalScreenHeight: 2400.0,
    devicePixelRatio: 2.625,
    logicalScreenWidth: 411.43,
    logicalScreenHeight: 914.29,
    screenOrientation: 'portrait',
    locale: 'en_US',
    languageCode: 'en',
    countryCode: 'US',
    timezone: 'UTC-05:00',
    appName: 'My App',
    appVersion: '1.2.3',
    buildNumber: '42',
    packageId: 'com.example.app',
    buildMode: 'debug',
    flutterVersion: null,
    dartVersion: null,
    sdkVersion: '0.1.0',
    sequence: 1,
    correlationId: 'corr-1',
  );

  group('DeviceInfoEvent', () {
    test('full round-trip serialization', () {
      final json = base.toJson();
      final restored = DeviceInfoEvent.fromJson(json);

      expect(restored.eventId, base.eventId);
      expect(restored.sessionId, base.sessionId);
      expect(restored.timestamp, base.timestamp);
      expect(restored.deviceId, base.deviceId);
      expect(restored.platform, base.platform);
      expect(restored.manufacturer, base.manufacturer);
      expect(restored.model, base.model);
      expect(restored.physicalScreenWidth, base.physicalScreenWidth);
      expect(restored.appName, base.appName);
      expect(restored.appVersion, base.appVersion);
      expect(restored.buildMode, base.buildMode);
      expect(restored.sdkVersion, base.sdkVersion);
      expect(restored.sequence, base.sequence);
      expect(restored.correlationId, base.correlationId);
    });

    test('all-null optional fields round-trip', () {
      final minEvent = DeviceInfoEvent(
        eventId: 'e',
        sessionId: 's',
        timestamp: DateTime.utc(2024),
        deviceId: 'd',
        platform: null,
        osVersion: null,
        manufacturer: null,
        model: null,
        deviceName: null,
        physicalScreenWidth: null,
        physicalScreenHeight: null,
        devicePixelRatio: null,
        logicalScreenWidth: null,
        logicalScreenHeight: null,
        screenOrientation: null,
        locale: null,
        languageCode: null,
        countryCode: null,
        timezone: null,
        appName: 'App',
        appVersion: '1.0',
        buildNumber: null,
        packageId: null,
        buildMode: null,
        flutterVersion: null,
        dartVersion: null,
        sdkVersion: '0.1.0',
        sequence: 0,
        correlationId: null,
      );
      final json = minEvent.toJson();
      final restored = DeviceInfoEvent.fromJson(json);

      expect(restored.platform, isNull);
      expect(restored.manufacturer, isNull);
      expect(restored.physicalScreenWidth, isNull);
      expect(restored.correlationId, isNull);
      expect(restored.appName, 'App');
    });

    test('validate — valid event returns empty errors', () {
      expect(base.validate(), isEmpty);
    });

    test('validate — empty required fields returns errors', () {
      final bad = DeviceInfoEvent(
        eventId: '',
        sessionId: '',
        timestamp: DateTime.utc(2024),
        deviceId: '',
        appName: '',
        appVersion: '',
        sdkVersion: '',
        sequence: 0,
      );
      final errors = bad.validate();
      expect(errors, contains('eventId is required'));
      expect(errors, contains('sessionId is required'));
      expect(errors, contains('deviceId is required'));
      expect(errors, contains('appName is required'));
      expect(errors, contains('appVersion is required'));
      expect(errors, contains('sdkVersion is required'));
    });

    test('fromJson with missing optional fields does not throw', () {
      final minJson = {
        'eventId': 'e',
        'sessionId': 's',
        'timestamp': '2024-01-01T00:00:00.000Z',
        'deviceId': 'd',
        'appName': 'App',
        'appVersion': '1.0',
        'sdkVersion': '0.1.0',
        'sequence': 0,
      };
      expect(() => DeviceInfoEvent.fromJson(minJson), returnsNormally);
      final e = DeviceInfoEvent.fromJson(minJson);
      expect(e.platform, isNull);
      expect(e.correlationId, isNull);
    });

    test('toJson omits null optional fields', () {
      final event = DeviceInfoEvent(
        eventId: 'e',
        sessionId: 's',
        timestamp: DateTime.utc(2024),
        deviceId: 'd',
        appName: 'App',
        appVersion: '1.0',
        sdkVersion: '0.1.0',
        sequence: 0,
      );
      final json = event.toJson();
      expect(json.containsKey('platform'), isFalse);
      expect(json.containsKey('correlationId'), isFalse);
      expect(json.containsKey('flutterVersion'), isFalse);
    });
  });
}
