// One short line and the (i) with the rest.
import QtQuick

Row {
    property string topic
    property string short: ""
    property string info
    spacing: 6
    UiNote {
        visible: parent.short !== ""
        text: parent.short
        width: Math.min(implicitWidth, (parent.parent ? parent.parent.width : 600) - 30)
        anchors.verticalCenter: parent.verticalCenter
    }
    InfoButton { topic: parent.topic; info: parent.info; anchors.verticalCenter: parent.verticalCenter }
}
