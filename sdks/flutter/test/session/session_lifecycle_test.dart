import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

// Minimal valid config pointing to unreachable server — connect() will fail
// fast without blocking tests. No pairing or network required.
const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);

void main() {
  tearDown(() => DevLens.dispose());

  group('localSessionId', () {
    test('is null before init()', () {
      expect(DevLens.localSessionId, isNull);
    });

    test('is non-null synchronously after init() fires (without await)', () {
      // The id must be set before the first internal await, so callers that
      // call init() without awaiting can still read localSessionId immediately.
      DevLens.init(config: _config); // intentionally not awaited
      expect(DevLens.localSessionId, isNotNull);
      expect(DevLens.ingress, isNotNull);
    });

    test('is non-null UUID after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.localSessionId, isNotNull);
      final uuidPattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(DevLens.localSessionId, matches(uuidPattern));
    });

    test('sessionId returns localSessionId after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.sessionId, equals(DevLens.localSessionId));
    });

    test('localSessionId does not change between two reads after init()', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      final second = DevLens.localSessionId;
      expect(first, equals(second));
    });

    test('new localSessionId generated after dispose() + re-init()', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      DevLens.dispose();
      await DevLens.init(config: _config);
      final second = DevLens.localSessionId;
      expect(second, isNot(equals(first)));
    });

    test('localSessionId is null after dispose()', () async {
      await DevLens.init(config: _config);
      DevLens.dispose();
      expect(DevLens.localSessionId, isNull);
    });

    test('double init() is a no-op — localSessionId unchanged', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      await DevLens.init(config: _config);
      expect(DevLens.localSessionId, equals(first));
    });
  });

  group('pipeline', () {
    test('ingress is non-null after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.ingress, isNotNull);
    });

    test('ingress is null after dispose()', () async {
      await DevLens.init(config: _config);
      DevLens.dispose();
      expect(DevLens.ingress, isNull);
    });

    test('submitting an event does not throw when connection is down', () async {
      await DevLens.init(config: _config);
      expect(
        () => DevLens.ingress!.submit(_makeEnvelope(DevLens.localSessionId!)),
        returnsNormally,
      );
    });

    test('submitted event appears in memory snapshot', () async {
      await DevLens.init(config: _config);
      DevLens.ingress!.submit(_makeEnvelope(DevLens.localSessionId!));
      expect(DevLens.memorySnapshot.length, 1);
    });

    test('submitted event carries localSessionId as sessionId', () async {
      await DevLens.init(config: _config);
      final localId = DevLens.localSessionId!;
      DevLens.ingress!.submit(_makeEnvelope(localId));
      expect(DevLens.memorySnapshot.first.sessionId, equals(localId));
    });
  });
}

EventEnvelope _makeEnvelope(String sessionId) => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: sessionId,
      deviceId: 'dev-test',
      eventId: 'evt-${DateTime.now().microsecondsSinceEpoch}',
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {'x': 1},
    );
