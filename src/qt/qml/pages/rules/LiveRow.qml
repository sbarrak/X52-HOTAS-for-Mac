// A live light rule, opened (LiveRow in main.swift): the light, its levels, the test and the colours.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: row
    property int rule
    readonly property int rev: App.revision
    readonly property int led: (rev, X52.rule_led(rule))
    readonly property bool single: X52.led_single(led) !== 0
    readonly property int then: (rev, X52.rule_then(rule))
    readonly property int other: (rev, X52.rule_else(rule))
    readonly property int level: (rev, X52.rule_level(rule))
    readonly property int levels: (rev, X52.rule_levels(rule))
    readonly property bool last: level === levels
    spacing: 10
    function write(changes) {
        const target = changes.led !== undefined ? changes.led : X52.rule_led(rule)
        const full = X52.rule_set(rule, target, changes.then !== undefined ? changes.then : X52.rule_then(rule),
                                  changes.other !== undefined ? changes.other : X52.rule_else(rule)) === -2
        App.liveNotice = full ? X52.led_title(target) + " already has 3 levels, the most a light can have. The light was not changed: pick another light, or remove a level first." : ""
        App.tick()
    }
    Item { implicitHeight: 6 }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Light"; Layout.preferredWidth: 110 }
        LightMenu { selection: row.led; onPicked: l => row.write({ led: l }) }
        Item { Layout.fillWidth: true }
        UiMenuButton {
            text: "Start from"
            implicitWidth: 110
            items: { const n = X52.preset_count(), names = []; for (let i = 0; i < n; ++i) names.push(X52.preset_name(i)); return names }
            onChosen: i => { X52.rule_preset(row.rule, i); App.tick() }
        }
    }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Level " + row.level + " of " + row.levels; color: Look.secondary }
        UiButton {
            text: "Add level"
            enabled: row.levels < 3
            tip: "Adds another test for this light. The first level whose test is true decides the colour."
            onClicked: {
                const n = X52.rule_add_level(row.rule)
                if (n >= 0) { App.liveOpen = [n]; App.liveNotice = "" }
                else App.liveNotice = "A light can have 3 levels at most."
                App.tick()
            }
        }
    }
    TriggerEditor { Layout.fillWidth: true; Layout.leftMargin: 28; kind: 0; index: row.rule }
    RowLayout {
        Layout.leftMargin: 28
        spacing: 8
        UiLabel { text: "Light is"; Layout.preferredWidth: 110 }
        ColorChoice { selection: row.then; single: row.single; onPicked: v => row.write({ then: v }) }
        UiLabel { visible: row.last; text: row.levels > 1 ? "when true, and otherwise" : "when true, and" }
        ColorChoice { visible: row.last; selection: row.other; single: row.single; onPicked: v => row.write({ other: v }) }
        UiLabel { visible: row.last && row.levels === 1; text: "when not" }
        UiLabel { visible: !row.last; text: "when true; if not, the next level decides" }
    }
    Item { implicitHeight: 6 }
}
