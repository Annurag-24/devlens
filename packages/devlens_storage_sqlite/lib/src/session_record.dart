class SessionRecord {
  const SessionRecord({
    required this.sessionId,
    required this.deviceId,
    this.appName,
    this.appVersion,
    required this.startedAt,
    this.endedAt,
  });

  final String sessionId;
  final String deviceId;
  final String? appName;
  final String? appVersion;
  final DateTime startedAt;
  final DateTime? endedAt;

  bool get isActive => endedAt == null;
}
