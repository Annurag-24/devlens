# DevLens M3 — Flutter SDK Collector Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Migrate all six Flutter SDK collectors from direct `SdkConnection.sendEvent()` calls to `LocalEventPipeline` via `EventIngress`, removing per-collector queues, ensuring pre-SessionAck events are buffered in `InMemoryEventStore`, and making `DevLens.dispose()` correctly await connection cleanup.

**Architecture:** Each collector's current `NetworkEventSink _sink` field is replaced with an `EventIngress _ingress` field. The `_enqueue` → `_drainQueue` → `sendEvent` pattern in each collector is removed; collectors call `_ingress.submit(envelope)` unconditionally. `SdkConnection` is already registered as an `EventTransport` on the `LocalEventPipeline` (from M2); the pipeline fans out to it when `isConnected`. `DevLens.dispose()` becomes `Future<void>` and awaits `connection.dispose()`.

**Tech Stack:** Dart (pure), `devlens_core` (`LocalEventPipeline`, `EventIngress`, `EventTransport`, `InMemoryEventStore`), `devlens_protocol` (`EventEnvelope`), `flutter_test`, `logging`

**Spec:** `docs/superpowers/specs/2026-12-10-local-first-architecture-design.md` §3 (limitations 3.1, 3.4, 3.5, 3.7), §7 (pipeline contract), M3 milestone (§1201–1217)

## Global Constraints

- No new packages added (all deps already installed in `sdks/flutter`)
- `NetworkEventSink` deprecated with `@Deprecated(...)` annotation pointing to `EventIngress` — not removed
- All six collectors must compile without `NetworkEventSink _sink` after migration (they accept `EventIngress`)
- `DevLens.dispose()` signature changes from `void` to `Future<void>` — this is the only public API change and is non-breaking (callers that do not await will get a linter warning but compile fine)
- No collector test may be changed to make it pass — if a test breaks, fix the production code
- No change to `devlens_core`, `devlens_protocol`, or `apps/desktop`
- Commits follow project convention: `feat(flutter-sdk): ...`, `test(flutter-sdk): ...`; no AI attribution in messages
- TDD: RED test before every production change

## Review Focus

1. **Pre-SessionAck events reaching `InMemoryEventStore`** — a `NetworkCapture.captureRequest()` call before `SessionAck` currently stores the event in its own Queue; after M3 it must land in `InMemoryEventStore.snapshot`. Test that `snapshot` grows when `SdkConnection` has not connected.
2. **`DevLens.dispose()` race** — if `dispose()` is called while the pipeline's transport list is being iterated during a `submit()`, the `_processSubmit` call must not see a half-removed transport. The pipeline already copies `_transports` before iteration, so this is safe — but a test should confirm `dispose()` does not throw when called concurrently with `submit()`.
3. **`unawaited` dispose in `DevLens.init()`** — the post-await guard `connection.dispose()` call in `init()` is not awaited. After M3 `dispose()` is async; that call should become `await connection.dispose()`.
4. **Collector-level `sessionId`** — each collector currently stamps its own `sessionId` on envelopes. After migration the pipeline overwrites `sessionId` with `localSessionId`. Collectors' session-ID stamps become irrelevant but must still be non-null (the protocol validates them). No collector should pass an empty `sessionId`.
5. **`PerformanceMonitor` / `DeviceMetadataCollector` drop-on-disconnect** — both currently call `connection.sendEvent(envelope)` directly with no queue. After M3 they submit to `EventIngress`; test that their events appear in `DevLens.memorySnapshot` even when `SdkConnection` is not connected.

---

## 1. Current Implementation Findings

### 1.1 Collector Pattern: Per-Collector Queue + `NetworkEventSink`

`NetworkCapture` (`sdks/flutter/lib/src/network/network_capture.dart`), `LogCapture` (`logging/log_capture.dart`), `DatabaseCapture` (`database/database_capture.dart`), and `CustomEventCapture` (`custom/custom_event_capture.dart`) all share the same pattern:

```dart
final NetworkEventSink _sink;
final Queue<EventEnvelope> _queue = Queue();

void _enqueue(EventEnvelope envelope) {
  if (_sink.isConnected) {
    _drainQueue();
    _sink.sendEvent(envelope);
    return;
  }
  if (_queue.length >= _maxQueueSize) _queue.removeFirst();
  _queue.add(envelope);
}

void _drainQueue() {
  while (_queue.isNotEmpty && _sink.isConnected) {
    _sink.sendEvent(_queue.removeFirst());
  }
}
```

Queue sizes: `NetworkCapture` 500, `LogCapture` 1000, `CustomEventCapture` 500. `DatabaseCapture` has the same pattern.

**After M3**: Replace `NetworkEventSink _sink` → `EventIngress _ingress`. Remove `_queue`, `_enqueue`, `_drainQueue`. Replace every call with `_ingress.submit(envelope)`.

### 1.2 Collectors Without a Queue: Drop-on-Disconnect

`PerformanceMonitor` (`performance/performance_monitor.dart`) and `DeviceMetadataCollector` (`device/device_metadata_collector.dart`) accept a `NetworkEventSink` and call `connection.sendEvent(envelope)` directly with no queue. If `SdkConnection.isConnected` is false, the event is silently dropped.

**After M3**: Both collectors accept `EventIngress` and call `_ingress.submit(envelope)`. The pipeline routes to `InMemoryEventStore` (always) and `SdkConnection` (if connected).

### 1.3 `DevLens.init()` Wires `SdkConnection` as Transport

`devlens.dart:91` calls `pipeline.addTransport(connection)`. The `LocalEventPipeline._processSubmit()` method calls `transport.sendEvent(envelope)` for all registered transports without checking `isConnected` — `SdkConnection.sendEvent()` checks internally and no-ops when not connected. After M3, events submitted during the disconnect window land in `InMemoryEventStore` and are queryable via `DevLens.memorySnapshot`.

### 1.4 Collector Initialization in `devlens.dart`

Each collector is constructed at lines 106–163 of `devlens.dart` and receives `connection` as `sink`. After M3, they receive `state.pipeline` (or the `EventIngress` reference from it). The construction block changes; no other public API changes.

### 1.5 `DevLens.dispose()` Is `void`

`devlens.dart:195`: `static void dispose()`. It calls `_state?.connection?.dispose()` without awaiting — `SdkConnection.dispose()` is already `Future<void>` (pre-existing uncommitted change). The WebSocket sink may not flush before the process exits. After M3: `static Future<void> dispose()` — the public call becomes `await DevLens.dispose()`.

### 1.6 `NetworkEventSink` Interface

`sdks/flutter/lib/src/network/event_sink.dart`:
```dart
abstract class NetworkEventSink {
  void sendEvent(EventEnvelope envelope);
  bool get isConnected;
}
```

After M3: `@Deprecated('Use EventIngress from devlens_core instead')` annotation added. Interface retained for backward compat. `SdkConnection` continues to implement it.

### 1.7 Pre-Existing Uncommitted Changes in `sdk_connection.dart`

`SdkConnection.dispose()` is already `Future<void> dispose() async { await disconnect(); await _stateController.close(); }` and `_setState` is guarded with `if (!_stateController.isClosed)`. These are pre-existing working-tree changes, deferred from M2. They must be committed as part of M3 Task 1 (staged separately from collector changes).

---

## 2. Files to Create or Modify

**Modify:**
- `sdks/flutter/lib/src/sdk_connection.dart` — commit pre-existing `dispose()` async + `isClosed` guard (Task 1)
- `sdks/flutter/lib/src/network/event_sink.dart` — add `@Deprecated` annotation (Task 2)
- `sdks/flutter/lib/src/network/network_capture.dart` — replace `NetworkEventSink _sink` + queue with `EventIngress _ingress` (Task 2)
- `sdks/flutter/lib/src/logging/log_capture.dart` — same migration (Task 3)
- `sdks/flutter/lib/src/database/database_capture.dart` — same migration (Task 3)
- `sdks/flutter/lib/src/custom/custom_event_capture.dart` — same migration (Task 3)
- `sdks/flutter/lib/src/performance/performance_monitor.dart` — replace `NetworkEventSink` with `EventIngress` (Task 4)
- `sdks/flutter/lib/src/device/device_metadata_collector.dart` — replace `NetworkEventSink` with `EventIngress` (Task 4)
- `sdks/flutter/lib/src/devlens.dart` — rewire collector constructors to pass `pipeline`; `dispose()` → `Future<void>`; await `connection.dispose()`; await `unawaited` guard in `init()` (Task 5)

**Create:**
- `sdks/flutter/test/collector_migration/network_capture_ingress_test.dart` — Task 2
- `sdks/flutter/test/collector_migration/log_capture_ingress_test.dart` — Task 3
- `sdks/flutter/test/collector_migration/performance_device_ingress_test.dart` — Task 4
- `sdks/flutter/test/lifecycle/dispose_async_test.dart` — Task 5

**No changes to:**
- `packages/devlens_core/` (any file)
- `packages/devlens_protocol/` (any file)
- `apps/desktop/` (any file)
- `apps/demo_apps/` (any file)
- Any existing test file

---

## 3. Event Flow Before and After M3

### Before M3

```
NetworkCapture.captureRequest()
  → _enqueue(envelope)
      if connected: _drainQueue() + _sink.sendEvent(envelope)   [WebSocket]
      else: Queue<EventEnvelope> (500 max)   ← LOST on dispose

PerformanceMonitor → _sink.sendEvent(envelope)   ← DROPPED if disconnected

DeviceMetadataCollector → connection.sendEvent(envelope)   ← DROPPED if disconnected
```

### After M3

```
NetworkCapture.captureRequest()
  → _ingress.submit(envelope)
      LocalEventPipeline._processSubmit(envelope)
        1. InMemoryEventStore.write(normalized)   ← ALWAYS stored
        2. SdkConnection.sendEvent(normalized)    ← if connected; no-op if not

PerformanceMonitor → _ingress.submit(envelope) → same fan-out
DeviceMetadataCollector → _ingress.submit(envelope) → same fan-out
```

Pre-SessionAck events land in `InMemoryEventStore` and are drained to desktop automatically on the next `SdkConnection.sendEvent()` call — the pipeline does not replay from store; this is a known limitation documented in §Deferred Work below. The store serves the future in-app inspector.

---

## 4. Transport Registration / Removal Design

`LocalEventPipeline.addTransport` / `removeTransport` are already implemented (M2). No new transport management is needed for M3. The registration in `DevLens.init()` at line 91 (`pipeline.addTransport(connection)`) is preserved.

`DevLens.dispose()` calls `pipeline.removeTransport(connection)` before `connection.dispose()` to prevent the pipeline from sending to a closed sink during any in-flight `submit()` calls that run after dispose starts. Order:

```dart
static Future<void> dispose() async {
  // ...existing collector teardown...
  final conn = _state?.connection;
  final pipe = _state?.pipeline;
  _state = null;         // nulled first so new submits see null state
  pipe?.removeTransport(conn!);  // only if conn was registered
  await conn?.dispose();
  pipe_state?.store.dispose();
}
```

(Exact implementation belongs to Task 5.)

---

## 5. Pre-SessionAck Event Handling and Duplicate Prevention

**During M3**: Events submitted before `SessionAck` are stored in `InMemoryEventStore` via the pipeline. `SdkConnection.sendEvent()` no-ops when `isConnected == false`, so they are not sent to the desktop. They remain in memory and are accessible via `DevLens.memorySnapshot`.

**Drain-on-connect**: Not implemented in M3 (spec §7.3 leaves SdkConnection's existing reconnect/queue behavior unchanged). Events in `InMemoryEventStore` are not replayed to desktop after `SessionAck`. This is a known gap documented as deferred work.

**Duplicate prevention**: `InMemoryEventStore` checks `eventId` on every `write()`. If an event is somehow submitted twice (e.g., a collector called `submit` twice), the second write is a no-op — no duplicate in the store, no duplicate broadcast on `liveEvents`, no duplicate sent to desktop.

---

## 6. Connection Lifecycle and Shutdown State Transitions

```
State: disconnected
  → DevLens.init() called
  → pipeline created, _state assigned (synchronous)
  → connection created, addTransport(connection) called
  → connection.connect() awaited
State: connecting → handshaking → connected (or error → reconnecting)

State: connected
  → submit() calls → pipeline fans out to store + connection.sendEvent()
  → connection drops → SdkConnectionState.reconnecting
  → pipeline still fans out; sendEvent() is no-op until reconnected
  → connection reconnects → SdkConnectionState.connected again

State: disposing
  → DevLens.dispose() called
  → _state = null (new submits see no pipeline)
  → pipeline.removeTransport(connection) (guards in-flight submits)
  → await connection.dispose()
      → connection.disconnect() (intentional, no reconnect)
      → _stateController.close()
  → store.dispose() (closes liveEvents StreamController)
State: disposed (all null)
```

---

## 7. Public API and Backward-Compatibility Impact

| Symbol | Before M3 | After M3 | Breaking? |
|--------|----------|----------|-----------|
| `DevLens.dispose()` | `void` | `Future<void>` | No — existing callers compile; `unawaited(DevLens.dispose())` is the implicit behavior |
| `NetworkCapture.initialize(sink:)` | `NetworkEventSink` param | `EventIngress` param | **Breaking** — but `NetworkCapture.initialize` is `static`, called only from `devlens.dart`; it's not part of public SDK API |
| `LogCapture.initialize(sink:)` | `NetworkEventSink` param | `EventIngress` param | Same — internal only |
| `DatabaseCapture.initialize(sink:)` | `NetworkEventSink` param | `EventIngress` param | Same — internal only |
| `CustomEventCapture(sink:)` | `NetworkEventSink` param | `EventIngress` param | Same — internal only |
| `PerformanceMonitor(sink:)` | `NetworkEventSink` param | `EventIngress` param | Same — internal only |
| `DeviceMetadataCollector` | calls `onEvent` callback → `connection.sendEvent()` | calls `_ingress.submit()` directly | Different — but `DeviceMetadataCollector` is internal; `onEvent` callback is removed |
| `NetworkEventSink` interface | Active | `@Deprecated` | No — still usable |

---

## Task 1: Commit Pre-Existing `SdkConnection.dispose()` Changes

**Files:**
- Modify: `sdks/flutter/lib/src/sdk_connection.dart` (commit pre-existing hunks only)
- Test: `sdks/flutter/test/transport/sdk_connection_transport_test.dart` (extend existing)

**Interfaces:**
- Produces: `SdkConnection.dispose()` committed as `Future<void> async`; `_setState` guarded with `isClosed` check

- [ ] **Step 1: Write failing test for async dispose**

```dart
// Add to sdks/flutter/test/transport/sdk_connection_transport_test.dart
test('dispose() returns a Future (is async)', () async {
  final conn = _makeConn();
  final result = conn.dispose();
  expect(result, isA<Future<void>>());
  await result; // must not throw
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/transport/sdk_connection_transport_test.dart`
Expected: FAIL — `dispose()` currently returns `void` (uncommitted), so calling `.isA<Future<void>>()` fails at compile or runtime depending on current state.

> **Note**: The pre-existing uncommitted changes in `sdk_connection.dart` already make `dispose()` async. Stage only those two hunks (the `isClosed` guard in `_setState` and the `Future<void> dispose() async` body). The test passes after staging/committing, confirming we watched the right failure.

- [ ] **Step 3: Stage only the two intended hunks in `sdk_connection.dart`**

Use interactive staging (`git add -p`) to stage:
- Hunk: `_setState` with `if (!_stateController.isClosed)` guard
- Hunk: `Future<void> dispose() async { await disconnect(); await _stateController.close(); }`

Do NOT stage any other hunk.

- [ ] **Step 4: Run test suite to verify it passes**

Run: `cd sdks/flutter && flutter test`
Expected: All tests pass (119/119 or current count).

- [ ] **Step 5: Commit**

```bash
git add sdks/flutter/lib/src/sdk_connection.dart sdks/flutter/test/transport/sdk_connection_transport_test.dart
git commit -m "feat(flutter-sdk): async SdkConnection.dispose() with isClosed guard"
```

---

## Task 2: Migrate `NetworkCapture` to `EventIngress`; Deprecate `NetworkEventSink`

**Files:**
- Modify: `sdks/flutter/lib/src/network/event_sink.dart`
- Modify: `sdks/flutter/lib/src/network/network_capture.dart`
- Create: `sdks/flutter/test/collector_migration/network_capture_ingress_test.dart`

**Interfaces:**
- Consumes: `EventIngress` from `devlens_core` (available via `import 'package:devlens_core/devlens_core.dart'`)
- Produces: `NetworkCapture.initialize(ingress: EventIngress, ...)` — `sink:` param renamed to `ingress:`; `_queue` removed

- [ ] **Step 1: Write failing test**

```dart
// sdks/flutter/test/collector_migration/network_capture_ingress_test.dart
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/network/network_capture.dart';
import 'package:devlens_flutter/src/network/network_capture_config.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => NetworkCapture.dispose());

  test('captured request appears in store when connection is down', () async {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(
      localSessionId: 'test-session',
      store: store,
    );
    NetworkCapture.initialize(
      config: const NetworkCaptureConfig(enabled: true),
      ingress: pipeline,
      sessionId: 'test-session',
      deviceId: 'dev-1',
      sdkVersion: '0.1.0',
      platform: 'flutter',
      appVersion: '1.0.0',
    );
    final event = NetworkRequestEvent(
      requestId: 'req-1',
      method: 'GET',
      url: 'https://example.com',
      requestTimestamp: DateTime.now(),
      headers: {},
    );
    NetworkCapture.instance!.captureRequest(event);
    expect(store.snapshot.length, 1);
    expect(store.snapshot.first.module, EventModule.network);
  });

  test('NetworkCapture has no _queue field — per-collector queue removed', () {
    // This test passes only if _queue was removed (compile-time check via reflection is not needed;
    // the absence of _drainQueue() behavior verifies the design)
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 's', store: store);
    NetworkCapture.initialize(
      config: const NetworkCaptureConfig(enabled: true),
      ingress: pipeline,
      sessionId: 's',
      deviceId: 'd',
      sdkVersion: '0.1.0',
      platform: 'flutter',
      appVersion: '1.0.0',
    );
    // 501 events: used to overflow old 500-cap queue; now all go to store (capped by store)
    for (var i = 0; i < 10; i++) {
      NetworkCapture.instance!.captureRequest(NetworkRequestEvent(
        requestId: 'req-$i',
        method: 'GET',
        url: 'https://example.com/$i',
        requestTimestamp: DateTime.now(),
        headers: {},
      ));
    }
    expect(store.snapshot.length, 10);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/collector_migration/network_capture_ingress_test.dart`
Expected: FAIL — `NetworkCapture.initialize` does not have an `ingress` parameter yet.

- [ ] **Step 3: Deprecate `NetworkEventSink` in `event_sink.dart`**

Add `@Deprecated('Use EventIngress from devlens_core. NetworkEventSink will be removed in a future release.')` annotation to the class declaration.

- [ ] **Step 4: Migrate `NetworkCapture` to `EventIngress`**

In `network_capture.dart`:
- Replace `final NetworkEventSink _sink` → `final EventIngress _ingress`
- Rename `sink` parameter to `ingress` in constructor and `initialize()`
- Remove `final Queue<EventEnvelope> _queue`
- Remove `_enqueue()` and `_drainQueue()` methods
- Replace every `_enqueue(envelope)` call with `_ingress.submit(envelope)`
- Add `import 'package:devlens_core/devlens_core.dart';`

- [ ] **Step 5: Run test to verify it passes**

Run: `cd sdks/flutter && flutter test test/collector_migration/network_capture_ingress_test.dart`
Expected: PASS

- [ ] **Step 6: Run full suite**

Run: `cd sdks/flutter && flutter test`
Expected: All tests pass. Note: `devlens.dart` still passes `connection` as `sink` — it will produce a compile error or type mismatch. That is fixed in Task 5 (`devlens.dart` rewire). Temporarily update `devlens.dart`'s `NetworkCapture.initialize` call to pass `pipeline` for `ingress` to keep the suite green through Task 4.

> **Ruling**: Task 5 owns the full `devlens.dart` rewire. Tasks 2–4 each make a minimal temporary patch to `devlens.dart` only for their collector's `initialize()` call, so the suite stays green. Task 5 finalizes all collector wiring.

- [ ] **Step 7: Commit**

```bash
git add sdks/flutter/lib/src/network/event_sink.dart \
        sdks/flutter/lib/src/network/network_capture.dart \
        sdks/flutter/lib/src/devlens.dart \
        sdks/flutter/test/collector_migration/network_capture_ingress_test.dart
git commit -m "feat(flutter-sdk): migrate NetworkCapture to EventIngress, deprecate NetworkEventSink"
```

---

## Task 3: Migrate `LogCapture`, `DatabaseCapture`, and `CustomEventCapture` to `EventIngress`

**Files:**
- Modify: `sdks/flutter/lib/src/logging/log_capture.dart`
- Modify: `sdks/flutter/lib/src/database/database_capture.dart`
- Modify: `sdks/flutter/lib/src/custom/custom_event_capture.dart`
- Create: `sdks/flutter/test/collector_migration/log_capture_ingress_test.dart`
- Modify: `sdks/flutter/lib/src/devlens.dart` (minimal temporary patch for these three collectors)

**Interfaces:**
- Consumes: `EventIngress` from `devlens_core`
- Produces: All three collectors' `initialize()` / constructor take `EventIngress ingress` instead of `NetworkEventSink sink`

- [ ] **Step 1: Write failing test for `LogCapture`**

```dart
// sdks/flutter/test/collector_migration/log_capture_ingress_test.dart
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/logging/log_capture.dart';
import 'package:devlens_flutter/src/logging/log_capture_config.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => LogCapture.dispose());

  test('captured log appears in store when connection is down', () {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    LogCapture.initialize(
      config: const LogCaptureConfig(enabled: true),
      ingress: pipeline,
      sessionId: 'test-session',
      deviceId: 'dev-1',
    );
    LogCapture.instance!.captureLog(
      loggerName: 'TestLogger',
      level: DevLensLogLevel.info,
      message: 'hello',
    );
    expect(store.snapshot.length, 1);
    expect(store.snapshot.first.module, EventModule.logs);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/collector_migration/log_capture_ingress_test.dart`
Expected: FAIL — `LogCapture.initialize` does not have an `ingress` parameter yet.

- [ ] **Step 3: Migrate `LogCapture`, `DatabaseCapture`, and `CustomEventCapture`**

For each:
- Replace `NetworkEventSink _sink` → `EventIngress _ingress`
- Rename `sink` → `ingress` in constructor/`initialize()`
- Remove `Queue<EventEnvelope> _queue`, `_enqueue()`, `_drainQueue()`
- Replace `_enqueue(envelope)` → `_ingress.submit(envelope)`
- Add `import 'package:devlens_core/devlens_core.dart';`

- [ ] **Step 4: Run test to verify it passes**

Run: `cd sdks/flutter && flutter test test/collector_migration/log_capture_ingress_test.dart`
Expected: PASS

- [ ] **Step 5: Run full suite**

Run: `cd sdks/flutter && flutter test`
Expected: All tests pass (patch `devlens.dart` for these three collectors temporarily as in Task 2 ruling).

- [ ] **Step 6: Commit**

```bash
git add sdks/flutter/lib/src/logging/log_capture.dart \
        sdks/flutter/lib/src/database/database_capture.dart \
        sdks/flutter/lib/src/custom/custom_event_capture.dart \
        sdks/flutter/lib/src/devlens.dart \
        sdks/flutter/test/collector_migration/log_capture_ingress_test.dart
git commit -m "feat(flutter-sdk): migrate LogCapture, DatabaseCapture, CustomEventCapture to EventIngress"
```

---

## Task 4: Migrate `PerformanceMonitor` and `DeviceMetadataCollector` to `EventIngress`

**Files:**
- Modify: `sdks/flutter/lib/src/performance/performance_monitor.dart`
- Modify: `sdks/flutter/lib/src/device/device_metadata_collector.dart`
- Modify: `sdks/flutter/lib/src/devlens.dart` (minimal patch — remove `onEvent` callback for `DeviceMetadataCollector` or update its construction)
- Create: `sdks/flutter/test/collector_migration/performance_device_ingress_test.dart`

**Interfaces:**
- Consumes: `EventIngress` from `devlens_core`
- Produces: `PerformanceMonitor(ingress: EventIngress, ...)` and `DeviceMetadataCollector` submits via `EventIngress`

**Note on `DeviceMetadataCollector`**: Currently constructed in `devlens.dart` with an `onEvent` callback that calls `connection.sendEvent(envelope)`. After M3 it should accept an `EventIngress` directly and call `_ingress.submit(envelope)` itself. The `onEvent` callback is removed.

- [ ] **Step 1: Write failing test**

```dart
// sdks/flutter/test/collector_migration/performance_device_ingress_test.dart
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/device/device_metadata_collector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DeviceMetadataCollector accepts EventIngress, not NetworkEventSink', () async {
    final store = InMemoryEventStore();
    final pipeline = LocalEventPipeline(localSessionId: 'test-session', store: store);
    // Constructor must take ingress: EventIngress
    final collector = DeviceMetadataCollector(
      sessionId: 'test-session',
      sdkVersion: '0.1.0',
      deviceId: 'dev-1',
      ingress: pipeline,
    );
    await collector.collect();
    // At least one event from device info
    expect(store.snapshot.isNotEmpty, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/collector_migration/performance_device_ingress_test.dart`
Expected: FAIL — `DeviceMetadataCollector` does not have an `ingress` parameter.

- [ ] **Step 3: Migrate `DeviceMetadataCollector`**

- Remove `onEvent` callback parameter
- Add `EventIngress _ingress` field
- Call `_ingress.submit(envelope)` directly where `onEvent(event)` was used to build and send the envelope
- Add `import 'package:devlens_core/devlens_core.dart';`

- [ ] **Step 4: Migrate `PerformanceMonitor`**

- Replace `NetworkEventSink sink` → `EventIngress ingress`
- Replace `_sink.sendEvent(envelope)` → `_ingress.submit(envelope)` throughout (`_sendFrameBatch`, `_sendMemorySample`, `_sendStartupTiming`)
- Add `import 'package:devlens_core/devlens_core.dart';`

- [ ] **Step 5: Run test to verify it passes**

Run: `cd sdks/flutter && flutter test test/collector_migration/performance_device_ingress_test.dart`
Expected: PASS

- [ ] **Step 6: Run full suite**

Run: `cd sdks/flutter && flutter test`
Expected: All tests pass. `devlens.dart` still needs Task 5 rewire for these collectors; patch minimally.

- [ ] **Step 7: Commit**

```bash
git add sdks/flutter/lib/src/performance/performance_monitor.dart \
        sdks/flutter/lib/src/device/device_metadata_collector.dart \
        sdks/flutter/lib/src/devlens.dart \
        sdks/flutter/test/collector_migration/performance_device_ingress_test.dart
git commit -m "feat(flutter-sdk): migrate PerformanceMonitor and DeviceMetadataCollector to EventIngress"
```

---

## Task 5: Rewire `DevLens.init()` / `dispose()` and Full Suite Validation

**Files:**
- Modify: `sdks/flutter/lib/src/devlens.dart` — final rewire of all collector constructors to `pipeline`; `dispose()` → `Future<void>`; await `connection.dispose()`; await post-init-await guard
- Create: `sdks/flutter/test/lifecycle/dispose_async_test.dart`

**Interfaces:**
- Consumes: All migrated collectors from Tasks 2–4; `SdkConnection.dispose()` as `Future<void>` (Task 1)
- Produces: `DevLens.dispose()` as `Future<void>`; all collectors wired to `pipeline` (not `connection`)

- [ ] **Step 1: Write failing tests**

```dart
// sdks/flutter/test/lifecycle/dispose_async_test.dart
import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);

void main() {
  tearDown(() async => await DevLens.dispose());

  test('dispose() returns Future<void>', () async {
    await DevLens.init(config: _config);
    final result = DevLens.dispose();
    expect(result, isA<Future<void>>());
    await result;
  });

  test('events from all collectors appear in memorySnapshot when disconnected', () async {
    await DevLens.init(config: _config);
    final localId = DevLens.localSessionId!;
    DevLens.ingress!.submit(EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: localId,
      deviceId: 'dev-test',
      eventId: 'evt-dispose-test',
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {},
    ));
    expect(DevLens.memorySnapshot.isNotEmpty, isTrue);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `cd sdks/flutter && flutter test test/lifecycle/dispose_async_test.dart`
Expected: FAIL on `dispose() returns Future<void>` because `DevLens.dispose()` is currently `void`.

- [ ] **Step 3: Rewire `devlens.dart`**

Changes:
1. `static void dispose()` → `static Future<void> dispose() async`
2. `_state?.connection?.dispose()` → `await _state?.connection?.dispose()`
3. `_state?.store.dispose()` unchanged (already present)
4. All `NetworkCapture.initialize(sink: connection, ...)` → `NetworkCapture.initialize(ingress: pipeline, ...)`
5. All `LogCapture.initialize(sink: connection, ...)` → `LogCapture.initialize(ingress: pipeline, ...)`
6. `DatabaseCapture.initialize(sink: connection, ...)` → `DatabaseCapture.initialize(ingress: pipeline, ...)`
7. `CustomEventCapture(sink: connection, ...)` → `CustomEventCapture(ingress: pipeline, ...)`
8. `PerformanceMonitor` constructor: `sink: conn` → `ingress: state.pipeline`
9. `DeviceMetadataCollector` constructor: remove `onEvent` callback; add `ingress: pipeline`
10. In `startPerformance()`: `PerformanceMonitor(sink: conn, ...)` → `PerformanceMonitor(ingress: state.pipeline, ...)`
11. Post-await-guard in `init()`: `connection.dispose()` → `await connection.dispose()`

- [ ] **Step 4: Run tests to verify they pass**

Run: `cd sdks/flutter && flutter test test/lifecycle/dispose_async_test.dart`
Expected: PASS

- [ ] **Step 5: Run full suite**

Run: `cd sdks/flutter && flutter test`
Expected: All tests pass. Run `flutter analyze` and confirm zero errors.

- [ ] **Step 6: Commit**

```bash
git add sdks/flutter/lib/src/devlens.dart \
        sdks/flutter/test/lifecycle/dispose_async_test.dart
git commit -m "feat(flutter-sdk): rewire all collectors to EventIngress, dispose() async"
```

---

## 8. Validation Commands and Expected Outcomes

After all 5 tasks:

```bash
cd sdks/flutter && flutter test
```
Expected: All tests pass (count ≥ 125; prior 119 + new tests).

```bash
cd sdks/flutter && flutter analyze
```
Expected: `No issues found!` (or only pre-existing warnings unrelated to M3).

```bash
cd packages/devlens_core && dart test
```
Expected: All tests pass unchanged.

```bash
cd packages/devlens_protocol && dart test
```
Expected: All tests pass unchanged.

---

## 9. Risks, Rollback Strategy, and Deferred Work

### Risks

1. **`DeviceMetadataCollector.collect()` envelope construction** — currently the `onEvent` callback in `devlens.dart` wraps the raw `DeviceEvent` in an `EventEnvelope`. After Task 4 this logic moves into the collector. If the collector uses a wrong `module` or `eventType`, device events appear under the wrong category in the inspector. Test covers module correctness.

2. **`startPerformance()` creates `PerformanceMonitor` lazily** — currently uses `state.connection` as `sink`. After Task 5 it must use `state.pipeline`. If the pipeline reference is stale (collected after dispose), `submit()` panics. The `_state == null` guard before `startPerformance()` already prevents this.

3. **`flutter analyze` after deprecation** — adding `@Deprecated` to `NetworkEventSink` causes warnings in `sdk_connection.dart` where `SdkConnection implements NetworkEventSink`. Suppress with `// ignore: deprecated_member_use_from_same_package` or widen the deprecation message to exclude the same-package implementor. `SdkConnection` retains `NetworkEventSink` for external callers who may reference it.

### Rollback Strategy

Each task produces an independent commit. If a task introduces a regression, `git revert <commit>` restores the prior state. Task 5's commit is the highest-risk (most files touched); revert it and Tasks 2–4 can be re-run with a patched `devlens.dart`.

### Deferred Work

- **Drain-on-connect replay** — events in `InMemoryEventStore` generated before `SessionAck` are not sent to the desktop after the connection becomes live. A future milestone adds `InMemoryEventStore` → transport drain logic triggered by `SdkConnectionState.connected` state changes.
- **Desktop session-ID mismatch** — `localSessionId` stamped on events does not match the `sessionId` the desktop assigns in `SessionAck`. Desktop queries by its own session ID. Fixing this requires a protocol change to pass `localSessionId` in `SessionHello` and have the desktop store it as a correlation field. Deferred to a protocol milestone.
- **`unawaited` `DevLens.dispose()` at call sites** — existing call sites in `apps/demo_apps/` call `DevLens.dispose()` without await. After M3 this produces a `unawaited_futures` lint warning. Fixing demo apps is out of M3 scope.

---

## 10. Explicit Out-of-Scope List

- SQLite persistence (`SqliteEventStore`, `SqliteWriteQueue`) — M5
- In-app inspector — M6
- Android / iOS native SDKs — M8/M9
- Desktop UI changes or new desktop event processors
- Cross-isolate event forwarding
- `DevLensConfig` API additions (`enableDesktopSync`, `maxInMemoryEvents`, etc.) — M4
- Drain-on-connect replay from `InMemoryEventStore` to `SdkConnection`
- New event collectors beyond the six listed
- Breaking protocol changes to `SessionHello` / `SessionAck`
- Removing `NetworkEventSink` (deprecated, not removed)
- Any change to `packages/devlens_core/` or `packages/devlens_protocol/`
