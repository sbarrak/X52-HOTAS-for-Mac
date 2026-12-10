// The mode the stick's dial is in. It only shows it: the dial is on the stick (GlassMode in glass.swift). The contour
// with glass inside marks the mode and travels to the next.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

GlassSurface {
    id: pill
    width: row.implicitWidth + 24
    height: 50
    Accessible.name: "Stick mode " + App.mode + (App.shift ? ", pinkie held" : "")
    HoverHandler { id: hover }
    ToolTip.visible: hover.hovered
    ToolTip.delay: 1000
    ToolTip.text: "The mode the stick's mode dial is in"
    Row {
        id: row
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Text {
            width: 46
            text: App.shift ? "PINKIE" : "MODE"
            color: Look.secondary
            font.pixelSize: 10
            font.weight: Font.DemiBold
            font.letterSpacing: 1.2
            anchors.verticalCenter: parent.verticalCenter
        }
        Item {
            width: 3 * 30 + 2 * 6; height: 30
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {   // the contour
                x: (Math.max(1, Math.min(3, App.mode)) - 1) * 36
                width: 30; height: 30; radius: 15
                color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.18)
                border.color: Look.accent
                border.width: 2
                Behavior on x { enabled: !Host.reduceMotion(); NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            }
            Row {
                spacing: 6
                Repeater {
                    model: 3
                    Text {
                        width: 30; height: 30
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                        text: index + 1
                        color: App.mode === index + 1 ? Look.text : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.6)
                        font.pixelSize: 14
                        font.weight: App.mode === index + 1 ? Font.Bold : Font.DemiBold
                    }
                }
            }
        }
    }
}
