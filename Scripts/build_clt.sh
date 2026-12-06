#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
HOST_ARCH="$(uname -m)"
ARCH="${ARCH:-$HOST_ARCH}"
BUILD_DIR="$ROOT/.build/clt"
mkdir -p "$BUILD_DIR"
OPTIMIZATION_FLAGS=(-Onone -g)
if [[ "${CONFIGURATION:-debug}" == "release" ]]; then
    OPTIMIZATION_FLAGS=(-O)
fi

target_for() {
    printf '%s-apple-macosx13.0' "$1"
}

# Compiles the Core static library for one architecture.
build_core() {
    local slice_arch="${1:-$ARCH}"
    local slice_target
    slice_target="$(target_for "$slice_arch")"
    local slice_dir="$BUILD_DIR/$slice_arch"
    mkdir -p "$slice_dir"
    local sources=()
    while IFS= read -r file; do sources+=("$file"); done < <(find "$ROOT/Sources/PasteManagerCore" -name '*.swift' -print | sort)
    swiftc \
        -swift-version 5 -target "$slice_target" -sdk "$SDK_PATH" "${OPTIMIZATION_FLAGS[@]}" \
        -module-cache-path "$slice_dir/module-cache" \
        -parse-as-library -enable-testing -emit-library -static -emit-module \
        -module-name PasteManagerCore \
        -emit-module-path "$slice_dir/PasteManagerCore.swiftmodule" \
        "${sources[@]}" -o "$slice_dir/libPasteManagerCore.a"
}

# Compiles the app executable for one architecture.
build_app_slice() {
    local slice_arch="$1"
    local slice_target
    slice_target="$(target_for "$slice_arch")"
    local slice_dir="$BUILD_DIR/$slice_arch"
    mkdir -p "$slice_dir"
    build_core "$slice_arch"
    local sources=()
    while IFS= read -r file; do sources+=("$file"); done < <(find "$ROOT/Sources/PasteManager" -name '*.swift' -print | sort)
    swiftc \
        -swift-version 5 -target "$slice_target" -sdk "$SDK_PATH" "${OPTIMIZATION_FLAGS[@]}" \
        -module-cache-path "$slice_dir/module-cache" \
        -emit-executable -module-name PasteManager \
        -I "$slice_dir" "${sources[@]}" "$slice_dir/libPasteManagerCore.a" \
        -lsqlite3 -o "$slice_dir/PasteManager"
}

# Builds the app executable. UNIVERSAL=1 (the default) merges the x86_64 and
# arm64 slices with lipo; UNIVERSAL=0 builds for the host architecture only.
build_app() {
    if [[ "${UNIVERSAL:-1}" == "1" ]]; then
        build_app_slice x86_64
        build_app_slice arm64
        lipo -create \
            "$BUILD_DIR/x86_64/PasteManager" \
            "$BUILD_DIR/arm64/PasteManager" \
            -output "$BUILD_DIR/PasteManager"
    else
        build_app_slice "$ARCH"
    fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    build_app
    printf 'Built %s\n' "$BUILD_DIR/PasteManager"
fi
