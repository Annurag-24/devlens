# Known Limitations

This document lists the known limitations of DevLens at the internal beta milestone. Each item includes its impact, the reason for the limitation, and a workaround where available.

---

## L1: Correlation context does not propagate across async gaps

**Impact**: Low — affects correlated event linking only  
**Detail**: `withCorrelation()` and `withCorrelationAsync()` use a synchronous Zone-stack to track the current correlation ID. The ID propagates through synchronous code and `await` chains within the same isolate, but is lost across:
- `compute()` / `Isolate.spawn()`
- Dart Zone boundaries set by third-party packages
- Timer callbacks initiated outside a correlation block

**Workaround**: Structure correlated work as a single async call chain. For multi-isolate workflows, pass the correlation ID explicitly as a parameter.

---

## L2: SQL normalization is best-effort

**Impact**: Low — cosmetic  
**Detail**: The `SqlNormalizer` uses regex substitution to strip literal values from SQL for display. It is not a full SQL parser and may produce imprecise normalized forms for complex DDL, stored procedure syntax, or multi-statement queries.

The original SQL is never re-executed or modified. Normalization is applied only to the string stored in `DatabaseQueryRecord.normalizedSql`.

**Workaround**: Review `rawSql` (when `captureParameters = true`) or accept minor normalization artifacts in the display.

---

## L3: CPU usage metric unavailable

**Impact**: Low — missing metric tile  
**Detail**: No public cross-platform Dart API provides CPU time for the current process or isolate. The Performance screen shows a "CPU — unavailable on this platform" tile instead.

**Workaround**: Use native profilers (Android Profiler, Xcode Instruments) for CPU analysis.

---

## L4: Bound SQL parameters not captured by default

**Impact**: None — by design  
**Detail**: `captureParameters` defaults to `false` in `DatabaseCaptureConfig`. Bound parameter values are never transmitted to the desktop regardless of this setting, as a privacy-safe default.

Enabling `captureParameters = true` logs parameter types and counts but not values. The UI warns that enabling this may expose PII.

**Workaround**: Review query patterns in normalized SQL view. Enable parameter capture explicitly for development-time debugging only.

---

## L5: Android network capture requires OkHttp

**Impact**: Medium — scope limitation  
**Detail**: `DevLensOkHttpInterceptor` intercepts only requests made through OkHttp or Retrofit (which uses OkHttp). Requests made via `HttpURLConnection`, `Volley`, or other HTTP clients are not captured.

**Workaround**: Migrate HTTP calls to OkHttp, or add a custom interceptor for other clients.

---

## L6: iOS network capture is opt-in per URLSession

**Impact**: Medium — requires app modification  
**Detail**: The iOS SDK does not use method swizzling. Each `URLSession` instance must be initialized with `DevLensURLSessionDelegate` as its delegate to participate in capture. Sessions created before SDK initialization are not captured.

**Workaround**: Initialize DevLens before creating URLSession instances. Use the shared session helper provided by the SDK.

---

## L7: Desktop WebSocket server binds loopback only by default

**Impact**: Low — LAN pairing requires explicit opt-in  
**Detail**: `TransportConfig.bindLoopbackOnly = true` limits the WebSocket server to `127.0.0.1`. Physical device pairing over LAN requires:
1. Setting `bindLoopbackOnly = false` in desktop settings
2. Configuring the device's firewall to allow the DevLens port (default 8765)

**Workaround**: Use the Settings screen → Server section → "Bind to all interfaces" toggle.

---

## L8: Session retention is per-session, not per-event

**Impact**: Low — storage housekeeping  
**Detail**: `SessionRetentionService` deletes entire sessions (all events cascade-deleted) once the session count exceeds the configured limit. Individual old events within a retained session are not pruned. For long-running sessions with high event volume, storage usage grows until the session ends.

**Workaround**: Reduce `maxNetworkRequestsPerSession`, `maxLogEntriesPerSession`, etc. in settings to cap per-session event storage.

---

## L9: No end-to-end tests against real devices

**Impact**: High — integration gap  
**Detail**: All tests run in-process with in-memory databases. No automated test exercises the full pairing flow, WebSocket handshake, or event delivery from a real mobile device.

**Workaround**: Manual testing required before each beta release. The demo app (`apps/demo_apps/flutter_demo`) is the reference integration target.

---

## L10: Windows desktop build is untested

**Impact**: Medium — platform gap  
**Detail**: The desktop app targets macOS and Windows. CI only builds for macOS. Windows compatibility has not been verified.

**Workaround**: Manual build test on Windows before the first Windows beta release.
