import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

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
  });
}
