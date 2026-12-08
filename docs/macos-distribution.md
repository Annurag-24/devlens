# macOS Distribution

## Release artifact contents

A DevLens macOS release consists of:

| File | Description |
|---|---|
| `DevLens-X.Y.Z-macos.dmg` | Signed, notarized DMG installer |
| `DevLens-X.Y.Z-macos.dmg.sha256` | SHA-256 checksum |

The DMG contains a single `DevLens.app` bundle. Drag it to `/Applications`.

## What is included in the app bundle

- Flutter engine and Dart runtime
- All plugin frameworks (shelf WebSocket transport, file_selector, shared_preferences, path_provider)
- `sqlite3.dylib` via `sqlite3_flutter_libs`
- Application assets (fonts, icons)

## What is NOT included

- Development databases or test data
- TLS private keys (generated at first run, stored in Application Support)
- Pairing tokens or session data
- Signing certificates or credentials
- Debug symbols (release builds strip them)

## Application data directory

DevLens stores all user data in:
```
~/Library/Application Support/com.devlens.desktop/
```

This directory persists across application upgrades. Deleting it removes all sessions, settings, and the TLS certificate (the app will regenerate the certificate on next start).

Subdirectories:
- `devlens.db` — SQLite database (sessions, network, logs, performance, custom events)
- `tls/server.crt` — TLS certificate (world-readable)
- `tls/server.key` — TLS private key (permissions: 600)

## Installation

1. Download `DevLens-X.Y.Z-macos.dmg`
2. Verify checksum: `shasum -a 256 -c DevLens-X.Y.Z-macos.dmg.sha256`
3. Open the DMG
4. Drag `DevLens.app` to `/Applications`
5. Open from Applications — Gatekeeper approves notarized builds automatically

## Uninstallation

```bash
# Remove the app
rm -rf /Applications/DevLens.app

# Remove application data (optional — also removes all session history)
rm -rf ~/Library/Application\ Support/com.devlens.desktop
```

## Upgrade behavior

Replacing `DevLens.app` in `/Applications` preserves all data in Application Support.
The TLS certificate is reused — previously paired devices continue to work.
Schema migrations run automatically on first launch after upgrade.

## Minimum system requirement

macOS 12.0 (Monterey) or later.
