import 'package:devlens_protocol/devlens_protocol.dart';

class EventQuery {
  const EventQuery({
    required this.sessionId,
    this.module,
    this.eventType,
    this.afterSeqNo,
    required this.limit,
    this.ascending = false,
  });

  final String sessionId;
  final EventModule? module;
  final String? eventType;
  final int? afterSeqNo;
  final int limit;
  final bool ascending;
}

abstract class EventStore {
  void write(EventEnvelope envelope);
  Stream<EventEnvelope> get liveEvents;
  List<EventEnvelope> get snapshot;
  Future<List<EventEnvelope>> query(EventQuery q);
  Future<void> clear({String? sessionId});
}
