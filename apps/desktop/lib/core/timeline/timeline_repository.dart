import 'timeline_event.dart';

abstract class TimelineRepository {
  Future<void> insertEvent(TimelineEvent event);
  Future<void> insertBatch(List<TimelineEvent> events);
  Future<List<TimelineEvent>> getEvents({
    required String sessionId,
    Set<String>? eventTypeFilter,
    String? correlationId,
    String? searchQuery,
    int limit = 200,
    int offset = 0,
  });
  Future<List<TimelineEvent>> getByCorrelation(
      String correlationId, String sessionId);
  Future<void> clearSession(String sessionId);
  Stream<List<TimelineEvent>> watchEvents({required String sessionId});
}
