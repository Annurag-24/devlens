# devlens_core M1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Create the `packages/devlens_core/` Dart package — the platform-agnostic local event pipeline that every future DevLens layer builds on.

**Architecture:** A single `LocalEventPipeline` accepts `EventEnvelope` objects from collectors via `EventIngress.submit()`, assigns a monotonic sequence number, deduplicates by `eventId`, writes synchronously to `InMemoryEventStore`, then fans out asynchronously to any registered `EventTransport` or `EventStoreConsumer`. The in-memory store is a dual-bounded ring buffer (count + bytes) with per-event truncation at 256 KB that preserves valid JSON.

**Tech Stack:** Dart ≥3.0.0, `devlens_protocol: 0.1.0` (path dep), `uuid: ^4.0.0`, `test: ^1.24.0`

**Spec:** `docs/superpowers/specs/2026-12-10-local-first-architecture-design.md`

## Global Constraints

- Package path: `packages/devlens_core/`
- Dart SDK: `>=3.0.0 <4.0.0`
- Zero Flutter dependency — pure Dart only; no `dart:ui`, no `WidgetsBinding`
- Zero sqflite dependency — persistence is handled by a future `devlens_storage_sqlite` package
- Reuse `EventEnvelope` from `devlens_protocol` unchanged; do not duplicate the type
- `devlens_protocol` added as a path dependency: `path: ../../packages/devlens_protocol`
- Default in-memory bounds: `maxEvents = 1000`, `maxBytes = 8 * 1024 * 1024` (8 MB)
- Per-event max size: `256 * 1024` bytes (256 KB) — truncate, never reject
- Truncation: JSON-aware; result must be valid JSON with `"_truncated": true` inserted as a top-level key
- `EventEnvelope` gains two new fields: `seqNo: int?` (null until pipeline assigns it) and `truncated: bool` (default false) — added in `devlens_protocol`, not in `devlens_core`
- `EventEnvelope.byteSize: int` cached property (UTF-8 byte length of `jsonEncode(toJson())`) — added in `devlens_protocol`
- SQLite write queue bounded at 500 pending writes — deferred to M3; plan the interface only
- No Flutter, no platform channels, no `dart:io` (keep testable with `dart test`)
- All public API in `lib/devlens_core.dart` barrel export
- Tests live at `packages/devlens_core/test/`; run with `dart test` from package root

## Review Focus

1. **Duplicate submitted twice before first flush** — `InMemoryEventStore` must drop the second silently and not emit on `liveEvents`, leaving no sequence gap.  
   → Added to Task 3, Step 1 as `test_duplicate_does_not_publish_or_gap_sequence`.

2. **Pipeline submit() called from two synchronous paths in same microtask** — sequence numbers must be strictly monotonic with no interleaving; Dart isolate guarantees this only if `_seqCounter` increments are not deferred.  
   → Added to Task 4, Step 1 as `test_concurrent_submit_sequence_monotonic`.

3. **Event exactly at 256 KB boundary** — events at exactly `maxEventBytes` must pass through untruncated; events at `maxEventBytes + 1` must be truncated.  
   → Added to Task 2, Step 1 as `test_truncation_boundary_exact` and `test_truncation_boundary_one_over`.

4. **EventTransport.sendEvent throws** — an exception from a transport must be caught and logged; it must not propagate to `submit()` caller or affect `InMemoryEventStore`.  
   → Added to Task 5, Step 1 as `test_transport_exception_isolated`.

5. **liveEvents broadcast stream listened after store already has events** — late subscriber gets no historical events (broadcast streams do not replay); only new submits arrive. Inspector must use `snapshot` for initial load, not `liveEvents`.  
   → Added to Task 3, Step 1 as `test_late_subscriber_gets_no_history`.

---

## File Map

```
packages/devlens_core/
├── pubspec.yaml                              CREATE
├── analysis_options.yaml                     CREATE
├── lib/
│   ├── devlens_core.dart                     CREATE  (barrel)
│   └── src/
│       ├── event_ingress.dart                CREATE  (abstract EventIngress)
│       ├── event_store.dart                  CREATE  (abstract EventStore + EventQuery)
│       ├── event_transport.dart              CREATE  (abstract EventTransport)
│       ├── in_memory_event_store.dart        CREATE  (InMemoryEventStore + _RingBuffer)
│       └── local_event_pipeline.dart         CREATE  (LocalEventPipeline)
└── test/
    ├── in_memory_event_store_test.dart        CREATE
    ├── local_event_pipeline_test.dart         CREATE
    └── helpers/
        └── test_envelopes.dart               CREATE  (factory helpers)

packages/devlens_protocol/
├── lib/src/event_envelope.dart               MODIFY  (add seqNo, truncated, byteSize)
└── test/event_envelope_test.dart             MODIFY  (add tests for new fields)
```

---

## Task 1: Extend EventEnvelope with seqNo, truncated, byteSize

**Files:**
- Modify: `packages/devlens_protocol/lib/src/event_envelope.dart`
- Modify: `packages/devlens_protocol/test/event_envelope_test.dart`

**Interfaces:**
- Produces: `EventEnvelope.seqNo: int?`, `EventEnvelope.truncated: bool`, `EventEnvelope.byteSize: int`
- Produces: `EventEnvelope copyWith({int? seqNo, bool? truncated, Map<String, dynamic>? payload})` — used by pipeline and truncation logic

- [ ] **Step 1: Write failing tests**

```dart
// packages/devlens_protocol/test/event_envelope_test.dart — add to existing file
test('seqNo defaults to null, truncated defaults to false', () {
  final e = EventEnvelope(
    protocolVersion: '1', sessionId: 's', deviceId: 'd',
    eventId: 'e', module: EventModule.logs, eventType: 'log',
    timestamp: DateTime.utc(2026), payload: {'msg': 'hi'},
  );
  expect(e.seqNo, isNull);
  expect(e.truncated, isFalse);
});

test('byteSize equals utf8 byte length of jsonEncode(toJson())', () {
  final e = _makeEnvelope({'msg': 'hello'});
  final expected = utf8.encode(jsonEncode(e.toJson())).length;
  expect(e.byteSize, expected);
});

test('copyWith seqNo produces new envelope with updated seqNo', () {
  final e = _makeEnvelope({}).copyWith(seqNo: 42);
  expect(e.seqNo, 42);
  expect(e.truncated, isFalse);
});

test('toJson includes seqNo when non-null and truncated when true', () {
  final e = _makeEnvelope({}).copyWith(seqNo: 1, truncated: true);
  final j = e.toJson();
  expect(j['seqNo'], 1);
  expect(j['truncated'], true);
});

test('toJson omits seqNo when null and omits truncated when false', () {
  final j = _makeEnvelope({}).toJson();
  expect(j.containsKey('seqNo'), isFalse);
  expect(j.containsKey('truncated'), isFalse);
});

test('fromJson round-trips seqNo and truncated', () {
  final original = _makeEnvelope({'x': 1}).copyWith(seqNo: 7, truncated: true);
  final roundTripped = EventEnvelope.fromJson(original.toJson());
  expect(roundTripped.seqNo, 7);
  expect(roundTripped.truncated, isTrue);
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd packages/devlens_protocol && dart test test/event_envelope_test.dart -v`  
Expected: compile error or test failures — `seqNo`, `truncated`, `byteSize`, `copyWith` not yet defined.

- [ ] **Step 3: Add `seqNo`, `truncated`, `byteSize`, `copyWith` to `EventEnvelope`**

Add to constructor: `this.seqNo, this.truncated = false`.  
Add lazy `byteSize` getter: compute once via `utf8.encode(jsonEncode(toJson())).length` and cache with a nullable backing field.  
Add `copyWith({int? seqNo, bool? truncated, Map<String, dynamic>? payload})`.  
In `toJson()`: emit `seqNo` only when non-null; emit `truncated: true` only when true.  
In `fromJson()`: parse `seqNo` as `int?`, `truncated` as `bool` defaulting to false.  
Add imports: `dart:convert`, `dart:typed_data`.

- [ ] **Step 4: Run tests**

Run: `cd packages/devlens_protocol && dart test test/event_envelope_test.dart -v`  
Expected: all new tests PASS; all existing tests PASS.

- [ ] **Step 5: Commit**

```bash
git add packages/devlens_protocol/lib/src/event_envelope.dart \
        packages/devlens_protocol/test/event_envelope_test.dart
git commit -m "feat(protocol): add seqNo, truncated, byteSize, copyWith to EventEnvelope"
```

---

## Task 2: Scaffold devlens_core package + truncation utility

**Files:**
- Create: `packages/devlens_core/pubspec.yaml`
- Create: `packages/devlens_core/analysis_options.yaml`
- Create: `packages/devlens_core/lib/devlens_core.dart`
- Create: `packages/devlens_core/lib/src/event_ingress.dart`
- Create: `packages/devlens_core/lib/src/event_store.dart`
- Create: `packages/devlens_core/lib/src/event_transport.dart`
- Create: `packages/devlens_core/test/helpers/test_envelopes.dart`
- Create: `packages/devlens_core/test/in_memory_event_store_test.dart` (skeleton only — real tests in Task 3)

**Interfaces:**
- Consumes: `EventEnvelope` (with new fields) from Task 1
- Produces:

```dart
// event_ingress.dart
abstract class EventIngress {
  void submit(EventEnvelope envelope);
}

// event_store.dart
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
  void write(EventEnvelope envelope);           // synchronous
  Stream<EventEnvelope> get liveEvents;         // broadcast, never null
  List<EventEnvelope> get snapshot;             // synchronous copy
  Future<List<EventEnvelope>> query(EventQuery q);
  Future<void> clear({String? sessionId});
}

// event_transport.dart
abstract class EventTransport {
  void sendEvent(EventEnvelope envelope);       // fire-and-forget
  bool get isConnected;
}
```

- Produces: `EventEnvelope _truncatePayload(EventEnvelope e, int maxBytes)` — private to `in_memory_event_store.dart`; spec: truncate the JSON-encoded payload string at `maxBytes`, then re-parse the truncated string to find the last complete top-level key-value pair boundary, insert `"_truncated": true`, and return a `copyWith(payload: truncatedPayload, truncated: true)`. See algorithm note in Step 3.

- [ ] **Step 1: Write failing truncation tests**

```dart
// packages/devlens_core/test/in_memory_event_store_test.dart
// Import the store file once it exists; for now, test the truncation helper via the store.

test('test_truncation_boundary_exact: event at exactly maxEventBytes is not truncated', () {
  final store = InMemoryEventStore(maxEventBytes: 500);
  final e = _envelopeWithByteSize(500, store); // helper that crafts payload to hit target
  store.write(e);
  expect(store.snapshot.first.truncated, isFalse);
});

test('test_truncation_boundary_one_over: event one byte over maxEventBytes is truncated', () {
  final store = InMemoryEventStore(maxEventBytes: 500);
  final e = _envelopeWithByteSize(501, store);
  store.write(e);
  expect(store.snapshot.first.truncated, isTrue);
  expect(store.snapshot.first.payload['_truncated'], true);
});

test('truncated payload is valid JSON (no broken strings or structures)', () {
  final store = InMemoryEventStore(maxEventBytes: 200);
  final e = _makeEnvelope({'data': 'x' * 500});
  store.write(e);
  final stored = store.snapshot.first;
  expect(stored.truncated, isTrue);
  expect(() => jsonEncode(stored.payload), returnsNormally);
});

test('_truncated key is inserted at top level of payload', () {
  final store = InMemoryEventStore(maxEventBytes: 200);
  final e = _makeEnvelope({'data': 'x' * 500});
  store.write(e);
  expect(store.snapshot.first.payload['_truncated'], isTrue);
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd packages/devlens_core && dart test test/in_memory_event_store_test.dart -v`  
Expected: compile error — `InMemoryEventStore` not yet defined.

- [ ] **Step 3: Create package scaffold and abstract contracts**

`pubspec.yaml`:
```yaml
name: devlens_core
description: DevLens local event pipeline — platform-agnostic, no Flutter, no sqflite.
version: 0.1.0
publish_to: none
environment:
  sdk: '>=3.0.0 <4.0.0'
dependencies:
  devlens_protocol:
    path: ../../packages/devlens_protocol
  uuid: ^4.0.0
dev_dependencies:
  lints: ^5.0.0
  test: ^1.24.0
```

`analysis_options.yaml`: copy from `packages/devlens_protocol/analysis_options.yaml`.

Create `lib/src/event_ingress.dart`, `lib/src/event_store.dart`, `lib/src/event_transport.dart` with the signatures from the Interfaces block above.

Create `lib/devlens_core.dart` exporting all three.

Create `test/helpers/test_envelopes.dart` with:
- `EventEnvelope makeEnvelope(Map<String, dynamic> payload, {String sessionId = 's1'})` — builds a minimal valid envelope
- `EventEnvelope envelopeWithByteSize(int targetBytes, {String sessionId = 's1'})` — builds envelope whose `byteSize` is as close to `targetBytes` as possible using a string-padded payload

**Truncation algorithm note** (for `_truncatePayload`, to be implemented in Task 3 alongside `InMemoryEventStore`):
1. JSON-encode the full payload to a string `raw`.
2. If `raw.length` in bytes ≤ `maxBytes`, return envelope unchanged.
3. Truncate `raw` to `maxBytes` bytes at a valid UTF-8 boundary.
4. Walk backwards from the truncation point to find the last `,` or `{` that leaves valid JSON when the string is closed with `}`; this is the "last complete key" boundary.
5. Build a new payload map by decoding only the substring up to that boundary (wrapped in `{...}`), then set `payload['_truncated'] = true`.
6. Return `envelope.copyWith(payload: newPayload, truncated: true)`.

- [ ] **Step 4: Run dart pub get**

Run: `cd packages/devlens_core && dart pub get`  
Expected: resolves without error.

- [ ] **Step 5: Commit scaffold**

```bash
git add packages/devlens_core/
git commit -m "feat(core): scaffold devlens_core package with abstract contracts"
```

---

## Task 3: InMemoryEventStore — ring buffer, eviction, live stream

**Files:**
- Create: `packages/devlens_core/lib/src/in_memory_event_store.dart`
- Modify: `packages/devlens_core/lib/devlens_core.dart` (add export)
- Modify: `packages/devlens_core/test/in_memory_event_store_test.dart` (complete test suite)

**Interfaces:**
- Consumes: `EventStore`, `EventQuery` from Task 2; `EventEnvelope` with `seqNo`, `truncated`, `byteSize` from Task 1
- Produces:

```dart
class InMemoryEventStore implements EventStore {
  InMemoryEventStore({
    this.maxEvents = 1000,
    this.maxBytes = 8 * 1024 * 1024,
    this.maxEventBytes = 256 * 1024,
  });

  final int maxEvents;
  final int maxBytes;
  final int maxEventBytes;

  @override void write(EventEnvelope envelope);       // sync; truncates if needed; deduplicates
  @override Stream<EventEnvelope> get liveEvents;    // broadcast StreamController
  @override List<EventEnvelope> get snapshot;        // unmodifiable list copy
  @override Future<List<EventEnvelope>> query(EventQuery q);  // filters snapshot
  @override Future<void> clear({String? sessionId});

  void dispose();  // closes liveEvents broadcast stream
}
```

- [ ] **Step 1: Write failing tests** (complete the test file from Task 2)

```dart
// Add these tests to in_memory_event_store_test.dart:

group('eviction', () {
  test('oldest event is evicted when maxEvents exceeded', () {
    final store = InMemoryEventStore(maxEvents: 2, maxBytes: 10 * 1024 * 1024);
    final e1 = makeEnvelope({'n': 1}, eventId: 'id1');
    final e2 = makeEnvelope({'n': 2}, eventId: 'id2');
    final e3 = makeEnvelope({'n': 3}, eventId: 'id3');
    store.write(e1); store.write(e2); store.write(e3);
    final ids = store.snapshot.map((e) => e.eventId).toList();
    expect(ids, ['id2', 'id3']);
  });

  test('oldest event is evicted when maxBytes exceeded', () {
    // Create store with maxBytes just big enough for 2 small events
    final store = InMemoryEventStore(maxEvents: 1000, maxBytes: 300);
    // Write events until third causes eviction of first
    final e1 = makeEnvelope({'x': 'a' * 50}, eventId: 'id1');
    final e2 = makeEnvelope({'x': 'b' * 50}, eventId: 'id2');
    final e3 = makeEnvelope({'x': 'c' * 50}, eventId: 'id3');
    store.write(e1); store.write(e2); store.write(e3);
    expect(store.snapshot.map((e) => e.eventId), isNot(contains('id1')));
  });

  test('totalBytes never exceeds maxBytes after eviction', () {
    final store = InMemoryEventStore(maxEvents: 1000, maxBytes: 500);
    for (var i = 0; i < 20; i++) {
      store.write(makeEnvelope({'x': 'y' * 20}, eventId: 'id$i'));
    }
    final total = store.snapshot.fold<int>(0, (s, e) => s + e.byteSize);
    expect(total, lessThanOrEqualTo(500));
  });
});

group('deduplication', () {
  test('test_duplicate_does_not_publish_or_gap_sequence: second write of same eventId is dropped', () async {
    final store = InMemoryEventStore();
    final emitted = <EventEnvelope>[];
    store.liveEvents.listen(emitted.add);
    final e = makeEnvelope({'x': 1}, eventId: 'dup');
    store.write(e);
    store.write(e);
    await Future<void>.delayed(Duration.zero);
    expect(store.snapshot.length, 1);
    expect(emitted.length, 1);
  });
});

group('liveEvents stream', () {
  test('test_late_subscriber_gets_no_history', () async {
    final store = InMemoryEventStore();
    store.write(makeEnvelope({'x': 1}, eventId: 'early'));
    final received = <EventEnvelope>[];
    store.liveEvents.listen(received.add);
    await Future<void>.delayed(Duration.zero);
    expect(received, isEmpty);
  });

  test('new write after subscribe is received', () async {
    final store = InMemoryEventStore();
    final received = <EventEnvelope>[];
    store.liveEvents.listen(received.add);
    store.write(makeEnvelope({'x': 1}, eventId: 'new'));
    await Future<void>.delayed(Duration.zero);
    expect(received.length, 1);
  });
});

group('query', () {
  test('filters by sessionId', () async {
    final store = InMemoryEventStore();
    store.write(makeEnvelope({'x': 1}, sessionId: 'A', eventId: 'e1'));
    store.write(makeEnvelope({'x': 2}, sessionId: 'B', eventId: 'e2'));
    final results = await store.query(EventQuery(sessionId: 'A', limit: 100));
    expect(results.map((e) => e.sessionId), everyElement('A'));
  });

  test('respects limit', () async {
    final store = InMemoryEventStore();
    for (var i = 0; i < 10; i++) {
      store.write(makeEnvelope({'i': i}, sessionId: 's', eventId: 'e$i'));
    }
    final results = await store.query(EventQuery(sessionId: 's', limit: 3));
    expect(results.length, 3);
  });

  test('ascending: false returns most recent first', () async {
    final store = InMemoryEventStore();
    for (var i = 0; i < 3; i++) {
      store.write(makeEnvelope({'i': i}, sessionId: 's', eventId: 'e$i'));
    }
    final results = await store.query(EventQuery(sessionId: 's', limit: 10, ascending: false));
    expect(results.first.seqNo, greaterThan(results.last.seqNo!));
  });
});

group('clear', () {
  test('clear() with no sessionId removes all events', () async {
    final store = InMemoryEventStore();
    store.write(makeEnvelope({'x': 1}, eventId: 'e1'));
    await store.clear();
    expect(store.snapshot, isEmpty);
  });

  test('clear(sessionId: s) removes only that session', () async {
    final store = InMemoryEventStore();
    store.write(makeEnvelope({'x': 1}, sessionId: 'A', eventId: 'e1'));
    store.write(makeEnvelope({'x': 2}, sessionId: 'B', eventId: 'e2'));
    await store.clear(sessionId: 'A');
    expect(store.snapshot.map((e) => e.sessionId), everyElement('B'));
  });
});

group('dispose', () {
  test('liveEvents stream closes on dispose', () async {
    final store = InMemoryEventStore();
    bool done = false;
    store.liveEvents.listen((_) {}, onDone: () => done = true);
    store.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(done, isTrue);
  });
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd packages/devlens_core && dart test test/in_memory_event_store_test.dart -v`  
Expected: compile error — `InMemoryEventStore` not yet defined.

- [ ] **Step 3: Implement `InMemoryEventStore` and `_RingBuffer` in `lib/src/in_memory_event_store.dart`**

`_RingBuffer` is an internal class holding a `Queue<EventEnvelope>`, a `Set<String>` of seen `eventId`s, and `int _totalBytes`. `add(EventEnvelope)` evicts oldest while count ≥ `maxCount` or `_totalBytes + e.byteSize > maxBytes`, then appends. Returns `bool` — true if added, false if duplicate.

`InMemoryEventStore.write()` applies `_truncatePayload` if `envelope.byteSize > maxEventBytes`, then delegates to `_RingBuffer.add()`. If added (not duplicate), emits on the `StreamController<EventEnvelope>.broadcast()`.

`snapshot` returns `List.unmodifiable(_buffer._events.toList())`.

`query()` filters snapshot synchronously by `sessionId`, `module`, `eventType`, `afterSeqNo`; sorts by `seqNo` ascending or descending; applies `limit`. Returns as `Future.value(...)`.

`_truncatePayload`: implement the algorithm from Task 2 Step 3. Use `json.decode` / `json.encode` from `dart:convert` — build the truncated map by iterating the original map's entries in order, appending each entry to a new map, checking byte size after each, stopping when the next entry would exceed the limit, then setting `_truncated: true`.

- [ ] **Step 4: Run tests**

Run: `cd packages/devlens_core && dart test test/in_memory_event_store_test.dart -v`  
Expected: all tests PASS.

- [ ] **Step 5: Commit**

```bash
git add packages/devlens_core/lib/src/in_memory_event_store.dart \
        packages/devlens_core/lib/devlens_core.dart \
        packages/devlens_core/test/in_memory_event_store_test.dart
git commit -m "feat(core): InMemoryEventStore with ring buffer, truncation, deduplication"
```

---

## Task 4: LocalEventPipeline — sequencing, fan-out, error isolation

**Files:**
- Create: `packages/devlens_core/lib/src/local_event_pipeline.dart`
- Modify: `packages/devlens_core/lib/devlens_core.dart` (add export)
- Create: `packages/devlens_core/test/local_event_pipeline_test.dart`

**Interfaces:**
- Consumes: `EventIngress`, `EventStore`, `InMemoryEventStore`, `EventTransport` from Tasks 2–3
- Produces:

```dart
class LocalEventPipeline implements EventIngress {
  LocalEventPipeline({
    required String localSessionId,
    required EventStore store,
  });

  final String localSessionId;

  void addTransport(EventTransport transport);
  void removeTransport(EventTransport transport);

  @override
  void submit(EventEnvelope envelope);  // synchronous path; see delivery contract below
}
```

Delivery contract for `submit()`:
1. Set `envelope.sessionId = localSessionId` (via `copyWith`)
2. If `envelope.timestamp` is not set (epoch zero), set to `DateTime.now().toUtc()` — carry through as-is otherwise
3. Assign `seqNo` from an internal `_seqCounter` (starts at 1, `_seqCounter++` before assigning — synchronous, no await)
4. Call `store.write(envelope)` — synchronous; this is the live path
5. For each registered `EventTransport`: call `unawaited(_safeTransportSend(transport, envelope))` — any exception is caught and ignored (logged via `print` in this release; `devlens_core` has no logger dep)

- [ ] **Step 1: Write failing tests**

```dart
// packages/devlens_core/test/local_event_pipeline_test.dart

test('submit assigns monotonically increasing seqNo starting at 1', () {
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
  pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
  final seqNos = store.snapshot.map((e) => e.seqNo).toList();
  expect(seqNos, [1, 2]);
});

test('test_concurrent_submit_sequence_monotonic: submit called twice synchronously produces gap-free seqNos', () {
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  // Two calls in the same synchronous frame
  pipeline.submit(makeEnvelope({'n': 1}, eventId: 'e1'));
  pipeline.submit(makeEnvelope({'n': 2}, eventId: 'e2'));
  final seq = store.snapshot.map((e) => e.seqNo!).toList()..sort();
  expect(seq, [1, 2]);  // no gaps, no duplicates
});

test('submit overwrites sessionId with localSessionId', () {
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(localSessionId: 'my-session', store: store);
  pipeline.submit(makeEnvelope({'x': 1}, sessionId: 'wrong', eventId: 'e1'));
  expect(store.snapshot.first.sessionId, 'my-session');
});

test('submit forwards envelope to registered transport', () async {
  final store = InMemoryEventStore();
  final transport = _CapturingTransport();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  pipeline.addTransport(transport);
  pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
  await Future<void>.delayed(Duration.zero);
  expect(transport.received.length, 1);
});

test('removed transport does not receive new events', () async {
  final store = InMemoryEventStore();
  final transport = _CapturingTransport();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  pipeline.addTransport(transport);
  pipeline.removeTransport(transport);
  pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
  await Future<void>.delayed(Duration.zero);
  expect(transport.received, isEmpty);
});

test('test_transport_exception_isolated: throwing transport does not prevent store write', () async {
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  pipeline.addTransport(_ThrowingTransport());
  pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
  await Future<void>.delayed(Duration.zero);
  expect(store.snapshot.length, 1);  // store write succeeded
});

test('submit returns before async transport send completes', () {
  // submit() must be synchronous; store must have the event immediately
  final store = InMemoryEventStore();
  final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
  pipeline.addTransport(_SlowTransport());  // sleeps 100ms
  pipeline.submit(makeEnvelope({'x': 1}, eventId: 'e1'));
  // synchronous check — no await
  expect(store.snapshot.length, 1);
});
```

Add to test file:
```dart
class _CapturingTransport implements EventTransport {
  final received = <EventEnvelope>[];
  @override void sendEvent(EventEnvelope e) => received.add(e);
  @override bool get isConnected => true;
}
class _ThrowingTransport implements EventTransport {
  @override void sendEvent(EventEnvelope e) => throw Exception('transport error');
  @override bool get isConnected => true;
}
class _SlowTransport implements EventTransport {
  @override Future<void> sendEvent(EventEnvelope e) async => await Future<void>.delayed(const Duration(milliseconds: 100));
  @override bool get isConnected => true;
}
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd packages/devlens_core && dart test test/local_event_pipeline_test.dart -v`  
Expected: compile error — `LocalEventPipeline` not defined.

- [ ] **Step 3: Implement `LocalEventPipeline` in `lib/src/local_event_pipeline.dart`**

`_seqCounter` is a plain `int` field starting at 0; `submit()` does `final seq = ++_seqCounter` synchronously before any await.

`_transports` is a `List<EventTransport>`.

`_safeTransportSend(EventTransport t, EventEnvelope e)` is `Future<void>` that calls `t.sendEvent(e)` inside a try-catch; on exception prints `'[devlens_core] transport error: $err'`.

- [ ] **Step 4: Run tests**

Run: `cd packages/devlens_core && dart test test/local_event_pipeline_test.dart -v`  
Expected: all tests PASS.

- [ ] **Step 5: Run full package test suite**

Run: `cd packages/devlens_core && dart test -v`  
Expected: all tests PASS.

- [ ] **Step 6: Commit**

```bash
git add packages/devlens_core/lib/src/local_event_pipeline.dart \
        packages/devlens_core/lib/devlens_core.dart \
        packages/devlens_core/test/local_event_pipeline_test.dart
git commit -m "feat(core): LocalEventPipeline with sequencing, fan-out, and error isolation"
```

---

## Task 5: Usage example + package documentation

**Files:**
- Create: `packages/devlens_core/example/basic_usage.dart`
- Modify: `packages/devlens_core/pubspec.yaml` (no-op check — ensure `example/` is listed or ignored)

**Interfaces:**
- Consumes: all public API from Tasks 2–4

- [ ] **Step 1: Write `example/basic_usage.dart`** — a `main()` that creates `InMemoryEventStore`, creates `LocalEventPipeline`, submits three events, prints the snapshot. No test runner needed; it must compile and run without error.

- [ ] **Step 2: Run example**

Run: `cd packages/devlens_core && dart run example/basic_usage.dart`  
Expected: prints 3 events with ascending seqNos; no errors.

- [ ] **Step 3: Run protocol tests to confirm backward compatibility**

Run: `cd packages/devlens_protocol && dart test -v`  
Expected: all existing tests PASS (new fields are additive/optional).

- [ ] **Step 4: Final full test run**

Run: `cd packages/devlens_core && dart test -v`  
Expected: all tests PASS.

Run: `cd packages/devlens_protocol && dart test -v`  
Expected: all tests PASS.

- [ ] **Step 5: Commit**

```bash
git add packages/devlens_core/example/
git commit -m "docs(core): add basic usage example for devlens_core"
```

---

## Acceptance Criteria Checklist

Before calling M1 complete:

- [ ] `dart test` passes in `packages/devlens_core/` with zero failures
- [ ] `dart test` passes in `packages/devlens_protocol/` with zero failures  
- [ ] `InMemoryEventStore` enforces both count AND byte bounds independently
- [ ] Truncation produces valid JSON with `_truncated: true` in payload
- [ ] Events at exactly `maxEventBytes` are NOT truncated
- [ ] Duplicate `eventId` writes are silently dropped — no emit, no sequence gap
- [ ] `submit()` is synchronous; store has the event before `submit()` returns
- [ ] Transport exceptions do not propagate to `submit()` caller
- [ ] `liveEvents` is a broadcast stream that does not replay history to late subscribers
- [ ] `LocalEventPipeline` overwrites `sessionId` with its own `localSessionId`
- [ ] `seqNo` starts at 1 and is strictly monotonic within a pipeline instance
- [ ] No Flutter, sqflite, or platform-channel imports anywhere in `packages/devlens_core/`
- [ ] `packages/desktop/` and `sdks/flutter/` are unmodified
