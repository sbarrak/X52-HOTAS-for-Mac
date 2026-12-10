// A colour for a light: the mode's own colour (where allowed), off, or a colour; a light with one colour is off or on.
import QtQuick

UiMenu {
    id: choice
    property int selection: 0
    property bool single: false
    property bool allowMode: true
    signal picked(int value)
    readonly property var values: (allowMode ? [-1] : []).concat(single ? [0, 1] : [0, 1, 2, 3])
    readonly property var names: (allowMode ? ["Mode colour"] : []).concat(single ? ["Off", "On"] : ["Off", "Green", "Amber", "Red"])
    implicitWidth: 120
    model: names
    currentIndex: Math.max(0, values.indexOf(selection))
    onActivated: i => { if (values[i] !== selection) picked(values[i]) }
}
