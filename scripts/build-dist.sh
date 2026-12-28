#!/bin/bash
# 构建可分发压缩包：
#   dist/<插件Id>-<ver>.tar.gz / .zip  可安装插件包（每个插件一份）
#   dist/dde-desktop-widget-demo-<ver>.tar.gz  源码发布包
#   dist/SHA256SUMS
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"
NAME=dde-desktop-widget-demo
VERSION="$(tr -d '[:space:]' < VERSION)"
DIST="$REPO/dist"

IDS=()
for metadata in "$REPO"/*/metadata.json; do
    [ -f "$metadata" ] || continue
    IDS+=("$(basename "$(dirname "$metadata")")")
done
if [ "${#IDS[@]}" -eq 0 ]; then
    echo "error: no plugin directories found" >&2
    exit 1
fi

if [ -d "$REPO/org.example.kdeconnect" ]; then
    "$REPO/scripts/build-backend.sh"
fi

for ID in "${IDS[@]}"; do
    python3 scripts/validate_plugin.py "$REPO/$ID"
done

rm -rf "$DIST"
mkdir -p "$DIST"

ARCHIVES=()
for ID in "${IDS[@]}"; do
    STAGE="$DIST/$ID-$VERSION"
    mkdir -p "$STAGE"
    cp -r "$ID" "$STAGE/"
    chmod -R u=rwX,go=rX "$STAGE/$ID"
    install -m 755 packaging/install.sh "$STAGE/install.sh"
    install -m 755 packaging/uninstall.sh "$STAGE/uninstall.sh"
    install -m 644 README.md HELP.md LICENSE "$STAGE/"

    tar --sort=name --owner=0 --group=0 --numeric-owner \
        -C "$DIST" -czf "$DIST/$ID-$VERSION.tar.gz" "$ID-$VERSION"
    ( cd "$DIST" && zip -r -X -q "$ID-$VERSION.zip" "$ID-$VERSION" )
    ARCHIVES+=("$ID-$VERSION.tar.gz" "$ID-$VERSION.zip")
done

# 源码发布包（在干净临时目录中归档，避免 tar transform 产生 "./" 前缀）
SRC_TMP="$(mktemp -d)"
mkdir -p "$SRC_TMP/$NAME-$VERSION"
tar --exclude='./.git' --exclude='./dist' --exclude='./build' --exclude='__pycache__' \
    -C "$REPO" -cf - . | tar -C "$SRC_TMP/$NAME-$VERSION" -xf -
tar --sort=name --owner=0 --group=0 --numeric-owner \
    -C "$SRC_TMP" -czf "$DIST/$NAME-$VERSION.tar.gz" "$NAME-$VERSION"
rm -rf "$SRC_TMP"

( cd "$DIST" && sha256sum "${ARCHIVES[@]}" "$NAME-$VERSION.tar.gz" > SHA256SUMS )

echo "built:"
for archive in "${ARCHIVES[@]}"; do
    ls -lh "$DIST/$archive"
done
ls -lh "$DIST/$NAME-$VERSION.tar.gz" "$DIST/SHA256SUMS"
for ID in "${IDS[@]}"; do
    echo "plugin archive contents: $ID"
    tar -tzf "$DIST/$ID-$VERSION.tar.gz"
done
