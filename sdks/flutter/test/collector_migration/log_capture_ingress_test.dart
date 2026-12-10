import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/logging/log_capture.dart';
import 'package:devlens_flutter/src/logging/log_capture_config.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => LogCapture.dispose());

  test('LogCapture.initialize accepts EventIngress parameter', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    expect(
      () => LogCapture.initialize(
        config: const LogCaptureConfig(enabled: true),
        ingress: pipeline,
        sessionId: 'test-session',
        deviceId: 'dev-1',
      ),
      returnsNormally,
    );
  });

  test('captured log appears in store when connection is down', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    LogCapture.initialize(
      config: const LogCaptureConfig(enabled: true),
      ingress: pipeline,
      sessionId: 'test-session',
      deviceId: 'dev-1',
    );
    LogCapture.instance!.captureLog(
      loggerName: 'TestLogger',
      level: DevLensLogLevel.info,
      message: 'hello world',
    );
    expect(store.snapshot.length, 1);
    expect(store.snapshot.first.module, EventModule.logs);
  });
}
