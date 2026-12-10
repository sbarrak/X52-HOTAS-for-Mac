// An on/off switch in the skin's colour, with its words beside it when given.
import QtQuick
import X52Native
import QtQuick.Controls.Basic

Switch {
    id: s
    property bool small: false
    property string tip: ""
    property color onColour: Look.accent
    spacing: 8
    padding: 0
    focusPolicy: Qt.StrongFocus
    indicator: Rectangle {
        implicitWidth: s.small ? 32 : 40
        implicitHeight: s.small ? 18 : 22
        x: s.leftPadding
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: s.checked ? s.onColour : Look.faint
        border.color: s.visualFocus ? Look.accent : "transparent"
        border.width: 2
        opacity: s.enabled ? 1 : 0.4
        Rectangle {
            width: parent.height - 4; height: width; radius: width / 2
            x: s.checked ? parent.width - width - 2 : 2
            anchors.verticalCenter: parent.verticalCenter
            color: "white"
            Behavior on x { enabled: !Host.reduceMotion(); NumberAnimation { duration: 120 } }
        }
    }
    contentItem: Text {
        leftPadding: s.text !== "" ? s.indicator.width + s.spacing : s.indicator.width
        text: s.text
        color: Look.text
        opacity: s.enabled ? 1 : 0.4
        font.pixelSize: Look.body
        verticalAlignment: Text.AlignVCenter
    }
    ToolTip.visible: tip !== "" && hovered
    ToolTip.delay: 800
    ToolTip.text: tip
}
