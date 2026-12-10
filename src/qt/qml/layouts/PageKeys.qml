// The page keys every layout has: Ctrl+1..9 and Ctrl+0 for the pages shown, Ctrl+[ for Home (the Mac's Command keys).
import QtQuick

Item {
    Repeater {
        model: App.visibleTabs(App.advanced)
        Item {
            Shortcut { sequence: "Ctrl+" + ((index + 1) % 10); enabled: index < 10; onActivated: App.open(modelData[0]) }
        }
    }
    Shortcut { sequence: "Ctrl+["; enabled: App.skin.hasHome; onActivated: App.showOverview() }
}
