import 'package:logging/logging.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show Database;

import 'database/app_database.dart';

class StorageStats {
  const StorageStats({
    required this.totalSessions,
    required this.oldestSessionAt,
    required this.networkRecordCount,
    required this.logCount,
    required this.dbQueryCount,
  });

  final int totalSessions;
  final DateTime? oldestSessionAt;
  final int networkRecordCount;
  final int logCount;
  final int dbQueryCount;
}

class SessionRetentionService {
  SessionRetentionService({required AppDatabase database, required Logger log})
      : _db = database.db,
        _log = log;

  final Database _db;
  final Logger _log;

  Future<StorageStats> getStats() async {
    final total = await _countTable('sessions');

    final oldestResult =
        await _db.rawQuery('SELECT MIN(started_at) as t FROM sessions');
    final oldestMs =
        oldestResult.isNotEmpty ? oldestResult.first['t'] as int? : null;
    final oldest =
        oldestMs != null ? DateTime.fromMillisecondsSinceEpoch(oldestMs) : null;

    return StorageStats(
      totalSessions: total,
      oldestSessionAt: oldest,
      networkRecordCount: await _countTable('network_records'),
      logCount: await _countTable('logs'),
      dbQueryCount: await _countTable('db_queries'),
    );
  }

  Future<int> pruneOldSessions({required int maxSessions}) async {
    final total = await _countTable('sessions');
    if (total <= maxSessions) return 0;

    final excess = total - maxSessions;
    final oldest = await _db.query(
      'sessions',
      columns: ['session_id'],
      orderBy: 'started_at ASC',
      limit: excess,
    );

    final ids = oldest.map((r) => r['session_id'] as String).toList();
    if (ids.isEmpty) return 0;

    await _deleteSessionsCascade(ids);
    _log.info(
        'Pruned $excess old sessions to enforce retention limit of $maxSessions');
    return excess;
  }

  Future<void> deleteSession(String sessionId) async {
    await _deleteSessionsCascade([sessionId]);
    _log.info('Deleted session $sessionId');
  }

  Future<int> _countTable(String table) async {
    final result = await _db.rawQuery('SELECT COUNT(*) as c FROM $table');
    return result.isNotEmpty ? (result.first['c'] as int? ?? 0) : 0;
  }

  Future<void> _deleteSessionsCascade(List<String> sessionIds) async {
    if (sessionIds.isEmpty) return;

    final placeholders = sessionIds.map((_) => '?').join(',');

    await _db.transaction((txn) async {
      await txn.rawDelete(
          'DELETE FROM network_records WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM logs WHERE session_id IN ($placeholders)', sessionIds);
      await txn.rawDelete(
          'DELETE FROM frame_metrics WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM memory_metrics WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM startup_metrics WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM timeline_events WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM db_connections WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM db_queries WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM db_schemas WHERE session_id IN ($placeholders)',
          sessionIds);
      await txn.rawDelete(
          'DELETE FROM sessions WHERE session_id IN ($placeholders)',
          sessionIds);
    });
  }
}
