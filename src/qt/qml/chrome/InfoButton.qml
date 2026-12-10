// An explanation kept out of the way: the (i) opens the whole text in a bubble (InfoButton in main.swift).
import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: b
    property string topic
    property string info
    implicitWidth: 18; implicitHeight: 18
    focusPolicy: Qt.StrongFocus
    contentItem: Icon { name: "info"; size: 15; colour: b.visualFocus ? Look.accent : Look.secondary }
    background: Item {}
    onClicked: bubble.open()
    Accessible.name: "About " + topic
    ToolTip.visible: hovered && !bubble.visible
    ToolTip.delay: 800
    ToolTip.text: "About " + topic
    Popup {
        id: bubble
        y: b.height + 6
        x: Math.min(0, -width / 2 + b.width / 2)
        width: 380
        padding: 14
        background: Rectangle { radius: 10; color: Look.card; border.color: Look.faint }
        contentItem: TextEdit {
            text: b.info
            readOnly: true
            selectByMouse: true
            wrapMode: Text.Wrap
            color: Look.text
            font.pixelSize: Look.body
        }
    }
}
