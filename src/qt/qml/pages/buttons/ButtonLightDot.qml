// The colour of the light that sits on a button, as set for the layer being edited (for Any mode: the stick's mode
// now). Only a picture; the colours are set on the Lights page. A button without a light leaves the space empty.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

Item {
    id: dot
    property int button: 1
    readonly property int led: X52.button_led(button)
    readonly property int editLayer: App.btnLayer
    readonly property int mode: editLayer === 0 ? Math.min(3, Math.max(1, App.mode)) : (editLayer - 1) % 3 + 1
    readonly property bool pinkie: editLayer === 0 ? App.shift : editLayer >= 4
    readonly property int colour: led >= 0 ? (App.revision, X52.get_led(mode, led, pinkie ? 1 : 0)) : 0
    implicitWidth: 11; implicitHeight: 11
    Rectangle {
        visible: dot.led >= 0
        anchors.fill: parent
        radius: width / 2
        color: Look.swatch[dot.colour] || Look.swatch[0]
        border.color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.5)
        border.width: 0.5
    }
    HoverHandler { id: hover; enabled: dot.led >= 0 }
    ToolTip.visible: hover.hovered
    ToolTip.delay: 800
    ToolTip.text: dot.led < 0 ? "" : X52.led_title(dot.led) + ": "
        + (X52.led_single(dot.led) && dot.colour === 1 ? "on" : Look.colourNames[dot.colour])
        + ", mode " + dot.mode + (dot.pinkie ? " with the pinkie" : "")
}
