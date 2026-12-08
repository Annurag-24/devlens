# macOS Installation

## Installing a signed release

1. Download `DevLens-X.Y.Z-macos.dmg` from the GitHub releases page
2. Verify the checksum:
   ```bash
   shasum -a 256 -c DevLens-X.Y.Z-macos.dmg.sha256
   ```
3. Double-click the DMG to mount it
4. Drag `DevLens.app` to your **Applications** folder
5. Eject the DMG
6. Open **DevLens** from Applications or Spotlight

Signed, notarized builds open without any Gatekeeper warnings on macOS 12+.

## Installing an unsigned build (development)

Unsigned builds trigger Gatekeeper. To open one:

1. Control-click (right-click) `DevLens.app` → **Open**
2. Click **Open** in the dialog

Or via Terminal:
```bash
xattr -d com.apple.quarantine /Applications/DevLens.app
```

## First launch

On first launch DevLens:
1. Generates a TLS certificate for LAN connections (stored in Application Support)
2. Creates the SQLite database
3. Opens the onboarding screen

The TLS certificate generation requires `openssl` to be available (included with macOS via Xcode Command Line Tools).

## Firewall

macOS Firewall may prompt when DevLens first binds its LAN server port (default 8765).
Click **Allow** to permit incoming connections from paired devices.

## Requirements

- macOS 12.0 (Monterey) or later
- Xcode Command Line Tools (for TLS certificate generation): `xcode-select --install`

## Uninstall

```bash
# Remove the application
rm -rf /Applications/DevLens.app

# Remove application data (optional)
rm -rf ~/Library/Application\ Support/com.devlens.desktop
```
