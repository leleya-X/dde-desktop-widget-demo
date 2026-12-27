#!/bin/sh
# 标准插件卸载脚本（与 install.sh 的 --system 对应）
set -e
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

usage() {
    cat <<EOF
用法：./uninstall.sh [--system] [插件Id] [--help]

  --system   卸载系统目录 /usr/share/dde-shell 中的插件（需要 root）
  插件Id     只卸载指定插件；省略时卸载当前安装包内的全部插件
  --help     显示本帮助

用户级卸载会删除插件目录及旧版自启动残留，不会影响其他插件。
完整帮助请查看同目录或上级目录的 HELP.md。
EOF
}

SYSTEM=0
TARGET_ID=""
for arg in "$@"; do
    case "$arg" in
        --system)
            SYSTEM=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --*)
            echo "error: unknown option: $arg" >&2
            exit 2
            ;;
        *)
            if [ -n "$TARGET_ID" ]; then
                echo "error: only one plugin id may be given" >&2
                exit 2
            fi
            TARGET_ID="$arg"
            ;;
    esac
done

if [ "$SYSTEM" -eq 1 ] && [ "$(id -u)" -ne 0 ]; then
    echo "error: --system requires root" >&2
    exit 1
fi

SEARCH_DIR=""
if [ -n "$TARGET_ID" ]; then
    for candidate in "$SELF_DIR" "$SELF_DIR/.."; do
        if [ -f "$candidate/$TARGET_ID/metadata.json" ]; then
            SEARCH_DIR="$candidate"
            break
        fi
    done
else
    for candidate in "$SELF_DIR" "$SELF_DIR/.."; do
        found=0
        for metadata in "$candidate"/*/metadata.json; do
            if [ -f "$metadata" ]; then
                found=1
                break
            fi
        done
        if [ "$found" -eq 1 ]; then
            SEARCH_DIR="$candidate"
            break
        fi
    done
fi

if [ -z "$SEARCH_DIR" ]; then
    echo "error: no plugin package found" >&2
    exit 1
fi
if [ -n "$TARGET_ID" ] && [ ! -f "$SEARCH_DIR/$TARGET_ID/metadata.json" ]; then
    echo "error: plugin '$TARGET_ID' not found in $SEARCH_DIR" >&2
    exit 1
fi

if [ "$SYSTEM" -eq 1 ]; then
    DEST_BASE="/usr/share/dde-shell"
    AUTOSTART_DIR="/etc/xdg/autostart"
else
    DEST_BASE="$HOME/.local/share/dde-shell"
    AUTOSTART_DIR="$HOME/.config/autostart"
fi

for metadata in "$SEARCH_DIR"/*/metadata.json; do
    [ -f "$metadata" ] || continue
    ID=$(basename "$(dirname "$metadata")")
    if [ -n "$TARGET_ID" ] && [ "$ID" != "$TARGET_ID" ]; then
        continue
    fi
    rm -rf "$DEST_BASE/$ID" "$AUTOSTART_DIR/$ID.desktop"
    echo "uninstalled: $ID"
done
