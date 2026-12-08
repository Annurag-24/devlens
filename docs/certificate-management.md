# Certificate Management

## Storage Location

| File | Location | Permissions |
|------|----------|-------------|
| Certificate (public) | `{ApplicationSupport}/devlens/tls/server.crt` | Default |
| Private key | `{ApplicationSupport}/devlens/tls/server.key` | `600` (owner only) |

The TLS directory itself (`{ApplicationSupport}/devlens/tls/`) is created with `chmod 700`.

**Private key security:**
- Never stored in SharedPreferences or any database.
- Never logged — not even at DEBUG level.
- Never included in session exports.
- Read by the Dart `SecurityContext` at server startup, then not accessed again until restart.

## Rotation Procedure

1. Open Settings > Connections > TLS.
2. Click **Regenerate Certificate**.
3. Confirm the warning: "This will invalidate all paired devices."
4. DevLens deletes `server.crt` and `server.key`, then generates new ones.
5. The new fingerprint is displayed immediately.
6. Update `trustedCertificateFingerprint` in every SDK config that connects to this Desktop instance.

**Effect of rotation:**
- All existing connections remain active until they disconnect (the TLS session is already established).
- New connections using the old fingerprint will be rejected immediately.
- Mobile apps that have reconnect logic will reconnect and fail (fingerprint mismatch in `badCertificateCallback`).

## Recovery from Cert Loss

If the cert files are deleted or corrupted:
1. `CertificateManager.getOrCreate()` detects the missing cert.
2. A new cert is generated automatically on the next server start.
3. Update the fingerprint in all SDK configs.

If `openssl` is not on `PATH`:
- `CertGenerator` throws `StateError: openssl not found on PATH`.
- Install OpenSSL (macOS: `brew install openssl`) and restart DevLens.

## Cert Regeneration Triggers

Regenerate when:
- The Desktop machine's LAN IP address changes significantly (SAN entries become stale).
- The cert is nearing expiry (default 365 days).
- A device was potentially compromised (revoke access by rotating).
- You want to remove a connected device without invalidating the pairing token.
