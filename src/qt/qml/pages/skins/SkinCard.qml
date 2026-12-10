// A skin's button, in that skin's own colours: light or dark, with its accent (SkinsTab.card).
import QtQuick
import QtQuick.Controls.Basic
import X52Native

AbstractButton {
    id: card
    property var skin
    property bool pointed: false     // the arrow keys' place, outlined
    readonly property bool chosen: App.skin.folder === skin.folder
    readonly property bool usable: skin.error === ""
    readonly property color accent: Look.hexColour(skin.accent) || Look.systemBlue
    // The card shows the skin as it would look now.
    readonly property string wanted: App.look === "" ? skin.appearance : App.look
    readonly property bool dark: skin.military || wanted === "dark" || (wanted === "auto" && Look.systemDark)
    readonly property real hue: accent.hsvHue >= 0 ? accent.hsvHue : 0.6
    readonly property color paper: !dark ? "white" : skin.layout === "classic" ? Qt.rgba(0.16, 0.16, 0.17, 1)
        : skin.layout === "workbench" ? Qt.hsva(0.625, 0.21, 0.12, 1) : Qt.hsva(hue, 0.4, 0.2, 1)
    readonly property color ink: dark ? "white" : "black"
    readonly property color reads: Look.readsOn(skin.accent)
    enabled: usable
    focusPolicy: Qt.NoFocus
    implicitHeight: 36 + 3 * 16 + 17   // three lines of room for every summary, as the Mac's
    Accessible.name: skin.name + ". " + (usable ? skin.summary : "Cannot be used")
    Accessible.role: Accessible.RadioButton
    Accessible.checked: chosen
    background: Rectangle {
        radius: 10
        color: card.paper
        clip: true
        Rectangle {
            width: parent.width; height: 36; radius: 10
            color: card.accent
            Rectangle { y: 26; width: parent.width; height: 10; color: card.accent }   // square at the bottom
        }
        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"
                    border.color: card.chosen ? card.accent : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.15); border.width: card.chosen ? 3 : 1 }
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 11; color: "transparent"; visible: card.pointed
                    border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.7); border.width: 2 }
    }
    contentItem: Item {
        Text {
            x: 10; width: parent.width - 44; height: 36
            verticalAlignment: Text.AlignVCenter
            text: card.skin.name
            elide: Text.ElideRight
            font.pixelSize: 13; font.weight: Font.DemiBold
            color: card.reads
        }
        Rectangle {   // the choice circle
            x: parent.width - 26; y: 11; width: 14; height: 14; radius: 7
            color: card.chosen ? card.reads : "transparent"
            border.color: card.reads; border.width: 1.5
            Icon { anchors.centerIn: parent; visible: card.chosen; name: "check"; size: 9; colour: card.accent }
        }
        Text {
            id: summary
            x: 10; y: 46; width: parent.width - 20
            text: card.usable ? card.skin.summary : "Cannot be used: " + card.skin.error
            wrapMode: Text.Wrap
            maximumLineCount: 3
            lineHeightMode: Text.FixedHeight
            lineHeight: 16
            height: 3 * 16   // three lines' room, whatever the words
            elide: Text.ElideRight
            font.pixelSize: Look.callout
            color: card.usable ? Qt.rgba(card.ink.r, card.ink.g, card.ink.b, 0.75) : Look.orange
        }
    }
    opacity: down ? 0.7 : 1
}
