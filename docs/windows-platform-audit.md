# Windows Platform Audit

**Status:** Code-level fixes applied; Windows build untested (no Windows host — CI workflow added).

## Audit findings and dispositions

| Component | Finding | Disposition |
|---|---|---|
| `cert_generator.dart` | Used `which openssl` (Unix-only) and `chmod 600` | Fixed — cross-platform OpenSSL discovery + `icacls` on Windows |
| `cert_parser.dart` | Used `openssl` subprocess with no path discovery | Fixed — reuses `CertGenerator.findOpenSsl()` |
| `certificate_manager.dart` | Used `chmod 700` on TLS directory | Fixed — `icacls` on Windows, `chmod` on Unix |
| `pubspec.yaml` | Missing `sqlite3_flutter_libs` | Fixed — added `sqlite3_flutter_libs: ^0.5.0` (provides `sqlite3.dll` on Windows) |
| `flutter_ci.yml` | `actions/checkout@v4` and `actions/setup-java@v4` use floating tags | Out of scope for this PR — noted as a separate improvement |
| `file_selector` | Uses `file_selector: ^1.0.0` which bundles `file_selector_windows` | ✅ No change needed |
| `path_provider` | Uses `path_provider: ^2.1.0` which bundles `path_provider_windows` | ✅ No change needed |
| `SharedPreferences` | `shared_preferences_windows` bundled transitively | ✅ No change needed |
| `NetworkInterface.list()` | Dart cross-platform | ✅ No change needed |
| `HttpServer.bind/bindSecure` | Dart cross-platform | ✅ No change needed |
| App support directory | `path_provider` returns `%APPDATA%\devlens` on Windows | ✅ Correct |
| Windows runner | `windows/` directory present with CMakeLists.txt and runner | ✅ Present |
| Platform guards | No `Platform.isMacOS`-only guards in app code | ✅ None found |

## OpenSSL strategy on Windows

OpenSSL is not available by default on Windows. The updated `CertGenerator.findOpenSsl()` checks:
1. `C:\Program Files\Git\usr\bin\openssl.exe` (Git for Windows standard location)
2. `C:\Program Files (x86)\Git\usr\bin\openssl.exe`
3. `where openssl` (PATH lookup)

If none are found, a `DevLensCertificateException` is thrown with actionable installation instructions.

**Recommended prerequisite:** Git for Windows (https://git-scm.com/download/win), which ships OpenSSL at the expected path.

## Private key protection on Windows

Unix `chmod 600` has no equivalent on Windows. The updated code uses `icacls` to:
1. Remove inherited permissions: `icacls server.key /inheritance:r`
2. Grant only the current user: `icacls server.key /grant:r USERNAME:F`

This is best-effort — it restricts the key to the current Windows user but does not provide the same kernel-enforced guarantees as Unix file permissions.

## SQLite on Windows

`sqflite_common_ffi` requires `sqlite3.dll` to be present at runtime on Windows. The `sqlite3_flutter_libs` package (now added to `pubspec.yaml`) bundles the native `sqlite3` library for all desktop platforms including Windows.

## Windows Firewall

The DevLens transport server binds on `0.0.0.0:8765` in LAN mode (TLS enabled). Windows Firewall will prompt the user on first run to allow inbound connections. This is expected behavior — no administrator privileges are required beyond approving the firewall prompt.

## Prompt 14 audit findings

| Component | Finding | Disposition |
|---|---|---|
| `windows/flutter/generated_plugin_registrant.cc` | `file_selector_windows` and `sqlite3_flutter_libs` registered | ✅ Correct |
| `windows/flutter/generated_plugins.cmake` | `jni` in `FLUTTER_FFI_PLUGIN_LIST` | ✅ Safe — `jni` ships `windows/CMakeLists.txt` |
| `sqlite3_flutter_libs` | In `pubspec.yaml` and plugin registrant | ✅ Confirmed |
| `sqfliteFfiInit()` | Called in both `AppDatabase.open()` and `openForTesting()` | ✅ Correct |
| `main.dart` | Calls `AppDatabase.open()` before `runApp` | ✅ Correct |
| `cert_generator.dart` | Windows OpenSSL discovery + `icacls` | ✅ Confirmed from Prompt 13 |
| Windows CI workflow | SHA-pinned, 30min timeout, `enable-windows-desktop` step present | ✅ Correct |
| iOS SourceKit errors | `swift test` 26/26 passed — stale index only | ✅ Confirmed |

## Known limitations

- OpenSSL must be installed separately (Git for Windows recommended)
- Windows Firewall prompt expected on first LAN-mode start
- `icacls` ACL restriction is best-effort, not equivalent to Unix `chmod 600`
- Build not executed on Windows host — CI workflow ready, awaiting first run
- Real-device LAN test on Windows not performed
