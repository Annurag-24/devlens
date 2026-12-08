import 'dart:async';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/storage/database/app_database.dart';
import 'timeline_event.dart';
import 'timeline_repository.dart';

class SqliteTimelineRepository implements TimelineRepository {
  SqliteTimelineRepository(this._db);

  final AppDatabase _db;
  final _controller = StreamController<List<TimelineEvent>>.broadcast();
  String? _watchedSession;

  @override
  Future<void> insertEvent(TimelineEvent event) async {
    await _db.db.insert('timeline_events', event.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    _notifyIfWatched(event.sessionId);
  }

  @override
  Future<void> insertBatch(List<TimelineEvent> events) async {
    if (events.isEmpty) return;
    final batch = _db.db.batch();
    for (final e in events) {
      batch.insert('timeline_events', e.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    final sessions = events.map((e) => e.sessionId).toSet();
    for (final s in sessions) {
      _notifyIfWatched(s);
    }
  }

  @override
  Future<List<TimelineEvent>> getEvents({
    required String sessionId,
    Set<String>? eventTypeFilter,
    String? correlationId,
    String? searchQuery,
    int limit = 200,
    int offset = 0,
  }) async {
    final where = StringBuffer('session_id = ?');
    final args = <dynamic>[sessionId];

    if (eventTypeFilter != null && eventTypeFilter.isNotEmpty) {
      final placeholders = List.filled(eventTypeFilter.length, '?').join(',');
      where.write(' AND event_type IN ($placeholders)');
      args.addAll(eventTypeFilter);
    }
    if (correlationId != null) {
      where.write(' AND correlation_id = ?');
      args.add(correlationId);
    }
    if (searchQuery != null && searchQuery.isNotEmpty) {
      where.write(' AND (title LIKE ? OR summary LIKE ?)');
      args.add('%$searchQuery%');
      args.add('%$searchQuery%');
    }

    final rows = await _db.db.query(
      'timeline_events',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'timestamp ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(TimelineEvent.fromMap).toList();
  }

  @override
  Future<List<TimelineEvent>> getByCorrelation(
      String correlationId, String sessionId) async {
    final rows = await _db.db.query(
      'timeline_events',
      where: 'correlation_id = ? AND session_id = ?',
      whereArgs: [correlationId, sessionId],
      orderBy: 'timestamp ASC',
    );
    return rows.map(TimelineEvent.fromMap).toList();
  }

  @override
  Future<void> clearSession(String sessionId) async {
    await _db.db.delete(
      'timeline_events',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
    _notifyIfWatched(sessionId);
  }

  @override
  Stream<List<TimelineEvent>> watchEvents({required String sessionId}) {
    _watchedSession = sessionId;
    getEvents(sessionId: sessionId).then(_controller.add);
    return _controller.stream;
  }

  void _notifyIfWatched(String sessionId) {
    if (_watchedSession == sessionId) {
      getEvents(sessionId: sessionId).then(_controller.add);
    }
  }

  void dispose() {
    _controller.close();
  }
}
