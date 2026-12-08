import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart' as dart_logging;

import '../log_capture.dart';

class DevLensLoggingAdapter {
  DevLensLoggingAdapter._();

  static StreamSubscription<dart_logging.LogRecord>? _subscription;

  static void attach() {
    _subscription = dart_logging.Logger.root.onRecord.listen((record) {
      LogCapture.instance?.captureLog(
        loggerName: record.loggerName,
        level: _mapLevel(record.level),
        message: record.message,
        error: record.error,
        stackTrace: record.stackTrace,
      );
    });
  }

  static void detach() {
    _subscription?.cancel();
    _subscription = null;
  }

  static DevLensLogLevel _mapLevel(dart_logging.Level level) {
    if (level >= dart_logging.Level.SEVERE) return DevLensLogLevel.error;
    if (level >= dart_logging.Level.WARNING) return DevLensLogLevel.warning;
    if (level >= dart_logging.Level.INFO) return DevLensLogLevel.info;
    if (level >= dart_logging.Level.CONFIG) return DevLensLogLevel.debug;
    return DevLensLogLevel.verbose;
  }
}
