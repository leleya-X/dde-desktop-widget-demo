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
    // 编辑模式下允许接收鼠标输入以拖动小组件
    flags: editMode ? Qt.FramelessWindowHint
                    : (Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus)

    readonly property bool isDark: D.DTK.themeType === D.ApplicationHelper.DarkType
    property date now: new Date()
    readonly property var weekdays: ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    // 由插件管理器拖动放置时写入 placement.json（含落点 x/y）
    property real posX: -1
    property real posY: -1
    readonly property bool hasPlacement: posX >= 0 && posY >= 0
    property bool editMode: false
    property bool dragging: false
    readonly property string widgetId: "org.example.dtkwidget"

    function loadPlacement() {
        var xhr = new XMLHttpRequest()
        try {
            xhr.open("GET", Qt.resolvedUrl("placement.json"), false)
            xhr.send()
            if (xhr.status === 200) {
                var p = JSON.parse(xhr.responseText)
                if (!dragging && typeof p.x === "number" && typeof p.y === "number") {
                    var nx = Math.max(0, Math.round(p.x - width / 2))
                    var ny = Math.max(0, Math.round(p.y - height / 2))
                    if (nx !== posX) posX = nx
                    if (ny !== posY) posY = ny
                }
                editMode = p.editMode === true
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

    // 轮询 placement.json：编辑模式切换、其他位置更新实时生效
    Timer {
        interval: 300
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

    // 编辑模式提示边框
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: "transparent"
        border.width: 2
        border.color: "#80ff9800"
        visible: root.editMode
        z: 10
    }

    // 编辑模式下实时拖动移动（实时更新 DLayerShellWindow 边距）
    MouseArea {
        id: dragArea
        anchors.fill: parent
        z: 20
        enabled: root.editMode
        hoverEnabled: root.editMode
        acceptedButtons: Qt.LeftButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor
                                   : (root.editMode ? Qt.OpenHandCursor : Qt.ArrowCursor)

        property real pressOffX: 0
        property real pressOffY: 0

        onPressed: function(mouse) {
            if (!root.editMode)
                return
            pressOffX = mouse.x
            pressOffY = mouse.y
            root.dragging = true
        }
        onPositionChanged: function(mouse) {
            if (!root.dragging)
                return
            var g = mapToGlobal(mouse.x, mouse.y)
            root.posX = Math.max(0, Math.round(g.x - pressOffX))
            root.posY = Math.max(0, Math.round(g.y - pressOffY))
        }
        onReleased: {
            if (!root.dragging)
                return
            root.dragging = false
            var xhr = new XMLHttpRequest()
            try {
                xhr.open("GET", "http://127.0.0.1:38291/move?id=" + encodeURIComponent(root.widgetId)
                         + "&x=" + Math.round(root.posX + root.width / 2)
                         + "&y=" + Math.round(root.posY + root.height / 2), true)
                xhr.send()
            } catch (e) { }
        }
    }
}
