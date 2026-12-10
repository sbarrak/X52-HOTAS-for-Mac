// Crystal's Home page: the controls and their states, on six quiet glass cards in three centred columns. Axes over
// Test; Buttons over Screen & clock; Lights over Alarms. Colour is kept for live values and states. A card's title
// opens its page. (The same page as src/app/crystalhome.swift.)
import QtQuick
import X52Native
import QtQuick.Controls.Basic

Item {
    id: home
    signal openPage(int page)

    readonly property real gap: 12
    // Both rows share the height there is, within what reads well; a larger window gets wider margins.
    readonly property real rowHeight: Math.max(214, Math.min(275, Math.floor((height - gap) / 2)))
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    readonly property int pressedNow: App.connected ? App.pressed : 0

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
                note: App.connected ? "" : "No stick"
                onOpenPage: home.openPage(7)
                Column {
                    anchors.fill: parent
                    spacing: 8
                    StickPad {
                        width: parent.width
                        height: parent.height - bars.height - 8
                        x0: App.revision >= 0 ? App.axisPercent(0x30) : -1
                        y0: App.revision >= 0 ? App.axisPercent(0x31) : -1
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
                                value: App.revision >= 0 ? App.axisPercent(modelData[1]) : -1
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
                            readonly property var counts: App.revision >= 0 ? [X52.button_count(m, 0), X52.button_count(m, 1)] : [0, 0]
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
                title: "Lights / M" + home.mode + (App.shift ? " + Pinkie" : "")
                icon: "lights"
                note: home.pressedNow > 0 ? (App.toggleName(home.pressedNow) || X52.button_name(home.pressedNow)) + " pressed"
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
                                        HomeLamp {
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
                readonly property bool blocked: App.pluginActive || !App.connected
                title: "Test"; icon: "test"
                note: App.pluginActive ? "X-Plane drives" : App.connected ? "" : "No stick"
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
                            onClicked: X52.text(lines.itemAt(0).text, lines.itemAt(1).text, lines.itemAt(2).text)
                        }
                        SmallButton {
                            text: "Back to normal"
                            enabled: !testCard.blocked
                            onClicked: X52.clear_text()
                        }
                    }
                    Item { width: 1; height: Math.max(0, test.height - 3 * 29 - 22 - 6 - 18) }
                    Text {
                        width: test.width
                        text: !App.connected || App.moved === "" ? "Nothing moved yet" : "Last moved: " + App.moved
                        color: Look.secondary
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                    }
                }
            }

            // ---- Screen & clock
            ControlCard {
                width: grid.cell; height: home.rowHeight
                readonly property int brightness: Math.max(0, Math.min(127, App.revision >= 0 ? X52.get("mfd_brightness") : 0))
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
                            text: [0, 1, 2].map(i => (App.screen[i] || "").padEnd(16, " ")).join("\n")
                            color: Look.lcdText
                            font.family: Look.mono
                            font.pixelSize: 15
                            font.weight: Font.Medium
                            lineHeight: 1.12
                        }
                        Accessible.name: "On the stick's screen: " + App.screen.join(", ")
                    }
                    Column {
                        id: clock
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        property date now: new Date()
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: App.gmt(clock.now, "HH:mm")
                            color: Look.text
                            font.pixelSize: 28
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "GMT · " + App.gmt(clock.now, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][Math.max(0, Math.min(2, App.revision >= 0 ? X52.get("date_format") : 0))])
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
                readonly property int count: App.revision >= 0 ? X52.alarm_count() : 0
                readonly property var on: { const a = []; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) a.push(i); return a }
                readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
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
                            HomeAlarmLamp { width: alarmList.width; height: 20; index: modelData }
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
