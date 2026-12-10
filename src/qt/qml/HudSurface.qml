// A panel of the Military skin's head-up display (HUD.surface and HUDBrackets in military.swift): dark, as see-through
// as the setting leaves it, edged by a thin line with brighter brackets on the corners.
import QtQuick

Item {
    property real cover: Look.cover
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: Qt.rgba(Look.hudPanel.r, Look.hudPanel.g, Look.hudPanel.b, Look.hudOpacity(parent.cover))
        border.color: Qt.rgba(Look.hudGreen.r, Look.hudGreen.g, Look.hudGreen.b, 0.28)
    }
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const l = 1, t = 1, r = width - 1, b = height - 1, long = Math.min(11, Math.min(r - l, b - t) / 3)
            c.strokeStyle = Qt.rgba(Look.hudGreen.r, Look.hudGreen.g, Look.hudGreen.b, 0.9)
            c.lineWidth = 2
            c.beginPath()
            for (const [x, dx] of [[l, long], [r, -long]])
                for (const [y, dy] of [[t, long], [b, -long]]) {
                    c.moveTo(x + dx, y); c.lineTo(x, y); c.lineTo(x, y + dy)
                }
            c.stroke()
        }
    }
    Accessible.ignored: true
}
