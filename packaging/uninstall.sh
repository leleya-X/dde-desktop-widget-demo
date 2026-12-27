#!/bin/sh
# 标准插件卸载脚本（与 install.sh 的 --system 对应）
set -e
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ID=org.example.dtkwidget

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    cat <<EOF
用法：./uninstall.sh [--system] [--help]

  --system   卸载系统目录 /usr/share/dde-shell 中的插件（需要 root）
  --help     显示本帮助

用户级卸载会删除插件目录及旧版自启动残留，不会影响管理器中其他插件。
完整帮助请查看同目录或上级目录的 HELP.md。
EOF
    exit 0
fi

if [ "${1:-}" = "--system" ]; then
    DEST="/usr/share/dde-shell/$ID"
    AUTOSTART="/etc/xdg/autostart/$ID.desktop"
else
    DEST="$HOME/.local/share/dde-shell/$ID"
    AUTOSTART="$HOME/.config/autostart/$ID.desktop"
fi
rm -rf "$DEST" "$AUTOSTART"
echo "uninstalled: $ID"
