# DevLens

**DevLens** is an open-source, local-first mobile application debugging and inspection platform for Flutter, iOS, and Android.

It provides a unified desktop interface for inspecting network traffic, application logs, database queries, performance metrics, and device state — in real time, with no mandatory cloud backend.

## Status

> **Alpha.** Core inspector modules are implemented and working. SDKs for Flutter, Android (Kotlin), and iOS (Swift) are available. Production hardening is ongoing.

## Platforms

| Platform | Desktop | Mobile SDK |
|----------|---------|------------|
| macOS | Supported | — |
| Windows | Supported (builds, untested) | — |
| Flutter | — | Available (`sdks/flutter`) |
| iOS (Swift) | — | Available (`sdks/ios`) |
| Android (Kotlin) | — | Available (`sdks/android`) |

## Features

- **Network Inspector** — Capture HTTP/HTTPS requests and responses with full headers, bodies, and timing. Auth headers and cookies are redacted by default.
- **Log Inspector** — Structured log capture with level filtering, search, and stack trace display.
- **Database Inspector** — SQLite query monitoring with schema browsing, slow query detection, and query history.
- **Performance Inspector** — Flutter frame timing, memory usage, and app startup metrics with custom charts.
- **Device Inspector** — Device metadata, OS version, app info, and connection state.
- **Session Timeline** — Unified chronological view of all events across all inspectors.
- **Session Export** — Export any session as a structured JSON file for offline analysis.

## Quick Start

### Desktop App

```bash
git clone https://github.com/devlens/devlens.git
cd devlens/apps/desktop
flutter pub get
flutter run -d macos
```

Requirements: Flutter 3.47.9, Dart 3.13.7, macOS 12+.

### Flutter SDK

```yaml
# pubspec.yaml
dependencies:
  devlens_flutter: ^0.1.0
```

```dart
import 'package:devlens_flutter/devlens_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DevLens.init(
    host: '192.168.1.x',  // Your desktop IP
    port: 8765,
  );
  runApp(const MyApp());
}
```

### Android SDK (Kotlin)

```kotlin
// Application.onCreate()
DevLensAndroid.init(
    context = this,
    config = DevLensConfig(
        host = "192.168.1.x",
        port = 8765,
    )
)
```

### iOS SDK (Swift)

```swift
// AppDelegate.application(_:didFinishLaunchingWithOptions:)
DevLens.shared.initialize(
    config: DevLensConfig(
        host: "192.168.1.x",
        port: 8765
    )
)
```

## Architecture

```
devlens/
  apps/
    desktop/            # Flutter desktop application (macOS, Windows)
    demo_apps/          # Demo apps for each SDK
  sdks/
    flutter/            # Flutter SDK package
    android/            # Android SDK (Kotlin + Gradle)
    ios/                # iOS SDK (Swift Package Manager)
  packages/
    devlens_protocol/   # Shared event protocol (Dart, 70 tests)
  .github/workflows/    # CI/CD pipelines
  docs/                 # Documentation
```

### Protocol

DevLens uses a WebSocket-based protocol (`devlens_protocol`) with a versioned `EventEnvelope` schema. The desktop app starts a WebSocket server on port 8765 (configurable). Mobile SDKs connect over the local network and stream events.

Transport is WebSocket only. No cloud relay, no remote access by design.

### Security Model

- All traffic stays on the local network.
- Pairing tokens (32 hex bytes, cryptographically random) prevent unauthorized connections.
- Auth headers, cookies, and tokens are redacted on-device before transmission.
- The SDK is automatically disabled in release builds.
- No IMEI, advertising ID, or device serial number is ever collected.

See [SECURITY.md](SECURITY.md) and [docs/security.md](docs/security.md) for the full security model.

## Development

```bash
# Run all checks
cd apps/desktop && flutter analyze && flutter test
cd packages/devlens_protocol && dart analyze && dart test
cd sdks/android && ./gradlew build test
cd sdks/ios && swift build && swift test
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the contribution workflow.

## License

Apache 2.0 — see [LICENSE](LICENSE).
