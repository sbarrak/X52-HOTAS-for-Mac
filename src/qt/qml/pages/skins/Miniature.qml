// A small picture of a window, light or dark, in the skin's colour.
import QtQuick

Rectangle {
    property bool dark: false
    readonly property color ink: dark ? "white" : "black"
    radius: 9
    clip: true
    color: dark ? "black" : "white"
    Rectangle {
        anchors.fill: parent
        radius: 9
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.55) }
            GradientStop { position: 1; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.2) }
        }
    }
    Rectangle {
        x: 12; y: 12; width: 72; height: 42; radius: 5
        color: dark ? Qt.rgba(0.16, 0.16, 0.16, 1) : "white"
        Column {
            x: 7; y: 7
            spacing: 4
            Rectangle { width: 26; height: 5; radius: 2.5; color: Look.accent }
            Rectangle { width: 44; height: 4; radius: 2; color: Qt.rgba(ink.r, ink.g, ink.b, 0.45) }
            Rectangle { width: 34; height: 4; radius: 2; color: Qt.rgba(ink.r, ink.g, ink.b, 0.25) }
        }
    }
}
