# 视觉规范落地：DTK + HIG + deepin 行云

## 时钟（`org.example.dtkwidget`）

| 规范要点 | 本 Demo 的实现 |
|---|---|
| 8px 栅格 | 外边距 24、间距 16、行内 2，均为 4/8 的倍数 |
| 大圆角 | 窗口圆角 18（`D.DWindow.windowRadius`） |
| 轻阴影 | `shadowOffset: (0, 6)`，深色 0.30 / 浅色 0.12 透明度 |
| 毛玻璃 | `enableBlurWindow: true` + `D.StyledBehindWindowBlur` |
| 字阶 | 时间 `t2`，日期 `t7`，秒数 `t9`，不写死字号 |
| 语义色 | 全部取自 `D.DTK.palette.windowText`，深浅色自动适配 |
| 分隔线 | 1px、15% 透明度，避免重线条 |
| 克制动效 | 时钟仅每秒一次文本刷新；控件演示面板 140ms 淡入，无装饰性循环动画 |
| 信息层级 | 时间最大、日期次之、秒数最弱（60% 透明度） |
| 层次 | 桌面背景层（`LayerBackground`），不遮挡应用窗口 |

## 控件演示（`org.example.dtkcontrols`）

- 布局：外边距 16，标题/开关/选项按钮同一行；主体显示当前选项的强调色圆点与提示；
  `D.FloatingPanel` 面板在标题行下方展开，覆盖主体但不遮住标题和按钮。
- 字阶：标题 `t4`，面板标题 `t6`，开关标签 `t8`，说明/提示 `t9`。
- 语义色：文字、面板、开关和按钮均跟随 `D.DTK.palette`。亮暗模式通过
  `D.ApplicationHelper.setPaletteType()` 切换本实例进程的调色板，不修改系统主题。
- 选项：三个 `D.RadioButton` 用 `ButtonGroup` 互斥，分别对应蓝/绿/橙强调色；
  一个 `D.CheckBox` 控制说明文字显隐。选项状态只保存在当前运行实例内。
- 面板：内嵌 `D.FloatingPanel`，不使用额外弹出窗口；展开/收起通过透明度动画和
  `enabled` 控制，避免在桌面层壳窗口上依赖 popup surface。
- 交互层级：使用 `LayerButtom`（桌面图标之上、普通应用窗口之下）接收鼠标；
  保留 `WindowDoesNotAcceptFocus` 和 `KeyboardInteractivityNone`，不抢键盘焦点。
- 编辑器交互仍由管理器接管：编辑模式下管理器编辑层覆盖并负责拖动、缩放、配置和删除。

交互约定：时钟是纯展示型组件，设置 `WindowTransparentForInput` 并使用
`LayerBackground` 实现点击穿透；控件演示是交互型组件，使用 `LayerButtom` 和
可点击窗口。需要键盘输入的交互组件可再调整 `keyboardInteractivity`。
