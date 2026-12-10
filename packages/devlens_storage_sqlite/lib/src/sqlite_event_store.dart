import 'dart:convert';

import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:sqflite_common/sqflite.dart';

import 'devlens_database.dart';
import 'session_record.dart';
import 'sqlite_write_queue.dart';

class SqliteEventStore implements EventStore {
  SqliteEventStore._({required DevLensDatabase db, required SqliteWriteQueue queue})
      : _db = db,
        _queue = queue;

  static Future<SqliteEventStore> open({
    required String dbPath,
    DatabaseFactory? factory,
    int maxPendingWrites = 500,
  }) async {
    final db = await DevLensDatabase.open(dbPath, factory: factory);
    final queue = SqliteWriteQueue(db.database, maxPending: maxPendingWrites);
    return SqliteEventStore._(db: db, queue: queue);
  }

  final DevLensDatabase _db;
  final SqliteWriteQueue _queue;
  Future<void>? _retentionFuture;

  Database get db => _db.database;
  String get dbPath => _db.database.path;
  int get droppedWrites => _queue.droppedWrites;
  int get failedWrites => _queue.failedWrites;

  void enqueue(EventEnvelope e) => _queue.enqueue(e);

  @override
  bool write(EventEnvelope e) {
    _queue.enqueue(e);
    return true;
  }

  @override
  Stream<EventEnvelope> get liveEvents => const Stream.empty();

  @override
  List<EventEnvelope> get snapshot => const [];

  Future<void> drain() => _queue.drain();

  Future<void> close() async {
    await _queue.drain();
    try {
      await _retentionFuture;
    } catch (_) {}
    await _db.close();
  }

  // ── Query path ───────────────────────────────────────────────────────────

  @override
  Future<List<EventEnvelope>> query(EventQuery q) async {
    final where = StringBuffer('session_id = ?');
    final args = <dynamic>[q.sessionId];

    if (q.module != null) {
      where.write(' AND module = ?');
      args.add(q.module!.name);
    }
    if (q.eventType != null) {
      where.write(' AND event_type = ?');
      args.add(q.eventType);
    }
    if (q.afterSeqNo != null) {
      where.write(' AND seq_no > ?');
      args.add(q.afterSeqNo);
    }

    final order = q.ascending ? 'ASC' : 'DESC';
    final rows = await _db.database.rawQuery(
      'SELECT * FROM events WHERE $where ORDER BY seq_no $order LIMIT ?',
      [...args, q.limit],
    );
    return rows.map(_rowToEnvelope).toList();
  }

  @override
  Future<void> clear({String? sessionId}) async {
    if (sessionId != null) {
      await _db.database.delete('events', where: 'session_id = ?', whereArgs: [sessionId]);
    } else {
      await _db.database.delete('events');
    }
  }

  static EventEnvelope _rowToEnvelope(Map<String, dynamic> row) => EventEnvelope(
        protocolVersion: row['protocol_version'] as String,
        sessionId: row['session_id'] as String,
        deviceId: row['device_id'] as String,
        eventId: row['event_id'] as String,
        correlationId: row['correlation_id'] as String?,
        module: EventModule.fromString(row['module'] as String),
        eventType: row['event_type'] as String,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(row['timestamp_ms'] as int),
        payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
        seqNo: row['seq_no'] as int?,
        truncated: (row['truncated'] as int) != 0,
      );

  // ── Session lifecycle ────────────────────────────────────────────────────

  Future<void> openSession(
      String sessionId, String deviceId, String appName, String appVersion) async {
    await _db.database.insert('sessions', {
      'session_id': sessionId,
      'device_id': deviceId,
      'app_name': appName,
      'app_version': appVersion,
      'started_at': DateTime.now().millisecondsSinceEpoch,
      'ended_at': null,
    });
  }

  Future<void> closeSession(String sessionId) async {
    await _db.database.update(
      'sessions',
      {'ended_at': DateTime.now().millisecondsSinceEpoch},
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> closeDanglingSessions() async {
    await _db.database.update(
      'sessions',
      {'ended_at': DateTime.now().millisecondsSinceEpoch},
      where: 'ended_at IS NULL',
    );
  }

  Future<List<SessionRecord>> listSessions() async {
    final rows = await _db.database.rawQuery(
        'SELECT * FROM sessions ORDER BY started_at DESC');
    return rows.map((r) => SessionRecord(
          sessionId: r['session_id'] as String,
          deviceId: r['device_id'] as String,
          appName: r['app_name'] as String?,
          appVersion: r['app_version'] as String?,
          startedAt: DateTime.fromMillisecondsSinceEpoch(r['started_at'] as int),
          endedAt: r['ended_at'] == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(r['ended_at'] as int),
        )).toList();
  }

  // ── Retention (Task 7) ───────────────────────────────────────────────────

  Future<void> runRetention({
    required int retentionDays,
    required int maxRowsPerModule,
  }) {
    _retentionFuture = (_retentionFuture ?? Future<void>.value())
        .then((_) => _doRetention(retentionDays, maxRowsPerModule))
        .catchError((Object e, StackTrace st) {});
    return _retentionFuture!;
  }

  Future<void> _doRetention(int retentionDays, int maxRowsPerModule) async {
    if (retentionDays > 0) {
      final cutoff = DateTime.now()
          .subtract(Duration(days: retentionDays))
          .millisecondsSinceEpoch;
      var deleted = 0;
      do {
        deleted = await _db.database.rawDelete(
          'DELETE FROM events WHERE id IN '
          '(SELECT id FROM events WHERE timestamp_ms < ? LIMIT 1000)',
          [cutoff],
        );
      } while (deleted > 0);
    }

    if (maxRowsPerModule > 0) {
      final modules = await _db.database
          .rawQuery('SELECT DISTINCT module FROM events');
      for (final row in modules) {
        final module = row['module'] as String;
        final count = (await _db.database.rawQuery(
                'SELECT COUNT(*) as c FROM events WHERE module = ?',
                [module]))
            .first['c'] as int;
        final excess = count - maxRowsPerModule;
        if (excess <= 0) continue;
        var remaining = excess;
        while (remaining > 0) {
          final batch = remaining < 1000 ? remaining : 1000;
          await _db.database.rawDelete(
            'DELETE FROM events WHERE id IN '
            '(SELECT id FROM events WHERE module = ? '
            'ORDER BY timestamp_ms ASC, id ASC LIMIT ?)',
            [module, batch],
          );
          remaining -= batch;
        }
      }
    }
  }
}
