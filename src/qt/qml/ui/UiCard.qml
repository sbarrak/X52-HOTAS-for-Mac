// A group of a page (SkinCard in glass.swift): on a rounded card under its title in the glass skins and Home Base,
// plain in the others, where a line parts the groups instead.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: card
    property string title: ""
    property bool carded: App.skin.layout !== "classic"
    property bool flat: App.skin.layout === "home"
    default property alias content: inner.data
    spacing: 6
    Text {
        visible: card.title !== "" && card.carded
        text: card.title
        color: Look.text
        font.pixelSize: Look.body
        font.weight: Font.DemiBold
        leftPadding: 4
        Accessible.role: Accessible.Heading
    }
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + (card.carded ? 28 : 0)
        radius: 12
        color: !card.carded ? "transparent" : card.flat ? Look.fill : Qt.rgba(Look.card.r, Look.card.g, Look.card.b, 0.72)
        border.color: card.carded ? Look.hairline : "transparent"
        ColumnLayout {
            id: inner
            x: card.carded ? 14 : 0
            y: card.carded ? 14 : 0
            width: parent.width - (card.carded ? 28 : 0)
            spacing: 8
        }
    }
    Rectangle {   // SkinDivider: the line between two groups where there are no cards
        visible: !card.carded
        Layout.fillWidth: true
        Layout.topMargin: 4
        height: 1
        color: Look.hairline
    }
}
