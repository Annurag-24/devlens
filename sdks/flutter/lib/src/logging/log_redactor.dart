import 'log_capture_config.dart';

class LogRedactor {
  const LogRedactor(this._config);

  final LogCaptureConfig _config;

  String redactMessage(String message) {
    if (message.length > _config.maxMessageLength) {
      return '${message.substring(0, _config.maxMessageLength)}[truncated]';
    }
    return message;
  }

  bool isRedactedLogger(String loggerName) {
    return _config.redactedLoggerNames.contains(loggerName);
  }

  String? redactStackTrace(String? stackTrace) {
    if (!_config.captureStackTraces) return null;
    return stackTrace;
  }
}
