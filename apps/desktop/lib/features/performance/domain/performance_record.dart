import 'package:devlens_protocol/devlens_protocol.dart';

class FrameBatchRecord {
  const FrameBatchRecord({
    required this.id,
    required this.sessionId,
    required this.deviceId,
    required this.batchTimestamp,
    required this.targetFrameUs,
    required this.frames,
  });

  final int id;
  final String sessionId;
  final String deviceId;
  final DateTime batchTimestamp;
  final int targetFrameUs;
  final List<FrameTimingData> frames;

  int get jankyCount => frames.where((f) => f.isJanky).length;

  double get averageFps {
    if (frames.isEmpty) return 0;
    final avgUs = frames.map((f) => f.totalDurationUs).reduce((a, b) => a + b) /
        frames.length;
    return avgUs > 0 ? 1000000 / avgUs : 0;
  }
}

class MemoryRecord {
  const MemoryRecord({
    required this.id,
    required this.sessionId,
    required this.deviceId,
    required this.rssBytes,
    required this.timestamp,
  });

  final int id;
  final String sessionId;
  final String deviceId;
  final int rssBytes;
  final DateTime timestamp;

  double get rssMb => rssBytes / (1024 * 1024);
}

class StartupRecord {
  const StartupRecord({
    required this.id,
    required this.sessionId,
    required this.deviceId,
    required this.label,
    required this.durationMs,
    required this.timestamp,
  });

  final int id;
  final String sessionId;
  final String deviceId;
  final String label;
  final int durationMs;
  final DateTime timestamp;
}
