// SPDX-License-Identifier: MIT
// 桌面 DTK 插件 Demo：实时时钟小组件（dde-shell QML-only 面板插件）
// 宿主/定位: org.deepin.ds (DLayerShellWindow)
// 视觉/控件: org.deepin.dtk (DWindow、毛玻璃、字阶、调色板)
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.deepin.ds 1.0
import org.deepin.dtk 1.0 as D

Window {
    id: root
    width: 300
    height: 128
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus

    readonly property bool isDark: D.DTK.themeType === D.ApplicationHelper.DarkType
    property date now: new Date()
    readonly property var weekdays: ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    // 标准组件设置（由管理器读取同目录 settings.json 后写入实例状态文件的 config 字段）
    property bool showDate: true
    property bool showSeconds: true
    property int hourFormat: 0 // 0 = 24 小时制，1 = 12 小时制
    property string dateFormat: "M月d日"
    property int windowRadius: 18

    // 宿主（管理器）以位置参数为本实例传入独立状态文件：
    //   dde-plugin-manager-instance=file:///.../<instance>.json
    // 多实例时每个实例一个文件。没有这个参数时保持隐藏、不读取任何文件——
    // 实例只能由 dde-plugin-manager 创建；这也避免 DDE 的 -C DDE 服务把插件
    // 当作系统 applet 自动加载成一个不受管理器控制的窗口。
    // 位置由宿主写入，这里只负责读取并应用，不负责编辑模式/拖动。
    readonly property string instancePrefix: "dde-plugin-manager-instance="
    readonly property string stateUrl: {
        var args = Qt.application.arguments
        for (var i = 0; i < args.length; ++i) {
            if (args[i].indexOf(instancePrefix) === 0)
                return args[i].substring(instancePrefix.length)
        }
        return ""
    }
    readonly property bool managerManaged: stateUrl.length > 0
    visible: managerManaged
    property real posX: -1
    property real posY: -1
    readonly property bool hasPlacement: posX >= 0 && posY >= 0

    function loadPlacement() {
        if (stateUrl.length === 0)
            return
        var xhr = new XMLHttpRequest()
        try {
            xhr.open("GET", root.stateUrl, false)
            xhr.send()
            if (xhr.status === 200) {
                var p = JSON.parse(xhr.responseText)
                var w = root.width
                var h = root.height
                if (typeof p.width === "number" && p.width > 0)
                    w = Math.round(p.width)
                if (typeof p.height === "number" && p.height > 0)
                    h = Math.round(p.height)
                if (w !== root.width)
                    root.width = w
                if (h !== root.height)
                    root.height = h
                if (typeof p.x === "number" && typeof p.y === "number") {
                    var nx = Math.max(0, Math.round(p.x - w / 2))
                    var ny = Math.max(0, Math.round(p.y - h / 2))
                    if (nx !== posX) posX = nx
                    if (ny !== posY) posY = ny
                }
                var clockConfig = p.config && p.config.clock ? p.config.clock : null
                if (clockConfig && clockConfig.display) {
                    var display = clockConfig.display
                    if (typeof display.showDate === "boolean")
                        root.showDate = display.showDate
                    if (typeof display.showSeconds === "boolean")
                        root.showSeconds = display.showSeconds
                    if (typeof display.hourFormat === "number")
                        root.hourFormat = display.hourFormat
                    if (typeof display.dateFormat === "string")
                        root.dateFormat = display.dateFormat
                }
                if (clockConfig && clockConfig.appearance) {
                    var appearance = clockConfig.appearance
                    if (typeof appearance.windowRadius === "number")
                        root.windowRadius = appearance.windowRadius
                }
            }
        } catch (e) { }
    }

    // ---- DTK 桌面小组件外观（HIG/行云：大圆角、轻阴影、毛玻璃） ----
    D.DWindow.enabled: true
    D.DWindow.windowRadius: root.windowRadius
    D.DWindow.enableBlurWindow: true
    D.DWindow.shadowOffset: Qt.point(0, 6)
    D.DWindow.shadowColor: Qt.rgba(0, 0, 0, isDark ? 0.30 : 0.12)
    D.DWindow.borderColor: Qt.rgba(0, 0, 0, isDark ? 0.7 : 0.1)
    palette: D.DTK.palette

    // ---- 桌面背景层：左下角，不抢焦点、不拦输入（点击穿透） ----
    DLayerShellWindow.anchors: hasPlacement ? (DLayerShellWindow.AnchorTop | DLayerShellWindow.AnchorLeft)
                                            : (DLayerShellWindow.AnchorBottom | DLayerShellWindow.AnchorLeft)
    DLayerShellWindow.layer: DLayerShellWindow.LayerBackground
    DLayerShellWindow.topMargin: hasPlacement ? posY : 0
    DLayerShellWindow.bottomMargin: hasPlacement ? 0 : 96
    DLayerShellWindow.leftMargin: hasPlacement ? posX : 40
    DLayerShellWindow.keyboardInteractivity: DLayerShellWindow.KeyboardInteractivityNone

    Timer {
        interval: 1000
        running: root.managerManaged
        repeat: true
        onTriggered: root.now = new Date()
    }

    // 跟随宿主写入的位置（管理器编辑拖动时实时更新）
    Timer {
        interval: 30
        running: root.managerManaged
        repeat: true
        onTriggered: root.loadPlacement()
    }

    Component.onCompleted: {
        if (root.managerManaged)
            loadPlacement()
    }

    D.StyledBehindWindowBlur {
        control: parent
        anchors.fill: parent
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 16

        D.Label {
            text: Qt.formatTime(root.now, root.hourFormat === 1 ? "hh:mm AP" : "HH:mm")
            font: D.DTK.fontManager.t2
            color: D.DTK.palette.windowText
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            visible: root.showDate || root.showSeconds
            Layout.preferredWidth: 1
            Layout.preferredHeight: 52
            Layout.alignment: Qt.AlignVCenter
            color: D.DTK.palette.windowText
            opacity: 0.15
        }

        ColumnLayout {
            visible: root.showDate || root.showSeconds
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            D.Label {
                visible: root.showDate
                text: Qt.formatDate(root.now, root.dateFormat) + " " + root.weekdays[root.now.getDay()]
                font: D.DTK.fontManager.t7
                color: D.DTK.palette.windowText
                Layout.fillWidth: true
            }
            D.Label {
                visible: root.showSeconds
                text: Qt.formatTime(root.now, root.hourFormat === 1 ? "hh:mm:ss AP" : "HH:mm:ss")
                font: D.DTK.fontManager.t9
                color: D.DTK.palette.windowText
                opacity: 0.6
                Layout.fillWidth: true
            }
        }
    }
}
