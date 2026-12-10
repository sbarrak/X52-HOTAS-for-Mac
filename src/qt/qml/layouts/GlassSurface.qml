// The glass under the bar's pills (GlassSurface in glass.swift): frosted where the system has no glass, a solid shade
// of the skin's colour in the dark, so the words stay readable.
import QtQuick

Rectangle {
    property real cornerRadius: 25
    radius: cornerRadius
    color: Look.dark ? Look.card : Qt.rgba(1, 1, 1, 0.72)
    border.color: Look.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.1)
    border.width: 1
}
