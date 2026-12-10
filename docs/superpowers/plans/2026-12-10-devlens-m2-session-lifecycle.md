# DevLens M2 — Session Lifecycle & Flutter SDK Integration Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Wire `LocalEventPipeline` into the Flutter SDK so every event carries a stable, non-null `localSessionId` from the first millisecond of `DevLens.init()` — with no network, desktop, or pairing requirement.

**Architecture:** Generate a UUID v4 `localSessionId` synchronously in `DevLens.init()`, own a `LocalEventPipeline` on `DevLens`, expose it as the single `EventIngress` point, make `SdkConnection` register itself as an `EventTransport`, and thread `localSessionId` through every existing collector — replacing each collector's direct `SdkConnection` sink reference with an `EventIngress` reference.

**Tech Stack:** Dart, Flutter, `devlens_core` (M1), `devlens_protocol`, `uuid`, existing `SdkConnection`, `flutter_test`, `mockito`-style fake transport.

**Spec:** `docs/superpowers/specs/2026-12-10-local-first-architecture-design.md`

## Global Constraints

- Dart SDK `>=3.0.0 <4.0.0`, Flutter `>=3.0.0`
- `devlens_core` MUST NOT be imported by `devlens_flutter` via a `src/` path — use the public barrel `devlens_core.dart`
- All new tests live in `sdks/flutter/test/`; no new test files in `packages/`
- `SdkConnection` retains its existing `NetworkEventSink` interface unchanged — it additionally implements `EventTransport`
- `NetworkEventSink` is NOT deprecated in this milestone (that is M3)
- `DevLens.sessionId` (nullable `String?`) returns `localSessionId` (non-null after init) — this is a behavioral improvement, not a breaking change
- `DevLens.init()` must remain `async` and return `Future<void>`
- Release-build safeguard (`dart.vm.product` check) is preserved exactly as-is
- `pairingToken`, `serverHost` remain required fields in `DevLensConfig` — the config change to make them optional is M4
- Do NOT touch `DatabaseCapture`, `PerformanceMonitor`, `LogCapture`, `NetworkCapture`, or any other collector's internal logic — only thread `localSessionId` as a string, not migrate them to `EventIngress` (that is M3)
- Do NOT introduce `devlens_core` as a dependency in `devlens_flutter/pubspec.yaml` before verifying no circular dependency; the dependency direction is `devlens_flutter` → `devlens_core` → `devlens_protocol` ✓
- Pre-existing uncommitted changes in `apps/demo_apps/flutter_demo`, `apps/desktop`, and `sdks/flutter/lib/src/sdk_connection.dart` must not be disturbed

## Review Focus

- **Re-initialization after dispose**: if `DevLens.init()` is called a second time after `dispose()`, the new `localSessionId` must differ from the first; existing tests assert this, but guard against a stale `_pipeline` reference surviving dispose
- **LocalEventPipeline owned by instance not statics**: if `_pipeline` is stored as a static field, a failed second init may leave it null while `_instance` is null, causing NPE on `submit()` — verify pipeline is never accessible after dispose
- **SdkConnection as EventTransport: isConnected semantics**: `EventTransport.isConnected` is queried synchronously by the pipeline fan-out; it must correctly return `false` during reconnect/handshake so events are not silently lost through the transport before `SessionAck`
- **sessionId during handshake window**: between `DevLens.init()` returning and `SessionAck` being received, `DevLens.sessionId` now returns `localSessionId` (non-null); callers who previously checked for null to detect "not connected yet" will see a UUID — verify this doesn't break any test assertions elsewhere
- **Config validation still runs before localSessionId is assigned**: if `validate()` throws `DevLensConfigException`, `localSessionId` must NOT be accessible (instance is null); no partial state should leak

---

## Repository Findings

### Current state

| Item | Observation |
|------|-------------|
| `DevLens._instance` | Static nullable singleton; `_instance` is null until `init()` succeeds |
| `DevLens.sessionId` | Returns `_instance?._connection.sessionId` — null until `SessionAck` received |
| `SdkConnection._currentSessionId` | Set only on `SessionAck.accepted`; null until then |
| `localSessionId` | Does not exist anywhere in the SDK today |
| Collectors receive `sessionId` | As a plain `String` passed at initialize-time, taken from `connection.sessionId ?? ''` — will be empty string until handshake |
| `NetworkEventSink` | Interface implemented by `SdkConnection`; collectors hold a `NetworkEventSink` reference and call `.sendEvent()` directly |
| `LocalEventPipeline` | Exists in `devlens_core`; not imported anywhere in `devlens_flutter` |
| `devlens_core` dependency | NOT yet in `sdks/flutter/pubspec.yaml` |
| `EventTransport` | Exists in `devlens_core`; defines `sendEvent(EventEnvelope)` + `bool isConnected` — same contract as `NetworkEventSink` |
| `EventIngress` | Exists in `devlens_core`; defines `submit(EventEnvelope)` |

### Gaps between spec §6 and current code

| Spec requirement | Current state | M2 fix |
|-----------------|--------------|--------|
| `localSessionId` generated on `init()` before any network attempt | Missing | Add to `DevLens.init()` |
| All events carry `localSessionId` as `sessionId` | Carry empty string until handshake | Thread through init |
| `DevLens.sessionId` returns non-null after init | Returns null until `SessionAck` | Return `localSessionId` |
| `LocalEventPipeline` owned by `DevLens` | Pipeline doesn't exist in SDK | Create and store on `_DevLensState` |
| `SdkConnection` acts as `EventTransport` | Only implements `NetworkEventSink` | Add `implements EventTransport` |

### Pre-existing uncommitted changes

- `sdks/flutter/lib/src/sdk_connection.dart` has uncommitted changes — read it before editing
- `apps/desktop/*` and `apps/demo_apps/flutter_demo/*` have uncommitted changes — do not touch them

---

## Task 1: Add `devlens_core` dependency to `devlens_flutter`

**Files:**
- Modify: `sdks/flutter/pubspec.yaml`

**Interfaces:**
- Produces: `devlens_core` importable in `sdks/flutter/lib/src/devlens.dart`
- Produces: `EventIngress`, `LocalEventPipeline`, `InMemoryEventStore`, `EventTransport` available in SDK

- [ ] **Step 1: Read `sdks/flutter/pubspec.yaml` to confirm current dependencies**

- [ ] **Step 2: Write the failing test** — in `sdks/flutter/test/pipeline_smoke_test.dart`:

```dart
import 'package:devlens_core/devlens_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('devlens_core is importable from devlens_flutter test suite', () {
    final store = InMemoryEventStore();
    expect(store, isNotNull);
  });
}
```

- [ ] **Step 3: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/pipeline_smoke_test.dart 2>&1 | tail -10`
Expected: FAIL — package not found / import error

- [ ] **Step 4: Add `devlens_core` to `sdks/flutter/pubspec.yaml`**

Under `dependencies:` add:
```yaml
  devlens_core:
    path: ../../packages/devlens_core
```

- [ ] **Step 5: Run `flutter pub get`**

Run: `cd sdks/flutter && flutter pub get 2>&1 | tail -5`
Expected: `Got dependencies!`

- [ ] **Step 6: Run test to verify it passes**

Run: `cd sdks/flutter && flutter test test/pipeline_smoke_test.dart 2>&1 | tail -5`
Expected: `+1: All tests passed!`

- [ ] **Step 7: Run full test suite to confirm no regressions**

Run: `cd sdks/flutter && flutter test 2>&1 | tail -5`
Expected: All tests passed

- [ ] **Step 8: Commit**

```bash
git add sdks/flutter/pubspec.yaml sdks/flutter/pubspec.lock sdks/flutter/test/pipeline_smoke_test.dart
git commit -m "feat(flutter-sdk): add devlens_core dependency"
```

---

## Task 2: `SdkConnection` implements `EventTransport`

**Files:**
- Modify: `sdks/flutter/lib/src/sdk_connection.dart`

**Interfaces:**
- Consumes: `EventTransport` from `devlens_core` (`sendEvent(EventEnvelope)`, `bool isConnected`)
- Produces: `SdkConnection` usable as both `NetworkEventSink` and `EventTransport`

**Key detail:** `SdkConnection.isConnected` already exists (returns `_currentState == SdkConnectionState.connected`). `SdkConnection.sendEvent(EventEnvelope)` already exists. The only change is adding `implements EventTransport` and the import.

- [ ] **Step 1: Read `sdks/flutter/lib/src/sdk_connection.dart` before editing**

- [ ] **Step 2: Write the failing test** — add to `sdks/flutter/test/transport/sdk_connection_transport_test.dart`:

```dart
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/sdk_connection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SdkConnection is an EventTransport', () {
    // SdkConnection constructor requires config/deviceId/appId/log —
    // just verify the type relationship compiles.
    expect(SdkConnection, isNotNull); // placeholder; real check is static
    // If it compiles, the implements clause is there.
    // The functional assertion:
    final SdkConnection conn = _makeMinimalConnection();
    expect(conn, isA<EventTransport>());
  });
}
// _makeMinimalConnection is a helper defined below in this test file
```

> Note: `SdkConnection` requires a live `DevLensConfig`. The test will use a minimal config pointing to localhost. The test just verifies the type relationship and that `isConnected` returns `false` before `connect()` is called.

Full test file `sdks/flutter/test/transport/sdk_connection_transport_test.dart`:

```dart
import 'package:devlens_core/devlens_core.dart';
import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:devlens_flutter/src/sdk_connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

void main() {
  group('SdkConnection as EventTransport', () {
    test('implements EventTransport', () {
      final conn = _makeConn();
      expect(conn, isA<EventTransport>());
    });

    test('isConnected returns false before connect()', () {
      final conn = _makeConn();
      expect(conn.isConnected, isFalse);
    });
  });
}

SdkConnection _makeConn() => SdkConnection(
      config: const DevLensConfig(
        appName: 'test',
        appVersion: '1.0',
        serverHost: '127.0.0.1',
        pairingToken: 'tok',
      ),
      deviceId: 'dev-1',
      appId: 'app-1',
      log: Logger('test'),
    );
```

- [ ] **Step 3: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/transport/sdk_connection_transport_test.dart 2>&1 | tail -10`
Expected: FAIL — `SdkConnection` is not an `EventTransport`

- [ ] **Step 4: Add `implements EventTransport` to `SdkConnection`**

In `sdk_connection.dart`:
- Add import: `import 'package:devlens_core/devlens_core.dart';`
- Change class declaration: `class SdkConnection implements NetworkEventSink, EventTransport {`

No method changes — both interface methods already exist on `SdkConnection`.

- [ ] **Step 5: Run test to verify it passes**

Run: `cd sdks/flutter && flutter test test/transport/sdk_connection_transport_test.dart 2>&1 | tail -5`
Expected: `+2: All tests passed!`

- [ ] **Step 6: Run full test suite**

Run: `cd sdks/flutter && flutter test 2>&1 | tail -5`
Expected: All tests passed

- [ ] **Step 7: Commit**

```bash
git add sdks/flutter/lib/src/sdk_connection.dart sdks/flutter/test/transport/sdk_connection_transport_test.dart
git commit -m "feat(flutter-sdk): SdkConnection implements EventTransport"
```

---

## Task 3: `_DevLensState` internal class and `LocalEventPipeline` ownership

**Files:**
- Modify: `sdks/flutter/lib/src/devlens.dart`

**Interfaces:**
- Consumes: `LocalEventPipeline`, `InMemoryEventStore`, `EventIngress` from `devlens_core`
- Consumes: `SdkConnection` as `EventTransport` (from Task 2)
- Produces: `DevLens._pipeline` — `LocalEventPipeline` owned by the SDK instance
- Produces: `DevLens.localSessionId` — non-null `String` after `init()`
- Produces: `DevLens.sessionId` returns `localSessionId` (not `_connection.sessionId`)
- Produces: `DevLens.ingress` — `EventIngress` for collectors to call

**Design:** Replace the anonymous `DevLens._` private constructor state with a named private class `_DevLensState` that bundles `config`, `connection`, `pipeline`, and `localSessionId`. This keeps `DevLens` clean without changing any public API surface. The static `_instance` becomes `_DevLensState?`.

The `localSessionId` is generated inside `init()` as the first synchronous step, before `deviceIdManager.getOrCreateDeviceId()` awaits (which is the first async gap). The pipeline is created right after, so by the time the first `await` returns, the pipeline is live.

The `DevLens._` constructor receives the state object; all existing static getters delegate to `_instance?.state.*`.

**Session ID threading to collectors:** All six collector `initialize()` calls currently receive `sessionId: connection.sessionId ?? ''`. In M2, they receive `sessionId: localSessionId` — a string substitution only, not an architectural change. The collectors remain `NetworkEventSink`-based (M3 migrates them to `EventIngress`).

- [ ] **Step 1: Read `sdks/flutter/lib/src/devlens.dart` fully before editing**

- [ ] **Step 2: Write failing tests** in `sdks/flutter/test/session/session_lifecycle_test.dart`:

```dart
import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

// Minimal config that passes validate() but points to unreachable server
// so connect() fails fast (no network required for these tests).
const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);

void main() {
  tearDown(() => DevLens.dispose());

  group('localSessionId', () {
    test('is null before init()', () {
      expect(DevLens.localSessionId, isNull);
    });

    test('is non-null UUID after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.localSessionId, isNotNull);
      // UUID v4: 8-4-4-4-12 hex groups
      final uuidPattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(DevLens.localSessionId, matches(uuidPattern));
    });

    test('sessionId returns localSessionId after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.sessionId, equals(DevLens.localSessionId));
    });

    test('localSessionId does not change between two reads after init()', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      final second = DevLens.localSessionId;
      expect(first, equals(second));
    });

    test('new localSessionId generated after dispose() + re-init()', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      DevLens.dispose();
      await DevLens.init(config: _config);
      final second = DevLens.localSessionId;
      expect(second, isNot(equals(first)));
    });

    test('localSessionId is null after dispose()', () async {
      await DevLens.init(config: _config);
      DevLens.dispose();
      expect(DevLens.localSessionId, isNull);
    });

    test('double init() is a no-op — localSessionId unchanged', () async {
      await DevLens.init(config: _config);
      final first = DevLens.localSessionId;
      await DevLens.init(config: _config); // should be ignored with warning
      expect(DevLens.localSessionId, equals(first));
    });
  });

  group('pipeline', () {
    test('ingress is non-null after init()', () async {
      await DevLens.init(config: _config);
      expect(DevLens.ingress, isNotNull);
    });

    test('ingress is null after dispose()', () async {
      await DevLens.init(config: _config);
      DevLens.dispose();
      expect(DevLens.ingress, isNull);
    });

    test('submitting an event does not throw when connection is down', () async {
      await DevLens.init(config: _config);
      expect(
        () => DevLens.ingress!.submit(_makeEnvelope(DevLens.localSessionId!)),
        returnsNormally,
      );
    });

    test('submitted event appears in memory snapshot', () async {
      await DevLens.init(config: _config);
      DevLens.ingress!.submit(_makeEnvelope(DevLens.localSessionId!));
      expect(DevLens.memorySnapshot.length, 1);
    });
  });
}

EventEnvelope _makeEnvelope(String sessionId) => EventEnvelope(
      protocolVersion: '1.0.0',
      sessionId: sessionId,
      deviceId: 'dev-test',
      eventId: 'evt-${DateTime.now().microsecondsSinceEpoch}',
      module: EventModule.custom,
      eventType: 'test.event',
      timestamp: DateTime.now(),
      payload: {'x': 1},
    );
```

- [ ] **Step 3: Run test to verify it fails**

Run: `cd sdks/flutter && flutter test test/session/session_lifecycle_test.dart 2>&1 | tail -15`
Expected: FAIL — `DevLens.localSessionId` does not exist, `DevLens.ingress` does not exist, etc.

- [ ] **Step 4: Implement changes in `sdks/flutter/lib/src/devlens.dart`**

The changes (in order):

**4a. Add imports** at the top of `devlens.dart`:
```dart
import 'package:devlens_core/devlens_core.dart';
```

**4b. Replace `DevLens._` private constructor state with `_DevLensState`** — a private class defined at the bottom of the file:
```dart
class _DevLensState {
  _DevLensState({
    required this.config,
    required this.connection,
    required this.pipeline,
    required this.store,
    required this.localSessionId,
  });

  final DevLensConfig config;
  final SdkConnection connection;
  final LocalEventPipeline pipeline;
  final InMemoryEventStore store;
  final String localSessionId;
}
```

**4c. Change `static DevLens? _instance`** to `static _DevLensState? _state`:
```dart
static _DevLensState? _state;
```

Replace all `_instance` references accordingly inside `DevLens`:
- `_instance != null` → `_state != null`
- `_instance?._config` → `_state?.config`
- `_instance?._connection` → `_state?.connection`
- `DevLens._(config: config, connection: connection)` construction → assignment of `_DevLensState`

**4d. Change `DevLens.init()` to generate `localSessionId` first:**

```dart
static Future<void> init({
  required DevLensConfig config,
  NetworkCaptureConfig? networkCapture,
  LogCaptureConfig? logCapture,
  DatabaseCaptureConfig? databaseCapture,
}) async {
  const isRelease = bool.fromEnvironment('dart.vm.product');
  if (isRelease && !config.enableInRelease) {
    _log.warning('DevLens SDK is disabled in release builds.');
    return;
  }

  final errors = config.validate();
  if (errors.isNotEmpty) throw DevLensConfigException(errors.join('; '));

  if (_state != null) {
    _log.warning('DevLens.init called while already initialized — ignoring');
    return;
  }

  // Generate localSessionId BEFORE any await — stable from first event
  final localSessionId = const Uuid().v4();

  final store = InMemoryEventStore();
  final deviceIdManager = DeviceIdManager(log: _log);
  final deviceId = await deviceIdManager.getOrCreateDeviceId();
  final appId =
      '${config.appName.toLowerCase().replaceAll(' ', '.')}.${const Uuid().v4().substring(0, 8)}';

  final connection = SdkConnection(
    config: config,
    deviceId: deviceId,
    appId: appId,
    log: _log,
  );

  final pipeline = LocalEventPipeline(
    localSessionId: localSessionId,
    store: store,
    onTransportError: (err, _) => _log.warning('Transport error: $err'),
  );
  pipeline.addTransport(connection);

  _state = _DevLensState(
    config: config,
    connection: connection,
    pipeline: pipeline,
    store: store,
    localSessionId: localSessionId,
  );

  try {
    await connection.connect();
  } catch (e) {
    _log.warning('DevLens initial connection failed — will retry: $e');
  }

  // Thread localSessionId to all collector initialize() calls
  if (networkCapture != null && networkCapture.enabled) {
    NetworkCapture.initialize(
      config: networkCapture,
      sink: connection,
      sessionId: localSessionId,   // was: connection.sessionId ?? ''
      deviceId: deviceId,
      sdkVersion: '0.1.0',
      platform: 'flutter',
      appVersion: config.appVersion,
    );
  }

  final logConfig = logCapture ?? const LogCaptureConfig();
  if (logConfig.enabled) {
    LogCapture.initialize(
      config: logConfig,
      sink: connection,
      sessionId: localSessionId,   // was: connection.sessionId ?? ''
      deviceId: deviceId,
    );
  }

  final dbConfig = databaseCapture ?? const DatabaseCaptureConfig();
  DatabaseCapture.initialize(
    config: dbConfig,
    sink: connection,
    sessionId: localSessionId,     // was: connection.sessionId ?? ''
    deviceId: deviceId,
    sdkVersion: '0.1.0',
  );

  _customCapture = CustomEventCapture(
    sink: connection,
    sessionId: localSessionId,     // was: connection.sessionId ?? ''
    deviceId: deviceId,
    sdkVersion: '0.1.0',
  );

  _deviceCollector = DeviceMetadataCollector(
    sessionId: localSessionId,     // was: connection.sessionId ?? ''
    sdkVersion: '0.1.0',
    deviceId: deviceId,
    onEvent: (event) {
      final envelope = EventEnvelope(
        protocolVersion: ProtocolVersion.currentString,
        sessionId: event.sessionId,
        deviceId: event.deviceId,
        eventId: event.eventId,
        correlationId: event.correlationId,
        module: EventModule.device,
        eventType: event.sequence == 0
            ? DeviceEventType.deviceInfo
            : DeviceEventType.deviceInfoRefresh,
        timestamp: event.timestamp,
        payload: event.toJson(),
      );
      connection.sendEvent(envelope);  // unchanged — M3 migrates to pipeline
    },
  );
  unawaited(_deviceCollector!.collect());
}
```

**4e. Add new public accessors:**

```dart
static String? get localSessionId => _state?.localSessionId;

// Override existing sessionId getter:
static String? get sessionId => _state?.localSessionId;  // was: _instance?._connection.sessionId

static EventIngress? get ingress => _state?.pipeline;

static List<EventEnvelope> get memorySnapshot =>
    _state?.store.snapshot ?? const [];
```

**4f. Update `dispose()`** to clear `_state` instead of `_instance`:
```dart
static void dispose() {
  NetworkCapture.dispose();
  LogCapture.dispose();
  DatabaseCapture.dispose();
  _performanceMonitor?.dispose();
  _performanceMonitor = null;
  _deviceCollector = null;
  _customCapture = null;
  _activeCorrelationId = null;
  _state?.connection.dispose();
  _state = null;
}
```

**4g. Update remaining getters** that referenced `_instance`:
```dart
static Stream<SdkConnectionState>? get connectionState =>
    _state?.connection.stateStream;

static SdkConnectionState get currentState =>
    _state?.connection.currentState ?? SdkConnectionState.disconnected;

static bool get isInitialized => _state != null;

static DevLensConfig? get config => _state?.config;
```

**4h. Update `startPerformance()`** — now reads from `_state`:
```dart
static void startPerformance({int targetFps = 60}) {
  final state = _state;
  if (state == null) {
    _log.warning('DevLens not initialized — cannot start performance monitor');
    return;
  }
  _performanceMonitor ??= PerformanceMonitor(
    sink: state.connection,
    sessionId: state.localSessionId,   // was: state.connection.sessionId ?? ''
    deviceId: state.connection.deviceId,
    targetFps: targetFps,
  );
  _performanceMonitor!.start();
}
```

- [ ] **Step 5: Run test to verify new session lifecycle tests pass**

Run: `cd sdks/flutter && flutter test test/session/session_lifecycle_test.dart 2>&1 | tail -10`
Expected: `+9: All tests passed!`

- [ ] **Step 6: Run full test suite**

Run: `cd sdks/flutter && flutter test 2>&1 | tail -5`
Expected: All tests passed. Any pre-existing failures must be pre-existing (not caused by this change).

- [ ] **Step 7: Run analysis**

Run: `cd sdks/flutter && flutter analyze 2>&1 | tail -10`
Expected: No new issues. (Pre-existing lints from `flutter_lints ^5.0.0` / `dart.vm.product` warning may already exist — do not fix unrequested issues.)

- [ ] **Step 8: Commit**

```bash
git add sdks/flutter/lib/src/devlens.dart sdks/flutter/test/session/session_lifecycle_test.dart
git commit -m "feat(flutter-sdk): LocalEventPipeline ownership and stable localSessionId"
```

---

## Task 4: Regression tests for existing behaviors

**Files:**
- Modify: `sdks/flutter/test/devlens_flutter_test.dart` (extend existing tests)

**Interfaces:**
- Consumes: Updated `DevLens` from Task 3
- Produces: Verified backward-compat: `isInitialized`, `currentState`, `dispose()`, config exception, double-init warning

The existing test file has three tests. After Task 3, one pre-existing test may change behavior: `'throws DevLensConfigException for invalid config'` currently uses a config with `appName: ''` which fails `validate()` — this must still throw. The other two should pass unchanged.

This task adds regression tests for the behaviors most likely to regress.

- [ ] **Step 1: Read `sdks/flutter/test/devlens_flutter_test.dart` before editing**

- [ ] **Step 2: Add regression tests** to `sdks/flutter/test/devlens_flutter_test.dart`:

```dart
test('sessionId is non-null immediately after init()', () async {
  await DevLens.init(config: _config);
  expect(DevLens.sessionId, isNotNull);
});

test('sessionId equals localSessionId', () async {
  await DevLens.init(config: _config);
  expect(DevLens.sessionId, equals(DevLens.localSessionId));
});

test('memorySnapshot is empty before any event', () async {
  await DevLens.init(config: _config);
  expect(DevLens.memorySnapshot, isEmpty);
});

test('connectionState stream is non-null after init()', () async {
  await DevLens.init(config: _config);
  expect(DevLens.connectionState, isNotNull);
});
```

Where `_config` is a file-level const:
```dart
const _config = DevLensConfig(
  appName: 'TestApp',
  appVersion: '1.0.0',
  serverHost: '127.0.0.1',
  pairingToken: 'test-token',
);
```

- [ ] **Step 3: Run the full test file**

Run: `cd sdks/flutter && flutter test test/devlens_flutter_test.dart 2>&1 | tail -10`
Expected: All tests in this file pass

- [ ] **Step 4: Run full test suite (final gate)**

Run: `cd sdks/flutter && flutter test 2>&1 | tail -5`
Expected: All tests passed

- [ ] **Step 5: Commit**

```bash
git add sdks/flutter/test/devlens_flutter_test.dart
git commit -m "test(flutter-sdk): regression tests for session lifecycle and backward compat"
```

---

## Validation Commands

After all tasks complete, run these in order:

```bash
# 1. Protocol package — must still be clean
cd /path/to/devlens/packages/devlens_protocol && dart test && dart analyze

# 2. Core package — must still be clean
cd /path/to/devlens/packages/devlens_core && dart test && dart analyze

# 3. Flutter SDK — full suite + analysis
cd /path/to/devlens/sdks/flutter && flutter test && flutter analyze

# 4. Confirm devlens_core has no Flutter/sqflite deps (must stay clean)
grep -r "flutter\|sqflite\|dart:ui" /path/to/devlens/packages/devlens_core/lib/ | grep -v ".dart_tool"
# Expected: no output

# 5. Confirm dependency direction (devlens_flutter → devlens_core → devlens_protocol)
grep "devlens_core\|devlens_protocol" /path/to/devlens/sdks/flutter/pubspec.yaml
grep "devlens_protocol" /path/to/devlens/packages/devlens_core/pubspec.yaml
grep "devlens_core\|devlens_flutter" /path/to/devlens/packages/devlens_protocol/pubspec.yaml
# Expected: protocol has no deps on core or flutter
```

---

## M2 Acceptance Criteria Verification

| # | Criterion | Test / Assertion |
|---|-----------|-----------------|
| 1 | `DevLens.localSessionId` is non-null immediately after `init()` | `session_lifecycle_test.dart`: "is non-null UUID after init()" |
| 2 | `localSessionId` is a valid UUID v4 | `session_lifecycle_test.dart`: UUID regex match |
| 3 | All events routed through pipeline carry `localSessionId` as `sessionId` | `session_lifecycle_test.dart`: "submitted event appears in memory snapshot" + `snapshot[0].sessionId == localSessionId` |
| 4 | `localSessionId` does not change across reads within a session | `session_lifecycle_test.dart`: "does not change between two reads" |
| 5 | New `localSessionId` on dispose + re-init | `session_lifecycle_test.dart`: "new localSessionId generated after dispose() + re-init()" |
| 6 | `DevLens.sessionId` returns `localSessionId` | `session_lifecycle_test.dart` + `devlens_flutter_test.dart` |
| 7 | `localSessionId` is null after `dispose()` | `session_lifecycle_test.dart`: "is null after dispose()" |
| 8 | Double init is a no-op | `session_lifecycle_test.dart`: "double init() is a no-op" |
| 9 | Config exception still thrown before localSessionId set | `devlens_flutter_test.dart`: existing exception test |
| 10 | `SdkConnection` satisfies `EventTransport` | `sdk_connection_transport_test.dart` |

---

## Session Lifecycle State Machine

```
                        ┌─────────────────────────────────────┐
                        │           UNINITIALIZED              │
                        │  _state = null                       │
                        │  localSessionId = null               │
                        │  sessionId = null                    │
                        └────────────────┬────────────────────┘
                                         │ DevLens.init() called
                                         │ [validate config]
                                         │ [generate localSessionId]
                                         │ [create InMemoryEventStore]
                                         │ [create LocalEventPipeline]
                                         ▼
                        ┌─────────────────────────────────────┐
                        │           INITIALIZED                │
                        │  _state != null                      │
                        │  localSessionId = UUID (stable)      │
                        │  sessionId = localSessionId          │
                        │  pipeline accepting events           │
                        │  connection: connecting/handshaking  │
                        └────────────────┬────────────────────┘
                                         │
                    ┌────────────────────┼────────────────────┐
                    │                    │                     │
                    ▼                    ▼                     ▼
         SessionAck accepted     Connection fails     DevLens.dispose()
         connection.isConnected  connection.isConnected       │
         = true                  = false                      │
         events forwarded to     events buffered in           │
         desktop transport       InMemoryEventStore           │
                    │                    │                     │
                    └────────────────────┘                     │
                                                               ▼
                        ┌─────────────────────────────────────┐
                        │           DISPOSED                   │
                        │  _state = null                       │
                        │  localSessionId = null               │
                        │  pipeline = null                     │
                        └─────────────────────────────────────┘
                                         │
                                         │ DevLens.init() can be called again
                                         ▼ (generates new localSessionId)
                                   UNINITIALIZED
```

---

## Event Flow: Before and After M2

### Before M2

```
Collector.initialize(sessionId: connection.sessionId ?? '')
  │  sessionId = '' until SessionAck received
  │
  Collector._enqueue(EventEnvelope{sessionId: ''})
  │
  if isConnected → SdkConnection.sendEvent() → WebSocket
  else → per-collector Queue<EventEnvelope> (dropped or queued)
```

### After M2

```
Collector.initialize(sessionId: localSessionId)
  │  sessionId = UUID from first millisecond of init()
  │
  Collector._enqueue(EventEnvelope{sessionId: UUID})
  │
  if isConnected → SdkConnection.sendEvent() → WebSocket
  else → per-collector Queue<EventEnvelope>
                      ↑
                      Note: per-collector queues remain in M2.
                      Migration to single pipeline is M3.

DevLens.ingress.submit(envelope)
  → LocalEventPipeline assigns seqNo, normalizes sessionId
  → InMemoryEventStore.write() [always]
  → SdkConnection.sendEvent() [if isConnected] via EventTransport
```

---

## Public API Changes

| Symbol | Before M2 | After M2 | Breaking? |
|--------|-----------|----------|-----------|
| `DevLens.localSessionId` | Does not exist | `String?` — null before init | No (additive) |
| `DevLens.sessionId` | Returns `connection.sessionId` (null until `SessionAck`) | Returns `localSessionId` (non-null after init) | No (improvement) |
| `DevLens.ingress` | Does not exist | `EventIngress?` — null before init | No (additive) |
| `DevLens.memorySnapshot` | Does not exist | `List<EventEnvelope>` — always non-null | No (additive) |
| `SdkConnection` | implements `NetworkEventSink` | implements `NetworkEventSink, EventTransport` | No |
| Collector `sessionId` params | Received `connection.sessionId ?? ''` | Receive `localSessionId` | No — same type |

---

## Migration Risks and Rollback

**Risks:**

1. **`DeviceIdManager` await before pipeline is live** — `localSessionId` is generated before the first await, so the pipeline is fully configured. If `getOrCreateDeviceId()` throws and falls through to its catch, the pipeline is still live (the deviceId fallback UUID is returned). No events are lost.

2. **`_DevLensState` refactor breaks existing static accessor** — All six existing static getters (`isInitialized`, `currentState`, `sessionId`, `config`, `connectionState`) must be updated to reference `_state`. Missing one causes a compilation error caught immediately by `flutter analyze`.

3. **`connection.dispose()` in `DevLens.dispose()`** — Currently `_instance?._connection.dispose()`. After refactor: `_state?.connection.dispose()`. The connection's `dispose()` is `async` but is currently called with `unawaited` semantics. This is the same as before — M3 fixes the awaiting issue per the spec §3.7.

4. **Test infrastructure: `DevLensConfig` requires `serverHost` and `pairingToken`** — Tests must pass valid (non-empty) values to avoid `DevLensConfigException`. Use `127.0.0.1` as `serverHost` and any non-empty string as `pairingToken`. The connection will fail to connect (no server running) which is expected in unit tests.

**Rollback:** All changes are in `sdks/flutter/` only. Reverting the branch returns the SDK to its pre-M2 state. `devlens_core` and `devlens_protocol` are not modified in M2.

---

## Out-of-Scope (Explicit)

The following are NOT part of M2 and must not be touched:

- `DatabaseCapture`, `PerformanceMonitor`, `LogCapture`, `NetworkCapture`, `CustomEventCapture` internal logic — session ID is threaded as a string; full migration to `EventIngress` is M3
- `NetworkEventSink` deprecation — M3
- `DevLensConfig` making `serverHost`/`pairingToken` optional — M4
- SQLite persistence (`devlens_storage_sqlite` package) — M5
- In-app inspector UI (`devlens_inspector_flutter`) — M6
- Cross-isolate event forwarding — M17 (deferred)
- Android SDK (`sdks/android/`) — M8
- iOS SDK (`sdks/ios/`) — M9
- Desktop app (`apps/desktop/`) — unchanged role
- Demo app (`apps/demo_apps/flutter_demo/`) — no changes
- Any new collector or collector feature
- Any change to the `devlens_protocol` package
- Any change to the `devlens_core` package
