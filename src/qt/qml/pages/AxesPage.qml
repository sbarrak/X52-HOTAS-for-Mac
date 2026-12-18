// Axes: who drives the stick, its curves, handling and calibration, the dials, wheel and slider, and every control
// the stick reports (AxesTab in main.swift).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    contentWidth: availableWidth
    readonly property int rev: App.revision
    function get(name) { return (rev, App.get(name)) }
    readonly property bool override: get("axis_override") !== 0

    ColumnLayout {
        width: page.availableWidth - 8
        spacing: 10
        UiCard {
            UiCheck { text: "The plugin drives the stick and twist (overrides X-Plane's own axis settings)"
                      checked: page.override; onToggled: App.set("axis_override", checked ? 1 : 0) }
            HelpLine {
                topic: "the stick override"
                short: page.override ? "Dead zone, expo and invert below apply." : "Off: X-Plane reads the stick itself."
                info: page.override ? "While X-Plane runs, the plugin reads the stick and gives X-Plane the result. The dead zone, curve and inversion below apply."
                                    : "Off: X-Plane reads the stick itself, with its own Joystick settings and null zone. The settings below wait until you switch this on."
            }
            RowLayout {
                spacing: 6
                UiCheck { text: "The plugin drives the throttle (engine power and the cockpit levers)"
                          checked: page.get("throttle_plugin") !== 0; onToggled: App.set("throttle_plugin", checked ? 1 : 0)
                          tip: "Engine power and the cockpit levers follow the X52 lever whatever X-Plane's own axis assignment is. The stick and twist stay X-Plane's." }
                InfoButton { topic: "the throttle"; info: "In a helicopter the lever is the collective and the slider is the throttle (the governor keeps working). The throttle is only taken over once it has moved. While X-Plane's autothrottle is on it drives the power; afterwards the lever takes over when it reaches that power. This works inside X-Plane only: the app itself never moves the controls." }
            }
        }
        UiCard {
            title: "Stick and throttle"
            AxisCurveRow { title: "Stick left/right"; key: "roll"; usage: 0x30 }
            AxisCurveRow { title: "Stick fwd/back"; key: "pitch"; usage: 0x31 }
            AxisCurveRow { title: "Stick twist"; key: "yaw"; usage: 0x35 }
            AxisCurveRow { title: "Throttle"; key: "throttle"; usage: 0x32 }
        }
        UiCard {
            title: "Handling and calibration"
            RowLayout {
                visible: App.advanced
                spacing: 16
                UiLabel { text: "Stick handling"; Layout.preferredWidth: 120 }
                UiStepper { Layout.preferredWidth: 190; value: page.get("stick_smoothing"); from: 0; to: 200; step: 10
                            format: v => "Smoothing " + v + " ms"; onChanged: v => App.set("stick_smoothing", v)
                            tip: "Small, slow stick changes (jitter, hand tremor) are smoothed over about this long. Big or quick moves, such as letting go of the stick, reach X-Plane at once. 0 = off." }
                UiStepper { Layout.preferredWidth: 170; value: page.get("stick_damping"); from: 0; to: 100; step: 10
                            format: v => "Damping " + v + " %"; onChanged: v => App.set("stick_damping", v)
                            tip: "A light pitch and roll damper in place of X-Plane's stability augmentation, which is skipped while the plugin drives the stick. Only near the centre of the stick, never more than a few percent of the travel, off on the ground and with the autopilot on. 0 = off." }
                InfoButton { topic: "stick handling"; info: "With the plugin driving the stick, X-Plane's own curve and stability augmentation are skipped: the curves, smoothing and damping here take their place." }
            }
            CalibrationRow { Layout.fillWidth: true }
        }
        UiCard {
            title: "Dials, wheel and slider"
            HelpLine { visible: App.advanced; topic: "Steady"; short: "Dials and slider"
                       info: "Dials and slider: a change smaller than Steady is ignored, so the value does not flicker. Saved in the aircraft's profile." }
            DialSteadyRow { title: "Lower rotary (i)"; key: "lower"; usage: 0x33 }
            DialSteadyRow { title: "Upper rotary (E)"; key: "upper"; usage: 0x34 }
            RowLayout {
                visible: App.advanced && (page.get("rotary_lower") === 2 || page.get("rotary_upper") === 2)
                spacing: 12
                UiLabel { text: "Zoom strength"; Layout.preferredWidth: 120 }
                UiStepper { Layout.preferredWidth: 260; value: page.get("rotary_zoom_steps"); from: 12; to: 480; step: 12
                            format: v => v + " zoom steps per turn"; onChanged: v => App.set("rotary_zoom_steps", v)
                            tip: "How far one full turn of a dial set to Zoom zooms the view, in steps of X-Plane's own zoom. More is a stronger zoom. You can change it while flying." }
            }
            RowLayout {
                visible: App.advanced
                spacing: 12
                UiLabel { text: "Scroll wheel"; Layout.preferredWidth: 120 }
                UiStepper { Layout.preferredWidth: 260; value: page.get("wheel_zoom_steps"); from: 1; to: 24
                            format: v => v === 1 ? "1 zoom step per notch" : v + " zoom steps per notch"; onChanged: v => App.set("wheel_zoom_steps", v)
                            tip: "How far one notch of the scroll wheel behind the throttle zooms when the wheel is set to Zoom in / Zoom out on the Buttons tab (mode 1 in the ready-made profiles). 1 is one step, as before. Other jobs of the wheel are not changed." }
            }
            HelpLine { topic: "the dial jobs"; short: "Set a dial used here to None in X-Plane's Joystick settings."
                       info: "The lower dial (i) and the E dial can set the speed brake in four steps (Armed, Retracted, Half, Full) or zoom the view. The plugin only acts while you turn the dial, so buttons, the mouse and the auto-spoilers still work. Set the dial to None in X-Plane's Joystick settings if X-Plane uses it too." }
            HelpLine { visible: App.advanced; topic: "smooth dial jobs"; short: "Smooth jobs"
                       info: "Smooth jobs (prop, mixture, trims, cowl flaps, carb heat, throttle) cover the game's range for this aircraft (From/To narrow it). The plugin waits until you turn the dial to X-Plane's own value, so nothing jumps." }
            DialSteadyRow { visible: App.advanced; title: "Slider"; key: "slider"; usage: 0x36 }
            RowLayout {
                spacing: 16
                UiCheck { text: "Slider sets the flaps"; checked: page.get("slider_flaps") !== 0; onToggled: App.set("slider_flaps", checked ? 1 : 0) }
                UiCheck { text: "Invert flaps"; enabled: page.get("slider_flaps") !== 0; checked: page.get("slider_invert") !== 0
                          onToggled: App.set("slider_invert", checked ? 1 : 0) }
            }
            HelpLine { topic: "the flap slider"; short: "Set the slider to None in X-Plane if X-Plane also uses it."
                       info: "In X-Plane the slider moves the flap lever to the aircraft's own stops. With Invert flaps off (as in the ready-made profiles), pushed away from you deploys the flaps and towards you retracts them; Invert flaps reverses that. This works whether the axes above are on or off. Flap buttons still work in between. Set the slider to None in X-Plane's Joystick settings if X-Plane uses it for something else." }
        }
        UiDivider { visible: App.advanced }
        UiCard {
            id: controls
            visible: App.advanced
            readonly property var moving: App.axes.find(a => a.moving)
            UiLabel { color: Look.orange
                      text: controls.moving ? "Moving now: " + controls.moving.name + "   " + controls.moving.text : "Moving now: move a control to see which one it is" }
            UiLabel { text: "Every control the stick reports"; color: Look.secondary }
            Repeater {
                model: App.axes
                RowLayout {
                    spacing: 12
                    UiLabel { text: modelData.name; Layout.preferredWidth: 150; elide: Text.ElideRight; color: modelData.moving ? Look.green : Look.text }
                    UiLevelBar { Layout.preferredWidth: 200; value: modelData.percent / 100 }
                    UiLabel { text: modelData.text; Layout.preferredWidth: 150; elide: Text.ElideRight }
                    UiLabel { visible: modelData.usage !== 9999; text: "raw " + modelData.raw; color: Look.secondary }
                }
            }
            UiLabel { visible: App.axes.length === 0; text: "The stick is not reporting anything yet."; color: Look.secondary }
        }
    }
}
