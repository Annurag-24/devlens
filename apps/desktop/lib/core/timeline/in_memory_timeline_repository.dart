import 'dart:async';

import 'timeline_event.dart';
import 'timeline_repository.dart';

class InMemoryTimelineRepository implements TimelineRepository {
  final _events = <TimelineEvent>[];
  final _controller = StreamController<List<TimelineEvent>>.broadcast();
  String? _watchedSession;

  @override
  Future<void> insertEvent(TimelineEvent event) async {
    _events.removeWhere((e) => e.id == event.id);
    _events.add(event);
    _notifyIfWatched(event.sessionId);
  }

  @override
  Future<void> insertBatch(List<TimelineEvent> events) async {
    for (final e in events) {
      _events.removeWhere((x) => x.id == e.id);
      _events.add(e);
    }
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
    var result = _events.where((e) => e.sessionId == sessionId);
    if (eventTypeFilter != null && eventTypeFilter.isNotEmpty) {
      result = result.where((e) => eventTypeFilter.contains(e.eventType));
    }
    if (correlationId != null) {
      result = result.where((e) => e.correlationId == correlationId);
    }
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      result = result.where((e) =>
          e.title.toLowerCase().contains(q) ||
          e.summary.toLowerCase().contains(q));
    }
    final sorted = result.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sorted.skip(offset).take(limit).toList();
  }

  @override
  Future<List<TimelineEvent>> getByCorrelation(
      String correlationId, String sessionId) async {
    return _events
        .where(
            (e) => e.correlationId == correlationId && e.sessionId == sessionId)
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  @override
  Future<void> clearSession(String sessionId) async {
    _events.removeWhere((e) => e.sessionId == sessionId);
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
