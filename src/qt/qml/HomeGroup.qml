// A card of rows on a Home page (HomeCard in home.swift): the skin's card colour, a faint edge, a soft shadow. Its
// rows stand one under the other with a line between them.
import QtQuick
import X52Native
import QtQuick.Effects
import QtQuick.Layouts

Item {
    id: group
    property real radius: 12
    default property alias rows: column.data
    implicitHeight: column.implicitHeight
    RectangularShadow { anchors.fill: card; radius: group.radius; blur: 16; offset.y: 2; color: Qt.rgba(0, 0, 0, 0.06) }
    Rectangle {
        id: card
        anchors.fill: parent
        radius: group.radius
        color: Look.card
        border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.07)
    }
    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: 0
    }
}
