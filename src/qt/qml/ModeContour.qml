// The stick's mode as three words with a contour behind the one in use, which travels to the next (SqueezeContour in
// the Mac app): the words are plain; only the contour, with glass inside, marks the mode.
import QtQuick
import X52Native

Item {
    id: contour
    property int selected: 0
    property real cell: 62
    property real gap: 2
    property color accent: Look.accent
    property color words: "white"
    property bool hud: false   // the Military skin's display: "MODE 1" in its lettering
    implicitWidth: 3 * cell + 2 * gap
    implicitHeight: 24
    Accessible.role: Accessible.StaticText
    Accessible.name: "Stick mode " + (selected + 1)
    Rectangle {
        x: Math.max(0, Math.min(2, contour.selected)) * (contour.cell + contour.gap)
        width: contour.cell
        height: contour.height
        radius: height / 2
        color: Qt.rgba(1, 1, 1, 0.12)
        border.color: contour.accent
        border.width: 1.5
        Behavior on x { enabled: !Host.reduceMotion(); NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    }
    Row {
        spacing: contour.gap
        Repeater {
            model: 3
            Text {
                width: contour.cell; height: contour.height
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: (contour.hud ? "MODE " : "Mode ") + (index + 1)
                color: contour.words
                opacity: index === contour.selected ? 1 : 0.6
                font.pixelSize: contour.hud ? 11 : Look.callout
                font.family: contour.hud ? Look.mono : Qt.application.font.family
                font.weight: index === contour.selected ? (contour.hud ? Font.Bold : Font.DemiBold) : Font.Normal
            }
        }
    }
}
