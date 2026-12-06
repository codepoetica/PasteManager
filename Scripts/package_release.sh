#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Info.plist is the single source of truth for the release version.
VERSION="${VERSION:-$(plutil -extract CFBundleShortVersionString raw "$ROOT/Resources/Info.plist")}"
APP="$ROOT/dist/PasteManager.app"
ZIP="$ROOT/dist/PasteManager-v${VERSION}-macos-universal.zip"
bash "$ROOT/Scripts/run_tests.sh"
UNIVERSAL=1 bash "$ROOT/Scripts/build_app.sh"
codesign --verify --deep --strict --verbose=2 "$APP"
plutil -lint "$APP/Contents/Info.plist"

lipo_info="$(lipo -info "$APP/Contents/MacOS/PasteManager")"
for arch in x86_64 arm64; do
    if ! grep -q "$arch" <<<"$lipo_info"; then
        printf 'Executable is missing architecture: %s (%s)\n' "$arch" "$lipo_info" >&2
        exit 1
    fi
done

rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
printf 'Created %s\n' "$ZIP"
shasum -a 256 "$ZIP"
