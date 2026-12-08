import 'dart:convert';
import 'package:devlens_protocol/devlens_protocol.dart';

class DatabaseQueryRecord {
  const DatabaseQueryRecord({
    required this.queryId,
    required this.sessionId,
    required this.deviceId,
    required this.databaseId,
    required this.operation,
    this.normalizedSql,
    required this.tableNames,
    required this.startedAt,
    required this.completedAt,
    required this.durationMs,
    required this.status,
    this.returnedRows,
    this.affectedRows,
    this.errorType,
    this.errorMessage,
    required this.inTransaction,
    this.correlationId,
    required this.adapterName,
    required this.sdkVersion,
    required this.sequence,
    required this.slowQueryLevel,
  });

  final String queryId;
  final String sessionId;
  final String deviceId;
  final String databaseId;
  final DatabaseQueryOperation operation;
  final String? normalizedSql;
  final List<String> tableNames;
  final DateTime startedAt;
  final DateTime completedAt;
  final int durationMs;
  final DatabaseQueryStatus status;
  final int? returnedRows;
  final int? affectedRows;
  final String? errorType;
  final String? errorMessage;
  final bool inTransaction;
  final String? correlationId;
  final String adapterName;
  final String sdkVersion;
  final int sequence;
  final SlowQueryLevel slowQueryLevel;

  factory DatabaseQueryRecord.fromEvent(DatabaseQueryEvent event) {
    return DatabaseQueryRecord(
      queryId: event.queryId,
      sessionId: event.sessionId,
      deviceId: event.sessionId,
      databaseId: event.databaseId,
      operation: event.operation,
      normalizedSql: event.normalizedSql,
      tableNames: event.tableNames,
      startedAt: event.startedAt,
      completedAt: event.completedAt,
      durationMs: event.durationMs,
      status: event.status,
      returnedRows: event.returnedRows,
      affectedRows: event.affectedRows,
      errorType: event.errorType,
      errorMessage: event.errorMessage,
      inTransaction: event.inTransaction,
      correlationId: event.correlationId,
      adapterName: event.adapterName,
      sdkVersion: event.sdkVersion,
      sequence: event.sequence,
      slowQueryLevel: event.slowQueryLevel,
    );
  }

  factory DatabaseQueryRecord.fromEventWithDevice(
      DatabaseQueryEvent event, String deviceId) {
    return DatabaseQueryRecord(
      queryId: event.queryId,
      sessionId: event.sessionId,
      deviceId: deviceId,
      databaseId: event.databaseId,
      operation: event.operation,
      normalizedSql: event.normalizedSql,
      tableNames: event.tableNames,
      startedAt: event.startedAt,
      completedAt: event.completedAt,
      durationMs: event.durationMs,
      status: event.status,
      returnedRows: event.returnedRows,
      affectedRows: event.affectedRows,
      errorType: event.errorType,
      errorMessage: event.errorMessage,
      inTransaction: event.inTransaction,
      correlationId: event.correlationId,
      adapterName: event.adapterName,
      sdkVersion: event.sdkVersion,
      sequence: event.sequence,
      slowQueryLevel: event.slowQueryLevel,
    );
  }

  factory DatabaseQueryRecord.fromRow(Map<String, Object?> row) {
    return DatabaseQueryRecord(
      queryId: row['query_id'] as String,
      sessionId: row['session_id'] as String,
      deviceId: row['device_id'] as String,
      databaseId: row['database_id'] as String,
      operation: DatabaseQueryOperation.fromString(row['operation'] as String),
      normalizedSql: row['normalized_sql'] as String?,
      tableNames: List<String>.from(json.decode(row['table_names'] as String)),
      startedAt: DateTime.fromMillisecondsSinceEpoch(row['started_at'] as int,
          isUtc: true),
      completedAt: DateTime.fromMillisecondsSinceEpoch(
          row['completed_at'] as int,
          isUtc: true),
      durationMs: row['duration_ms'] as int,
      status: DatabaseQueryStatus.fromString(row['status'] as String),
      returnedRows: row['returned_rows'] as int?,
      affectedRows: row['affected_rows'] as int?,
      errorType: row['error_type'] as String?,
      errorMessage: row['error_message'] as String?,
      inTransaction: (row['in_transaction'] as int) == 1,
      correlationId: row['correlation_id'] as String?,
      adapterName: row['adapter_name'] as String,
      sdkVersion: row['sdk_version'] as String,
      sequence: row['sequence'] as int,
      slowQueryLevel:
          SlowQueryLevel.fromString(row['slow_query_level'] as String),
    );
  }

  Map<String, Object?> toRow() {
    return {
      'query_id': queryId,
      'session_id': sessionId,
      'device_id': deviceId,
      'database_id': databaseId,
      'operation': operation.name,
      'normalized_sql': normalizedSql,
      'table_names': json.encode(tableNames),
      'started_at': startedAt.millisecondsSinceEpoch,
      'completed_at': completedAt.millisecondsSinceEpoch,
      'duration_ms': durationMs,
      'status': status.name,
      'returned_rows': returnedRows,
      'affected_rows': affectedRows,
      'error_type': errorType,
      'error_message': errorMessage,
      'in_transaction': inTransaction ? 1 : 0,
      'correlation_id': correlationId,
      'adapter_name': adapterName,
      'sdk_version': sdkVersion,
      'sequence': sequence,
      'slow_query_level': slowQueryLevel.name,
    };
  }
}
