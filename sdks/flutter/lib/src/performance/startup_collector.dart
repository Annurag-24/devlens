import 'package:flutter/scheduler.dart';
import 'package:devlens_protocol/devlens_protocol.dart';

typedef StartupCallback = void Function(StartupTimingEvent event);

class StartupCollector {
  StartupCollector({required StartupCallback onStartup}) : _onStartup = onStartup;

  final StartupCallback _onStartup;
  DateTime? _initTime;

  void markInit() {
    _initTime = DateTime.now();
  }

  void measureFirstFrame({String label = 'first_frame'}) {
    final start = _initTime ?? DateTime.now();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final duration = DateTime.now().difference(start);
      _onStartup(StartupTimingEvent(
        label: label,
        durationMs: duration.inMilliseconds,
        timestamp: DateTime.now(),
      ));
    });
  }

  void report({required String label, required DateTime startedAt}) {
    final duration = DateTime.now().difference(startedAt);
    _onStartup(StartupTimingEvent(
      label: label,
      durationMs: duration.inMilliseconds,
      timestamp: DateTime.now(),
    ));
  }
}
