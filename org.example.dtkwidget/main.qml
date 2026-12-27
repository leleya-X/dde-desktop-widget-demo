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
    visible: true
    width: 300
    height: 128
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus

    readonly property bool isDark: D.DTK.themeType === D.ApplicationHelper.DarkType
    property date now: new Date()
    readonly property var weekdays: ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    // 位置由宿主（插件管理器）写入 placement.json；这里只负责读取并应用，
    // 不负责编辑模式、不处理拖动——与 KDE Plasma 中 applet 只声明内容、
    // 位置由 plasmashell 管理的分工一致。
    property real posX: -1
    property real posY: -1
    readonly property bool hasPlacement: posX >= 0 && posY >= 0

    function loadPlacement() {
        var xhr = new XMLHttpRequest()
        try {
            xhr.open("GET", Qt.resolvedUrl("placement.json"), false)
            xhr.send()
            if (xhr.status === 200) {
                var p = JSON.parse(xhr.responseText)
                if (typeof p.x === "number" && typeof p.y === "number") {
                    var nx = Math.max(0, Math.round(p.x - width / 2))
                    var ny = Math.max(0, Math.round(p.y - height / 2))
                    if (nx !== posX) posX = nx
                    if (ny !== posY) posY = ny
                }
            }
        } catch (e) { }
    }

    // ---- DTK 桌面小组件外观（HIG/行云：大圆角、轻阴影、毛玻璃） ----
    D.DWindow.enabled: true
    D.DWindow.windowRadius: 18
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
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    // 跟随宿主写入的位置（管理器编辑拖动时实时更新）
    Timer {
        interval: 30
        running: true
        repeat: true
        onTriggered: root.loadPlacement()
    }

    Component.onCompleted: loadPlacement()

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
            text: Qt.formatTime(root.now, "HH:mm")
            font: D.DTK.fontManager.t2
            color: D.DTK.palette.windowText
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 52
            Layout.alignment: Qt.AlignVCenter
            color: D.DTK.palette.windowText
            opacity: 0.15
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            D.Label {
                text: Qt.formatDate(root.now, "M月d日") + " " + root.weekdays[root.now.getDay()]
                font: D.DTK.fontManager.t7
                color: D.DTK.palette.windowText
                Layout.fillWidth: true
            }
            D.Label {
                text: Qt.formatTime(root.now, "HH:mm:ss")
                font: D.DTK.fontManager.t9
                color: D.DTK.palette.windowText
                opacity: 0.6
                Layout.fillWidth: true
            }
        }
    }
}
