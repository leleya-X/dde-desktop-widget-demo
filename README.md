# dde-desktop-widget-demo

一个用 **DTK QML** 实现的 DDE 桌面小组件 Demo：实时时钟 + 日期，
以 dde-shell QML-only 面板插件实现并贴在桌面背景层（`LayerBackground`），**无需编译**。

## 功能

- 实时时钟（`HH:mm` 大字 + `HH:mm:ss` 秒针文本），每秒刷新
- 日期与星期（`M月d日` + 周几）
- 桌面左下角常驻、点击穿透、不抢焦点
- DTK 视觉：`D.DWindow`（圆角/阴影/边框/模糊）、`D.StyledBehindWindowBlur`、
  `D.DTK.palette`、`D.DTK.fontManager.t2/t7/t9`
- 跟随系统深浅色主题

## 目录结构

```
.
├── VERSION               # 发布版本号（打包脚本读取）
├── org.example.dtkwidget/
│   ├── metadata.json     # ContainmentType: Panel
│   └── main.qml          # 小组件 QML
├── packaging/
│   ├── install.sh        # 标准安装脚本（用户级/--system）
│   └── uninstall.sh      # 标准卸载脚本
├── scripts/
│   ├── run-demo.sh       # 开发期直接运行
│   ├── install.sh        # 委托 packaging/install.sh
│   ├── uninstall.sh      # 委托 packaging/uninstall.sh
│   ├── validate_plugin.py# 插件包规范校验
│   └── build-dist.sh     # 生成可分发压缩包（tar.gz / zip / 源码包 / SHA256）
├── docs/
│   ├── DESIGN.md         # DTK / HIG / 行云规范落地对照
│   └── PACKAGING.md      # 插件包规范与分发包说明
└── LICENSE (MIT)
```

## 快速开始

```bash
# 需要 Deepin 27（dde-shell 6.x / treeland）+ DTK6 运行时，无需编译
./scripts/run-demo.sh

# 可选：安装到用户级目录并自启动
./scripts/install.sh

# 构建可分发压缩包（输出到 dist/，含 tar.gz/zip 与 SHA256SUMS）
./scripts/build-dist.sh
```

开发期也可以不安装，直接用环境变量指定包路径：

```bash
DDE_SHELL_PLUGIN_PATH="$PWD" DDE_SHELL_PACKAGE_PATH="$PWD" \
  /usr/bin/dde-shell -p org.example.dtkwidget
```

卸载：

```bash
rm -rf ~/.local/share/dde-shell/org.example.dtkwidget \
       ~/.config/autostart/org.example.dtkwidget.desktop
```

## 关键技术点

| 需求 | 实现 |
|---|---|
| 宿主/进程入口 | `metadata.json`（`ContainmentType: Panel`, `Category: DDE`）+ `dde-shell -p org.example.dtkwidget` |
| 桌面层定位 | `DLayerShellWindow.anchors: AnchorBottom \| AnchorLeft`、`layer: LayerBackground`、`margins: 96/40` |
| 不抢焦点/点击穿透 | `Qt.WindowTransparentForInput \| Qt.WindowDoesNotAcceptFocus`、`KeyboardInteractivityNone` |
| DTK 外观 | `D.DWindow.enabled/windowRadius/enableBlurWindow/shadowOffset/borderColor` |
| 毛玻璃 | `D.StyledBehindWindowBlur { control: parent }` |
| 主题 | `palette: D.DTK.palette`，`D.DTK.themeType === D.ApplicationHelper.DarkType` |
| 字阶 | `D.DTK.fontManager.t2 / t7 / t9` |

## 已知限制

- 位于桌面背景层，会被普通应用窗口遮挡（符合桌面小组件预期）
- 位置/尺寸写死在 QML（如需拖动/多实例/持久化需自行实现）
- 若要让小组件接收点击，需去掉 `Qt.WindowTransparentForInput` 并按需调整
  `keyboardInteractivity`
- 依赖 dde-shell 非公开 QML API（`org.deepin.ds`），升级需回归测试

## License

MIT