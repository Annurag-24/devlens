# ADR-005: Shared Event Protocol

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens has three SDKs (Flutter, iOS, Android) and a desktop application that must all agree on the structure of transmitted events. Without a shared specification, each SDK risks drifting in its serialization, leading to parsing errors and version-specific bugs in the desktop app.

## Decision

Define a single versioned event protocol in `packages/devlens_protocol` (a pure Dart package) and in `protocol/schemas/event_envelope.json` (a JSON Schema). The Dart package provides:
- `EventEnvelope` — the shared envelope model
- `EventModule` — enum of supported modules
- `ProtocolVersion` — version parsing and compatibility checking
- `EventSerializer` — JSON serialization / deserialization
- `EventValidator` — envelope validation

iOS and Android native SDKs implement the same envelope structure independently in their respective languages, validated against the shared JSON Schema.

## Alternatives Considered

**Protocol Buffers (protobuf):** Strongly typed, compact binary format. Requires a `.proto` file and code generation in three languages. Adds toolchain complexity and makes manual debugging harder (binary format). Not worth the overhead for a local dev tool where human-readable JSON is more useful.

**Each SDK defines its own format:** Simplest for SDK authors but shifts the interoperability burden entirely to the desktop app, which must maintain per-SDK parsing paths. This becomes unmaintainable as the number of SDKs grows.

**OpenAPI spec:** Well-suited for HTTP REST APIs but awkward for event-driven WebSocket streams.

## Consequences

- Protocol changes require updating `devlens_protocol` and the JSON Schema together.
- The Dart `devlens_protocol` package can be used directly by the desktop app and Flutter SDK.
- iOS and Android SDKs must be manually kept in sync with the JSON Schema — this is enforced by the shared schema definition and CI validation.
- The package is published with `publish_to: none` for now; it will be published to pub.dev when the Flutter SDK is released.
