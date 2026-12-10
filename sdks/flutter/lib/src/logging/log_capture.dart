import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart' as dart_logging;
import 'package:uuid/uuid.dart';

import 'log_capture_config.dart';
import 'log_redactor.dart';

class LogCapture {
  LogCapture._({
    required LogCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
  })  : _config = config,
        _ingress = ingress,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _redactor = LogRedactor(config),
        _log = dart_logging.Logger('LogCapture');

  static LogCapture? _instance;
  static const _uuid = Uuid();

  final LogCaptureConfig _config;
  final EventIngress _ingress;
  final String _sessionId;
  final String _deviceId;
  final LogRedactor _redactor;
  final dart_logging.Logger _log;
  int _sequenceNumber = 0;

  static void initialize({
    required LogCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
  }) {
    _instance = LogCapture._(
      config: config,
      ingress: ingress,
      sessionId: sessionId,
      deviceId: deviceId,
    );
  }

  static void dispose() {
    _instance = null;
  }

  static LogCapture? get instance => _instance;

  void captureLog({
    required String loggerName,
    required DevLensLogLevel level,
    required String message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, dynamic>? extra,
  }) {
    if (!_config.enabled) return;
    if (level.index < _config.minimumLevel.index) return;
    if (_redactor.isRedactedLogger(loggerName)) return;

    final event = LogEvent(
      logId: _uuid.v4(),
      level: level,
      message: _redactor.redactMessage(message),
      loggerName: loggerName,
      timestamp: DateTime.now(),
      sequenceNumber: ++_sequenceNumber,
      errorMessage: error?.toString(),
      errorStackTrace: _redactor.redactStackTrace(stackTrace?.toString()),
      extra: extra,
    );

    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: _sessionId,
      deviceId: _deviceId,
      eventId: _uuid.v4(),
      module: EventModule.logs,
      eventType: LogEventType.logEmitted.toJson(),
      timestamp: event.timestamp,
      payload: event.toJson(),
    );

    _ingress.submit(envelope);
  }
}
