// A line of the pages list: its icon, title and number of rows; the selected one on the skin's selection colour.
import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: line
    property bool on: false
    property string iconName
    property string title
    property bool struck: false
    property bool dim: false
    property string count: ""
    property real indent: 6
    height: 24
    focusPolicy: Qt.NoFocus
    Accessible.name: title
    Accessible.role: Accessible.ListItem
    Accessible.selected: on
    background: Rectangle { radius: 5; color: line.on ? Look.selection : "transparent" }
    contentItem: Item {
        Icon { id: icon; x: line.indent; anchors.verticalCenter: parent.verticalCenter; name: line.iconName; size: 13
               colour: line.on ? "white" : Look.secondary }
        Text {
            x: icon.x + 22
            width: parent.width - x - countText.width - 10
            anchors.verticalCenter: parent.verticalCenter
            text: line.title
            elide: Text.ElideRight
            font.pixelSize: Look.body
            font.strikeout: line.struck
            color: line.on ? "white" : line.dim ? Look.secondary : Look.text
        }
        Text { id: countText; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
               text: line.count; font.pixelSize: Look.small; color: line.on ? Qt.rgba(1, 1, 1, 0.8) : Look.secondary }
    }
}
