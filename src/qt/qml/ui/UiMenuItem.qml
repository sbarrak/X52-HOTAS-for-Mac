import QtQuick
import QtQuick.Controls.Basic

MenuItem {
    id: item
    implicitHeight: visible ? 24 : 0
    padding: 0
    leftPadding: 10
    contentItem: Text {
        leftPadding: item.checkable ? 18 : 0
        text: item.text
        color: item.highlighted ? Look.onAccent : Look.text
        opacity: item.enabled ? 1 : 0.4
        font.pixelSize: Look.body
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon {
        visible: item.checkable && item.checked
        x: 8; anchors.verticalCenter: parent.verticalCenter
        name: "check"; size: 12
        colour: item.highlighted ? Look.onAccent : Look.text
    }
    background: Rectangle { radius: 5; color: item.highlighted && item.enabled ? Look.selection : "transparent" }
}
