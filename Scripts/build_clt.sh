#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
ARCH="${ARCH:-$(uname -m)}"
TARGET="$ARCH-apple-macosx13.0"
BUILD_DIR="$ROOT/.build/clt"
mkdir -p "$BUILD_DIR"
OPTIMIZATION_FLAGS=(-Onone -g)
if [[ "${CONFIGURATION:-debug}" == "release" ]]; then
    OPTIMIZATION_FLAGS=(-O)
fi

build_core() {
    local sources=()
    while IFS= read -r file; do sources+=("$file"); done < <(find "$ROOT/Sources/PasteManagerCore" -name '*.swift' -print | sort)
    swiftc \
        -swift-version 5 -target "$TARGET" -sdk "$SDK_PATH" "${OPTIMIZATION_FLAGS[@]}" \
        -module-cache-path "$BUILD_DIR/module-cache" \
        -parse-as-library -enable-testing -emit-library -static -emit-module \
        -module-name PasteManagerCore \
        -emit-module-path "$BUILD_DIR/PasteManagerCore.swiftmodule" \
        "${sources[@]}" -o "$BUILD_DIR/libPasteManagerCore.a"
}

build_app() {
    build_core
    local sources=()
    while IFS= read -r file; do sources+=("$file"); done < <(find "$ROOT/Sources/PasteManager" -name '*.swift' -print | sort)
    swiftc \
        -swift-version 5 -target "$TARGET" -sdk "$SDK_PATH" "${OPTIMIZATION_FLAGS[@]}" \
        -module-cache-path "$BUILD_DIR/module-cache" \
        -emit-executable -module-name PasteManager \
        -I "$BUILD_DIR" "${sources[@]}" "$BUILD_DIR/libPasteManagerCore.a" \
        -lsqlite3 -o "$BUILD_DIR/PasteManager"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    build_app
    printf 'Built %s\n' "$BUILD_DIR/PasteManager"
fi
