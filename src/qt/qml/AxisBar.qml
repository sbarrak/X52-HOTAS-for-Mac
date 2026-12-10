// One analog control: its name, how far it is, and the figure.
import QtQuick

Item {
    property string name
    property real value: -1   // 0..1; negative without a stick
    implicitHeight: 14

    Row {
        anchors.fill: parent
        spacing: 8
        Text {
            width: 58
            anchors.verticalCenter: parent.verticalCenter
            text: name
            color: Look.text
            font.pixelSize: 11
            elide: Text.ElideRight
        }
        Item {
            width: parent.width - 58 - 24 - 16
            height: 6
            anchors.verticalCenter: parent.verticalCenter
            Rectangle { anchors.fill: parent; radius: 3; color: Look.faint }
            Rectangle {
                height: parent.height
                radius: 3
                color: Look.blue
                width: value < 0 ? 0 : Math.max(6, parent.width * value)
            }
        }
        Text {
            width: 24
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            text: value < 0 ? "–" : Math.round(value * 100)
            color: Look.secondary
            font.pixelSize: 11
            font.features: { "tnum": 1 }
        }
    }
    Accessible.name: name
    Accessible.description: value < 0 ? "no stick" : Math.round(value * 100) + " percent"
}
