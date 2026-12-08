class StartupTimingEvent {
  const StartupTimingEvent({
    required this.label,
    required this.durationMs,
    required this.timestamp,
  });

  final String label;
  final int durationMs;
  final DateTime timestamp;

  factory StartupTimingEvent.fromJson(Map<String, dynamic> json) {
    return StartupTimingEvent(
      label: json['label'] as String,
      durationMs: json['durationMs'] as int,
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
    );
  }

  Map<String, dynamic> toJson() => {
        'label': label,
        'durationMs': durationMs,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };
}
