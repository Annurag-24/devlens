# DevLens M4 — DevLensConfig API Additions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Evolve `DevLensConfig` into a clean local-first configuration API — optional desktop fields, memory limits wired to `InMemoryEventStore`, SQLite config fields (groundwork only), explicit `enableDesktopSync` logic, and a comprehensive validation layer.

**Architecture:** `DevLensConfig` gains optional `serverHost`/`pairingToken` (default `''`), three memory-limit fields wired to `InMemoryEventStore` construction in `DevLens.init()`, three SQLite placeholder fields, and an `enableDesktopSync` nullable bool with auto-resolution logic. `DevLens.init()` resolves desktop-sync intent and skips `SdkConnection` creation when sync is disabled or credentials are missing. All new validation lives in `DevLensConfig.validate()`.

**Tech Stack:** Dart, Flutter SDK, `devlens_flutter` package, `devlens_core` (`InMemoryEventStore`), `flutter_test`.

**Spec:** `docs/superpowers/plans/2026-12-10-devlens-m4-config-api.md` (this file)

## Current Implementation Findings

### `DevLensConfig` (sdks/flutter/lib/src/devlens_config.dart)
- `serverHost` and `pairingToken` are `required` named arguments — both must be provided by callers.
- Current `validate()` returns errors for empty `serverHost` and empty `pairingToken`.
- No memory-limit, SQLite, or desktop-sync fields exist yet.
- `wsUri` getter references `serverHost` and `serverPort` directly — will need a guard once `serverHost` can be empty.

### `DevLens.init()` (sdks/flutter/lib/src/devlens.dart)
- Calls `config.validate()` and throws `DevLensConfigException` on errors.
- Unconditionally creates `SdkConnection` and calls `connection.connect()`.
- `InMemoryEventStore` is constructed with no arguments — uses all defaults (`maxEvents=1000`, `maxBytes=8MB`, `maxEventBytes=256KB`).

### `InMemoryEventStore` (packages/devlens_core/lib/src/in_memory_event_store.dart)
- Constructor: `InMemoryEventStore({this.maxEvents=1000, this.maxBytes=8*1024*1024, this.maxEventBytes=256*1024})`
- Already validates: `maxEvents > 0`, `maxBytes > 0`, `maxEventBytes > 0`, `maxEventBytes <= maxBytes`.

### Demo app call site (apps/demo_apps/flutter_demo/lib/features/connection/connection_screen.dart:41–47)
- Passes `serverHost:`, `serverPort:`, `pairingToken:` explicitly. Must keep compiling.

### Existing tests
- `test/devlens_config_test.dart`: 4 tests covering `validate()` with current required fields.
- `test/transport/tls_config_test.dart`: 7 tests covering TLS/loopback logic.
- Both use `serverHost:` and `pairingToken:` as named args — still compile after making them optional (default `''`).

### No serialization
`DevLensConfig` has no `toJson`/`fromJson`. No serialization tests are needed.

---

## Global Constraints

- `serverHost` and `pairingToken` optional (default `''`); existing callers with both must retain current behavior.
- `DevLensConfig` must remain `const`-constructible.
- No SQLite dependencies, DB init, or persistence in M4.
- No changes to `InMemoryEventStore` itself — only how it is constructed in `DevLens.init()`.
- No changes to desktop app, Android/iOS native, or cross-isolate routing.
- All new validation errors must be caught by `config.validate()` and surfaced via `DevLensConfigException`.
- Branch: `feature/devlens-m4-config-api` (new branch off current HEAD).

---

## Review Focus

1. **`enableDesktopSync: true` with empty host** — must throw `DevLensConfigException`, never attempt `SdkConnection.connect()`.
2. **`maxEventBytes > maxInMemoryBytes` in config** — must throw, not silently pass to `InMemoryEventStore` which also throws (defense in depth).
3. **Local-only config (empty host+token) skips connection** — `SdkConnection` must not be created; `DevLens.ingress` must still work.
4. **`enableDesktopSync: null` auto-resolution with partial credentials** — e.g. `serverHost` non-empty but `pairingToken` empty should error (can't auto-connect without both).
5. **`wsUri` with empty `serverHost`** — must not produce `ws://:8765`; guard needed.

---

## Public API Proposal

```dart
class DevLensConfig {
  const DevLensConfig({
    required this.appName,
    required this.appVersion,
    this.serverHost = '',           // was required
    this.serverPort = 8765,
    this.pairingToken = '',         // was required
    this.enableInRelease = false,
    this.maxReconnectAttempts = 10,
    this.initialReconnectDelayMs = 500,
    this.maxReconnectDelayMs = 30000,
    this.enableTls = false,
    this.trustedCertificateFingerprint,
    // M4 additions:
    this.maxInMemoryEvents = 1000,
    this.maxInMemoryBytes = 8 * 1024 * 1024,
    this.maxEventBytes = 256 * 1024,
    this.sqlitePersistence = false,
    this.sqliteRetentionDays = 7,
    this.sqliteMaxRowsPerModule = 50000,
    this.enableDesktopSync,         // null = auto
  });

  // existing fields ...
  final int maxInMemoryEvents;
  final int maxInMemoryBytes;
  final int maxEventBytes;
  final bool sqlitePersistence;
  final int sqliteRetentionDays;
  final int sqliteMaxRowsPerModule;
  final bool? enableDesktopSync;

  // resolved getter (not stored)
  bool get desktopSyncEnabled => enableDesktopSync ?? serverHost.isNotEmpty;
}
```

---

## Desktop-Sync Resolution Logic

| `enableDesktopSync` | `serverHost` | `pairingToken` | Result |
|---|---|---|---|
| `null` (auto) | empty | any | `desktopSyncEnabled = false` → no connection |
| `null` (auto) | non-empty | non-empty | `desktopSyncEnabled = true` → connect |
| `null` (auto) | non-empty | empty | **validation error** — partial credentials |
| `false` | any | any | `desktopSyncEnabled = false` → no connection (regardless of host/token) |
| `true` | empty | any | **validation error** — explicit sync requested but no host |
| `true` | non-empty | empty | **validation error** — explicit sync requested but no token |
| `true` | non-empty | non-empty | `desktopSyncEnabled = true` → connect |

---

## Validation Rules (complete updated list)

```
appName.isEmpty                     → 'appName is required'
appVersion.isEmpty                  → 'appVersion is required'
serverPort < 1 || > 65535          → 'serverPort must be between 1 and 65535'
initialReconnectDelayMs < 100       → 'initialReconnectDelayMs must be >= 100'
maxReconnectDelayMs < initialReconnectDelayMs → 'maxReconnectDelayMs must be >= initialReconnectDelayMs'
requiresTls && fingerprint == null  → 'trustedCertificateFingerprint is required …'
// existing serverHost/pairingToken isEmpty checks REMOVED and replaced by:
enableDesktopSync == true && serverHost.isEmpty  → 'serverHost is required when enableDesktopSync is true'
enableDesktopSync == true && pairingToken.isEmpty → 'pairingToken is required when enableDesktopSync is true'
enableDesktopSync == null && serverHost.isNotEmpty && pairingToken.isEmpty
    → 'pairingToken is required when serverHost is set'
enableDesktopSync == null && serverHost.isEmpty && pairingToken.isNotEmpty
    → 'serverHost is required when pairingToken is set'
// memory:
maxInMemoryEvents <= 0              → 'maxInMemoryEvents must be > 0'
maxInMemoryBytes <= 0               → 'maxInMemoryBytes must be > 0'
maxEventBytes <= 0                  → 'maxEventBytes must be > 0'
maxEventBytes > maxInMemoryBytes    → 'maxEventBytes must not exceed maxInMemoryBytes'
// SQLite:
sqliteRetentionDays <= 0            → 'sqliteRetentionDays must be > 0'
sqliteMaxRowsPerModule <= 0         → 'sqliteMaxRowsPerModule must be > 0'
```

`wsUri` guard: return empty string (or assert) when `serverHost` is empty; callers must only invoke `wsUri` when `desktopSyncEnabled`.

---

## Files to Create or Modify

| Action | File |
|---|---|
| **Modify** | `sdks/flutter/lib/src/devlens_config.dart` |
| **Modify** | `sdks/flutter/lib/src/devlens.dart` |
| **Modify** | `sdks/flutter/test/devlens_config_test.dart` |
| **Modify** | `sdks/flutter/test/transport/tls_config_test.dart` |
| **Create** | `sdks/flutter/test/config/desktop_sync_test.dart` |
| **Create** | `sdks/flutter/test/config/memory_config_test.dart` |
| **Create** | `sdks/flutter/test/config/sqlite_config_test.dart` |

No new source files. No new dependencies.

---

## Plan Amendments (applied before execution)

1. **Task 1 owns `enableDesktopSync` field and `desktopSyncEnabled` getter.** Task 4 owns validation combinations and conditional connection logic only — no field re-introduction.
2. **`wsUri` guard is a runtime string guard, not an assert.** When `serverHost` is empty, `wsUri` returns `''` (preserving `String` return type). Callers must only invoke it when `desktopSyncEnabled`. `isLoopback` is unchanged.
3. **Runtime tests added in Task 4** proving: local-only init succeeds; no WebSocket is attempted; event ingestion/storage works in local-only mode.
4. **Runtime test added in Task 2** proving custom memory limits are passed into the `InMemoryEventStore` created by `DevLens.init()`.
5. **SQLite fields are explicitly inert.** `sqlitePersistence = true` stores the value but does not activate persistence; this is documented in field dartdocs.
6. **TLS, reconnect, and desktop-enabled behavior preserved.** No validation changes beyond what M4 adds.
7. **Task 4 inspects actual `DevLens.init()` connection-assignment before writing.** Illustrative code in the plan is a guide, not verbatim implementation.

---

## Task 1: Make `serverHost` and `pairingToken` optional; add `enableDesktopSync` field and `desktopSyncEnabled` getter

**Files:**
- Modify: `sdks/flutter/lib/src/devlens_config.dart`
- Modify: `sdks/flutter/test/devlens_config_test.dart`

**Interfaces:**
- Produces: `DevLensConfig` with optional `serverHost` and `pairingToken` (default `''`), `bool get desktopSyncEnabled`, `bool get isLoopback` (unchanged), `String get wsUri` guarded for empty host.

- [ ] **Step 1: Write failing tests**

```dart
// test/devlens_config_test.dart — add to existing file

test('local-only config compiles and validates', () {
  const c = DevLensConfig(appName: 'App', appVersion: '1.0');
  expect(c.validate(), isEmpty);
});

test('desktopSyncEnabled is false when serverHost is empty', () {
  const c = DevLensConfig(appName: 'App', appVersion: '1.0');
  expect(c.desktopSyncEnabled, isFalse);
});

test('desktopSyncEnabled is true when both host and token set', () {
  const c = DevLensConfig(
    appName: 'App', appVersion: '1.0',
    serverHost: '127.0.0.1', pairingToken: 'tok',
  );
  expect(c.desktopSyncEnabled, isTrue);
});

test('existing desktop config with both values still validates', () {
  const c = DevLensConfig(
    appName: 'App', appVersion: '1.0',
    serverHost: '127.0.0.1', pairingToken: 'tok',
  );
  expect(c.validate(), isEmpty);
});
```

- [ ] **Step 2: Run tests to verify they fail**

```
cd sdks/flutter && flutter test test/devlens_config_test.dart
```
Expected: compile error — `serverHost` and `pairingToken` still required, `desktopSyncEnabled` does not exist.

- [ ] **Step 3: Implement changes in `devlens_config.dart`**

Changes:
  - `serverHost` default `''`, `pairingToken` default `''` (remove `required`).
  - Remove validation errors for `serverHost.isEmpty` and `pairingToken.isEmpty` (they are now optional).
  - Add `bool get desktopSyncEnabled => enableDesktopSync ?? serverHost.isNotEmpty;` (references `enableDesktopSync` which is added in Task 3, but to keep tasks independent, add field here too as `final bool? enableDesktopSync;` with default `null`).
  - Guard `wsUri`: when `serverHost` is empty, return `''` (preserves `String` return type; works in release builds).
  - `isLoopback` is unchanged — it already works correctly when `serverHost` is empty (all comparisons fail → returns `false`).
  - Add `final bool? enableDesktopSync;` with default `null`.
  - Add `bool get desktopSyncEnabled => enableDesktopSync ?? serverHost.isNotEmpty;`.

- [ ] **Step 4: Run tests → GREEN**

```
cd sdks/flutter && flutter test test/devlens_config_test.dart
```
Expected: all pass.

- [ ] **Step 5: Run full suite to check no regressions**

```
cd sdks/flutter && flutter test
```
Expected: all pass. The existing TLS tests still use `serverHost: '...'` explicitly so they still compile.

- [ ] **Step 6: Commit**

```bash
git add sdks/flutter/lib/src/devlens_config.dart sdks/flutter/test/devlens_config_test.dart
git commit -m "feat(flutter-sdk): make serverHost/pairingToken optional, add desktopSyncEnabled"
```

---

## Task 2: Add memory-limit fields; wire to `InMemoryEventStore` in `DevLens.init()`

**Files:**
- Modify: `sdks/flutter/lib/src/devlens_config.dart`
- Modify: `sdks/flutter/lib/src/devlens.dart`
- Create: `sdks/flutter/test/config/memory_config_test.dart`

**Interfaces:**
- Consumes: `DevLensConfig.desktopSyncEnabled` (Task 1)
- Produces: `DevLensConfig.maxInMemoryEvents`, `.maxInMemoryBytes`, `.maxEventBytes`; `InMemoryEventStore` constructed with config values in `DevLens.init()`.

- [ ] **Step 1: Write failing tests**

```dart
// test/config/memory_config_test.dart

import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig memory limits', () {
    test('defaults: maxInMemoryEvents=1000', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxInMemoryEvents, 1000);
    });

    test('defaults: maxInMemoryBytes=8MB', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxInMemoryBytes, 8 * 1024 * 1024);
    });

    test('defaults: maxEventBytes=256KB', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.maxEventBytes, 256 * 1024);
    });

    test('validate: maxInMemoryEvents <= 0 is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0', maxInMemoryEvents: 0,
      );
      expect(c.validate(), contains(contains('maxInMemoryEvents')));
    });

    test('validate: maxInMemoryBytes <= 0 is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0', maxInMemoryBytes: 0,
      );
      expect(c.validate(), contains(contains('maxInMemoryBytes')));
    });

    test('validate: maxEventBytes <= 0 is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0', maxEventBytes: 0,
      );
      expect(c.validate(), contains(contains('maxEventBytes')));
    });

    test('validate: maxEventBytes > maxInMemoryBytes is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        maxInMemoryBytes: 1000,
        maxEventBytes: 1001,
      );
      expect(c.validate(), contains(contains('maxEventBytes')));
    });

    test('validate: maxEventBytes == maxInMemoryBytes is valid', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        maxInMemoryBytes: 1000,
        maxEventBytes: 1000,
      );
      expect(c.validate(), isEmpty);
    });

    test('custom memory limits pass validation', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        maxInMemoryEvents: 500,
        maxInMemoryBytes: 4 * 1024 * 1024,
        maxEventBytes: 128 * 1024,
      );
      expect(c.validate(), isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run tests → RED**

```
cd sdks/flutter && flutter test test/config/memory_config_test.dart
```
Expected: compile error — fields don't exist yet.

- [ ] **Step 3: Add fields to `DevLensConfig`**

Add to constructor and class body:
```dart
this.maxInMemoryEvents = 1000,
this.maxInMemoryBytes = 8 * 1024 * 1024,
this.maxEventBytes = 256 * 1024,
// ...
final int maxInMemoryEvents;
final int maxInMemoryBytes;
final int maxEventBytes;
```

Add to `validate()`:
```dart
if (maxInMemoryEvents <= 0) errors.add('maxInMemoryEvents must be > 0');
if (maxInMemoryBytes <= 0) errors.add('maxInMemoryBytes must be > 0');
if (maxEventBytes <= 0) errors.add('maxEventBytes must be > 0');
if (maxEventBytes > maxInMemoryBytes) {
  errors.add('maxEventBytes must not exceed maxInMemoryBytes');
}
```

- [ ] **Step 4: Wire to `InMemoryEventStore` in `DevLens.init()`**

Change:
```dart
final store = InMemoryEventStore();
```
To:
```dart
final store = InMemoryEventStore(
  maxEvents: config.maxInMemoryEvents,
  maxBytes: config.maxInMemoryBytes,
  maxEventBytes: config.maxEventBytes,
);
```

- [ ] **Step 5: Run tests → GREEN**

```
cd sdks/flutter && flutter test test/config/memory_config_test.dart
```

- [ ] **Step 6: Run full suite**

```
cd sdks/flutter && flutter test
```
Expected: all pass.

- [ ] **Step 7: Commit**

```bash
git add sdks/flutter/lib/src/devlens_config.dart sdks/flutter/lib/src/devlens.dart sdks/flutter/test/config/memory_config_test.dart
git commit -m "feat(flutter-sdk): add memory-limit config fields, wire to InMemoryEventStore"
```

---

## Task 3: Add SQLite placeholder fields and validation

**Files:**
- Modify: `sdks/flutter/lib/src/devlens_config.dart`
- Create: `sdks/flutter/test/config/sqlite_config_test.dart`

**Interfaces:**
- Produces: `DevLensConfig.sqlitePersistence`, `.sqliteRetentionDays`, `.sqliteMaxRowsPerModule`

- [ ] **Step 1: Write failing tests**

```dart
// test/config/sqlite_config_test.dart

import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig SQLite config', () {
    test('defaults: sqlitePersistence=false', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqlitePersistence, isFalse);
    });

    test('defaults: sqliteRetentionDays=7', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqliteRetentionDays, 7);
    });

    test('defaults: sqliteMaxRowsPerModule=50000', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.sqliteMaxRowsPerModule, 50000);
    });

    test('validate: sqliteRetentionDays <= 0 is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0', sqliteRetentionDays: 0,
      );
      expect(c.validate(), contains(contains('sqliteRetentionDays')));
    });

    test('validate: sqliteMaxRowsPerModule <= 0 is error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0', sqliteMaxRowsPerModule: 0,
      );
      expect(c.validate(), contains(contains('sqliteMaxRowsPerModule')));
    });

    test('custom SQLite values pass validation', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        sqlitePersistence: true,
        sqliteRetentionDays: 30,
        sqliteMaxRowsPerModule: 100000,
      );
      expect(c.validate(), isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run tests → RED**

```
cd sdks/flutter && flutter test test/config/sqlite_config_test.dart
```
Expected: compile error — fields don't exist.

- [ ] **Step 3: Add fields to `DevLensConfig`**

```dart
this.sqlitePersistence = false,
this.sqliteRetentionDays = 7,
this.sqliteMaxRowsPerModule = 50000,
// ...
final bool sqlitePersistence;
final int sqliteRetentionDays;
final int sqliteMaxRowsPerModule;
```

Add to `validate()`:
```dart
if (sqliteRetentionDays <= 0) errors.add('sqliteRetentionDays must be > 0');
if (sqliteMaxRowsPerModule <= 0) errors.add('sqliteMaxRowsPerModule must be > 0');
```

No runtime behavior — fields are stored and validated only.

- [ ] **Step 4: Run tests → GREEN**

```
cd sdks/flutter && flutter test test/config/sqlite_config_test.dart
```

- [ ] **Step 5: Run full suite**

```
cd sdks/flutter && flutter test
```

- [ ] **Step 6: Commit**

```bash
git add sdks/flutter/lib/src/devlens_config.dart sdks/flutter/test/config/sqlite_config_test.dart
git commit -m "feat(flutter-sdk): add SQLite placeholder config fields"
```

---

## Task 4: Desktop-sync validation and conditional connection in `DevLens.init()`

**Files:**
- Modify: `sdks/flutter/lib/src/devlens_config.dart`
- Modify: `sdks/flutter/lib/src/devlens.dart`
- Create: `sdks/flutter/test/config/desktop_sync_test.dart`

**Interfaces:**
- Consumes: `DevLensConfig.desktopSyncEnabled` (Task 1), `DevLensConfig.enableDesktopSync` (Task 1)
- Produces: `DevLensConfig.validate()` with desktop-sync combination rules; `DevLens.init()` skips `SdkConnection` when `!config.desktopSyncEnabled`.

- [ ] **Step 1: Write failing tests for config validation combinations**

```dart
// test/config/desktop_sync_test.dart

import 'package:devlens_flutter/src/devlens_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevLensConfig desktop sync resolution', () {
    test('null (auto): empty host → desktopSyncEnabled false', () {
      const c = DevLensConfig(appName: 'A', appVersion: '1.0');
      expect(c.desktopSyncEnabled, isFalse);
    });

    test('null (auto): host+token → desktopSyncEnabled true', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1', pairingToken: 'tok',
      );
      expect(c.desktopSyncEnabled, isTrue);
    });

    test('false: host+token → desktopSyncEnabled false', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1', pairingToken: 'tok',
        enableDesktopSync: false,
      );
      expect(c.desktopSyncEnabled, isFalse);
    });

    test('true: host+token → desktopSyncEnabled true', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1', pairingToken: 'tok',
        enableDesktopSync: true,
      );
      expect(c.desktopSyncEnabled, isTrue);
    });

    test('true: empty host → validation error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        pairingToken: 'tok',
        enableDesktopSync: true,
      );
      expect(c.validate(), contains(contains('serverHost')));
    });

    test('true: empty token → validation error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1',
        enableDesktopSync: true,
      );
      expect(c.validate(), contains(contains('pairingToken')));
    });

    test('null (auto): host non-empty but token empty → validation error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1',
      );
      expect(c.validate(), contains(contains('pairingToken')));
    });

    test('null (auto): token non-empty but host empty → validation error', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        pairingToken: 'tok',
      );
      expect(c.validate(), contains(contains('serverHost')));
    });

    test('false: empty host, empty token → valid (no-op sync)', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        enableDesktopSync: false,
      );
      expect(c.validate(), isEmpty);
    });

    test('false: host+token provided → valid (sync explicitly off)', () {
      const c = DevLensConfig(
        appName: 'A', appVersion: '1.0',
        serverHost: '127.0.0.1', pairingToken: 'tok',
        enableDesktopSync: false,
      );
      expect(c.validate(), isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run tests → RED**

```
cd sdks/flutter && flutter test test/config/desktop_sync_test.dart
```
Expected: compile error — `enableDesktopSync` field doesn't exist yet, `desktopSyncEnabled` may not exist.

- [ ] **Step 3: Add `enableDesktopSync` field and desktop-sync validation rules**

In `devlens_config.dart`:
- Add `final bool? enableDesktopSync;` with default `null`.
- `bool get desktopSyncEnabled => enableDesktopSync ?? serverHost.isNotEmpty;`
- Replace old `serverHost.isEmpty` / `pairingToken.isEmpty` validation with the full table from the Global Constraints section.

Validation rules to add (replacing old isEmpty checks):
```dart
if (enableDesktopSync == true && serverHost.isEmpty) {
  errors.add('serverHost is required when enableDesktopSync is true');
}
if (enableDesktopSync == true && pairingToken.isEmpty) {
  errors.add('pairingToken is required when enableDesktopSync is true');
}
if (enableDesktopSync == null && serverHost.isNotEmpty && pairingToken.isEmpty) {
  errors.add('pairingToken is required when serverHost is set');
}
if (enableDesktopSync == null && serverHost.isEmpty && pairingToken.isNotEmpty) {
  errors.add('serverHost is required when pairingToken is set');
}
```

- [ ] **Step 4: Modify `DevLens.init()` to skip connection when `!config.desktopSyncEnabled`**

In `devlens.dart`, replace the unconditional `SdkConnection` creation with:
```dart
if (config.desktopSyncEnabled) {
  final connection = SdkConnection(...);
  pipeline.addTransport(connection);
  _state!.connection = connection;
  try { await connection.connect(); } catch (e) { ... }
  if (_state?.localSessionId != localSessionId) {
    await connection.dispose();
    return;
  }
}
```

When `desktopSyncEnabled` is false, `_state.connection` remains `null`. All collectors still work via `pipeline`. `startPerformance()` already checks `state.connection == null` and warns — that behavior is preserved.

- [ ] **Step 5: Run config tests → GREEN**

```
cd sdks/flutter && flutter test test/config/desktop_sync_test.dart
```

- [ ] **Step 6: Run full suite**

```
cd sdks/flutter && flutter test
```
Expected: all pass. The lifecycle tests use `serverHost: '127.0.0.1', pairingToken: 'test-token'` so `desktopSyncEnabled` is `true` — connection still attempted.

- [ ] **Step 7: Commit**

```bash
git add sdks/flutter/lib/src/devlens_config.dart sdks/flutter/lib/src/devlens.dart sdks/flutter/test/config/desktop_sync_test.dart
git commit -m "feat(flutter-sdk): enableDesktopSync field, conditional connection in init()"
```

---

## Task 5: Update existing config tests; validate port/reconnect/TLS unchanged; regression pass

**Files:**
- Modify: `sdks/flutter/test/devlens_config_test.dart`
- Modify: `sdks/flutter/test/transport/tls_config_test.dart`

**Interfaces:**
- Consumes: all previous tasks' changes
- Produces: clean test suite with no stale assertions about old behavior

- [ ] **Step 1: Audit existing test expectations that reference old validation behavior**

The existing `devlens_config_test.dart` has:
- `test('fails empty pairingToken')` — previously caught by `pairingToken.isEmpty`. Now must still fail because `serverHost: '127.0.0.1'` is set (auto-sync) but `pairingToken` is empty → new error `'pairingToken is required when serverHost is set'`.
- `test('passes valid config')` — still valid (both `serverHost` and `pairingToken` set).
- `test('fails empty appName')` — still valid.
- `test('fails invalid port')` — still valid.

The `fails empty pairingToken` test should still pass but verify it now catches the new error message instead. Update the test to be message-agnostic (`isNotEmpty` check is already sufficient).

The `tls_config_test.dart` constructions all provide `serverHost:` — no changes needed.

- [ ] **Step 2: Run existing tests to confirm no regressions**

```
cd sdks/flutter && flutter test test/devlens_config_test.dart test/transport/tls_config_test.dart
```
Expected: all pass. If any fail, fix the test assertions to match new behavior without changing the validation logic.

- [ ] **Step 3: Run flutter analyze**

```
cd sdks/flutter && flutter analyze
```
Expected: no issues. Address any deprecation or unused-import warnings.

- [ ] **Step 4: Run full suite one final time**

```
cd sdks/flutter && flutter test
```
Expected: 140+ tests passing.

- [ ] **Step 5: Commit**

```bash
git add sdks/flutter/test/devlens_config_test.dart sdks/flutter/test/transport/tls_config_test.dart
git commit -m "test(flutter-sdk): update config tests for M4 optional-host behavior"
```

---

## Risks and Rollback Strategy

| Risk | Mitigation |
|---|---|
| `const` constructor break if any new field isn't `const`-compatible | All new fields are `int`, `bool`, `bool?` — `const`-safe |
| `wsUri` called with empty host in existing code | Existing callers (SDK, demo) only call `wsUri` via `SdkConnection`, which is only created when `desktopSyncEnabled=true` |
| `startPerformance()` guard on `connection == null` warning may fire for local-only apps | Acceptable; no regression from pre-M4 since the warning already existed |
| Existing tests that hardcode `serverHost: 'host'` with no token | None found in test files; all test `DevLensConfig` constructions supply both |

**Rollback:** Each task is a self-contained commit. `git revert` of individual commits restores prior behavior. The only cross-task dependency is Task 4 consuming Task 1's `desktopSyncEnabled` getter — if Task 1 is reverted, Task 4 also breaks.

---

## Out-of-Scope (M4)

- SQLite database schema, initialization, storage, or query APIs
- Event persistence to any durable medium
- In-app inspector UI
- Desktop app changes
- Native Android/iOS changes
- New collectors
- Cross-isolate event routing
- Protocol changes (SessionHello/SessionAck session-ID mismatch — documented in M3 as deferred)
- Configuration serialization / JSON round-trip
