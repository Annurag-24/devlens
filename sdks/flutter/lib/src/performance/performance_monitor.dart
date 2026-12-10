import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import 'frame_collector.dart';
import 'memory_collector.dart';
import 'startup_collector.dart';

class PerformanceMonitor {
  PerformanceMonitor({
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    int targetFps = 60,
    Duration memorySampleInterval = const Duration(seconds: 2),
  })  : _ingress = ingress,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _log = Logger('PerformanceMonitor') {
    _frameCollector = FrameCollector(
      onBatch: _sendFrameBatch,
      targetFps: targetFps,
    );
    _memoryCollector = MemoryCollector(
      onSample: _sendMemorySample,
      interval: memorySampleInterval,
    );
    _startupCollector = StartupCollector(onStartup: _sendStartupTiming);
    _startupCollector.markInit();
  }

  static const _uuid = Uuid();

  final EventIngress _ingress;
  final String _sessionId;
  final String _deviceId;
  final Logger _log;
  late final FrameCollector _frameCollector;
  late final MemoryCollector _memoryCollector;
  late final StartupCollector _startupCollector;
  bool _running = false;

  StartupCollector get startup => _startupCollector;

  void start() {
    if (_running) return;
    _running = true;
    _startupCollector.measureFirstFrame();
    _frameCollector.start();
    _memoryCollector.start();
    _log.info('PerformanceMonitor started');
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _frameCollector.flush();
    _frameCollector.stop();
    _memoryCollector.stop();
    _log.info('PerformanceMonitor stopped');
  }

  void markStartup(String label, {DateTime? startedAt}) {
    _startupCollector.report(
      label: label,
      startedAt: startedAt ?? DateTime.now(),
    );
  }

  void dispose() => stop();

  void _sendFrameBatch(FrameBatchEvent batch) {
    _send(PerformanceEventType.frameBatch.toJson(), batch.toJson());
  }

  void _sendMemorySample(MemorySampleEvent sample) {
    _send(PerformanceEventType.memorySample.toJson(), sample.toJson());
  }

  void _sendStartupTiming(StartupTimingEvent event) {
    _send(PerformanceEventType.startupTiming.toJson(), event.toJson());
  }

  void _send(String eventType, Map<String, dynamic> payload) {
    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      module: EventModule.performance,
      eventType: eventType,
      timestamp: DateTime.now(),
      payload: payload,
    );
    _ingress.submit(envelope);
  }
}
