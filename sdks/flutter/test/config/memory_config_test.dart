import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig memory limit fields', () {
    test('defaults: maxInMemoryEvents=1000', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxInMemoryEvents, 1000);
    });

    test('defaults: maxInMemoryBytes=8MB', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxInMemoryBytes, 8 * 1024 * 1024);
    });

    test('defaults: maxEventBytes=256KB', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxEventBytes, 256 * 1024);
    });

    test('validate: maxInMemoryEvents <= 0 is error', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0', maxInMemoryEvents: 0);
      expect(c.validate(), anyElement(contains('maxInMemoryEvents')));
    });

    test('validate: maxInMemoryBytes <= 0 is error', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0', maxInMemoryBytes: 0);
      expect(c.validate(), anyElement(contains('maxInMemoryBytes')));
    });

    test('validate: maxEventBytes <= 0 is error', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0', maxEventBytes: 0);
      expect(c.validate(), anyElement(contains('maxEventBytes')));
    });

    test('validate: maxEventBytes > maxInMemoryBytes is error', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        maxInMemoryBytes: 1000,
        maxEventBytes: 1001,
      );
      expect(c.validate(), anyElement(contains('maxEventBytes')));
    });

    test('validate: maxEventBytes == maxInMemoryBytes is valid', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        maxInMemoryBytes: 1000,
        maxEventBytes: 1000,
      );
      expect(c.validate(), isEmpty);
    });

    test('custom memory limits pass validation', () {
      const c = DevLensConfig(
        appName: 'A',
        appVersion: '1.0',
        maxInMemoryEvents: 500,
        maxInMemoryBytes: 4 * 1024 * 1024,
        maxEventBytes: 128 * 1024,
      );
      expect(c.validate(), isEmpty);
    });
  });

  group('DevLens.init() wires memory limits to InMemoryEventStore', () {
    const localConfig = DevLensConfig(
      appName: 'MemTest',
      appVersion: '1.0',
      maxInMemoryEvents: 3,
    );

    tearDown(() => DevLens.dispose());

    test('custom maxInMemoryEvents is respected — only 3 events kept', () async {
      await DevLens.init(config: localConfig);

      for (var i = 0; i < 5; i++) {
        DevLens.ingress!.submit(EventEnvelope(
          protocolVersion: '1.0.0',
          sessionId: DevLens.localSessionId!,
          deviceId: 'dev',
          eventId: 'evt-$i',
          module: EventModule.custom,
          eventType: 'test.event',
          timestamp: DateTime.now(),
          payload: {},
        ));
      }

      // The store was created with maxEvents=3, so only the last 3 survive.
      expect(DevLens.memorySnapshot.length, 3);
    });
  });
}
