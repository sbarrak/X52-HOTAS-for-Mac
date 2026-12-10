// New, copy or delete a profile, or export its manual (ProfileMenu in chrome.swift).
import QtQuick
import QtQuick.Controls.Basic
import X52Native

AbstractButton {
    id: b
    implicitWidth: 32; implicitHeight: 24
    focusPolicy: Qt.StrongFocus
    contentItem: Row {
        spacing: 1
        Icon { name: "more"; size: 16; anchors.verticalCenter: parent.verticalCenter; colour: b.visualFocus ? Look.accent : Look.text }
        Icon { name: "chevron"; size: 7; rotation: 90; anchors.verticalCenter: parent.verticalCenter; colour: Look.secondary }
    }
    background: Rectangle { radius: 6; color: b.down || menu.visible ? Look.faint : "transparent" }
    onClicked: menu.popup(b, 0, b.height + 2)
    Accessible.name: "Profile actions"
    ToolTip.visible: hovered && !menu.visible
    ToolTip.delay: 800
    ToolTip.text: App.canDelete ? "New, copy or delete a profile, or export its manual (Export Current Template)"
                                : "New or copy a profile, or export its manual with Export Current Template (Default and ready-made profiles are never deleted)"
    UiPopupMenu {
        id: menu
        UiMenuItem { text: "New blank profile..."; onTriggered: App.newBlank() }
        UiMenuItem { text: "Save as new profile..."; onTriggered: App.saveAsNew() }
        MenuSeparator {}
        UiMenuItem { text: "Export Current Template..."; onTriggered: App.exportManual() }
        UiMenuItem { text: "Save a Built-In Template Blank Copy..."; onTriggered: App.saveBuiltInTemplateCopy() }
        UiMenuItem { text: "Choose Custom Template..."; onTriggered: App.chooseManualTemplate() }
        UiMenuItem { text: "Use the Built-In Template"; visible: App.customTemplate !== ""; height: visible ? implicitHeight : 0
                     onTriggered: App.useBuiltInTemplate() }
        MenuSeparator {}
        UiMenuItem { text: "Delete this profile..."; enabled: App.canDelete; onTriggered: App.deleteCurrent() }
    }
}
