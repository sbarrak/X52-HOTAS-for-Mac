// A light's colour in one mode: a row of dots, the chosen one ringed (LightCell in main.swift). One keyboard stop
// per cell: Left and Right change the colour, Up and Down go to the light above or below.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

FocusScope {
    id: cell
    property int mode: 1
    property int led: 0
    signal moveTo(int led)
    readonly property bool single: X52.led_single(led) !== 0
    readonly property int current: (App.revision, App.lightsPinkie, App.led(mode, led))
    readonly property var names: single ? ["Off", "On"] : Look.colourNames
    implicitWidth: 110
    implicitHeight: 16
    activeFocusOnTab: true
    function set(c) { if (c !== current) App.setLed(mode, led, c) }
    Keys.onLeftPressed: set(Math.max(0, current - 1))
    Keys.onRightPressed: set(Math.min(single ? 1 : 3, current + 1))
    Keys.onUpPressed: moveTo(led - 1)
    Keys.onDownPressed: moveTo(led + 1)
    Accessible.role: Accessible.Slider
    Accessible.name: X52.led_title(led) + ", mode " + mode
    Accessible.description: names[Math.min(current, names.length - 1)]
    Accessible.onIncreaseAction: set(Math.min(single ? 1 : 3, current + 1))
    Accessible.onDecreaseAction: set(Math.max(0, current - 1))
    Rectangle {   // where the keyboard is
        visible: cell.activeFocus
        x: -4; y: -4
        width: dots.width + 8; height: 24
        radius: 12
        color: "transparent"
        border.color: Look.accent
        border.width: 2
    }
    Row {
        id: dots
        spacing: 6
        Repeater {
            model: cell.single ? 2 : 4
            Item {
                width: 16; height: 16
                Rectangle {   // the ring around the chosen colour
                    visible: cell.current === index
                    anchors.centerIn: parent
                    width: 22; height: 22; radius: 11
                    color: "transparent"
                    border.color: Look.text
                    border.width: 2
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: Look.swatch[index]
                    border.color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.5)
                    border.width: 0.5
                }
                MouseArea {
                    id: dotArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { cell.forceActiveFocus(); cell.set(index) }
                }
                ToolTip.visible: dotArea.containsMouse
                ToolTip.delay: 800
                ToolTip.text: cell.names[index]
            }
        }
    }
}
