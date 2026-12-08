import 'log_level.dart';

class LogEvent {
  const LogEvent({
    required this.logId,
    required this.level,
    required this.message,
    required this.loggerName,
    required this.timestamp,
    required this.sequenceNumber,
    this.errorMessage,
    this.errorStackTrace,
    this.extra,
  });

  final String logId;
  final DevLensLogLevel level;
  final String message;
  final String loggerName;
  final DateTime timestamp;
  final int sequenceNumber;
  final String? errorMessage;
  final String? errorStackTrace;
  final Map<String, dynamic>? extra;

  Map<String, dynamic> toJson() => {
        'logId': logId,
        'level': level.toJson(),
        'message': message,
        'loggerName': loggerName,
        'timestamp': timestamp.toIso8601String(),
        'sequenceNumber': sequenceNumber,
        if (errorMessage != null) 'errorMessage': errorMessage,
        if (errorStackTrace != null) 'errorStackTrace': errorStackTrace,
        if (extra != null) 'extra': extra,
      };

  factory LogEvent.fromJson(Map<String, dynamic> json) {
    return LogEvent(
      logId: json['logId'] as String,
      level: DevLensLogLevelJson.fromJson(json['level'] as String),
      message: json['message'] as String,
      loggerName: json['loggerName'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      sequenceNumber: json['sequenceNumber'] as int,
      errorMessage: json['errorMessage'] as String?,
      errorStackTrace: json['errorStackTrace'] as String?,
      extra: json['extra'] as Map<String, dynamic>?,
    );
  }
}
