#!/bin/sh
# 标准插件卸载脚本（与 install.sh 的 --system 对应）
set -e
ID=org.example.dtkwidget
if [ "${1:-}" = "--system" ]; then
    DEST="/usr/share/dde-shell/$ID"
    AUTOSTART="/etc/xdg/autostart/$ID.desktop"
else
    DEST="$HOME/.local/share/dde-shell/$ID"
    AUTOSTART="$HOME/.config/autostart/$ID.desktop"
fi
rm -rf "$DEST" "$AUTOSTART"
echo "uninstalled: $ID"