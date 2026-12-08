# DevLens — Internal Beta Audit

**Date**: 2026-12-08  
**Scope**: Prompts 1–11 implementation review  
**Status**: BETA-READY with known limitations documented

---

## Test Coverage Summary

| Component | Tests | Status |
|---|---|---|
| devlens_protocol | 81 | All pass |
| sdks/flutter | 72 | All pass |
| sdks/android | 56 | All pass |
| sdks/ios | 21 | All pass |
| apps/desktop | 108 | All pass |
| **Total** | **338** | **All pass** |

New tests added in Prompt 11:
- `packages/devlens_protocol/test/compatibility/cross_sdk_compatibility_test.dart` — 11 tests: wire format contracts, all EventModule serializations, correlationId nullability, timestamp precision, payload nesting, session_hello/ack round-trips, determinism
- `apps/desktop/test/core/transport/transport_reliability_test.dart` — 12 tests: start/stop lifecycle, state transitions, double-start guard, oversized message guard, sendTo unknown client, dispose safety, message routing logic
- `apps/desktop/test/core/storage/data_correctness_test.dart` — 7 tests: schema version, all table presence, insert/retrieve, FK relationships, upsert, duplicate key
- `apps/desktop/test/core/pairing/pairing_security_test.dart` — 16 tests: token length/entropy, uniqueness, constant-time matching, expiry, used-token replay, immutability, state machine invariants
- `sdks/flutter/test/network/network_redaction_coverage_test.dart` — 15 tests: required header redaction list, case-insensitive matching, body truncation, binary detection

---

## Security Audit Findings

### PASS: Pairing token generation
- `Random.secure()` + 32 bytes → 64 hex chars (256 bits entropy)
- 50-token uniqueness sampled in tests — no collision
- `PairingToken.matches()` uses XOR accumulation + HMAC double-check for constant-time comparison

### PASS: Replay protection
- `consumeToken()` marks token as used; subsequent `validatePairing()` with same token fails
- Token is single-use: verified in `pairing_security_test.dart`

### PASS: Pairing window state machine
- `validatePairing()` requires state == `PairingState.open`
- `closePairingWindow()` clears `_currentToken` to null

### PASS: Message size limit
- `TransportServer._handleMessage` drops messages exceeding `config.maxPayloadBytes` (10 MB default) before JSON parsing
- Returns `ClientError` event; does not echo message content to logs

### PASS: Header redaction (Flutter SDK)
- 12 auth/credential headers redacted by default before serialization
- Case-insensitive comparison via `.toLowerCase()` on both sides
- Redaction applied on-device in `NetworkRedactor`, not post-transmission

### PASS: SQL injection prevention
- All desktop SQLite access uses parameterized queries (`?` placeholders, `whereArgs`)
- No string concatenation observed in repository layer
- `SqlNormalizer` in Flutter SDK uses regex substitution on the query string — it never re-executes; original query is captured read-only

### PASS: No pairing secrets in logs
- `generateToken()` logs only "Pairing token generated (expires in Xs)" — no token value
- `validatePairing()` logs "invalid token" / "expired token" without quoting the candidate value

### PASS: Session isolation
- Each session uses a unique UUIDv4 `sessionId` and `deviceId`
- `SessionRetentionService` deletes by `session_id` in a single transaction; active sessions are protected by status check

### PASS: Release build guard
- `DevLens.init()` checks `const bool.fromEnvironment('dart.vm.product')` and no-ops in release builds

### PASS: GitHub Actions supply-chain security
- All third-party actions pinned to full 40-char SHA in `release.yml` and `flutter_ci.yml`
- `contents: write` scoped to `create_release` job only

---

## Known Limitations (Beta)

### L1: Correlation context does not propagate across async gaps
Synchronous stack-based `withCorrelation()`/`withCorrelationAsync()` works for single-isolate code but drops context across `compute()`, isolate spawns, or Zone boundaries. All correlated events within the same `withCorrelationAsync` block are linked; async gaps produce separate correlation IDs.

### L2: SQL normalization is best-effort
`SqlNormalizer` uses regex substitution (not a full SQL parser). Edge cases in exotic SQL dialects may produce imprecise normalized forms. The original SQL is never modified or re-executed.

### L3: CPU usage metric unavailable
No public cross-platform Dart API exposes CPU time for the current isolate. `PerformanceMonitor` omits the CPU tile and shows `UnavailableMetricView`.

### L4: Bound SQL parameters never captured
`captureParameters = false` is the default and hard enforcement path. Query record shows normalized SQL only. Users who need parameter values must opt in and are warned about PII risks in the UI.

### L5: Android network capture requires OkHttp
`DevLensOkHttpInterceptor` only intercepts OkHttp-based requests. Direct `HttpURLConnection` or other HTTP clients are not captured. iOS network capture requires explicit `DevLensURLSessionDelegate` opt-in.

### L6: Desktop WebSocket server binds loopback only
By default `bindLoopbackOnly = true` → `127.0.0.1`. Remote device pairing over LAN requires changing this setting and ensuring firewall rules permit the port. The UI warns about this in the settings screen.

### L7: `db_schemas` table present but not covered by compatibility tests
Schema snapshotting uses a `db_schemas` table not yet exercised by the data correctness tests. It is exercised via `DatabaseCapture` integration flows in the demo app.

---

## Build Verification

| Platform | Build | Tests | Notes |
|---|---|---|---|
| macOS desktop (Flutter) | ✓ | ✓ | `flutter build macos --debug` |
| Android SDK (Kotlin) | ✓ | ✓ | `./gradlew build test` |
| iOS SDK (Swift) | ✓ | ✓ | `swift build && swift test` |
| Flutter SDK | ✓ | ✓ | `flutter pub get && flutter test` |
| Protocol package | ✓ | ✓ | `dart test` |

---

## CI Changes

`flutter_ci.yml` updated:
- Added `timeout-minutes` to all jobs (15–30 min)
- Pinned `dart-lang/setup-dart` and `subosito/flutter-action` to SHA
- Added `flutter_sdk_checks` job covering `sdks/flutter` analyze + test

---

## Beta Readiness Verdict

DevLens is ready for internal beta distribution with the following scope:
- **macOS desktop app** (primary inspector UI)
- **Flutter SDK** (network, logs, database, performance capture)
- **Android SDK** (network via OkHttp, logs, performance basics)
- **iOS SDK** (network via URLSession delegate, logs, performance basics)

The platform is not suitable for public release until: (a) end-to-end tested against real devices in-process, (b) L1 async correlation limitation is surfaced in the SDK documentation for all platforms, and (c) the iOS SDK has been reviewed by an iOS security engineer for App Transport Security compliance.
