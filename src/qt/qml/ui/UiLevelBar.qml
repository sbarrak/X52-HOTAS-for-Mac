// How far a control is: a thin capsule filled to its value, 0..1 (LevelBar in main.swift).
import QtQuick

Rectangle {
    id: bar
    property real value: 0
    implicitWidth: 110
    implicitHeight: 6
    radius: 3
    color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12)
    Rectangle { width: parent.width * Math.max(0, Math.min(1, bar.value)); height: parent.height; radius: 3; color: Look.accent }
    Accessible.role: Accessible.ProgressBar
    Accessible.name: Math.round(value * 100) + " %"
}
