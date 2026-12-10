import 'dart:async';

import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import 'database_capture_config.dart';
import 'database_event_builder.dart';

class DatabaseCapture {
  DatabaseCapture._({
    required DatabaseCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  })  : _config = config,
        _ingress = ingress,
        _deviceId = deviceId,
        _builder = DatabaseEventBuilder(
          config: config,
          sessionId: sessionId,
          sdkVersion: sdkVersion,
        );

  static DatabaseCapture? _instance;

  final DatabaseCaptureConfig _config;
  final EventIngress _ingress;
  final String _deviceId;
  final DatabaseEventBuilder _builder;
  static const _uuid = Uuid();

  Timer? _flushTimer;

  static void initialize({
    required DatabaseCaptureConfig config,
    required EventIngress ingress,
    required String sessionId,
    required String deviceId,
    required String sdkVersion,
  }) {
    _instance = DatabaseCapture._(
      config: config,
      ingress: ingress,
      sessionId: sessionId,
      deviceId: deviceId,
      sdkVersion: sdkVersion,
    );
  }

  static DatabaseCapture? get instance => _instance;

  static void dispose() {
    _instance?._flushTimer?.cancel();
    _instance = null;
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

    _ingress.submit(envelope);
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

    _ingress.submit(envelope);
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
    _ingress.submit(envelope);
  }
}
