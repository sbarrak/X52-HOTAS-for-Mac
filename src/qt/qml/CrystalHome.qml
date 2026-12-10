// Crystal's Home page: the controls and their states, on six quiet glass cards in three centred columns. Axes over
// Test; Buttons over Screen & clock; Lights over Alarms. Colour is kept for live values and states. A card's title
// opens its page. (The same page as src/app/crystalhome.swift.)
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: home
    signal openPage(int page)

    readonly property real gap: 12
    // Both rows share the height there is, within what reads well; a larger window gets wider margins.
    readonly property real rowHeight: Math.max(214, Math.min(275, Math.floor((height - gap) / 2)))
    readonly property int mode: Math.max(1, Math.min(3, stick.mode))
    readonly property int pressedNow: stick.connected ? stick.pressed : 0

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(height, grid.height)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Grid {
            id: grid
            columns: 3
            spacing: home.gap
            width: Math.min(980, home.width - 2 * 16)
            anchors.centerIn: parent
            readonly property real cell: (width - 2 * spacing) / 3

            // ---- Axes
            ControlCard {
                width: grid.cell; height: home.rowHeight
                title: "Axes"; icon: "axes"
                note: stick.connected ? "" : "No stick"
                onOpenPage: home.openPage(7)
                Column {
                    anchors.fill: parent
                    spacing: 8
                    StickPad {
                        width: parent.width
                        height: parent.height - bars.height - 8
                        x0: stick.revision >= 0 ? stick.axisPercent(0x30) : -1
                        y0: stick.revision >= 0 ? stick.axisPercent(0x31) : -1
                    }
                    Column {
                        id: bars
                        width: parent.width
                        spacing: 5
                        Repeater {
                            model: [["Twist", 0x35], ["Throttle", 0x32], ["Rotary 1", 0x33], ["Rotary 2", 0x34], ["Slider", 0x36]]
                            AxisBar {
                                width: bars.width
                                name: modelData[0]
                                value: stick.revision >= 0 ? stick.axisPercent(modelData[1]) : -1
                            }
                        }
                    }
                }
            }

            // ---- Buttons
            ControlCard {
                width: grid.cell; height: home.rowHeight
                title: "Buttons"; icon: "buttons"; note: "programmed"
                onOpenPage: home.openPage(6)
                Column {
                    anchors.fill: parent
                    spacing: 3
                    ButtonRow { width: parent.width; height: 18; name: ""; values: ["Standard", "Pinkie"]; heading: true }
                    Repeater {
                        model: 3
                        ButtonRow {
                            readonly property int m: index + 1
                            readonly property var counts: stick.revision >= 0 ? [stick.buttonCount(m, 0), stick.buttonCount(m, 1)] : [0, 0]
                            width: parent.width
                            height: (parent.height - 18 - 3 * 3) / 3
                            name: "M" + m
                            values: counts.map(n => n < 0 ? "–" : String(n))
                            here: m === home.mode
                        }
                    }
                }
            }

            // ---- Lights
            ControlCard {
                width: grid.cell; height: home.rowHeight
                title: "Lights / M" + home.mode + (stick.shift ? " + Pinkie" : "")
                icon: "lights"
                note: home.pressedNow > 0 ? (toggleName(home.pressedNow) || stick.buttonName(home.pressedNow)) + " pressed"
                                          : "Press a button"
                onOpenPage: home.openPage(0)
                Column {
                    anchors.fill: parent
                    Repeater {
                        model: [
                            ["Stick", [[0, "Fire"], [1, "A"], [2, "B"], [8, "POV"]]],
                            ["Base toggles", [[5, "T1/T2"], [6, "T3/T4"], [7, "T5/T6"]]],
                            ["Throttle", [[3, "D"], [4, "E"], [9, "Clutch"], [10, "Lever"]]],
                        ]
                        Column {
                            id: group
                            readonly property var spots: modelData[1]
                            width: parent.width
                            height: parent.height / 3
                            spacing: 3
                            Rectangle { width: parent.width; height: 1; color: Look.hairline }
                            Text { text: modelData[0]; color: Look.secondary; font.pixelSize: 11 }
                            Row {
                                width: parent.width
                                spacing: 3
                                Repeater {
                                    model: 4   // four equal places in every row, so the lamps stand in columns
                                    Item {
                                        width: (parent.width - 9) / 4
                                        height: 38
                                        Lamp {
                                            anchors.fill: parent
                                            visible: index < group.spots.length
                                            led: index < group.spots.length ? group.spots[index][0] : 0
                                            name: index < group.spots.length ? group.spots[index][1] : ""
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Test
            ControlCard {
                id: testCard
                width: grid.cell; height: home.rowHeight
                readonly property bool blocked: stick.pluginActive || !stick.connected
                title: "Test"; icon: "test"
                note: stick.pluginActive ? "X-Plane drives" : stick.connected ? "" : "No stick"
                onOpenPage: home.openPage(4)
                Column {
                    id: test
                    anchors.fill: parent
                    spacing: 6
                    Repeater {
                        id: lines
                        model: 3
                        TextField {
                            width: test.width
                            height: 23
                            placeholderText: "Line " + (index + 1)
                            maximumLength: 16
                            font.family: Look.mono
                            font.pixelSize: 12
                            color: Look.text
                            placeholderTextColor: Look.secondary
                            leftPadding: 7
                            topPadding: 2; bottomPadding: 2
                            background: Rectangle {
                                radius: 5
                                color: Look.dark ? Qt.rgba(1, 1, 1, 0.06) : "white"
                                border.color: parent.activeFocus ? Look.blue : Look.faint
                                border.width: parent.activeFocus ? 2 : 1
                            }
                            Accessible.name: "Screen line " + (index + 1)
                        }
                    }
                    Row {
                        spacing: 7
                        SmallButton {
                            text: "Show on stick"
                            enabled: !testCard.blocked
                            onClicked: stick.showText(lines.itemAt(0).text, lines.itemAt(1).text, lines.itemAt(2).text)
                        }
                        SmallButton {
                            text: "Back to normal"
                            enabled: !testCard.blocked
                            onClicked: stick.clearText()
                        }
                    }
                    Item { width: 1; height: Math.max(0, test.height - 3 * 29 - 22 - 6 - 18) }
                    Text {
                        width: test.width
                        text: !stick.connected || stick.moved === "" ? "Nothing moved yet" : "Last moved: " + stick.moved
                        color: Look.secondary
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                    }
                }
            }

            // ---- Screen & clock
            ControlCard {
                width: grid.cell; height: home.rowHeight
                readonly property int brightness: Math.max(0, Math.min(127, stick.revision >= 0 ? stick.setting("mfd_brightness") : 0))
                title: "Screen & clock"; icon: "clock"
                note: Math.floor(brightness * 100 / 127) + " %"
                onOpenPage: home.openPage(3)
                Item {
                    anchors.fill: parent
                    Rectangle {
                        id: lcd
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.max(0, (parent.height - clock.height - height) / 2 - 4)
                        width: screenText.implicitWidth + 26
                        height: screenText.implicitHeight + 18
                        radius: 9
                        color: Look.lcd
                        Text {
                            id: screenText
                            anchors.centerIn: parent
                            // Padded to the screen's 16 characters, so the glass keeps its width whatever it says.
                            text: [0, 1, 2].map(i => (stick.screen[i] || "").padEnd(16, " ")).join("\n")
                            color: Look.lcdText
                            font.family: Look.mono
                            font.pixelSize: 15
                            font.weight: Font.Medium
                            lineHeight: 1.12
                        }
                        Accessible.name: "On the stick's screen: " + stick.screen.join(", ")
                    }
                    Column {
                        id: clock
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        property date now: new Date()
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: gmt(clock.now, "HH:mm")
                            color: Look.text
                            font.pixelSize: 28
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "GMT · " + gmt(clock.now, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][Math.max(0, Math.min(2, stick.revision >= 0 ? stick.setting("date_format") : 0))])
                            color: Look.secondary
                            font.pixelSize: 12
                        }
                    }
                }
            }

            // ---- Alarms
            ControlCard {
                id: alarms
                width: grid.cell; height: home.rowHeight
                readonly property int count: stick.revision >= 0 ? stick.alarmCount() : 0
                readonly property var on: { const a = []; for (let i = 0; i < count; ++i) if (stick.alarmStates[i] === 1) a.push(i); return a }
                readonly property bool unknown: count > 0 && !stick.alarmStates.some(s => s >= 0)
                title: "Alarms"; icon: "alarms"
                note: on.length > 0 ? on.length + " active" : unknown ? "Waiting for X-Plane" : ""
                onOpenPage: home.openPage(2)
                Item {
                    anchors.fill: parent
                    Text {
                        visible: alarms.count === 0
                        text: "No alarms yet"
                        color: Look.secondary
                        font.pixelSize: 12
                    }
                    Column {
                        id: alarmList
                        visible: alarms.count > 0
                        width: parent.width
                        readonly property int fit: Math.max(1, Math.floor(parent.height / 20))
                        // When they do not all fit, the active ones come first, so none is on out of sight.
                        readonly property var all: {
                            const every = [...Array(alarms.count).keys()]
                            return alarms.count <= fit ? every : alarms.on.concat(every.filter(i => alarms.on.indexOf(i) < 0))
                        }
                        readonly property var shown: all.slice(0, alarms.count <= fit ? alarms.count : fit - 1)
                        Repeater {
                            model: alarmList.shown
                            AlarmLamp { width: alarmList.width; height: 20; index: modelData }
                        }
                        Text {
                            visible: alarmList.shown.length < alarms.count
                            height: 20
                            leftPadding: 5
                            verticalAlignment: Text.AlignVCenter
                            text: (alarms.count - alarmList.shown.length) + " more"
                            color: Look.secondary
                            font.pixelSize: 12
                            MouseArea { anchors.fill: parent; onClicked: home.openPage(2) }
                        }
                    }
                }
            }
        }
    }

    // Buttons 9 to 14 are the base toggles' two ways each: T1 to T6.
    function toggleName(button) { return button >= 9 && button <= 14 ? "T" + (button - 8) : "" }

    // The time or date at Greenwich, as the stick's clock shows it.
    function gmt(date, format) {
        const two = n => String(n).padStart(2, "0")
        const parts = { "HH": two(date.getUTCHours()), "mm": two(date.getUTCMinutes()), "dd": two(date.getUTCDate()),
                        "MM": two(date.getUTCMonth() + 1), "yy": two(date.getUTCFullYear() % 100) }
        return format.replace(/HH|mm|dd|MM|yy/g, k => parts[k])
    }

    // ---- Parts of the cards

    component ButtonRow: Item {
        property string name
        property var values: []
        property bool heading: false
        property bool here: false
        Rectangle { anchors.fill: parent; radius: 9; color: Look.blue; opacity: here ? 0.16 : 0 }
        Text {
            x: 9; width: 34
            anchors.verticalCenter: parent.verticalCenter
            text: name
            color: Look.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Row {
            anchors { left: parent.left; right: parent.right; leftMargin: 9 + 34 + 6; rightMargin: 9 }
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: values
                Text {
                    width: (parent.width - 6) / 2
                    horizontalAlignment: Text.AlignRight
                    text: modelData
                    color: heading ? Look.secondary : Look.text
                    font.pixelSize: heading ? 11 : 19
                    font.weight: heading ? Font.Normal : Font.DemiBold
                    font.features: { "tnum": 1 }
                }
            }
        }
        Accessible.name: heading ? "" : "Mode " + name.slice(1) + (here ? ", the stick's mode" : "") + ": " + values[0] + " standard, " + values[1] + " with the pinkie"
    }

    // One light with its name: the colours it has in this mode, or, just pressed, its colour now with a ring.
    component Lamp: Item {
        id: lamp
        property int led
        property string name
        readonly property int colours: stick.revision >= 0 ? stick.ledColours(home.mode, led, stick.shift ? 1 : 0) : 0
        readonly property bool here: home.pressedNow > 0 && stick.buttonLed(home.pressedNow) === led
        readonly property int now: Math.max(0, Math.min(3, led < stick.ledsNow.length ? stick.ledsNow[led] : 0))
        readonly property string way: here ? home.toggleName(home.pressedNow) : ""

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: here ? (Look.dark ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(0, 0, 0, 0.1)) : "transparent"
            border.color: Look.text
            border.width: here ? 1.5 : 0
        }
        Column {
            anchors.centerIn: parent
            spacing: 3
            Item {
                width: 14; height: 14
                anchors.horizontalCenter: parent.horizontalCenter
                Bead { anchors.centerIn: parent; visible: here; size: 13; halo: 7; colour: now === 0 ? undefined : Look.swatch[now] }
                ColourDisc { anchors.centerIn: parent; visible: !here; colours: lamp.colours }
            }
            Text {
                id: label
                anchors.horizontalCenter: parent.horizontalCenter
                // A toggle's way ("T4") flashes for a moment after the push, then the pair's name comes back.
                readonly property bool fresh: way !== "" && flash.running
                text: fresh ? way : name
                color: fresh ? Look.blue : Look.text
                font.pixelSize: 11
                font.weight: fresh ? Font.Bold : Font.Normal
                opacity: fresh && flash.dim ? 0.15 : 1
            }
        }
        Timer {
            id: flash
            property int beats: 0
            property bool dim: false
            interval: 300; repeat: true
            running: false
            onTriggered: { dim = !dim; if (++beats >= 8) { running = false; dim = false } }
        }
        property real pressedAt: stick.pressedAt
        onPressedAtChanged: if (way !== "") { flash.beats = 0; flash.dim = false; flash.restart() }
        Accessible.name: name
    }

    // One alarm's lamp and name. A click tries it on the stick, or opens Alarms when it cannot be tried.
    component AlarmLamp: Item {
        id: alarmLamp
        property int index
        readonly property bool on: index < stick.alarmStates.length && stick.alarmStates[index] === 1
        readonly property color colour: Look.swatch[Math.max(1, Math.min(3, stick.alarmColour(index)))]
        readonly property bool canTry: !stick.pluginActive && stick.connected
        Rectangle { anchors.fill: parent; radius: 6; color: colour; opacity: on ? 0.18 : 0 }
        Row {
            x: 5
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Bead {
                anchors.verticalCenter: parent.verticalCenter
                size: 11
                property bool bright: true
                colour: on ? Qt.rgba(alarmLamp.colour.r, alarmLamp.colour.g, alarmLamp.colour.b, bright ? 1 : 0.35) : undefined
                halo: on && bright ? 6 : 0
                Timer { interval: 500; repeat: true; running: on; onTriggered: parent.bright = !parent.bright }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: stick.alarmName(index)
                color: Look.text
                font.pixelSize: 12
                font.weight: on ? Font.DemiBold : Font.Normal
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: canTry ? stick.tryAlarm(index) : home.openPage(2)
        }
        Accessible.name: stick.alarmName(index)
        Accessible.description: on ? "Active" : "Not active"
    }

    component SmallButton: AbstractButton {
        id: b
        implicitHeight: 20
        implicitWidth: label.implicitWidth + 20
        contentItem: Text {
            id: label
            text: b.text
            color: Look.text
            opacity: b.enabled ? 1 : 0.35
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 5
            color: b.down ? Look.faint : (Look.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05))
            opacity: b.enabled ? 1 : 0.6
        }
    }
}
