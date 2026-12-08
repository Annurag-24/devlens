# Windows Installation

## Prerequisites

| Requirement | Version | Notes |
|---|---|---|
| Windows | 10 or later | 64-bit required |
| Flutter | 3.47.9 | `flutter config --enable-windows-desktop` |
| Visual Studio | 2022+ | Desktop development with C++ workload |
| Git for Windows | Latest | Required for OpenSSL (TLS certificate generation) |

## Installing Flutter for Windows desktop

```powershell
flutter config --enable-windows-desktop
flutter doctor  # verify Windows toolchain is present
```

## Installing Git for Windows (required for TLS)

Download from https://git-scm.com/download/win and install with default options.

After installation, `openssl.exe` will be at:
```
C:\Program Files\Git\usr\bin\openssl.exe
```

DevLens will find it automatically. No PATH configuration is needed.

## Building from source

```powershell
cd apps/desktop
flutter pub get
flutter build windows --release
```

The release binary is at:
```
apps/desktop/build/windows/x64/runner/Release/devlens_desktop.exe
```

## Windows Firewall

On first launch in LAN mode, Windows Firewall will prompt to allow inbound connections on port 8765. Click **Allow** to enable device pairing on your local network.

DevLens does not create firewall rules automatically and does not require administrator privileges beyond approving this prompt.

## Application data location

DevLens stores data at:
- Database: `%APPDATA%\devlens\devlens.db`
- TLS certificate: `%APPDATA%\devlens\tls\server.crt`
- TLS private key: `%APPDATA%\devlens\tls\server.key` (restricted to current user via icacls)
- Settings: Windows registry via `shared_preferences_windows`
