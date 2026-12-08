import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/scheduler.dart';
import 'package:devlens_protocol/devlens_protocol.dart';

typedef FrameBatchCallback = void Function(FrameBatchEvent batch);

class FrameCollector {
  FrameCollector({
    required FrameBatchCallback onBatch,
    int batchSize = 60,
    int targetFps = 60,
  })  : _onBatch = onBatch,
        _batchSize = batchSize,
        _targetFrameUs = (1000000 / targetFps).round();

  final FrameBatchCallback _onBatch;
  final int _batchSize;
  final int _targetFrameUs;
  final _pending = <FrameTimingData>[];
  bool _active = false;

  void start() {
    if (_active) return;
    _active = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void stop() {
    if (!_active) return;
    _active = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _pending.clear();
  }

  void _onTimings(List<FrameTiming> timings) {
    // Never do expensive work in the timings callback — just buffer the data.
    for (final t in timings) {
      _pending.add(FrameTimingData(
        buildDurationUs: t.buildDuration.inMicroseconds,
        rasterDurationUs: t.rasterDuration.inMicroseconds,
        totalDurationUs: t.totalSpan.inMicroseconds,
        isJanky: t.totalSpan.inMicroseconds > _targetFrameUs,
        vsyncOverheadUs: t.vsyncOverhead.inMicroseconds,
        timestampUs: t.timestampInMicroseconds(FramePhase.rasterFinish),
      ));
    }

    if (_pending.length >= _batchSize) {
      _flush();
    }
  }

  void _flush() {
    if (_pending.isEmpty) return;
    final batch = FrameBatchEvent(
      frames: List.of(_pending),
      batchTimestamp: DateTime.now(),
      targetFrameUs: _targetFrameUs,
    );
    _pending.clear();
    _onBatch(batch);
  }

  void flush() => _flush();
}
