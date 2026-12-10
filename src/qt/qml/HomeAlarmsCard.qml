// The alarms, as on Crystal's card (AlarmLampsCard). On Frost's and Military's Home.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ControlCard {
    id: alarms
    readonly property int count: (App.revision, X52.alarm_count())
    readonly property var on: { const a = []; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) a.push(i); return a }
    readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
    title: "Alarms"; icon: Look.pageIcon(2); tinted: true; tint: Look.pageTint(2)
    note: on.length > 0 ? on.length + " active" : unknown ? "Waiting for X-Plane" : ""
    onOpenPage: App.open(2)
    Item {
        anchors.fill: parent
        Text { visible: alarms.count === 0; text: "No alarms yet"; color: Look.secondary; font.pixelSize: 12 }
        Column {
            id: alarmList
            visible: alarms.count > 0
            width: parent.width
            readonly property int fit: Math.max(1, Math.floor(parent.height / 20))
            // When they do not all fit, the active ones come first, so none is on out of sight.
            readonly property var all: {
                const every = [...Array(alarms.count).keys()]
                return alarms.count <= fit ? every : alarms.on.concat(every.filter(i => alarms.on.indexOf(i) < 0))
            }
            readonly property var shown: all.slice(0, alarms.count <= fit ? alarms.count : fit - 1)
            Repeater {
                model: alarmList.shown
                HomeAlarmLamp { width: alarmList.width; height: 20; index: modelData }
            }
            Text {
                visible: alarmList.shown.length < alarms.count
                height: 20
                leftPadding: 5
                verticalAlignment: Text.AlignVCenter
                text: (alarms.count - alarmList.shown.length) + " more"
                color: Look.secondary
                font.pixelSize: 12
                MouseArea { anchors.fill: parent; onClicked: App.open(2) }
            }
        }
    }
}
