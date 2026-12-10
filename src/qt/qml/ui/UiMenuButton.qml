// A button that opens a list of choices (the Mac's Menu): `items` are the words, `chosen(index)` the answer.
import QtQuick
import QtQuick.Controls.Basic

UiButton {
    id: mb
    property var items: []
    signal chosen(int index)
    rightPadding: 22
    onClicked: menu.popup(mb, 0, mb.height + 2)
    Icon { name: "chevron"; size: 8; rotation: 90; colour: Look.secondary
           anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter }
    UiPopupMenu {
        id: menu
        Instantiator {
            model: mb.items
            delegate: UiMenuItem { text: modelData; onTriggered: mb.chosen(index) }
            onObjectAdded: (i, item) => menu.insertItem(i, item)
            onObjectRemoved: (i, item) => menu.removeItem(item)
        }
    }
}
