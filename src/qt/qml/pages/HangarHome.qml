// Hangar's Home page (hangarhome.swift), a workbench beside the stage: the button last pressed on the stick and what
// it does in each mode (the stage's picture marks it); the stick and levers for the other analog controls; the mode's
// lights; an annunciator panel for the alarms; and a strip with the time, Test and Calibrate. The profile, the
// plugin's switch and the stick's status are in the top bar, and the stick's screen is on the stage.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Flickable {
    id: home
    readonly property real gap: 10
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    // The axes and lights take what the other panels leave, within what reads well.
    readonly property real middle: Math.max(188, Math.min(240, Math.floor(height - 122 - 128 - 46 - 3 * gap)))
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}

    ColumnLayout {
        id: column
        width: Math.min(940, home.width)
        x: (home.width - width) / 2
        spacing: home.gap

        // ---- The pressed button
        Card {
            id: pressedCard
            readonly property bool pressed: App.connected && App.pressed > 0
            readonly property int button: pressed ? App.pressed : App.btn
            readonly property bool reserved: X52.button_reserved(button) !== 0
            Layout.fillWidth: true
            implicitHeight: Math.max(122, pressedColumn.implicitHeight + 20)
            ColumnLayout {
                id: pressedColumn
                x: 12; y: 10
                width: parent.width - 24
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9
                    Text { text: X52.button_name(pressedCard.button); color: Look.text; font.pixelSize: 20; font.weight: Font.Bold
                           elide: Text.ElideRight; Layout.maximumWidth: implicitWidth; Layout.fillWidth: true }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: "Button " + pressedCard.button + " · " + (pressedCard.pressed ? "last pressed" : "press one on the stick")
                              + (App.shift ? " · with the pinkie" : "")
                        color: Look.secondary; font.pixelSize: Look.callout
                    }
                    UiButton {
                        text: "Program it"
                        enabled: !pressedCard.reserved
                        tip: pressedCard.reserved ? "This control cannot be programmed" : "Open Buttons at this one"
                        onClicked: {
                            const b = pressedCard.button, wanted = App.mode + (App.shift ? 3 : 0)
                            App.btn = b
                            const layer = X52.bind_layer(b, wanted)
                            App.btnLayer = layer >= 0 ? layer : wanted
                            App.open(6)
                        }
                    }
                }
                Text {
                    visible: pressedCard.reserved
                    Layout.fillWidth: true
                    Layout.minimumHeight: 66
                    wrapMode: Text.Wrap
                    text: "The mode dial, the pinkie as shift and the clutch as safe mode carry no actions."
                    color: Look.secondary; font.pixelSize: Look.callout
                }
                RowLayout {
                    visible: !pressedCard.reserved
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: 3
                        Rectangle {
                            id: modeBox
                            readonly property int m: index + 1
                            readonly property bool here: m === App.mode
                            readonly property int b: pressedCard.button
                            // With the pinkie held, a mode without a pinkie shift still does its plain action.
                            readonly property bool shifted: (App.revision, App.shift && X52.button_count(m, 1) >= 0)
                            readonly property int found: (App.revision, X52.bind_layer(b, shifted ? m + 3 : m))
                            readonly property int stored: Math.max(0, found)
                            readonly property var steps: (App.revision, [0, 1, 2].map(h => found < 0 ? 0 : X52.step_count(b, stored, h)))
                            readonly property string label: found < 0 ? "" : (App.revision, X52.bind_label(b, stored, 0))
                            readonly property string main: found < 0 ? "No action"
                                : steps[0] > 0 || label !== "" ? (App.revision, X52.bind_summary(b, stored)) : "Nothing when pressed"
                            readonly property string held: steps[1] > 0 ? (App.revision, X52.bind_label(b, stored, 1)) : ""
                            readonly property var more: {
                                const a = []
                                if (steps[1] > 0) a.push("Hold: " + (held === "" ? "an action" : held))
                                if (steps[2] > 0) a.push("Has a release action")
                                if (found === 0) a.push("From Any mode")
                                return a
                            }
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: Math.max(66, modeText.implicitHeight + 14)
                            Layout.fillHeight: true
                            radius: 9
                            color: here ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.12) : "transparent"
                            border.color: here ? Look.accent : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.14)
                            ColumnLayout {
                                id: modeText
                                x: 9; y: 7
                                width: parent.width - 18
                                spacing: 2
                                Text { text: "Mode " + modeBox.m; color: modeBox.here ? Look.accent : Look.secondary
                                       font.pixelSize: Look.small; font.weight: Font.DemiBold }
                                Text { Layout.fillWidth: true; text: modeBox.main; wrapMode: Text.Wrap; maximumLineCount: 2
                                       elide: Text.ElideRight; color: modeBox.found < 0 ? Look.secondary : Look.text
                                       font.pixelSize: Look.callout; font.weight: Font.DemiBold }
                                Repeater {
                                    model: modeBox.more
                                    Text { Layout.fillWidth: true; text: modelData; elide: Text.ElideRight; color: Look.secondary
                                           font.pixelSize: Look.small }
                                }
                            }
                            HoverHandler { id: modeHover }
                            ToolTip.visible: modeHover.hovered
                            ToolTip.delay: 800
                            ToolTip.text: [main].concat(more).join("\n")
                            Accessible.role: Accessible.StaticText
                            Accessible.name: "Mode " + m + (here ? ", the stick's mode" : "") + ": " + [main].concat(more).join(", ")
                        }
                    }
                }
            }
        }

        // ---- Axes and lights
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: home.middle
            spacing: home.gap
            Panel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                title: "Axes"; page: 7
                note: App.connected ? "" : "No stick"
                RowLayout {
                    anchors.fill: parent
                    spacing: 14
                    StickPad {
                        Layout.preferredWidth: Math.min(160, parent.height)
                        Layout.fillHeight: true
                        x0: App.connected ? (App.revision, App.axisPercent(0x30)) : -1
                        y0: App.connected ? (App.revision, App.axisPercent(0x31)) : -1
                        colour: Look.accent
                    }
                    Repeater {
                        model: [["Throttle", 0x32], ["Twist", 0x35], ["Rotary 1", 0x33], ["Rotary 2", 0x34], ["Slider", 0x36]]
                        Lever {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            name: modelData[0]
                            value: App.connected ? (App.revision, App.axisPercent(modelData[1])) : -1
                        }
                    }
                }
            }
            Panel {
                Layout.preferredWidth: 246
                Layout.fillHeight: true
                title: "Lights / M" + home.mode + (App.shift ? " + Pinkie" : "")
                page: 0
                Grid {
                    id: lamps
                    readonly property var spots: [[0, "Fire"], [1, "A"], [2, "B"], [8, "POV"], [5, "T1/T2"], [6, "T3/T4"],
                                                  [7, "T5/T6"], [3, "D"], [4, "E"], [9, "Clutch"], [10, "Lever"]]
                    anchors.fill: parent
                    columns: 4
                    columnSpacing: 3
                    Repeater {
                        model: lamps.spots
                        HomeLamp { width: (lamps.width - 9) / 4; height: lamps.height / 3; led: modelData[0]; name: modelData[1] }
                    }
                }
            }
        }

        // ---- Alarms: a caption per alarm, four across, as on a cockpit's annunciator panel
        Panel {
            id: alarms
            readonly property int count: (App.revision, X52.alarm_count())
            readonly property int on: { let n = 0; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) ++n; return n }
            readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
            Layout.fillWidth: true
            implicitHeight: Math.max(128, (count === 0 ? 32 : Math.ceil(count / 4) * 38 - 6) + 50)
            title: "Alarms"; page: 2
            note: on > 0 ? on + " active" : unknown ? "Waiting for X-Plane" : ""
            Text { visible: alarms.count === 0; text: "No alarms yet"; color: Look.secondary; font.pixelSize: Look.callout
                   height: 32; verticalAlignment: Text.AlignVCenter }
            Grid {
                id: captions
                visible: alarms.count > 0
                width: parent.width
                columns: 4
                spacing: 6
                Repeater {
                    model: alarms.count
                    Caption { width: (captions.width - 18) / 4; index: modelData }
                }
            }
        }

        // ---- The strip: the time, Test and Calibrate
        Card {
            Layout.fillWidth: true
            implicitHeight: 46
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12
                spacing: 12
                AbstractButton {
                    id: clockButton
                    property date now: new Date()
                    Timer { interval: 1000; running: true; repeat: true; onTriggered: clockButton.now = new Date() }
                    padding: 0
                    focusPolicy: Qt.StrongFocus
                    onClicked: App.open(3)
                    ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Open Screen & clock"
                    contentItem: Text {
                        text: App.gmt(clockButton.now, "HH:mm") + " GMT · screen "
                              + Math.floor((App.revision, Math.max(0, Math.min(127, X52.get("mfd_brightness")))) * 100 / 127) + " %"
                        color: Look.text; font.pixelSize: Look.callout; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                    }
                    background: Rectangle { color: "transparent"; radius: 4; border.color: Look.accent; border.width: clockButton.visualFocus ? 2 : 0 }
                }
                Item { Layout.fillWidth: true }
                UiButton {
                    Layout.maximumWidth: 230
                    text: "Test · held " + (!App.connected || App.held === "" ? "nothing" : App.held)
                    tip: !App.connected || App.moved === "" ? "Open Test" : "Last moved: " + App.moved
                    onClicked: App.open(4)
                }
                UiButton {
                    text: "Calibrate stick..."
                    tip: (App.revision, X52.calibration().split("\n")[0] || "Not calibrated")
                    onClicked: App.ui.openCalibration()
                }
            }
        }
    }

    // ---- Parts
    component Card: Item {
        default property alias content: inside.data
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: Look.card
            border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.07)
        }
        Item { id: inside; anchors.fill: parent }
    }
    // A panel with a title that opens its page, and a note on the right.
    component Panel: Card {
        id: panel
        property string title
        property int page
        property string note: ""
        default property alias body: slot.data
        AbstractButton {
            id: opener
            x: 12; y: 10
            padding: 0
            focusPolicy: Qt.StrongFocus
            onClicked: App.open(panel.page)
            Accessible.name: "Open " + panel.title
            ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Open " + App.pageTitle(panel.page)
            contentItem: Row {
                spacing: 5
                Text { text: panel.title; color: Look.text; font.pixelSize: 14; font.weight: Font.DemiBold }
                Icon { name: "chevron"; size: 8; colour: Look.accent; anchors.verticalCenter: parent.verticalCenter }
            }
            background: Rectangle { color: "transparent"; radius: 4; border.color: Look.accent; border.width: opener.visualFocus ? 2 : 0 }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.left: opener.right; anchors.leftMargin: 4
            anchors.verticalCenter: opener.verticalCenter
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: panel.note
            color: Look.secondary; font.pixelSize: Look.callout
        }
        Item {
            id: slot
            x: 12; y: opener.y + opener.height + 8
            width: parent.width - 24
            height: parent.height - y - 10
        }
    }
    // An analog control as a lever in its slot: the handle's height is how far it is.
    component Lever: ColumnLayout {
        id: lever
        property string name
        property real value: -1   // 0..1; negative without a stick
        spacing: 4
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Rectangle { width: 8; height: parent.height; radius: 4; anchors.horizontalCenter: parent.horizontalCenter
                        color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12) }
            Rectangle {
                visible: lever.value >= 0
                width: 24; height: 9; radius: 3
                anchors.horizontalCenter: parent.horizontalCenter
                y: (parent.height - 9) * (1 - Math.max(0, Math.min(1, lever.value)))
                color: Look.accent
            }
        }
        Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: parent.width; text: lever.name; color: Look.secondary
               font.pixelSize: Look.small; elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
        Text { Layout.alignment: Qt.AlignHCenter; text: lever.value < 0 ? "–" : Math.round(lever.value * 100); color: Look.text
               font.pixelSize: Look.callout; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        Accessible.role: Accessible.StaticText
        Accessible.name: name
        Accessible.description: value < 0 ? "no stick" : Math.round(value * 100) + " percent"
    }
    // One alarm's caption: dark until it is on, then lit in its colour and pulsing. A click tries it on the stick.
    component Caption: AbstractButton {
        id: caption
        property int index
        readonly property bool on: index < App.alarmStates.length && App.alarmStates[index] === 1
        readonly property int level: Math.max(1, Math.min(3, X52.alarm_color(index)))
        readonly property color colour: Look.swatch[level]
        readonly property bool canTry: !App.pluginActive && App.connected
        height: 32
        padding: 0
        focusPolicy: Qt.StrongFocus
        onClicked: { if (canTry) { X52.alarm_try(index); App.tick() } else App.open(2) }
        Accessible.name: X52.alarm_name(index)
        Accessible.description: on ? "Active" : "Not active"
        ToolTip.visible: hovered; ToolTip.delay: 800
        ToolTip.text: canTry ? "Try " + X52.alarm_name(index) + " on the stick" : "Open Alarms"
        background: Rectangle {
            radius: 5
            color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.05)
            border.width: caption.visualFocus ? 2.5 : 1.5
            border.color: caption.visualFocus ? Look.accent : caption.on ? caption.colour : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.14)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1.5
                radius: 4
                visible: caption.on
                color: caption.colour
                SequentialAnimation on opacity {
                    running: caption.on && !Host.reduceMotion()
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 0.6; duration: 500; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 0.6; to: 1; duration: 500; easing.type: Easing.InOutSine }
                }
            }
        }
        contentItem: Item {
            Row {
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width - 12)
                spacing: 6
                Rectangle { visible: !caption.on; width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                            color: Qt.rgba(caption.colour.r, caption.colour.g, caption.colour.b, 0.5) }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, caption.width - 12 - (caption.on ? 0 : 13))
                    text: X52.alarm_name(caption.index)
                    elide: Text.ElideRight
                    color: caption.on ? (caption.level === 3 ? "white" : "black") : Look.secondary
                    font.pixelSize: Look.callout
                    font.weight: caption.on ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
