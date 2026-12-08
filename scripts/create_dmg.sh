#!/bin/bash
# Create an unsigned DMG for local development or unsigned CI builds.
# Usage: ./scripts/create_dmg.sh
# Requires: a completed release build at apps/desktop/build/macos/Build/Products/Release/DevLens.app
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${REPO_ROOT}"

VERSION=$(grep '^version:' apps/desktop/pubspec.yaml | sed 's/version: //' | sed 's/+.*//')
APP_PATH="apps/desktop/build/macos/Build/Products/Release/DevLens.app"
DMG_NAME="DevLens-${VERSION}-macos-unsigned.dmg"

if [ ! -d "${APP_PATH}" ]; then
  echo "ERROR: App bundle not found at ${APP_PATH}"
  echo "Run ./scripts/build_release.sh first."
  exit 1
fi

echo "Creating DMG: ${DMG_NAME}"
hdiutil create \
  -volname "DevLens" \
  -srcfolder "${APP_PATH}" \
  -ov -format UDZO \
  "${DMG_NAME}"

shasum -a 256 "${DMG_NAME}" > "${DMG_NAME}.sha256"
echo "Created: ${DMG_NAME}"
echo "SHA-256: $(cat "${DMG_NAME}.sha256")"
echo ""
echo "NOTE: This DMG is unsigned. macOS Gatekeeper will warn on first open."
echo "Right-click → Open to bypass the warning on your own machine."
