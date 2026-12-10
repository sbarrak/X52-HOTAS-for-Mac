// The stick's and X-Plane's state (StickStatus in chrome.swift). The words keep the width of the longest they can
// be, so nothing beside them moves when they change.
import QtQuick

Row {
    spacing: 6
    Rectangle {
        width: 9; height: 9; radius: 4.5
        anchors.verticalCenter: parent.verticalCenter
        color: App.pluginActive ? Look.blue : App.connected ? Look.green : Look.gray
    }
    UiLabel {
        id: words
        text: App.statusText
        width: Math.max(wide1.advanceWidth, wide2.advanceWidth, implicitWidth)
        elide: Text.ElideMiddle
        anchors.verticalCenter: parent.verticalCenter
        TextMetrics { id: wide1; font: words.font; text: "X-Plane is driving the stick (Pinkie + 3)" }
        TextMetrics { id: wide2; font: words.font; text: "Stick not connected, plugin off" }
    }
}
