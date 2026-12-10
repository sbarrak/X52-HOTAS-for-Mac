// A guided calibration, one step at a time: the stick to its four edges, the twist both ways, let go, save
// (CalibrationWizard in main.swift). Nothing changes until Save; the plugin picks the saved calibration up within a
// second. Closing the window half way cancels.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Window {
    id: win
    width: 600; height: 700
    minimumWidth: 560; minimumHeight: 640
    title: "X52 Pro " + Host.version + ": Calibrate stick"
    color: Look.ground
    readonly property var steps: ["Start", "Stick", "Twist", "Let go", "Save"]
    readonly property var x1: App.calLive[0x30] || null
    readonly property var y1: App.calLive[0x31] || null
    readonly property var z1: App.calLive[0x35] || null
    readonly property real enough: 0.5   // the least the calibration accepts (a quarter of the whole range)

    function open() {
        App.calStep = 0; App.calTwistSkipped = false; App.calProblem = ""
        App.calibrationOpen = true
        App.tick(); App.sightChanged()
        show(); raise(); requestActivate()
    }
    function cancel() { if (X52.calibrating() !== 0) X52.calibrate(0); App.tick(); close() }
    function save() {
        X52.calibrate(2)
        App.tick()
        if (X52.calibrating() === 0) { App.calProblem = ""; App.calStep = 5 }
        else App.calProblem = App.calibration.length > 0 ? App.calibration[0] : "The calibration could not be saved."
    }
    onClosing: {
        if (X52.calibrating() !== 0) X52.calibrate(0)   // closed half way: nothing changes
        App.calibrationOpen = false
        App.tick()
    }

    component Values: RowLayout {
        property string title
        property var a: null
        spacing: 14
        UiLabel { text: parent.title; Layout.preferredWidth: 110 }
        UiLabel { visible: parent.a !== null; text: parent.a ? "now " + parent.a.value : ""; Layout.preferredWidth: 80; font.features: { "tnum": 1 } }
        UiLabel { visible: parent.a !== null; text: parent.a ? "reached " + parent.a.lo + " .. " + parent.a.hi : ""; Layout.preferredWidth: 160; font.features: { "tnum": 1 } }
        UiLabel { visible: parent.a !== null; text: parent.a ? "of " + parent.a.min + " .. " + parent.a.max : ""; color: Look.secondary; font.features: { "tnum": 1 } }
        UiLabel { visible: parent.a === null; text: "not reported yet: move it"; color: Look.secondary }
    }
    component Footer: RowLayout {
        property string hint
        property bool ready
        signal next()
        property alias button: nextButton
        Layout.fillWidth: true
        UiLabel { text: parent.hint; color: parent.ready ? Look.secondary : Look.orange }
        Item { Layout.fillWidth: true }
        UiButton { text: "Cancel"; onClicked: win.cancel() }
        UiButton { id: nextButton; text: "Next"; prominent: true; enabled: parent.ready; onClicked: parent.next() }
    }
    component Title: Text { color: Look.text; font.pixelSize: 17; font.weight: Font.Medium }
    component Words: UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap }

    // Return presses the step's main button, as the Mac's default button.
    Shortcut {
        sequences: ["Return", "Enter"]
        onActivated: {
            const main = [startButton, foot1.button, foot2.button, foot3.button, saveButton, closeButton][Math.min(App.calStep, 5)]
            if (main.enabled) main.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 16
        Row {
            spacing: 8
            Repeater {
                model: win.steps
                Rectangle {
                    readonly property bool on: index === Math.min(App.calStep, 4)
                    width: label.implicitWidth + 20; height: label.implicitHeight + 8; radius: height / 2
                    color: on ? Look.accent : Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.15)
                    Text { id: label; anchors.centerIn: parent; text: (index + 1) + "  " + modelData; font.pixelSize: Look.body
                           color: parent.on ? Look.onAccent : index < App.calStep ? Look.text : Look.secondary }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }

        // 0: start
        ColumnLayout {
            visible: App.calStep === 0
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            Title { text: "Calibrate the stick" }
            Words { text: "Every X52 rests a little differently and reaches its edges at slightly different values. Calibrating measures your stick, so its resting point is exactly the centre and its edges give full travel. It takes about half a minute." }
            Words { color: Look.secondary; text: "Do it with the aircraft on the ground or paused: the stick still flies the aircraft meanwhile. Nothing changes until you press Save at the end." }
            UiLabel { text: "Now: " + (App.calibration.length > 0 ? App.calibration[0] : ""); color: Look.secondary }
            Repeater { model: App.calibration.slice(1); UiLabel { text: modelData; color: Look.secondary; font.features: { "tnum": 1 } } }
            UiLabel { visible: !App.connected; text: "The stick is not connected."; color: Look.orange }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                UiButton { text: "Cancel"; onClicked: win.cancel() }
                UiButton { id: startButton; text: "Start"; prominent: true; enabled: App.connected
                           onClicked: { X52.calibrate(1); App.tick(); App.calProblem = ""; App.calStep = 1 } }
            }
        }
        // 1: the stick
        ColumnLayout {
            visible: App.calStep === 1
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            readonly property var reach: [stick.lowReach(win.x1), stick.highReach(win.x1), stick.lowReach(win.y1), stick.highReach(win.y1)]
            Title { text: "Step 1: the stick" }
            Words { text: "Push the stick all the way forward, back, left and right, one edge at a time. Each bar grows as you go; push until all four dots turn green." }
            CalTarget { id: stick; Layout.alignment: Qt.AlignHCenter; x1: win.x1; y1: win.y1 }
            Values { title: "Left/right"; a: win.x1 }
            Values { title: "Fwd/back"; a: win.y1 }
            Item { Layout.fillHeight: true }
            Footer { id: foot1; ready: parent.reach.every(r => r >= win.enough)
                     hint: parent.reach.every(r => r >= stick.done) ? "All four edges reached." : "Keep going until every dot is green."
                     onNext: App.calStep = 2 }
        }
        // 2: the twist
        ColumnLayout {
            visible: App.calStep === 2
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            readonly property var reach: [ring.lowReach(win.z1), ring.highReach(win.z1)]
            Title { text: "Step 2: the twist" }
            Words { text: "Hold the stick in the middle and turn it all the way left, then all the way right, until both dots turn green. If you do not use the twist, skip this step: it keeps its full range." }
            CalTarget { id: ring; Layout.alignment: Qt.AlignHCenter; twist: true; x1: win.z1 }
            Values { title: "Twist"; a: win.z1 }
            UiButton { text: "Skip the twist"; onClicked: { App.calTwistSkipped = true; App.calStep = 3 } }
            Item { Layout.fillHeight: true }
            Footer { id: foot2; ready: parent.reach.every(r => r >= win.enough)
                     hint: parent.reach.every(r => r >= ring.done) ? "Both ends reached." : "Keep turning until both dots are green."
                     onNext: { App.calTwistSkipped = false; App.calStep = 3 } }
        }
        // 3: let go
        ColumnLayout {
            visible: App.calStep === 3
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            readonly property bool resting: Math.abs(win.x1 ? rest.pos(win.x1) : 1) <= 0.3 && Math.abs(win.y1 ? rest.pos(win.y1) : 1) <= 0.3
                                            && (App.calTwistSkipped || Math.abs(rest.pos(win.z1)) <= 0.3)
            Title { text: "Step 3: let go" }
            Words { text: "Let go of the stick and the twist so they spring back to where they rest. That resting point becomes the exact centre. The circle turns green when the stick is resting in the middle." }
            CalTarget { id: rest; Layout.alignment: Qt.AlignHCenter; centreZone: true; x1: win.x1; y1: win.y1 }
            Values { title: "Left/right"; a: win.x1 }
            Values { title: "Fwd/back"; a: win.y1 }
            Values { visible: !App.calTwistSkipped; title: "Twist"; a: win.z1 }
            Item { Layout.fillHeight: true }
            Footer { id: foot3; ready: parent.resting; hint: parent.resting ? "Resting in the middle." : "Let go of the stick."; onNext: App.calStep = 4 }
        }
        // 4: save
        ColumnLayout {
            visible: App.calStep === 4
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            Title { text: "Step 4: save" }
            Words { text: "This is what was measured (raw values from the stick). Save it and the plugin uses it from now on, within a second, also while X-Plane is running." }
            GridLayout {
                columns: 4
                columnSpacing: 24
                rowSpacing: 8
                Repeater {
                    model: ["Axis", "Min", "Centre", "Max"]
                    UiLabel { text: modelData; font.weight: Font.Bold }
                }
                Repeater {
                    model: [["Left/right", win.x1], ["Fwd/back", win.y1]].concat(App.calTwistSkipped ? [] : [["Twist", win.z1]])
                    delegate: Repeater {
                        readonly property var a: modelData[1]
                        model: [modelData[0], a ? Math.min(a.lo, a.value) : "-", a ? a.value : "-", a ? Math.max(a.hi, a.value) : "-"]
                        UiLabel { text: String(modelData); font.features: { "tnum": 1 } }
                    }
                }
                UiLabel { visible: App.calTwistSkipped; text: "Twist" }
                UiLabel { visible: App.calTwistSkipped; text: "full range"; color: Look.secondary; Layout.columnSpan: 3 }
            }
            Words { visible: App.calProblem !== ""; text: App.calProblem; color: Look.orange }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                UiButton { text: "Back"; onClicked: { App.calProblem = ""; App.calStep = 3 } }
                Item { Layout.fillWidth: true }
                UiButton { text: "Cancel"; onClicked: win.cancel() }
                UiButton { id: saveButton; text: "Save calibration"; prominent: true; onClicked: win.save() }
            }
        }
        // 5: saved
        ColumnLayout {
            visible: App.calStep >= 5
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 12
            Title { text: "Calibration saved" }
            Words { text: "The plugin uses it from now on. Your profiles (curves, smoothing, damping) are unchanged." }
            Repeater { model: App.calibration.slice(1); UiLabel { text: modelData; font.features: { "tnum": 1 } } }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                UiButton { id: closeButton; text: "Close"; prominent: true; onClicked: win.close() }
            }
        }
    }
}
