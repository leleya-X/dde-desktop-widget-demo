#!/bin/bash
# 开发期直接运行桌面 DTK 小组件 Demo（不安装到用户目录）
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
exec env DDE_SHELL_PLUGIN_PATH="$REPO" DDE_SHELL_PACKAGE_PATH="$REPO" \
    QML_XHR_ALLOW_FILE_READ=1 \
    /usr/bin/dde-shell -p org.example.dtkwidget
