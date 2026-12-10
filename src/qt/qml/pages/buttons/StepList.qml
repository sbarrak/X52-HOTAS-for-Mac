// What a button does when pressed, held or released: its name on the stick's screen and its steps (StepList).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: list
    property int hold: 0
    property string title
    readonly property int rev: App.revision
    readonly property int count: (rev, X52.step_count(App.btn, App.btnLayer, hold))
    spacing: 8
    UiLabel { text: list.title; color: Look.orange; Accessible.role: Accessible.Heading }
    RowLayout {
        visible: list.hold !== 2   // a release has no name of its own
        spacing: 8
        UiLabel { text: "Name on screen"; Layout.preferredWidth: 110 }
        UiLiveField {
            Layout.preferredWidth: 220
            placeholderText: "up to 16 characters"
            maximumLength: 16
            value: (list.rev, X52.bind_label(App.btn, App.btnLayer, list.hold))
            onCommit: t => { X52.bind_set_label(App.btn, App.btnLayer, list.hold, t.substring(0, 16)); App.tick() }
            Accessible.name: "Name on screen"
        }
    }
    Repeater {
        model: list.count
        StepRow { Layout.fillWidth: true; hold: list.hold; index: model.index }
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        UiButton { text: "+ Command"; onClicked: { X52.step_add(App.btn, App.btnLayer, list.hold, 0); App.tick() } }
        UiButton { visible: App.advanced; text: "+ Keystroke"; onClicked: { X52.step_add(App.btn, App.btnLayer, list.hold, 1); App.tick() } }
        UiButton { visible: App.advanced; text: "+ Dataref"; onClicked: { X52.step_add(App.btn, App.btnLayer, list.hold, 3); App.tick() } }
        UiButton { visible: App.advanced; text: "+ Wait"; onClicked: { X52.step_add(App.btn, App.btnLayer, list.hold, 2); App.tick() } }
    }
    UiNote {
        visible: App.advanced && list.hold === 2
        Layout.fillWidth: true
        small: true
        text: "A dataref here can put back the value remembered when pressed."
    }
}
