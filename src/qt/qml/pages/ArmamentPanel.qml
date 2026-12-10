// The Military skin's armament display (armament.swift): a missile, an aircraft cannon and a bomb, pictures of what
// the aircraft carries. Each shows the buttons that fire it in the profile now (or None), and flashes while one is held
// on the stick. It sends nothing.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import X52Native

HudSurface {
    id: panel
    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 10; anchors.bottomMargin: 10
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            Text { text: "ARMAMENT"; color: Look.hudGreen; font.family: Look.mono; font.pixelSize: 14; font.weight: Font.DemiBold
                   Accessible.role: Accessible.Heading }
            Item { Layout.fillWidth: true }
            Text { text: App.connected ? "MODE " + App.mode + (App.shift ? " + PINKIE" : "") : "NO STICK"
                   color: App.connected ? Look.hudGreen : Look.hudAmber; font.family: Look.mono; font.pixelSize: 12
                   font.weight: Font.DemiBold }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10
            Station { weapon: 0; name: "Missile"; busyWord: "AWAY"; picture: "qrc:/art/weapons/missile.png" }
            Station { weapon: 1; name: "Cannon"; busyWord: "FIRING"; picture: "qrc:/art/weapons/cannon.png" }
            Station { weapon: 2; name: "Bomb"; busyWord: "AWAY"; picture: "qrc:/art/weapons/bomb.png" }
        }
    }

    component Station: AbstractButton {
        id: station
        property int weapon
        property string name
        property string busyWord
        property string picture
        // Which buttons they are is the profile's, known with or without a stick; what the stick reports is not.
        readonly property var read: App.weapons.length === 3 ? App.weapons[weapon] : null
        readonly property var state: App.connected ? read : null
        readonly property bool none: !read || read.buttons.length === 0
        readonly property bool away: !App.connected
        readonly property bool held: state ? state.down : false
        readonly property string names: none ? "None" : read.names
        readonly property string does: none ? "No button assigned" : read.action
        readonly property string hold: read ? read.hold : ""
        readonly property string spoken: name + ": " + (none ? "no button assigned" : names + ", " + does) + (hold === "" ? "" : ", " + hold)
        // Since when it flashes, from what the stick reports: while its button is held, and for a short tap (seen by
        // the count of presses, even between two refreshes) a moment of its own.
        property bool hot: false
        property var last: null
        function follow(now) {
            const before = last
            last = now ? { buttons: now.buttons.join(" "), down: now.down, presses: now.presses } : null
            // The first reading, and one for other buttons (another mode, the pinkie, another profile), is where things
            // stand, not a press.
            if (!now || !before || before.buttons !== last.buttons) { hot = false; least.stop(); return }
            if (now.presses > before.presses) { hot = true; least.restart() }
            else if (before.down && !now.down && hot && !least.running) hot = false
        }
        onStateChanged: follow(state)
        Component.onCompleted: follow(state)
        Timer { id: least; interval: 800; onTriggered: if (!station.held) station.hot = false }

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        padding: 6
        focusPolicy: Qt.StrongFocus
        onClicked: {
            if (read && read.buttons.length > 0) { App.btn = read.buttons[0]; App.btnLayer = read.layer }
            App.open(6)
        }
        Accessible.name: spoken
        Accessible.description: held ? "held" : none ? "none" : away ? "no stick" : "ready"
        ToolTip.visible: hovered; ToolTip.delay: 800
        ToolTip.text: spoken + (none ? "\nClick to open Buttons" : "\nClick to program this button")
        background: Rectangle {
            radius: 4
            color: Qt.rgba(Look.hudGreen.r, Look.hudGreen.g, Look.hudGreen.b, 0.045)
            border.color: station.visualFocus ? Look.hudGreen : Qt.rgba(Look.hudGreen.r, Look.hudGreen.g, Look.hudGreen.b, 0.3)
            border.width: station.visualFocus ? 2 : 1
        }
        contentItem: ColumnLayout {
            spacing: 3
            // A weapon takes the same part of its station at any window size, so it grows and shrinks with the window.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Image {
                    id: art
                    width: parent.width * 0.68; height: parent.height * 0.72
                    anchors.centerIn: parent
                    source: station.picture
                    fillMode: Image.PreserveAspectFit
                    smooth: true; mipmap: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: art
                    source: art
                    saturation: station.none ? -1 : 0
                    opacity: station.none ? 0.35 : 1
                }
                // The triggered weapon lights up in its own shape, on and off, a little under three times a second.
                // With reduced motion it stays lit.
                MultiEffect {
                    anchors.fill: art
                    source: art
                    visible: station.hot && blink.lit
                    colorization: 1
                    colorizationColor: Look.hudAmber
                    opacity: 0.75
                    shadowEnabled: true
                    shadowColor: Look.hudAmber
                    shadowBlur: 0.8
                    shadowHorizontalOffset: 0; shadowVerticalOffset: 0
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: station.hot ? station.busyWord : station.none ? "NONE" : station.away ? "NO STICK" : "READY"
                color: station.hot || (station.away && !station.none) ? Look.hudAmber : station.none ? Look.secondary : Look.hudGreen
                font.family: Look.mono; font.pixelSize: 11; font.bold: true
            }
            Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: station.availableWidth; text: station.name.toUpperCase()
                   color: Look.text; font.family: Look.mono; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight }
            Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: station.availableWidth; text: station.names
                   color: station.none ? Look.secondary : Look.text; font.pixelSize: Look.callout; font.weight: Font.DemiBold
                   elide: Text.ElideRight }
            // The line keeps its room, so no station grows when the mode changes.
            Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: station.availableWidth
                   text: station.hold === "" ? station.does : station.does + " · " + station.hold
                   color: Look.secondary; font.pixelSize: Look.small; elide: Text.ElideRight }
        }
        Rectangle {
            anchors.fill: parent
            radius: 4
            visible: station.hot && blink.lit
            color: Qt.rgba(Look.hudAmber.r, Look.hudAmber.g, Look.hudAmber.b, 0.14)
            border.color: Look.hudAmber
            border.width: 3
        }
        Timer {
            id: blink
            property bool lit: true
            interval: 180
            repeat: true
            running: station.hot && !Host.reduceMotion()
            onRunningChanged: lit = true
            onTriggered: lit = !lit
        }
    }
}
