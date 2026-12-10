# DevLens Local-First Architecture Design

**Date:** 2026-12-10  
**Status:** Revised — pending final review  
**Scope:** Phase 1 architecture audit + target design for local-first inspector  
**Storage decision:** Bounded in-memory buffer (live delivery, dual-bound: count + bytes) + optional SQLite (persistent history, raw sqflite)

**Decisions log:**
1. No local HTTP server — inspector runs inside the host app only; desktop remains optional companion via authenticated WebSocket.
2. Main-isolate event capture only in this release; cross-isolate forwarding deferred behind a clean ingress interface.
3. Native Kotlin and Swift SDKs retained; parity enforced via language-neutral protocol contract and shared golden fixtures.
4. Raw sqflite for optional Flutter SQLite package; desktop keeps its existing Drift database independently.
5. Local debugging requires zero network config; desktop-sync is an explicit opt-in; pairingToken/serverHost preserved for backward compatibility.

---

## 1. Current Architecture Map

### 1.1 Package / App Inventory

| Package | Path | Role |
|---------|------|------|
| `devlens_protocol` | `packages/devlens_protocol/` | Shared event models, serialization, protocol constants (Dart) |
| `devlens_flutter` (SDK) | `sdks/flutter/` | Flutter SDK — collectors, transport client, public API |
| `devlens_android` | `sdks/android/` | Android SDK — OkHttp interceptor, collectors, WS client (Kotlin) |
| `devlens_ios` (Swift) | `sdks/ios/` | iOS SDK — URLSession delegate, collectors, WS client (Swift) |
| `devlens_flutter_plugin_api` | `packages/devlens_flutter/` | Empty — `.gitkeep` only; reserved for future plugin API surface |
| `devlens_plugin_api` | `packages/devlens_plugin_api/` | Empty — `.gitkeep` only; reserved for platform-agnostic plugin API |
| `apps/desktop` | `apps/desktop/` | macOS/Windows/Linux desktop inspector (Flutter + Riverpod + Drift) |
| `apps/demo_apps/flutter_demo` | `apps/demo_apps/flutter_demo/` | Reference demo app wired to the Flutter SDK |
| `apps/demo_apps/android_demo` | `apps/demo_apps/android_demo/` | Android reference demo |
| `apps/demo_apps/ios_demo` | `apps/demo_apps/ios_demo/` | iOS reference demo |

### 1.2 Flutter SDK Internal Structure

```
sdks/flutter/lib/src/
├── devlens.dart                  — Public facade (static singleton)
├── devlens_config.dart           — Connection + feature config
├── devlens_exceptions.dart       — Exception types
├── device_id_manager.dart        — Persistent device UUID (SharedPreferences)
├── sdk_connection.dart           — WebSocket transport + pairing handshake
├── network/
│   ├── event_sink.dart           — NetworkEventSink interface (to be superseded)
│   ├── network_capture.dart      — HTTP capture, in-memory queue (500 max)
│   ├── network_capture_config.dart
│   ├── network_event_builder.dart — Request/response/failure builders + redaction
│   └── network_redactor.dart
├── logging/
│   ├── log_capture.dart          — Dart logging bridge, in-memory queue (1000 max)
│   ├── log_capture_config.dart
│   ├── log_redactor.dart
│   └── devlens_logger.dart       — Logger wrapper for user-facing API
├── database/
│   ├── database_capture.dart     — Query/schema/connection events, batch timer
│   ├── database_capture_config.dart
│   └── database_event_builder.dart
├── performance/
│   ├── performance_monitor.dart  — Frame + memory + startup collectors
│   ├── frame_collector.dart
│   ├── memory_collector.dart
│   └── startup_collector.dart
├── device/
│   └── device_metadata_collector.dart — Platform info via device_info_plus
├── custom/
│   ├── custom_event_capture.dart — track() / breadcrumb(), queue (500 max)
│   └── custom_redactor.dart
└── interceptors/
    ├── dio_interceptor.dart      — Dio integration
    └── http_client_interceptor.dart — dart:io HttpClient integration
```

### 1.3 Desktop App Internal Structure

```
apps/desktop/lib/core/
├── transport/
│   ├── transport_server.dart     — WebSocket server (shelf_web_socket), port 8765
│   ├── transport_config.dart     — Host/port/TLS/pairing config
│   ├── transport_state.dart      — TransportListening/Starting/Stopped/Error
│   ├── connection_orchestrator.dart — Wires server events → processors
│   ├── connected_client.dart     — Per-client state (pairingState, sessionId)
│   └── client_event.dart         — ClientEvent sealed class
├── pairing/
│   ├── pairing_service.dart      — Token generation (300s expiry), validation
│   └── pairing_token.dart
├── session/
│   ├── session_manager.dart      — Creates / terminates DebugSession
│   ├── debug_session.dart        — Session model
│   └── session_repository.dart   — SQLite persistence via drift
├── network/  log_inspector/  database/  performance/  device/  custom/  timeline/
│   └── [module]_event_processor.dart + [module]_event_repository.dart (each module)
├── storage/
│   └── app_database.dart         — Drift database root
├── tls/
│   └── tls_config.dart
└── providers/
    ├── transport_provider.dart   — Riverpod providers for all core services
    ├── network_provider.dart
    └── storage_provider.dart
```

---

## 2. Current Event Flow

### 2.1 SDK-Side Event Flow

```
App Code
  │
  ├─ DioInterceptor / HttpClientInterceptor
  │       └── NetworkCapture.captureRequest/Response/Failure()
  │               └── _enqueue(EventEnvelope)
  │                       if connected → _drainQueue() + sendEvent()
  │                       else         → bounded Queue<EventEnvelope> (500 max)
  │
  ├─ DevLensLogger.log() / Dart logging bridge
  │       └── LogCapture.captureLog()
  │               └── _enqueue() [same pattern, 1000 max]
  │
  ├─ SqfliteDevLensPlugin / DatabaseCapture.recordQuery()
  │       └── _enqueue() + periodic flush timer (batchMaxAgeMs)
  │
  ├─ PerformanceMonitor.start()
  │       └── FrameCollector → _sendFrameBatch()
  │       └── MemoryCollector → _sendMemorySample()
  │       └── StartupCollector → _sendStartupTiming()
  │               all → SdkConnection.sendEvent()  [NO QUEUE — drops if disconnected]
  │
  ├─ DevLens.track() / breadcrumb()
  │       └── CustomEventCapture._enqueue() [500 max]
  │
  └─ DeviceMetadataCollector.collect()
          └── SdkConnection.sendEvent()  [NO QUEUE]

SdkConnection (NetworkEventSink)
  │  WebSocket ws://host:port
  │  Handshake: SessionHello → SessionAck
  │  Reconnect: exponential backoff (500ms initial, 30s cap, 10 attempts)
  └──────────────────────────────────────────────────────────────► Desktop
```

### 2.2 Desktop-Side Event Flow

```
WebSocket Server (port 8765)
  │
  ClientEvent stream → ConnectionOrchestrator.start()
  │
  ├─ ClientConnected        → register in _clients map
  ├─ ClientDisconnected     → remove, SessionManager.handleClientDisconnect()
  ├─ ClientMessageReceived  → _handleMessage()
  │       SessionHello → PairingService.validatePairing()
  │                    → SessionManager.createSession()
  │                    → SessionAck (accepted/rejected)
  └─ ClientEventEnvelopeReceived (post-auth only)
          → _routeEventEnvelope()
                  EventModule.network    → NetworkEventProcessor → SQLite (Drift)
                  EventModule.logs       → LogEventProcessor → SQLite (Drift)
                  EventModule.performance → PerformanceEventProcessor → SQLite (Drift)
                  EventModule.device     → DeviceEventProcessor → SQLite (Drift)
                  EventModule.database   → DatabaseEventProcessor → SQLite (Drift)
                  EventModule.custom     → CustomEventProcessor → SQLite (Drift)
                                                 └──► TimelineProcessor (unified view)
```

### 2.3 Pairing Flow

```
Desktop                                    SDK (Mobile/Simulator)
  │                                               │
  PairingService.openPairing()                   │
  → generates token (hex-32-bytes, TTL 300s)     │
  → displays token string                        │
                                                 │
                                      User copies token into app
                                                 │
                                      DevLensConfig(pairingToken: "...")
                                      DevLens.init()
                                      SdkConnection.connect()
                                      WebSocket handshake
                                      SessionHello { pairingToken }
  │                                               │
  PairingService.validatePairing(hello)          │
  → token match + not expired + not used?        │
  SessionManager.createSession()                 │
  SessionAck { result: accepted, sessionId }     │
                                                 │
                                      SdkConnectionState.connected
```

---

## 3. Identified Architectural Limitations

| # | Limitation | Status |
|---|-----------|--------|
| 3.1 | **Hard desktop dependency** — all events queued or dropped without desktop | Addressed in M1–M3 |
| 3.2 | **`sessionId` null at init** — events during handshake window carry empty sessionId; perf/device collectors drop events when disconnected | Addressed in M2 |
| 3.3 | **Single connection point of failure** — full app restart requires new pairing token | Addressed in M7 (local mode needs no token) |
| 3.4 | **Fragmented per-collector queues** — 4 separate queues, mismatched sizes, no persistence | Addressed in M1–M3 |
| 3.5 | **`NetworkEventSink` too narrow** — cannot support local store, ring buffer, or offline capture | Addressed in M1–M3 |
| 3.6 | **No shared cross-platform protocol contract** — each SDK re-implements serialization independently | Addressed in M8–M9 |
| 3.7 | **`DevLens.dispose()` not awaited** — WebSocket sink may not flush before process exit | Addressed in M3 |
| 3.8 | **No in-app inspector** — all visualization requires desktop | Addressed in M6 |
| 3.9 | **300s token expiry hard limit** — silent failure on physical device setup | Addressed in M7 (local mode: no token required) |

---

## 4. Approved Decisions

| # | Decision | Rationale |
|---|---------|-----------|
| D1 | Inspector runs inside host app; no local HTTP server or browser inspector | Keeps scope lean; avoids port conflicts and OS permission issues; desktop companion already solves remote inspection |
| D2 | Main-isolate capture only; cross-isolate forwarding deferred behind clean ingress interface | Covers >95% of real usage; avoids SendPort/IsolateNameServer complexity that can't be tested without integration setup |
| D3 | Native Kotlin/Swift SDKs retained; parity via language-neutral protocol contract and golden fixtures | Eliminates FFI complexity; native implementations integrate naturally with platform HTTP/sensor APIs |
| D4 | Raw sqflite for Flutter SQLite package; Drift stays in desktop only | Minimal dependency surface for SDK consumers; Drift is a large compile-time dep unsuitable for a debug SDK |
| D5 | Local-only mode requires zero network config; desktop-sync is explicit opt-in; existing pairingToken/serverHost preserved | Developers should not need to configure a network to debug; backward compatibility is non-negotiable |

---

## 5. Target Architecture

### 5.1 Guiding Principles

1. **Local-first**: Events are stored locally on-device first. Desktop transport is optional and additive.
2. **Zero-config**: `DevLens.init(config: DevLensConfig(appName: ..., appVersion: ...))` is a complete, working setup.
3. **Modular persistence**: SQLite is a separate opt-in package. The base SDK has no SQLite dependency.
4. **Inspector is opt-in**: The inspector UI is a separate package. The base SDK has no Flutter widget dependency beyond the collectors that already use `WidgetsBinding`.
5. **Desktop unchanged in role**: The desktop app continues to work as before. It gains nothing and loses nothing — it just stops being required.
6. **Error isolation**: Any consumer failure (SQLite error, desktop disconnect) is contained; it never affects other consumers.

### 5.2 Target Architecture Diagram

```
┌──────────────────────────────────────────────────────────┐
│                     Host Application                     │
│                                                          │
│  ┌────────────┐  ┌────────────┐  ┌────────────────────┐ │
│  │  Network   │  │   Logs     │  │  DB / Perf / Device│ │
│  │ Interceptor│  │  Capture   │  │  Custom Collectors  │ │
│  └─────┬──────┘  └─────┬──────┘  └─────────┬──────────┘ │
│        │               │                   │             │
│        └───────────────┴───────────────────┘             │
│                        │  redacted EventEnvelope         │
│                        ▼                                 │
│            ┌───────────────────────┐                     │
│            │   LocalEventPipeline  │  (single entry pt)  │
│            │   assigns seq_no      │                     │
│            └──────────┬────────────┘                     │
│                       │                                  │
│          ┌────────────┼────────────────┐                 │
│          ▼            ▼                ▼                 │
│  ┌──────────────┐ ┌─────────┐  ┌─────────────┐          │
│  │InMemoryStore │ │ Sqlite  │  │SdkConnection│          │
│  │(always-on)   │ │ Store   │  │(optional)   │          │
│  │dual-bound    │ │(opt-in) │  │             │          │
│  │ring buffer   │ │sqflite  │  │  WebSocket  │          │
│  └──────┬───────┘ └────┬────┘  └──────┬──────┘          │
│         │              │              │                  │
│         │         (async,        (async,                 │
│         │          non-blk)       optional)              │
│         │                              │                 │
│  ┌──────▼──────────────┐              │                  │
│  │  Inspector Overlay  │              │                  │
│  │ (devlens_inspector_ │              │                  │
│  │  flutter, opt-in)   │              │                  │
│  └─────────────────────┘              │                  │
└───────────────────────────────────────┼──────────────────┘
                                        │ ws://host:8765
                              ┌─────────▼──────────┐
                              │   Desktop App       │
                              │   (optional)        │
                              │   unchanged         │
                              │   processing        │
                              └─────────────────────┘
```

### 5.3 Package Dependency Directions

```
devlens_protocol          (no deps — Dart only)
       ▲
       │
devlens_core              (depends on: devlens_protocol)
       ▲
       ├─────────────────────────────────┐
       │                                 │
devlens_storage_sqlite           devlens_inspector_flutter
(depends on: devlens_core,       (depends on: devlens_core,
 devlens_protocol, sqflite,       devlens_protocol, Flutter SDK)
 path)
       ▲
       │
sdks/flutter              (depends on: devlens_core, devlens_protocol;
                           optionally wires devlens_storage_sqlite)

apps/desktop              (depends on: devlens_protocol; independent Drift DB)
```

**Rule**: No circular dependencies. `devlens_core` MUST NOT import Flutter or sqflite. `devlens_inspector_flutter` MUST NOT import sqflite. The desktop app MUST NOT import any SDK package.

---

## 6. Session Lifecycle

### 6.1 Local Session Creation

A stable local session UUID is generated immediately when `DevLens.init()` is called — before any network attempt, before any collector starts. This UUID is the `localSessionId` and is valid for the entire app process lifetime.

```dart
// Pseudocode — DevLens.init()
final localSessionId = const Uuid().v4();  // assigned immediately
final pipeline = LocalEventPipeline(
  localSessionId: localSessionId,
  store: store,
  transport: transport,  // null until desktop-sync enabled + connected
);
// All collectors receive pipeline; all events carry localSessionId from first event
```

### 6.2 Local vs Remote Session ID

| Concept | Generated by | When | Used for |
|---------|-------------|------|---------|
| `localSessionId` | SDK on `init()` | Immediately | In-memory buffer, SQLite, event tagging |
| `remoteSessionId` | Desktop on `SessionAck` | After successful pairing | Desktop's own DB, cross-device correlation |

These are independent. Events sent to desktop carry the `localSessionId` in `EventEnvelope.sessionId`. The desktop creates its own session record with its own ID and stores the `localSessionId` as a correlation field (no code change needed; the desktop already stores whatever `sessionId` the SDK sends).

### 6.3 Within-Session Reconnect Behavior

If the WebSocket connection drops and reconnects within the same app process:
- `localSessionId` does NOT change
- `SdkConnection` reconnects and re-sends a `SessionHello`
- The desktop creates a new remote session on reconnect (this is current behavior)
- Events generated during the disconnect window carry the same `localSessionId` and are queued in `InMemoryEventStore` for drain on reconnect
- No session ID rewriting occurs anywhere

### 6.4 App Restart Behavior

On app restart:
- A new `localSessionId` is generated
- If SQLite persistence is enabled, the previous session's record is marked `ended_at` on `DevLens.init()` by querying for any session with `ended_at IS NULL` and updating it
- The new session's record is inserted with `started_at = now(), ended_at = NULL`
- In-memory buffer starts empty (process restart clears memory)
- Previous session's events remain queryable in SQLite via their `session_id`

### 6.5 SQLite Session Record Lifecycle

```sql
-- On init(): close any dangling open session (crash recovery)
UPDATE sessions SET ended_at = ? WHERE ended_at IS NULL;

-- On init(): open new session
INSERT INTO sessions (session_id, device_id, app_name, app_version, started_at)
VALUES (?, ?, ?, ?, ?);

-- On DevLens.dispose() or app backgrounding:
UPDATE sessions SET ended_at = ? WHERE session_id = ?;
```

---

## 7. Event Pipeline Contract

### 7.1 Single Entry Point

All collectors call `LocalEventPipeline.route(EventEnvelope)`. There is no other path for events to reach the store or transport. The pipeline is the sole fan-out point.

**Cross-isolate note**: In this release, `LocalEventPipeline` runs on the main Dart isolate. Collectors that execute on background isolates (e.g., some uses of `compute()`) must marshal their events back to the main isolate before calling `route()`. The `EventIngress` interface (see §7.2) provides the boundary for this. Cross-isolate forwarding via `SendPort`/`IsolateNameServer` is deferred (§18).

### 7.2 EventIngress Interface (Isolation Boundary)

```dart
/// Abstract ingress point. Collectors depend on this, not on LocalEventPipeline directly.
/// This allows future cross-isolate forwarding implementations without changing collectors.
abstract class EventIngress {
  void submit(EventEnvelope envelope);
}

class LocalEventPipeline implements EventIngress {
  @override
  void submit(EventEnvelope envelope) => _route(envelope);
}
```

Collectors receive an `EventIngress` reference — not `LocalEventPipeline` directly. When cross-isolate support is added, an `IsolateEventIngress` implementation can be injected without changing any collector.

### 7.3 Delivery Order and Fan-Out

```
LocalEventPipeline.route(envelope)
  │
  1. Assign monotonic seq_no (atomic int, local to pipeline instance)
  2. Assign local_timestamp if not set
  3. Set session_id = localSessionId
  │
  ├──► 4a. InMemoryEventStore.write(envelope)   [SYNCHRONOUS — always first]
  │          → emits on liveEvents broadcast stream
  │
  ├──► 4b. unawaited: SqliteWriteQueue.enqueue(envelope)   [if sqlitePersistence]
  │          → non-blocking; failure logged and counted; does not throw
  │
  └──► 4c. SdkConnection.sendEvent(envelope)   [if desktop-sync enabled + connected]
             → non-blocking; existing reconnect/queue behavior unchanged
```

Steps 4b and 4c are fire-and-forget from the pipeline's perspective. Any exception they throw is caught by the pipeline and logged; it does not propagate to the caller.

### 7.4 Monotonic Sequence Numbering

Each `EventEnvelope` gains a `seq_no: int` field set at pipeline entry. The sequence is per-pipeline-instance (resets on app restart). This ensures total ordering within a session for display and export, independent of clock skew.

### 7.5 Duplicate Handling

| Consumer | Mechanism |
|---------|-----------|
| InMemoryEventStore | Checks `event_id` on write; duplicate is silently dropped (no broadcast) |
| SqliteEventStore | `INSERT OR IGNORE INTO events` keyed on `event_id UNIQUE` |
| SdkConnection | Existing behavior — same `EventEnvelope` may be retransmitted on reconnect drain; desktop deduplicates via its own `event_id` uniqueness constraint |

### 7.6 Backpressure Per Consumer

| Consumer | Backpressure strategy |
|---------|----------------------|
| InMemoryEventStore | Evict oldest event (never blocks, never fails) |
| SqliteWriteQueue | Bounded at 500 pending writes; on overflow: drop **oldest pending** write (not the new one) + increment `droppedWrites` counter; never blocks route() |
| SdkConnection | Existing exponential-backoff reconnect; existing in-flight queue unchanged |

### 7.7 Event ID Preservation

`EventEnvelope.eventId` is set by the collector at capture time (UUID v4). It is never changed by the pipeline, store, or transport. The same `eventId` appears in:
- InMemoryEventStore
- SQLite `events.event_id`
- Desktop's SQLite (deduplicated via its own UNIQUE constraint)

This allows cross-system deduplication and event correlation.

---

## 8. Memory Buffer Contract

### 8.1 Dual Bound

The `InMemoryEventStore` enforces two independent bounds:

| Bound | Default | Config field |
|-------|---------|-------------|
| Max event count | 1000 | `DevLensConfig.maxInMemoryEvents` |
| Max total bytes | 8 MB | `DevLensConfig.maxInMemoryBytes` |

Both bounds are enforced on every write. If either is exceeded, the **oldest** event is evicted first. Eviction continues until both bounds are satisfied.

### 8.2 Max Event Size and Truncation

Maximum individual event size: **256 KB** (measured as `utf8.encode(jsonEncode(envelope.toJson())).length` — the full serialized envelope, not the payload alone). This ensures the stored byte count matches what the ring-buffer byte accounting actually tracks.

Events exceeding 256 KB are **truncated, not rejected**:
1. The payload JSON is serialized
2. If byte length > 256 KB, the payload string is truncated at 256 KB
3. A `"_truncated": true` field is appended to the truncated payload JSON (best-effort)
4. A `truncated: true` flag is set on the `EventEnvelope`
5. The truncated envelope is routed normally

This ensures the event appears in the inspector with a visible truncation indicator rather than disappearing silently.

### 8.3 Eviction Policy

The ring buffer uses oldest-first eviction:

```dart
class _RingBuffer {
  final int maxCount;
  final int maxBytes;
  final _events = Queue<EventEnvelope>();
  int _totalBytes = 0;

  void add(EventEnvelope e) {
    final bytes = e.byteSize;  // cached on envelope
    while (_events.length >= maxCount || _totalBytes + bytes > maxBytes) {
      final evicted = _events.removeFirst();
      _totalBytes -= evicted.byteSize;
    }
    _events.addLast(e);
    _totalBytes += bytes;
  }
}
```

`byteSize` is computed once at truncation/write time and cached on the envelope to keep eviction O(1).

### 8.4 Thread Safety

`InMemoryEventStore` runs on the main Dart isolate. No locking is required because Dart isolates are single-threaded and the pipeline is called synchronously within a single microtask. If a background isolate needs to submit events, it does so via `EventIngress.submit()` which must be wrapped in an isolate message send (deferred — see §18).

### 8.5 What Is Never Buffered

Redaction is applied by each collector's redactor (`NetworkRedactor`, `LogRedactor`, `CustomRedactor`) **before** `EventIngress.submit()` is called. The pipeline and store never see raw sensitive data. This is the existing behavior and is preserved. The pipeline has no redaction logic — it trusts that submitted envelopes are already clean.

---

## 9. SQLite Persistence Contract

### 9.1 Schema

```sql
-- Events table
CREATE TABLE IF NOT EXISTS events (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  seq_no       INTEGER NOT NULL,
  session_id   TEXT NOT NULL,
  device_id    TEXT NOT NULL,
  event_id     TEXT NOT NULL,
  module       TEXT NOT NULL,
  event_type   TEXT NOT NULL,
  timestamp    INTEGER NOT NULL,   -- epoch milliseconds
  truncated    INTEGER NOT NULL DEFAULT 0,  -- 0 or 1
  payload      TEXT NOT NULL,      -- JSON blob, max 256KB
  UNIQUE(event_id)
);

CREATE INDEX IF NOT EXISTS idx_events_session_module_ts
  ON events(session_id, module, timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_events_session_ts
  ON events(session_id, timestamp DESC);

-- Sessions table
CREATE TABLE IF NOT EXISTS sessions (
  session_id   TEXT PRIMARY KEY,
  device_id    TEXT NOT NULL,
  app_name     TEXT,
  app_version  TEXT,
  started_at   INTEGER NOT NULL,   -- epoch milliseconds
  ended_at     INTEGER             -- NULL = active
);
```

No foreign key constraints (sqflite does not enforce them by default; avoids ordering issues on write).

### 9.2 Write Queue Design

```dart
class SqliteWriteQueue {
  static const int _maxPending = 500;
  final _queue = Queue<EventEnvelope>();
  int droppedWrites = 0;
  bool _flushing = false;

  void enqueue(EventEnvelope e) {
    if (_queue.length >= _maxPending) {
      _queue.removeFirst();  // drop oldest pending, not the new one
      droppedWrites++;
    }
    _queue.addLast(e);
    if (!_flushing) _flush();
  }

  Future<void> _flush() async {
    _flushing = true;
    while (_queue.isNotEmpty) {
      final e = _queue.removeFirst();
      try {
        await _db.insert('events', e.toSqliteMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore);
      } catch (err) {
        // Log and continue — single-event failures do not stop the queue
      }
    }
    _flushing = false;
  }
}
```

The flush loop runs as a Dart `Future` chain — it does not block the UI thread. `enqueue()` is synchronous and returns immediately; the actual DB write happens asynchronously on the event loop.

### 9.3 Retention Trigger

**NOT a nightly timer.** Retention cleanup runs:
1. After `DevLens.init()` completes (post-first-write delay of 2s to avoid startup jank)
2. When the app returns to foreground (`WidgetsBindingObserver.didChangeAppLifecycleState == resumed`)

Cleanup deletes rows where `timestamp < (now - retentionDays * 86400000)`. It runs via `compute()` on a background isolate to avoid any main-thread impact.

```dart
// Retention query — always explicit timestamp bound + LIMIT for safety
DELETE FROM events 
WHERE timestamp < ? 
LIMIT 10000;  -- batch to avoid long-running lock
```

If the first batch fills the LIMIT, cleanup is rescheduled for 100ms later and runs again until no rows remain.

### 9.4 Session Isolation

All repository queries require an explicit `session_id` parameter. No query fetches across sessions without calling an explicitly-named cross-session API. Example:

```dart
// ALWAYS scoped:
Future<List<EventEnvelope>> query(EventQuery q) async {
  assert(q.sessionId != null, 'session_id required for scoped query');
  return _db.query('events',
    where: 'session_id = ? AND module = ? AND timestamp > ?',
    whereArgs: [q.sessionId, q.module, q.after?.ms ?? 0],
    orderBy: 'timestamp ${q.ascending ? 'ASC' : 'DESC'}',
    limit: q.limit,
  );
}

// Cross-session (explicit opt-in):
Future<List<SessionRecord>> listSessions() async { ... }
```

### 9.5 Query Ordering Contract

All queries specify `ORDER BY timestamp ASC` or `ORDER BY timestamp DESC` with an explicit `LIMIT`. No unordered queries are permitted in the repository layer. This is enforced by the `EventQuery` type requiring an `ascending` bool and a non-null `limit`.

### 9.6 What Is Never Persisted

- Raw auth headers or cookies (redacted before pipeline entry by `NetworkRedactor`)
- Raw log message content matching redaction patterns (redacted by `LogRedactor`)
- Pairing tokens, device credentials, or session keys
- Full request/response bodies beyond the configured `maxBodyBytes` (truncated at capture time by `NetworkEventBuilder`)

The SQLite store receives already-redacted `EventEnvelope` objects. It applies no additional redaction; it trusts the pipeline.

---

## 10. Flutter Inspector Integration API

### 10.1 Package: `devlens_inspector_flutter`

A separate pub package. App developers add it only if they want the in-app inspector UI. The base `devlens_flutter` SDK has no dependency on it.

```yaml
# pubspec.yaml — only if inspector UI is desired
dependencies:
  devlens_flutter: ^0.2.0
  devlens_inspector_flutter: ^0.1.0
```

### 10.2 Installation: Two Equivalent Approaches

**Approach A — Wrap with DevLensInspectorScope (recommended):**

```dart
void main() async {
  await DevLens.init(config: DevLensConfig(appName: 'MyApp', appVersion: '1.0.0'));
  runApp(
    DevLensInspectorScope(
      config: DevLensInspectorConfig(
        floatingButton: true,
        shakeGesture: true,
      ),
      child: const MyApp(),
    ),
  );
}
```

`DevLensInspectorScope` is a `StatefulWidget` that:
- Inserts itself into the widget tree using an `Overlay`
- Registers the shake sensor listener (if enabled)
- Cleans up on dispose
- Requires no changes to `MyApp`'s navigation or routing

**Approach B — Attach imperatively:**

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DevLens.init(config: DevLensConfig(appName: 'MyApp', appVersion: '1.0.0'));
  DevLensInspector.attach(
    config: DevLensInspectorConfig(floatingButton: true, shakeGesture: true),
  );
  runApp(const MyApp());
}
```

`DevLensInspector.attach()` calls `WidgetsBinding.instance.addPostFrameCallback` to insert an `OverlayEntry` into the root `Navigator`'s overlay after first frame. No widget tree change required.

### 10.3 Developer Menu API

```dart
// Open inspector from any BuildContext — no FAB or shake required
ElevatedButton(
  onPressed: () => DevLensInspector.open(context),
  child: const Text('Open DevLens'),
);
```

`DevLensInspector.open(context)` pushes a full-screen `MaterialPageRoute` on top of the current route using the nearest `Navigator`. It does not require `DevLensInspectorScope` to be in the tree. The inspector can be closed via the back button or its own close action — it pops its own route.

### 10.4 Configuration

```dart
class DevLensInspectorConfig {
  const DevLensInspectorConfig({
    this.floatingButton = true,
    this.shakeGesture = true,
    this.shakeThreshold = 15.0,    // m/s² — default is a firm shake
    this.shakeDebounceDuration = const Duration(milliseconds: 500),
    this.initialPosition = Alignment.bottomRight,
  });
}
```

Each entry point is independently configurable. Setting `floatingButton: false` with `shakeGesture: true` gives shake-only launch. Setting both to `false` gives developer-menu-only mode (useful for apps where the FAB would conflict with existing UI).

### 10.5 Floating FAB

- Rendered as an `OverlayEntry` above all app content
- Draggable within safe area bounds via `GestureDetector` + position state
- Position persisted in-memory for the session (not to disk — avoids SharedPreferences dependency in the inspector package)
- Does not capture pointer events outside its own bounds
- Hidden automatically when inspector is open (avoids overlap)
- Respects `enableInRelease`: if `DevLensConfig.enableInRelease == false` and the app is built in release mode, `DevLensInspectorScope` and `DevLensInspector.attach()` are no-ops

### 10.6 Shake Gesture

```
Lifecycle:
  DevLensInspectorScope.initState()  → start accelerometer listener
  Inspector opens                    → pause listener (avoid re-trigger)
  Inspector closes                   → resume listener
  DevLensInspectorScope.dispose()    → cancel listener

Debounce:
  On accelerometer event exceeding threshold:
    if DateTime.now() - _lastShake < shakeDebounceDuration → ignore
    else → open inspector, _lastShake = DateTime.now()
```

The accelerometer subscription uses `sensors_plus` (or platform channels directly). It is released on `dispose()`. No sensor usage occurs after dispose. The listener is NOT running while the inspector is visible, preventing repeated triggering.

### 10.7 Show / Hide / Dispose Contract

```dart
DevLensInspector.open(context);   // push inspector route
DevLensInspector.close(context);  // pop inspector route (also called by close button)
DevLensInspector.detach();        // remove FAB overlay, cancel shake listener
```

`detach()` is called automatically when `DevLensInspectorScope` is disposed. For `DevLensInspector.attach()` (Approach B), `detach()` must be called manually if the host app needs to remove the inspector at runtime (unusual).

### 10.8 What the Inspector Renders

The inspector reads from `DevLens.eventStream` (live broadcast from `InMemoryEventStore`) for real-time updates. It reads from `DevLens.recentEvents` for the initial snapshot on open. If SQLite persistence is enabled, historical sessions are listed via `DevLens.queryEvents(EventQuery(...))`.

The inspector does NOT have its own storage or processing — it is a pure consumer of the `devlens_core` pipeline.

### 10.9 Release Guard Coverage

| Surface | Guard |
|---------|-------|
| `DevLensInspectorScope` widget | No-op if release + `!enableInRelease` |
| `DevLensInspector.attach()` | No-op if release + `!enableInRelease` |
| `DevLensInspector.open(context)` | No-op + logs warning if release + `!enableInRelease` |
| FAB overlay | Never inserted if release guard blocks attach |
| Shake listener | Never started if release guard blocks attach |
| `DevLens.init()` | Existing guard: returns early if release + `!enableInRelease` |

---

## 11. Package Responsibilities and Dependency Graph

### 11.1 `devlens_protocol` (unchanged)

**Path**: `packages/devlens_protocol/`  
**Language**: Dart  
**Responsibility**: Shared event models (`EventEnvelope`, `SessionHello`, `SessionAck`, `MessageEnvelope`, all payload types), serialization, protocol version constants, `EventModule`, `MessageType` enums.  
**Changes**: Add `seq_no: int` and `truncated: bool` fields to `EventEnvelope`. Add `byteSize` cached property.  
**Dependencies**: none

### 11.2 `devlens_core` (new)

**Path**: `packages/devlens_core/`  
**Language**: Dart  
**Responsibility**: Platform-agnostic local event pipeline. No Flutter dependency. No sqflite.

```dart
// Full public API surface

abstract class EventIngress {
  void submit(EventEnvelope envelope);
}

abstract class EventStore {
  /// Returns true if the event was accepted; false if it was a duplicate (same eventId).
  bool write(EventEnvelope envelope);
  Stream<EventEnvelope> get liveEvents;  // broadcast stream, never null
  List<EventEnvelope> get snapshot;      // synchronous current state
  Future<List<EventEnvelope>> query(EventQuery q);
  Future<void> clear({String? sessionId});
}

class InMemoryEventStore implements EventStore {
  InMemoryEventStore({
    this.maxEvents = 1000,
    this.maxBytes = 8 * 1024 * 1024,
    this.maxEventBytes = 256 * 1024,
  });
}

class LocalEventPipeline implements EventIngress {
  LocalEventPipeline({
    required String localSessionId,
    required EventStore store,
    List<EventStoreConsumer> additionalConsumers = const [],
  });

  @override
  void submit(EventEnvelope envelope);  // synchronous; fan-out is async for non-memory consumers

  void addTransport(EventTransport transport);    // wire desktop transport after init
  void removeTransport(EventTransport transport);
}

abstract class EventTransport {
  void sendEvent(EventEnvelope envelope);
  bool get isConnected;
}

class EventQuery {
  const EventQuery({
    required this.sessionId,
    this.module,
    this.eventType,
    this.after,
    this.before,
    required this.limit,
    this.ascending = false,
  });
}
```

**Dependencies**: `devlens_protocol` only.

### 11.3 `devlens_storage_sqlite` (new)

**Path**: `packages/devlens_storage_sqlite/`  
**Language**: Dart  
**Responsibility**: Optional SQLite persistence implementing `EventStore`.

```dart
class SqliteEventStore implements EventStore {
  SqliteEventStore({
    required String dbPath,
    this.maxPendingWrites = 500,
    this.retentionDays = 7,
    this.maxRowsPerModule = 50000,
  });

  Future<void> open();   // must be called before first write
  Future<void> close();

  int get droppedWrites;  // observable metric

  Future<List<SessionRecord>> listSessions();  // cross-session API
}

class SessionRecord {
  final String sessionId;
  final String deviceId;
  final String? appName;
  final String? appVersion;
  final DateTime startedAt;
  final DateTime? endedAt;
}
```

**Dependencies**: `devlens_protocol`, `devlens_core`, `sqflite`, `path`.

### 11.4 `devlens_inspector_flutter` (new)

**Path**: `packages/devlens_inspector_flutter/`  
**Language**: Dart + Flutter  
**Responsibility**: In-app inspector UI. Three launch mechanisms. Pure consumer of `devlens_core`.

```dart
class DevLensInspectorConfig {
  const DevLensInspectorConfig({
    this.floatingButton = true,
    this.shakeGesture = true,
    this.shakeThreshold = 15.0,
    this.shakeDebounceDuration = const Duration(milliseconds: 500),
    this.initialPosition = Alignment.bottomRight,
  });
}

class DevLensInspectorScope extends StatefulWidget {
  const DevLensInspectorScope({
    required this.config,
    required this.child,
    super.key,
  });
  final DevLensInspectorConfig config;
  final Widget child;
}

class DevLensInspector {
  static void attach({required DevLensInspectorConfig config});
  static void detach();
  static void open(BuildContext context);
  static void close(BuildContext context);
  static bool get isAttached;
}
```

**Dependencies**: `devlens_protocol`, `devlens_core`, Flutter SDK, `sensors_plus`.

### 11.5 `sdks/flutter` (refactored)

**Path**: `sdks/flutter/`  
**Changes**:
- Each collector receives `EventIngress` (not `NetworkEventSink`) in its constructor
- Per-collector `Queue<EventEnvelope>` removed — `InMemoryEventStore` is the single buffer
- `NetworkEventSink` interface is **deprecated** (kept for one release cycle with a warning, then removed in a future breaking release)
- `SdkConnection` becomes an `EventTransport` registered with `LocalEventPipeline`
- `DevLens.init()` constructs the pipeline, creates the local session, optionally opens SQLite

**Dependencies**: `devlens_core`, `devlens_protocol`; optionally `devlens_storage_sqlite` (via config).

### 11.6 `sdks/android` (native, aligned)

**Path**: `sdks/android/`  
**Language**: Kotlin  
**Changes**: Session ID and event ID generation aligned with protocol contract (see §13). No runtime dependency on `devlens_core`.

### 11.7 `sdks/ios` (native, aligned)

**Path**: `sdks/ios/`  
**Language**: Swift  
**Changes**: Session ID and event ID generation aligned with protocol contract (see §13). No runtime dependency on `devlens_core`.

### 11.8 `apps/desktop` (unchanged role)

**Path**: `apps/desktop/`  
**Changes**: None to core processing. Receives `localSessionId` as the `sessionId` field in `EventEnvelope` (this is already what it stores). The pairing requirement remains for desktop-sync. Desktop does not connect to mobile SQLite.

---

## 12. Android / iOS Parity Strategy

### 12.1 Language-Neutral Protocol Contract

A prose + JSON specification document at `docs/protocol/event-contract.md` defines:

| Concern | Specification |
|---------|--------------|
| Session ID format | UUID v4, lowercase with hyphens: `xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx` |
| Event ID format | UUID v4, same format |
| Sequence number | Monotonic integer starting at 1 per session, resets on app restart |
| Timestamps | Epoch milliseconds (UTC), 64-bit integer |
| Payload encoding | UTF-8 JSON |
| Max payload size | 256 KB (truncated, not rejected) |
| Truncation marker | `"_truncated": true` key in payload JSON |
| Module names | Exact string values from `EventModule` enum in `devlens_protocol` |
| Event type names | Exact string values from per-module event type enums |
| Release guard | No events captured in release builds unless `enableInRelease` explicitly set |

### 12.2 Shared Golden Fixtures

A directory `tests/golden/` contains canonical JSON fixtures for each module:

```
tests/golden/
├── network_request_started.json
├── network_request_completed.json
├── network_request_failed.json
├── log_entry_info.json
├── log_entry_error.json
├── database_query.json
├── performance_frame.json
├── performance_memory.json
├── device_info.json
└── custom_event_track.json
```

Each fixture is a complete `EventEnvelope` JSON with all required fields populated. Each SDK's test suite must:
1. Deserialize the fixture
2. Verify all required fields are present and correctly typed
3. Re-serialize and compare (field-level, not byte-level)

### 12.3 Behavioral Alignment Checklist

| Behavior | Flutter | Android | iOS |
|---------|---------|---------|-----|
| Local session UUID generated on init | ✓ (M2) | M8 | M9 |
| Session ID format: UUID v4 lowercase | ✓ (M2) | M8 | M9 |
| Event ID format: UUID v4 lowercase | ✓ | M8 | M9 |
| Sequence number assigned at capture | ✓ (M1) | M8 | M9 |
| Payload truncated at 256KB with marker | ✓ (M1) | M8 | M9 |
| Release guard prevents capture | ✓ (existing) | M8 | M9 |
| Golden fixture deserialization passes | ✓ (M1) | M8 | M9 |

### 12.4 What Is NOT Shared

- Runtime implementation (each SDK is Kotlin / Swift / Dart)
- In-app inspector UI (Flutter only in this release)
- SQLite persistence (Flutter only in this release)
- `devlens_core` package (Dart only — not compiled to native)

### 12.5 Parity Verification

A CI job runs the golden fixture tests for each SDK on each PR. The test runner for each platform deserializes the same fixture files from `tests/golden/` and asserts field-level correctness. Fixture files are the source of truth; the protocol contract document explains them.

---

## 13. Public API Reference

### 13.1 `DevLensConfig` — Full Field Reference

```dart
class DevLensConfig {
  const DevLensConfig({
    // --- REQUIRED (unchanged) ---
    required this.appName,
    required this.appVersion,

    // --- EXISTING — now optional (backward compatible) ---
    this.serverHost = '',           // empty = no desktop transport
    this.serverPort = 8765,
    this.pairingToken = '',         // empty = no pairing (local-only)
    this.enableInRelease = false,
    this.maxReconnectAttempts = 10,
    this.initialReconnectDelayMs = 500,
    this.maxReconnectDelayMs = 30000,
    this.enableTls = false,
    this.trustedCertificateFingerprint,

    // --- NEW (additive) ---
    this.maxInMemoryEvents = 1000,
    this.maxInMemoryBytes = 8 * 1024 * 1024,  // 8 MB
    this.maxEventBytes = 256 * 1024,           // 256 KB
    this.sqlitePersistence = false,
    this.sqliteRetentionDays = 7,
    this.sqliteMaxRowsPerModule = 50000,
    this.enableDesktopSync,  // null = auto (sync if serverHost non-empty)
  });
}
```

**Migration**: Existing code that passes `serverHost` and `pairingToken` as required positional or named args compiles and behaves identically. The fields are now optional with empty-string defaults. No `@deprecated` annotation needed in this release — the fields remain fully supported.

`enableDesktopSync: null` (default) means: sync to desktop if `serverHost.isNotEmpty`. Setting `enableDesktopSync: false` explicitly disables sync even when `serverHost` is set (useful for testing local-only mode while keeping config intact).

### 13.2 `DevLens` — Public API

```dart
class DevLens {
  // --- EXISTING (unchanged) ---
  static Future<void> init({
    required DevLensConfig config,
    NetworkCaptureConfig? networkCapture,
    LogCaptureConfig? logCapture,
    DatabaseCaptureConfig? databaseCapture,
  });
  static void dispose();
  static String? get sessionId;       // now returns localSessionId (always non-null after init)
  static bool get isInitialized;
  static DevLensConfig? get config;
  static SdkConnectionState get currentState;
  static Stream<SdkConnectionState>? get connectionState;
  static void track(String eventName, { ... });
  static void breadcrumb(String message, { ... });
  static DevLensLogger logger(String name);
  static void startPerformance({int targetFps});
  static void stopPerformance();
  static void markStartup(String label, {DateTime? startedAt});

  // --- NEW (additive) ---
  static Stream<EventEnvelope> get eventStream;
  // Live broadcast from InMemoryEventStore. Never null after init().
  // Emits each event as it passes through the pipeline.

  static List<EventEnvelope> get recentEvents;
  // Synchronous snapshot of InMemoryEventStore current state.
  // Returns [] before init().

  static Future<List<EventEnvelope>> queryEvents(EventQuery query);
  // Requires sqlitePersistence=true; throws StateError if SQLite not enabled.

  static String? get localSessionId;
  // The local session UUID. Non-null immediately after init().
  // sessionId (existing) now returns localSessionId for backward compatibility.
}
```

### 13.3 `DevLensInspector` / `DevLensInspectorScope` (from `devlens_inspector_flutter`)

```dart
// See §10 for full docs
class DevLensInspector {
  static void attach({required DevLensInspectorConfig config});
  static void detach();
  static void open(BuildContext context);
  static void close(BuildContext context);
  static bool get isAttached;
}

class DevLensInspectorScope extends StatefulWidget { ... }
class DevLensInspectorConfig { ... }  // see §10.4
```

### 13.4 Migration Examples

**Before (desktop-required):**
```dart
await DevLens.init(
  config: DevLensConfig(
    appName: 'MyApp',
    appVersion: '1.0.0',
    serverHost: '192.168.1.5',
    pairingToken: 'abc123...',
  ),
);
```
→ **After (unchanged — still works, still syncs to desktop):**
```dart
await DevLens.init(
  config: DevLensConfig(
    appName: 'MyApp',
    appVersion: '1.0.0',
    serverHost: '192.168.1.5',
    pairingToken: 'abc123...',
  ),
);
```

**New usage (local-only, zero config):**
```dart
await DevLens.init(
  config: DevLensConfig(
    appName: 'MyApp',
    appVersion: '1.0.0',
  ),
);
```

**New usage (local + inspector UI):**
```dart
await DevLens.init(
  config: DevLensConfig(appName: 'MyApp', appVersion: '1.0.0'),
);
runApp(
  DevLensInspectorScope(
    config: const DevLensInspectorConfig(floatingButton: true, shakeGesture: true),
    child: const MyApp(),
  ),
);
```

---

## 14. Updated Migration Milestones

### M1 — `devlens_core` Package

**Deliverable**: New Dart package at `packages/devlens_core/` implementing `EventIngress`, `EventStore`, `InMemoryEventStore` (dual-bound ring buffer + truncation), `LocalEventPipeline`, `EventTransport`, `EventQuery`.

**Acceptance criteria**:
1. `InMemoryEventStore` evicts oldest event when count bound exceeded
2. `InMemoryEventStore` evicts oldest event when byte bound exceeded
3. Event exceeding `maxEventBytes` is truncated, not rejected; `truncated: true` set
4. `liveEvents` stream emits each written event in write order
5. `snapshot` returns events in oldest-first order
6. Duplicate `event_id` on `write()` is silently dropped (no stream emission)
7. `seq_no` is monotonically increasing per pipeline instance
8. Pipeline consumer failure (simulated exception) does not propagate to caller
9. All unit tests pass with 100% branch coverage on pipeline and buffer logic
10. Package has zero dependency on Flutter or sqflite

**Breaks existing API?** No.  
**Size**: M  
**Dependencies**: none

---

### M2 — Session Lifecycle

**Deliverable**: Local session UUID generation in `LocalEventPipeline`. Session record management in `DevLens.init()` / `dispose()`. `DevLens.localSessionId` API. `DevLens.sessionId` returns `localSessionId` (always non-null after init).

**Acceptance criteria**:
1. `DevLens.localSessionId` is non-null immediately after `init()` returns
2. `localSessionId` is a valid UUID v4
3. All events routed through pipeline carry `localSessionId` as `session_id`
4. `localSessionId` does not change across WebSocket reconnects within same process
5. New `localSessionId` generated on each call to `DevLens.init()` after `dispose()`
6. `DevLens.sessionId` (existing field) returns `localSessionId` (backward compatible)
7. Unit test: init → dispose → init produces two different localSessionIds

**Breaks existing API?** No. `sessionId` now returns a non-null value instead of `null` before handshake — this is a behavioral improvement, not a breaking change.  
**Size**: S  
**Dependencies**: M1

---

### M3 — Flutter SDK Collector Migration

**Deliverable**: All six collectors (`NetworkCapture`, `LogCapture`, `DatabaseCapture`, `PerformanceMonitor`, `DeviceMetadataCollector`, `CustomEventCapture`) write to `LocalEventPipeline` via `EventIngress`. Per-collector `Queue<EventEnvelope>` removed. `SdkConnection` registered as `EventTransport`. `DevLens.dispose()` awaited correctly.

**Acceptance criteria**:
1. `PerformanceMonitor` events are buffered in `InMemoryEventStore` when desktop is disconnected (previously dropped)
2. `DeviceMetadataCollector` events are buffered when desktop is disconnected (previously dropped)
3. All existing collector unit tests pass without modification
4. `NetworkEventSink` is marked `@deprecated` with migration comment pointing to `EventIngress`
5. Desktop-connected behavior is functionally identical to pre-M3 (integration test)
6. `DevLens.dispose()` is `async` and awaits connection flush before returning
7. No per-collector queue remains in any collector class

**Breaks existing API?** No. `NetworkEventSink` deprecated but not removed.  
**Size**: L  
**Dependencies**: M1, M2

---

### M4 — `DevLensConfig` API Additions

**Deliverable**: New optional fields added to `DevLensConfig`: `maxInMemoryEvents`, `maxInMemoryBytes`, `maxEventBytes`, `sqlitePersistence`, `sqliteRetentionDays`, `sqliteMaxRowsPerModule`, `enableDesktopSync`. `serverHost` and `pairingToken` changed from required to optional with empty-string defaults.

**Acceptance criteria**:
1. Existing code that passes `serverHost` and `pairingToken` as named args compiles without change
2. `DevLensConfig(appName: 'x', appVersion: '1.0')` compiles and creates a valid local-only config
3. `enableDesktopSync: null` (default) auto-enables desktop sync when `serverHost.isNotEmpty`
4. `enableDesktopSync: false` disables desktop sync even when `serverHost` is set
5. All new fields have documented valid ranges; `validate()` returns errors for out-of-range values
6. Golden fixture test passes for config serialization

**Breaks existing API?** No.  
**Size**: S  
**Dependencies**: M3

---

### M5 — `devlens_storage_sqlite` Package

**Deliverable**: New Dart package at `packages/devlens_storage_sqlite/` with `SqliteEventStore`, `SqliteWriteQueue`, schema migration, retention trigger, `SessionRecord`, `listSessions()`.

**Acceptance criteria**:
1. Schema created correctly on first open (all tables and indexes present)
2. Schema migrated correctly on version upgrade (migration test)
3. `INSERT OR IGNORE` prevents duplicate `event_id` insertion
4. `SqliteWriteQueue` does not block `route()` — write happens asynchronously
5. Queue overflow drops oldest pending write and increments `droppedWrites`
6. Retention cleanup deletes rows older than `retentionDays`
7. Retention runs after `init()` (with 2s delay) and on foreground resume
8. Retention cleanup uses background isolate (not main thread)
9. `listSessions()` returns previous sessions with correct `ended_at` values
10. All queries include explicit `ORDER BY` and `LIMIT`
11. Package compiles with no Drift dependency

**Breaks existing API?** No.  
**Size**: L  
**Dependencies**: M4

---

### M6 — `devlens_inspector_flutter` Package

**Deliverable**: New Flutter package at `packages/devlens_inspector_flutter/` with `DevLensInspectorScope`, `DevLensInspector`, `DevLensInspectorConfig`. Full inspector UI with 10 screens (Home, Overview, Network, Logs, Database, Performance, Timeline, Device, Custom Events, Settings). All three launch mechanisms functional.

**Acceptance criteria**:
1. `DevLensInspectorScope` wraps host app without modifying its widget tree
2. `DevLensInspector.attach()` injects FAB overlay after first frame
3. FAB is draggable within safe area bounds
4. `DevLensInspector.open(context)` opens inspector without FAB or shake configured
5. Shake gesture opens inspector after threshold exceeded; debounce prevents double-open
6. Shake listener pauses while inspector is open; resumes on close
7. Shake listener is cancelled on `DevLensInspectorScope.dispose()`
8. Inspector is a no-op in release builds when `enableInRelease == false`
9. Inspector live-updates as events arrive (StreamBuilder on `DevLens.eventStream`)
10. Inspector correctly shows historical sessions when SQLite persistence is enabled
11. All 10 screens render without error on empty state and with mock event data

**Breaks existing API?** No (new package).  
**Size**: XL  
**Dependencies**: M5

---

### M7 — Desktop Opt-In Config

**Deliverable**: Desktop-sync becomes explicit opt-in. `SdkConnection` is not created if `enableDesktopSync` resolves to false. `pairingToken` is not required when desktop-sync is disabled. Demo apps run without desktop.

**Acceptance criteria**:
1. `DevLens.init(config: DevLensConfig(appName: 'x', appVersion: '1.0'))` completes successfully with no network attempt
2. No WebSocket connection attempt when `enableDesktopSync` resolves to false
3. Existing desktop-connected demo app behavior unchanged when `serverHost` is set
4. `DevLens.connectionState` is `null` (not a stream) when no transport is configured
5. `DevLens.currentState` returns `SdkConnectionState.disconnected` when no transport

**Breaks existing API?** No.  
**Size**: S  
**Dependencies**: M4

---

### M8 — Android SDK Parity

**Deliverable**: Android SDK updated to comply with language-neutral protocol contract. Session ID format, event ID format, sequence numbering, truncation, and release guard aligned with spec. Golden fixture tests added.

**Acceptance criteria**:
1. Session ID generated on SDK init is a valid UUID v4 lowercase string
2. Event IDs are valid UUID v4 lowercase strings
3. Sequence numbers are monotonically increasing per session
4. Payload exceeding 256KB is truncated with `"_truncated": true` marker
5. All 10 golden fixture JSON files deserialize without error
6. Re-serialized golden fixtures match expected field values (field-level comparison)
7. Release guard: no events captured in a release build (instrumented test)
8. CI golden fixture test job passes

**Breaks existing API?** No.  
**Size**: L  
**Dependencies**: M3 (protocol contract finalized)

---

### M9 — iOS SDK Parity

**Deliverable**: iOS SDK updated identically to M8 requirements but in Swift.

**Acceptance criteria**: Same 8 criteria as M8, applied to the Swift SDK.  
**Breaks existing API?** No.  
**Size**: L  
**Dependencies**: M3

---

### M10 — Demo App Updates

**Deliverable**: All three demo apps (Flutter, Android, iOS) updated to demonstrate local-first inspector without requiring the desktop app. Flutter demo shows all three inspector launch mechanisms.

**Acceptance criteria**:
1. Flutter demo app opens inspector via floating button without desktop running
2. Flutter demo app opens inspector via shake gesture
3. Flutter demo app opens inspector via developer menu button
4. Flutter demo generates network, log, database, performance, and custom events visible in inspector
5. Flutter demo shows optional desktop-sync UI with current connection state
6. Android demo shows in-app inspector (via native mechanism or Flutter module — TBD for this milestone)
7. iOS demo shows in-app inspector (via native mechanism or Flutter module — TBD)
8. No demo app requires desktop to be running to demonstrate its core features

**Breaks existing API?** No.  
**Size**: M  
**Dependencies**: M6, M7, M8, M9

---

## 15. Security Considerations

### 15.1 Redaction Position

Redaction is applied by each collector's redactor class **before** `EventIngress.submit()` is called. The pipeline, `InMemoryEventStore`, `SqliteEventStore`, and inspector UI never see raw sensitive data. This is the existing position of redaction and is preserved. No new redaction logic is added to the pipeline.

Redactors in scope: `NetworkRedactor` (auth headers, cookies, query params), `LogRedactor` (pattern-based), `CustomRedactor` (attribute-level).

### 15.2 Release Guard Coverage — Complete Itemization

| Surface | Guard mechanism |
|---------|----------------|
| `DevLens.init()` — all capture | `bool.fromEnvironment('dart.vm.product') && !enableInRelease` → return early |
| `DevLensInspectorScope` | Same check in `initState()` → no-op, no overlay inserted |
| `DevLensInspector.attach()` | Same check → no-op |
| `DevLensInspector.open(context)` | Same check → no-op + `log.warning(...)` |
| FAB overlay | Never inserted if attach() is a no-op |
| Shake listener | Never started if attach() is a no-op |
| `DevLens.eventStream` | Returns `Stream.empty()` if not initialized |
| `DevLens.queryEvents()` | Throws `StateError` if not initialized |
| Android SDK capture | `BuildConfig.DEBUG || enableInRelease` check at collector entry |
| iOS SDK capture | `#if DEBUG || enableInRelease` preprocessor check at collector entry |

### 15.3 SQLite File Locations

| Platform | Path |
|---------|------|
| iOS | `NSApplicationSupportDirectory` within app sandbox — not shared, excluded from iTunes backup by default |
| Android | `Context.getDatabasePath()` — app internal storage, not accessible to other apps |
| macOS (desktop) | Existing Drift DB path, unchanged |

For `enableInRelease=true` on iOS, callers must set `NSURLIsExcludedFromBackupKey` on the SQLite file — documented in the integration guide.

### 15.4 Desktop Transport Security

No changes to the existing TLS + certificate-pinning model for non-loopback desktop connections. The pairing token (300s expiry, one-time use) is unchanged. Local-only mode establishes no network connections, so there is no attack surface to consider.

---

## 16. Performance Considerations

### 16.1 Ring Buffer

- `add()`: O(1) — array slot assignment, running byte total update
- `evict()`: O(1) — dequeue from head, byte total decrement
- Memory footprint: bounded at min(maxEvents × avgSize, maxBytes) ≈ 2–8MB
- Zero allocations on evict (reuses existing `Queue` node slots)
- No locking — single-isolate Dart execution

### 16.2 Byte Accounting Overhead

`byteSize` on `EventEnvelope` is computed once at truncation/write time:
```dart
int get byteSize => _cachedByteSize ??= utf8.encode(jsonEncode(toJson())).length;
int? _cachedByteSize;
```
Subsequent eviction and accounting reads are O(1). This is computed on the main isolate during `submit()` — for a 2KB average event this is ~2–10µs, negligible vs. frame budget.

### 16.3 SQLite Write Queue

- `enqueue()`: O(1) synchronous — queue append, return
- `_flush()`: runs as a Dart `Future` chain — interleaved with the event loop, never blocking
- No `await` in `LocalEventPipeline.route()` for the SQLite path
- Measured target: SQLite write adds <0.1ms to `route()` latency (actual write is deferred)

### 16.4 Shake Sensor

- Accelerometer via `sensors_plus` default interval (~50ms on most devices)
- CPU impact: minimal — one magnitude computation per sample
- Paused when inspector is visible (subscription cancelled)
- Subscription cancelled on `dispose()` — no resource leak

### 16.5 Inspector Overlay

- `StreamBuilder<EventEnvelope>` on `liveEvents` broadcast stream
- `EventList` uses `ListView.builder` with item count from `InMemoryEventStore.snapshot.length` — no full rebuild on each event; only appends new row
- Overlay is not in the widget tree when hidden (OverlayEntry removed, not just opacity 0)
- No timer-based polling — purely stream-driven

### 16.6 Frame Impact Guarantee

No synchronous I/O on the main thread at any point in the pipeline. The only synchronous work in `route()` is:
1. Sequence number increment (atomic int add)
2. `InMemoryEventStore.write()` (in-memory queue operations)
3. Stream event emission via broadcast controller

SQLite and WebSocket writes are `unawaited` futures. Total main-thread budget for `route()`: <0.5ms for typical events.

---

## 17. Deferred Scope

The following are explicitly NOT part of this release:

| Item | Reason deferred |
|-----|----------------|
| Cross-isolate event forwarding | Requires `IsolateNameServer`/`SendPort` infrastructure; affects <5% of real-world Flutter HTTP usage; design interface preserved for future addition |
| Local HTTP server / browser inspector | Increased scope; OS port permission complexity; desktop companion already solves remote inspection |
| Desktop direct access to mobile SQLite | Requires mobile HTTP server or file transfer — both complex and out of scope |
| Drift in mobile SDK | Decision D4 — raw sqflite chosen for minimal dependency surface |
| Native Android/iOS inspector UI | Inspector UI is Flutter-only in this release; native UI is M8/M9 scope for parity only (no native UI) |
| Cross-platform `devlens_core` FFI | Decision D3 — native SDKs are independent implementations |
| Automatic production capture opt-in | `enableInRelease` remains an explicit, documented choice; no auto-detection |
| Plugin/extension system | Reserved empty packages exist; design not finalized |
| Desktop "local-only session" type | Desktop continues to receive events only via WebSocket; no mobile→desktop file channel |
| Pairing token QR code UI | Out of scope for this architecture revision |

---

## 18. Remaining Open Questions

None. All five open questions from the original document are resolved by the approved decisions above.

One implementation detail to confirm before M6 begins:

> **Q**: Should `sensors_plus` be a direct dependency of `devlens_inspector_flutter`, or should shake detection use a platform channel stub so that `sensors_plus` can be swapped? This affects the minimum iOS/Android deployment target requirements.

Recommended answer: `sensors_plus` as a direct dependency is acceptable — it supports iOS 13+ and Android API 16+, which are well below realistic minimums for any new DevLens integration. Confirm before starting M6 implementation.
