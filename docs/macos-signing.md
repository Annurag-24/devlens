# macOS Code Signing & Notarization

## Prerequisites

- Apple Developer Program membership (developer.apple.com — $99/year)
- Developer ID Application certificate from your account
- Xcode Command Line Tools: `xcode-select --install`
- macOS 12+ (Monterey) for `xcrun notarytool`

## Export your signing certificate

1. Open **Keychain Access** on macOS
2. Find your **Developer ID Application** certificate
3. Right-click → **Export** → save as `.p12` with a strong password
4. Base64-encode for GitHub Secrets:
   ```bash
   base64 -i DevLens_cert.p12 | pbcopy
   ```
5. Add to GitHub repository Secrets as `DEVLENS_SIGNING_CERTIFICATE`

## GitHub Secrets required

| Secret | Value |
|---|---|
| `DEVLENS_SIGNING_CERTIFICATE` | Base64-encoded `.p12` certificate file |
| `DEVLENS_SIGNING_CERTIFICATE_PASSWORD` | Password protecting the `.p12` |
| `DEVLENS_KEYCHAIN_PASSWORD` | Temporary CI keychain password (any strong random string) |
| `DEVLENS_SIGNING_IDENTITY` | `Developer ID Application: Your Name (TEAMID)` |
| `DEVLENS_APPLE_ID` | Your Apple ID email address |
| `DEVLENS_APPLE_TEAM_ID` | 10-character team ID from developer.apple.com |
| `DEVLENS_NOTARIZE_PASSWORD` | App-specific password from appleid.apple.com |

Also set the repository **Variable** (not secret):
- `DEVLENS_SIGNING_ENABLED` = `true` — enables the `sign_and_distribute` CI job

## Enable CI signing

Once all secrets are configured, set the repository variable:
1. Go to **Settings → Secrets and variables → Actions → Variables**
2. Add `DEVLENS_SIGNING_ENABLED` = `true`

The `sign_and_distribute` job in `release.yml` runs automatically on the next version tag push.

## Local signing

```bash
# 1. Build release
./scripts/build_release.sh

# 2. Find your identity
security find-identity -v -p codesigning

# 3. Sign and notarize
DEVLENS_SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
DEVLENS_APPLE_ID="you@example.com" \
DEVLENS_APPLE_TEAM_ID="XXXXXXXXXX" \
DEVLENS_NOTARIZE_PASSWORD="xxxx-xxxx-xxxx-xxxx" \
VERSION="0.1.0" \
./scripts/sign_and_notarize.sh
```

## Unsigned local DMG (no credentials)

```bash
./scripts/build_release.sh
./scripts/create_dmg.sh
```

The unsigned DMG triggers Gatekeeper on other machines. Right-click → Open to bypass on your own machine.

## Entitlements

DevLens uses App Sandbox with:

| Entitlement | Purpose |
|---|---|
| `com.apple.security.app-sandbox` | Required for distribution |
| `com.apple.security.network.server` | LAN WebSocket server |
| `com.apple.security.network.client` | Outbound network access |
| `com.apple.security.files.user-selected.read-write` | Session export save dialog |

Debug builds additionally include `com.apple.security.cs.allow-jit` for the Flutter JIT engine.
Release builds omit JIT — required for hardened runtime notarization.

## Notarization notes

- Uses `xcrun notarytool` (Xcode 13+ / macOS 12+)
- `--wait` polls until complete (typically 2-5 minutes)
- The notarization ticket is stapled to the DMG for offline Gatekeeper verification
- Once notarized, the DMG opens without warnings on any macOS 12+ machine

## Troubleshooting

| Error | Fix |
|---|---|
| `The executable does not have the hardened runtime` | Confirm `--options runtime` in codesign call |
| `No identity found` | Certificate not in keychain; re-import |
| `The request was rejected due to network issues` | Retry `notarytool submit` |
| `staple failed` | Notarization not complete yet; wait for `notarytool` confirmation first |
| `resource fork, Finder information, or similar detritus not allowed` | Clean app bundle with `xattr -cr DevLens.app` before signing |
| Gatekeeper blocks unsigned DMG | Right-click → Open, or use `spctl --add DevLens.app` |
