// A rounded glass card headed by a badge and a title; the heading opens the page.
import QtQuick

Rectangle {
    id: card
    property string title
    property string icon
    property string note
    property bool tinted: false             // Frost: a badge of the page's colour (`tint`); Crystal: a quiet one
    property color tint: Look.accent
    default property alias content: body.data
    signal openPage()

    radius: Look.cardRadius
    color: Look.homeCard
    border.color: Look.cardEdge
    border.width: 1

    Item {
        id: heading
        x: 13; y: 11
        width: parent.width - 26
        height: 22

        Row {
            id: opener
            spacing: 7
            height: parent.height
            Rectangle {
                visible: !card.tinted
                width: 22; height: 22; radius: 7
                color: Look.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.06)
                Icon { anchors.centerIn: parent; name: card.icon; size: 14 }
            }
            PageBadge { visible: card.tinted; symbol: card.icon; size: 22; colour: card.tint }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: card.title
                color: Look.text
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "chevron"
                size: 10
                colour: Look.secondary
            }
        }
        MouseArea {
            anchors.fill: opener
            cursorShape: Qt.PointingHandCursor
            onClicked: card.openPage()
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - opener.width - 8)
            horizontalAlignment: Text.AlignRight
            text: card.note
            color: Look.secondary
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    Item {
        id: body
        anchors {
            left: parent.left; right: parent.right; top: heading.bottom; bottom: parent.bottom
            leftMargin: 13; rightMargin: 13; topMargin: 9; bottomMargin: 11
        }
    }

    Accessible.role: Accessible.Grouping
    Accessible.name: title
}
