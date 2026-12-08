# Security Model

DevLens is a local debugging tool. Its threat model and security controls reflect that purpose.

## Threat Model

DevLens is NOT designed to protect against an attacker with direct access to your local network. It IS designed to:

1. Prevent unauthorized connections from outside your network.
2. Prevent accidentally capturing sensitive credentials that appear in network traffic.
3. Prevent the SDK from running in production (release builds).
4. Prevent the desktop app from accepting spoofed or replayed connections.

## Pairing and Authentication

Connections are authenticated with a time-limited pairing token:

- Tokens are 32 bytes, generated with `Random.secure()` (cryptographically random).
- Tokens expire after 5 minutes.
- Each token is single-use (replay protection via consumed-token set).
- Comparison is constant-time to prevent timing attacks.
- Tokens are **never** logged, stored to disk, or included in diagnostics output.
- Tokens are held only in memory in `PairingService` and discarded after use or expiry.

## Header Redaction

The following headers are redacted **on the mobile SDK** before the event is serialized and transmitted. The desktop app never receives the original values.

Redacted by default:
- `Authorization`
- `Cookie`
- `Set-Cookie`
- `X-Api-Key`
- `X-Auth-Token`
- `X-Access-Token`
- `X-Session-Token`
- `Proxy-Authorization`
- `X-CSRF-Token`
- `X-Request-ID` (optional — may contain session context)
- `Bearer` (stripped from Authorization values)

Redacted values are replaced with `[REDACTED]`. The original value is never stored or logged.

## Release Build Protection

The SDK checks `const bool.fromEnvironment('dart.vm.product')` on initialization. In release builds (where `dart.vm.product == true`), `DevLens.init()` returns immediately without starting the transport client. No events are queued or transmitted.

This is a defense-in-depth measure. The SDK **must not** be included in production builds, even though this check provides a safety net.

## Data Privacy

The following device identifiers are **never collected** by any SDK:

- IMEI or MEID
- Advertising ID (GAID, IDFA)
- Device serial number
- SIM ID or phone number
- Full precise GPS coordinates

On iOS, `UIDevice.current.name` (which often contains the user's personal name) is excluded by default. It can be opted in via `DevLensConfig(includeDeviceName: true)`.

## Network Scope and TLS

The desktop server binds to `127.0.0.1` (loopback) by default. For LAN connections (physical devices over Wi-Fi), the server binds to `0.0.0.0` with TLS mandatory — `TransportConfig.validate()` throws `ArgumentError` if LAN binding is requested without TLS.

**TLS is now supported for LAN connections.** All traffic between mobile SDKs and the Desktop is encrypted when connecting over Wi-Fi. See [tls-architecture.md](tls-architecture.md) for the full trust model.

### Certificate Trust

DevLens uses self-signed certificate with explicit SHA-256 fingerprint pinning:

- Developer copies the fingerprint from Settings and sets `trustedCertificateFingerprint` in the SDK config.
- SDK rejects any server whose certificate fingerprint doesn't match — no CA trust involved.
- This is equivalent to SSH host key verification.
- **~~Risk: LAN connections are unencrypted~~ — RESOLVED** in Prompt 12. All LAN connections now use `wss://` with TLS.

### Platform Security Configurations

**Android**: `hostnameVerifier` is bypassed intentionally. We connect by IP address, and security comes from SHA-256 fingerprint pinning. This is the standard approach for self-signed cert pinning by IP. The `FingerprintTrustManager` is explicit and throws `CertificateException` on any mismatch.

**iOS**: `NSAllowsLocalNetworking` is set in Info.plist (not `NSAllowsArbitraryLoads`). This narrowly permits `.local` and IP address connections without globally disabling App Transport Security.

### Residual Risks

- If the Desktop's LAN IP changes, cert SANs may become stale. Regenerate the cert.
- No mTLS: the server does not authenticate the client via certificate; authentication is by pairing token.
- No OCSP/CRL: revocation is handled by cert rotation.
- Local network is still assumed to be trusted. TLS provides encryption and server auth; it does not protect against an attacker who has compromised the local network infrastructure.

## Database Inspector

- SQL queries are captured on the mobile device and transmitted as normalized strings.
- Query parameters are **never captured** (`captureParameters` is `false` by default and cannot be changed without recompiling the SDK).
- The actual database file is never transmitted.
- Schema information is captured on explicit `refreshSchema()` calls only.

## SQL Normalization

`SqlNormalizer` replaces string literals, numeric literals, and parameter placeholders with `?`. It is regex-based, not a full SQL parser. It is best-effort — a deliberately crafted query string could potentially bypass normalization. This is acceptable because: (a) parameters are never captured, (b) the tool is for development only, never production.

## Responsible Disclosure

See [SECURITY.md](../SECURITY.md) for how to report a vulnerability.
