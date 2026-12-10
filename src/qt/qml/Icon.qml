// One of the app's line icons (src/qt/icons), tinted.
import QtQuick
import QtQuick.Effects

Item {
    property string name
    property color colour: Look.text
    property real size: 16
    implicitWidth: size
    implicitHeight: size

    Image {
        id: picture
        anchors.fill: parent
        source: parent.name !== "" ? "qrc:/qt/qml/X52Pro/icons/" + parent.name + ".svg" : ""
        sourceSize: Qt.size(parent.size * 2, parent.size * 2)
        visible: false
    }
    MultiEffect {
        anchors.fill: picture
        source: picture
        colorization: 1
        colorizationColor: parent.colour
        brightness: 1   // the drawings are black: lift them to the tint
    }
}
