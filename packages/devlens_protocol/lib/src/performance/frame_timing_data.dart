class FrameTimingData {
  const FrameTimingData({
    required this.buildDurationUs,
    required this.rasterDurationUs,
    required this.totalDurationUs,
    required this.isJanky,
    required this.vsyncOverheadUs,
    required this.timestampUs,
  });

  final int buildDurationUs;
  final int rasterDurationUs;
  final int totalDurationUs;
  final bool isJanky;
  final int vsyncOverheadUs;
  final int timestampUs;

  factory FrameTimingData.fromJson(Map<String, dynamic> json) {
    return FrameTimingData(
      buildDurationUs: json['buildDurationUs'] as int,
      rasterDurationUs: json['rasterDurationUs'] as int,
      totalDurationUs: json['totalDurationUs'] as int,
      isJanky: json['isJanky'] as bool,
      vsyncOverheadUs: json['vsyncOverheadUs'] as int,
      timestampUs: json['timestampUs'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'buildDurationUs': buildDurationUs,
        'rasterDurationUs': rasterDurationUs,
        'totalDurationUs': totalDurationUs,
        'isJanky': isJanky,
        'vsyncOverheadUs': vsyncOverheadUs,
        'timestampUs': timestampUs,
      };
}
