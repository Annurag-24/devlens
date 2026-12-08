# Windows Troubleshooting

## "OpenSSL not found"

**Symptom:** DevLens shows "OpenSSL not found" when enabling TLS in Settings.

**Cause:** OpenSSL is not installed or not found at the expected location.

**Fix:** Install Git for Windows from https://git-scm.com/download/win. After installation, `openssl.exe` will be at `C:\Program Files\Git\usr\bin\openssl.exe`, which DevLens checks automatically.

Alternatively, install OpenSSL and add it to your system PATH.

---

## "Unable to open database"

**Symptom:** App fails to open with a database error on first launch.

**Cause:** `sqlite3.dll` missing. This should not happen with the distributed build, which includes `sqlite3_flutter_libs`.

**Fix:** Ensure you are using the official DevLens distribution. If building from source, run `flutter pub get` before building.

---

## Devices cannot connect over LAN

**Symptom:** Paired device cannot reach the DevLens server.

**Cause:** Windows Firewall is blocking inbound connections on port 8765.

**Fix:** When Windows Firewall prompts on first LAN-mode start, click **Allow**. If the prompt was missed:

1. Open Windows Defender Firewall → Advanced Settings
2. Inbound Rules → New Rule
3. Rule Type: Port
4. TCP port: 8765
5. Allow the connection
6. Apply to Domain, Private networks only (not Public)

---

## Certificate fingerprint keeps changing

**Symptom:** Paired devices report certificate mismatch after DevLens restarts.

**Cause:** The TLS directory was deleted or the certificate was regenerated without notifying paired devices.

**Fix:** Go to Settings → Connection → Certificate Status. If the fingerprint changed, you must re-pair all devices with the new fingerprint.

---

## CI: "flutter config --enable-windows-desktop" required

**Symptom:** `flutter build windows` fails in CI with "No supported devices found" or "Windows is not enabled".

**Fix:** The `windows-validation.yml` workflow includes `flutter config --enable-windows-desktop` before `flutter pub get`. Confirm this step is present and runs before any build step.

---

## CI: `sqlite3.dll` not found at runtime

**Symptom:** Desktop tests fail in CI with a DLL loading error.

**Fix:** `sqlite3_flutter_libs: ^0.5.0` must be in `apps/desktop/pubspec.yaml`. The `windows/flutter/generated_plugin_registrant.cc` must include `Sqlite3FlutterLibsPluginRegisterWithRegistrar`. Both are confirmed present.

---

## CI: No remote repository — workflow never triggered

**Symptom:** `windows-validation.yml` exists but has never run.

**Cause:** The DevLens repository has no GitHub remote (`git remote -v` shows nothing). The workflow cannot trigger until the repository is pushed to GitHub.

**Fix:**
```bash
# Option A — create a new GitHub repo and push
gh repo create devlens --private --source=. --remote=origin
git push origin main

# Option B — add existing remote
git remote add origin https://github.com/YOUR_USERNAME/devlens.git
git push -u origin main
```

After push, the workflow fires automatically on `push` to `main`. It also fires on any PR to `main` or `develop`.

---

## High-DPI display issues

**Symptom:** UI appears blurry or incorrectly scaled.

**Cause:** Windows DPI scaling with Flutter desktop.

**Fix:** This is tracked as a known issue. Try setting the app compatibility to "Override high DPI scaling" → "Application" in Windows properties.
