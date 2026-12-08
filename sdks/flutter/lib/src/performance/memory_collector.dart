import 'dart:async';
import 'dart:io';
import 'package:devlens_protocol/devlens_protocol.dart';

typedef MemorySampleCallback = void Function(MemorySampleEvent sample);

class MemoryCollector {
  MemoryCollector({
    required MemorySampleCallback onSample,
    Duration interval = const Duration(seconds: 2),
  })  : _onSample = onSample,
        _interval = interval;

  final MemorySampleCallback _onSample;
  final Duration _interval;
  Timer? _timer;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => _sample());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _sample() {
    int rss = 0;
    try {
      rss = ProcessInfo.currentRss;
    } catch (_) {
      // CPU/memory APIs not available on this platform — emit zero.
    }
    _onSample(MemorySampleEvent(
      rssBytes: rss,
      timestamp: DateTime.now(),
    ));
  }
}
