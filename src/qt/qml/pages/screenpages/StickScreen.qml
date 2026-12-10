// The stick's screen: three lines of 16 characters, green on black.
import QtQuick

Rectangle {
    property var lines: []
    implicitWidth: 190
    implicitHeight: col.implicitHeight + 16
    radius: 6
    color: Qt.rgba(0, 0, 0, 0.85)
    Column {
        id: col
        x: 8; y: 8
        spacing: 2
        Repeater {
            model: 3
            Text { text: index < lines.length && lines[index] !== "" ? lines[index] : " "; color: Qt.rgba(0.4, 0.95, 0.5, 1)
                   font.family: Look.mono; font.pixelSize: Look.body }
        }
    }
}
