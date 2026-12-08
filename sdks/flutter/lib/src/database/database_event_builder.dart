import 'dart:math' show min;

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:uuid/uuid.dart';

import 'database_capture_config.dart';
import 'sql_normalizer.dart';

class DatabaseEventBuilder {
  DatabaseEventBuilder({
    required DatabaseCaptureConfig config,
    required String sessionId,
    required String sdkVersion,
  })  : _config = config,
        _sessionId = sessionId,
        _sdkVersion = sdkVersion;

  final DatabaseCaptureConfig _config;
  final String _sessionId;
  final String _sdkVersion;
  static const _uuid = Uuid();

  int _sequence = 0;

  DatabaseQueryEvent buildQueryEvent({
    required String databaseId,
    required String queryId,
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
    final operationStr = SqlNormalizer.inferOperation(rawSql);
    final operation = DatabaseQueryOperation.fromString(operationStr);

    String? normalizedSql;
    List<String> tableNames = const [];
    if (_config.captureQueryText) {
      final raw = SqlNormalizer.normalize(rawSql);
      normalizedSql =
          raw.length > _config.maxQueryTextLength ? raw.substring(0, _config.maxQueryTextLength) : raw;
      tableNames = SqlNormalizer.extractTableNames(rawSql);
    }

    final truncatedError = errorMessage?.substring(0, min(errorMessage.length, _config.maxErrorMessageLength));

    final slowLevel = _classifySlowQuery(durationMs);

    return DatabaseQueryEvent(
      eventId: _uuid.v4(),
      sessionId: _sessionId,
      databaseId: databaseId,
      queryId: queryId,
      operation: operation,
      normalizedSql: normalizedSql,
      tableNames: tableNames,
      startedAt: startedAt,
      completedAt: completedAt,
      durationMs: durationMs,
      status: status,
      affectedRows: _config.captureResultMetadata ? affectedRows : null,
      returnedRows: _config.captureResultMetadata ? returnedRows : null,
      errorType: errorType,
      errorMessage: truncatedError,
      inTransaction: inTransaction,
      correlationId: correlationId,
      adapterName: adapterName,
      sdkVersion: _sdkVersion,
      sequence: _sequence++,
      slowQueryLevel: slowLevel,
    );
  }

  SlowQueryLevel _classifySlowQuery(int durationMs) {
    if (durationMs >= _config.verySlowQueryThresholdMs) return SlowQueryLevel.verySlow;
    if (durationMs >= _config.slowQueryThresholdMs) return SlowQueryLevel.slow;
    return SlowQueryLevel.normal;
  }
}
