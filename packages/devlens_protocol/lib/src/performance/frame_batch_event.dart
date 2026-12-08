import 'frame_timing_data.dart';

class FrameBatchEvent {
  const FrameBatchEvent({
    required this.frames,
    required this.batchTimestamp,
    required this.targetFrameUs,
  });

  final List<FrameTimingData> frames;
  final DateTime batchTimestamp;
  final int targetFrameUs;

  factory FrameBatchEvent.fromJson(Map<String, dynamic> json) {
    return FrameBatchEvent(
      frames: (json['frames'] as List)
          .map((f) => FrameTimingData.fromJson(f as Map<String, dynamic>))
          .toList(),
      batchTimestamp:
          DateTime.fromMillisecondsSinceEpoch(json['batchTimestamp'] as int),
      targetFrameUs: json['targetFrameUs'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'frames': frames.map((f) => f.toJson()).toList(),
        'batchTimestamp': batchTimestamp.millisecondsSinceEpoch,
        'targetFrameUs': targetFrameUs,
      };
}
