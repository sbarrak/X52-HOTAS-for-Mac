// Where the stick is: left to right, and forward at the top.
import QtQuick

Item {
    property real x0: -1   // 0..1, negative without a stick
    property real y0: -1
    property color colour: Look.blue
    readonly property real side: Math.min(width, height)
    readonly property real dot: 14

    Item {
        width: side
        height: side
        anchors.centerIn: parent
        Rectangle { anchors.fill: parent; radius: 11; color: Look.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06) }
        Rectangle { x: side / 2; y: 5; width: 1; height: Math.max(0, side - 10); color: Look.faint }
        Rectangle { x: 5; y: side / 2; width: Math.max(0, side - 10); height: 1; color: Look.faint }
        Bead {
            visible: x0 >= 0 && y0 >= 0
            x: x0 * (side - dot)
            y: y0 * (side - dot)
            size: dot
            halo: 4
            colour: parent.parent.colour
        }
    }
    Accessible.name: "Stick position"
}
