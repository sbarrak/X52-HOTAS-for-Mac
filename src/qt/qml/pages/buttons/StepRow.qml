// One step of a button: a command, a keystroke, a wait or a dataref, with its arrows and delete (StepRow).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: row
    property int hold: 0
    property int index: 0
    readonly property int b: App.btn
    readonly property int l: App.btnLayer
    readonly property int rev: App.revision
    readonly property int kind: (rev, X52.step_kind(b, l, hold, index))
    readonly property int count: (rev, X52.step_count(b, l, hold))
    readonly property string text: (rev, X52.step_text(b, l, hold, index))
    readonly property int op: (rev, X52.step_op(b, l, hold, index))
    function num(which) { return (rev, X52.step_num(b, l, hold, index, which)) }
    readonly property var tags: ["CMD", "KEY", "WAIT", "DATA"]
    readonly property var ops: ["Set", "Toggle", "Add", "Save", "Restore"]
    spacing: 4

    function write(changes) {
        const nums = [0, 1, 2, 3].map(i => X52.step_num(b, l, hold, index, i))
        if (changes.num !== undefined) nums[changes.num] = changes.value
        X52.step_set(b, l, hold, index,
                     changes.text !== undefined ? changes.text : X52.step_text(b, l, hold, index),
                     changes.ms !== undefined ? changes.ms : X52.step_ms(b, l, hold, index),
                     changes.op !== undefined ? changes.op : X52.step_op(b, l, hold, index),
                     nums[0], nums[1], nums[2], nums[3])
        App.tick()
    }
    function opNote(o) {
        return o === 3 ? "remember its value" : o === 4 ? "write the remembered value back"
             : "run a command when the remembered value was in a range (edit in the profile file)"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 44; implicitHeight: 22; radius: 4
            color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.2)
            Text { anchors.centerIn: parent; text: row.tags[Math.max(0, Math.min(3, row.kind))]; color: Look.text; font.pixelSize: Look.small }
        }
        CatalogField {
            visible: row.kind === 0 || row.kind === 3
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            kind: row.kind === 3 ? 1 : 0
            placeholder: row.kind === 3 ? "dataref, e.g. sim/cockpit2/switches/..., or name[3]" : "command, e.g. sim/flight_controls/gear_toggle"
            value: row.text
            onCommit: t => row.write({ text: t })
        }
        UiLiveField {
            visible: row.kind === 1
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            placeholderText: "key, e.g. shift+f1"
            value: row.text
            onCommit: t => row.write({ text: t })
        }
        RowLayout {
            visible: row.kind === 2
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            UiNumberField { whole: true; implicitWidth: 80; value: (row.rev, X52.step_ms(row.b, row.l, row.hold, row.index)); onCommit: v => row.write({ ms: v }) }
            UiLabel { text: "ms" }
            Item { Layout.fillWidth: true }
        }
        UiButton { Layout.alignment: Qt.AlignTop; iconName: "arrow-up"; implicitWidth: 28; enabled: row.index > 0
                   Accessible.name: "Move up"; onClicked: { X52.step_move(row.b, row.l, row.hold, row.index, -1); App.tick() } }
        UiButton { Layout.alignment: Qt.AlignTop; iconName: "arrow-down"; implicitWidth: 28; enabled: row.index < row.count - 1
                   Accessible.name: "Move down"; onClicked: { X52.step_move(row.b, row.l, row.hold, row.index, 1); App.tick() } }
        UiButton { Layout.alignment: Qt.AlignTop; iconName: "close"; implicitWidth: 28
                   Accessible.name: "Remove"; onClicked: { X52.step_remove(row.b, row.l, row.hold, row.index); App.tick() } }
    }
    // A dataref: what to do with it, and what that needs.
    Flow {
        visible: row.kind === 3
        Layout.fillWidth: true
        Layout.leftMargin: 52
        spacing: 8
        UiSegmented { titles: row.ops; cellWidth: 60; current: row.op; onPicked: i => row.write({ op: i }); Accessible.name: "Dataref action" }
        Row {
            visible: row.op <= 1
            spacing: 8
            UiLabel { text: row.op === 0 ? "to" : "between"; anchors.verticalCenter: parent.verticalCenter }
            UiNumberField { implicitWidth: row.op === 0 ? 80 : 70; value: row.num(0); onCommit: v => row.write({ num: 0, value: v }) }
            UiLabel { visible: row.op === 1; text: "and"; anchors.verticalCenter: parent.verticalCenter }
            UiNumberField { visible: row.op === 1; implicitWidth: 70; value: row.num(1); onCommit: v => row.write({ num: 1, value: v }) }
        }
        Row {
            visible: row.op === 2
            spacing: 8
            UiLabel { text: "by"; anchors.verticalCenter: parent.verticalCenter }
            UiNumberField { implicitWidth: 70; value: row.num(0); onCommit: v => row.write({ num: 0, value: v }) }
        }
        Row {
            visible: row.op === 2
            spacing: 8
            UiLabel { text: "keep between"; anchors.verticalCenter: parent.verticalCenter }
            UiNumberField { implicitWidth: 60; value: row.num(2); onCommit: v => row.write({ num: 2, value: v }) }
            UiLabel { text: "and"; anchors.verticalCenter: parent.verticalCenter }
            UiNumberField { implicitWidth: 60; value: row.num(3); onCommit: v => row.write({ num: 3, value: v }) }
        }
        UiNote {
            visible: row.op >= 3
            width: Math.min(implicitWidth, row.width - 52)
            text: row.opNote(row.op)
            font.pixelSize: Look.body
        }
    }
}
