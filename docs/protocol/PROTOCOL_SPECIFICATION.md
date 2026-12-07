# Protocol Specification

**Protocol Version:** 1.0.0
**Date:** 2024-12-07

---

## 1. Overview

The DevLens protocol defines the message format and session lifecycle for communication between the mobile SDK and the desktop application over a local WebSocket connection. The protocol is transport-agnostic but currently uses WebSocket with JSON payloads.

---

## 2. Event Envelope

All messages use a common envelope structure.

```json
{
  "protocolVersion": "1.0.0",
  "sessionId": "550e8400-e29b-41d4-a716-446655440000",
  "deviceId": "iPhone15-Pro-arm64",
  "eventId": "7f3e1234-5a6b-4c7d-8e9f-0a1b2c3d4e5f",
  "correlationId": "req-abc-123",
  "module": "network",
  "eventType": "network.request.start",
  "timestamp": "2024-06-15T08:30:00.000Z",
  "payload": {
    "url": "https://api.example.com/users",
    "method": "GET",
    "headers": {
      "Authorization": "[REDACTED]",
      "Accept": "application/json"
    }
  }
}
```

### Field definitions

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `protocolVersion` | string | Yes | Semver string of the protocol version (`MAJOR.MINOR.PATCH`) |
| `sessionId` | string | Yes | UUIDv4 assigned at session establishment |
| `deviceId` | string | Yes | Stable identifier for the connected device |
| `eventId` | string | Yes | UUIDv4 unique to this event |
| `correlationId` | string | No | Links related events (e.g., request and response) |
| `module` | string | Yes | One of: `network`, `logs`, `database`, `performance`, `device`, `session`, `system` |
| `eventType` | string | Yes | Dot-notation type, e.g. `network.request.start` |
| `timestamp` | string | Yes | ISO 8601 UTC datetime |
| `payload` | object | Yes | Module-specific data |

---

## 3. Session Identification

A session is established per connection. The desktop application assigns a `sessionId` (UUIDv4) when a device connects and communicates it in `session.hello`. The SDK includes this `sessionId` in all subsequent events.

Sessions are stored in SQLite and persist after the connection ends.

---

## 4. Device Identification

The `deviceId` is a stable string identifying the physical device or simulator. Recommended format: `{Platform}-{Model}-{Architecture}`, e.g., `iOS-iPhone15Pro-arm64` or `Android-Pixel8-arm64`. The SDK generates this once and persists it.

---

## 5. Connection Lifecycle

```
SDK                              Desktop
 |                                  |
 |---- WS Connect ----------------> |
 |                                  |
 | <--- session.hello ------------- |
 |      { sessionId, protocolVersion, desktopVersion }
 |                                  |
 |---- session.ack ----------------> |
 |      { deviceId, sdkVersion, platform, appVersion }
 |                                  |
 |<==== Bidirectional events ======>|
 |                                  |
 |---- session.end ----------------> |   (graceful)
 |                                  |
 | X (connection closed)            |
```

### session.hello (desktop → SDK)

```json
{
  "protocolVersion": "1.0.0",
  "sessionId": "550e8400-e29b-41d4-a716-446655440000",
  "deviceId": "desktop",
  "eventId": "...",
  "module": "session",
  "eventType": "session.hello",
  "timestamp": "2024-06-15T08:30:00.000Z",
  "payload": {
    "desktopVersion": "0.1.0",
    "protocolVersion": "1.0.0"
  }
}
```

### session.ack (SDK → desktop)

```json
{
  "protocolVersion": "1.0.0",
  "sessionId": "550e8400-e29b-41d4-a716-446655440000",
  "deviceId": "iPhone15-Pro-arm64",
  "eventId": "...",
  "module": "session",
  "eventType": "session.ack",
  "timestamp": "2024-06-15T08:30:00.001Z",
  "payload": {
    "sdkVersion": "0.1.0",
    "platform": "ios",
    "appVersion": "2.3.1",
    "appBundleId": "com.example.app"
  }
}
```

---

## 6. Protocol Versioning

Protocol versions follow semantic versioning:

- **Major:** Breaking change — fields removed or type changed. Incompatible clients must reject the connection.
- **Minor:** Additive change — new optional fields. Backward compatible.
- **Patch:** Documentation or tooling fix. No wire format change.

Compatibility rule: a client and server with the same `MAJOR` version are compatible, regardless of `MINOR` and `PATCH`.

The desktop application rejects connections from SDKs with a different major version and sends a `session.error` event explaining the version mismatch.

---

## 7. Error Handling

```json
{
  "protocolVersion": "1.0.0",
  "sessionId": "550e8400-e29b-41d4-a716-446655440000",
  "deviceId": "desktop",
  "eventId": "...",
  "module": "system",
  "eventType": "system.error",
  "timestamp": "2024-06-15T08:30:00.000Z",
  "payload": {
    "code": "PROTOCOL_VERSION_MISMATCH",
    "message": "SDK protocol version 2.0.0 is incompatible with desktop version 1.0.0",
    "fatal": true
  }
}
```

Error codes:

| Code | Description |
|------|-------------|
| `PROTOCOL_VERSION_MISMATCH` | Incompatible major versions |
| `INVALID_ENVELOPE` | Envelope failed schema validation |
| `PAYLOAD_TOO_LARGE` | Payload exceeds 10MB limit |
| `UNKNOWN_MODULE` | Module name not recognized |
| `SESSION_REJECTED` | Pairing failed or session refused |

---

## 8. Reconnection

The SDK implements exponential backoff reconnection:

- Initial delay: 1 second
- Backoff multiplier: 2×
- Maximum delay: 30 seconds
- Maximum attempts: unlimited

The session is considered resumed when the same `deviceId` reconnects within 60 seconds. After 60 seconds, a new session is started.

---

## 9. Event Sequencing

Events include a UTC `timestamp` for ordering. The desktop application uses `timestamp` for display ordering. `eventId` provides deduplication.

There is no guaranteed delivery order over WebSocket. The desktop app orders events by `timestamp` within a session.

---

## 10. Acknowledgements

The protocol does not use per-event acknowledgements. The WebSocket transport provides reliable ordered delivery within a connection. For events that require confirmation (e.g., DB query responses), the `correlationId` field links the response to the request.

---

## 11. Backpressure

The SDK monitors its outgoing queue depth. If the queue exceeds 1000 events, the SDK:

1. Emits a `system.backpressure` event with `{"queueDepth": N}`
2. Drops the lowest-priority events (performance metrics first, then logs, then network, never session events)

The desktop application does not apply backpressure to the SDK.

---

## 12. Payload Size

Maximum payload size is 10MB per event. The SDK truncates response bodies beyond this limit and sets `"truncated": true` in the payload.

---

## 13. Schema Evolution

New fields may be added to the payload of any event type in minor versions. Consumers must ignore unknown fields. Consumers must not add required fields in patch versions.

The JSON schema for the event envelope is in `protocol/schemas/event_envelope.json`.
