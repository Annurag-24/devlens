# TLS Architecture

## Overview

DevLens supports two connection modes:

| Mode | Scheme | Use Case | Security |
|------|--------|----------|----------|
| Loopback dev | `ws://127.0.0.1` | Simulator / same machine | No TLS required (loopback is not routable) |
| Secure LAN | `wss://192.168.x.x` | Physical device over Wi-Fi | TLS mandatory — enforced at config validation |

## Certificate Lifecycle

1. On first TLS enable, DevLens generates a 4096-bit RSA self-signed cert via `openssl req -x509`.
2. The cert includes Subject Alternative Name (SAN) entries for `127.0.0.1` and all discovered LAN IPs.
3. Certificate and private key are stored in `{ApplicationSupport}/devlens/tls/`.
4. Private key permissions are set to `600` (owner read/write only) immediately after generation.
5. Cert validity is 365 days. The UI shows the expiry date.
6. Rotation is manual: Settings > Connections > TLS > Regenerate Certificate.

## Trust Model: TOFU with Explicit Fingerprint Pinning

DevLens uses **Trust On First Use with explicit pinning** — not OS certificate authority trust:

1. Generate cert → DevLens Desktop shows the SHA-256 fingerprint.
2. Developer copies the fingerprint into their SDK config.
3. SDK connects: TLS handshake occurs → server presents cert → SDK validates fingerprint.
4. If fingerprint matches, connection proceeds. If not, connection is rejected immediately.

This is equivalent to SSH host key verification. The fingerprint is a commitment to a specific cert, not a CA chain.

## Security Properties

- **Encryption**: All data between SDK and Desktop is encrypted via TLS 1.2+.
- **Server authentication**: SDK rejects any cert whose SHA-256 fingerprint doesn't match the configured trusted fingerprint.
- **Pairing authentication**: After TLS, the session handshake sends the pairing token. TLS ensures the token is never transmitted in plaintext over the network.
- **Replay protection**: Existing pairing token replay protection is unchanged.

## Implementation Details

### Desktop (Dart)
- `CertGenerator` calls `openssl req -x509` as a subprocess.
- `FingerprintCalculator` reads the PEM file, strips headers, base64-decodes to DER, then computes SHA-256.
- `TransportServer` calls `shelf_io.serve()` with a `SecurityContext` when TLS is enabled.
- `TransportConfig.validate()` throws `ArgumentError` if `bindLoopbackOnly=false` and `enableTls=false`.

### Flutter SDK (Dart)
- `DevLensConfig.requiresTls` is `true` only for non-loopback hosts with `enableTls=true`.
- `SdkConnection` uses `IOWebSocketChannel.connect(customClient: httpClient)` where `httpClient.badCertificateCallback` returns `true` only when the SHA-256 fingerprint matches the trusted value.
- Constant-time comparison prevents timing-based fingerprint oracle attacks.

### Android (Kotlin)
- `FingerprintTrustManager` implements `X509TrustManager`.
- `checkServerTrusted` throws `CertificateException` on mismatch; never returns silently for wrong certs.
- `hostnameVerifier` is set to `{ _, _ -> true }` — intentionally bypassed because we connect by IP address. Security comes from fingerprint pinning, not hostname matching.
- `SSLContext.init(null, arrayOf(trustManager), SecureRandom())`.

### iOS (Swift)
- `CertificateFingerprintValidator` uses `CommonCrypto` `CC_SHA256` for hashing.
- `IOSTransportClient` implements `URLSessionDelegate.urlSession(_:didReceive:completionHandler:)`.
- On auth challenge: validates fingerprint → `.useCredential` on match, `.cancelAuthenticationChallenge` on mismatch or missing fingerprint.
- `NSAllowsLocalNetworking` (not `NSAllowsArbitraryLoads`) in Info.plist allows `.local` and IP address connections without globally disabling ATS.

## Limitations

- **Self-signed**: The cert is not issued by any CA. Browser-based tools cannot validate it without manual import.
- **IP-based SANs**: If the desktop machine's LAN IP changes, the cert's SANs may no longer match. Regenerate the cert when this happens.
- **No mTLS**: The server does not authenticate the client via certificate. Authentication is by pairing token.
- **No OCSP/CRL**: Revocation is handled by cert rotation and paired device re-configuration.
- **No cert pinning on the Desktop server side** — it accepts any client that presents a valid pairing token.
