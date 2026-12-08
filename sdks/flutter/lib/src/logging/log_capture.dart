import 'dart:collection';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart' as dart_logging;
import 'package:uuid/uuid.dart';

import '../network/event_sink.dart';
import 'log_capture_config.dart';
import 'log_redactor.dart';

class LogCapture {
  LogCapture._({
    required LogCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
  })  : _config = config,
        _sink = sink,
        _sessionId = sessionId,
        _deviceId = deviceId,
        _redactor = LogRedactor(config),
        _log = dart_logging.Logger('LogCapture');

  static LogCapture? _instance;
  static const int _maxQueueSize = 1000;
  static const _uuid = Uuid();

  final LogCaptureConfig _config;
  final NetworkEventSink _sink;
  final String _sessionId;
  final String _deviceId;
  final LogRedactor _redactor;
  final dart_logging.Logger _log;
  final Queue<EventEnvelope> _queue = Queue();
  int _sequenceNumber = 0;

  static void initialize({
    required LogCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
  }) {
    _instance = LogCapture._(
      config: config,
      sink: sink,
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

    _enqueue(envelope);
  }

  void _enqueue(EventEnvelope envelope) {
    if (_sink.isConnected) {
      _drainQueue();
      _sink.sendEvent(envelope);
      return;
    }
    if (_queue.length >= _maxQueueSize) {
      _queue.removeFirst();
      _log.fine('Log event queue full — dropped oldest event');
    }
    _queue.add(envelope);
  }

  void _drainQueue() {
    while (_queue.isNotEmpty && _sink.isConnected) {
      _sink.sendEvent(_queue.removeFirst());
    }
  }
}
