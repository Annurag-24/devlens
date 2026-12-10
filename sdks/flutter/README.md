# devlens_flutter

[![pub.dev](https://img.shields.io/pub/v/devlens_flutter.svg)](https://pub.dev/packages/devlens_flutter)

A Flutter SDK that connects your app to **DevLens Desktop** — a macOS debug inspector for real-time visibility into network traffic, logs, database queries, performance metrics, and device info.

## Features

- **Network Inspector** — capture and inspect every HTTP/HTTPS request and response, including headers and body
- **Logs** — stream structured log output from your app to the desktop in real time
- **Database** — monitor SQLite queries, execution time, and results
- **Performance** — track frame rate, startup milestones, and custom timing events
- **Device Inspector** — view device model, OS version, screen info, locale, app build details, and more

## Installation

Add `devlens_flutter` to your `pubspec.yaml`:

```yaml
dependencies:
  devlens_flutter: ^0.1.0
```

Then run:

```sh
flutter pub get
```

## Quick Start

```dart
import 'package:devlens_flutter/devlens_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DevLens.init(
    config: DevLensConfig(
      appName: 'My App',
      appVersion: '1.0.0',
      serverHost: '192.168.1.10', // IP of the machine running DevLens Desktop
      pairingToken: 'your-pairing-token',
    ),
    networkCapture: const NetworkCaptureConfig(captureResponseBody: true),
  );

  runApp(const MyApp());
}
```

### Capture network traffic

Wrap your HTTP client with `DevLensHttpClient`:

```dart
final client = DevLensHttpClient(http.Client());
final response = await client.get(Uri.parse('https://api.example.com/data'));
```

Or add `DevLensDioInterceptor` to Dio:

```dart
final dio = Dio()
  ..interceptors.add(const DevLensDioInterceptor());
```

### Track custom events

```dart
DevLens.track('purchase_complete', attributes: {'item': 'pro_plan'});
DevLens.breadcrumb('User tapped checkout');
```

### Performance monitoring

```dart
DevLens.startPerformance();
DevLens.markStartup('splash_done');
```

## Teardown

Call `DevLens.dispose()` when your app is done (e.g. on hot restart in debug builds):

```dart
if (DevLens.isInitialized) await DevLens.dispose();
```

## Requirements

- Flutter 3.0+
- Dart 3.0+
- **DevLens Desktop** running on macOS (download from [github.com/Annurag-24/devlens](https://github.com/Annurag-24/devlens))

## License

Apache 2.0 — see [LICENSE](LICENSE).
