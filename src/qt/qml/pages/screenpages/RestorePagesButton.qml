// Back to the built-in pages, after asking.
import QtQuick
import X52Native

UiButton {
    text: "Restore default pages..."
    onClicked: App.ui.confirm("Remove all your own pages?",
                              "The stick goes back to the built-in pages, all shown, in their usual order: radios, Buttons and Brightness. This profile's buttons, lights and other settings stay as they are.",
                              "Remove all", () => { X52.pages_restore_default(); App.pageSel = ""; App.tick() })
}
