#!/bin/bash
# 开发期安装：委托给标准安装脚本
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
exec "$REPO/packaging/install.sh" "$@"