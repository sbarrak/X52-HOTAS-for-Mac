// A one-line text field. `mono` for what goes on the stick's screen.
import QtQuick
import QtQuick.Controls.Basic

TextField {
    id: f
    property bool mono: false
    property string tip: ""
    implicitHeight: 24
    font.pixelSize: Look.body
    font.family: mono ? Look.mono : ""
    color: Look.text
    placeholderTextColor: Look.tertiary
    selectionColor: Look.accent
    selectedTextColor: Look.onAccent
    leftPadding: 7; rightPadding: 7; topPadding: 2; bottomPadding: 2
    selectByMouse: true
    background: Rectangle {
        radius: 5
        color: Look.dark ? Qt.rgba(1, 1, 1, 0.06) : "white"
        border.color: f.activeFocus ? Look.accent : Look.faint
        border.width: f.activeFocus ? 2 : 1
    }
    ToolTip.visible: tip !== "" && hovered
    ToolTip.delay: 800
    ToolTip.text: tip
}
