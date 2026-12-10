// A page's symbol on a square of a colour (PageBadge in home.swift).
import QtQuick
import X52Native

Rectangle {
    property string symbol
    property real size: 24
    property color colour: Look.accent
    width: size; height: size
    radius: size * 0.28
    color: colour
    Icon { anchors.centerIn: parent; name: parent.symbol; size: parent.size * 0.58; colour: "white" }
    Accessible.ignored: true
}
