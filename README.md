# DevLens

**DevLens** is an open-source mobile application debugging and inspection platform for Flutter, iOS, and Android. It provides a unified desktop interface for inspecting network traffic, application logs, databases, performance metrics, and device state — all locally, with no mandatory cloud backend.

## Status

> **Early development.** Foundation phase only — application shell and protocol are established. Inspector modules are not yet implemented.

## Platforms

| Platform | Desktop | Mobile SDK |
|----------|---------|------------|
| macOS | Supported | — |
| Windows | Supported | — |
| Flutter | — | Planned |
| iOS (Swift) | — | Planned |
| Android (Kotlin) | — | Planned |

## Architecture Overview

```
devlens/
  apps/desktop/          # Flutter desktop application (macOS, Windows)
  sdks/                  # Native mobile SDKs (Flutter, iOS, Android)
  packages/
    devlens_protocol/    # Shared event protocol (platform-independent Dart)
    devlens_flutter/     # Flutter SDK wrapper
    devlens_plugin_api/  # Plugin system API
  protocol/schemas/      # JSON schemas for event envelope
  core/                  # Shared infrastructure (transport, storage, session)
  plugins/               # Inspector module plugins
  docs/                  # Architecture docs, protocol spec, ADRs
```

DevLens uses a **local WebSocket connection** between the desktop app and the mobile SDK. No internet connection is required. Events flow through a versioned JSON protocol defined in `packages/devlens_protocol`.

## Quick Start

### Desktop Application

Requirements: Flutter 3.47+, macOS 13+ or Windows 10+

```bash
cd apps/desktop
flutter pub get
flutter run -d macos
```

### Protocol Package

```bash
cd packages/devlens_protocol
dart pub get
dart test
```

## Repository Structure

| Directory | Contents |
|-----------|----------|
| `apps/desktop` | Flutter desktop app — shell, navigation, theme |
| `apps/demo_apps` | Demo mobile apps for testing SDKs |
| `sdks/flutter` | Flutter mobile SDK (planned) |
| `sdks/ios` | Swift iOS SDK (planned) |
| `sdks/android` | Kotlin Android SDK (planned) |
| `packages/devlens_protocol` | Shared event envelope, serialization, validation |
| `packages/devlens_flutter` | Flutter SDK package (planned) |
| `packages/devlens_plugin_api` | Plugin system contract (planned) |
| `protocol/schemas` | JSON Schema definitions |
| `core` | Shared transport, storage, session infrastructure |
| `plugins` | Modular inspector plugins |
| `docs` | Architecture, protocol, security, ADRs |
| `integration_tests` | Cross-component integration tests |
| `benchmarks` | Performance benchmarks |

## Documentation

- [Product Specification](docs/PRODUCT_SPECIFICATION.md)
- [System Architecture](docs/architecture/SYSTEM_ARCHITECTURE.md)
- [Protocol Specification](docs/protocol/PROTOCOL_SPECIFICATION.md)
- [Security Architecture](docs/security/SECURITY_ARCHITECTURE.md)
- [Architecture Decision Records](docs/decisions/)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for branch naming, commit conventions, testing requirements, and ADR process.

## License

Apache 2.0 — see [LICENSE](LICENSE).
