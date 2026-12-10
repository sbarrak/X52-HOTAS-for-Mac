// Glass Cockpit's Home page (cockpithome.swift): dark instrument displays, in light and in dark. Gauges (twist,
// throttle, both rotaries, the slider and the screen's brightness) beside large alarm blocks; below, the stick's
// marker, the stick's screen with its mode and button counts, and the mode's lights; and a strip with the plugin's
// button, Demo, Test and Calibrate. A display's title opens its page.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Flickable {
    id: home
    readonly property color cyan: Qt.rgba(0.33, 0.84, 0.95, 1)
    readonly property color magenta: Qt.rgba(0.95, 0.37, 0.82, 1)
    readonly property color lcdGreen: Qt.rgba(0.37, 0.89, 0.48, 1)
    readonly property color glassColour: Qt.rgba(0.043, 0.059, 0.086, 1)
    readonly property color bezel: Qt.rgba(0.165, 0.188, 0.235, 1)
    readonly property color unlit: Qt.rgba(0.145, 0.173, 0.227, 1)
    readonly property color dim: Qt.rgba(0.92, 0.92, 0.96, 0.6)    // secondary words on the dark glass
    readonly property real gap: 9
    readonly property real strip: 58
    // The two rows of displays share what the strip leaves, within what reads well.
    readonly property real room: height - strip - 2 * gap
    readonly property real topRow: Math.max(206, Math.min(290, Math.floor(room * 0.52)))
    readonly property real middleRow: Math.max(196, Math.min(270, Math.floor(room - topRow)))
    readonly property real across: Math.min(1100, width)
    readonly property real side: Math.floor((across - 2 * gap) / 3.35)
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    contentHeight: Math.max(height, column.implicitHeight)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    function percent(usage) { return App.connected ? (App.revision, App.axisPercent(usage)) : -1 }

    ColumnLayout {
        id: column
        width: home.across
        x: (home.width - width) / 2
        y: Math.max(0, (home.contentHeight - implicitHeight) / 2)
        spacing: home.gap

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: home.topRow
            spacing: home.gap

            // ---- Gauges
            Display {
                Layout.fillWidth: true
                Layout.fillHeight: true
                title: "Axes and screen"; page: 7
                note: App.connected ? "%" : "No stick"
                GridLayout {
                    anchors.fill: parent
                    columns: 3
                    rowSpacing: 4; columnSpacing: 4
                    Gauge { name: "Twist"; value: home.percent(0x35) }
                    Gauge { name: "Throttle"; value: home.percent(0x32) }
                    Gauge { name: "Rotary 1"; value: home.percent(0x33) }
                    Gauge { name: "Rotary 2"; value: home.percent(0x34) }
                    Gauge { name: "Slider"; value: home.percent(0x36) }
                    Gauge {
                        name: "Screen"
                        value: (App.revision, Math.max(0, Math.min(127, App.get("mfd_brightness")))) / 127
                        colour: home.magenta
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: App.open(3)
                                    hoverEnabled: true; ToolTip.visible: containsMouse; ToolTip.delay: 800
                                    ToolTip.text: "Screen brightness: open Screen & clock" }
                    }
                }
            }

            // ---- Alarms: a block per alarm, two across
            Display {
                id: alarms
                readonly property int count: (App.revision, X52.alarm_count())
                readonly property var on: { const a = []; for (let i = 0; i < count; ++i) if (App.alarmStates[i] === 1) a.push(i); return a }
                readonly property bool unknown: count > 0 && !App.alarmStates.some(s => s >= 0)
                Layout.fillWidth: true
                Layout.fillHeight: true
                title: "Alarms"; page: 2
                note: on.length > 0 ? on.length + " active" : unknown ? "Waiting for X-Plane" : ""
                Text { visible: alarms.count === 0; anchors.centerIn: parent; text: "No alarms yet"; color: home.dim
                       font.pixelSize: Look.callout }
                Item {
                    id: blocks
                    visible: alarms.count > 0
                    anchors.fill: parent
                    readonly property int rows: Math.max(1, Math.floor((height + 6) / 36))
                    readonly property int fit: rows * 2
                    // When they do not all fit, the active ones come first, so none is on out of sight.
                    readonly property var all: {
                        const a = []
                        for (let i = 0; i < alarms.count; ++i) a.push(i)
                        return alarms.count <= fit ? a : alarms.on.concat(a.filter(i => alarms.on.indexOf(i) < 0))
                    }
                    readonly property var shown: all.slice(0, alarms.count <= fit ? alarms.count : fit - 1)
                    readonly property int places: shown.length + (shown.length < alarms.count ? 1 : 0)
                    readonly property real blockHeight: (height - (Math.ceil(places / 2) - 1) * 6) / Math.max(1, Math.ceil(places / 2))
                    Grid {
                        anchors.fill: parent
                        columns: 2
                        spacing: 6
                        Repeater {
                            model: blocks.places
                            Loader {
                                width: (blocks.width - 6) / 2
                                height: blocks.blockHeight
                                sourceComponent: index < blocks.shown.length ? blockPart : morePart
                                property int alarm: index < blocks.shown.length ? blocks.shown[index] : -1
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: home.middleRow
            spacing: home.gap

            // ---- Where the stick is: a magenta marker on crossed lines, forward at the top
            Display {
                id: stick
                // -1 (left, or forward) to 1 (right, or back); 0 is the centre.
                readonly property real px: home.percent(0x30)
                readonly property real py: home.percent(0x31)
                readonly property bool known: px >= 0 && py >= 0
                function said(v, low, high) {
                    if (v < 0) return "–"
                    const o = Math.max(-1, Math.min(1, v * 2 - 1)), far = Math.round(Math.abs(o) * 100)
                    return far === 0 ? "Centre" : (o < 0 ? low : high) + " " + far + " %"
                }
                Layout.preferredWidth: home.side
                Layout.fillHeight: true
                title: "Stick"; page: 7
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 6
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Rectangle {
                            id: pad
                            readonly property real span: Math.min(parent.width, parent.height) - 2
                            width: span; height: span
                            anchors.centerIn: parent
                            radius: 8
                            color: Qt.rgba(0.063, 0.094, 0.149, 1)
                            border.color: home.bezel
                            Rectangle { x: pad.width / 2; y: 7; width: 1; height: pad.height - 14; color: home.bezel }
                            Rectangle { x: 7; y: pad.height / 2; width: pad.width - 14; height: 1; color: home.bezel }
                            Canvas {
                                anchors.fill: parent
                                visible: stick.known
                                readonly property real ax: pad.width / 2 + (stick.px * 2 - 1) * (pad.width / 2 - 8)
                                readonly property real ay: pad.height / 2 + (stick.py * 2 - 1) * (pad.height / 2 - 8)
                                onAxChanged: requestPaint()
                                onAyChanged: requestPaint()
                                onPaint: {
                                    const c = getContext("2d")
                                    c.reset()
                                    c.strokeStyle = home.cyan; c.lineWidth = 1.5
                                    c.beginPath(); c.moveTo(width / 2, height / 2); c.lineTo(ax, ay); c.stroke()
                                    c.fillStyle = home.magenta
                                    c.beginPath(); c.arc(ax, ay, 6, 0, 2 * Math.PI); c.fill()
                                }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: stick.said(stick.px, "Left", "Right"); color: "white"; font.family: Look.mono; font.pixelSize: Look.small }
                        Item { Layout.fillWidth: true }
                        Text { text: stick.said(stick.py, "Fwd", "Back"); color: "white"; font.family: Look.mono; font.pixelSize: Look.small }
                    }
                }
                Accessible.role: Accessible.StaticText
                Accessible.name: "Stick position"
                Accessible.description: known ? said(px, "Left", "Right") + ", " + said(py, "Fwd", "Back") : "no stick"
            }

            // ---- The stick's screen, its mode, the buttons in each mode, and the way to program them
            Display {
                id: screen
                property date now: new Date()
                Timer { interval: 1000; running: true; repeat: true; onTriggered: screen.now = new Date() }
                Layout.fillWidth: true
                Layout.fillHeight: true
                title: "Screen"; page: 3
                note: App.gmt(now, "HH:mm") + " GMT"
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    StickScreen { Layout.alignment: Qt.AlignHCenter; lines: App.screen
                                  Accessible.name: "On the stick's screen: " + App.screen.join(", ") }
                    Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }
                    ModeContour { Layout.alignment: Qt.AlignHCenter; selected: App.mode - 1; implicitHeight: 22 }
                    Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }
                    AbstractButton {
                        Layout.alignment: Qt.AlignHCenter
                        padding: 0
                        focusPolicy: Qt.NoFocus
                        onClicked: App.open(6)
                        ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Buttons programmed in each mode, of 51"
                        Accessible.name: "Buttons programmed in each mode"
                        contentItem: Row {
                            spacing: 11
                            Text { text: "Buttons"; color: home.dim; font.family: Look.mono; font.pixelSize: Look.small }
                            Repeater {
                                model: 3
                                Text { text: "M" + (index + 1) + " " + (App.revision, Math.max(0, X52.button_count(index + 1, 0)))
                                       color: index + 1 === App.mode ? home.lcdGreen : "white"; font.family: Look.mono; font.pixelSize: Look.small }
                            }
                        }
                        background: null
                    }
                    Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }
                    UiButton { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 200; ink: "white"; text: "Program buttons"
                               onClicked: App.open(6) }
                }
            }

            // ---- The mode's lights
            Display {
                Layout.preferredWidth: home.side
                Layout.fillHeight: true
                readonly property int pressedNow: App.connected ? App.pressed : 0
                title: "Lights / M" + home.mode + (App.shift ? " + Pinkie" : "")
                page: 0
                note: pressedNow > 0 ? (App.toggleName(pressedNow) || X52.button_name(pressedNow)) + " pressed" : ""
                Grid {
                    id: lamps
                    readonly property var spots: [[0, "Fire"], [1, "A"], [2, "B"], [8, "POV"], [5, "T1/T2"], [6, "T3/T4"],
                                                  [7, "T5/T6"], [3, "D"], [4, "E"], [9, "Clutch"], [10, "Lever"]]
                    anchors.fill: parent
                    columns: 4
                    columnSpacing: 3
                    Repeater {
                        model: lamps.spots
                        HomeLamp { width: (lamps.width - 9) / 4; height: lamps.height / 3; led: modelData[0]; name: modelData[1]; ink: "white" }
                    }
                }
            }
        }

        // ---- The strip: the plugin's button, Demo, Test and Calibrate
        Bezel {
            Layout.fillWidth: true
            Layout.preferredHeight: home.strip
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 15; anchors.rightMargin: 15
                spacing: 12
                PowerButton { size: 30 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: App.pluginEnabled ? "Plugin on" : "Plugin off"; color: "white"; font.family: Look.mono
                           font.pixelSize: Look.callout; font.weight: Font.DemiBold }
                    RowLayout {
                        spacing: 8
                        Row {
                            spacing: 6
                            Rectangle { width: 9; height: 9; radius: 4.5; anchors.verticalCenter: parent.verticalCenter
                                        color: App.pluginActive ? Look.blue : App.connected ? Look.green : Look.gray }
                            Text { text: App.statusText; color: "white"; font.pixelSize: Look.small }
                        }
                        Text {
                            visible: App.xplane === "" || App.pluginState !== 2
                            text: App.xplane === "" ? "X-Plane 12 not found" : App.pluginState === 1 ? "Plugin out of date" : "Plugin not installed"
                            color: Look.orange; font.pixelSize: Look.small
                        }
                    }
                }
                DemoButton { ink: "white" }
                UiButton {
                    Layout.maximumWidth: 210
                    ink: "white"
                    text: "Test · held " + (!App.connected || App.held === "" ? "nothing" : App.held)
                    tip: !App.connected || App.moved === "" ? "Open Test" : "Last moved: " + App.moved
                    onClicked: App.open(4)
                }
                UiButton {
                    ink: "white"
                    text: "Calibrate stick..."
                    tip: (App.revision, X52.calibration().split("\n")[0] || "Not calibrated")
                    onClicked: App.ui.openCalibration()
                }
            }
        }
    }

    // ---- Parts
    // The dark glass of a display in its bezel.
    component Bezel: Rectangle {
        radius: 13
        color: home.glassColour
        border.color: home.bezel
        border.width: 3
    }
    component Display: Bezel {
        id: display
        property string title
        property int page
        property string note: ""
        default property alias body: slot.data
        AbstractButton {
            id: opener
            x: 13; y: 11
            padding: 0
            focusPolicy: Qt.StrongFocus
            onClicked: App.open(display.page)
            Accessible.name: "Open " + App.pageTitle(display.page)
            ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Open " + App.pageTitle(display.page)
            contentItem: Row {
                spacing: 5
                Text { text: display.title.toUpperCase(); color: home.cyan; font.family: Look.mono; font.pixelSize: Look.callout
                       font.weight: Font.DemiBold }
                Icon { name: "chevron"; size: 8; colour: home.cyan; anchors.verticalCenter: parent.verticalCenter }
            }
            background: Rectangle { color: "transparent"; radius: 3; border.color: home.cyan; border.width: opener.visualFocus ? 1.5 : 0 }
        }
        Text {
            anchors.left: opener.right; anchors.leftMargin: 4
            anchors.right: parent.right; anchors.rightMargin: 13
            anchors.verticalCenter: opener.verticalCenter
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: display.note
            color: home.dim; font.family: Look.mono; font.pixelSize: Look.small
        }
        Item {
            id: slot
            x: 13; y: opener.y + opener.height + 7
            width: parent.width - 26
            height: parent.height - y - 11
        }
    }
    // A round gauge, open at the bottom, filling clockwise, with a white dot at the value and the figure in the middle.
    component Gauge: Item {
        id: gauge
        property string name
        property real value: -1   // 0..1; negative without a stick
        property color colour: home.cyan
        Layout.fillWidth: true
        Layout.fillHeight: true
        ColumnLayout {
        anchors.fill: parent
        spacing: 1
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Canvas {
                id: dial
                readonly property real span: Math.min(parent.width, parent.height)
                width: span; height: span
                anchors.centerIn: parent
                readonly property real v: gauge.value
                onVChanged: requestPaint()
                onSpanChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"), line = Math.max(4, width * 0.085), r = width / 2 - line
                    c.reset()
                    c.lineCap = "round"; c.lineWidth = line
                    const start = 135 * Math.PI / 180
                    c.strokeStyle = home.unlit
                    c.beginPath(); c.arc(width / 2, height / 2, r, start, start + 270 * Math.PI / 180, false); c.stroke()
                    if (v < 0) return
                    const to = Math.min(1, v)
                    if (to > 0.004) {
                        c.strokeStyle = gauge.colour
                        c.beginPath(); c.arc(width / 2, height / 2, r, start, start + 270 * to * Math.PI / 180, false); c.stroke()
                    }
                    const a = start + 270 * to * Math.PI / 180
                    c.fillStyle = "white"
                    c.beginPath(); c.arc(width / 2 + r * Math.cos(a), height / 2 + r * Math.sin(a), line * 0.42, 0, 2 * Math.PI); c.fill()
                }
            }
            Text { anchors.centerIn: dial; text: gauge.value < 0 ? "–" : Math.round(gauge.value * 100); color: "white"
                   font.family: Look.mono; font.pixelSize: Math.max(12, dial.span * 0.23); font.weight: Font.DemiBold }
        }
        Text { Layout.alignment: Qt.AlignHCenter; text: gauge.name; color: home.dim; font.family: Look.mono; font.pixelSize: Look.small }
        }
        Accessible.role: Accessible.StaticText
        Accessible.name: name
        Accessible.description: value < 0 ? "no stick" : Math.round(value * 100) + " percent"
    }
    // One alarm's block: lit in its colour and pulsing while on. A click tries it on the stick.
    Component {
        id: blockPart
        AbstractButton {
            id: block
            readonly property int index: parent ? parent.alarm : 0
            readonly property bool on: index < App.alarmStates.length && App.alarmStates[index] === 1
            readonly property int level: Math.max(1, Math.min(3, X52.alarm_color(index)))
            readonly property color colour: Look.swatch[level]
            readonly property bool canTry: !App.pluginActive && App.connected
            padding: 0
            focusPolicy: Qt.StrongFocus
            onClicked: { if (canTry) { X52.alarm_try(index); App.tick() } else App.open(2) }
            Accessible.name: X52.alarm_name(index)
            Accessible.description: on ? "Active" : "Not active"
            ToolTip.visible: hovered; ToolTip.delay: 800
            ToolTip.text: canTry ? "Try " + X52.alarm_name(index) + " on the stick" : "Open Alarms"
            background: Rectangle {
                radius: 7
                color: Qt.rgba(0.07, 0.094, 0.137, 1)
                border.width: block.visualFocus ? 2.5 : 1.5
                border.color: block.visualFocus ? home.cyan : block.on ? block.colour : home.bezel
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1.5
                    radius: 6
                    visible: block.on
                    color: block.colour
                    SequentialAnimation on opacity {
                        running: block.on && !Host.reduceMotion()
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 0.6; duration: 500; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.6; to: 1; duration: 500; easing.type: Easing.InOutSine }
                    }
                }
            }
            contentItem: Item {
                Row {
                    anchors.centerIn: parent
                    spacing: 7
                    Rectangle { visible: !block.on; width: 7; height: 7; radius: 3.5; anchors.verticalCenter: parent.verticalCenter
                                color: Qt.rgba(block.colour.r, block.colour.g, block.colour.b, 0.45) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, block.width - 26)
                        elide: Text.ElideRight
                        text: X52.alarm_name(block.index)
                        color: block.on ? (block.level === 3 ? "white" : "black") : home.dim
                        font.family: Look.mono; font.pixelSize: Look.callout
                        font.weight: block.on ? Font.Bold : Font.Normal
                    }
                }
            }
        }
    }
    Component {
        id: morePart
        AbstractButton {
            padding: 0
            focusPolicy: Qt.NoFocus
            onClicked: App.open(2)
            contentItem: Text { text: (X52.alarm_count() - blocks.shown.length) + " more"; color: home.dim; font.family: Look.mono
                                font.pixelSize: Look.callout; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 7; color: "transparent"; border.color: home.bezel; border.width: 1 }
        }
    }
}
