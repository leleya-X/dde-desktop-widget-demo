#!/bin/sh
# 标准插件安装脚本（用户级默认；--system 安装到系统目录，需要 root）
# 可安装当前安装包内的全部插件，也可用 [插件Id] 只安装其中一个。
set -e
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

HELP_FILE=""
if [ -f "$SELF_DIR/HELP.md" ]; then
    HELP_FILE="$SELF_DIR/HELP.md"
elif [ -f "$SELF_DIR/../HELP.md" ]; then
    HELP_FILE="$SELF_DIR/../HELP.md"
fi

usage() {
    cat <<EOF
用法：./install.sh [--system] [插件Id] [--help]

  --system   安装到系统目录 /usr/share/dde-shell（需要 root）
  插件Id     只安装指定插件；省略时安装当前安装包内的全部插件
  --help     显示本帮助

示例插件：
  org.example.dtkwidget    时钟（点击穿透）
  org.example.dtkcontrols  控件演示（亮暗开关 + 可展开选项面板）

安装后：
  1. 从桌面右键“编辑小组件”或启动 dde-plugin-manager 打开管理器
  2. 在管理器点击“新插件”选择插件包，或直接把卡片拖到桌面创建实例
  3. 点击管理器“编辑模式”可拖动、缩放（拖边缘/右下角尺寸柄）、配置和删除实例

制作插件包：
  标准目录：metadata.json、main.qml；可选 settings.json、preview.png。
  metadata 需声明 Version/Id/Url/ContainmentType/Category/Visibility/Name；
  Width/Height 为新实例默认尺寸，MinWidth/MinHeight 声明缩放下限，
  Preview（或 preview.png）为管理器卡片预览图。
  QML 从 dde-plugin-manager-instance=... 参数指定的状态文件读取
  x/y/width/height/config；没有该参数时应保持隐藏。
  交互型组件需要去掉 WindowTransparentForInput，并按需选择层（如 LayerButtom）。
  设置页使用 DTK DSettings JSON；示例见 HELP.md 和插件目录。

完整帮助：${HELP_FILE:-HELP.md}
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

# 优先使用脚本所在目录的插件；没有则使用上级目录（源码树的 packaging/）。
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
mkdir -p "$DEST_BASE"

for metadata in "$SEARCH_DIR"/*/metadata.json; do
    [ -f "$metadata" ] || continue
    SRC=$(dirname "$metadata")
    ID=$(basename "$SRC")
    if [ -n "$TARGET_ID" ] && [ "$ID" != "$TARGET_ID" ]; then
        continue
    fi

    DEST="$DEST_BASE/$ID"
    AUTOSTART="$AUTOSTART_DIR/$ID.desktop"
    SAVED_PLACEMENT=""
    # 安装是升级：保留管理器写入的旧版桌面位置（placement.json）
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
    echo "installed plugin: $DEST (autostart handled by dde-plugin-manager)"
done

echo "create instances from dde-plugin-manager (drag the card to the desktop)"
[ -n "$HELP_FILE" ] && echo "help: $HELP_FILE"
