// Screen & clock: brightness, the three clocks, the mode names, the clutch and the wheel (ScreenTab in main.swift).
// In the glass skins the column keeps to 760 wide, in the middle.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ScrollView {
    id: page
    contentWidth: availableWidth
    readonly property int rev: App.revision
    function get(name) { return (rev, App.get(name)) }

    ColumnLayout {
        width: Look.glassPages ? Math.min(760, page.availableWidth - 8) : page.availableWidth - 8
        x: Look.glassPages ? Math.max(0, (page.availableWidth - width) / 2) : 0
        spacing: 12

        UiCard { BrightnessRow { Layout.fillWidth: true; title: "Screen brightness"; name: "mfd_brightness" } }
        UiDivider {}
        UiCard {
            title: "Clocks"
            Repeater {
                model: 3
                RowLayout {
                    readonly property int number: index + 1
                    spacing: 8
                    UiLabel { text: "Clock " + parent.number; Layout.preferredWidth: 130 }
                    UiMenu {
                        visible: parent.number === 1
                        implicitWidth: 190
                        model: ["GMT", "Simulator local time", Look.computer + " local time", "Fixed time zone"]
                        currentIndex: page.get("clock1_source")
                        onActivated: i => App.set("clock1_source", i)
                        Accessible.name: "Clock 1 shows"
                    }
                    OffsetPicker { visible: parent.number !== 1 || page.get("clock1_source") === 3; name: "clock" + parent.number + "_offset" }
                    UiCheck { text: "12-hour"; checked: page.get("clock" + parent.number + "_12h") !== 0
                              onToggled: App.set("clock" + parent.number + "_12h", checked ? 1 : 0) }
                }
            }
            RowLayout {
                spacing: 8
                UiLabel { text: "Date order"; Layout.preferredWidth: 130 }
                UiMenu {
                    implicitWidth: 190
                    model: ["Day - Month - Year", "Month - Day - Year", "Year - Month - Day"]
                    currentIndex: page.get("date_format")
                    onActivated: i => App.set("date_format", i)
                    Accessible.name: "Date order"
                }
                InfoButton {
                    topic: "the clocks"
                    info: "On the stick, the Start/Stop and Reset buttons under the screen switch between the three clocks. Function switches to the stopwatch. Clock 2 and 3 are always set from GMT, whatever Clock 1 shows. Simulator local time follows X-Plane's clock; while X-Plane is not running, Clock 1 shows the " + Look.computer + "'s local time instead, and GMT the " + Look.computer + "'s GMT."
                }
            }
        }
        UiDivider {}
        UiCard {
            title: "Mode names"
            Repeater {
                model: 3
                RowLayout {
                    spacing: 8
                    UiLabel { text: "Mode " + (index + 1) + " name"; Layout.preferredWidth: 130 }
                    UiLiveField {
                        Layout.preferredWidth: 200
                        placeholderText: "e.g. Takeoff"
                        value: (page.rev, X52.mode_name(index + 1))
                        onCommit: t => { X52.set_mode_name(index + 1, t); App.tick() }
                        Accessible.name: "Mode " + (index + 1) + " name"
                    }
                }
            }
            RowLayout {
                visible: App.advanced
                spacing: 8
                UiLabel { text: "Show the name for"; Layout.preferredWidth: 130 }
                UiStepper {
                    Layout.preferredWidth: 200
                    value: page.get("mode_banner_ms")
                    from: 0; to: 10000; step: 500
                    format: v => v === 0 ? "never" : (v / 1000).toFixed(1) + " s"
                    onChanged: v => App.set("mode_banner_ms", v)
                }
                InfoButton { topic: "mode names"; info: "When the mode dial moves, the stick's screen says the mode's name for this long, then goes back to the page you were on. Saved in the aircraft's profile; 0 turns it off." }
            }
        }
        UiDivider { visible: App.advanced && !Look.glassPages }
        UiCard {
            visible: App.advanced
            title: "Clutch and wheel"
            RowLayout {
                spacing: 6
                UiCheck {
                    Layout.maximumWidth: 640
                    text: "Latched clutch: one press of the clutch (i) turns safe mode on, the next turns it off"
                    checked: page.get("clutch_latched") !== 0
                    onToggled: App.set("clutch_latched", checked ? 1 : 0)
                }
                InfoButton { topic: "safe mode"; info: "Safe mode applies in X-Plane: buttons only show their name on the screen. The clutch and POV lights flash while it is on." }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
            RowLayout {
                spacing: 6
                UiCheck {
                    id: dial
                    Layout.maximumWidth: 640
                    text: "Fast turns of the right wheel jump: heading, altitude, speed and fine tuning change in bigger steps"
                    checked: page.get("dial_accel") !== 0
                    onToggled: App.set("dial_accel", checked ? 1 : 0)
                }
                InfoButton { topic: "fast wheel turns"; info: "A slow turn still steps by one; spinning the wheel repeats each click (HDG 10 degrees, altitude 1000 ft at x 10)." }
            }
            UiStepper {
                visible: page.get("dial_accel") !== 0
                value: page.get("dial_factor")
                from: 2; to: 50
                format: v => "Fast jump: x " + v
                onChanged: v => App.set("dial_factor", v)
            }
        }
    }
}
