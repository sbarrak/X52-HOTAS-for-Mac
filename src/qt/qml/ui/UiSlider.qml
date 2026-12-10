// A slider in the skin's colour.
import QtQuick
import QtQuick.Controls.Basic

Slider {
    id: s
    property string tip: ""
    implicitHeight: 22
    focusPolicy: Qt.StrongFocus
    background: Rectangle {
        x: s.leftPadding
        y: s.topPadding + s.availableHeight / 2 - height / 2
        width: s.availableWidth; height: 4; radius: 2
        color: Look.faint
        Rectangle { width: s.visualPosition * parent.width; height: parent.height; radius: 2; color: Look.accent }
    }
    handle: Rectangle {
        x: s.leftPadding + s.visualPosition * (s.availableWidth - width)
        y: s.topPadding + s.availableHeight / 2 - height / 2
        width: 18; height: 18; radius: 9
        color: "white"
        border.color: s.visualFocus ? Look.accent : Look.faint
        border.width: s.visualFocus ? 2 : 1
    }
    opacity: enabled ? 1 : 0.4
    ToolTip.visible: tip !== "" && hovered
    ToolTip.delay: 800
    ToolTip.text: tip
}
