import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:devlens_storage_sqlite/src/sqlite_event_store.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

EventEnvelope makeEnvelope(String id, {int seqNo = 1}) => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'session-1',
      deviceId: 'device-1',
      eventId: id,
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
      payload: {'k': 'v'},
      seqNo: seqNo,
    );

EventEnvelope makeFullEnvelope() => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'session-full',
      deviceId: 'device-full',
      eventId: 'evt-full-001',
      correlationId: 'corr-123',
      module: EventModule.network,
      eventType: 'network.request',
      timestamp: DateTime.fromMillisecondsSinceEpoch(9999000),
      payload: {'url': 'https://example.com', 'status': 200},
      seqNo: 42,
      truncated: false,
    );

void main() {
  setUp(initTestSqflite);

  test('write() enqueues event and returns true', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    final result = store.write(makeEnvelope('e1'));
    expect(result, isTrue);
    await store.drain();
    final rows = await store.db.rawQuery('SELECT * FROM events');
    expect(rows, hasLength(1));
    expect(rows.first['event_id'], 'e1');
    await store.close();
  });

  test('write() with duplicate event_id returns true (optimistic), DB has 1 row, failedWrites==0',
      () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    store.write(makeEnvelope('dup'));
    store.write(makeEnvelope('dup'));
    await store.drain();
    final rows = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE event_id='dup'");
    expect(rows.first['c'], 1);
    expect(store.failedWrites, 0);
    await store.close();
  });

  test('enqueue() is equivalent to write()', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    store.enqueue(makeEnvelope('e1'));
    await store.drain();
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 1);
    await store.close();
  });

  test('liveEvents is an empty stream', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    final events = <EventEnvelope>[];
    final sub = store.liveEvents.listen(events.add);
    await Future<void>.delayed(Duration.zero);
    expect(events, isEmpty);
    await sub.cancel();
    await store.close();
  });

  test('snapshot returns empty list', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    store.write(makeEnvelope('e1'));
    await store.drain();
    expect(store.snapshot, isEmpty);
    await store.close();
  });

  test('droppedWrites reflects queue overflow', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath,
        factory: databaseFactoryFfi,
        maxPendingWrites: 2);
    store.write(makeEnvelope('a'));
    store.write(makeEnvelope('b'));
    store.write(makeEnvelope('c'));
    expect(store.droppedWrites, 1);
    await store.close();
  });

  test('close() drains pending writes before closing DB', () async {
    const path = 'close_drain_test.db';
    final store = await SqliteEventStore.open(
        dbPath: path, factory: databaseFactoryFfi);
    for (var i = 0; i < 20; i++) {
      store.write(makeEnvelope('e$i'));
    }
    await store.close();
    // Reopen and verify all 20 rows were written.
    final store2 =
        await SqliteEventStore.open(dbPath: path, factory: databaseFactoryFfi);
    final rows = await store2.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 20);
    await store2.close();
  });

  test('all EventEnvelope fields round-trip through write/read', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    final original = makeFullEnvelope();
    store.write(original);
    await store.drain();
    final rows = await store.db
        .rawQuery('SELECT * FROM events WHERE event_id=?', [original.eventId]);
    expect(rows, hasLength(1));
    final row = rows.first;
    expect(row['session_id'], original.sessionId);
    expect(row['device_id'], original.deviceId);
    expect(row['protocol_version'], original.protocolVersion);
    expect(row['correlation_id'], original.correlationId);
    expect(row['module'], original.module.name);
    expect(row['event_type'], original.eventType);
    expect(row['timestamp_ms'], original.timestamp.millisecondsSinceEpoch);
    expect(row['seq_no'], original.seqNo);
    expect(row['truncated'], original.truncated ? 1 : 0);
    expect(row['byte_size'], original.byteSize);
    await store.close();
  });
}
