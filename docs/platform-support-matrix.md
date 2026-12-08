# Platform Support Matrix

## Desktop application

| Feature | macOS | Windows |
|---|---|---|
| Core app | ✅ Validated | ⚠️ Code-ready; CI pending first run |
| SQLite persistence | ✅ | ⚠️ Needs `sqlite3_flutter_libs` (added) |
| Session export (file_selector) | ✅ | ⚠️ Code-ready (`file_selector_windows` bundled) |
| Settings (SharedPreferences) | ✅ | ⚠️ Code-ready (`shared_preferences_windows` bundled) |
| Secure LAN — TLS cert generation | ✅ OpenSSL via PATH | ⚠️ Needs Git for Windows for OpenSSL |
| Secure LAN — WebSocket server | ✅ | ⚠️ Code-ready; Firewall prompt expected |
| Private key protection | ✅ `chmod 600` | ⚠️ Best-effort via `icacls` |
| LAN address enumeration | ✅ | ⚠️ Code-ready (Dart cross-platform) |
| App support directory | ✅ `~/Library/Application Support` | ⚠️ Code-ready (`%APPDATA%\devlens`) |
| Code signing | ⚠️ Pending Apple credentials | ❌ Not applicable |
| Notarization | ⚠️ Pending Apple Developer account | ❌ Not applicable |
| Distribution DMG | ✅ Script ready (`scripts/create_dmg.sh`) | ❌ Not applicable |

## Mobile SDKs

| Feature | iOS | Android |
|---|---|---|
| Flutter SDK | ✅ | ✅ |
| Native iOS SDK | ✅ | — |
| Native Android SDK | — | ✅ |
| Secure LAN (TLS) | ✅ fingerprint pin | ✅ fingerprint pin |

## Legend

| Symbol | Meaning |
|---|---|
| ✅ | Validated — built and tested |
| ⚠️ | Code-ready — compiles; runtime validation requires Windows host or CI |
| ❌ | Not supported |
| — | Not applicable |

## Validation environment

- macOS: validated on macOS arm64 (Apple Silicon), Flutter 3.47.9
- Windows: CI workflow created (`windows-validation.yml`); **first run pending — no remote pushed yet** (repo has no `origin` remote; all changes are local commits only)
- iOS: `swift test` 31/31, `swift build -c release` ✅ (Prompt 17 baseline)
- Android: Gradle `build` + `test` ✅ (39 unique tests)

## Windows CI — how to trigger

The repository currently has no `origin` remote. To trigger the Windows CI workflow:

```bash
# 1. Create a GitHub repository for devlens
gh repo create devlens --private --source=. --remote=origin

# 2. Push all local commits
git push origin main

# 3. The windows-validation.yml workflow fires automatically on push to main
```

Alternatively, add an existing remote and push:
```bash
git remote add origin https://github.com/YOUR_USERNAME/devlens.git
git push -u origin main
```
