// One choice of a radio group (the Mac's .radioGroup picker).
import QtQuick
import QtQuick.Controls.Basic

RadioButton {
    id: radio
    spacing: 6
    padding: 0
    indicator: Rectangle {
        x: 0; y: (radio.height - height) / 2
        width: 16; height: 16; radius: 8
        color: radio.checked ? Look.accent : Look.card
        border.color: radio.checked ? Look.accent : radio.visualFocus ? Look.accent : Look.faint
        border.width: radio.visualFocus ? 2 : 1
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Look.onAccent; visible: radio.checked }
    }
    contentItem: Text {
        leftPadding: radio.indicator.width + radio.spacing
        text: radio.text
        color: radio.enabled ? Look.text : Look.tertiary
        font.pixelSize: Look.body
        verticalAlignment: Text.AlignVCenter
    }
}
