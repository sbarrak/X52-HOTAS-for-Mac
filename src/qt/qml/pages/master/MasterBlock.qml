// A master switch: the screen or every light on only while a dataref has the chosen value (MasterBlock).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: block
    property int which: 0   // 0 screen, 1 lights
    property string title
    readonly property bool hasRef: (App.revision, X52.trg_ref(2, which, 0)) !== ""
    spacing: 8
    function use(ref) { X52.trg_set(2, which, 0, ref, 4, 1, 0); X52.trg_set_join(2, which, 0); App.tick() }
    UiHeading { text: block.title }
    UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary
              text: block.hasRef ? "On while: " + (App.revision, App.slowTick, Rules.summary(2, block.which)) : "Always on (no dataref chosen)." }
    TriggerEditor { Layout.fillWidth: true; kind: 2; index: block.which }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiButton { text: "Use avionics power"; onClicked: block.use("sim/cockpit2/switches/avionics_power_on") }
        UiButton { text: "Use battery"; onClicked: block.use("sim/cockpit/electrical/battery_on") }
        UiButton { text: "Always on"; onClicked: block.use("") }
        Item { Layout.fillWidth: true }
        UiButton {
            text: "Try it off on the stick"
            enabled: !App.pluginActive && App.connected
            tip: "Switches it off on the stick for a few seconds, whatever the simulator says"
            onClicked: { X52.master_try(block.which); App.tick() }
        }
        UiLabel { visible: App.masterTried === block.which; text: "Off for a few seconds"; color: Look.secondary }
    }
}
