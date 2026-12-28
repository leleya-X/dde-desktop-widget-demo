// SPDX-License-Identifier: MIT
// 纯红底色测试组件：不启用 D.DWindow / 毛玻璃，只验证 widgetshost 是否能创建并显示 QML 窗口。
import QtQuick
import QtQuick.Window
import org.deepin.ds
import org.deepin.dtk as D

Window {
    id: root
    width: 300
    height: 200
    color: isDark ? "green" : "red"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    visible: hostManaged

    readonly property bool isDark: D.DTK.themeType === D.ApplicationHelper.DarkType
    property bool hostManaged: false
    property var hostState: ({})
    property real posX: -1
    property real posY: -1
    readonly property bool hasPlacement: posX >= 0 && posY >= 0

    function loadPlacement() {
        var p = hostState
        if (!p)
            return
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
    }

    Timer {
        interval: 30
        running: root.hostManaged
        repeat: true
        onTriggered: root.loadPlacement()
    }

    Component.onCompleted: {
        if (root.hostManaged)
            loadPlacement()
    }

    DLayerShellWindow.anchors: hasPlacement
        ? (DLayerShellWindow.AnchorTop | DLayerShellWindow.AnchorLeft)
        : (DLayerShellWindow.AnchorBottom | DLayerShellWindow.AnchorLeft)
    DLayerShellWindow.layer: DLayerShellWindow.LayerButtom
    DLayerShellWindow.topMargin: hasPlacement ? posY : 0
    DLayerShellWindow.bottomMargin: hasPlacement ? 0 : 96
    DLayerShellWindow.leftMargin: hasPlacement ? posX : 40
    DLayerShellWindow.keyboardInteractivity: DLayerShellWindow.KeyboardInteractivityNone

    Item {
        anchors.fill: parent
        visible: !root.isDark

        D.BoxShadow {
            anchors.centerIn: parent
            width: 140
            height: 140
            hollow: true
            cornerRadius: 0
            spread: 0
            shadowColor: Qt.rgba(0, 0, 0, 0.35)
            shadowBlur: 24
            shadowOffsetX: 0
            shadowOffsetY: 8
        }

        Rectangle {
            anchors.centerIn: parent
            width: 140
            height: 140
            radius: 0
            color: Qt.rgba(1.0, 1.0, 0.0, 0.6)
        }
    }
}
