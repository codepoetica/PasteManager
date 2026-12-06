#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/Scripts/build_clt.sh"
TARGET="$(target_for "$ARCH")"
build_core

swiftc \
    -swift-version 5 -target "$TARGET" -sdk "$SDK_PATH" \
    -module-cache-path "$BUILD_DIR/module-cache" \
    -parse-as-library -emit-library -static -emit-module \
    -module-name XCTest \
    -emit-module-path "$BUILD_DIR/XCTest.swiftmodule" \
    "$ROOT/Tests/XCTestShim/XCTest.swift" -o "$BUILD_DIR/libXCTest.a"

sources=()
while IFS= read -r file; do sources+=("$file"); done < <(find "$ROOT/Tests/PasteManagerCoreTests" -name '*.swift' -print | sort)
sources+=("$ROOT/Tests/CLTTestRunner.swift")

swiftc \
    -swift-version 5 -target "$TARGET" -sdk "$SDK_PATH" \
    -module-cache-path "$BUILD_DIR/module-cache" \
    -emit-executable -module-name PasteManagerTests \
    -I "$BUILD_DIR" -I "$BUILD_DIR/$ARCH" "${sources[@]}" \
    "$BUILD_DIR/$ARCH/libPasteManagerCore.a" "$BUILD_DIR/libXCTest.a" \
    -lsqlite3 -o "$BUILD_DIR/PasteManagerTests"

"$BUILD_DIR/PasteManagerTests" "$@"
