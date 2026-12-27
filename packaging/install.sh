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

mkdir -p "$AUTOSTART_DIR"
cat > "$AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=DTK Desktop Widget Demo
Name[zh_CN]=DTK 桌面小组件 Demo
Exec=env QML_XHR_ALLOW_FILE_READ=1 /usr/bin/dde-shell -p $ID
OnlyShowIn=DDE;
X-GNOME-Autostart-enabled=true
EOF

echo "installed plugin: $DEST"
echo "autostart: $AUTOSTART"
echo "run now: /usr/bin/dde-shell -p $ID"
