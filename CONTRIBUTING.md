# Contributing to DevLens

Thank you for your interest in contributing to DevLens. This document describes the process and standards for contributing.

## Getting Started

1. Fork the repository and clone your fork
2. Install dependencies: Flutter 3.47+, Dart 3.13+, Xcode 15+ (for iOS/macOS), Android SDK 34+
3. Run `flutter pub get` in `apps/desktop` and `dart pub get` in `packages/devlens_protocol`
4. Verify the setup: `dart test` in `packages/devlens_protocol` should pass

## Branch Naming

| Prefix | Purpose |
|--------|---------|
| `feat/` | New features |
| `fix/` | Bug fixes |
| `chore/` | Maintenance, dependency updates, tooling |
| `docs/` | Documentation only |
| `perf/` | Performance improvements |
| `refactor/` | Code restructuring without behavior change |
| `test/` | Test additions or fixes |

Examples: `feat/network-inspector`, `fix/websocket-reconnect`, `docs/adr-010`

## Commit Conventions

DevLens uses [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <short description>

[optional body]

[optional footer(s)]
```

Types: `feat`, `fix`, `chore`, `docs`, `perf`, `refactor`, `test`, `ci`

Scopes: `desktop`, `protocol`, `sdk-flutter`, `sdk-ios`, `sdk-android`, `core`, `plugin-network`, `plugin-logs`, etc.

Examples:
```
feat(desktop): add network inspector panel
fix(protocol): handle malformed event envelope gracefully
docs(adr): add ADR-010 for state management choice
```

**Rules:**
- Subject line: imperative mood, lowercase, no trailing period, ≤72 characters
- Body: explain *why*, not *what*
- No AI tool references in commits or PR descriptions

## Pull Request Process

1. Open a draft PR early for visibility on significant changes
2. Ensure all CI checks pass before requesting review
3. Keep PRs focused — one logical change per PR
4. Update relevant documentation in the same PR
5. Add or update tests for any behavioral change
6. For new features, include a brief description of how to test manually

## Code Style

### Dart / Flutter
- Follow `dart format` output — do not override formatter decisions
- Run `flutter analyze --fatal-infos` before committing
- Feature-first modular structure: `features/<name>/presentation/`, `features/<name>/domain/`, `features/<name>/data/`
- Prefer composition over inheritance
- No `dynamic` unless genuinely required; prefer typed APIs
- Prefer `final` for all locals and fields that do not change
- Sealed classes for exhaustive state modeling

### Swift
- Follow Apple's Swift API Design Guidelines
- Use `guard` for early exits
- Prefer `struct` over `class` for value types
- Protocols for testability

### Kotlin
- Follow the official Kotlin coding conventions
- Use `data class` for model types
- Prefer `sealed class` for state
- Coroutines for async operations

## Testing Requirements

| Component | Requirement |
|-----------|-------------|
| `devlens_protocol` | All public API must have unit tests |
| `apps/desktop` | Navigation and routing unit tests; widget tests for non-trivial widgets |
| `sdks/flutter` | Unit tests for all SDK public API |
| `sdks/ios` | XCTest unit tests for SDK public API |
| `sdks/android` | JUnit tests for SDK public API |

Run tests:
```bash
# Protocol package
cd packages/devlens_protocol && dart test

# Desktop app tests
cd apps/desktop && flutter test
```

## Architecture Decision Records

Significant architectural changes require an ADR. Create a new file at `docs/decisions/ADR-NNN-title.md` using the template:

```markdown
# ADR-NNN: Title

**Date:** YYYY-MM-DD
**Status:** Proposed | Accepted | Deprecated | Superseded by ADR-NNN

## Context
...

## Decision
...

## Alternatives Considered
...

## Consequences
...
```

ADRs that change accepted decisions must update the superseded ADR's status.

## Dependency Policy

- Do not add new dependencies without discussion in a GitHub issue first
- Prefer packages with a track record in the Flutter/Dart ecosystem
- All dependencies must be compatible with Apache 2.0

## Documentation Requirements

- Public API in `devlens_protocol` must have dartdoc comments
- New features must include a brief doc update in the relevant `docs/` section
- Breaking protocol changes require a protocol spec update and version bump
