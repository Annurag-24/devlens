# Security Architecture

**Version:** 1.0
**Date:** 2024-12-07

---

## 1. Security Principles

1. **Local-only by default.** The WebSocket server binds to `127.0.0.1`. No data leaves the developer's machine without explicit user action.
2. **Defense in depth.** Even within a local network, connections require a pairing step.
3. **SDK excluded from production.** The DevLens SDK must not be compilable into release builds without an explicit developer opt-in that generates a compiler warning.
4. **Minimal data retention.** Sessions are stored locally. No telemetry is sent to any third party.
5. **Sensitive data redaction.** The SDK and desktop app redact known sensitive headers and fields by default.

---

## 2. Pairing Architecture

Pairing establishes a trust relationship between the desktop app and a specific mobile application.

```
Desktop App                    Mobile App
     |                              |
     | 1. Generate pairing code     |
     |    (6-digit, 60s TTL)        |
     |                              |
     | 2. Display QR code / code    |
     |                              |
     |    3. Developer scans / enters code
     |                              |
     | <--- pairing.request ------- |
     |      { code, deviceId, appId }
     |                              |
     | 4. Validate code             |
     |    Issue session token       |
     |                              |
     | ---- pairing.accept -------> |
     |      { sessionToken, sessionId }
     |                              |
     | <==== Authenticated session ==>
```

Pairing codes are 6-character alphanumeric, generated with a cryptographically secure random source. They expire after 60 seconds and are single-use.

Session tokens are 256-bit random values, generated per session, stored in memory only on the desktop side. The SDK sends the token in the WebSocket handshake headers for session resumption within the reconnection window.

---

## 3. Authentication

After pairing, all subsequent connections from the same device include the session token in the WebSocket `Authorization` header:

```
Authorization: DevLens-Token <base64-encoded-token>
```

The desktop app validates the token before accepting any events. Invalid tokens receive a `session.error` with code `SESSION_REJECTED` and the connection is closed.

For the initial connection (before pairing), the SDK connects without a token and proceeds through the pairing flow.

---

## 4. TLS Requirements

**v1.0:** TLS is not required for `localhost` connections. Local loopback traffic does not traverse the network stack exposed to other processes in a meaningful way on modern OS implementations.

**v1.1 (planned):** Optional TLS using a locally-generated self-signed certificate for LAN connections (non-localhost scenarios). The certificate fingerprint is included in the QR pairing code so the SDK can pin it.

The desktop app will not accept unencrypted LAN connections in LAN mode.

---

## 5. Token Lifecycle

| Event | Action |
|-------|--------|
| Session created (pairing) | New 256-bit token generated and stored in-memory |
| App disconnects | Token kept for 60s reconnection window |
| Reconnection window expires | Token destroyed |
| User clicks "Disconnect" | Token destroyed immediately |
| Desktop app quits | All tokens destroyed |

Tokens are never written to disk. They exist only in process memory.

---

## 6. Sensitive Data Redaction

The SDK automatically redacts the values of the following HTTP headers:

- `Authorization`
- `Cookie`
- `Set-Cookie`
- `X-API-Key`
- `X-Auth-Token`
- `Proxy-Authorization`

Redacted values are replaced with `[REDACTED]`. The header name is preserved so developers can see that the header was present.

The desktop app applies a secondary redaction pass on receipt for defense in depth.

Developers can configure additional redaction patterns in the SDK initialization:

```dart
DevLens.init(
  redactHeaders: ['X-Custom-Secret'],
  redactPayloadPaths: ['$.user.password', '$.card.number'],
);
```

---

## 7. Release Build Safeguards

The Flutter SDK uses conditional compilation to prevent inclusion in release builds:

```dart
// devlens_flutter/lib/src/devlens.dart
class DevLens {
  static void init({...}) {
    assert(() {
      _doInit();
      return true;
    }(), 'DevLens.init() must only be called in debug builds');
  }
}
```

Additionally, the SDK checks `kReleaseMode` at runtime and no-ops all operations in release mode:

```dart
if (kReleaseMode) {
  debugPrint('[DevLens] WARNING: DevLens is a no-op in release mode');
  return;
}
```

For native SDKs, `#if DEBUG` guards (iOS) and `BuildConfig.DEBUG` checks (Android) are used.

---

## 8. Database Inspection Permissions

The SDK requires explicit developer registration of databases to inspect:

```dart
DevLens.registerDatabase('main', database: myDatabase);
```

Unregistered databases cannot be inspected. This prevents accidental exposure of sensitive data stores.

The desktop app performs read-only queries only. Write operations from the inspector are not supported in v1.

---

## 9. Session Retention

Sessions are stored in SQLite on the developer's machine. No automatic expiry is applied — the developer manages session history through the UI.

Export is a manual action — sessions are not synced or transmitted automatically.

---

## 10. Export Security

Exported sessions are JSON files containing all captured events, including HTTP request/response bodies. Before export, the user is shown a warning if sensitive data may be present.

The SDK adds a `sensitiveDataWarning` flag to the session metadata if redacted headers were encountered during the session.

---

## 11. Threat Model

| Threat | Likelihood | Impact | Mitigation |
|--------|-----------|--------|-----------|
| Another local process reads WebSocket traffic | Low | High | localhost binding; session tokens |
| SDK accidentally shipped in release build | Medium | High | `kReleaseMode` guard; `assert` block |
| Session export shared unintentionally | Medium | Medium | Export warning; redaction by default |
| Malicious QR code tricks developer into connecting to rogue server | Low | Medium | QR code embeds expected server fingerprint (v1.1) |
| Session token stolen from memory | Very low | High | Tokens in memory only; short lifetime |
| SQL injection via inspector query | Low | Medium | Read-only mode; parameterized queries |
| LAN attacker connects to WebSocket | Low (requires LAN access) | High | TLS + certificate pinning in LAN mode (v1.1) |

The primary threat surface is accidental data leakage through export files, which is mitigated by redaction and user warnings. The SDK-in-production risk is mitigated by compilation guards.
