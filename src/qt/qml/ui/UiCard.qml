// A group of a page (SkinCard in glass.swift): on a rounded card, under its title, in the glass skins and Home Base;
// plain in the others (where UiDivider parts the groups instead). `wide`: the card takes the whole width.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: card
    property string title: ""
    property bool wide: true
    property bool fill: false   // the card takes the height it is given, its content too (a list that scrolls)
    readonly property bool carded: Look.glassPages
    default property alias content: inner.data
    spacing: 6
    Text {
        visible: card.title !== "" && card.carded
        text: Look.military ? card.title.toUpperCase() : card.title
        color: Look.text
        font.pixelSize: Look.military ? 13 : Look.body
        font.weight: Font.DemiBold
        font.family: Look.military ? Look.mono : Qt.application.font.family
        leftPadding: 4
        Accessible.role: Accessible.Heading
    }
    Rectangle {
        Layout.fillWidth: card.wide
        Layout.fillHeight: card.fill
        implicitWidth: inner.implicitWidth + (card.carded ? 28 : 0)
        implicitHeight: inner.implicitHeight + (card.carded ? 28 : 0)
        radius: 12
        readonly property bool hud: card.carded && Look.military
        color: !card.carded || hud ? "transparent" : Look.flatPanels ? Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.04)
             : Qt.rgba(Look.card.r, Look.card.g, Look.card.b, 0.72 * Look.cover)
        border.color: card.carded && !hud ? Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.09) : "transparent"
        HudSurface { anchors.fill: parent; visible: parent.hud }
        ColumnLayout {
            id: inner
            x: card.carded ? 14 : 0
            y: card.carded ? 14 : 0
            width: parent.width - (card.carded ? 28 : 0)
            height: card.fill ? parent.height - (card.carded ? 28 : 0) : implicitHeight
            spacing: 8
        }
    }
}
