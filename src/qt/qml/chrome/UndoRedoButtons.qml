// Undo and redo for the edits to the profile in use.
import QtQuick
import QtQuick.Controls.Basic

Row {
    spacing: 2
    UiButton {
        iconName: "undo"; implicitWidth: 34; capsule: true
        enabled: App.canUndo
        onClicked: App.undo()
        tip: App.canUndo ? "Undo the last change  (Ctrl+Z)" : App.isStandard ? "Ready-made profiles are never changed" : "Nothing to undo"
        Accessible.name: "Undo"
    }
    UiButton {
        iconName: "redo"; implicitWidth: 34; capsule: true
        enabled: App.canRedo
        onClicked: App.redo()
        tip: App.canRedo ? "Redo  (Ctrl+Shift+Z)" : "Nothing to redo"
        Accessible.name: "Redo"
    }
    Shortcut { sequences: [StandardKey.Undo]; enabled: App.canUndo; onActivated: App.undo() }
    Shortcut { sequences: [StandardKey.Redo]; enabled: App.canRedo; onActivated: App.redo() }
}
