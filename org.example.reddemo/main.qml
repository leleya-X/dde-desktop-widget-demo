// SPDX-License-Identifier: MIT
// 纯红底色测试组件：不启用 D.DWindow / 毛玻璃，只验证 widgetshost 是否能创建并显示 QML 窗口。
import QtQuick
import QtQuick.Window
import org.deepin.ds 1.0

Window {
    id: root
    width: 300
    height: 200
    color: "red"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
    visible: hostManaged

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

    Text {
        anchors.centerIn: parent
        text: "RED TEST"
        color: "white"
        font.pixelSize: 36
        font.bold: true
    }
}
