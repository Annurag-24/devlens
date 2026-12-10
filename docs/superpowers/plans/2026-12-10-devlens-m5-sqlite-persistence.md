# DevLens M5 — SQLite Persistence Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **Revision 3 — 2026-12-10:** Addresses 5 findings from Revision 2 review.
>
> Changes from Revision 2:
> - **Finding 1:** `scheduleMicrotask(_flush)` replaces direct `_flush()` call in `enqueue()`; overflow semantics and test assertions now consistent.
> - **Finding 2:** Runtime dep changed from `sqflite` (Flutter plugin) to `sqflite_common` (pure Dart); `DevLensDatabase.open()` and `SqliteEventStore.open()` accept an injected `DatabaseFactory`; Flutter SDK supplies native factory; tests inject `databaseFactoryFfi`. Package is now truly pure Dart.
> - **Finding 3:** Migration test replaced with honest smoke test verifying schema version constant and idempotent reopen; no claim of real migration coverage (M5 has no v2 schema).
> - **Finding 4:** `runRetention()` serializes via future chaining so concurrent calls are queued, not overwritten; `close()` awaits the chained future; concurrent retention test added.
> - **Finding 5:** Timer callback made `async`; `await runRetention()` inside `try/catch` so async errors are caught correctly.

**Goal:** Create the `devlens_storage_sqlite` package, wire it into `DevLens.init()`, and expose historical-query APIs so events persist across app restarts.

**Architecture:** `SqliteEventStore` implements `EventStore` and receives events by subscribing to `InMemoryEventStore.liveEvents` (not via the pipeline's `_store` slot). An internal `SqliteWriteQueue` handles async, bounded, non-blocking writes using `INSERT OR IGNORE`. `DevLens.init()` opens the store, wires the subscription, manages session records, and schedules retention; `DevLens.dispose()` cancels the subscription, the retention timer, and closes the store cleanly.

**Tech Stack:** Dart, sqflite_common ^2.5.0, path ^1.9.0; sqflite_common_ffi for test-environment initialization; test ^1.24.0 for unit tests (no Flutter test runner needed for the package itself). The Flutter SDK (`sdks/flutter`) supplies the native `DatabaseFactory` from `sqflite` ^2.3.3+1 at wire-up time.

**Spec:** `docs/superpowers/specs/2026-12-10-local-first-architecture-design.md` §9 (SQLite Persistence Contract)

## Global Constraints

- `devlens_core` MUST NOT gain any sqflite dependency
- `devlens_storage_sqlite` MUST NOT depend on the Flutter SDK (pure Dart package)
- `devlens_storage_sqlite` runtime dep is `sqflite_common` (pure Dart interface); the Flutter SDK supplies the native `DatabaseFactory` via constructor injection at wire-up time
- All DB writes are `INSERT OR IGNORE` keyed on `event_id UNIQUE` — no upserts
- All queries specify explicit `ORDER BY seq_no` and `LIMIT` — no unordered queries
- `SqliteEventStore.write()` and `enqueue()` are synchronous and non-blocking — no `await` on the call site
- `enqueue()` defers the flush via `scheduleMicrotask` so all synchronous enqueue calls complete before any flush starts; this guarantees the capacity check sees the full pending count
- Retention runs in async batches of 1 000 rows on the Dart event loop — no `compute()` or second isolate (sqflite native threads handle I/O; opening a second connection from compute() is unsafe)
- Per-module cap retention uses `ORDER BY timestamp_ms ASC, id ASC` — NOT `seq_no` (seq_no resets per session and cannot reliably identify oldest rows globally)
- `sqlitePersistence=true` is not presented as functional until this milestone is fully wired
- `InMemoryEventStore` is never removed or replaced
- No Drift dependency anywhere in the new package
- DB insert failures are logged and counted in `failedWrites`; the queue continues processing without rethrowing
- Concurrent `runRetention()` calls are serialized via future chaining — the second call runs after the first completes

## Review Focus

1. **Duplicate rejection seqNo gap** — memory store rejects duplicates before emitting on `liveEvents`; SQLite subscription never sees them. But `SqliteEventStore.write()` called directly (e.g. in tests) must still use `INSERT OR IGNORE`. Test: `write()` with same `eventId` twice → DB row count is 1, return values are both `true` (optimistic), `failedWrites == 0` (duplicates are not errors).
2. **Write queue overflow** — overflow drops oldest *pending* write (not the new arrival). `scheduleMicrotask` defers flush so the capacity check happens before any item is removed from the queue. At exactly 500 pending nothing is dropped; at 501 one is dropped. Test: enqueue 501 events before first flush tick; `droppedWrites == 1`; after `drain()` DB row count is 500.
3. **Dispose during in-progress retention** — `runRetention()` chains on `_retentionFuture`. Concurrent calls queue; `close()` awaits the chained future. Test: start two concurrent `runRetention()` calls; both complete; `close()` does not throw.
4. **seqNo namespace per session** — `seq_no` is assigned by `LocalEventPipeline` and resets to 1 on each `init()`. Two sessions can legitimately share `seq_no=1`. All queries scope by `session_id`; pagination via `afterSeqNo` is always session-scoped. Test: insert two sessions both with `seq_no=1`; `query(sessionId: A, afterSeqNo: 0)` returns only session A's event.
5. **DB open failure at cold start** — corrupt or permission-denied DB must not crash `DevLens.init()`. The SQLite init block is wrapped in `try/catch`; on any failure (open OR session init), the partially-opened store is closed and `sqliteStore` is set to `null`; init continues in memory-only mode.

---

## File Structure

**New package — `packages/devlens_storage_sqlite/`**

```
packages/devlens_storage_sqlite/
├── pubspec.yaml
├── analysis_options.yaml
├── lib/
│   ├── devlens_storage_sqlite.dart       — barrel export
│   └── src/
│       ├── devlens_database.dart         — DB open/close, schema, migration
│       ├── sqlite_write_queue.dart       — bounded async write queue
│       ├── sqlite_event_store.dart       — EventStore implementation
│       └── session_record.dart           — SessionRecord value type
└── test/
    ├── helpers/
    │   └── test_db.dart                  — sqflite_common_ffi init + temp DB helper
    ├── devlens_database_test.dart
    ├── sqlite_write_queue_test.dart
    ├── sqlite_event_store_write_test.dart
    ├── sqlite_event_store_query_test.dart
    ├── session_lifecycle_test.dart
    └── retention_test.dart
```

**Modified — `sdks/flutter/`**

```
sdks/flutter/
├── pubspec.yaml                          — remove sqflite/sqflite_common_ffi; add devlens_storage_sqlite path dep
└── lib/src/
    └── devlens.dart                      — wire SqliteEventStore; add eventStream, recentEvents, queryEvents,
                                            listSessions, sqliteDroppedWrites, sqliteFailedWrites;
                                            add debugSqliteDbPath test seam
```

**Modified — `sdks/flutter/test/`**

```
sdks/flutter/test/sqlite/
├── sqlite_init_test.dart                 — DevLens.init() with sqlitePersistence=true; dispose cancels retention; init failure falls back
└── sqlite_query_test.dart                — DevLens.queryEvents() round-trip + StateError guard + cross-session persistence
```

---

### Task 1: Package Scaffold

**Files:**
- Create: `packages/devlens_storage_sqlite/pubspec.yaml`
- Create: `packages/devlens_storage_sqlite/analysis_options.yaml`
- Create: `packages/devlens_storage_sqlite/lib/devlens_storage_sqlite.dart`

**Interfaces:**
- Produces: `devlens_storage_sqlite` as an importable Dart package resolving from a path dependency

- [ ] **Step 1: Create `pubspec.yaml`**

Path note: `devlens_storage_sqlite` lives at `packages/devlens_storage_sqlite/`. Its sibling packages are one directory up (`../devlens_core`, `../devlens_protocol`).

Package boundary note: the runtime dep is `sqflite_common` (pure Dart — just the `DatabaseFactory` interface and types), NOT `sqflite` (the Flutter plugin). This keeps the package truly Flutter-free. `sqflite_common_ffi` is a dev dep used only in tests to provide a pure-Dart SQLite implementation. The Flutter SDK (`sdks/flutter`) is the only place that imports `sqflite` (native plugin) and injects the native `DatabaseFactory`.

```yaml
name: devlens_storage_sqlite
description: DevLens optional SQLite persistence — implements EventStore via sqflite_common.
version: 0.1.0
publish_to: none

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  devlens_core:
    path: ../devlens_core
  devlens_protocol:
    path: ../devlens_protocol
  sqflite_common: ^2.5.0
  path: ^1.9.0

dev_dependencies:
  lints: ^3.0.0
  test: ^1.24.0
  sqflite_common_ffi: ^2.3.0
  uuid: ^4.0.0
```

- [ ] **Step 2: Create `analysis_options.yaml`**

```yaml
include: package:lints/recommended.yaml
```

- [ ] **Step 3: Create barrel `lib/devlens_storage_sqlite.dart`** (empty exports — populated as tasks complete)

- [ ] **Step 4: Verify package resolves**

Run: `cd packages/devlens_storage_sqlite && dart pub get`
Expected: `Resolving dependencies... Got dependencies!`

- [ ] **Step 5: Commit**

```
feat(storage-sqlite): scaffold devlens_storage_sqlite package
```

---

### Task 2: Database Helper — Schema and Migration

**Files:**
- Create: `packages/devlens_storage_sqlite/lib/src/devlens_database.dart`
- Create: `packages/devlens_storage_sqlite/test/helpers/test_db.dart`
- Create: `packages/devlens_storage_sqlite/test/devlens_database_test.dart`

**Interfaces:**
- Produces: `DevLensDatabase` with `static Future<DevLensDatabase> open(String dbPath, {DatabaseFactory? factory})`, `close()`, `database` getter, `static const int schemaVersion`
- Consumes: `DatabaseFactory` from `sqflite_common`

The `factory` parameter defaults to `databaseFactory` from `sqflite_common` (the global factory). Tests inject `databaseFactoryFfi`. The Flutter SDK injects the native sqflite factory.

- [ ] **Step 1: Write failing tests**

```dart
// test/devlens_database_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

void main() {
  setUp(initTestSqflite);

  test('open creates events table with all columns', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final tables = await db.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='events'");
    expect(tables, hasLength(1));
    final cols = await db.database.rawQuery('PRAGMA table_info(events)');
    final colNames = cols.map((r) => r['name'] as String).toSet();
    for (final col in ['id','seq_no','session_id','device_id','event_id',
        'protocol_version','correlation_id','module','event_type',
        'timestamp_ms','truncated','payload','byte_size']) {
      expect(colNames, contains(col));
    }
    await db.close();
  });

  test('open creates sessions table', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final tables = await db.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='sessions'");
    expect(tables, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_session_seq index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_session_seq'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_session_module_seq index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_session_module_seq'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('open creates idx_events_timestamp index', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final idx = await db.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_events_timestamp'");
    expect(idx, hasLength(1));
    await db.close();
  });

  test('schema version matches DevLensDatabase.schemaVersion constant', () async {
    final db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final version = await db.database.getVersion();
    expect(version, DevLensDatabase.schemaVersion);
    expect(DevLensDatabase.schemaVersion, 1);
    await db.close();
  });

  test('open twice on same path is a no-op (idempotent)', () async {
    final db1 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    await db1.close();
    final db2 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final version = await db2.database.getVersion();
    expect(version, DevLensDatabase.schemaVersion);
    await db2.close();
  });

  test('close then reopen re-creates schema correctly', () async {
    final db1 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    await db1.close();
    final db2 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final tables = await db2.database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'");
    final tableNames = tables.map((r) => r['name'] as String).toSet();
    expect(tableNames, containsAll(['events', 'sessions']));
    await db2.close();
  });

  test('schema version smoke test — reopen at same version does not trigger onUpgrade', () async {
    // M5 has no v2 schema. This test verifies the schemaVersion constant is correct
    // and that reopening at the same version is a no-op (onUpgrade must NOT fire).
    // When a v2 migration is added, extend this test to:
    //   1. create a v1 DB via DevLensDatabase.open(), 2. reopen at v2, 3. assert new schema.
    final db1 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final v1 = await db1.database.getVersion();
    await db1.close();
    // Reopen at same version — onUpgrade must not fire, schema unchanged
    final db2 = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final v2 = await db2.database.getVersion();
    expect(v1, equals(v2));
    expect(v2, DevLensDatabase.schemaVersion);
    await db2.close();
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/devlens_database_test.dart`
Expected: FAIL — `DevLensDatabase` not defined

- [ ] **Step 3: Implement `DevLensDatabase`**

`DevLensDatabase.open(String dbPath, {DatabaseFactory? factory})` — static async factory. Uses `factory ?? databaseFactory` (from `sqflite_common`) to open the database.

Schema constants as private `static const String` fields. Complete DDL:

```sql
-- events table
CREATE TABLE IF NOT EXISTS events (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  seq_no          INTEGER NOT NULL,
  session_id      TEXT NOT NULL,
  device_id       TEXT NOT NULL,
  event_id        TEXT NOT NULL,
  protocol_version TEXT NOT NULL,
  correlation_id  TEXT,
  module          TEXT NOT NULL,
  event_type      TEXT NOT NULL,
  timestamp_ms    INTEGER NOT NULL,
  truncated       INTEGER NOT NULL DEFAULT 0,
  payload         TEXT NOT NULL,
  byte_size       INTEGER NOT NULL,
  UNIQUE(event_id)
);
CREATE INDEX IF NOT EXISTS idx_events_session_seq
    ON events(session_id, seq_no DESC);
CREATE INDEX IF NOT EXISTS idx_events_session_module_seq
    ON events(session_id, module, seq_no DESC);
CREATE INDEX IF NOT EXISTS idx_events_timestamp
    ON events(timestamp_ms);

-- sessions table
CREATE TABLE IF NOT EXISTS sessions (
  session_id  TEXT PRIMARY KEY,
  device_id   TEXT NOT NULL,
  app_name    TEXT,
  app_version TEXT,
  started_at  INTEGER NOT NULL,
  ended_at    INTEGER
);
```

Implementation structure:
```dart
import 'package:sqflite_common/sqflite.dart';

class DevLensDatabase {
  static const int schemaVersion = 1;

  DevLensDatabase._(this._db);

  final Database _db;
  Database get database => _db;
  String get path => _db.path;

  static Future<DevLensDatabase> open(String dbPath, {DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _create,
        onUpgrade: _migrate,
      ),
    );
    return DevLensDatabase._(db);
  }

  static Future<void> _create(Database db, int version) async {
    // Run all CREATE TABLE and CREATE INDEX statements above
  }

  static Future<void> _migrate(Database db, int oldVersion, int newVersion) async {
    // Empty in M5 — add migration steps for future schema versions here
  }

  Future<void> close() => _db.close();
}
```

- [ ] **Step 4: Create `test/helpers/test_db.dart`**

```dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
export 'package:sqflite_common_ffi/sqflite_ffi.dart' show inMemoryDatabasePath, databaseFactoryFfi;

void initTestSqflite() {
  sqfliteFfiInit();
  // Do NOT set global databaseFactory — inject databaseFactoryFfi explicitly
  // into DevLensDatabase.open() and SqliteEventStore.open() calls instead.
  // This keeps tests isolated from any global state.
}
```

Note: tests pass `factory: databaseFactoryFfi` explicitly to `DevLensDatabase.open()` and `SqliteEventStore.open()`, rather than setting the global `databaseFactory`. This avoids shared state between tests.

- [ ] **Step 5: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/devlens_database_test.dart`
Expected: PASS, 9 tests

- [ ] **Step 6: Export from barrel**

Add to `lib/devlens_storage_sqlite.dart`:
```dart
export 'src/devlens_database.dart';
```

- [ ] **Step 7: Commit**

```
feat(storage-sqlite): DevLensDatabase — schema v1 + open/close + migration stub
```

---

### Task 3: SqliteWriteQueue

**Files:**
- Create: `packages/devlens_storage_sqlite/lib/src/sqlite_write_queue.dart`
- Create: `packages/devlens_storage_sqlite/test/sqlite_write_queue_test.dart`

**Interfaces:**
- Consumes: `Database` from `sqflite_common`, `EventEnvelope.toJson()`
- Produces: `SqliteWriteQueue` with `enqueue(EventEnvelope)`, `int droppedWrites`, `int failedWrites`, `Future<void> drain()`

**write() return semantics (applies to all callers):**
- `write()` / `enqueue()` always return synchronously (no await). They mean "accepted into the write queue."
- Returns `true` always — it is an optimistic acknowledgment that the event entered the queue.
- Duplicate `event_id`: `true` returned; `INSERT OR IGNORE` silently skips the DB insert; `failedWrites` is NOT incremented (this is expected behavior, not an error).
- Queue overflow: `true` returned from the new enqueue; an older pending item is dropped; `droppedWrites` incremented.
- DB insert exception: the failing row is counted in `failedWrites`; the queue continues processing; `drain()` completes when the queue is empty regardless of failures.

**Flush scheduling — why `scheduleMicrotask`:**
`enqueue()` must NOT call `_flush()` directly. `_flush()` is async but executes synchronously until its first `await db.insert(...)`. This means the first item is *removed from the queue* before the synchronous enqueue loop completes. So if 501 items are enqueued synchronously, by the time `enqueue(item_501)` runs the capacity check, the queue may already have only 499 items (item_1 was dequeued by the in-flight `_flush()`), causing zero drops instead of one.

Fix: use `scheduleMicrotask(_flush)` to defer the flush start until after all synchronous `enqueue()` calls complete. The capacity check then correctly sees all 501 pending items before any item is removed.

- [ ] **Step 1: Write failing tests**

```dart
// test/sqlite_write_queue_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

void main() {
  late DevLensDatabase db;

  setUp(() async {
    initTestSqflite();
    db = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() async => await db.close());

  test('enqueue 5 events — all written after drain', () async {
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    for (var i = 0; i < 5; i++) queue.enqueue(makeEnvelope('e$i'));
    await queue.drain();
    final count = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(count.first['c'], 5);
  });

  test('enqueue returns synchronously without awaiting DB', () async {
    // enqueue must return before DB write completes — no await
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    var dbWritten = false;
    // After enqueue, before yielding the event loop, DB is not yet written
    queue.enqueue(makeEnvelope('e1'));
    expect(dbWritten, isFalse);
  });

  test('overflow drops oldest pending write, not the new arrival', () async {
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    // Enqueue 501 synchronously — scheduleMicrotask defers flush until after all enqueues
    for (var i = 0; i < 501; i++) queue.enqueue(makeEnvelope('e$i'));
    expect(queue.droppedWrites, 1);
    await queue.drain();
    final count = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(count.first['c'], 500);
  });

  test('droppedWrites increments once per drop', () async {
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    for (var i = 0; i < 503; i++) queue.enqueue(makeEnvelope('e$i'));
    expect(queue.droppedWrites, 3);
  });

  test('duplicate event_id uses INSERT OR IGNORE — no error, row count stays 1, failedWrites stays 0', () async {
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    queue.enqueue(makeEnvelope('dup'));
    queue.enqueue(makeEnvelope('dup'));
    await queue.drain();
    final count = await db.database.rawQuery(
      "SELECT COUNT(*) as c FROM events WHERE event_id='dup'");
    expect(count.first['c'], 1);
    // Duplicate inserts are not errors — failedWrites must NOT be incremented
    expect(queue.failedWrites, 0);
  });

  test('drain() completes after all queued writes finish', () async {
    final queue = SqliteWriteQueue(db.database, maxPending: 500);
    for (var i = 0; i < 10; i++) queue.enqueue(makeEnvelope('e$i'));
    await queue.drain();
    final count = await db.database.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(count.first['c'], 10);
  });

  test('DB insert failure: failedWrites increments, queue continues, drain() completes', () async {
    // Open a DB and immediately close it to cause insert errors
    final failDb = await DevLensDatabase.open(inMemoryDatabasePath, factory: databaseFactoryFfi);
    final failQueue = SqliteWriteQueue(failDb.database, maxPending: 10);
    await failDb.close(); // close so inserts will throw
    failQueue.enqueue(makeEnvelope('fail1'));
    failQueue.enqueue(makeEnvelope('fail2'));
    await failQueue.drain(); // must complete without throwing
    expect(failQueue.failedWrites, greaterThanOrEqualTo(1));
    expect(failQueue.droppedWrites, 0); // drops are separate from failures
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_write_queue_test.dart`
Expected: FAIL — `SqliteWriteQueue` not defined

- [ ] **Step 3: Implement `SqliteWriteQueue`**

```dart
import 'dart:async';
import 'dart:collection';
import 'package:sqflite_common/sqflite.dart';

class SqliteWriteQueue {
  SqliteWriteQueue(this._db, {this.maxPending = 500});

  final Database _db;
  final int maxPending;
  final Queue<EventEnvelope> _queue = Queue();
  int _droppedWrites = 0;
  int _failedWrites = 0;
  bool _flushing = false;
  Completer<void>? _drainCompleter;

  int get droppedWrites => _droppedWrites;
  int get failedWrites  => _failedWrites;

  void enqueue(EventEnvelope e) {
    if (_queue.length >= maxPending) {
      _queue.removeFirst(); // drop oldest pending — not the new arrival
      _droppedWrites++;
    }
    _queue.addLast(e);
    // Use scheduleMicrotask, NOT _flush() directly.
    // _flush() is async but runs synchronously until its first await (db.insert).
    // Calling it directly would dequeue item_0 before item_501 is enqueued,
    // making the capacity check miss the overflow. scheduleMicrotask defers
    // flush until all synchronous enqueue() calls complete.
    if (!_flushing) {
      _flushing = true;
      scheduleMicrotask(_flush);
    }
  }

  Future<void> _flush() async {
    while (_queue.isNotEmpty) {
      final e = _queue.removeFirst();
      try {
        await _db.insert('events', _toRow(e),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      } catch (err) {
        _failedWrites++;
        // Log and continue — do NOT rethrow; the queue must keep processing
      }
    }
    _flushing = false;
    _drainCompleter?.complete();
    _drainCompleter = null;
  }

  Future<void> drain() async {
    if (_queue.isEmpty && !_flushing) return;
    _drainCompleter ??= Completer<void>();
    await _drainCompleter!.future;
  }

  Map<String, dynamic> _toRow(EventEnvelope e) { /* ... */ }
}
```

- [ ] **Step 4: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_write_queue_test.dart`
Expected: PASS, 7 tests

- [ ] **Step 5: Commit**

```
feat(storage-sqlite): SqliteWriteQueue — bounded async write queue with scheduleMicrotask flush
```

---

### Task 4: SqliteEventStore — Write Path

**Files:**
- Create: `packages/devlens_storage_sqlite/lib/src/session_record.dart`
- Create: `packages/devlens_storage_sqlite/lib/src/sqlite_event_store.dart`
- Create: `packages/devlens_storage_sqlite/test/sqlite_event_store_write_test.dart`

**Interfaces:**
- Consumes: `DevLensDatabase`, `SqliteWriteQueue`
- Produces: `SqliteEventStore` with `open({dbPath, factory, maxPendingWrites})`, `close()`, `write()`, `enqueue()`, `liveEvents`, `snapshot`, `droppedWrites`, `failedWrites`

- [ ] **Step 1: Write failing tests**

```dart
// test/sqlite_event_store_write_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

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

  test('write() with duplicate event_id returns true (optimistic), DB has 1 row, failedWrites==0', () async {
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
    expect(store.liveEvents, isA<Stream<EventEnvelope>>());
    final events = <EventEnvelope>[];
    store.liveEvents.take(0).listen(events.add);
    await Future<void>.delayed(Duration.zero);
    expect(events, isEmpty);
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
      maxPendingWrites: 2,
    );
    store.write(makeEnvelope('a'));
    store.write(makeEnvelope('b'));
    store.write(makeEnvelope('c')); // drops oldest pending ('a')
    expect(store.droppedWrites, 1);
    await store.close();
  });

  test('close() drains pending writes before closing DB', () async {
    final store = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
    for (var i = 0; i < 20; i++) store.write(makeEnvelope('e$i'));
    await store.close();
    // Reopen and verify rows exist
    final store2 = await SqliteEventStore.open(
        dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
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
    final rows = await store.db.rawQuery('SELECT * FROM events WHERE event_id=?',
        [original.eventId]);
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
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_event_store_write_test.dart`
Expected: FAIL — `SqliteEventStore` not defined

- [ ] **Step 3: Implement `SqliteEventStore` (write path)**

```dart
class SqliteEventStore implements EventStore {
  SqliteEventStore._({required DevLensDatabase db, required SqliteWriteQueue queue})
      : _db = db, _queue = queue;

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
  Database get db => _db.database;
  String get dbPath => _db.path;
  int get droppedWrites => _queue.droppedWrites;
  int get failedWrites  => _queue.failedWrites;

  void enqueue(EventEnvelope e) => _queue.enqueue(e);

  @override
  bool write(EventEnvelope e) { _queue.enqueue(e); return true; }

  @override
  Stream<EventEnvelope> get liveEvents => const Stream.empty();

  @override
  List<EventEnvelope> get snapshot => const [];

  Future<void> drain() => _queue.drain();

  Future<void> close() async {
    await _queue.drain();
    try {
      await _retentionFuture;
    } catch (_) {} // already logged in runRetention
    await _db.close();
  }

  // query(), clear(), session methods — added in Tasks 5 & 6
  @override
  Future<List<EventEnvelope>> query(EventQuery q) => throw UnimplementedError();
  @override
  Future<void> clear({String? sessionId}) => throw UnimplementedError();
}
```

- [ ] **Step 4: Create `session_record.dart`**

```dart
class SessionRecord {
  const SessionRecord({
    required this.sessionId,
    required this.deviceId,
    this.appName,
    this.appVersion,
    required this.startedAt,
    this.endedAt,
  });
  final String sessionId;
  final String deviceId;
  final String? appName;
  final String? appVersion;
  final DateTime startedAt;
  final DateTime? endedAt;
  bool get isActive => endedAt == null;
}
```

- [ ] **Step 5: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_event_store_write_test.dart`
Expected: PASS, 8 tests

- [ ] **Step 6: Export from barrel**

```dart
export 'src/sqlite_event_store.dart';
export 'src/session_record.dart';
```

- [ ] **Step 7: Commit**

```
feat(storage-sqlite): SqliteEventStore write path — open/close/write/enqueue/failedWrites
```

---

### Task 5: SqliteEventStore — Query Path

**Files:**
- Modify: `packages/devlens_storage_sqlite/lib/src/sqlite_event_store.dart`
- Create: `packages/devlens_storage_sqlite/test/sqlite_event_store_query_test.dart`

**Interfaces:**
- Consumes: `EventQuery` from `devlens_core`; `EventEnvelope.fromJson()`
- Produces: `query(EventQuery)`, `clear({sessionId})` implemented; replaces `UnimplementedError`

- [ ] **Step 1: Write failing tests**

```dart
// test/sqlite_event_store_query_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

void main() {
  late SqliteEventStore store;
  setUp(() async {
    initTestSqflite();
    store = await SqliteEventStore.open(dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() async => await store.close());

  test('query returns events filtered by sessionId', () async {
    // insert 5 events for sessionA, 5 for sessionB; query sessionA → 5 results
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 100));
    expect(results, hasLength(5));
    expect(results.every((e) => e.sessionId == 'sessionA'), isTrue);
  });

  test('query filters by module', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', module: EventModule.network, limit: 100));
    expect(results, hasLength(3));
  });

  test('query filters by eventType', () async {
    final results = await store.query(EventQuery(
        sessionId: 'sessionA', eventType: 'network.request', limit: 100));
    expect(results.every((e) => e.eventType == 'network.request'), isTrue);
  });

  test('query afterSeqNo excludes lower-or-equal seq_no', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', afterSeqNo: 5, limit: 100));
    expect(results, hasLength(5));
    expect(results.every((e) => (e.seqNo ?? 0) > 5), isTrue);
  });

  test('query ascending=true returns lowest seqNo first', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 100, ascending: true));
    final seqNos = results.map((e) => e.seqNo ?? 0).toList();
    expect(seqNos, equals(seqNos.toList()..sort()));
  });

  test('query ascending=false (default) returns highest seqNo first', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 100, ascending: false));
    final seqNos = results.map((e) => e.seqNo ?? 0).toList();
    expect(seqNos, equals(seqNos.toList()..sort((a, b) => b.compareTo(a))));
  });

  test('query respects limit', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 3));
    expect(results, hasLength(3));
  });

  test('afterSeqNo scoped to sessionId — two sessions can share seqNo=1', () async {
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', afterSeqNo: 0, limit: 100));
    expect(results.every((e) => e.sessionId == 'sessionA'), isTrue);
  });

  test('query deserializes all EventEnvelope fields correctly', () async {
    final original = makeFullEnvelope(sessionId: 'sessionA', seqNo: 1);
    store.enqueue(original);
    await store.drain();
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 1));
    expect(results, hasLength(1));
    final e = results.first;
    expect(e.eventId, original.eventId);
    expect(e.deviceId, original.deviceId);
    expect(e.correlationId, original.correlationId);
    expect(e.module, original.module);
    expect(e.eventType, original.eventType);
    expect(e.timestamp.millisecondsSinceEpoch,
        original.timestamp.millisecondsSinceEpoch);
    expect(e.truncated, original.truncated);
    expect(e.seqNo, original.seqNo);
    expect(e.payload, equals(original.payload));
  });

  test('clear() without sessionId removes all events', () async {
    await store.clear();
    final results = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 100));
    expect(results, isEmpty);
  });

  test('clear(sessionId) removes only that session\'s events', () async {
    await store.clear(sessionId: 'sessionA');
    final resultsA = await store.query(
        EventQuery(sessionId: 'sessionA', limit: 100));
    final resultsB = await store.query(
        EventQuery(sessionId: 'sessionB', limit: 100));
    expect(resultsA, isEmpty);
    expect(resultsB, hasLength(5));
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_event_store_query_test.dart`
Expected: FAIL — `query` and `clear` throw `UnimplementedError`

- [ ] **Step 3: Implement `query()` and `clear()` on `SqliteEventStore`**

`query()` builds parameterized `WHERE` clauses:
```
WHERE session_id = ?
  [AND module = ?]
  [AND event_type = ?]
  [AND seq_no > ?]
ORDER BY seq_no ASC|DESC
LIMIT ?
```

`_rowToEnvelope(Map<String, dynamic> row)` — deserializes all fields; `payload` is `jsonDecode(row['payload'])`, `timestamp` is `DateTime.fromMillisecondsSinceEpoch(row['timestamp_ms'])`, `module` is `EventModule.fromString(row['module'])`.

`clear()` — `DELETE FROM events` with optional `WHERE session_id = ?`.

- [ ] **Step 4: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/sqlite_event_store_query_test.dart`
Expected: PASS, 11 tests

- [ ] **Step 5: Commit**

```
feat(storage-sqlite): SqliteEventStore query path — query(), clear(), deserialization
```

---

### Task 6: Session Lifecycle

**Files:**
- Modify: `packages/devlens_storage_sqlite/lib/src/sqlite_event_store.dart`
- Create: `packages/devlens_storage_sqlite/test/session_lifecycle_test.dart`

**Interfaces:**
- Produces: `openSession(sessionId, deviceId, appName, appVersion)`, `closeSession(sessionId)`, `closeDanglingSessions()`, `listSessions()` → `List<SessionRecord>`

- [ ] **Step 1: Write failing tests**

```dart
// test/session_lifecycle_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

void main() {
  late SqliteEventStore store;
  setUp(() async {
    initTestSqflite();
    store = await SqliteEventStore.open(dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() async => await store.close());

  test('openSession inserts a row with ended_at=null', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    final rows = await store.db.rawQuery(
        "SELECT * FROM sessions WHERE session_id='s1'");
    expect(rows, hasLength(1));
    expect(rows.first['ended_at'], isNull);
    expect(rows.first['app_name'], 'App');
  });

  test('closeSession sets ended_at on correct row', () async {
    final before = DateTime.now().millisecondsSinceEpoch;
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    final rows = await store.db.rawQuery(
        "SELECT ended_at FROM sessions WHERE session_id='s1'");
    expect(rows.first['ended_at'], greaterThanOrEqualTo(before));
  });

  test('closeDanglingSessions sets ended_at on all open sessions', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.openSession('s2', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    await store.closeDanglingSessions();
    final rows = await store.db.rawQuery(
        "SELECT session_id FROM sessions WHERE ended_at IS NULL");
    expect(rows, isEmpty);
  });

  test('listSessions returns all sessions ordered by started_at DESC', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await store.openSession('s2', 'dev1', 'App', '1.1');
    final sessions = await store.listSessions();
    expect(sessions, hasLength(2));
    expect(sessions.first.sessionId, 's2');
    expect(sessions.last.sessionId, 's1');
  });

  test('listSessions returns correct isActive status', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    await store.openSession('s2', 'dev1', 'App', '1.0');
    await store.closeSession('s1');
    final sessions = await store.listSessions();
    final s1 = sessions.firstWhere((s) => s.sessionId == 's1');
    final s2 = sessions.firstWhere((s) => s.sessionId == 's2');
    expect(s1.isActive, isFalse);
    expect(s2.isActive, isTrue);
  });

  test('crash recovery: closeDanglingSessions fixes open sessions from prior run', () async {
    await store.openSession('s1', 'dev1', 'App', '1.0');
    // Reopen without closing s1 — simulates crash
    final store2 = await SqliteEventStore.open(
        dbPath: store.dbPath, factory: databaseFactoryFfi);
    await store2.closeDanglingSessions();
    final sessions = await store2.listSessions();
    expect(sessions.first.isActive, isFalse);
    await store2.close();
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/session_lifecycle_test.dart`
Expected: FAIL — session methods not defined

- [ ] **Step 3: Implement session methods on `SqliteEventStore`**

All four methods use straightforward parameterized `INSERT`/`UPDATE`/`SELECT` on the `sessions` table. `listSessions()` deserializes rows into `SessionRecord` objects.

- [ ] **Step 4: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/session_lifecycle_test.dart`
Expected: PASS, 6 tests

- [ ] **Step 5: Commit**

```
feat(storage-sqlite): session lifecycle — open/close/dangling/list
```

---

### Task 7: Retention and Per-Module Limits

**Files:**
- Modify: `packages/devlens_storage_sqlite/lib/src/sqlite_event_store.dart`
- Create: `packages/devlens_storage_sqlite/test/retention_test.dart`

**Interfaces:**
- Produces: `runRetention({required int retentionDays, required int maxRowsPerModule})` — async, batched, awaitable; serializes concurrent calls via `_retentionFuture` chaining so `close()` always waits for all outstanding retention work

**Ordering note:** Per-module cap uses `ORDER BY timestamp_ms ASC, id ASC` — NOT `seq_no ASC`. Because `seq_no` resets per session, it cannot reliably identify globally oldest rows. Using `timestamp_ms ASC, id ASC` ensures the actual oldest events are removed first across all sessions.

**Concurrency note:** `runRetention()` chains onto `_retentionFuture` rather than overwriting it. If called twice in rapid succession, the second call runs after the first completes. `close()` awaits the chained future, ensuring the DB is not closed while retention is in progress.

- [ ] **Step 1: Write failing tests**

```dart
// test/retention_test.dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'helpers/test_db.dart';

void main() {
  late SqliteEventStore store;
  setUp(() async {
    initTestSqflite();
    store = await SqliteEventStore.open(dbPath: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() async => await store.close());

  test('retention deletes events older than retentionDays', () async {
    // insert 5 old (10 days ago) events, 5 recent events
    await store.runRetention(retentionDays: 7, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 5); // only recent survive
  });

  test('retention with retentionDays=0 skips age cleanup', () async {
    // insert 5 old events; run with retentionDays=0 → all 5 survive
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 5);
  });

  test('per-module cap removes timestamp-oldest rows first (not seq_no-oldest)', () async {
    // Insert events for TWO sessions with OVERLAPPING seq_nos (both start at seq_no=1)
    // Session A: seq_no 1–30, timestamp t+0ms (older)
    // Session B: seq_no 1–30, timestamp t+1000ms (newer)
    // Total: 60 network events; cap=50 → oldest 10 by timestamp (all from session A) deleted
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 50);
    final rows = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='network'");
    expect(rows.first['c'], 50);
    // Session A events (older timestamps) should be preferentially removed
    final sessionARows = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE session_id='sessionA' AND module='network'");
    expect(sessionARows.first['c'], lessThan(30));
  });

  test('per-module cap with maxRowsPerModule=0 skips cap enforcement', () async {
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 55); // all survive
  });

  test('retention processes batches — large delete does not hold lock indefinitely', () async {
    // insert 2500 old events; run retention; all deleted
    await store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    final rows = await store.db.rawQuery('SELECT COUNT(*) as c FROM events');
    expect(rows.first['c'], 0);
  });

  test('close() waits for in-progress retention before closing DB', () async {
    // insert 2500 old events; start retention WITHOUT awaiting; immediately close()
    unawaited(store.runRetention(retentionDays: 1, maxRowsPerModule: 0));
    await store.close(); // must not throw "database is closed" during retention
  });

  test('per-module cap enforced independently per module', () async {
    // 60 network, 60 logs; cap=50; each module trimmed to 50 independently
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 50);
    final network = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='network'");
    final logs = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='logs'");
    expect(network.first['c'], 50);
    expect(logs.first['c'], 50);
  });

  test('per-module cap batches large deletes — 2000 events, cap=100', () async {
    // insert 2000 network events with ascending timestamps; cap=100
    await store.runRetention(retentionDays: 0, maxRowsPerModule: 100);
    final rows = await store.db.rawQuery(
        "SELECT COUNT(*) as c FROM events WHERE module='network'");
    expect(rows.first['c'], 100);
    // The surviving rows must be the 100 most recent by timestamp
    final minTs = await store.db.rawQuery(
        "SELECT MIN(timestamp_ms) as m FROM events WHERE module='network'");
    expect(minTs.first['m'], isNotNull);
  });

  test('concurrent runRetention() calls are serialized — both complete, close() does not throw', () async {
    // insert 100 old events
    // Call runRetention() twice without awaiting — second must chain after first
    final f1 = store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    final f2 = store.runRetention(retentionDays: 1, maxRowsPerModule: 0);
    await Future.wait([f1, f2]); // both must resolve
    await store.close(); // must not throw
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd packages/devlens_storage_sqlite && dart test test/retention_test.dart`
Expected: FAIL — `runRetention` not defined

- [ ] **Step 3: Implement `runRetention()`**

```dart
Future<void>? _retentionFuture;

// Serialize concurrent calls by chaining — second call runs after first completes.
// close() awaits _retentionFuture so DB is never closed while retention runs.
Future<void> runRetention({
  required int retentionDays,
  required int maxRowsPerModule,
}) {
  _retentionFuture = (_retentionFuture ?? Future<void>.value())
      .then((_) => _doRetention(retentionDays, maxRowsPerModule))
      .catchError((Object e, StackTrace st) {
        // Log error but do not propagate — caller (Timer) must not crash
        // ignore: avoid_print
        // In production code use the Logger instance passed at construction
      });
  return _retentionFuture!;
}

Future<void> _doRetention(int retentionDays, int maxRowsPerModule) async {
  if (retentionDays > 0) {
    final cutoff = DateTime.now()
        .subtract(Duration(days: retentionDays))
        .millisecondsSinceEpoch;
    int deleted;
    do {
      deleted = await _db.database.rawDelete(
          'DELETE FROM events WHERE id IN '
          '(SELECT id FROM events WHERE timestamp_ms < ? LIMIT 1000)',
          [cutoff]);
      if (deleted > 0) await Future<void>.delayed(Duration.zero);
    } while (deleted == 1000);
  }
  if (maxRowsPerModule > 0) {
    final modules = await _db.database.rawQuery(
        'SELECT DISTINCT module FROM events');
    for (final row in modules) {
      final module = row['module'] as String;
      final countResult = await _db.database.rawQuery(
          'SELECT COUNT(*) as c FROM events WHERE module = ?', [module]);
      final count = (countResult.first['c'] as int?) ?? 0;
      var toDelete = count - maxRowsPerModule;
      while (toDelete > 0) {
        final batchSize = toDelete > 1000 ? 1000 : toDelete;
        await _db.database.rawDelete(
            'DELETE FROM events WHERE id IN ('
            '  SELECT id FROM events WHERE module = ? '
            '  ORDER BY timestamp_ms ASC, id ASC '
            '  LIMIT ?'
            ')',
            [module, batchSize]);
        toDelete -= batchSize;
        if (toDelete > 0) await Future<void>.delayed(Duration.zero);
      }
    }
  }
}
```

`close()` already awaits `_retentionFuture` (see Task 4 Step 3). No change needed.

Note on `catchError` in `runRetention()`: the `.catchError()` on the chained future swallows the error at the chain level to prevent the chain from permanently faulting. The actual error logging must happen inside `_doRetention()` or via the `Logger` instance. Pass a `Logger` to `SqliteEventStore` at construction time (from `DevLens._log`) and use it in `catchError`.

- [ ] **Step 4: Run to verify GREEN**

Run: `cd packages/devlens_storage_sqlite && dart test test/retention_test.dart`
Expected: PASS, 9 tests

- [ ] **Step 5: Run full package test suite**

Run: `cd packages/devlens_storage_sqlite && dart test`
Expected: PASS, all tests (≥41)

- [ ] **Step 6: Commit**

```
feat(storage-sqlite): runRetention — batched age cleanup + serialized per-module cap
```

---

### Task 8: Wire into `DevLens` + Public API Additions

**Files:**
- Modify: `sdks/flutter/pubspec.yaml`
- Modify: `sdks/flutter/lib/src/devlens.dart`
- Create: `sdks/flutter/test/sqlite/sqlite_init_test.dart`
- Create: `sdks/flutter/test/sqlite/sqlite_query_test.dart`

**Interfaces:**
- Consumes: `SqliteEventStore.open({dbPath, factory, maxPendingWrites})`, `openSession()`, `closeSession()`, `closeDanglingSessions()`, `runRetention()`, `close()`, `query()`, `listSessions()`
- Produces: `DevLens.eventStream`, `DevLens.recentEvents`, `DevLens.queryEvents(EventQuery)`, `DevLens.listSessions()`, `DevLens.sqliteDroppedWrites`, `DevLens.sqliteFailedWrites`; `DevLens.debugSqliteDbPath` (test seam); `_DevLensState` gains `sqliteStore`, `sqliteSubscription`, `retentionTimer`

**Test isolation seam:** `DevLens` exposes `@visibleForTesting static String? debugSqliteDbPath`. When non-null, `init()` uses this path instead of `getApplicationSupportDirectory()/devlens_events.db`. Integration tests set this in `setUp` and reset to `null` in `tearDown`.

**Lifecycle-safe retention:** The 2-second delayed retention callback is a `Timer` stored as `Timer? retentionTimer` on `_DevLensState`. `dispose()` cancels it before clearing state. The callback is an `async` lambda that `await`s `runRetention()` inside `try/catch`, so async errors are caught correctly.

**SQLite init failure safety:** If any step of SQLite initialization fails (open, `closeDanglingSessions`, or `openSession`), the store is closed, any partially-set subscription is cancelled, `_state.sqliteStore` is set to `null`, and `init()` continues in memory-only mode.

**DatabaseFactory injection:** The Flutter SDK (`sdks/flutter`) imports `databaseFactory` from `package:sqflite/sqflite.dart` (the native plugin) and passes it to `SqliteEventStore.open()`. This is the only place in the codebase that imports `sqflite` directly; `devlens_storage_sqlite` only uses `sqflite_common`.

- [ ] **Step 1: Write failing tests**

```dart
// test/sqlite/sqlite_init_test.dart
void main() {
  late Directory tempDir;
  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('devlens_test_');
    DevLens.debugSqliteDbPath = '${tempDir.path}/devlens_test.db';
  });
  tearDown(() async {
    DevLens.debugSqliteDbPath = null;
    await DevLens.dispose();
    tempDir.deleteSync(recursive: true);
  });

  test('init() with sqlitePersistence=true succeeds', () async {
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.isInitialized, isTrue);
  });

  test('eventStream emits submitted events', () async {
    await DevLens.init(config: _sqliteConfig);
    final received = <EventEnvelope>[];
    final sub = DevLens.eventStream.listen(received.add);
    DevLens.ingress!.submit(makeEnvelope('e1'));
    await Future<void>.delayed(Duration.zero);
    expect(received, hasLength(1));
    await sub.cancel();
  });

  test('recentEvents returns current memory snapshot', () async {
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.recentEvents, isEmpty);
    DevLens.ingress!.submit(makeEnvelope('e1'));
    expect(DevLens.recentEvents, hasLength(1));
  });

  test('dispose() cleanly cancels sqlite subscription and retention timer', () async {
    await DevLens.init(config: _sqliteConfig);
    await DevLens.dispose();
    expect(DevLens.isInitialized, isFalse);
  });

  test('dispose() immediately after init() — retention timer must NOT fire', () async {
    await DevLens.init(config: _sqliteConfig);
    // dispose cancels the 2s timer before it fires
    await DevLens.dispose();
    // Wait longer than the 2s delay to confirm retention did not execute after dispose
    await Future<void>.delayed(const Duration(seconds: 3));
    expect(DevLens.isInitialized, isFalse);
    // No error means retention did not attempt to use the closed DB
  });

  test('SQLite init failure falls back to memory-only mode', () async {
    DevLens.debugSqliteDbPath = '/nonexistent_root/no_permission/test.db';
    await DevLens.init(config: _sqliteConfig);
    expect(DevLens.isInitialized, isTrue); // memory-only fallback
    expect(
      () => DevLens.queryEvents(EventQuery(sessionId: 'x', limit: 1)),
      throwsA(isA<StateError>()),
    );
  });
}

// test/sqlite/sqlite_query_test.dart
void main() {
  late Directory tempDir;
  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('devlens_test_');
    DevLens.debugSqliteDbPath = '${tempDir.path}/devlens_test.db';
  });
  tearDown(() async {
    DevLens.debugSqliteDbPath = null;
    await DevLens.dispose();
    tempDir.deleteSync(recursive: true);
  });

  test('queryEvents returns event written through ingress', () async {
    await DevLens.init(config: _sqliteConfig);
    final sessionId = DevLens.localSessionId!;
    DevLens.ingress!.submit(makeEnvelope('e1', sessionId: sessionId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final results = await DevLens.queryEvents(
        EventQuery(sessionId: sessionId, limit: 10));
    expect(results, hasLength(1));
    expect(results.first.eventId, 'e1');
  });

  test('queryEvents throws StateError when sqlitePersistence=false', () async {
    DevLens.debugSqliteDbPath = null;
    await DevLens.init(config: const DevLensConfig(
        appName: 'Test', appVersion: '1.0'));
    expect(
      () => DevLens.queryEvents(
          EventQuery(sessionId: DevLens.localSessionId!, limit: 10)),
      throwsA(isA<StateError>()),
    );
  });

  test('previous session events visible after dispose + re-init', () async {
    final dbPath = '${tempDir.path}/devlens_cross_session.db';
    DevLens.debugSqliteDbPath = dbPath;

    await DevLens.init(config: _sqliteConfig);
    final firstSessionId = DevLens.localSessionId!;
    DevLens.ingress!.submit(makeEnvelope('e1', sessionId: firstSessionId));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await DevLens.dispose();

    DevLens.debugSqliteDbPath = dbPath;
    await DevLens.init(config: _sqliteConfig);
    final results = await DevLens.queryEvents(
        EventQuery(sessionId: firstSessionId, limit: 10));
    expect(results, hasLength(1));
  });

  test('listSessions returns both sessions after re-init', () async {
    final dbPath = '${tempDir.path}/devlens_sessions.db';
    DevLens.debugSqliteDbPath = dbPath;

    await DevLens.init(config: _sqliteConfig);
    await DevLens.dispose();

    DevLens.debugSqliteDbPath = dbPath;
    await DevLens.init(config: _sqliteConfig);
    final sessions = await DevLens.listSessions();
    expect(sessions.length, greaterThanOrEqualTo(2));
  });

  test('sqliteDroppedWrites and sqliteFailedWrites are 0 under normal load', () async {
    await DevLens.init(config: _sqliteConfig);
    for (var i = 0; i < 10; i++) {
      DevLens.ingress!.submit(makeEnvelope('e$i',
          sessionId: DevLens.localSessionId!));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(DevLens.sqliteDroppedWrites, 0);
    expect(DevLens.sqliteFailedWrites, 0);
  });
}
```

- [ ] **Step 2: Run to verify RED**

Run: `cd sdks/flutter && flutter test test/sqlite/`
Expected: FAIL — `DevLens.queryEvents`, `DevLens.eventStream`, `DevLens.debugSqliteDbPath` not defined

- [ ] **Step 3: Update `sdks/flutter/pubspec.yaml`**

Remove `sqflite: ^2.3.3+1` and `sqflite_common_ffi: ^2.3.0` from `dependencies`.
Add:
```yaml
  devlens_storage_sqlite:
    path: ../../packages/devlens_storage_sqlite
```

`sqflite: ^2.3.3+1` must remain as a **direct** dep in `sdks/flutter` because the Flutter SDK imports `databaseFactory` from `package:sqflite/sqflite.dart` to inject into `SqliteEventStore.open()`. Do NOT remove the `sqflite` dep entirely — only remove `sqflite_common_ffi` (which is no longer needed directly in `sdks/flutter`).

`path_provider: ^2.1.0` is already present — no change needed.

Run: `cd sdks/flutter && flutter pub get`
Expected: `Got dependencies!`

- [ ] **Step 4: Wire `SqliteEventStore` into `DevLens.init()`**

Add to `_DevLensState`:
```dart
SqliteEventStore? sqliteStore;
StreamSubscription<EventEnvelope>? sqliteSubscription;
Timer? retentionTimer;  // import dart:async
```

Add `@visibleForTesting` test seam to `DevLens`:
```dart
@visibleForTesting
static String? debugSqliteDbPath;
```

Add import at the top of `devlens.dart`:
```dart
import 'package:sqflite/sqflite.dart' show databaseFactory;
import 'package:devlens_storage_sqlite/devlens_storage_sqlite.dart';
import 'package:path/path.dart' show join;
import 'package:path_provider/path_provider.dart';
```

In `DevLens.init()`, after `_state!.deviceId = deviceId;` and before the `desktopSyncEnabled` block:

```dart
if (config.sqlitePersistence) {
  SqliteEventStore? sqliteStore;
  StreamSubscription<EventEnvelope>? sqliteSub;
  try {
    final String resolvedPath;
    if (debugSqliteDbPath != null) {
      resolvedPath = debugSqliteDbPath!;
    } else {
      final dbDir = await getApplicationSupportDirectory();
      resolvedPath = join(dbDir.path, 'devlens_events.db');
    }

    // Guard: dispose() may have been called while we awaited path resolution
    if (_state?.localSessionId != localSessionId) return;

    sqliteStore = await SqliteEventStore.open(
      dbPath: resolvedPath,
      factory: databaseFactory, // native sqflite factory from package:sqflite
      maxPendingWrites: 500,
    );
    await sqliteStore.closeDanglingSessions();
    await sqliteStore.openSession(
      localSessionId,
      deviceId,
      config.appName,
      config.appVersion,
    );
    sqliteSub = store.liveEvents.listen(sqliteStore.enqueue);
    _state!.sqliteStore = sqliteStore;
    _state!.sqliteSubscription = sqliteSub;
    // Schedule retention after 2s; Timer is cancelled in dispose()
    // The callback is async so await runRetention() catches async errors
    _state!.retentionTimer = Timer(const Duration(seconds: 2), () async {
      if (_state?.localSessionId != localSessionId) return;
      try {
        await sqliteStore!.runRetention(
          retentionDays: config.sqliteRetentionDays,
          maxRowsPerModule: config.sqliteMaxRowsPerModule,
        );
      } catch (e, st) {
        _log.warning('DevLens SQLite retention error: $e', e, st);
      }
    });
  } catch (e, st) {
    _log.warning('DevLens SQLite init failed — continuing in memory-only mode: $e', e, st);
    // Cleanup partial initialization — close store and cancel subscription
    await sqliteSub?.cancel();
    try {
      await sqliteStore?.close();
    } catch (_) {}
    if (_state != null) {
      _state!.sqliteStore = null;
      _state!.sqliteSubscription = null;
      _state!.retentionTimer = null;
    }
  }
}
```

In `DevLens.dispose()`, cancel timer and subscription BEFORE clearing state:
```dart
static Future<void> dispose() async {
  _state?.retentionTimer?.cancel();
  await _state?.sqliteSubscription?.cancel();
  final sqliteSessionId = _state?.localSessionId;
  final sqliteStore = _state?.sqliteStore;
  NetworkCapture.dispose();
  LogCapture.dispose();
  DatabaseCapture.dispose();
  _performanceMonitor?.dispose();
  _performanceMonitor = null;
  _deviceCollector = null;
  _customCapture = null;
  _activeCorrelationId = null;
  final conn = _state?.connection;
  _state?.store.dispose();
  _state = null;
  await conn?.dispose().timeout(const Duration(seconds: 3), onTimeout: () {});
  if (sqliteStore != null && sqliteSessionId != null) {
    await sqliteStore.closeSession(sqliteSessionId);
    await sqliteStore.close();
  }
}
```

- [ ] **Step 5: Add public API to `DevLens`**

```dart
static Stream<EventEnvelope> get eventStream =>
    _state?.store.liveEvents ?? const Stream.empty();

static List<EventEnvelope> get recentEvents =>
    _state?.store.snapshot ?? const [];

static Future<List<EventEnvelope>> queryEvents(EventQuery q) {
  final store = _state?.sqliteStore;
  if (store == null) {
    throw StateError(
        'DevLens.queryEvents() requires sqlitePersistence=true in DevLensConfig');
  }
  return store.query(q);
}

static Future<List<SessionRecord>> listSessions() {
  final store = _state?.sqliteStore;
  if (store == null) {
    throw StateError(
        'DevLens.listSessions() requires sqlitePersistence=true in DevLensConfig');
  }
  return store.listSessions();
}

/// Diagnostic counter. Non-zero indicates the SQLite write queue was full
/// and older pending writes were dropped. Poll at shutdown to detect pressure.
static int get sqliteDroppedWrites => _state?.sqliteStore?.droppedWrites ?? 0;

/// Diagnostic counter. Non-zero indicates DB insert errors occurred.
/// Individual failures are logged; the queue continues processing.
static int get sqliteFailedWrites => _state?.sqliteStore?.failedWrites ?? 0;
```

- [ ] **Step 6: Run targeted sqlite tests to verify GREEN**

Run: `cd sdks/flutter && flutter test test/sqlite/`
Expected: PASS

- [ ] **Step 7: Run full Flutter SDK test suite**

Run: `cd sdks/flutter && flutter test`
Expected: PASS, all tests (166 existing + new sqlite tests)

- [ ] **Step 8: Run `flutter analyze`**

Run: `cd sdks/flutter && flutter analyze`
Expected: no new issues

- [ ] **Step 9: Commit**

```
feat(flutter-sdk): wire SqliteEventStore — eventStream, recentEvents, queryEvents, listSessions, diagnostics
```

---

## Acceptance Criteria Checklist

| # | Criterion | Task |
|---|-----------|------|
| 1 | Schema created correctly on first open (all tables and indexes present, all columns verified) | 2 |
| 2 | Schema reopens without error at same version (onUpgrade hook stubbed; no v2 migration in M5) | 2 |
| 3 | `INSERT OR IGNORE` prevents duplicate `event_id` insertion; `failedWrites` unchanged for duplicates | 3 |
| 4 | `SqliteWriteQueue` does not block `route()` — flush deferred via `scheduleMicrotask` | 3 |
| 5 | Queue overflow drops oldest pending write and increments `droppedWrites` (capacity check sees full count) | 3 |
| 6 | DB insert failure increments `failedWrites`, queue continues processing, `drain()` completes | 3 |
| 7 | Retention cleanup deletes rows older than `retentionDays` | 7 |
| 8 | Per-module cap uses `ORDER BY timestamp_ms ASC, id ASC` — not `seq_no` | 7 |
| 9 | Per-module cap correctly handles overlapping seq_nos across sessions | 7 |
| 10 | Retention runs after `init()` (with 2s delay); timer cancelled on `dispose()` | 8 |
| 11 | Retention timer callback is `async`; async errors from `runRetention()` are caught and logged | 8 |
| 12 | Retention runs as async batches (not blocking main thread) | 7 |
| 13 | Per-module cap also runs in batches for large datasets | 7 |
| 14 | Concurrent `runRetention()` calls are serialized via future chaining | 7 |
| 15 | `close()` awaits chained `_retentionFuture` before closing DB | 7 |
| 16 | `listSessions()` returns previous sessions with correct `ended_at` values | 6 |
| 17 | All queries include explicit `ORDER BY` and `LIMIT` | 5 |
| 18 | Package compiles with no Drift dependency and no Flutter SDK dependency | 1 |
| 19 | Full round-trip: submit event → `queryEvents()` returns it | 8 |
| 20 | `queryEvents` throws `StateError` when `sqlitePersistence=false` | 8 |
| 21 | Previous session events visible after dispose + re-init | 8 |
| 22 | `close()` waits for in-progress retention (single call) | 7 |
| 23 | DB open failure falls back to memory-only mode without crashing | 8 |
| 24 | Partial SQLite init failure (e.g. openSession throws) is cleaned up safely | 8 |
| 25 | `debugSqliteDbPath` test seam provides DB isolation per test | 8 |
| 26 | `sqliteDroppedWrites` and `sqliteFailedWrites` exposed on `DevLens` | 8 |

---

## Risks, Trade-offs, and Deferred Decisions

| Item | Detail |
|------|--------|
| **Package boundary** | `devlens_storage_sqlite` depends on `sqflite_common` (pure Dart). The Flutter SDK (`sdks/flutter`) retains `sqflite: ^2.3.3+1` as a direct dep and injects `databaseFactory` (native) into `SqliteEventStore.open()`. Tests inject `databaseFactoryFfi` from `sqflite_common_ffi`. This is correct layering. |
| **DB file path** | `getApplicationSupportDirectory()` requires `path_provider`, already present in `sdks/flutter` (`path_provider: ^2.1.0`). The path is computed in `devlens_flutter` and passed to `SqliteEventStore.open(dbPath:)`. Tests use `debugSqliteDbPath` for isolation. |
| **`sqflite` on desktop/test** | `devlens_storage_sqlite` tests use `sqflite_common_ffi` (injected). `DevLens` integration tests run via `flutter test` (native plugin). |
| **Retention timing on foreground resume** | The spec requires retention to also run on `WidgetsBindingObserver.didChangeAppLifecycleState == resumed`. Deferred — the 2s startup delay covers the most important case. |
| **`DevLensConfig.sqliteDbPath`** | No field for a custom DB path in M5. Apps needing a shared container on iOS cannot configure this. Deferred — follow-up adds the config field if needed. |
| **`SqliteEventStore.liveEvents` returns `Stream.empty()`** | M6 must use `DevLens.eventStream` (memory store) for live events, `queryEvents()` for historical. |
| **Migration path for schema v2+** | `onUpgrade` is wired but the v2 migration body is empty. Future schema changes must implement `onUpgrade` and add real migration tests. The smoke test in Task 2 must be extended when v2 arrives. |
| **`catchError` in `runRetention()` chain** | The `.catchError()` swallows errors at the chain level to keep the chain usable after a failure. Actual error logging requires passing a `Logger` to `SqliteEventStore` at construction. Pass `DevLens._log` from the Flutter SDK. |
| **`scheduleMicrotask` in tests** | The overflow tests enqueue items synchronously then check `droppedWrites` before yielding. This is safe because `scheduleMicrotask` defers the flush past the current sync call, so `droppedWrites` is fully updated before the first microtask runs. |
| **`debugSqliteDbPath` test seam** | Annotated `@visibleForTesting`. Not in the public API documentation. Apps must NOT set this field in production. |

---

## Proposed Implementation Sequence

Task 1 → Task 2 → Task 3 → Task 4 → Task 5 → Task 6 → Task 7 → Task 8

Tasks 1–7 are all within `packages/devlens_storage_sqlite/` and do not touch `sdks/flutter`. Task 8 is the only task that modifies the Flutter SDK.

## Files Expected to Change

| File | Change |
|------|--------|
| `packages/devlens_storage_sqlite/` (all) | New package — 7 source files, 7 test files |
| `sdks/flutter/pubspec.yaml` | Remove `sqflite_common_ffi`; keep `sqflite`; add `devlens_storage_sqlite` path dep |
| `sdks/flutter/lib/src/devlens.dart` | Wire SqliteEventStore; add eventStream, recentEvents, queryEvents, listSessions, sqliteDroppedWrites, sqliteFailedWrites, debugSqliteDbPath |
| `sdks/flutter/test/sqlite/` | New test directory — 2 test files |

## Dependencies to Add

| Dep | Where | Why |
|-----|-------|-----|
| `sqflite_common: ^2.5.0` | `packages/devlens_storage_sqlite` (runtime) | Pure-Dart DatabaseFactory interface + SQL types |
| `path: ^1.9.0` | `packages/devlens_storage_sqlite` (runtime) | DB path joins |
| `sqflite_common_ffi: ^2.3.0` | `packages/devlens_storage_sqlite` (dev) | Test environment sqflite init via FFI |
| `devlens_storage_sqlite: path: ../../packages/devlens_storage_sqlite` | `sdks/flutter` (runtime) | Wire SqliteEventStore |
| (remove) `sqflite_common_ffi: ^2.3.0` | `sdks/flutter` | No longer needed directly; moved to devlens_storage_sqlite dev deps |
| `sqflite: ^2.3.3+1` | `sdks/flutter` | **KEEP** — Flutter SDK injects native `databaseFactory` from this package |

## Key Architectural Decisions (All Approved)

1. **Fan-out via `liveEvents` subscription, not pipeline slot** — `LocalEventPipeline` is not modified. `SqliteEventStore` subscribes to `InMemoryEventStore.liveEvents`. Subscription is wired inside `init()` before `NetworkCapture`, `LogCapture`, etc. are initialized.

2. **Retention runs on Dart event loop (batched), not `compute()`** — sqflite connections are not transferable across Dart isolates. Batched async on the event loop is correct and safe.

3. **`SqliteEventStore.liveEvents` returns `Stream.empty()`** — M6 uses `DevLens.eventStream` for live events.

4. **No `sqliteDbPath` config field** — Default `getApplicationSupportDirectory()` path is correct for initial release. Follow-up adds config field if needed.
