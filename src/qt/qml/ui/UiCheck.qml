// A check box with its words.
import QtQuick
import QtQuick.Controls.Basic

CheckBox {
    id: c
    property string tip: ""
    spacing: 6
    padding: 0
    focusPolicy: Qt.StrongFocus
    indicator: Rectangle {
        implicitWidth: 15; implicitHeight: 15
        x: c.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        radius: 4
        color: c.checked ? Look.accent : (Look.dark ? Qt.rgba(1, 1, 1, 0.08) : "white")
        border.color: c.visualFocus ? Look.accent : c.checked ? Look.accent : Look.faint
        border.width: c.visualFocus ? 2 : 1
        opacity: c.enabled ? 1 : 0.4
        Text {
            anchors.centerIn: parent
            visible: c.checked
            text: "✓"
            color: Look.onAccent
            font.pixelSize: 11
            font.bold: true
        }
    }
    contentItem: Text {
        leftPadding: c.indicator.width + (c.text !== "" ? c.spacing : 0)
        text: c.text
        color: Look.text
        opacity: c.enabled ? 1 : 0.4
        font.pixelSize: Look.body
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.Wrap
    }
    ToolTip.visible: tip !== "" && hovered
    ToolTip.delay: 800
    ToolTip.text: tip
}
