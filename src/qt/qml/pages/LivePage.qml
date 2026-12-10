// Live lights: colours that follow the simulator instead of the mode dial (LiveTab in main.swift).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: page
    readonly property int rev: App.revision
    readonly property int count: (rev, X52.rule_count())
    spacing: 10
    HelpLine {
        topic: "live lights"
        short: "Live lights follow the simulator."
        info: "Live lights follow the simulator instead of the mode dial. Open a rule to set what it watches and the colours it shows. A rule overrides the plain colours from the Lights tab, and alarms (Alarms tab) override rules. A light can have up to 3 levels: open a rule and press Add level, and the first level whose test is true decides the colour. The last level also says what to show when none is true.\n\nThe plugin reads the dataref inside X-Plane. Without the plugin this app asks X-Plane over the network (X-Plane Settings > Network > accept incoming connections, port 49000)."
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiButton {
            text: "Add rule"
            onClicked: {
                const i = X52.rule_add()
                if (i >= 0) { App.liveOpen = App.liveOpen.concat([i]); App.liveNotice = "" }
                else App.liveNotice = "Every light already has a rule. Open a rule and press Add level to give a light more levels, or remove a rule."
                App.tick()
            }
        }
        UiButton {
            text: "Remove selected"
            enabled: App.liveChecked.length > 0
            onClicked: App.ui.confirm("Remove " + App.plural(App.liveChecked.length, "live light rule") + "?",
                                      "The lights go back to their colours on the Lights tab.", "Remove", () => {
                const gone = App.liveChecked.slice().sort((a, b) => b - a)
                for (const i of gone) X52.rule_remove(i)
                App.liveChecked = []; App.liveOpen = []
                App.tick()
            })
        }
        UiButton {
            implicitWidth: 96
            enabled: page.count > 0
            text: App.liveChecked.length === page.count && page.count > 0 ? "Select none" : "Select all"
            onClicked: App.liveChecked = App.liveChecked.length === page.count ? [] : Array.from({ length: page.count }, (_, i) => i)
        }
        Item { Layout.fillWidth: true }
        UiLabel { text: page.count === 1 ? "1 rule" : page.count + " rules"; color: Look.secondary }
    }
    UiNote { visible: App.liveNotice !== ""; Layout.fillWidth: true; text: App.liveNotice; color: Look.orange }
    UiDivider {}
    UiLabel { visible: page.count === 0; text: "No live lights yet. Press Add rule."; color: Look.secondary }
    UiCard {
        visible: page.count > 0
        Layout.fillHeight: true
        fill: true
        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            implicitHeight: rules.implicitHeight
            contentWidth: availableWidth
            ColumnLayout {
                id: rules
                width: scroll.availableWidth
                spacing: 0
                Repeater {
                    model: page.count
                    ColumnLayout {
                        id: ruleBox
                        readonly property int rule: index
                        readonly property bool open: Rules.has(App.liveOpen, index)
                        Layout.fillWidth: true
                        spacing: 0
                        RuleHeader {
                            Layout.fillWidth: true
                            Layout.topMargin: 6; Layout.bottomMargin: 6
                            name: X52.led_title(X52.rule_led(ruleBox.rule))
                            checked: Rules.has(App.liveChecked, ruleBox.rule)
                            open: ruleBox.open
                            onToggleChecked: App.liveChecked = Rules.toggled(App.liveChecked, ruleBox.rule)
                            onToggleOpen: App.liveOpen = Rules.toggled(App.liveOpen, ruleBox.rule)
                            UiLabel { text: (page.rev, X52.led_title(X52.rule_led(ruleBox.rule))); Layout.preferredWidth: 110; elide: Text.ElideRight }
                            UiLabel { text: (page.rev, App.slowTick, Rules.summary(0, ruleBox.rule)); color: Look.secondary; elide: Text.ElideMiddle; Layout.fillWidth: true }
                        }
                        Loader {
                            active: ruleBox.open
                            visible: active
                            Layout.fillWidth: true
                            sourceComponent: LiveRow { rule: ruleBox.rule }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                    }
                }
            }
        }
    }
    Item { Layout.fillHeight: true; visible: page.count === 0 }
}
