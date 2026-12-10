// One of the stick's lights on a Home page (crystalhome.swift's LampView): the colours it has in this mode, or, just
// pressed, its colour now with a ring.
import QtQuick
import X52Native

Item {
    id: lamp
    property int led
    property string name
    property int mode: Math.max(1, Math.min(3, App.mode))
    property int pressedNow: App.connected ? App.pressed : 0
    property color ink: Look.text   // the name's colour and the ring (white on a dark display)
    readonly property int colours: App.revision >= 0 ? X52.led_colours(lamp.mode, led, App.shift ? 1 : 0) : 0
    readonly property bool here: lamp.pressedNow > 0 && X52.button_led(lamp.pressedNow) === led
    readonly property int now: Math.max(0, Math.min(3, led < App.ledsNow.length ? App.ledsNow[led] : 0))
    readonly property string way: here ? App.toggleName(lamp.pressedNow) : ""

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: here ? Qt.rgba(lamp.ink.r, lamp.ink.g, lamp.ink.b, 0.1) : "transparent"
        border.color: lamp.ink
        border.width: here ? 1.5 : 0
    }
    Column {
        anchors.centerIn: parent
        spacing: 3
        Item {
            width: 14; height: 14
            anchors.horizontalCenter: parent.horizontalCenter
            Bead { anchors.centerIn: parent; visible: here; size: 13; halo: 7; colour: now === 0 ? undefined : Look.swatch[now] }
            ColourDisc { anchors.centerIn: parent; visible: !here; colours: lamp.colours }
        }
        Text {
            id: label
            anchors.horizontalCenter: parent.horizontalCenter
            // A toggle's way ("T4") flashes for a moment after the push, then the pair's name comes back.
            readonly property bool fresh: way !== "" && flash.running
            text: fresh ? way : name
            color: fresh ? Look.blue : lamp.ink
            font.pixelSize: 11
            font.weight: fresh ? Font.Bold : Font.Normal
            opacity: fresh && flash.dim ? 0.15 : 1
        }
    }
    Timer {
        id: flash
        property int beats: 0
        property bool dim: false
        interval: 300; repeat: true
        running: false
        onTriggered: { dim = !dim; if (++beats >= 8) { running = false; dim = false } }
    }
    property real pressedAt: App.pressedAt
    onPressedAtChanged: if (way !== "") { flash.beats = 0; flash.dim = false; flash.restart() }
    Accessible.name: name
}
