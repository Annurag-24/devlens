# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Monorepo structure with apps, sdks, packages, protocol, core, plugins directories
- Flutter desktop application shell (macOS, Windows) with sidebar navigation and theme system
- `devlens_protocol` Dart package: EventEnvelope, EventModule, ProtocolVersion, EventSerializer, EventValidator
- JSON schema for EventEnvelope (protocol/schemas/event_envelope.json)
- Architecture documentation: system architecture, protocol spec, security architecture, product specification
- Architecture Decision Records: ADR-001 through ADR-009
- GitHub Actions CI: format, analyze, test, macOS build, license scan
- Engineering standards: README, CONTRIBUTING, SECURITY, CODE_OF_CONDUCT, LICENSE, .editorconfig, .gitignore
