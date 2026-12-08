# Secure LAN Pairing

Step-by-step guide to connecting a physical device over Wi-Fi with TLS.

## Prerequisites

- Desktop and device on the same Wi-Fi network.
- `openssl` available on the Desktop machine (macOS ships with it).

## Step 1: Enable TLS in Desktop

1. Open Settings > Connections.
2. The **TLS / Secure LAN** section shows the current certificate status.
3. Click **Generate Certificate** if no cert exists yet.
4. The certificate fingerprint is displayed: `AA:BB:CC:...`
5. Click the copy icon to copy the fingerprint.

## Step 2: Configure the SDK

### Flutter

```dart
await DevLens.init(
  config: DevLensConfig(
    serverHost: '192.168.1.x',  // Your Desktop's LAN IP
    pairingToken: 'your-pairing-token',
    enableTls: true,
    trustedCertificateFingerprint: 'AA:BB:CC:...',  // From Step 1
  ),
);
```

### Android (Kotlin)

```kotlin
DevLensAndroid.init(
    context = this,
    config = DevLensAndroidConfig(
        host = "192.168.1.x",
        pairingToken = "your-pairing-token",
        enableTls = true,
        trustedCertificateFingerprint = "AA:BB:CC:...",
    )
)
```

### iOS (Swift)

```swift
DevLens.shared.initialize(
    config: DevLensConfig(
        host: "192.168.1.x",
        pairingToken: "your-pairing-token",
        enableTls: true,
        trustedCertificateFingerprint: "AA:BB:CC:..."
    )
)
```

## Step 3: Start the Server

Click **Start Server** in the Overview screen. The server binds to `0.0.0.0:8765` with TLS.

## Step 4: Connect and Verify

Run your mobile app. It will:
1. Establish a TLS connection to `wss://192.168.1.x:8765`.
2. Validate the server cert fingerprint against the configured value.
3. Send `session.hello` with the pairing token.
4. Appear in the Devices screen on successful authentication.

## Troubleshooting

| Symptom | Cause | Fix |
|---------|-------|-----|
| "Certificate fingerprint mismatch" | Wrong fingerprint in SDK config | Copy the correct fingerprint from Settings |
| Connection refused | TLS not enabled or server not started | Enable TLS and start the server |
| `openssl not found` | openssl not on PATH | `brew install openssl` |
| SDK can't connect on Android | IP changed | Regenerate cert; update SDK fingerprint |
| "trustedCertificateFingerprint required" | Missing fingerprint in SDK config | Add the fingerprint from Desktop settings |

## Security Notes

- The pairing token is **never** transmitted before TLS handshake completes.
- The SDK will reject any server whose certificate doesn't match the pinned fingerprint.
- For loopback (`127.0.0.1`) connections (simulator/emulator), TLS is optional and `ws://` is used.
