# 视觉规范落地：DTK + HIG + deepin 行云

| 规范要点 | 本 Demo 的实现 |
|---|---|
| 8px 栅格 | 外边距 24、间距 16、行内 2，均为 4/8 的倍数 |
| 大圆角 | 窗口圆角 18（`D.DWindow.windowRadius`） |
| 轻阴影 | `shadowOffset: (0, 6)`，深色 0.30 / 浅色 0.12 透明度 |
| 毛玻璃 | `enableBlurWindow: true` + `D.StyledBehindWindowBlur` |
| 字阶 | 时间 `t2`，日期 `t7`，秒数 `t9`，不写死字号 |
| 语义色 | 全部取自 `D.DTK.palette.windowText`，深浅色自动适配 |
| 分隔线 | 1px、15% 透明度，避免重线条 |
| 克制动效 | 仅每秒一次文本刷新，无装饰动画 |
| 信息层级 | 时间最大、日期次之、秒数最弱（60% 透明度） |
| 层次 | 桌面背景层（`LayerBackground`），不遮挡应用窗口 |

交互约定：当前为纯展示型小组件，设置 `WindowTransparentForInput` 实现点击穿透；
如需交互（如点击弹出日历）可移除该 flag 并改用 `LayerTop`/`LayerOverlay`。