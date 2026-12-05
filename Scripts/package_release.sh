#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${VERSION:-0.1.0}"
ARCH="$(uname -m)"
APP="$ROOT/dist/PasteManager.app"
ZIP="$ROOT/dist/PasteManager-v${VERSION}-macos-${ARCH}.zip"

bash "$ROOT/Scripts/run_tests.sh"
bash "$ROOT/Scripts/build_app.sh"
codesign --verify --deep --strict --verbose=2 "$APP"
plutil -lint "$APP/Contents/Info.plist"

if ! lipo -info "$APP/Contents/MacOS/PasteManager" | grep -q "$ARCH"; then
    printf 'Executable architecture does not match host: %s\n' "$ARCH" >&2
    exit 1
fi

rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
printf 'Created %s\n' "$ZIP"
shasum -a 256 "$ZIP"
