// SPDX-License-Identifier: MIT
// DDE 桌面小组件：KDE Connect 设备状态
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.deepin.ds 1.0
import org.deepin.dtk 1.0 as D
import "backend"
import "components"

Window {
    id: root
    objectName: "kdeConnectWidget"
    width: 400
    height: 300
    color: "transparent"
    // 交互型小组件：需要点击 Ping / 响铃，因此不能使用 WindowTransparentForInput。
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus

    readonly property color primaryTextColor: D.DTK.palette.windowText
    readonly property color accentColor: "#3b82f6"
    readonly property color onlineColor: "#2eb67d"
    readonly property color offlineColor: "#9aa0a6"

    // 标准组件设置（由管理器读取 settings.json 后写入实例状态文件的 config 字段）
    property bool showOffline: true
    property bool showNetwork: true
    property string toastText: ""
    property bool toastSuccess: true

    // 管理器为每个实例传入独立状态文件：
    //   dde-plugin-manager-instance=file:///.../<uuid>.json
    // 没有该参数时保持隐藏，不读取任何文件。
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

    KdeConnectBridge {
        id: bridge
        active: root.managerManaged
        onActionMessage: (message, success) => root.showToast(message, success)
    }

    readonly property var visibleDevices: {
        var result = []
        for (var i = 0; i < bridge.devices.length; ++i) {
            var device = bridge.devices[i]
            if (root.showOffline || device.reachable)
                result.push(device)
        }
        return result
    }

    readonly property int onlineCount: {
        var count = 0
        for (var i = 0; i < bridge.devices.length; ++i) {
            if (bridge.devices[i].reachable)
                ++count
        }
        return count
    }

    readonly property string emptyTitle: {
        if (!bridge.ready)
            return qsTr("正在查找 KDE Connect…")
        if (!bridge.available)
            return qsTr("KDE Connect 未运行")
        if (bridge.devices.length === 0)
            return qsTr("还没有配对的设备")
        if (visibleDevices.length === 0)
            return qsTr("已配对设备当前离线")
        return ""
    }

    readonly property string emptyHint: {
        if (!bridge.ready)
            return qsTr("正在连接 KDE Connect 的 D-Bus 服务")
        if (!bridge.available)
            return qsTr("请先安装并启动 KDE Connect")
        if (bridge.devices.length === 0)
            return qsTr("在 KDE Connect 中配对手机或平板后会自动显示")
        if (visibleDevices.length === 0)
            return qsTr("在组件配置中开启“显示离线设备”即可查看")
        return ""
    }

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
                var config = p.config && p.config.kdeconnect ? p.config.kdeconnect : null
                if (config && config.display) {
                    var display = config.display
                    if (typeof display.showOffline === "boolean")
                        root.showOffline = display.showOffline
                    if (typeof display.showNetwork === "boolean")
                        root.showNetwork = display.showNetwork
                }
            }
        } catch (e) { }
    }

    function networkText(device) {
        var parts = []
        if (device.networkType)
            parts.push(device.networkType)
        if (device.signalStrength >= 0)
            parts.push(qsTr("信号 %1/4").arg(device.signalStrength))
        return parts.join(" · ")
    }

    function showToast(message, success) {
        root.toastText = message
        root.toastSuccess = success
        toast.opacity = 1
        toastTimer.restart()
    }

    // ---- DTK 小组件外观 ----
    D.DWindow.enabled: true
    D.DWindow.windowRadius: 18
    D.DWindow.enableBlurWindow: true
    D.DWindow.shadowOffset: Qt.point(0, 6)
    D.DWindow.shadowColor: Qt.rgba(0, 0, 0, 0.22)
    D.DWindow.borderColor: Qt.rgba(0, 0, 0, 0.18)
    palette: D.DTK.palette

    // 交互型插件放在 LayerButtom，位于桌面图标/壁纸之上、普通应用窗口之下。
    DLayerShellWindow.anchors: hasPlacement
        ? (DLayerShellWindow.AnchorTop | DLayerShellWindow.AnchorLeft)
        : (DLayerShellWindow.AnchorBottom | DLayerShellWindow.AnchorLeft)
    DLayerShellWindow.layer: DLayerShellWindow.LayerButtom
    DLayerShellWindow.topMargin: hasPlacement ? posY : 0
    DLayerShellWindow.bottomMargin: hasPlacement ? 0 : 96
    DLayerShellWindow.leftMargin: hasPlacement ? posX : 40
    DLayerShellWindow.keyboardInteractivity:
        DLayerShellWindow.KeyboardInteractivityNone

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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            D.Label {
                objectName: "titleLabel"
                text: qsTr("KDE Connect")
                font: D.DTK.fontManager.t4
                color: root.primaryTextColor
                textFormat: Text.PlainText
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            D.Label {
                text: qsTr("%1 台在线").arg(root.onlineCount)
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                visible: bridge.available && bridge.devices.length > 0
                Layout.alignment: Qt.AlignVCenter
            }
        }

        ListView {
            id: deviceList
            objectName: "deviceList"
            visible: root.visibleDevices.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: root.visibleDevices
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: card
                required property var modelData
                width: ListView.view.width
                height: 76
                color: "transparent"
                radius: 12

                readonly property bool hasBattery: card.modelData.hasBattery
                readonly property bool hasNetwork: root.showNetwork && card.modelData.hasNetwork
                readonly property bool hasActions: card.modelData.reachable
                    && (card.modelData.hasPing || card.modelData.hasFindMyPhone)
                readonly property bool hasInfo: card.hasBattery || card.hasNetwork

                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: root.primaryTextColor
                    opacity: card.modelData.reachable ? 0.06 : 0.04
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 12
                    opacity: card.modelData.reachable ? 1 : 0.62

                    Rectangle {
                        Layout.preferredWidth: 36
                        Layout.preferredHeight: 36
                        Layout.alignment: Qt.AlignVCenter
                        radius: 18
                        color: card.modelData.reachable ? root.accentColor : root.offlineColor

                        D.Label {
                            anchors.centerIn: parent
                            text: (card.modelData.name || "?").charAt(0).toUpperCase()
                            color: "white"
                            font: D.DTK.fontManager.t7
                            textFormat: Text.PlainText
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            D.Label {
                                text: card.modelData.name
                                font: D.DTK.fontManager.t7
                                color: root.primaryTextColor
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                            }

                            Rectangle {
                                Layout.preferredWidth: 8
                                Layout.preferredHeight: 8
                                Layout.alignment: Qt.AlignVCenter
                                radius: 4
                                color: card.modelData.reachable ? root.onlineColor : root.offlineColor
                            }

                            D.Label {
                                text: card.modelData.reachable ? qsTr("在线") : qsTr("离线")
                                font: D.DTK.fontManager.t9
                                color: root.primaryTextColor
                                opacity: 0.62
                                textFormat: Text.PlainText
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: card.hasInfo

                            RowLayout {
                                visible: card.hasBattery
                                spacing: 5

                                Rectangle {
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 12
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: 3
                                    color: "transparent"
                                    border.width: 1
                                    border.color: root.primaryTextColor

                                    Rectangle {
                                        x: 2
                                        y: 2
                                        height: parent.height - 4
                                        width: Math.max(1,
                                            (parent.width - 4)
                                            * Math.max(0, Math.min(100, card.modelData.batteryCharge))
                                            / 100)
                                        radius: 1
                                        color: root.onlineColor
                                    }
                                }

                                D.Label {
                                    text: card.modelData.batteryCharge + "%"
                                    font: D.DTK.fontManager.t9
                                    color: root.primaryTextColor
                                    opacity: 0.65
                                    textFormat: Text.PlainText
                                }

                                D.Label {
                                    visible: card.modelData.batteryCharging
                                    text: qsTr("充电中")
                                    font: D.DTK.fontManager.t9
                                    color: root.primaryTextColor
                                    opacity: 0.5
                                    textFormat: Text.PlainText
                                }
                            }

                            D.Label {
                                visible: card.hasNetwork
                                text: root.networkText(card.modelData)
                                font: D.DTK.fontManager.t9
                                color: root.primaryTextColor
                                opacity: 0.65
                                textFormat: Text.PlainText
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 6
                        visible: card.hasActions

                        ActionButton {
                            visible: card.modelData.hasPing
                            label: qsTr("Ping")
                            onClicked: bridge.ping(card.modelData.deviceId, card.modelData.name)
                        }

                        ActionButton {
                            visible: card.modelData.hasFindMyPhone
                            label: qsTr("响铃")
                            onClicked: bridge.ring(card.modelData.deviceId, card.modelData.name)
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: root.visibleDevices.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            Item { Layout.fillHeight: true }

            D.Label {
                objectName: "emptyTitle"
                text: root.emptyTitle
                font: D.DTK.fontManager.t6
                color: root.primaryTextColor
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            D.Label {
                text: root.emptyHint
                visible: text.length > 0
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            Item { Layout.fillHeight: true }
        }
    }

    Rectangle {
        id: toast
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        width: Math.min(parent.width - 32, 300)
        height: toastLabel.implicitHeight + 16
        radius: 8
        color: root.toastSuccess
            ? Qt.rgba(0, 0, 0, 0.78)
            : Qt.rgba(0.45, 0.08, 0.08, 0.94)
        opacity: 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }

        D.Label {
            id: toastLabel
            x: 12
            y: 8
            width: toast.width - 24
            text: root.toastText
            color: "white"
            font: D.DTK.fontManager.t9
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Timer {
        id: toastTimer
        interval: 2800
        repeat: false
        onTriggered: toast.opacity = 0
    }
}
