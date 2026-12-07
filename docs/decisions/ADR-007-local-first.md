# ADR-007: Local-First Architecture

**Date:** 2024-12-07
**Status:** Accepted

## Context

Developer tools often require an account or backend service for data storage, analytics, and collaboration. This creates friction for adoption, raises privacy concerns (debugging sessions may contain sensitive application data), and introduces a dependency on an external service that can experience downtime or be discontinued.

## Decision

DevLens operates entirely locally by default. The WebSocket server runs on the developer's machine. Session data is stored in SQLite on the developer's machine. No data is transmitted to any external service without explicit user action.

An optional cloud sync feature may be added in a future release as an opt-in, but the tool must be fully functional without it.

## Alternatives Considered

**Cloud-first:** Easier to build collaboration features and session sharing. However, requires an authentication system, a backend service, compliance with data privacy regulations for captured HTTP payloads (which may contain PII), and ongoing infrastructure costs. These are acceptable for a funded commercial product but represent significant overhead for an early open-source project.

**Hybrid (local default, cloud opt-in):** This is the direction for a future release. It preserves the local-first benefits while allowing teams to opt into sharing.

## Consequences

- No backend infrastructure to maintain in v1.
- No authentication system required in v1 (pairing serves as a lightweight local auth).
- Developers retain full control over their session data.
- Cross-machine session sharing requires manual export/import in v1.
- The architecture must be designed from the start to accommodate an optional cloud layer in the future (use repository interfaces, not direct storage calls).
