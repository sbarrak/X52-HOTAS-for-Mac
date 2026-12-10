// A round light: lit, it has a halo of its colour; off (colour undefined), it is a dim bead.
import QtQuick
import QtQuick.Effects

Item {
    property var colour   // a color, or undefined for off
    property real size: 12
    property real halo: 3
    implicitWidth: size
    implicitHeight: size

    Rectangle {
        id: dot
        anchors.fill: parent
        radius: width / 2
        color: parent.colour !== undefined ? parent.colour : Look.faint
        layer.enabled: parent.colour !== undefined && parent.halo > 0
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: dot.color
            shadowOpacity: 0.8
            shadowBlur: Math.min(1, halo / 8)
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }
    }
}
