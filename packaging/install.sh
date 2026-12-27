#!/bin/sh
# 标准插件安装脚本（用户级默认；--system 安装到系统目录，需要 root）
set -e
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ID=org.example.dtkwidget

HELP_FILE=""
if [ -f "$SELF_DIR/HELP.md" ]; then
    HELP_FILE="$SELF_DIR/HELP.md"
elif [ -f "$SELF_DIR/../HELP.md" ]; then
    HELP_FILE="$SELF_DIR/../HELP.md"
fi

usage() {
    cat <<EOF
用法：./install.sh [--system] [--help]

  --system   安装到系统目录 /usr/share/dde-shell（需要 root）
  --help     显示本帮助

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
  设置页使用 DTK DSettings JSON；示例见 HELP.md 和 org.example.dtkwidget/。

完整帮助：${HELP_FILE:-HELP.md}
EOF
}

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            usage
            exit 0
            ;;
    esac
done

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
[ -n "$HELP_FILE" ] && echo "help: $HELP_FILE"
