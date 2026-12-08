import 'package:devlens_protocol/devlens_protocol.dart';

import 'log_capture.dart';

class DevLensLogger {
  const DevLensLogger(this._name);

  final String _name;

  void verbose(String message,
          {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.verbose, message, error: error, stackTrace: stackTrace, extra: extra);

  void debug(String message,
          {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.debug, message, error: error, stackTrace: stackTrace, extra: extra);

  void info(String message, {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.info, message, error: error, stackTrace: stackTrace, extra: extra);

  void warning(String message,
          {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.warning, message, error: error, stackTrace: stackTrace, extra: extra);

  void error(String message,
          {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.error, message, error: error, stackTrace: stackTrace, extra: extra);

  void fatal(String message,
          {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) =>
      _log(DevLensLogLevel.fatal, message, error: error, stackTrace: stackTrace, extra: extra);

  void _log(DevLensLogLevel level, String message,
      {Object? error, StackTrace? stackTrace, Map<String, dynamic>? extra}) {
    LogCapture.instance?.captureLog(
      loggerName: _name,
      level: level,
      message: message,
      error: error,
      stackTrace: stackTrace,
      extra: extra,
    );
  }
}
