import 'dart:async';
import 'dart:collection';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';
import 'package:uuid/uuid.dart';

import '../network/event_sink.dart';
import 'database_capture_config.dart';
import 'database_event_builder.dart';

class DatabaseCapture {
  DatabaseCapture._({
    required DatabaseCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  })  : _config = config,
        _sink = sink,
        _deviceId = deviceId,
        _builder = DatabaseEventBuilder(
          config: config,
          sessionId: sessionId,
          sdkVersion: sdkVersion,
        ),
        _log = Logger('DatabaseCapture');

  static DatabaseCapture? _instance;

  final DatabaseCaptureConfig _config;
  final NetworkEventSink _sink;
  final String _deviceId;
  final DatabaseEventBuilder _builder;
  final Logger _log;
  final Queue<EventEnvelope> _queue = Queue();
  static const _uuid = Uuid();

  int _droppedCount = 0;
  Timer? _flushTimer;

  static void initialize({
    required DatabaseCaptureConfig config,
    required NetworkEventSink sink,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  }) {
    _instance = DatabaseCapture._(
      config: config,
      sink: sink,
      sessionId: sessionId,
      deviceId: deviceId,
      sdkVersion: sdkVersion,
    );
    _instance!._startFlushTimer();
  }

  static DatabaseCapture? get instance => _instance;

  static void dispose() {
    _instance?._flushTimer?.cancel();
    _instance = null;
  }

  void _startFlushTimer() {
    _flushTimer = Timer.periodic(
      Duration(milliseconds: _config.batchMaxAgeMs),
      (_) => _flush(),
    );
  }

  void recordQuery({
    required String databaseId,
    required String rawSql,
    required DateTime startedAt,
    required DateTime completedAt,
    required int durationMs,
    required DatabaseQueryStatus status,
    int? returnedRows,
    int? affectedRows,
    String? errorType,
    String? errorMessage,
    bool inTransaction = false,
    String? correlationId,
    required String adapterName,
  }) {
    if (!_config.captureQueries) return;

    final queryId = _uuid.v4();
    final event = _builder.buildQueryEvent(
      databaseId: databaseId,
      queryId: queryId,
      rawSql: rawSql,
      startedAt: startedAt,
      completedAt: completedAt,
      durationMs: durationMs,
      status: status,
      returnedRows: returnedRows,
      affectedRows: affectedRows,
      errorType: errorType,
      errorMessage: errorMessage,
      inTransaction: inTransaction,
      correlationId: correlationId,
      adapterName: adapterName,
    );

    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: event.sessionId,
      deviceId: _deviceId,
      eventId: event.eventId,
      correlationId: event.correlationId,
      module: EventModule.database,
      eventType: DatabaseEventType.query,
      timestamp: event.startedAt,
      payload: event.toJson(),
    );

    _enqueue(envelope);
  }

  void sendConnectionEvent({
    required String databaseId,
    required String databaseName,
    required String adapterName,
    required String status,
    required String sessionId,
    int? schemaVersion,
  }) {
    final event = DatabaseConnectionEvent(
      eventId: _uuid.v4(),
      sessionId: sessionId,
      deviceId: _deviceId,
      databaseId: databaseId,
      databaseName: databaseName,
      engine: 'sqlite',
      adapterName: adapterName,
      schemaVersion: schemaVersion,
      status: status,
      timestamp: DateTime.now().toUtc(),
      sdkVersion: '0.1.0',
      sequence: 0,
    );

    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: sessionId,
      deviceId: _deviceId,
      eventId: event.eventId,
      module: EventModule.database,
      eventType: DatabaseEventType.connection,
      timestamp: event.timestamp,
      payload: event.toJson(),
    );

    _sink.sendEvent(envelope);
  }

  void sendSchemaEvent(DatabaseSchemaEvent event) {
    final envelope = EventEnvelope(
      protocolVersion: ProtocolVersion.currentString,
      sessionId: event.sessionId,
      deviceId: _deviceId,
      eventId: event.eventId,
      module: EventModule.database,
      eventType: DatabaseEventType.schema,
      timestamp: event.capturedAt,
      payload: event.toJson(),
    );
    _sink.sendEvent(envelope);
  }

  void _enqueue(EventEnvelope envelope) {
    if (_queue.length >= _config.maxQueuedEvents) {
      _queue.removeFirst();
      _droppedCount++;
      if (_droppedCount % 100 == 1) {
        _log.warning('Database event queue full — dropped $_droppedCount events');
      }
    }
    _queue.addLast(envelope);

    if (_queue.length >= _config.batchSize) {
      _flush();
    }
  }

  void _flush() {
    if (_queue.isEmpty) return;
    if (!_sink.isConnected) return;

    while (_queue.isNotEmpty) {
      _sink.sendEvent(_queue.removeFirst());
    }
  }
}
