# 插件包规范与分发

## 1. 标准插件包目录（dde-shell QML-only 插件）

```
org.example.dtkwidget/
├── metadata.json    # Plugin: Version / Id / Url / ContainmentType / Category / Visibility /
│                    #         Width / Height / MinWidth / MinHeight / Preview
├── preview.png      # 可选：插件管理器卡片预览图（默认也会查找 preview.*）
├── settings.json    # 可选：DTK DSettings 配置描述（管理器生成标准设置界面）
└── main.qml         # 入口 QML（import org.deepin.ds 1.0）
```

约定：
- 目录名必须与 `metadata.json` 的 `Plugin.Id` 一致
- 桌面小组件插件：`ContainmentType: "Panel"`、`Category: "DesktopWidget"`、
  `Visibility: "Public"`。**不要用 `Category: "DDE"`**：dde-shell 的 `-C DDE`
  服务会把它当系统 applet 自动加载，绕过 dde-plugin-manager 的实例生命周期。
- 系统安装路径：`/usr/share/dde-shell/<Id>/`
- 用户安装路径：`~/.local/share/dde-shell/<Id>/`
- 包内只放插件文件，可加 `translations/`（dde-shell 会按插件 Id 查找翻译）
- 可选 `settings.json` 使用 DTK DSettings JSON（根 `groups` 数组）。管理器编辑模式
  的“配置<组件名>”使用 `DSettingsDialog` 渲染它，并把值保存到实例的 `config`
  对象中；QML 从实例状态文件读取
- 由 `scripts/validate_plugin.py` 在打包前校验上述约定
- 如果希望组件支持编辑模式缩放，QML 需要读取实例状态文件里的 `width`/`height`
  并设置窗口大小；`metadata.json` 的 `Width`/`Height` 是新实例默认尺寸，
  可选 `MinWidth`/`MinHeight` 是缩放最小尺寸（缺省为默认尺寸的一半）
- 管理器卡片显示插件预览图：`metadata.json` 的 `Preview` 可指定包内图片路径，
  未指定时查找 `preview.png`/`preview.jpg`/`preview.jpeg`/`preview.webp`/
  `preview.svg`；没有预览图时显示占位图。卡片不再显示描述和拖动提示

## 2. 可分发压缩包

执行 `./scripts/build-dist.sh` 后在 `dist/` 生成：

| 文件 | 说明 |
|---|---|
| `org.example.dtkwidget-1.0.0.tar.gz` | 可安装插件包（tar.gz） |
| `org.example.dtkwidget-1.0.0.zip` | 同内容 zip |
| `dde-desktop-widget-demo-1.0.0.tar.gz` | 源码发布包 |
| `SHA256SUMS` | 上述文件的 SHA-256 校验和 |

可安装插件包内容：

```
org.example.dtkwidget-1.0.0/
├── org.example.dtkwidget/
│   ├── metadata.json
│   ├── preview.png
│   ├── settings.json
│   └── main.qml
├── install.sh
├── uninstall.sh
├── HELP.md
├── README.md
└── LICENSE
```

## 3. 使用方式

```bash
tar -xzf org.example.dtkwidget-1.0.0.tar.gz
cd org.example.dtkwidget-1.0.0
./install.sh          # 安装到 ~/.local/share/dde-shell；实例由 dde-plugin-manager 创建
./uninstall.sh        # 卸载
./install.sh --help   # 查看用户操作与插件构建帮助（完整内容见 HELP.md）
# 系统级安装/卸载（需要 root）：./install.sh --system / ./uninstall.sh --system
```

也可以不手动解包：在 `dde-plugin-manager` 里点击“新插件”，选择
`org.example.dtkwidget-<version>.tar.gz`、`.zip` 或已解包插件的 `metadata.json`，
管理器会校验并安装到 `~/.local/share/dde-shell/org.example.dtkwidget/`。

### 组件包

一个压缩包里包含多个标准插件目录时，`dde-plugin-manager` 会把它们作为
**组件包**一起安装，组件包名取压缩包文件名（不含扩展名）。例如：

```
我的组件包-1.0/
├── org.example.clock/
│   ├── metadata.json
│   ├── preview.png
│   └── main.qml
└── org.example.weather/
    ├── metadata.json
    └── main.qml
```

```bash
tar -czf 我的组件包-1.0.tar.gz 我的组件包-1.0/
```

安装后每个组件在管理器里都是一张卡片；点任意一张卡片的“卸载”，管理器会提示
“这个小组件属于‘我的组件包-1.0’组件包，删除该组件还会删除如下组件：...”，
确认后删除该组件包、所有组件目录以及桌面上所有相关实例。只有一个插件的压缩包
按普通插件处理，不记录为组件包。

安装到用户目录后，dde-shell 会自动扫描 `~/.local/share/dde-shell/<Id>/`。插件不会
自己显示：所有实例必须由 `dde-plugin-manager` 创建（打开管理器，把卡片拖到桌面）。
直接 `dde-shell -p org.example.dtkwidget` 时插件缺少管理器实例参数，会保持隐藏。
metadata 的 `Category` 不能是 `DDE`，否则 `dde-shell -C DDE` 会把它当作系统 applet
自动加载（当前使用 `DesktopWidget`）。

## 4. 版本管理

- 版本号位于仓库根目录 `VERSION` 文件（当前 `1.0.0`），打包脚本读取该文件生成文件名
- 发布前先修改 `VERSION` 与 `metadata.json`（如需）并提交
