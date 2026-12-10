// Navigator's Home page (navigatorhome.swift): grouped rows, as in a settings window (Buttons in each mode, the
// mode's lights, the alarms; Screen & clock, Axes, Test and Calibrate), beside a live column at the window's edge,
// where the Buttons page has its editor: the stick's screen and mode, the stick, the other analog controls and
// Program buttons. The sidebar has the profile, the plugin's switch and the stick's status, so they are not here.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

RowLayout {
    id: home
    spacing: 0
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    readonly property int pressedNow: App.connected ? App.pressed : 0

    // ---- The rows
    Flickable {
        id: rows
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: column.implicitHeight + 14
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}
        readonly property real across: Math.min(780, width - 14)
        ColumnLayout {
            id: column
            x: Math.max(0, (rows.width - 14 - width) / 2)
            width: Math.max(0, rows.across)
            spacing: 6
            Heading { text: "Programming" }
            HomeGroup {
                Layout.fillWidth: true
                PageRow {
                    page: 6; title: "Buttons"
                    Row {
                        spacing: 8
                        Repeater {
                            model: 3
                            Rectangle {
                                readonly property int m: index + 1
                                readonly property int count: (App.revision, Math.max(0, X52.button_count(m, 0)))
                                readonly property int pinkie: (App.revision, X52.button_count(m, 1))
                                readonly property bool here: m === home.mode
                                width: Math.min(150, Math.max(modeWords.implicitWidth, modeNote.implicitWidth) + 18)
                                height: modeWords.implicitHeight + modeNote.implicitHeight + 8
                                radius: 8
                                color: here ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.16) : "transparent"
                                Row {
                                    id: modeWords
                                    x: 9; y: 4
                                    spacing: 5
                                    Text { text: "M" + parent.parent.m; color: Look.text; font.pixelSize: Look.body
                                           font.weight: parent.parent.here ? Font.Bold : Font.Normal; anchors.baseline: number.baseline }
                                    Text { id: number; text: parent.parent.count; color: Look.text; font.pixelSize: 17
                                           font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
                                }
                                Text {
                                    id: modeNote
                                    x: 9; anchors.top: modeWords.bottom
                                    text: parent.pinkie < 0 ? "no pinkie shift" : parent.pinkie + " with pinkie"
                                    color: Look.secondary; font.pixelSize: Look.small
                                }
                                Accessible.role: Accessible.StaticText
                                Accessible.name: "Mode " + m + (here ? ", the stick's mode" : "") + ": " + count + " programmed"
                                                 + (pinkie < 0 ? "" : ", " + pinkie + " with the pinkie")
                            }
                        }
                    }
                }
                Line {}
                ControlsRow {
                    page: 0
                    title: "Lights / M" + home.mode + (App.shift ? " + Pinkie" : "")
                    note: home.pressedNow > 0 ? (App.toggleName(home.pressedNow) || X52.button_name(home.pressedNow)) + " pressed"
                                              : "Press a button"
                    // Eleven lamps in one line where they have room, in two lines otherwise.
                    Grid {
                        id: lamps
                        readonly property var spots: [[0, "Fire"], [1, "A"], [2, "B"], [8, "POV"], [5, "T1/T2"], [6, "T3/T4"],
                                                      [7, "T5/T6"], [3, "D"], [4, "E"], [9, "Clutch"], [10, "Lever"]]
                        readonly property int lines: rows.across >= 600 ? 1 : 2
                        width: parent.width
                        columns: Math.ceil(spots.length / lines)
                        spacing: 2
                        Repeater {
                            model: lamps.spots
                            HomeLamp {
                                width: (lamps.width - (lamps.columns - 1) * 2) / lamps.columns
                                height: 38
                                led: modelData[0]
                                name: modelData[1]
                            }
                        }
                    }
                }
                Line {}
                ControlsRow {
                    id: alarmsRow
                    readonly property int count: (App.revision, X52.alarm_count())
                    readonly property int on: { let n = 0; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) ++n; return n }
                    readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
                    page: 2; title: "Alarms"
                    note: on > 0 ? on + " active" : unknown ? "Waiting for X-Plane" : ""
                    Item {
                        width: parent.width
                        implicitHeight: alarmsRow.count === 0 ? noAlarms.implicitHeight : alarmGrid.implicitHeight
                        Text { id: noAlarms; visible: alarmsRow.count === 0; text: "No alarms yet"; color: Look.secondary; font.pixelSize: Look.body }
                        Grid {
                            id: alarmGrid
                            visible: alarmsRow.count > 0
                            width: parent.width
                            columns: Math.max(1, Math.floor((width + 4) / 164))
                            columnSpacing: 4; rowSpacing: 2
                            Repeater {
                                model: alarmsRow.count
                                HomeAlarmLamp { width: (alarmGrid.width - (alarmGrid.columns - 1) * 4) / alarmGrid.columns; height: 22; index: modelData }
                            }
                        }
                    }
                }
            }
            Heading { text: "Stick and screen"; Layout.topMargin: 10 }
            HomeGroup {
                Layout.fillWidth: true
                PageRow {
                    page: 3; title: "Screen & clock"
                    Row {
                        id: clock
                        property date now: new Date()
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
                        readonly property int brightness: (App.revision, Math.max(0, Math.min(127, X52.get("mfd_brightness")))) * 100 / 127
                        spacing: 8
                        Text { text: App.gmt(clock.now, "HH:mm"); color: Look.text; font.pixelSize: 17; font.weight: Font.DemiBold
                               font.features: { "tnum": 1 }; anchors.baseline: clockNote.baseline }
                        Text {
                            id: clockNote
                            anchors.verticalCenter: parent.verticalCenter
                            text: "GMT · " + App.gmt(clock.now, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][Math.max(0, Math.min(2, (App.revision, X52.get("date_format"))))])
                                  + " · brightness " + Math.round(clock.brightness) + " %"
                            color: Look.secondary; font.pixelSize: Look.body
                        }
                    }
                }
                Line {}
                PageRow {
                    page: 7; title: "Axes"
                    Text {
                        function set(name, axis) {
                            return name + ": dead zone " + X52.get("axis_" + axis + "_deadzone") + " %, expo " + X52.get("axis_" + axis + "_expo") + " %"
                        }
                        text: (App.revision, set("Left / right", "roll") + "\n" + set("Fwd / back", "pitch"))
                        color: Look.secondary; font.pixelSize: Look.body
                    }
                }
                Line {}
                PageRow {
                    page: 4; title: "Test"
                    Column {
                        spacing: 1
                        width: parent.width
                        Text { width: parent.width; elide: Text.ElideMiddle; font.pixelSize: Look.body; font.weight: Font.DemiBold; color: Look.text
                               text: !App.connected ? "No stick" : "Held: " + (App.held === "" ? "nothing" : App.held) }
                        Text { width: parent.width; elide: Text.ElideMiddle; font.pixelSize: Look.small; color: Look.secondary
                               text: !App.connected || App.moved === "" ? "Nothing moved yet" : "Last moved: " + App.moved }
                    }
                }
                Line {}
                PageRow {
                    page: -2; title: "Calibrate"
                    Text {
                        readonly property string status: (App.revision, X52.calibration().split("\n")[0] || "")
                        width: parent.width
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        text: status === "" || status.startsWith("Not calibrated") ? "Not calibrated yet. Guided, half a minute." : status
                        color: Look.secondary; font.pixelSize: Look.body
                    }
                }
            }
        }
    }
    Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Look.hairline }

    // ---- The live column
    Flickable {
        Layout.preferredWidth: 252
        Layout.fillHeight: true
        contentHeight: live.implicitHeight + 14
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: live
            x: 14
            width: parent.width - 28
            spacing: 10
            readonly property real px: App.connected ? (App.revision, App.axisPercent(0x30)) : -1
            readonly property real py: App.connected ? (App.revision, App.axisPercent(0x31)) : -1
            function said(v, low, high) {
                if (v < 0) return "–"
                const far = Math.round(Math.abs(v * 2 - 1) * 100)
                return far === 0 ? "Centre" : (v < 0.5 ? low : high) + " " + far + " %"
            }
            StickScreen {
                Layout.fillWidth: true
                lines: App.screen
                Accessible.name: "On the stick's screen: " + App.screen.join(", ")
            }
            // The mode the stick's dial is in; the dial is on the stick.
            Row {
                Layout.fillWidth: true
                spacing: 3
                Accessible.role: Accessible.StaticText
                Accessible.name: "Stick mode " + App.mode
                Repeater {
                    model: 3
                    Rectangle {
                        readonly property bool on: App.mode === index + 1
                        width: (live.width - 6) / 3
                        height: 22
                        radius: 6
                        color: on ? Look.selection : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.08)
                        Text { anchors.centerIn: parent; text: "Mode " + (index + 1); font.pixelSize: Look.small
                               font.weight: parent.on ? Font.DemiBold : Font.Normal; color: parent.on ? "white" : Look.secondary }
                    }
                }
            }
            StickPad { Layout.fillWidth: true; Layout.preferredHeight: 150; x0: live.px; y0: live.py }
            RowLayout {
                Layout.preferredWidth: 150
                Layout.alignment: Qt.AlignHCenter
                Text { text: live.said(live.px, "Left", "Right"); color: Look.secondary; font.pixelSize: Look.small; font.features: { "tnum": 1 } }
                Item { Layout.fillWidth: true }
                Text { text: live.said(live.py, "Fwd", "Back"); color: Look.secondary; font.pixelSize: Look.small; font.features: { "tnum": 1 } }
                Accessible.ignored: true
            }
            Column {
                Layout.fillWidth: true
                spacing: 5
                Repeater {
                    model: [["Twist", 0x35], ["Throttle", 0x32], ["Rotary 1", 0x33], ["Rotary 2", 0x34], ["Slider", 0x36]]
                    AxisBar {
                        width: parent.width
                        name: modelData[0]
                        value: App.connected ? (App.revision, App.axisPercent(modelData[1])) : -1
                    }
                }
            }
            Text { visible: !App.connected; Layout.alignment: Qt.AlignHCenter; text: "No stick"; color: Look.secondary; font.pixelSize: Look.small }
            UiButton { Layout.fillWidth: true; Layout.topMargin: 2; prominent: true; text: "Program buttons"; onClicked: App.open(6) }
        }
    }

    // ---- Parts
    component Heading: Text {
        Layout.leftMargin: 4
        color: Look.secondary
        font.pixelSize: Look.callout
        font.weight: Font.DemiBold
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    component Line: Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
    // The row's badge, name and note. page -2: the calibration, which has no page of its own.
    component RowName: Row {
        property int page
        property string title
        property string note: ""
        width: 138
        spacing: 9
        PageBadge { anchors.verticalCenter: parent.verticalCenter; size: 24; symbol: page === -2 ? "scope" : Look.pageIcon(page)
                    colour: page === -2 ? Look.gray : Look.pageTint(page) }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: 138 - 24 - 9
            spacing: 1
            Text { width: parent.width; text: title; color: Look.text; font.pixelSize: Look.body; font.weight: Font.DemiBold
                   elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
            Text { visible: note !== ""; width: parent.width; text: note; color: Look.secondary; font.pixelSize: Look.small
                   wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        }
    }
    component Chevron: Icon { name: "chevron"; size: 9; colour: Look.secondary; Accessible.ignored: true }
    function openRow(page) { if (page === -2) App.ui.openCalibration(); else App.open(page) }

    // A row that only tells: all of it opens the page.
    component PageRow: AbstractButton {
        id: pageRow
        property int page
        property string title
        default property alias content: slot.data
        Layout.fillWidth: true
        implicitHeight: Math.max(52, slot.childrenRect.height + 16)
        padding: 0
        focusPolicy: Qt.StrongFocus
        onClicked: home.openRow(page)
        Accessible.name: page === -2 ? "Calibrate the stick" : "Open " + title
        ToolTip.visible: hovered; ToolTip.delay: 800
        ToolTip.text: page === -2 ? "Calibrate the stick" : "Open " + App.pageTitle(page)
        background: Rectangle { color: pageRow.down ? Look.faint : "transparent"; radius: 12
                                border.color: Look.accent; border.width: pageRow.visualFocus ? 2 : 0 }
        contentItem: Item {
            RowName { id: name; x: 12; anchors.verticalCenter: parent.verticalCenter; page: pageRow.page; title: pageRow.title }
            Item {
                id: slot
                anchors.left: name.right; anchors.leftMargin: 10
                anchors.right: arrow.left; anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: childrenRect.height
            }
            Chevron { id: arrow; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    // A row with controls of its own: its name and its arrow open the page.
    component ControlsRow: Item {
        id: controlsRow
        property int page
        property string title
        property string note: ""
        default property alias content: box.data
        Layout.fillWidth: true
        implicitHeight: Math.max(56, box.childrenRect.height + 20, name.implicitHeight + 20)
        AbstractButton {
            id: nameButton
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 138; height: name.implicitHeight + 8
            padding: 0
            focusPolicy: Qt.StrongFocus
            onClicked: home.openRow(controlsRow.page)
            Accessible.name: "Open " + controlsRow.title
            ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Open " + App.pageTitle(controlsRow.page)
            background: Rectangle { color: "transparent"; radius: 6; border.color: Look.accent; border.width: nameButton.visualFocus ? 2 : 0 }
            contentItem: RowName { id: name; page: controlsRow.page; title: controlsRow.title; note: controlsRow.note }
        }
        Item {
            id: box
            anchors.left: nameButton.right; anchors.leftMargin: 10
            anchors.right: arrowButton.left; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            height: childrenRect.height
        }
        AbstractButton {
            id: arrowButton
            anchors.right: parent.right; anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 30
            focusPolicy: Qt.NoFocus
            onClicked: home.openRow(controlsRow.page)
            Accessible.ignored: true
            contentItem: Item { Chevron { anchors.centerIn: parent } }
            background: null
        }
    }
}
