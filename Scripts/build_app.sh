#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/dist/PasteManager.app"
CONFIGURATION=release bash "$ROOT/Scripts/build_clt.sh"

if [[ -d "$APP" ]]; then
    rm -rf "$APP"
fi
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/.build/clt/PasteManager" "$APP/Contents/MacOS/PasteManager"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
for lproj in zh-Hans zh-Hant en; do
    if [[ -d "$ROOT/Resources/$lproj.lproj" ]]; then
        cp -R "$ROOT/Resources/$lproj.lproj" "$APP/Contents/Resources/$lproj.lproj"
    fi
done
codesign --force --deep --sign - "$APP"
printf 'Built %s\n' "$APP"
