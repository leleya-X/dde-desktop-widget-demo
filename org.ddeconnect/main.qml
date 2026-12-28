// SPDX-License-Identifier: MIT
// DDE 桌面小组件：ddeconnect 设备状态与设备操作
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs as QD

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
    // 交互型小组件：需要点击设备条目，因此不能使用 WindowTransparentForInput。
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

    // 设备列表页 / 设备展开页 / 设备动作二级页。
    property string page: "devices"
    property string selectedDeviceId: ""
    property string shareFileDeviceId: ""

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

    DdeConnectBridge {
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
            return qsTr("正在查找 ddeconnect…")
        if (!bridge.available)
            return qsTr("ddeconnect 未运行")
        if (bridge.devices.length === 0)
            return qsTr("还没有配对的设备")
        if (visibleDevices.length === 0)
            return qsTr("已配对设备当前离线")
        return ""
    }

    readonly property string emptyHint: {
        if (!bridge.ready)
            return qsTr("正在连接 ddeconnect 的 D-Bus 服务")
        if (!bridge.available)
            return qsTr("请先安装并启动 ddeconnect")
        if (bridge.devices.length === 0)
            return qsTr("在 ddeconnect 中配对手机或平板后会自动显示")
        if (visibleDevices.length === 0)
            return qsTr("在组件配置中开启“显示离线设备”即可查看")
        return ""
    }

    readonly property var selectedDevice: {
        for (var i = 0; i < bridge.devices.length; ++i) {
            if (bridge.devices[i].deviceId === root.selectedDeviceId)
                return bridge.devices[i]
        }
        return null
    }

    readonly property bool selectedReachable: !!selectedDevice && selectedDevice.reachable

    readonly property string pageTitle: {
        if (root.page === "device" && root.selectedDevice)
            return root.selectedDevice.name
        if (root.page === "share")
            return qsTr("分享")
        if (root.page === "commands")
            return qsTr("执行命令")
        if (root.page === "media")
            return qsTr("媒体")
        return qsTr("ddeconnect")
    }

    readonly property var selectedMedia: {
        var device = root.selectedDevice
        return device && device.mprisRemote ? device.mprisRemote : ({})
    }

    readonly property var selectedCommands: {
        var device = root.selectedDevice
        return device && device.remoteCommands ? device.remoteCommands : []
    }

    readonly property bool hasMediaPlayer: {
        var media = root.selectedMedia
        if (!media)
            return false
        var hasPlayers = !!(media.playerList && media.playerList.length > 0)
        var hasTitle = !!(media.title && media.title.length > 0)
        return hasPlayers || hasTitle
    }

    readonly property var deviceActions: {
        var device = root.selectedDevice
        if (!device)
            return []

        function has(plugin) {
            return device.supportedPlugins
                && device.supportedPlugins.indexOf(plugin) !== -1
        }

        var result = []
        if (has("kdeconnect_ping"))
            result.push({ key: "ping", label: qsTr("Ping"), iconName: "dialog-information", action: "ping" })
        if (has("kdeconnect_findmyphone"))
            result.push({ key: "ring", label: qsTr("响铃"), iconName: "call-start", action: "ring" })
        if (has("kdeconnect_share"))
            result.push({ key: "share", label: qsTr("分享"), iconName: "document-send", action: "share", subpage: true })
        if (has("kdeconnect_clipboard"))
            result.push({ key: "clipboard", label: qsTr("发送剪贴板"), iconName: "edit-paste", action: "clipboard" })
        if (has("kdeconnect_sftp"))
            result.push({ key: "files", label: qsTr("浏览文件"), iconName: "folder-remote", action: "files" })
        if (device.remoteCommands && device.remoteCommands.length > 0)
            result.push({ key: "commands", label: qsTr("执行命令"), iconName: "system-run", action: "commands", subpage: true })
        if (device.mprisRemote && device.mprisRemote.playerList !== undefined) {
            result.push({
                key: "media",
                label: qsTr("媒体"),
                detail: device.mprisRemote.title || "",
                iconName: "multimedia-player",
                action: "media",
                subpage: true
            })
        }
        if (device.remoteInputAvailable) {
            result.push({
                key: "remoteInput",
                label: qsTr("远程输入"),
                detail: device.remoteInputActive ? "" : qsTr("设备端未开启"),
                iconName: "input-keyboard",
                action: "remoteInput"
            })
        }
        return result
    }

    Connections {
        target: bridge
        function onDevicesChanged() {
            if (root.page !== "devices" && !root.deviceExists(root.selectedDeviceId)) {
                root.page = "devices"
                root.selectedDeviceId = ""
            }
        }
    }

    function deviceExists(deviceId) {
        for (var i = 0; i < bridge.devices.length; ++i) {
            if (bridge.devices[i].deviceId === deviceId)
                return true
        }
        return false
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
                var config = p.config && p.config.ddeconnect ? p.config.ddeconnect : null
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

    function showToast(message, success) {
        root.toastText = message
        root.toastSuccess = success
        toast.opacity = 1
        toastTimer.restart()
    }

    function openDevice(deviceId) {
        root.selectedDeviceId = deviceId
        root.page = "device"
    }

    function goBack() {
        if (root.page === "devices")
            return
        if (root.page === "device") {
            root.selectedDeviceId = ""
            root.page = "devices"
        } else {
            root.page = "device"
        }
    }

    function openShareFileDialog() {
        if (!root.selectedDevice || !root.selectedReachable)
            return
        root.shareFileDeviceId = root.selectedDevice.deviceId
        shareFileDialog.open()
    }

    function openShareInput(mode) {
        if (!root.selectedDevice || !root.selectedReachable)
            return
        shareInputWindow.openFor(mode, root.selectedDevice.deviceId, root.selectedDevice.name)
    }

    function openRemoteInput() {
        if (!root.selectedDevice || !root.selectedReachable)
            return
        remoteInputWindow.openFor(root.selectedDevice.deviceId, root.selectedDevice.name,
                                  root.selectedDevice.remoteInputActive)
    }

    function openMedia() {
        root.page = "media"
        if (root.selectedDevice)
            bridge.requestRemoteMedia(root.selectedDevice.deviceId)
    }

    function runDeviceAction(action) {
        if (!action || !root.selectedReachable || !root.selectedDevice)
            return
        switch (action.action) {
        case "ping":
            bridge.ping(root.selectedDevice.deviceId, root.selectedDevice.name)
            break
        case "ring":
            bridge.ring(root.selectedDevice.deviceId, root.selectedDevice.name)
            break
        case "share":
            root.page = "share"
            break
        case "clipboard":
            bridge.sendClipboard(root.selectedDevice.deviceId)
            break
        case "files":
            bridge.browseFiles(root.selectedDevice.deviceId)
            break
        case "commands":
            root.page = "commands"
            break
        case "media":
            openMedia()
            break
        case "remoteInput":
            openRemoteInput()
            break
        }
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

    Timer {
        interval: 7000
        running: root.page === "media"
        repeat: true
        onTriggered: {
            if (root.page === "media" && root.selectedDevice)
                bridge.requestRemoteMedia(root.selectedDevice.deviceId)
        }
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

            IconActionButton {
                visible: root.page !== "devices"
                iconName: "go-previous"
                buttonSize: 28
                iconSize: 16
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.goBack()
            }

            D.Label {
                objectName: "titleLabel"
                text: root.pageTitle
                font: D.DTK.fontManager.t4
                color: root.primaryTextColor
                textFormat: Text.PlainText
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.minimumWidth: 0
            }

            DeviceStatus {
                visible: root.page === "device" && !!root.selectedDevice
                    && (root.selectedDevice.hasBattery
                        || (root.showNetwork && root.selectedDevice.hasNetwork))
                device: root.selectedDevice
                showNetwork: root.showNetwork
                Layout.alignment: Qt.AlignVCenter
            }

            D.Label {
                text: qsTr("%1 台在线").arg(root.onlineCount)
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                visible: root.page === "devices" && bridge.available && bridge.devices.length > 0
                Layout.alignment: Qt.AlignVCenter
            }
        }

        ListView {
            id: deviceList
            objectName: "deviceList"
            visible: root.page === "devices" && root.visibleDevices.length > 0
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
                readonly property bool hasNetwork: root.showNetwork && !!card.modelData.hasNetwork
                readonly property bool hasInfo: card.hasBattery || card.hasNetwork

                Rectangle {
                    anchors.fill: parent
                    radius: card.radius
                    color: root.primaryTextColor
                    opacity: cardMouse.pressed
                        ? 0.16
                        : (cardMouse.containsMouse
                            ? (card.modelData.reachable ? 0.1 : 0.07)
                            : (card.modelData.reachable ? 0.06 : 0.04))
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

                        DeviceStatus {
                            visible: card.hasInfo
                            device: card.modelData
                            showNetwork: root.showNetwork
                            Layout.fillWidth: true
                        }
                    }

                    Image {
                        source: "image://ddeconnecticon/go-next"
                        sourceSize.width: 16
                        sourceSize.height: 16
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        Layout.alignment: Qt.AlignVCenter
                        fillMode: Image.PreserveAspectFit
                        asynchronous: false
                        smooth: true
                        opacity: 0.45
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openDevice(card.modelData.deviceId)
                }
            }
        }

        ColumnLayout {
            visible: root.page === "devices" && root.visibleDevices.length === 0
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

        // ---- 设备展开页 ----
        ColumnLayout {
            visible: root.page === "device"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            D.Label {
                visible: !!root.selectedDevice && !root.selectedReachable
                text: qsTr("设备当前离线，以下操作暂不可用")
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.65
                textFormat: Text.PlainText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
            }

            ListView {
                id: actionList
                visible: root.deviceActions.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: root.deviceActions
                boundsBehavior: Flickable.StopAtBounds

                delegate: ActionRow {
                    required property var modelData
                    width: ListView.view.width
                    iconName: modelData.iconName
                    label: modelData.label
                    detail: modelData.detail || ""
                    showChevron: modelData.subpage || false
                    interactive: root.selectedReachable
                    onClicked: root.runDeviceAction(modelData)
                }
            }

            D.Label {
                visible: root.deviceActions.length === 0 && !!root.selectedDevice
                text: qsTr("此设备没有可用的操作")
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                Layout.fillWidth: true
                Layout.fillHeight: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        // ---- 分享二级页 ----
        ColumnLayout {
            visible: root.page === "share"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2

            D.Label {
                text: qsTr("选择要分享的内容")
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.bottomMargin: 4
            }

            ActionRow {
                Layout.fillWidth: true
                iconName: "document-send"
                label: qsTr("分享文件")
                interactive: root.selectedReachable
                onClicked: root.openShareFileDialog()
            }

            ActionRow {
                Layout.fillWidth: true
                iconName: "edit-copy"
                label: qsTr("分享文本")
                interactive: root.selectedReachable
                onClicked: root.openShareInput("text")
            }

            ActionRow {
                Layout.fillWidth: true
                iconName: "web-browser"
                label: qsTr("分享链接")
                interactive: root.selectedReachable
                onClicked: root.openShareInput("link")
            }
        }

        // ---- 远程命令二级页 ----
        ColumnLayout {
            visible: root.page === "commands"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 2

            ListView {
                visible: root.selectedCommands.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: root.selectedCommands
                boundsBehavior: Flickable.StopAtBounds

                delegate: ActionRow {
                    required property var modelData
                    width: ListView.view.width
                    iconName: "system-run"
                    label: (modelData.name && modelData.name.length > 0)
                        ? modelData.name : modelData.key
                    interactive: root.selectedReachable
                    onClicked: bridge.triggerRemoteCommand(root.selectedDeviceId, modelData.key)
                }
            }

            D.Label {
                visible: root.selectedCommands.length === 0
                text: qsTr("此设备没有配置远程命令")
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                Layout.fillWidth: true
                Layout.fillHeight: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        // ---- 媒体二级页 ----
        ColumnLayout {
            visible: root.page === "media"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            Item { Layout.fillHeight: true }

            D.Label {
                visible: root.hasMediaPlayer
                text: root.selectedMedia.title || ""
                font: D.DTK.fontManager.t6
                color: root.primaryTextColor
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            D.Label {
                visible: root.hasMediaPlayer
                text: {
                    var parts = []
                    if (root.selectedMedia.artist)
                        parts.push(root.selectedMedia.artist)
                    if (root.selectedMedia.album)
                        parts.push(root.selectedMedia.album)
                    return parts.join(" · ")
                }
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.62
                textFormat: Text.PlainText
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                Layout.fillWidth: true
            }

            D.Label {
                visible: !root.hasMediaPlayer
                text: qsTr("此设备没有正在播放的媒体")
                font: D.DTK.fontManager.t9
                color: root.primaryTextColor
                opacity: 0.55
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            RowLayout {
                visible: root.hasMediaPlayer
                Layout.alignment: Qt.AlignHCenter
                spacing: 18

                IconActionButton {
                    iconName: "media-skip-backward"
                    buttonSize: 42
                    iconSize: 22
                    enabled: root.selectedReachable
                    onClicked: bridge.remoteMediaAction(root.selectedDeviceId, "Previous")
                }

                IconActionButton {
                    iconName: (root.selectedMedia.isPlaying
                        ? "media-playback-pause"
                        : "media-playback-start")
                    buttonSize: 54
                    iconSize: 28
                    enabled: root.selectedReachable
                    onClicked: bridge.remoteMediaAction(root.selectedDeviceId, "PlayPause")
                }

                IconActionButton {
                    iconName: "media-skip-forward"
                    buttonSize: 42
                    iconSize: 22
                    enabled: root.selectedReachable
                    onClicked: bridge.remoteMediaAction(root.selectedDeviceId, "Next")
                }
            }

            Item { Layout.fillHeight: true }
        }
    }

    // ---- 分享文本/链接输入窗口 ----
    Window {
        id: shareInputWindow
        width: 380
        height: 220
        minimumWidth: 320
        minimumHeight: 180
        visible: false
        title: shareInputWindow.mode === "link"
            ? qsTr("分享链接 — %1").arg(shareInputWindow.deviceName)
            : qsTr("分享文本 — %1").arg(shareInputWindow.deviceName)
        color: D.DTK.palette.window
        palette: D.DTK.palette
        x: Math.round((Screen.desktopAvailableWidth - width) / 2)
        y: Math.round((Screen.desktopAvailableHeight - height) / 2)

        property string mode: "text"
        property string deviceId: ""
        property string deviceName: ""

        function openFor(mode, deviceId, deviceName) {
            shareInputWindow.mode = mode
            shareInputWindow.deviceId = deviceId
            shareInputWindow.deviceName = deviceName
            shareInputField.text = ""
            shareInputWindow.visible = true
            shareInputWindow.requestActivate()
            Qt.callLater(function() { shareInputField.forceActiveFocus() })
        }

        function submit() {
            var text = shareInputField.text
            if (text.trim().length === 0)
                return
            if (shareInputWindow.mode === "link")
                bridge.shareUrl(shareInputWindow.deviceId, text.trim())
            else
                bridge.shareText(shareInputWindow.deviceId, text)
            shareInputWindow.visible = false
        }

        onVisibleChanged: {
            if (visible) {
                requestActivate()
                Qt.callLater(function() { shareInputField.forceActiveFocus() })
            }
        }
        onActiveChanged: {
            if (active)
                shareInputField.forceActiveFocus()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10

            D.Label {
                text: shareInputWindow.mode === "link"
                    ? qsTr("输入要分享到 %1 的链接").arg(shareInputWindow.deviceName)
                    : qsTr("输入要分享到 %1 的文本").arg(shareInputWindow.deviceName)
                font: D.DTK.fontManager.t9
                color: D.DTK.palette.windowText
                opacity: 0.7
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 8
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: D.DTK.palette.windowText
                    opacity: 0.06
                }

                TextEdit {
                    id: shareInputField
                    anchors.fill: parent
                    anchors.margins: 8
                    color: D.DTK.palette.windowText
                    font: D.DTK.fontManager.t8
                    textFormat: TextEdit.PlainText
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    focus: true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item { Layout.fillWidth: true }

                ActionButton {
                    label: qsTr("取消")
                    onClicked: shareInputWindow.visible = false
                }

                ActionButton {
                    label: qsTr("发送")
                    onClicked: shareInputWindow.submit()
                }
            }
        }
    }

    // ---- 远程键盘输入窗口 ----
    Window {
        id: remoteInputWindow
        width: 420
        height: 260
        minimumWidth: 340
        minimumHeight: 200
        visible: false
        title: qsTr("远程输入 — %1").arg(remoteInputWindow.deviceName)
        color: D.DTK.palette.window
        palette: D.DTK.palette
        x: Math.round((Screen.desktopAvailableWidth - width) / 2)
        y: Math.round((Screen.desktopAvailableHeight - height) / 2)

        property string deviceId: ""
        property string deviceName: ""
        property bool remoteInputActive: false

        function openFor(deviceId, deviceName, active) {
            remoteInputWindow.deviceId = deviceId
            remoteInputWindow.deviceName = deviceName
            remoteInputWindow.remoteInputActive = active
            remoteInputWindow.visible = true
            remoteInputWindow.requestActivate()
            Qt.callLater(function() { keyArea.forceActiveFocus() })
        }

        onVisibleChanged: {
            if (visible) {
                requestActivate()
                Qt.callLater(function() { keyArea.forceActiveFocus() })
            }
        }
        onActiveChanged: {
            if (active)
                keyArea.forceActiveFocus()
        }

        Item {
            id: keyArea
            anchors.fill: parent
            focus: true

            Keys.onPressed: function(event) {
                if (remoteInputWindow.deviceId.length === 0) {
                    event.accepted = true
                    return
                }

                // 纯修饰键不单独发送；后续按键会把当前修饰状态一起带给设备。
                var modifierKeys = [
                    Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_Meta,
                    Qt.Key_AltGr, Qt.Key_Super_L, Qt.Key_Super_R
                ]
                if (modifierKeys.indexOf(event.key) !== -1) {
                    event.accepted = true
                    return
                }

                bridge.sendRemoteKey(remoteInputWindow.deviceId, event.key,
                                     event.modifiers, event.text)
                event.accepted = true
            }

            Rectangle {
                anchors.fill: parent
                color: D.DTK.palette.windowText
                opacity: 0.03
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 10

                D.Label {
                    text: qsTr("远程输入")
                    font: D.DTK.fontManager.t6
                    color: D.DTK.palette.windowText
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                }

                D.Label {
                    text: remoteInputWindow.remoteInputActive
                        ? qsTr("按键会发送到 %1。点击此窗口后直接输入。").arg(remoteInputWindow.deviceName)
                        : qsTr("%1 的远程输入未开启。请先在设备上开启远程输入。").arg(remoteInputWindow.deviceName)
                    font: D.DTK.fontManager.t9
                    color: D.DTK.palette.windowText
                    opacity: 0.72
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }

                D.Label {
                    text: qsTr("键盘事件将实时发送；使用窗口标题栏关闭此窗口。")
                    font: D.DTK.fontManager.t9
                    color: D.DTK.palette.windowText
                    opacity: 0.45
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: keyArea.forceActiveFocus()
            }
        }
    }

    QD.FileDialog {
        id: shareFileDialog
        title: qsTr("选择要分享的文件")
        fileMode: QD.FileDialog.OpenFiles
        onAccepted: {
            var urls = []
            for (var i = 0; i < selectedFiles.length; ++i)
                urls.push(selectedFiles[i].toString())
            bridge.shareFiles(root.shareFileDeviceId, urls)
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
