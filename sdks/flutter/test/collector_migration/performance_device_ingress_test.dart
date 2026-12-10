import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/performance/performance_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PerformanceMonitor accepts EventIngress parameter', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    expect(
      () => PerformanceMonitor(
        ingress: pipeline,
        sessionId: 'test-session',
        deviceId: 'dev-1',
      ),
      returnsNormally,
    );
  });

  test('PerformanceMonitor.dispose does not throw', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    final monitor = PerformanceMonitor(
      ingress: pipeline,
      sessionId: 'test-session',
      deviceId: 'dev-1',
    );
    expect(() => monitor.dispose(), returnsNormally);
  });
}
