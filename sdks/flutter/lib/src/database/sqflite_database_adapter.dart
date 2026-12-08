import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../devlens.dart';
import 'database_adapter.dart';
import 'database_capture.dart';
import 'database_capture_config.dart';

/// Adapter that wraps a sqflite [Database] and routes all operations
/// through DevLens capture. The original database behavior is preserved:
/// return values, exceptions, and transaction semantics are unchanged.
///
/// Only explicitly registered operations are captured — arbitrary SQLite
/// activity from other connections is not monitored.
class SqfliteDatabaseAdapter implements DatabaseAdapter {
  SqfliteDatabaseAdapter(
    this._db, {
    required String databaseId,
    DatabaseCaptureConfig? config,
  })  : _databaseId = databaseId,
        _config = config ?? const DatabaseCaptureConfig();

  final Database _db;
  final String _databaseId;
  final DatabaseCaptureConfig _config;
  static const _uuid = Uuid();

  static const _adapterName = 'sqflite';

  @override
  String get adapterName => _adapterName;

  @override
  String get databaseId => _databaseId;

  @override
  Future<void> close() => _db.close();

  Future<T> _record<T>({
    required String sql,
    required Future<T> Function() execute,
    int? affectedRows,
    int? returnedRows,
  }) async {
    final capture = DatabaseCapture.instance;
    if (capture == null || !_config.captureQueries) return execute();

    final startedAt = DateTime.now().toUtc();
    final sw = Stopwatch()..start();

    try {
      final result = await execute();
      sw.stop();

      int? rows = returnedRows;
      if (rows == null && result is List) rows = result.length;

      capture.recordQuery(
        databaseId: _databaseId,
        rawSql: sql,
        startedAt: startedAt,
        completedAt: DateTime.now().toUtc(),
        durationMs: sw.elapsedMilliseconds,
        status: DatabaseQueryStatus.success,
        returnedRows: rows,
        correlationId: DevLens.activeCorrelationId,
        adapterName: _adapterName,
      );
      return result;
    } catch (e) {
      sw.stop();
      capture.recordQuery(
        databaseId: _databaseId,
        rawSql: sql,
        startedAt: startedAt,
        completedAt: DateTime.now().toUtc(),
        durationMs: sw.elapsedMilliseconds,
        status: DatabaseQueryStatus.error,
        errorType: e.runtimeType.toString(),
        errorMessage: e.toString(),
        correlationId: DevLens.activeCorrelationId,
        adapterName: _adapterName,
      );
      rethrow;
    }
  }

  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) {
    final sql = 'SELECT ${columns?.join(', ') ?? '*'} FROM $table'
        '${where != null ? ' WHERE $where' : ''}';
    return _record(
      sql: sql,
      execute: () => _db.query(
        table,
        distinct: distinct,
        columns: columns,
        where: where,
        whereArgs: whereArgs,
        groupBy: groupBy,
        having: having,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      ),
    );
  }

  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) {
    return _record(sql: sql, execute: () => _db.rawQuery(sql, arguments));
  }

  Future<int> insert(String table, Map<String, Object?> values,
      {ConflictAlgorithm? conflictAlgorithm}) {
    return _record(
      sql: 'INSERT INTO $table VALUES (?)',
      execute: () => _db.insert(table, values, conflictAlgorithm: conflictAlgorithm),
      affectedRows: 1,
    );
  }

  Future<int> rawInsert(String sql, [List<Object?>? arguments]) {
    return _record(sql: sql, execute: () => _db.rawInsert(sql, arguments), affectedRows: 1);
  }

  Future<int> update(String table, Map<String, Object?> values,
      {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) {
    return _record(
      sql: 'UPDATE $table SET ?${where != null ? ' WHERE $where' : ''}',
      execute: () =>
          _db.update(table, values, where: where, whereArgs: whereArgs, conflictAlgorithm: conflictAlgorithm),
    );
  }

  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) {
    return _record(sql: sql, execute: () => _db.rawUpdate(sql, arguments));
  }

  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) {
    return _record(
      sql: 'DELETE FROM $table${where != null ? ' WHERE $where' : ''}',
      execute: () => _db.delete(table, where: where, whereArgs: whereArgs),
    );
  }

  Future<int> rawDelete(String sql, [List<Object?>? arguments]) {
    return _record(sql: sql, execute: () => _db.rawDelete(sql, arguments));
  }

  Future<void> execute(String sql, [List<Object?>? arguments]) {
    return _record(sql: sql, execute: () => _db.execute(sql, arguments));
  }

  @override
  Future<DatabaseSchemaEvent> collectSchema({
    required String sessionId,
    required String sdkVersion,
  }) async {
    final tables = <DatabaseTableSchema>[];

    final masterRows = await _db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );

    for (final row in masterRows) {
      final tableName = row['name'] as String;
      final colRows = await _db.rawQuery('PRAGMA table_info(?)', [tableName]);
      final columns = colRows.map((c) {
        return DatabaseColumnSchema(
          name: c['name'] as String,
          declaredType: c['type'] as String? ?? '',
          isNullable: (c['notnull'] as int? ?? 0) == 0,
          isPrimaryKey: (c['pk'] as int? ?? 0) > 0,
          defaultValue: c['dflt_value'] as String?,
        );
      }).toList();

      final idxListRows = await _db.rawQuery('PRAGMA index_list(?)', [tableName]);
      final indexes = <DatabaseIndexSchema>[];
      for (final idxRow in idxListRows) {
        final idxName = idxRow['name'] as String;
        final isUnique = (idxRow['unique'] as int? ?? 0) == 1;
        final idxInfoRows = await _db.rawQuery('PRAGMA index_info(?)', [idxName]);
        final cols = idxInfoRows.map((r) => r['name'] as String).toList();
        indexes.add(DatabaseIndexSchema(name: idxName, isUnique: isUnique, columns: cols));
      }

      tables.add(DatabaseTableSchema(name: tableName, columns: columns, indexes: indexes));
    }

    return DatabaseSchemaEvent(
      eventId: _uuid.v4(),
      sessionId: sessionId,
      databaseId: _databaseId,
      capturedAt: DateTime.now().toUtc(),
      tables: tables,
      sdkVersion: sdkVersion,
      sequence: 0,
    );
  }
}
