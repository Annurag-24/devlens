#!/bin/bash
# DevLens macOS signing and notarization script.
#
# Required environment variables:
#   DEVLENS_SIGNING_IDENTITY   — "Developer ID Application: Your Name (TEAMID)"
#   DEVLENS_APPLE_ID           — your Apple ID email
#   DEVLENS_APPLE_TEAM_ID      — 10-character team ID from developer.apple.com
#   DEVLENS_NOTARIZE_PASSWORD  — app-specific password from appleid.apple.com
#   VERSION                    — version string, e.g. "0.1.0"
#
# Never commit credentials. Set via GitHub Secrets or local environment.
# Usage: VERSION=0.1.0 ./scripts/sign_and_notarize.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${REPO_ROOT}"

APP_PATH="apps/desktop/build/macos/Build/Products/Release/DevLens.app"
DMG_NAME="DevLens-${VERSION:-dev}-macos.dmg"
ENTITLEMENTS="apps/desktop/macos/Runner/Release.entitlements"

if [ -z "${DEVLENS_SIGNING_IDENTITY:-}" ]; then
  echo "ERROR: DEVLENS_SIGNING_IDENTITY not set."
  echo "Expected format: 'Developer ID Application: Your Name (TEAMID)'"
  echo "Find yours with: security find-identity -v -p codesigning"
  exit 1
fi

if [ ! -d "${APP_PATH}" ]; then
  echo "ERROR: App bundle not found at ${APP_PATH}"
  echo "Run ./scripts/build_release.sh first."
  exit 1
fi

echo "==> Signing ${APP_PATH}..."
codesign \
  --sign "${DEVLENS_SIGNING_IDENTITY}" \
  --deep \
  --force \
  --options runtime \
  --entitlements "${ENTITLEMENTS}" \
  "${APP_PATH}"

echo "==> Verifying signature..."
codesign --verify --deep --strict --verbose=2 "${APP_PATH}"
spctl --assess --type exec --verbose "${APP_PATH}"

echo "==> Creating DMG: ${DMG_NAME}"
hdiutil create \
  -volname "DevLens" \
  -srcfolder "${APP_PATH}" \
  -ov -format UDZO \
  "${DMG_NAME}"

codesign \
  --sign "${DEVLENS_SIGNING_IDENTITY}" \
  --force \
  "${DMG_NAME}"

echo "==> Submitting for notarization (this may take 2-5 minutes)..."
xcrun notarytool submit "${DMG_NAME}" \
  --apple-id "${DEVLENS_APPLE_ID}" \
  --team-id "${DEVLENS_APPLE_TEAM_ID}" \
  --password "${DEVLENS_NOTARIZE_PASSWORD}" \
  --wait

echo "==> Stapling notarization ticket..."
xcrun stapler staple "${DMG_NAME}"

echo "==> Gatekeeper assessment..."
spctl --assess --type open --context context:primary-signature --verbose "${DMG_NAME}"

shasum -a 256 "${DMG_NAME}" > "${DMG_NAME}.sha256"
echo "==> Done."
echo "Artifact: ${DMG_NAME}"
echo "SHA-256:  $(cat "${DMG_NAME}.sha256")"
