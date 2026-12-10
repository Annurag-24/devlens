import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:devlens_storage_sqlite/src/sqlite_event_store.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

EventEnvelope makeEnvelope(
  String id, {
  String sessionId = 'sessionA',
  EventModule module = EventModule.custom,
  String eventType = 'test.event',
  int seqNo = 1,
  int timestampMs = 1000,
}) =>
    EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: sessionId,
      deviceId: 'dev-1',
      eventId: id,
      module: module,
      eventType: eventType,
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestampMs),
      payload: {'k': 'v'},
      seqNo: seqNo,
    );

void main() {
  late SqliteEventStore store;

  setUp(() async {
    initTestSqflite();
    store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });

  tearDown(() => store.close());

  test('query returns events filtered by sessionId', () async {
    for (var i = 0; i < 5; i++) {
      store.write(makeEnvelope('a$i', sessionId: 'sessionA', seqNo: i + 1));
    }
    for (var i = 0; i < 5; i++) {
      store.write(makeEnvelope('b$i', sessionId: 'sessionB', seqNo: i + 1));
    }
    await store.drain();
    final results = await store.query(const EventQuery(sessionId: 'sessionA', limit: 100));
    expect(results, hasLength(5));
    expect(results.every((e) => e.sessionId == 'sessionA'), isTrue);
  });

  test('query filters by module', () async {
    for (var i = 0; i < 3; i++) {
      store.write(makeEnvelope('n$i', module: EventModule.network, seqNo: i + 1));
    }
    for (var i = 0; i < 2; i++) {
      store.write(makeEnvelope('l$i', module: EventModule.logs, seqNo: i + 10));
    }
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', module: EventModule.network, limit: 100));
    expect(results, hasLength(3));
  });

  test('query filters by eventType', () async {
    store.write(makeEnvelope('r1', eventType: 'network.request', seqNo: 1));
    store.write(makeEnvelope('r2', eventType: 'network.response', seqNo: 2));
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', eventType: 'network.request', limit: 100));
    expect(results.every((e) => e.eventType == 'network.request'), isTrue);
    expect(results, hasLength(1));
  });

  test('query afterSeqNo excludes lower-or-equal seq_no', () async {
    for (var i = 1; i <= 10; i++) {
      store.write(makeEnvelope('e$i', seqNo: i));
    }
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', afterSeqNo: 5, limit: 100));
    expect(results, hasLength(5));
    expect(results.every((e) => (e.seqNo ?? 0) > 5), isTrue);
  });

  test('query ascending=true returns lowest seqNo first', () async {
    for (var i = 1; i <= 5; i++) {
      store.write(makeEnvelope('e$i', seqNo: i));
    }
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 100, ascending: true));
    final seqNos = results.map((e) => e.seqNo ?? 0).toList();
    expect(seqNos, equals([...seqNos]..sort()));
  });

  test('query ascending=false (default) returns highest seqNo first', () async {
    for (var i = 1; i <= 5; i++) {
      store.write(makeEnvelope('e$i', seqNo: i));
    }
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 100, ascending: false));
    final seqNos = results.map((e) => e.seqNo ?? 0).toList();
    expect(seqNos, equals([...seqNos]..sort((a, b) => b.compareTo(a))));
  });

  test('query respects limit', () async {
    for (var i = 1; i <= 10; i++) {
      store.write(makeEnvelope('e$i', seqNo: i));
    }
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 3));
    expect(results, hasLength(3));
  });

  test('afterSeqNo scoped to sessionId — two sessions can share seqNo=1', () async {
    store.write(makeEnvelope('sa1', sessionId: 'sessionA', seqNo: 1));
    store.write(makeEnvelope('sb1', sessionId: 'sessionB', seqNo: 1));
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', afterSeqNo: 0, limit: 100));
    expect(results.every((e) => e.sessionId == 'sessionA'), isTrue);
  });

  test('query deserializes all EventEnvelope fields correctly', () async {
    final original = EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'sessionA',
      deviceId: 'dev-full',
      eventId: 'evt-full',
      correlationId: 'corr-xyz',
      module: EventModule.network,
      eventType: 'network.request',
      timestamp: DateTime.fromMillisecondsSinceEpoch(5555000),
      payload: {'url': 'https://example.com'},
      seqNo: 7,
      truncated: false,
    );
    store.write(original);
    await store.drain();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 1));
    expect(results, hasLength(1));
    final e = results.first;
    expect(e.eventId, original.eventId);
    expect(e.deviceId, original.deviceId);
    expect(e.correlationId, original.correlationId);
    expect(e.module, original.module);
    expect(e.eventType, original.eventType);
    expect(e.timestamp.millisecondsSinceEpoch, original.timestamp.millisecondsSinceEpoch);
    expect(e.truncated, original.truncated);
    expect(e.seqNo, original.seqNo);
    expect(e.payload, equals(original.payload));
  });

  test('clear() without sessionId removes all events', () async {
    for (var i = 0; i < 5; i++) {
      store.write(makeEnvelope('a$i', sessionId: 'sessionA', seqNo: i + 1));
    }
    await store.drain();
    await store.clear();
    final results = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 100));
    expect(results, isEmpty);
  });

  test("clear(sessionId) removes only that session's events", () async {
    for (var i = 0; i < 5; i++) {
      store.write(makeEnvelope('a$i', sessionId: 'sessionA', seqNo: i + 1));
    }
    for (var i = 0; i < 5; i++) {
      store.write(makeEnvelope('b$i', sessionId: 'sessionB', seqNo: i + 1));
    }
    await store.drain();
    await store.clear(sessionId: 'sessionA');
    final resultsA = await store.query(
        const EventQuery(sessionId: 'sessionA', limit: 100));
    final resultsB = await store.query(
        const EventQuery(sessionId: 'sessionB', limit: 100));
    expect(resultsA, isEmpty);
    expect(resultsB, hasLength(5));
  });
}
