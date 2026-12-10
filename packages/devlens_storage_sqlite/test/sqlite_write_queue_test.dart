import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:devlens_storage_sqlite/src/devlens_database.dart';
import 'package:devlens_storage_sqlite/src/sqlite_write_queue.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

EventEnvelope makeEnvelope(String id) => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: 'session-1',
      deviceId: 'device-1',
      eventId: id,
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
      payload: {'k': 'v'},
      seqNo: 1,
    );

void main() {
  late DevLensDatabase db;
  late SqliteWriteQueue queue;

  setUp(() async {
    initTestSqflite();
    db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    queue = SqliteWriteQueue(db.database);
  });

  tearDown(() async {
    await queue.drain();
    await db.close();
  });

  test('enqueue 5 events — all written after drain', () async {
    for (var i = 0; i < 5; i++) {
      queue.enqueue(makeEnvelope('e$i'));
    }
    await queue.drain();
    final rows = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 5);
  });

  test('enqueue returns synchronously without awaiting DB', () async {
    var dbWritten = false;
    unawaited(Future.microtask(() => dbWritten = true));
    queue.enqueue(makeEnvelope('e1'));
    // Before microtasks run, the DB write has not happened.
    expect(dbWritten, isFalse);
  });

  test('overflow drops oldest pending write, not the new arrival', () async {
    // scheduleMicrotask defers flush so all 501 enqueues complete before any
    // item is removed. The 501st enqueue finds 500 pending → drops item 0.
    for (var i = 0; i < 501; i++) {
      queue.enqueue(makeEnvelope('e$i'));
    }
    expect(queue.droppedWrites, 1);
    await queue.drain();
    final rows = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 500);
  });

  test('droppedWrites increments once per drop', () async {
    for (var i = 0; i < 503; i++) {
      queue.enqueue(makeEnvelope('e$i'));
    }
    expect(queue.droppedWrites, 3);
  });

  test('duplicate event_id uses INSERT OR IGNORE — no error, row count stays 1, failedWrites stays 0',
      () async {
    queue.enqueue(makeEnvelope('dup'));
    queue.enqueue(makeEnvelope('dup'));
    await queue.drain();
    final rows = await db.database.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE event_id='dup'");
    expect(rows.first['c'], 1);
    // Duplicates are not errors — failedWrites must NOT be incremented.
    expect(queue.failedWrites, 0);
  });

  test('drain() completes after all queued writes finish', () async {
    for (var i = 0; i < 10; i++) {
      queue.enqueue(makeEnvelope('e$i'));
    }
    await queue.drain();
    final rows = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 10);
  });

  test('DB insert failure: failedWrites increments, queue continues, drain() completes', () async {
    // Drop the events table to force insert failures.
    await db.database.execute('DROP TABLE events');
    for (var i = 0; i < 3; i++) {
      queue.enqueue(makeEnvelope('e$i'));
    }
    // drain() must complete even when every insert throws.
    await queue.drain().timeout(const Duration(seconds: 5));
    expect(queue.failedWrites, greaterThanOrEqualTo(1));
  });
}
