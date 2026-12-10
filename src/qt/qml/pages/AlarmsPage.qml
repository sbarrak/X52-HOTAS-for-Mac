// Alarms: warnings that blink on a light and overrule everything else (AlarmsTab in main.swift).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: page
    readonly property int rev: App.revision
    readonly property int count: (rev, X52.alarm_count())
    spacing: 10
    HelpLine {
        topic: "alarms"
        short: "Alarms override live lights and colours."
        info: "Alarms have the highest priority: an alarm overrules the live lights (Live lights tab), and those overrule the plain colours (Lights tab). The first alarm in the list that is triggered decides its light. An alarm that is not triggered leaves the light to the next one, so a gear alarm can still show while the stall alarm above it is quiet. A light can have up to 3 alarms, which makes levels: for example amber, then red, then red flashing, as the test gets worse. When the situation ends the alarm stops and the light goes back to its live light or colour.\n\nBlinking is done by the app or the plugin, 1 s a cycle (slow) or 0.5 s (fast). The same dataref can feed several alarms. Brightness stays as set on the Lights tab."
    }
    UiNote { visible: App.alarmNotice !== ""; Layout.fillWidth: true; text: App.alarmNotice; color: Look.orange }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiMenuButton {
            text: "Add from template"
            implicitWidth: 150
            items: { const n = X52.alarm_preset_count(), names = []; for (let i = 0; i < n; ++i) names.push(X52.alarm_preset_name(i)); return names }
            onChosen: i => {
                const n = X52.alarm_add_preset(i)
                if (n >= 0) { App.alarmOpen = App.alarmOpen.concat([n]); App.alarmNotice = "" }
                else App.alarmNotice = "That light already has 3 alarms, the most a light can have."
                App.tick()
            }
        }
        UiButton {
            visible: App.advanced
            text: "Add blank alarm"
            onClicked: {
                const n = X52.alarm_add()
                if (n >= 0) { App.alarmOpen = App.alarmOpen.concat([n]); App.alarmNotice = "" }
                else App.alarmNotice = "Every light already has 3 alarms, the most a light can have."
                App.tick()
            }
        }
        UiButton {
            text: "Remove selected"
            enabled: App.alarmChecked.length > 0
            onClicked: App.ui.confirm("Remove " + App.plural(App.alarmChecked.length, "alarm") + "?",
                                      "Their settings and tests are lost.", "Remove", () => {
                const gone = App.alarmChecked.slice().sort((a, b) => b - a)
                for (const i of gone) X52.alarm_remove(i)
                App.alarmChecked = []; App.alarmOpen = []
                App.tick()
            })
        }
        UiButton {
            implicitWidth: 96
            enabled: page.count > 0
            text: App.alarmChecked.length === page.count && page.count > 0 ? "Select none" : "Select all"
            onClicked: App.alarmChecked = App.alarmChecked.length === page.count ? [] : Array.from({ length: page.count }, (_, i) => i)
        }
        Item { Layout.fillWidth: true }
        UiLabel { text: page.count === 1 ? "1 alarm" : page.count + " alarms"; color: Look.secondary }
    }
    UiDivider {}
    UiLabel { visible: page.count === 0; color: Look.secondary
              text: "No alarms yet. Pick a template, for example the stall alarm" + (App.advanced ? ", or add a blank one." : ".") }
    UiCard {
        visible: page.count > 0
        Layout.fillHeight: true
        fill: true
        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            implicitHeight: list.implicitHeight
            contentWidth: availableWidth
            ColumnLayout {
                id: list
                width: scroll.availableWidth
                spacing: 0
                Repeater {
                    model: page.count
                    ColumnLayout {
                        id: box
                        readonly property int alarm: index
                        readonly property bool open: Rules.has(App.alarmOpen, index)
                        Layout.fillWidth: true
                        spacing: 0
                        RuleHeader {
                            Layout.fillWidth: true
                            Layout.topMargin: 6; Layout.bottomMargin: 6
                            name: X52.alarm_name(box.alarm)
                            checked: Rules.has(App.alarmChecked, box.alarm)
                            open: box.open
                            onToggleChecked: App.alarmChecked = Rules.toggled(App.alarmChecked, box.alarm)
                            onToggleOpen: App.alarmOpen = Rules.toggled(App.alarmOpen, box.alarm)
                            UiLabel { text: (box.alarm + 1) + "."; color: Look.secondary; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 22 }
                            UiLabel { text: (page.rev, X52.alarm_name(box.alarm)); font.weight: Font.Medium; elide: Text.ElideRight; Layout.preferredWidth: 130 }
                            UiLabel { text: (page.rev, X52.led_title(X52.alarm_led(box.alarm))); elide: Text.ElideRight; Layout.preferredWidth: 100 }
                            UiLabel { text: (page.rev, Rules.effectText(box.alarm) + ": " + Rules.summary(1, box.alarm)); color: Look.secondary
                                      elide: Text.ElideMiddle; Layout.fillWidth: true }
                        }
                        Loader {
                            active: box.open
                            visible: active
                            Layout.fillWidth: true
                            sourceComponent: AlarmRow { alarm: box.alarm }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                    }
                }
            }
        }
    }
    Item { Layout.fillHeight: true; visible: page.count === 0 }
}
