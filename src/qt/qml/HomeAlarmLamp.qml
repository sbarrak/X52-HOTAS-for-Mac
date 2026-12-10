// One alarm's lamp and name on a Home page. A click tries it on the stick, or opens Alarms when it cannot be tried.
import QtQuick
import X52Native

Item {
    id: alarmLamp
    property int index
    readonly property bool on: index < App.alarmStates.length && App.alarmStates[index] === 1
    readonly property color colour: Look.swatch[Math.max(1, Math.min(3, X52.alarm_color(index)))]
    readonly property bool canTry: !App.pluginActive && App.connected
    Rectangle { anchors.fill: parent; radius: 6; color: colour; opacity: on ? 0.18 : 0 }
    Row {
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Bead {
            anchors.verticalCenter: parent.verticalCenter
            size: 11
            property bool bright: true
            colour: on ? Qt.rgba(alarmLamp.colour.r, alarmLamp.colour.g, alarmLamp.colour.b, bright ? 1 : 0.35) : undefined
            halo: on && bright ? 6 : 0
            Timer { interval: 500; repeat: true; running: on; onTriggered: parent.bright = !parent.bright }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: X52.alarm_name(index)
            color: Look.text
            font.pixelSize: 12
            font.weight: on ? Font.DemiBold : Font.Normal
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: canTry ? X52.alarm_try(index) : App.open(2)
    }
    Accessible.name: X52.alarm_name(index)
    Accessible.description: on ? "Active" : "Not active"
}
