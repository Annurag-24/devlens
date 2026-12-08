class HeartbeatPing {
  const HeartbeatPing({required this.timestamp});

  factory HeartbeatPing.fromJson(Map<String, dynamic> json) =>
      HeartbeatPing(timestamp: DateTime.parse(json['timestamp'] as String));

  final DateTime timestamp;

  Map<String, dynamic> toJson() =>
      {'timestamp': timestamp.toUtc().toIso8601String()};
}

class HeartbeatPong {
  const HeartbeatPong({required this.timestamp});

  factory HeartbeatPong.fromJson(Map<String, dynamic> json) =>
      HeartbeatPong(timestamp: DateTime.parse(json['timestamp'] as String));

  final DateTime timestamp;

  Map<String, dynamic> toJson() =>
      {'timestamp': timestamp.toUtc().toIso8601String()};
}
