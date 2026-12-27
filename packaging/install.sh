#!/bin/sh
# 标准插件安装脚本（用户级默认；--system 安装到系统目录，需要 root）
set -e
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ID=org.example.dtkwidget

if [ -f "$SELF_DIR/$ID/metadata.json" ]; then
    SRC="$SELF_DIR/$ID"
elif [ -f "$SELF_DIR/../$ID/metadata.json" ]; then
    SRC="$SELF_DIR/../$ID"
else
    echo "error: $ID/metadata.json not found" >&2
    exit 1
fi

if [ "${1:-}" = "--system" ]; then
    DEST_BASE="/usr/share/dde-shell"
    AUTOSTART_DIR="/etc/xdg/autostart"
else
    DEST_BASE="$HOME/.local/share/dde-shell"
    AUTOSTART_DIR="$HOME/.config/autostart"
fi
DEST="$DEST_BASE/$ID"
AUTOSTART="$AUTOSTART_DIR/$ID.desktop"

mkdir -p "$DEST_BASE"

# 安装是升级：保留管理器写入的桌面位置（placement.json）
SAVED_PLACEMENT=""
if [ -f "$DEST/placement.json" ]; then
    SAVED_PLACEMENT="$(mktemp)"
    cp "$DEST/placement.json" "$SAVED_PLACEMENT"
fi

rm -rf "$DEST"
cp -r "$SRC" "$DEST"
chmod -R u=rwX,go=rX "$DEST"

if [ -n "$SAVED_PLACEMENT" ]; then
    cp "$SAVED_PLACEMENT" "$DEST/placement.json"
    rm -f "$SAVED_PLACEMENT"
fi

# 桌面小组件的所有实例只由 dde-plugin-manager 创建/启动；插件不写自启动。
# 这里顺便清掉旧版本留下的插件自启动条目，避免绕过管理器再起实例。
rm -f "$AUTOSTART"
echo "autostart: handled by dde-plugin-manager"

echo "installed plugin: $DEST"
echo "create instances from dde-plugin-manager (drag the card to the desktop)"
