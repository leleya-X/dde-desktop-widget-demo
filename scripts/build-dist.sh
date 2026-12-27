#!/bin/bash
# 构建可分发压缩包：
#   dist/org.example.dtkwidget-<ver>.tar.gz / .zip  可安装插件包（含 install.sh/uninstall.sh/README/LICENSE）
#   dist/dde-desktop-widget-demo-<ver>.tar.gz       源码发布包
#   dist/SHA256SUMS
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO"
ID=org.example.dtkwidget
NAME=dde-desktop-widget-demo
VERSION="$(tr -d '[:space:]' < VERSION)"
DIST="$REPO/dist"
STAGE="$DIST/$ID-$VERSION"

python3 scripts/validate_plugin.py "$REPO/$ID"

rm -rf "$DIST"
mkdir -p "$STAGE"
cp -r "$ID" "$STAGE/"
chmod -R u=rwX,go=rX "$STAGE/$ID"
install -m 755 packaging/install.sh "$STAGE/install.sh"
install -m 755 packaging/uninstall.sh "$STAGE/uninstall.sh"
install -m 644 README.md HELP.md LICENSE "$STAGE/"

tar --sort=name --owner=0 --group=0 --numeric-owner \
    -C "$DIST" -czf "$DIST/$ID-$VERSION.tar.gz" "$ID-$VERSION"
( cd "$DIST" && zip -r -X -q "$ID-$VERSION.zip" "$ID-$VERSION" )

# 源码发布包（在干净临时目录中归档，避免 tar transform 产生 "./" 前缀）
SRC_TMP="$(mktemp -d)"
mkdir -p "$SRC_TMP/$NAME-$VERSION"
tar --exclude='./.git' --exclude='./dist' --exclude='./build' --exclude='__pycache__' \
    -C "$REPO" -cf - . | tar -C "$SRC_TMP/$NAME-$VERSION" -xf -
tar --sort=name --owner=0 --group=0 --numeric-owner \
    -C "$SRC_TMP" -czf "$DIST/$NAME-$VERSION.tar.gz" "$NAME-$VERSION"
rm -rf "$SRC_TMP"

# 还原 stage 目录（tar/zip 已包含，保留方便查看）
( cd "$DIST" && sha256sum "$ID-$VERSION.tar.gz" "$ID-$VERSION.zip" "$NAME-$VERSION.tar.gz" > SHA256SUMS )

echo "built:"
ls -lh "$DIST"/"$ID"-"$VERSION".tar.gz "$DIST"/"$ID"-"$VERSION".zip "$DIST"/"$NAME"-"$VERSION".tar.gz "$DIST/SHA256SUMS"
echo "plugin archive contents:"
tar -tzf "$DIST/$ID-$VERSION.tar.gz"
