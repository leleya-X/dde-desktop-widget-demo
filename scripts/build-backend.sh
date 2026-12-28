#!/bin/bash
# 构建 Qt 6 QML 原生后端，并放入插件目录。
set -e

REPO="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$REPO/build/backend"
PLUGIN_ID=org.example.kdeconnect
JOBS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"

cmake -S "$REPO/src/backend" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_DIR" -j"$JOBS"

install -d "$REPO/$PLUGIN_ID/backend"
install -m 755 "$BUILD_DIR/libkdeconnectbackend.so" \
    "$REPO/$PLUGIN_ID/backend/libkdeconnectbackend.so"

echo "built backend: $REPO/$PLUGIN_ID/backend/libkdeconnectbackend.so"
echo "probe: $BUILD_DIR/kdeconnect-probe"
