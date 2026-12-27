#!/bin/bash
# 开发期卸载：委托给标准卸载脚本
set -e
REPO="$(cd "$(dirname "$0")/.." && pwd)"
exec "$REPO/packaging/uninstall.sh" "$@"