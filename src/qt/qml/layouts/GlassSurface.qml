// The glass under the bar's pills (GlassSurface in glass.swift): frosted where the system has no glass, a solid shade
// of the skin's colour in the dark, so the words stay readable.
import QtQuick

Rectangle {
    property real cornerRadius: 25
    radius: cornerRadius
    // The Military skin: a panel of its head-up display instead.
    color: Look.military ? "transparent" : Look.dark ? Look.card : Qt.rgba(1, 1, 1, 0.72)
    border.color: Look.military ? "transparent" : Look.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.1)
    border.width: 1
    HudSurface { anchors.fill: parent; visible: Look.military }
}
