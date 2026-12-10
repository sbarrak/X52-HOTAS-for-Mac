import QtQuick

UiButton {
    visible: App.lastDeleted !== ""
    text: "Undo delete"
    onClicked: App.undoDelete()
    tip: "Brings back “" + App.profileTitle(App.lastDeleted) + "”"
}
