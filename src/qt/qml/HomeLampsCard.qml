// The eleven lights in one grid (LampTile in frosthome.swift); they behave as on Crystal's Lights card. On Frost's
// and Military's Home.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ControlCard {
    readonly property int pressedNow: App.connected ? App.pressed : 0
    title: "Lights / M" + Math.max(1, Math.min(3, App.mode)) + (App.shift ? " + Pinkie" : "")
    icon: Look.pageIcon(0); tinted: true; tint: Look.pageTint(0)
    // On Military's display the heading with the pinkie leaves no room for the note; the lamp's ring still shows what
    // is pressed.
    note: pressedNow > 0 && !(Look.military && App.shift) ? (App.toggleName(pressedNow) || X52.button_name(pressedNow)) + " pressed" : ""
    onOpenPage: App.open(0)
    Grid {
        id: lamps
        readonly property var spots: [[0, "Fire"], [1, "A"], [2, "B"], [8, "POV"], [5, "T1/T2"], [6, "T3/T4"],
                                      [7, "T5/T6"], [3, "D"], [4, "E"], [9, "Clutch"], [10, "Lever"]]
        anchors.fill: parent
        columns: 4
        columnSpacing: 3
        Repeater {
            model: lamps.spots
            HomeLamp { width: (lamps.width - 9) / 4; height: lamps.height / 3; led: modelData[0]; name: modelData[1] }
        }
    }
}
