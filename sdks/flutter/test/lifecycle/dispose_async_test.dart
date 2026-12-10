import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);

void main() {
  tearDown(() => DevLens.dispose());

  test('dispose() returns Future<void>', () {
    final result = DevLens.dispose();
    expect(result, isA<Future<void>>());
  });

  test('events appear in memorySnapshot when connection is down', () async {
    await DevLens.init(config: _config);
    final localId = DevLens.localSessionId!;
    DevLens.ingress!.submit(EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: localId,
      deviceId: 'dev-test',
      eventId: 'evt-dispose-test',
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {},
    ));
    expect(DevLens.memorySnapshot.isNotEmpty, isTrue);
  });

  test('dispose() leaves isInitialized false', () {
    // Synchronous path: state is null → isInitialized false immediately
    DevLens.dispose();
    expect(DevLens.isInitialized, isFalse);
  });
}
