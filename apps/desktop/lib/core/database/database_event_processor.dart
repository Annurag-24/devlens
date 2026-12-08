import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:logging/logging.dart';

import '../../features/database/domain/database_connection_record.dart';
import '../../features/database/domain/database_inspector_repository.dart';
import '../../features/database/domain/database_query_record.dart';
import '../timeline/timeline_processor.dart';

class DatabaseEventProcessor {
  DatabaseEventProcessor({
    required DatabaseInspectorRepository repository,
    required TimelineProcessor timelineProcessor,
  })  : _repository = repository,
        _timelineProcessor = timelineProcessor;

  final DatabaseInspectorRepository _repository;
  final TimelineProcessor _timelineProcessor;
  final _log = Logger('DatabaseEventProcessor');
  Future<void> process(EventEnvelope envelope) async {
    switch (envelope.eventType) {
      case DatabaseEventType.query:
        await _handleQuery(envelope);
      case DatabaseEventType.connection:
        await _handleConnection(envelope);
      case DatabaseEventType.schema:
        await _handleSchema(envelope);
      default:
        _log.warning('Unknown database event type: ${envelope.eventType}');
    }
  }

  Future<void> _handleQuery(EventEnvelope envelope) async {
    try {
      final event = DatabaseQueryEvent.fromJson(envelope.payload);
      final record =
          DatabaseQueryRecord.fromEventWithDevice(event, envelope.deviceId);
      await _repository.insertQuery(record);
      await _timelineProcessor.onDatabaseQuery(record);
    } catch (e) {
      _log.warning('Failed to process database query event: $e');
    }
  }

  Future<void> _handleConnection(EventEnvelope envelope) async {
    try {
      final event = DatabaseConnectionEvent.fromJson(envelope.payload);
      final record = DatabaseConnectionRecord(
        connectionId: '${event.databaseId}:${event.sessionId}',
        sessionId: event.sessionId,
        deviceId: envelope.deviceId,
        databaseId: event.databaseId,
        databaseName: event.databaseName,
        engine: event.engine,
        adapterName: event.adapterName,
        schemaVersion: event.schemaVersion,
        status: event.status,
        connectedAt: event.timestamp,
        disconnectedAt: event.status == 'disconnected' ? event.timestamp : null,
      );
      await _repository.upsertConnection(record);
    } catch (e) {
      _log.warning('Failed to process database connection event: $e');
    }
  }

  Future<void> _handleSchema(EventEnvelope envelope) async {
    try {
      final event = DatabaseSchemaEvent.fromJson(envelope.payload);
      await _repository.saveSchema(event, envelope.deviceId);
    } catch (e) {
      _log.warning('Failed to process database schema event: $e');
    }
  }
}
