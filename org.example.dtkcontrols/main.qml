// SPDX-License-Identifier: MIT
// 桌面 DTK 插件 Demo：亮暗模式开关 + 底部按钮展开的独立选项面板
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import org.deepin.ds 1.0
import org.deepin.dtk 1.0 as D

Window {
    id: root
    objectName: "dtkControlsWidget"
    width: 360
    height: 320
    color: "transparent"
    // 交互型小组件：允许按钮/开关接收鼠标，但不抢焦点。
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus

    readonly property bool darkMode: D.DTK.themeType === D.ApplicationHelper.DarkType
    readonly property var optionNames: [qsTr("选项 A"), qsTr("选项 B"), qsTr("选项 C")]
    readonly property var optionAccents: ["#3b82f6", "#22c55e", "#f59e0b"]
    readonly property color accentColor: optionAccents[optionIndex]

    property bool panelOpen: false
    property int optionIndex: 0
    property bool showHint: true

    // 选项面板放在独立 layer-shell 窗口里，从底部按钮向下“长出来”。
    // 下方空间不够时自动翻到组件上方；面板宽度始终与组件一致。
    readonly property int panelGap: 8
    readonly property int panelHeight: 224
    readonly property real panelScreenHeight: Screen.desktopAvailableHeight > 0
                                                  ? Screen.desktopAvailableHeight
                                                  : Screen.height
    readonly property bool panelBelow: root.posY + root.height + panelGap + panelHeight
                                        <= panelScreenHeight
    readonly property real panelTopMargin: panelBelow
                                             ? root.posY + root.height + panelGap
                                             : Math.max(0, root.posY - panelHeight - panelGap)

    // 宿主（管理器）以位置参数为本实例传入独立状态文件：
    //   dde-plugin-manager-instance=file:///.../<instance>.json
    // 没有该参数时保持隐藏、不读取任何文件；实例只能由管理器创建。
    readonly property string instancePrefix: "dde-plugin-manager-instance="
    readonly property string stateUrl: {
        var args = Qt.application.arguments
        for (var i = 0; i < args.length; ++i) {
            if (args[i].indexOf(instancePrefix) === 0)
                return args[i].substring(instancePrefix.length)
        }
        return ""
    }
    property bool hostManaged: false
    property var hostState: ({})
    readonly property bool managerManaged: hostManaged || stateUrl.length > 0
    visible: managerManaged
    property real posX: -1
    property real posY: -1
    readonly property bool hasPlacement: posX >= 0 && posY >= 0

    function readPlacement() {
        if (hostManaged)
            return hostState
        if (stateUrl.length === 0)
            return null
        var xhr = new XMLHttpRequest()
        try {
            xhr.open("GET", root.stateUrl, false)
            xhr.send()
            if (xhr.status === 200)
                return JSON.parse(xhr.responseText)
        } catch (e) { }
        return null
    }

    function loadPlacement() {
        var p = readPlacement()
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

    // ---- DTK 桌面小组件外观 ----
    D.DWindow.enabled: true
    D.DWindow.windowRadius: 18
    D.DWindow.enableBlurWindow: true
    D.DWindow.shadowOffset: Qt.point(0, 6)
    D.DWindow.shadowColor: Qt.rgba(0, 0, 0, root.darkMode ? 0.30 : 0.12)
    D.DWindow.borderColor: Qt.rgba(0, 0, 0, root.darkMode ? 0.7 : 0.1)
    palette: D.DTK.palette

    // 交互型小组件放在 LayerButtom：位于桌面图标/壁纸之上、普通应用窗口之下，
    // 这样按钮和开关可以接收点击。时钟等点击穿透组件仍使用 LayerBackground。
    DLayerShellWindow.anchors: hasPlacement ? (DLayerShellWindow.AnchorTop | DLayerShellWindow.AnchorLeft)
                                            : (DLayerShellWindow.AnchorBottom | DLayerShellWindow.AnchorLeft)
    DLayerShellWindow.layer: DLayerShellWindow.LayerButtom
    DLayerShellWindow.topMargin: hasPlacement ? posY : 0
    DLayerShellWindow.bottomMargin: hasPlacement ? 0 : 96
    DLayerShellWindow.leftMargin: hasPlacement ? posX : 40
    DLayerShellWindow.keyboardInteractivity: DLayerShellWindow.KeyboardInteractivityNone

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
        id: headerLayout
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        height: implicitHeight
        spacing: 8

        D.Label {
            objectName: "titleLabel"
            text: qsTr("控件演示")
            font: D.DTK.fontManager.t4
            color: D.DTK.palette.windowText
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
        }

        D.Switch {
            id: themeSwitch
            objectName: "themeSwitch"
            text: qsTr("暗色模式")
            font: D.DTK.fontManager.t8
            checked: root.darkMode
            Layout.alignment: Qt.AlignVCenter
            onCheckedChanged: {
                D.ApplicationHelper.setPaletteType(checked ? D.ApplicationHelper.DarkType
                                                           : D.ApplicationHelper.LightType)
            }
        }

    }

    D.Button {
        id: optionsButton
        objectName: "optionsButton"
        text: root.panelOpen ? qsTr("收起") : qsTr("选项")
        width: 84
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        onClicked: root.panelOpen = !root.panelOpen
    }

    ColumnLayout {
        id: bodyLayout
        anchors.top: headerLayout.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: optionsButton.top
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 12
        spacing: 10

        D.Label {
            text: qsTr("当前选项")
            font: D.DTK.fontManager.t9
            color: D.DTK.palette.windowText
            opacity: 0.6
        }

        RowLayout {
            spacing: 12
            Layout.fillWidth: true

            Rectangle {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: 22
                color: root.accentColor
                Layout.alignment: Qt.AlignVCenter
            }

            D.Label {
                text: root.optionNames[root.optionIndex]
                font: D.DTK.fontManager.t4
                color: D.DTK.palette.windowText
                Layout.fillWidth: true
                elide: Text.ElideRight
                Layout.alignment: Qt.AlignVCenter
            }
        }

        D.Label {
            visible: root.showHint
            text: qsTr("点击底部“选项”向外展开面板，演示单选、复选与亮暗模式切换。")
            font: D.DTK.fontManager.t9
            color: D.DTK.palette.windowText
            opacity: 0.65
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        Item {
            Layout.fillHeight: true
        }
    }

    // 独立面板窗口：能从组件窗口外展开，并接收自己的鼠标点击。
    Window {
        id: optionsPanelWindow
        objectName: "optionsPanelWindow"
        screen: root.screen
        width: root.width
        height: root.panelHeight
        color: "transparent"
        visible: root.managerManaged && root.panelOpen && root.hasPlacement
        flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus

        D.DWindow.enabled: true
        D.DWindow.windowRadius: 16
        D.DWindow.enableBlurWindow: true
        D.DWindow.shadowOffset: Qt.point(0, 6)
        D.DWindow.shadowColor: Qt.rgba(0, 0, 0, root.darkMode ? 0.30 : 0.12)
        D.DWindow.borderColor: Qt.rgba(0, 0, 0, root.darkMode ? 0.7 : 0.1)
        palette: D.DTK.palette

        DLayerShellWindow.anchors: DLayerShellWindow.AnchorTop | DLayerShellWindow.AnchorLeft
        DLayerShellWindow.layer: DLayerShellWindow.LayerButtom
        DLayerShellWindow.topMargin: root.panelTopMargin
        DLayerShellWindow.leftMargin: root.posX
        DLayerShellWindow.keyboardInteractivity: DLayerShellWindow.KeyboardInteractivityNone

        D.StyledBehindWindowBlur {
            control: parent
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4

            D.Label {
                text: qsTr("演示选项")
                font: D.DTK.fontManager.t6
                color: D.DTK.palette.windowText
            }

            ButtonGroup {
                id: optionGroup
            }

            D.RadioButton {
                objectName: "optionRadio0"
                text: qsTr("选项 A · 蓝色")
                autoExclusive: true
                ButtonGroup.group: optionGroup
                checked: true
                Layout.fillWidth: true
                onCheckedChanged: if (checked) root.optionIndex = 0
            }

            D.RadioButton {
                objectName: "optionRadio1"
                text: qsTr("选项 B · 绿色")
                autoExclusive: true
                ButtonGroup.group: optionGroup
                Layout.fillWidth: true
                onCheckedChanged: if (checked) root.optionIndex = 1
            }

            D.RadioButton {
                objectName: "optionRadio2"
                text: qsTr("选项 C · 橙色")
                autoExclusive: true
                ButtonGroup.group: optionGroup
                Layout.fillWidth: true
                onCheckedChanged: if (checked) root.optionIndex = 2
            }

            D.CheckBox {
                objectName: "hintCheckBox"
                text: qsTr("显示说明文字")
                checked: root.showHint
                Layout.fillWidth: true
                onCheckedChanged: root.showHint = checked
            }
        }
    }
}
