// Bottom left: the connection, the plugin switch, and behind the (i) the full status and X-Plane (GlassStatus).
import QtQuick
import QtQuick.Controls.Basic
import X52Native

GlassSurface {
    id: pill
    readonly property string short: !App.pluginEnabled ? "Plugin off" : App.pluginActive ? "X-Plane drives" : App.connected ? "Connected" : "No stick"
    readonly property color dot: !App.pluginEnabled ? Look.red : App.pluginActive ? Look.blue : App.connected ? Look.green : Look.gray
    readonly property bool attention: App.xplane === "" || App.pluginState !== 2 || App.pluginMessage !== ""
    width: row.implicitWidth + 28
    height: 50
    HoverHandler { id: hover }
    ToolTip.visible: hover.hovered && !details.visible
    ToolTip.delay: 1000
    ToolTip.text: App.statusText
    Row {
        id: row
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Rectangle { width: 9; height: 9; radius: 4.5; color: pill.dot; anchors.verticalCenter: parent.verticalCenter }
        Text {
            width: 104   // the widest of its words, so nothing moves when it changes
            text: pill.short
            color: Look.text
            font.pixelSize: Look.body
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
        UiSwitch {
            small: true
            onColour: Look.green
            checked: App.pluginEnabled
            onToggled: { X52.set_plugin_enabled(checked ? 1 : 0); App.tick() }
            anchors.verticalCenter: parent.verticalCenter
            tip: "Switches the X-Plane plugin on or off. Off: X-Plane's own Joystick settings are in charge."
            Accessible.name: "X-Plane plugin"
        }
        AbstractButton {
            id: infoButton
            width: 20; height: 20
            anchors.verticalCenter: parent.verticalCenter
            focusPolicy: Qt.StrongFocus
            contentItem: Icon { name: pill.attention ? "attention" : "info"; size: 16; colour: pill.attention ? Look.orange : Look.text }
            background: Rectangle { radius: 10; color: "transparent"; border.color: infoButton.visualFocus ? Look.accent : "transparent"; border.width: 2 }
            onClicked: details.visible ? details.close() : details.open()
            Accessible.name: pill.attention ? "X-Plane needs attention" : "Status and X-Plane"
            ToolTip.visible: hovered && !details.visible
            ToolTip.delay: 800
            ToolTip.text: pill.attention ? "X-Plane or the plugin needs attention" : "Status, X-Plane folder and guides"
        }
    }
    Popup {
        id: details
        y: -implicitHeight - 10
        width: 360
        padding: 14
        background: Rectangle { radius: 10; color: Look.card; border.color: Look.faint }
        contentItem: Column {
            spacing: 10
            StickStatus {}
            Rectangle { width: parent.width; height: 1; color: Look.hairline }
            XPlaneFooter { width: parent.width; stacked: true }
        }
    }
}
