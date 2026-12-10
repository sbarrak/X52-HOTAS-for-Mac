// The line of a rule or alarm in its list: a tick to select it, and the line that opens it.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

RowLayout {
    id: header
    property bool checked: false
    property bool open: false
    property string name
    default property alias words: line.data
    signal toggleChecked()
    signal toggleOpen()
    spacing: 8
    UiCheck { checked: header.checked; onToggled: header.toggleChecked(); Accessible.name: "Select " + header.name }
    AbstractButton {
        id: opener
        Layout.fillWidth: true
        implicitHeight: 24
        focusPolicy: Qt.StrongFocus
        onClicked: header.toggleOpen()
        Accessible.name: header.name
        Accessible.description: header.open ? "open" : "closed"
        background: Rectangle { radius: 5; color: "transparent"; border.color: opener.visualFocus ? Look.accent : "transparent"; border.width: 2 }
        contentItem: RowLayout {
            spacing: 8
            Icon { name: "chevron"; size: 10; rotation: header.open ? 90 : 0; Layout.preferredWidth: 12 }
            RowLayout { id: line; spacing: 8; Layout.fillWidth: true }
        }
    }
}
