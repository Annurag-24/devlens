class MemorySampleEvent {
  const MemorySampleEvent({
    required this.rssBytes,
    required this.timestamp,
  });

  final int rssBytes;
  final DateTime timestamp;

  factory MemorySampleEvent.fromJson(Map<String, dynamic> json) {
    return MemorySampleEvent(
      rssBytes: json['rssBytes'] as int,
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
    );
  }

  Map<String, dynamic> toJson() => {
        'rssBytes': rssBytes,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };
}
