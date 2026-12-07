# ADR-009: Plugin Architecture

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens will ship with five built-in inspector modules (network, logs, database, performance, device). Over time, the community may want to add modules for frameworks not covered by the core (e.g., GraphQL tracing, Bloc state inspector, Firebase Inspector). The architecture must support extensibility without requiring changes to the core desktop app or protocol.

## Decision

Define a formal plugin API in `packages/devlens_plugin_api`. All built-in modules will be implemented against this API as first-party plugins. The contract will stabilize with the v1.0 release.

A plugin provides:
- An `EventModule` identifier (registered in the protocol's `module` enum)
- An `EventHandler` that receives `EventEnvelope` objects for its module
- A Flutter widget (`InspectorPanel`) that renders the inspector UI
- Optional SDK-side interceptor instructions (documented, not enforced by the API)

The desktop app discovers plugins through a registration mechanism at startup, not reflection or dynamic loading.

## Alternatives Considered

**No plugin system (fork and modify):** Simplest approach, but it forces community members to fork the entire repository to add modules. This fragments the community and makes upstream merging difficult.

**Dynamic library loading (native plugins):** Maximum flexibility but significant security and stability risk. A poorly written plugin can crash the entire desktop app. This is deferred to a future version with sandboxed plugins.

**Dart package-based plugins with pub.dev discovery:** Each plugin is a pub.dev package that the user adds to a local configuration. This is the direction for v2 — the API is designed to support this pattern, but the registry and configuration UI are not built in v1.

## Consequences

- Built-in modules validate the plugin API from day one, ensuring the contract is real and usable.
- Community plugins can be developed and tested before the registry is built.
- The `devlens_plugin_api` package must be versioned carefully; breaking changes require a major version bump and migration guidance.
- In v1, plugins are statically registered at build time — no hot-loading of community plugins.
- The plugin API is a public contract and must be treated with the same care as the protocol specification.
