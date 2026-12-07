# ADR-008: Security and Release-Build Safeguards

**Date:** 2024-12-07
**Status:** Accepted

## Context

Developer debugging SDKs are routinely left in production builds accidentally, exposing internal application behavior, database contents, and API credentials to anyone who can intercept the local network or run a port scanner. This is a known vulnerability pattern across the industry (Charles Proxy bypass, Flipper SDK leaks).

## Decision

Implement the following safeguards:

1. **Compile-time guard:** The SDK's initialization function uses an `assert` block that evaluates to no-op in release mode. This is enforced in Dart/Flutter via `assert(() { _doInit(); return true; }())`.
2. **Runtime guard:** The SDK checks `kReleaseMode` (Flutter), `#if DEBUG` (iOS), and `BuildConfig.DEBUG` (Android) and silently no-ops all operations in production.
3. **Explicit registration:** Databases must be explicitly registered with the SDK. No automatic discovery of databases.
4. **Sensitive header redaction:** The SDK redacts known sensitive headers by default.
5. **Localhost binding:** The WebSocket server binds to `127.0.0.1` only. It never listens on `0.0.0.0`.
6. **Pairing required:** Connections without a valid session token are rejected (after the initial pairing flow).

## Alternatives Considered

**Documentation only (trust the developer):** Insufficient. Developers routinely miss cleanup steps under deadline pressure. Automated prevention is more reliable than documentation.

**Linter rule that flags SDK import in release targets:** A good supplementary measure but not a primary safeguard. Linter rules are bypassable.

**Publish separate `devlens_debug` package:** Forces an explicit dev-only dependency declaration. This is a good complementary approach for the Flutter SDK and will be evaluated for `pubspec.yaml` placement guidance.

## Consequences

- The SDK cannot be accidentally activated in production builds.
- If a developer calls `DevLens.init()` in release mode, it fails silently — this is intentional to avoid crashing production apps.
- The release safeguard should be clearly documented so developers understand why DevLens appears to do nothing when testing a release build.
- Testing the safeguard itself requires a release build test in CI — this will be added when the Flutter SDK is implemented.
