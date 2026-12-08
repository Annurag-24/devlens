import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../../features/performance/data/performance_repository.dart';
import '../../features/performance/domain/performance_record.dart';

class PerformanceEventProcessor {
  PerformanceEventProcessor({required PerformanceRepository repository})
      : _repository = repository;

  final PerformanceRepository _repository;
  final _log = Logger('PerformanceEventProcessor');

  Future<void> process(EventEnvelope envelope) async {
    final eventType = PerformanceEventType.fromString(envelope.eventType);
    switch (eventType) {
      case PerformanceEventType.frameBatch:
        await _processFrameBatch(envelope);
      case PerformanceEventType.memorySample:
        await _processMemorySample(envelope);
      case PerformanceEventType.startupTiming:
        await _processStartupTiming(envelope);
    }
  }

  Future<void> _processFrameBatch(EventEnvelope envelope) async {
    try {
      final event = FrameBatchEvent.fromJson(envelope.payload);
      final record = FrameBatchRecord(
        id: 0,
        sessionId: envelope.sessionId,
        deviceId: envelope.deviceId,
        batchTimestamp: event.batchTimestamp,
        targetFrameUs: event.targetFrameUs,
        frames: event.frames,
      );
      await _repository.insertFrameBatch(record);
    } catch (e) {
      _log.warning('Failed to process frame batch: $e');
    }
  }

  Future<void> _processMemorySample(EventEnvelope envelope) async {
    try {
      final event = MemorySampleEvent.fromJson(envelope.payload);
      final record = MemoryRecord(
        id: 0,
        sessionId: envelope.sessionId,
        deviceId: envelope.deviceId,
        rssBytes: event.rssBytes,
        timestamp: event.timestamp,
      );
      await _repository.insertMemoryRecord(record);
    } catch (e) {
      _log.warning('Failed to process memory sample: $e');
    }
  }

  Future<void> _processStartupTiming(EventEnvelope envelope) async {
    try {
      final event = StartupTimingEvent.fromJson(envelope.payload);
      final record = StartupRecord(
        id: 0,
        sessionId: envelope.sessionId,
        deviceId: envelope.deviceId,
        label: event.label,
        durationMs: event.durationMs,
        timestamp: event.timestamp,
      );
      await _repository.insertStartupRecord(record);
    } catch (e) {
      _log.warning('Failed to process startup timing: $e');
    }
  }
}
