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
- 每个实例可独立设置（编辑器中的“配置时钟”）：显示日期/秒、12/24 小时制、
  日期格式、窗口圆角；设置由 `settings.json`（DTK DSettings JSON）
  描述，值保存在实例状态文件的 `config` 中
- 可由管理器创建多个彼此独立的实例；每个实例的位置由宿主
  （`dde-plugin-manager`）通过独立状态文件下发，QML 只读取并应用，
  自身不包含编辑模式/拖动/缩放逻辑
- 编辑模式下可由宿主拖动四边/四角调整实例大小；QML 从状态文件读取
  `width`/`height` 并应用到窗口
- 管理器卡片使用 `preview.png` 作为插件预览图（不再显示描述文字和底部拖动提示）

## 宿主位置协议（支持多实例）

- 插件包只声明小组件类型；同一类型可以有多个实例，每个实例有独立 UUID 和状态文件
  `~/.config/dde-plugin-manager/instances/<uuid>.json`。
- 管理器启动每个实例时传入普通位置参数：
  `dde-shell -p org.example.dtkwidget dde-plugin-manager-instance=file:///.../<uuid>.json`。
  QML 从 `Qt.application.arguments` 中取出该 URL，每 30 ms 读取其中的
  `x`/`y`/`width`/`height`/`config`（中心与尺寸，逻辑像素）并应用。**没有该参数时窗口保持隐藏且不读取任何文件**——实例
  只能由管理器创建。旧版单实例 `placement.json` 仍会在管理器首次启动时迁移为实例
  状态文件并改名为 `placement.json.migrated`。
- 状态文件由管理器原子更新，包含 `id`、`pluginId`、`x`、`y`、`width`、`height`
  以及预留给按实例配置的 `config`；实例之间互不影响。
- 读取状态文件依赖 `QML_XHR_ALLOW_FILE_READ=1`，由管理器启动插件时设置。
  安装脚本不再写插件自启动；所有实例由管理器按状态文件拉起。
- `metadata.json` 的 `Category` 使用 `DesktopWidget`，不能用 `DDE`：dde-shell 的
  `-C DDE` 服务会把 `Category: DDE` 的第三方插件当作系统 applet 自动加载，绕过
  管理器（旧版 demo 曾因此出现一个不受管理器控制、且因缺环境变量反复报
  XMLHttpRequest 警告的实例）。管理器扫描插件类型不依赖 `Category`。
- `metadata.json` 的 `Plugin.Width` / `Plugin.Height` 声明小组件默认尺寸（300×128），
  作为新实例的初始尺寸；编辑模式随后使用实例状态文件里的 `width`/`height`。
  可选的 `Plugin.MinWidth` / `Plugin.MinHeight` 声明缩放最小尺寸；未声明时管理器
  按默认宽高的一半兜底。
- 可选的 `settings.json` 使用 DTK DSettings JSON；管理器用 DTK `DSettingsDialog`
  生成设置界面，并把选项值按分组写入实例状态文件的 `config` 对象，例如
  `config.clock.display.showSeconds` / `config.clock.appearance.windowRadius`。
- 可选的 `Preview` 指向插件包内的预览图（默认也会查找 `preview.png`、`preview.jpg`、
  `preview.jpeg`、`preview.webp`、`preview.svg`），用于插件管理器卡片。
- 编辑模式、拖动、输入捕获全部在 `dde-plugin-manager` 里完成（对应 KDE Plasma 中由
  plasmashell 管理 applet 位置的分工），本 demo 只作为被宿主摆放的 applet。

## 目录结构

```
.
├── VERSION               # 发布版本号（打包脚本读取）
├── HELP.md               # 用户操作与插件构建帮助（随安装包分发）
├── org.example.dtkwidget/
│   ├── metadata.json     # ContainmentType: Panel
│   ├── settings.json     # DTK DSettings 配置描述（可选）
│   ├── preview.png       # 管理器卡片使用的插件预览图
│   └── main.qml          # 小组件 QML
├── packaging/
│   ├── install.sh        # 标准安装脚本（用户级/--system）
│   └── uninstall.sh      # 标准卸载脚本
├── scripts/
│   ├── run-demo.sh       # 已废弃：现在提示用管理器创建实例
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
# 需要 Deepin 27（dde-shell 6.x / treeland）+ DTK6 运行时 + dde-plugin-manager，无需编译
./scripts/install.sh
./scripts/install.sh --help   # 安装、使用和插件构建帮助

# 实例只由 dde-plugin-manager 创建：打开管理器，把“时钟”卡片拖到桌面

# 构建可分发压缩包（输出到 dist/，含 tar.gz/zip 与 SHA256SUMS）
./scripts/build-dist.sh
```

完整帮助文件为 `HELP.md`，也会随安装包一起分发。

直接运行 `dde-shell -p org.example.dtkwidget` 时没有管理器实例参数，插件会保持隐藏。

卸载：

```bash
rm -rf ~/.local/share/dde-shell/org.example.dtkwidget \
       ~/.config/autostart/org.example.dtkwidget.desktop
```

## 关键技术点

| 需求 | 实现 |
|---|---|
| 宿主/进程入口 | 管理器用 `dde-shell -p org.example.dtkwidget dde-plugin-manager-instance=...` 启动每个实例 |
| 实例显示条件 | 只有 `Qt.application.arguments` 带管理器实例参数时才 `visible`；否则隐藏并不读文件 |
| 桌面层定位 | `DLayerShellWindow.anchors: AnchorBottom \| AnchorLeft`、`layer: LayerBackground`、`margins: 96/40` |
| 不抢焦点/点击穿透 | `Qt.WindowTransparentForInput \| Qt.WindowDoesNotAcceptFocus`、`KeyboardInteractivityNone` |
| DTK 外观 | `D.DWindow.enabled/windowRadius/enableBlurWindow/shadowOffset/borderColor` |
| 毛玻璃 | `D.StyledBehindWindowBlur { control: parent }` |
| 主题 | `palette: D.DTK.palette`，`D.DTK.themeType === D.ApplicationHelper.DarkType` |
| 字阶 | `D.DTK.fontManager.t2 / t7 / t9` |

## 已知限制

- 位于桌面背景层，会被普通应用窗口遮挡（符合桌面小组件预期）
- 实例只由 `dde-plugin-manager` 创建/启动；没有管理器时不会显示
- 若要让小组件接收点击，需去掉 `Qt.WindowTransparentForInput` 并按需调整
  `keyboardInteractivity`
- 依赖 dde-shell 非公开 QML API（`org.deepin.ds`），升级需回归测试

## License

MIT
