import 'package:devlens_protocol/devlens_protocol.dart';

class DevLensLogRecord {
  const DevLensLogRecord({
    required this.logId,
    required this.sessionId,
    required this.deviceId,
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
  final String sessionId;
  final String deviceId;
  final DevLensLogLevel level;
  final String message;
  final String loggerName;
  final DateTime timestamp;
  final int sequenceNumber;
  final String? errorMessage;
  final String? errorStackTrace;
  final Map<String, dynamic>? extra;

  static DevLensLogRecord fromEvent(
    LogEvent event, {
    required String sessionId,
    required String deviceId,
  }) {
    return DevLensLogRecord(
      logId: event.logId,
      sessionId: sessionId,
      deviceId: deviceId,
      level: event.level,
      message: event.message,
      loggerName: event.loggerName,
      timestamp: event.timestamp,
      sequenceNumber: event.sequenceNumber,
      errorMessage: event.errorMessage,
      errorStackTrace: event.errorStackTrace,
      extra: event.extra,
    );
  }
}
