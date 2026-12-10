// The search field in the bar: a click (or Ctrl+K) opens the search panel over the window.
import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: bar
    implicitWidth: 220; implicitHeight: 28
    focusPolicy: Qt.StrongFocus
    readonly property string shortcut: Qt.platform.os === "osx" ? "⌘K" : "Ctrl+K"
    onClicked: App.searchOpen = true
    Shortcut { sequences: ["Ctrl+K", "Ctrl+F"]; onActivated: App.searchOpen = true }
    Accessible.name: "Search and help"
    contentItem: Item {
        Row {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            Icon { name: "search"; size: 14; colour: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
            Text { text: "/help with search"; color: Look.secondary; font.pixelSize: Look.body; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: bar.shortcut
            color: Look.secondary
            font.pixelSize: Look.small
            font.weight: Font.DemiBold
        }
    }
    background: Rectangle {
        radius: 7
        color: Look.dark ? Qt.rgba(1, 1, 1, 0.08) : "white"
        border.color: bar.visualFocus ? Look.accent : Look.faint
        border.width: bar.visualFocus ? 2 : 1
    }
}
