# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Persistent desktop settings via `shared_preferences` — theme, port, retention, capture defaults all survive restart
- First-run onboarding flow (5-step `PageView`) with platform-specific SDK setup snippets and auto-detected local IP
- Session retention service: cascade-delete across all 12 tables in a single transaction; enforces `maxRetainedSessions` limit
- Database maintenance service: WAL checkpoint, `PRAGMA optimize`, integrity check; explicit-only `VACUUM` (never on startup)
- `ConnectionDiagnostics` provider — server state, connected client count, active session count
- `AppRoutes.onboarding` route with GoRouter redirect that sends first-time users through onboarding before the shell
- Three GitHub Actions workflows: `flutter_ci.yml` (expanded to include tests + native SDKs), `release.yml` (tag-triggered macOS build + draft release), `code-quality.yml` (format, analyze, lint, iOS build check on PRs)
- `docs/security.md` — full security model reference
- Updated README with accurate feature list, quick start, architecture overview, and security summary

## [0.1.0-alpha.9] — Database Inspector

### Added
- Monorepo structure with apps, sdks, packages, protocol, core, plugins directories
- Flutter desktop application shell (macOS, Windows) with sidebar navigation and theme system
- `devlens_protocol` Dart package: EventEnvelope, EventModule, ProtocolVersion, EventSerializer, EventValidator
- JSON schema for EventEnvelope (protocol/schemas/event_envelope.json)
- Architecture documentation: system architecture, protocol spec, security architecture, product specification
- Architecture Decision Records: ADR-001 through ADR-009
- GitHub Actions CI: format, analyze, test, macOS build, license scan
- Engineering standards: README, CONTRIBUTING, SECURITY, CODE_OF_CONDUCT, LICENSE, .editorconfig, .gitignore
