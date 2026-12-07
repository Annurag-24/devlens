# ADR-004: WebSocket Communication

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens requires a real-time, bidirectional communication channel between the mobile SDK running on a device (or simulator) and the desktop application. The channel must support high-frequency event streaming (100–500 events/second) and work reliably on both physical USB-connected and Wi-Fi-connected devices.

## Decision

Use WebSocket (RFC 6455) as the transport protocol. The desktop application hosts a WebSocket server on `localhost:8765` (default, configurable). The mobile SDK connects as a client. For physical devices, developers use ADB port forwarding (Android) or Xcode's device proxy to tunnel the connection over USB.

## Alternatives Considered

**HTTP polling:** Simple to implement but introduces latency and polling overhead. Not suitable for high-frequency real-time events.

**gRPC streaming:** Strongly typed, efficient binary protocol. However, gRPC requires HTTP/2, which adds complexity for local development and has limited tooling for debugging in the browser. Code generation adds contributor friction.

**USB/ADB direct:** Very low latency for Android, but doesn't generalize to iOS or simulators. Requires platform-specific tooling on the desktop side.

**Unix domain sockets:** Fast and simple for simulator connections, but do not work for physical devices over Wi-Fi and require different implementations per OS.

**MQTT:** Pub/sub model with broker is well-suited to IoT event streaming, but adds a broker dependency and is unnecessary complexity for a point-to-point developer tool.

## Consequences

- WebSocket is natively supported in Dart, Swift, and Kotlin with stable libraries.
- The JSON payload format makes events human-readable and easy to debug.
- Persistent connections reduce per-event overhead compared to HTTP.
- For physical Android devices, developers must run `adb reverse tcp:8765 tcp:8765` — this is documented in the getting-started guide.
- For physical iOS devices, Xcode's instrument transport or USB-over-Wi-Fi is used (documented separately).
- The 10MB payload limit per event is enforced at the protocol layer.
