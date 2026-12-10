// An axis: how far it is now, its dead zone, expo and inversion (AxisCurveRow).
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: row
    property string title
    property string key
    property int usage
    readonly property var axis: App.axes.find(a => a.usage === usage)
    readonly property int rev: App.revision
    spacing: 12
    UiLabel { text: row.title; Layout.preferredWidth: 120; color: row.axis && row.axis.moving ? Look.green : Look.text }
    UiLevelBar { Layout.preferredWidth: 110; value: row.axis ? row.axis.percent / 100 : 0 }
    UiLabel { text: row.axis ? row.axis.percent + " %" : "-"; Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; font.features: { "tnum": 1 } }
    UiStepper { Layout.preferredWidth: 170; value: (row.rev, App.get("axis_" + row.key + "_deadzone")); from: 0; to: 40
                format: v => "Dead zone " + v + " %"; onChanged: v => App.set("axis_" + row.key + "_deadzone", v) }
    UiStepper { Layout.preferredWidth: 150; value: (row.rev, App.get("axis_" + row.key + "_expo")); from: 0; to: 100; step: 5
                format: v => "Expo " + v + " %"; onChanged: v => App.set("axis_" + row.key + "_expo", v) }
    UiCheck { text: "Invert"; checked: (row.rev, App.get("axis_" + row.key + "_invert")) !== 0
              onToggled: App.set("axis_" + row.key + "_invert", checked ? 1 : 0) }
}
