import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/network/network_capture.dart';
import 'package:devlens_flutter/src/network/network_capture_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => NetworkCapture.dispose());

  test('NetworkCapture.initialize accepts EventIngress parameter', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(
      localSessionId: 'test-session',
      store: store,
    );
    expect(
      () => NetworkCapture.initialize(
        config: const NetworkCaptureConfig(enabled: true),
        ingress: pipeline,
        sessionId: 'test-session',
        deviceId: 'dev-1',
        sdkVersion: '0.1.0',
        platform: 'flutter',
        appVersion: '1.0.0',
      ),
      returnsNormally,
    );
  });

  test('NetworkCapture instance is non-null after initialize', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(
      localSessionId: 'test-session',
      store: store,
    );
    NetworkCapture.initialize(
      config: const NetworkCaptureConfig(enabled: true),
      ingress: pipeline,
      sessionId: 'test-session',
      deviceId: 'dev-1',
      sdkVersion: '0.1.0',
      platform: 'flutter',
      appVersion: '1.0.0',
    );
    expect(NetworkCapture.instance, isNotNull);
  });
}
