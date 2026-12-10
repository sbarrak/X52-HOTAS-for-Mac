import QtQuick

Row {
    spacing: 6
    Rectangle {
        width: 9; height: 9; radius: 4.5
        anchors.verticalCenter: parent.verticalCenter
        color: App.pluginActive ? Look.blue : App.connected ? Look.green : Look.gray
    }
    UiLabel { text: App.statusText; anchors.verticalCenter: parent.verticalCenter }
}
