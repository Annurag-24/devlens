# ADR-001: Monorepo Architecture

**Date:** 2024-12-07
**Status:** Accepted

## Context

DevLens consists of multiple interconnected components: a Flutter desktop application, mobile SDKs for Flutter/iOS/Android, a shared protocol package, documentation, and CI/CD. These components have tight coupling at the protocol layer but independent release cycles. The team needs a structure that enables co-development without creating version drift between components that must stay in sync.

## Decision

Host all components in a single GitHub monorepo with clear directory boundaries for each component. Each package (e.g., `packages/devlens_protocol`) remains independently versioned and publishable, but is developed and tested together.

## Alternatives Considered

**Separate repositories per component:** Easier to manage per-component permissions and release cadence, but creates overhead when making protocol changes that span the desktop app and multiple SDKs. Cross-repo pull requests are harder to review and test atomically.

**Separate repos with a Git submodule for the protocol:** Keeps SDK repos independent but introduces submodule management complexity and version pinning friction for contributors.

## Consequences

- Protocol changes, desktop changes, and SDK changes can be made in a single PR, ensuring consistency.
- CI can validate cross-component compatibility in one pipeline.
- Repository grows over time; contributors must clone the entire repo even if they only contribute to one SDK.
- Clear `CODEOWNERS` and directory-scoped CI paths will be needed to keep reviews focused.
