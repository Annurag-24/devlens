# ADR-006: SQLite for Desktop Persistence

**Date:** 2024-12-07
**Status:** Accepted

## Context

The desktop application needs to persist session data — events, device metadata, and session history — across restarts. The storage must be fast enough to handle 500 events/second writes without blocking the UI, and simple enough to be embedded without external dependencies.

## Decision

Use SQLite via the Drift ORM for local persistence in the desktop application. Drift provides type-safe query generation, schema migrations, and reactive streams that integrate with Riverpod.

## Alternatives Considered

**Hive / Isar (NoSQL):** Fast write performance and simple key-value or document model. However, querying across events (filtering, search, timeline aggregation) benefits from relational structure and SQL. Isar is not yet stable on all Flutter desktop targets.

**PostgreSQL / MySQL:** Relational, powerful, but requires a running server process. This contradicts the local-first, zero-configuration design principle.

**In-memory only:** Simplest option, no persistence across restarts. Not acceptable since session review after app restart is a core feature.

**Flat files (JSON/NDJSON):** Simple to implement for export, but inefficient for querying and filtering. Would require building an in-memory index for search.

## Consequences

- SQLite is embedded and requires no separate installation.
- Drift provides compile-time query safety and handles migrations.
- The database is a single file on disk, easy to back up or delete.
- For very high event volumes, write batching may be needed to prevent I/O saturation — this is handled by Drift's batch insert API.
- Schema migrations must be maintained carefully as the event model evolves; Drift's migration system enforces this.
