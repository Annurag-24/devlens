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

  // ── Query path (Task 5) ──────────────────────────────────────────────────

  @override
  Future<List<EventEnvelope>> query(EventQuery q) => throw UnimplementedError();

  @override
  Future<void> clear({String? sessionId}) => throw UnimplementedError();

  // ── Session lifecycle (Task 6) ───────────────────────────────────────────

  Future<void> openSession(
      String sessionId, String deviceId, String appName, String appVersion) =>
      throw UnimplementedError();

  Future<void> closeSession(String sessionId) => throw UnimplementedError();

  Future<void> closeDanglingSessions() => throw UnimplementedError();

  Future<List<SessionRecord>> listSessions() => throw UnimplementedError();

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

  Future<void> _doRetention(int retentionDays, int maxRowsPerModule) =>
      throw UnimplementedError();
}
