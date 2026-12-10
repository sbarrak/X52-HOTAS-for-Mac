// The first test, and optionally a second and a third, all joined with AND or all with OR (TriggerEditor).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: trig
    property int kind
    property int index
    readonly property int join: (App.revision, X52.trg_join(kind, index))
    spacing: 10
    ConditionRow { Layout.fillWidth: true; kind: trig.kind; index: trig.index; which: 0 }
    RowLayout {
        spacing: 8
        UiLabel { text: "Combine with"; Layout.preferredWidth: 110 }
        UiSegmented { fixed: true; cellWidth: 110; titles: Rules.joins; current: trig.join
                      onPicked: i => { X52.trg_set_join(trig.kind, trig.index, i); App.tick() }
                      Accessible.name: "Combine with" }
    }
    ConditionRow { visible: trig.join !== 0; Layout.fillWidth: true; kind: trig.kind; index: trig.index; which: 1 }
    // A third test (same AND / OR) once the second one has a dataref.
    ConditionRow { visible: trig.join !== 0 && (App.revision, X52.trg_ref(trig.kind, trig.index, 1)) !== ""
                   Layout.fillWidth: true; kind: trig.kind; index: trig.index; which: 2 }
}
