import 'dart:async';
import 'dart:convert';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_connection_record.dart';
import 'database_inspector_repository.dart';
import 'database_query_record.dart';

class SqliteDatabaseInspectorRepository implements DatabaseInspectorRepository {
  SqliteDatabaseInspectorRepository(this._db);

  final Database _db;

  final _queriesController =
      StreamController<List<DatabaseQueryRecord>>.broadcast();
  final _slowQueriesController =
      StreamController<List<DatabaseQueryRecord>>.broadcast();
  final _connectionsController =
      StreamController<List<DatabaseConnectionRecord>>.broadcast();

  String? _watchedSessionId;

  @override
  Stream<List<DatabaseQueryRecord>> watchQueries(String sessionId) {
    _watchedSessionId = sessionId;
    _emitQueries(sessionId);
    return _queriesController.stream;
  }

  @override
  Stream<List<DatabaseQueryRecord>> watchSlowQueries(String sessionId) {
    _emitSlowQueries(sessionId);
    return _slowQueriesController.stream;
  }

  @override
  Stream<List<DatabaseConnectionRecord>> watchConnections(String sessionId) {
    _emitConnections(sessionId);
    return _connectionsController.stream;
  }

  @override
  Future<List<DatabaseQueryRecord>> getQueriesByDatabase(
    String sessionId,
    String databaseId, {
    int limit = 500,
  }) async {
    final rows = await _db.query(
      'db_queries',
      where: 'session_id = ? AND database_id = ?',
      whereArgs: [sessionId, databaseId],
      orderBy: 'started_at DESC',
      limit: limit,
    );
    return rows.map(DatabaseQueryRecord.fromRow).toList();
  }

  @override
  Future<DatabaseSchemaEvent?> getLatestSchema(
      String sessionId, String databaseId) async {
    final rows = await _db.query(
      'db_schemas',
      where: 'session_id = ? AND database_id = ?',
      whereArgs: [sessionId, databaseId],
      orderBy: 'captured_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _rowToSchemaEvent(rows.first);
  }

  @override
  Future<void> insertQuery(DatabaseQueryRecord record) async {
    await _db.insert(
      'db_queries',
      record.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (_watchedSessionId == record.sessionId) {
      _emitQueries(record.sessionId);
      _emitSlowQueries(record.sessionId);
    }
  }

  @override
  Future<void> upsertConnection(DatabaseConnectionRecord record) async {
    await _db.insert(
      'db_connections',
      record.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (_watchedSessionId != null) {
      _emitConnections(_watchedSessionId!);
    }
  }

  @override
  Future<void> saveSchema(DatabaseSchemaEvent event, String deviceId) async {
    await _db.insert('db_schemas', {
      'session_id': event.sessionId,
      'database_id': event.databaseId,
      'captured_at': event.capturedAt.millisecondsSinceEpoch,
      'schema_version': event.schemaVersion,
      'tables_json': json.encode(event.tables.map((t) => t.toJson()).toList()),
      'sdk_version': event.sdkVersion,
    });
  }

  @override
  Future<void> clearSession(String sessionId) async {
    await _db
        .delete('db_queries', where: 'session_id = ?', whereArgs: [sessionId]);
    await _db.delete('db_connections',
        where: 'session_id = ?', whereArgs: [sessionId]);
    await _db
        .delete('db_schemas', where: 'session_id = ?', whereArgs: [sessionId]);
  }

  Future<void> _emitQueries(String sessionId) async {
    final rows = await _db.query(
      'db_queries',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'started_at DESC',
      limit: 1000,
    );
    _queriesController.add(rows.map(DatabaseQueryRecord.fromRow).toList());
  }

  Future<void> _emitSlowQueries(String sessionId) async {
    final rows = await _db.query(
      'db_queries',
      where: "session_id = ? AND slow_query_level != 'normal'",
      whereArgs: [sessionId],
      orderBy: 'duration_ms DESC',
      limit: 500,
    );
    _slowQueriesController.add(rows.map(DatabaseQueryRecord.fromRow).toList());
  }

  Future<void> _emitConnections(String sessionId) async {
    final rows = await _db.query(
      'db_connections',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'connected_at DESC',
    );
    _connectionsController
        .add(rows.map(DatabaseConnectionRecord.fromRow).toList());
  }

  DatabaseSchemaEvent _rowToSchemaEvent(Map<String, Object?> row) {
    final tablesJson =
        json.decode(row['tables_json'] as String) as List<dynamic>;
    final tables = tablesJson
        .map((t) => DatabaseTableSchema.fromJson(t as Map<String, dynamic>))
        .toList();

    return DatabaseSchemaEvent(
      eventId: '',
      sessionId: row['session_id'] as String,
      databaseId: row['database_id'] as String,
      capturedAt: DateTime.fromMillisecondsSinceEpoch(row['captured_at'] as int,
          isUtc: true),
      schemaVersion: row['schema_version'] as int?,
      tables: tables,
      sdkVersion: row['sdk_version'] as String,
      sequence: 0,
    );
  }

  void dispose() {
    _queriesController.close();
    _slowQueriesController.close();
    _connectionsController.close();
  }
}
