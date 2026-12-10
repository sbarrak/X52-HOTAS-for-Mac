// Basic or Advanced: how much the window shows.
import QtQuick

UiSegmented {
    titles: ["Basic", "Advanced"]
    current: App.advanced ? 1 : 0
    onPicked: i => App.setAdvanced(i === 1)
    tips: ["Basic shows the everyday settings. Your profiles are not changed.", "Advanced shows everything. Your profiles are not changed."]
    Accessible.name: "View"
}
