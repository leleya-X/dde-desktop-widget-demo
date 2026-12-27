#!/bin/bash
# 安装到用户级 dde-shell 目录（无需 root）并写入自启动 .desktop
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
PKG="$REPO/org.example.dtkwidget"
DEST="$HOME/.local/share/dde-shell/org.example.dtkwidget"
AUTOSTART="$HOME/.config/autostart/org.example.dtkwidget.desktop"

mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
cp -r "$PKG" "$DEST"

mkdir -p "$(dirname "$AUTOSTART")"
cat > "$AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=DTK Desktop Widget Demo
Exec=/usr/bin/dde-shell -p org.example.dtkwidget
OnlyShowIn=DDE;
X-GNOME-Autostart-enabled=true
EOF

echo "installed: $DEST"
echo "autostart: $AUTOSTART"