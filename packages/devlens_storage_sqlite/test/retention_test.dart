import 'dart:async';

import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:devlens_storage_sqlite/src/sqlite_event_store.dart';
import 'package:test/test.dart';

import 'helpers/test_db.dart';

EventEnvelope makeEvent(
  String id, {
  String sessionId = 'session-1',
  EventModule module = EventModule.network,
  int timestampMs = 1000,
  int seqNo = 1,
}) =>
    EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: sessionId,
      deviceId: 'dev-1',
      eventId: id,
      module: module,
      eventType: 'test.event',
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestampMs),
      payload: {},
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

  test('retention deletes events older than retentionDays', () async {
    final old = DateTime.now().subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    final recent = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < 5; i++) {
      store.write(makeEvent('old$i', timestampMs: old - i * 1000, seqNo: i + 1));
    }
    for (var i = 0; i < 5; i++) {
      store.write(makeEvent('new$i', timestampMs: recent + i * 1000, seqNo: i + 10));
    }
    await store.drain();
    await store.runRetention(retentionDays: 7, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 5);
  });

  test('retention with retentionDays=0 skips age cleanup', () async {
    final old = DateTime.now().subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    for (var i = 0; i < 5; i++) {
      store.write(makeEvent('old$i', timestampMs: old, seqNo: i + 1));
    }
    await store.drain();
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 5);
  });

  test('per-module cap removes oldest rows first (by timestamp_ms, id ASC)', () async {
    for (var i = 0; i < 55; i++) {
      store.write(makeEvent('n$i',
          module: EventModule.network,
          timestampMs: 1000 + i * 1000,
          seqNo: i + 1));
    }
    await store.drain();
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 50);
    final rows = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='network'");
    expect(rows.first['c'], 50);
    // Oldest 5 by timestamp removed: event_ids n0..n4 should be gone.
    final oldest = await store.db.rawQuery(
        "SELECT event_id FROM events WHERE module='network' ORDER BY timestamp_ms ASC LIMIT 1");
    expect(oldest.first['event_id'], 'n5');
  });

  test('per-module cap with maxRowsPerModule=0 skips cap enforcement', () async {
    for (var i = 0; i < 55; i++) {
      store.write(makeEvent('n$i',
          module: EventModule.network,
          timestampMs: 1000 + i * 1000,
          seqNo: i + 1));
    }
    await store.drain();
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 55);
  });

  test('retention processes batches — large delete does not hold lock indefinitely',
      () async {
    final old = DateTime.now().subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    for (var i = 0; i < 2500; i++) {
      store.write(makeEvent('e$i', timestampMs: old - i, seqNo: i + 1));
    }
    await store.drain();
    await store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 0);
  });

  test('close() waits for in-progress retention before closing DB', () async {
    final old = DateTime.now().subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    for (var i = 0; i < 2500; i++) {
      store.write(makeEvent('e$i', timestampMs: old - i, seqNo: i + 1));
    }
    await store.drain();
    unawaited(store.runRetention(retentionDays: 1, maxRowsPerModule: 0));
    await store.close();
    // If we reach here without "database is closed" error, the test passes.
  });

  test('per-module cap enforced independently per module', () async {
    for (var i = 0; i < 60; i++) {
      store.write(makeEvent('n$i',
          module: EventModule.network,
          timestampMs: 1000 + i * 1000,
          seqNo: i + 1));
      store.write(makeEvent('l$i',
          module: EventModule.logs,
          timestampMs: 1000 + i * 1000,
          seqNo: i + 1));
    }
    await store.drain();
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 50);
    final network = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='network'");
    final logs = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='logs'");
    expect(network.first['c'], 50);
    expect(logs.first['c'], 50);
  });

  test('per-module cap uses timestamp_ms not seq_no — multi-session overlapping seqNos',
      () async {
    // Session A: seqNo 1 with old timestamp; Session B: seqNo 1 with new timestamp.
    // Cap=1 should remove session A's event (older), not session B's.
    final old = DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch;
    final recent = DateTime.now().millisecondsSinceEpoch;
    store.write(makeEvent('old-s1',
        sessionId: 'sessionA',
        module: EventModule.network,
        timestampMs: old,
        seqNo: 1));
    store.write(makeEvent('new-s1',
        sessionId: 'sessionB',
        module: EventModule.network,
        timestampMs: recent,
        seqNo: 1));
    await store.drain();
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 1);
    final rows = await store.db.rawQuery(
        "SELECT event_id FROM events WHERE module='network'");
    expect(rows, hasLength(1));
    expect(rows.first['event_id'], 'new-s1');
  });

  test('concurrent runRetention() calls are serialized — both complete, close() does not throw',
      () async {
    final old = DateTime.now().subtract(const Duration(days: 10)).millisecondsSinceEpoch;
    for (var i = 0; i < 10; i++) {
      store.write(makeEvent('e$i', timestampMs: old - i, seqNo: i + 1));
    }
    await store.drain();
    final f1 = store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    final f2 = store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    await Future.wait([f1, f2]);
    await store.close();
  });
}
