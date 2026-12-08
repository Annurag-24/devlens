#!/bin/bash
# Build macOS release — unsigned .app for local dev or CI pre-sign step.
# Usage: ./scripts/build_release.sh
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${REPO_ROOT}"

echo "Building macOS release..."
cd apps/desktop
flutter pub get
flutter build macos --release

APP_PATH="build/macos/Build/Products/Release/DevLens.app"
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: //' | sed 's/+.*//')

if [ ! -d "${APP_PATH}" ]; then
  echo "ERROR: Build output not found at ${APP_PATH}"
  exit 1
fi

echo "Build complete: ${APP_PATH}"
echo "Version: ${VERSION}"

BINARY="${APP_PATH}/Contents/MacOS/DevLens"
if [ -f "${BINARY}" ]; then
  shasum -a 256 "${BINARY}" > "${REPO_ROOT}/DevLens-${VERSION}-macos.sha256"
  echo "SHA-256: $(cat "${REPO_ROOT}/DevLens-${VERSION}-macos.sha256")"
fi
