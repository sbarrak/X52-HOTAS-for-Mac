// Frost's Home page (frosthome.swift): the dark banner of the stick across the top (the plugin's button, the stick's
// screen and mode, Demo and Program buttons, and the pictures of the devices where there are any), and two rows of
// live tiles below: Buttons, Lights, Alarms and Screen & clock; Axes (double width), Test and Calibrate. It shares
// the card, the lights, the alarms and the axis bars with Crystal's Home.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import X52Native

Flickable {
    id: home
    readonly property real gap: 12
    // The banner and the two rows share the height there is, within what reads well.
    readonly property real banner: Math.max(150, Math.min(230, Math.floor(height * 0.3)))
    readonly property real row: Math.max(180, Math.min(240, Math.floor((height - banner - 2 * gap) / 2)))
    readonly property real column: Math.floor((Math.min(1100, width) - 3 * gap) / 4)
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    readonly property int pressedNow: App.connected ? App.pressed : 0
    // The two directions' colours, a pair that stays apart with colour-blindness, in light and in dark.
    readonly property color rollColour: Look.dark ? "#3987e5" : "#2a78d6"
    readonly property color pitchColour: Look.dark ? "#d95926" : "#eb6834"
    contentHeight: Math.max(height, stack.implicitHeight)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    function percent(usage) { return App.connected ? (App.revision, App.axisPercent(usage)) : -1 }

    ColumnLayout {
        id: stack
        width: 4 * home.column + 3 * home.gap
        x: (home.width - width) / 2
        y: Math.max(0, (home.contentHeight - implicitHeight) / 2)
        spacing: home.gap

        // ---- The banner
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: home.banner
            radius: 22
            border.color: Qt.rgba(1, 1, 1, 0.1)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(0.14, 0.16, 0.22, 1) }
                GradientStop { position: 1; color: Qt.rgba(0.045, 0.055, 0.085, 1) }
            }
            // The skin's colour glowing from the bottom left.
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.30) }
                    GradientStop { position: 0.45; color: "transparent" }
                }
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 10; anchors.bottomMargin: 10
                spacing: 12
                ColumnLayout {
                    Layout.preferredWidth: 190
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6
                    PowerButton { Layout.alignment: Qt.AlignHCenter }
                    Text { Layout.alignment: Qt.AlignHCenter; text: App.pluginEnabled ? "Plugin on" : "Plugin off"; color: "white"
                           font.pixelSize: 15; font.weight: Font.DemiBold }
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6
                        Rectangle { width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter
                                    color: App.pluginActive ? Look.blue : App.connected ? Look.green : Look.gray }
                        Text { text: App.statusText; color: Qt.rgba(1, 1, 1, 0.85); font.pixelSize: Look.small
                               width: Math.min(implicitWidth, 172); elide: Text.ElideRight }
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 190
                        visible: App.xplane === "" || App.pluginState !== 2
                        text: App.xplane === "" ? "X-Plane 12 not found" : App.pluginState === 1 ? "Out of date in X-Plane 12"
                            : "Not installed in X-Plane 12"
                        color: Look.orange; font.pixelSize: Look.small; elide: Text.ElideRight
                    }
                }
                Device { side: 1 }
                ColumnLayout {
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 7
                    Text { Layout.alignment: Qt.AlignHCenter; text: "YOUR X52 PRO"; color: Qt.rgba(1, 1, 1, 0.55)
                           font.pixelSize: Look.small; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                    StickScreen { Layout.alignment: Qt.AlignHCenter; lines: App.screen
                                  Accessible.name: "On the stick's screen: " + App.screen.join(", ") }
                    ModeContour { Layout.alignment: Qt.AlignHCenter; selected: App.mode - 1 }
                }
                Device { side: 0 }
                ColumnLayout {
                    Layout.preferredWidth: 190
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 10
                    DemoButton { Layout.alignment: Qt.AlignHCenter; ink: "white" }
                    UiButton { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 150; prominent: true; text: "Program buttons"
                               onClicked: App.open(6) }
                }
            }
        }

        // ---- Buttons, Lights, Alarms, Screen & clock
        RowLayout {
            Layout.preferredHeight: home.row
            spacing: home.gap

            // How many of the 51 buttons are programmed in each mode; the stick's mode stands out.
            ControlCard {
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                title: "Buttons"; icon: Look.pageIcon(6); tinted: true; tint: Look.pageTint(6); note: "of 51"
                onOpenPage: App.open(6)
                Column {
                    anchors.fill: parent
                    Repeater {
                        model: 3
                        Item {
                            id: countRow
                            readonly property int m: index + 1
                            readonly property int count: (App.revision, Math.max(0, X52.button_count(m, 0)))
                            readonly property int pinkie: (App.revision, X52.button_count(m, 1))
                            readonly property bool here: m === home.mode
                            width: parent.width
                            height: parent.height / 3
                            Text { id: modeName; anchors.verticalCenter: parent.verticalCenter; width: 26; text: "M" + countRow.m
                                   color: Look.text; font.pixelSize: Look.callout; font.bold: countRow.here }
                            Rectangle {
                                anchors.left: modeName.right; anchors.leftMargin: 8
                                anchors.right: figure.left; anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                height: 7; radius: 3.5
                                color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.1)
                                Rectangle { height: parent.height; radius: 3.5; width: parent.width * Math.min(1, countRow.count / 51)
                                            color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, countRow.here ? 1 : 0.5) }
                            }
                            Text { id: figure; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                   width: 28; horizontalAlignment: Text.AlignRight; text: countRow.count; color: Look.text
                                   font.pixelSize: 19; font.bold: countRow.here; font.features: { "tnum": 1 } }
                            HoverHandler { id: countHover }
                            ToolTip.visible: countHover.hovered; ToolTip.delay: 800
                            ToolTip.text: "Mode " + m + ": " + count + " programmed" + (pinkie < 0 ? "" : ", " + pinkie + " with the pinkie")
                            Accessible.role: Accessible.StaticText
                            Accessible.name: "Mode " + m + (here ? ", the stick's mode" : "") + ": " + count + " of 51 programmed"
                                             + (pinkie < 0 ? "" : ", " + pinkie + " with the pinkie")
                        }
                    }
                }
            }

            // The eleven lights in one grid; they behave as on Crystal's Lights card.
            ControlCard {
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                title: "Lights / M" + home.mode + (App.shift ? " + Pinkie" : "")
                icon: Look.pageIcon(0); tinted: true; tint: Look.pageTint(0)
                note: home.pressedNow > 0 ? (App.toggleName(home.pressedNow) || X52.button_name(home.pressedNow)) + " pressed" : ""
                onOpenPage: App.open(0)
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

            // The alarms, as on Crystal's card.
            ControlCard {
                id: alarms
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                readonly property int count: (App.revision, X52.alarm_count())
                readonly property var on: { const a = []; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) a.push(i); return a }
                readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
                title: "Alarms"; icon: Look.pageIcon(2); tinted: true; tint: Look.pageTint(2)
                note: on.length > 0 ? on.length + " active" : unknown ? "Waiting for X-Plane" : ""
                onOpenPage: App.open(2)
                Item {
                    anchors.fill: parent
                    Text { visible: alarms.count === 0; text: "No alarms yet"; color: Look.secondary; font.pixelSize: 12 }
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
                            MouseArea { anchors.fill: parent; onClicked: App.open(2) }
                        }
                    }
                }
            }

            // The time at Greenwich and the screen's brightness. (The screen itself is in the banner.)
            ControlCard {
                id: screenCard
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                readonly property int brightness: (App.revision, Math.max(0, Math.min(127, X52.get("mfd_brightness"))))
                title: "Screen & clock"; icon: Look.pageIcon(3); tinted: true; tint: Look.pageTint(3)
                onOpenPage: App.open(3)
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 4
                    Item { Layout.fillHeight: true }
                    Column {
                        id: clock
                        Layout.alignment: Qt.AlignHCenter
                        property date now: new Date()
                        Timer { interval: 1000; running: true; repeat: true; onTriggered: clock.now = new Date() }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: App.gmt(clock.now, "HH:mm"); color: Look.text
                               font.pixelSize: 34; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "GMT · " + App.gmt(clock.now, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][Math.max(0, Math.min(2, (App.revision, X52.get("date_format"))))])
                            color: Look.secondary; font.pixelSize: Look.callout
                        }
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Icon { name: "master"; size: 14; colour: Look.accent }
                        Rectangle {
                            Layout.fillWidth: true
                            height: 5; radius: 2.5
                            color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.1)
                            Rectangle { height: parent.height; radius: 2.5; color: Look.accent
                                        width: parent.width * screenCard.brightness / 127 }
                        }
                        Text { text: Math.floor(screenCard.brightness * 100 / 127) + " %"; color: Look.secondary
                               font.pixelSize: Look.callout; font.features: { "tnum": 1 } }
                        Accessible.role: Accessible.StaticText
                        Accessible.name: "Screen brightness " + Math.floor(screenCard.brightness * 100 / 127) + " percent"
                    }
                }
            }
        }

        // ---- Axes (double width), Test, Calibrate
        RowLayout {
            Layout.preferredHeight: home.row
            spacing: home.gap

            // The stick's two directions as bars that fill from the centre, each lying the way it moves (left and right
            // across, forward up and back down), and the other analog controls as bars.
            ControlCard {
                Layout.preferredWidth: 2 * home.column + home.gap; Layout.fillHeight: true
                title: "Axes"; icon: Look.pageIcon(7); tinted: true; tint: Look.pageTint(7)
                note: App.connected ? "" : "No stick"
                onOpenPage: App.open(7)
                RowLayout {
                    anchors.fill: parent
                    spacing: 16
                    Direction { Layout.preferredWidth: 160; Layout.fillHeight: true; name: "Left / right"; axis: "roll"; usage: 0x30
                                colour: home.rollColour; upright: false; low: "Left"; high: "Right" }
                    Direction { Layout.preferredWidth: 76; Layout.fillHeight: true; name: "Fwd / back"; axis: "pitch"; usage: 0x31
                                colour: home.pitchColour; upright: true; low: "Fwd"; high: "Back" }
                    Column {
                        id: bars
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Repeater {
                            model: [["Twist", 0x35], ["Throttle", 0x32], ["Rotary 1", 0x33], ["Rotary 2", 0x34], ["Slider", 0x36]]
                            Item {
                                width: bars.width
                                height: bars.height / 5
                                AxisBar { anchors.verticalCenter: parent.verticalCenter; width: parent.width; name: modelData[0]
                                          value: home.percent(modelData[1]) }
                            }
                        }
                    }
                }
            }

            ControlCard {
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                title: "Test"; icon: Look.pageIcon(4); tinted: true; tint: Look.pageTint(4)
                note: App.connected ? "" : "No stick"
                onOpenPage: App.open(4)
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 4
                    Text { text: "Held now"; color: Look.secondary; font.pixelSize: Look.callout }
                    Text { Layout.fillWidth: true; text: !App.connected || App.held === "" ? "Nothing" : App.held; color: Look.text
                           font.pixelSize: 19; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                           fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13 }
                    Item { Layout.fillHeight: true }
                    Text { Layout.fillWidth: true; text: !App.connected || App.moved === "" ? "Nothing moved yet" : "Last moved: " + App.moved
                           color: Look.secondary; font.pixelSize: Look.callout; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: "Write on the screen, try alarms"; color: Look.secondary; font.pixelSize: Look.small
                           elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
                }
            }

            ControlCard {
                id: calibrate
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                readonly property string status: (App.revision, X52.calibration().split("\n")[0] || "")
                title: "Calibrate"; icon: "scope"; tinted: true; tint: Look.gray
                onOpenPage: App.ui.openCalibration()
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    Text { Layout.fillWidth: true; text: calibrate.status === "" || calibrate.status.startsWith("Not calibrated")
                                                         ? "Not calibrated yet." : calibrate.status
                           color: Look.secondary; font.pixelSize: Look.callout; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
                    Item { Layout.fillHeight: true }
                    UiButton { Layout.fillWidth: true; text: "Calibrate stick..."; onClicked: App.ui.openCalibration() }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "Guided, half a minute"; color: Look.secondary; font.pixelSize: Look.small }
                }
            }
        }
    }

    // ---- Parts
    // The picture of a device, where there is one; its room stays empty otherwise.
    component Device: MouseArea {
        property int side
        Layout.fillWidth: true
        Layout.fillHeight: true
        cursorShape: Qt.PointingHandCursor
        onClicked: App.open(6)
        hoverEnabled: true
        ToolTip.visible: containsMouse; ToolTip.delay: 800; ToolTip.text: "Program the buttons"
        DevicePhoto { id: photo; anchors.fill: parent; side: parent.side; visible: false }
        MultiEffect { anchors.fill: photo; source: photo; shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.5)
                      shadowBlur: 0.6; shadowVerticalOffset: 6 }
    }
    // One direction: its name in its colour, the bar from the centre, and how far it is to which side.
    component Direction: ColumnLayout {
        id: direction
        property string name
        property string axis
        property int usage
        property color colour
        property bool upright
        property string low
        property string high
        // -1 (left, or forward) to 1 (right, or back); 0 is the centre.
        readonly property real raw: home.percent(usage)
        readonly property real off: raw < 0 ? 0 : Math.max(-1, Math.min(1, raw * 2 - 1))
        readonly property int far: Math.round(Math.abs(off) * 100)
        readonly property string said: raw < 0 ? "–" : far === 0 ? "Centre" : (off < 0 ? low : high) + " " + far + " %"
        readonly property int dead: (App.revision, App.get("axis_" + axis + "_deadzone"))
        readonly property int expo: (App.revision, App.get("axis_" + axis + "_expo"))
        spacing: 5
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            Rectangle { width: 8; height: 8; radius: 4; color: direction.colour; anchors.verticalCenter: parent.verticalCenter }
            Text { text: direction.name; color: Look.text; font.pixelSize: Look.small }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            // A track with a mark at its middle, filled from there towards the side the control is on. The dead zone
            // is the darker piece around the middle.
            Rectangle {
                id: track
                readonly property real length: direction.upright ? height : width
                width: direction.upright ? 20 : parent.width
                height: direction.upright ? parent.height : 22
                anchors.centerIn: parent
                radius: 5
                clip: true
                color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.09)
                Rectangle {
                    readonly property real half: track.length / 2
                    color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12)
                    x: direction.upright ? 0 : half - half * direction.dead / 100
                    y: direction.upright ? half - half * direction.dead / 100 : 0
                    width: direction.upright ? track.width : half * direction.dead / 50
                    height: direction.upright ? half * direction.dead / 50 : track.height
                }
                Rectangle {
                    readonly property real half: track.length / 2
                    readonly property real reach: half * direction.off
                    visible: direction.raw >= 0 && Math.abs(direction.off) > 0.005
                    color: direction.colour
                    x: direction.upright ? 0 : half + Math.min(0, reach)
                    y: direction.upright ? half + Math.min(0, reach) : 0
                    width: direction.upright ? track.width : Math.abs(reach)
                    height: direction.upright ? Math.abs(reach) : track.height
                }
                Rectangle {
                    color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.55)
                    x: direction.upright ? 0 : track.width / 2 - 0.75
                    y: direction.upright ? track.height / 2 - 0.75 : 0
                    width: direction.upright ? track.width : 1.5
                    height: direction.upright ? 1.5 : track.height
                }
            }
        }
        RowLayout {
            visible: !direction.upright
            Layout.fillWidth: true
            Text { text: direction.low; color: Look.secondary; font.pixelSize: 10 }
            Item { Layout.fillWidth: true }
            Text { text: direction.high; color: Look.secondary; font.pixelSize: 10 }
        }
        Text { Layout.alignment: Qt.AlignHCenter; text: direction.said; color: Look.text; font.pixelSize: Look.callout
               font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        HoverHandler { id: dirHover }
        ToolTip.visible: dirHover.hovered; ToolTip.delay: 800
        ToolTip.text: name + ": dead zone " + dead + " %, expo " + expo + " %"
        Accessible.role: Accessible.StaticText
        Accessible.name: name
        Accessible.description: raw < 0 ? "no stick" : said
    }
}
