// A dial or the slider: how far it is, its Steady, and for the dials their job in X-Plane (DialSteadyRow).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: dial
    property string title
    property string key
    property int usage
    readonly property var axis: App.axes.find(a => a.usage === usage)
    readonly property int rev: App.revision
    readonly property bool isDial: key !== "slider"
    readonly property int job: (rev, App.get("rotary_" + key))
    spacing: 10
    RowLayout {
        spacing: 12
        UiLabel { text: dial.title; Layout.preferredWidth: 120; color: dial.axis && dial.axis.moving ? Look.green : Look.text }
        UiLevelBar { Layout.preferredWidth: 110; value: dial.axis ? dial.axis.percent / 100 : 0 }
        UiLabel { text: dial.axis ? dial.axis.percent + " %" : "-"; Layout.preferredWidth: 48; horizontalAlignment: Text.AlignRight; font.features: { "tnum": 1 } }
        UiStepper { visible: App.advanced; Layout.preferredWidth: 170; value: (dial.rev, App.get("steady_" + dial.key)); from: 0; to: 20
                    format: v => "Steady " + v + " %"; onChanged: v => App.set("steady_" + dial.key, v) }
        UiMenu {
            visible: dial.isDial
            implicitWidth: 130
            model: { const n = X52.dial_use_count(), names = []; for (let j = 0; j < n; ++j) names.push(X52.dial_use_name(j)); return names }
            currentIndex: dial.job
            onActivated: i => App.set("rotary_" + dial.key, i)
            Accessible.name: dial.title + " job"
        }
        UiCheck { visible: dial.isDial; enabled: dial.job !== 0; text: "Invert"
                  checked: (dial.rev, App.get("rotary_" + dial.key + "_invert")) !== 0
                  onToggled: App.set("rotary_" + dial.key + "_invert", checked ? 1 : 0) }
    }
    // A lever job: the part of its range a full turn covers.
    RowLayout {
        visible: App.advanced && dial.isDial && dial.job >= 3
        spacing: 12
        Item { Layout.preferredWidth: 120 }
        UiStepper { Layout.preferredWidth: 150; value: (dial.rev, App.get("rotary_" + dial.key + "_from")); from: 0; to: 100; step: 5
                    format: v => "From " + v + " %"; onChanged: v => App.set("rotary_" + dial.key + "_from", v)
                    tip: "A full turn of the dial covers From..To percent of the job's range for this aircraft. From above To turns it the other way." }
        UiStepper { Layout.preferredWidth: 150; value: (dial.rev, App.get("rotary_" + dial.key + "_to")); from: 0; to: 100; step: 5
                    format: v => "To " + v + " %"; onChanged: v => App.set("rotary_" + dial.key + "_to", v)
                    tip: "A full turn of the dial covers From..To percent of the job's range for this aircraft. From above To turns it the other way." }
    }
}
