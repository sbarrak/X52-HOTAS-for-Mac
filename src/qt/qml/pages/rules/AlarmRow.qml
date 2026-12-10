// An alarm, opened (AlarmRow in main.swift): its name, light, effect, colours and test, and a try on the stick.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: row
    property int alarm
    readonly property int rev: App.revision
    readonly property int led: (rev, X52.alarm_led(alarm))
    readonly property int effect: (rev, X52.alarm_effect(alarm))
    readonly property int fast: (rev, X52.alarm_fast(alarm))
    readonly property bool single: X52.led_single(led) !== 0
    spacing: 10
    function write(c) {
        const a = alarm
        X52.alarm_set(a, c.name !== undefined ? c.name : X52.alarm_name(a), c.led !== undefined ? c.led : X52.alarm_led(a),
                      c.effect !== undefined ? c.effect : X52.alarm_effect(a), c.fast !== undefined ? c.fast : X52.alarm_fast(a),
                      c.color !== undefined ? c.color : X52.alarm_color(a), c.color2 !== undefined ? c.color2 : X52.alarm_color2(a))
        App.tick()
    }
    Item { implicitHeight: 6 }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Name"; Layout.preferredWidth: 110 }
        UiLiveField { Layout.preferredWidth: 240; placeholderText: "e.g. Stall"; value: (row.rev, X52.alarm_name(row.alarm))
                      onCommit: t => row.write({ name: t }); Accessible.name: "Name" }
        Item { Layout.fillWidth: true }
        UiButton { text: "Move up"; enabled: row.alarm > 0
                   onClicked: { X52.alarm_move(row.alarm, -1); App.alarmOpen = [row.alarm - 1]; App.tick() } }
        UiButton { text: "Move down"; enabled: row.alarm < X52.alarm_count() - 1
                   onClicked: { X52.alarm_move(row.alarm, 1); App.alarmOpen = [row.alarm + 1]; App.tick() } }
    }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Light"; Layout.preferredWidth: 110 }
        LightMenu { selection: row.led; onPicked: l => row.write({ led: l }) }
    }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Effect"; Layout.preferredWidth: 110 }
        UiSegmented { fixed: true; cellWidth: 90; titles: Rules.effects; current: row.effect; onPicked: i => row.write({ effect: i })
                      Accessible.name: "Effect" }
        UiMenu {
            visible: row.effect !== 0
            implicitWidth: 170
            model: ["Slow (1 s a cycle)", "Fast (0.5 s a cycle)"]
            currentIndex: row.fast
            onActivated: i => row.write({ fast: i })
            Accessible.name: "Speed"
        }
    }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: row.effect === 2 ? "Colours" : "Colour"; Layout.preferredWidth: 110 }
        ColorChoice { allowMode: false; single: row.single; selection: (row.rev, X52.alarm_color(row.alarm)); onPicked: v => row.write({ color: v }) }
        UiLabel { visible: row.effect === 2; text: "and" }
        ColorChoice { visible: row.effect === 2; allowMode: false; single: row.single; selection: (row.rev, X52.alarm_color2(row.alarm))
                      onPicked: v => row.write({ color2: v }) }
    }
    UiLabel { visible: App.advanced; Layout.leftMargin: 28; text: "Triggered when"; color: Look.secondary }
    TriggerEditor { visible: App.advanced; Layout.fillWidth: true; Layout.leftMargin: 28; kind: 1; index: row.alarm }
    UiLabel { visible: !App.advanced; Layout.leftMargin: 28; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary
              text: "Triggered when: " + (row.rev, Rules.summary(1, row.alarm)) }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiButton {
            text: "Try on the stick"
            enabled: !App.pluginActive && App.connected
            tip: "Shows this alarm on its light for a few seconds, whatever the simulator says"
            onClicked: { X52.alarm_try(row.alarm); App.tick() }
        }
        UiLabel { visible: App.tried === row.alarm; text: "Showing on the stick now"; color: Look.secondary }
    }
    Item { implicitHeight: 6 }
}
