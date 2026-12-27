#!/bin/sh
# 桌面小组件实例现在只由 dde-plugin-manager 创建。
# 直接 dde-shell -p 启动时插件没有管理器实例参数，会保持隐藏（避免出现不受
# 管理器控制的窗口）。请通过管理器把卡片拖到桌面。
echo "请在 dde-plugin-manager 中把“时钟”或“控件演示”卡片拖到桌面（或通过其 AddInstance D-Bus 方法创建实例）。"
