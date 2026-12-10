import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);

void main() {
  group('DevLens', () {
    tearDown(() => DevLens.dispose());

    test('is not initialized before init', () {
      expect(DevLens.isInitialized, isFalse);
      expect(DevLens.currentState, equals(SdkConnectionState.disconnected));
    });

    test('throws DevLensConfigException for invalid config', () async {
      expect(
        () => DevLens.init(
          config: const DevLensConfig(
            appName: '',
            appVersion: '',
            serverHost: '',
            pairingToken: '',
          ),
        ),
        throwsA(isA<DevLensConfigException>()),
      );
    });

    test('dispose is safe when not initialized', () {
      expect(() => DevLens.dispose(), returnsNormally);
    });

    test('sessionId is non-null immediately after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.sessionId, isNotNull);
    });

    test('sessionId equals localSessionId', () async {
      await DevLens.init(config: _config);
      expect(DevLens.sessionId, equals(DevLens.localSessionId));
    });

    test('memorySnapshot is empty before any event', () async {
      await DevLens.init(config: _config);
      expect(DevLens.memorySnapshot, isEmpty);
    });

    test('connectionState stream is non-null after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.connectionState, isNotNull);
    });
  });
}
