// Shown above a page while a ready-made profile is in use.
import QtQuick
import X52Native

Rectangle {
    property bool glass: App.skin.layout !== "classic"
    radius: 6
    color: glass ? Look.fill : Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.12)
    Row {
        x: 8
        spacing: 10
        anchors.verticalCenter: parent.verticalCenter
        Icon { name: "lock"; size: 13; anchors.verticalCenter: parent.verticalCenter }
        UiLabel { text: "Ready-made profile: never changed. A change is saved as a new profile of yours."
                  anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                  width: Math.min(implicitWidth, parent.parent.width - saveBtn.width - 60) }
    }
    UiButton {
        id: saveBtn
        anchors.right: parent.right; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: "Save as new profile..."
        onClicked: App.saveAsNew()
    }
}
