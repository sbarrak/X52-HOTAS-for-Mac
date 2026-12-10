// One test: a dataref, how its value compares, and NOT (ConditionRow in main.swift). Under the dataref, what
// X-Plane makes of it, on a line that is there before X-Plane answers so nothing below moves when it does.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: cond
    property int kind
    property int index
    property int which
    readonly property int rev: App.revision
    readonly property string ref: (rev, X52.trg_ref(kind, index, which))
    spacing: 8
    function write(changes) {
        X52.trg_set(kind, index, which,
                    changes.ref !== undefined ? changes.ref : X52.trg_ref(kind, index, which),
                    changes.op !== undefined ? changes.op : X52.trg_op(kind, index, which),
                    changes.value !== undefined ? changes.value : X52.trg_value(kind, index, which),
                    (changes.negate !== undefined ? changes.negate : X52.trg_negate(kind, index, which) !== 0) ? 1 : 0)
        App.tick()
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiLabel { text: cond.which === 0 ? "Dataref" : cond.which === 1 ? "Second dataref" : "Third dataref"; Layout.preferredWidth: 110
                  Layout.alignment: Qt.AlignTop; topPadding: 4 }
        CatalogField {
            Layout.fillWidth: true
            kind: 1
            placeholder: "e.g. sim/flightmodel/controls/parkbrake, or name[3]"
            value: cond.ref
            onCommit: t => cond.write({ ref: t })
        }
    }
    UiNote {
        visible: cond.ref !== ""
        Layout.leftMargin: 118
        Layout.fillWidth: true
        text: { const s = App.liveStatus[App.statusKey(cond.kind, cond.index, cond.which)]; return s ? s : " " }
    }
    RowLayout {
        spacing: 8
        UiLabel { text: cond.which === 0 ? "When value is" : "and its value is"; Layout.preferredWidth: 110 }
        UiMenu {
            implicitWidth: 70
            model: Rules.ops
            currentIndex: (cond.rev, X52.trg_op(cond.kind, cond.index, cond.which))
            onActivated: i => cond.write({ op: i })
            Accessible.name: "Comparison"
        }
        UiNumberField { implicitWidth: 90; value: (cond.rev, X52.trg_value(cond.kind, cond.index, cond.which)); onCommit: v => cond.write({ value: v })
                        Accessible.name: "Value" }
        UiCheck {
            text: "NOT"
            checked: (cond.rev, X52.trg_negate(cond.kind, cond.index, cond.which)) !== 0
            onToggled: cond.write({ negate: checked })
            tip: "Turns the test around: true when the test is not met"
        }
    }
}
