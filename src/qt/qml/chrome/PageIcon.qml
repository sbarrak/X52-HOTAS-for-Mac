// A page's symbol on a small square of its own colour, as in many sidebars (PageIcon in chrome.swift).
import QtQuick

Rectangle {
    property int page: -1
    readonly property color tint: Look.pageTint(page)
    width: 22; height: 22
    radius: 6
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(tint.r, tint.g, tint.b, 0.8) }
        GradientStop { position: 1; color: tint }
    }
    Icon { anchors.centerIn: parent; name: Look.pageIcon(parent.page); size: 13; colour: "white" }
    Accessible.ignored: true
}
