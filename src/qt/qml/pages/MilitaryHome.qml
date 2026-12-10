// The Military skin's Home page (militaryhome.swift), on Frost's plan: the stick across the top (with the clock, the
// brightness and Calibrate), the armament display in the middle, and a row of small live tiles: Buttons, Lights,
// Alarms, Axes, Test.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import X52Native

Flickable {
    id: home
    readonly property real gap: 10
    // Banner, armament and tiles share the height there is. The armament's height follows the window's width, as the
    // weapons' size does, so its stations keep their shape.
    readonly property real across: Math.min(1500, width)
    readonly property real banner: Math.max(136, Math.min(210, Math.floor(height * 0.25)))
    readonly property real tiles: Math.max(162, Math.min(240, Math.floor(height * 0.29)))
    readonly property real room: height - banner - tiles - 2 * gap
    readonly property real weapons: Math.max(216, Math.min(Math.floor(across * 0.21), room))
    // Lights is always wide enough for its heading with the pinkie, so it never changes width while the pinkie is held;
    // the other four tiles share what is left. In a wide window all five are alike.
    readonly property real lamps: Math.max(232, Math.floor((across - 4 * gap) / 5))
    readonly property real column: Math.floor((across - 4 * gap - lamps) / 4)
    contentHeight: Math.max(height, stack.implicitHeight)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
    function percent(usage) { return App.connected ? (App.revision, App.axisPercent(usage)) : -1 }

    ColumnLayout {
        id: stack
        width: 4 * home.column + home.lamps + 4 * home.gap
        x: (home.width - width) / 2
        y: Math.max(0, (home.contentHeight - implicitHeight) / 2)
        spacing: home.gap

        // ---- The banner
        HudSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: home.banner
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8
                spacing: 10
                ColumnLayout {
                    Layout.preferredWidth: 190
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4
                    PowerButton { Layout.alignment: Qt.AlignHCenter; size: 46 }
                    Text { Layout.alignment: Qt.AlignHCenter; text: App.pluginEnabled ? "PLUGIN ON" : "PLUGIN OFF"; color: Look.text
                           font.family: Look.mono; font.pixelSize: 12; font.weight: Font.DemiBold }
                    StickStatus { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 190; clip: true }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 190
                        visible: App.xplane === "" || App.pluginState !== 2
                        text: App.xplane === "" ? "X-Plane 12 not found" : App.pluginState === 1 ? "Out of date in X-Plane 12"
                            : "Not installed in X-Plane 12"
                        color: Look.hudAmber; font.pixelSize: Look.small; elide: Text.ElideRight
                    }
                }
                Device { side: 1 }
                ColumnLayout {
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6
                    StickScreen { Layout.alignment: Qt.AlignHCenter; lines: App.screen
                                  Accessible.name: "On the stick's screen: " + App.screen.join(", ") }
                    ModeContour { Layout.alignment: Qt.AlignHCenter; selected: App.mode - 1; implicitHeight: 22; hud: true }
                }
                Device { side: 0 }
                // The time and date at Greenwich (they open Screen & clock), the screen's brightness, the calibration's
                // state, Calibrate, Demo and Program buttons.
                ColumnLayout {
                    id: side
                    readonly property int brightness: (App.revision, Math.max(0, Math.min(127, X52.get("mfd_brightness"))))
                    readonly property string calibration: (App.revision, X52.calibration().split("\n")[0] || "")
                    readonly property string calibrated: calibration === "" || calibration.startsWith("Not calibrated")
                                                         ? "Not calibrated yet." : calibration
                    property date now: new Date()
                    Timer { interval: 1000; running: true; repeat: true; onTriggered: side.now = new Date() }
                    Layout.preferredWidth: 232
                    Layout.fillWidth: false
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4
                    AbstractButton {
                        Layout.alignment: Qt.AlignHCenter
                        padding: 0
                        focusPolicy: Qt.StrongFocus
                        onClicked: App.open(3)
                        Accessible.name: "Open Screen & clock"
                        ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "Open Screen & clock"
                        contentItem: Row {
                            spacing: 6
                            Text { id: time; text: App.gmt(side.now, "HH:mm"); color: Look.hudGreen; font.family: Look.mono
                                   font.pixelSize: 24; font.bold: true }
                            Text { anchors.baseline: time.baseline; color: Look.secondary; font.family: Look.mono; font.pixelSize: 11
                                   text: "GMT · " + App.gmt(side.now, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][Math.max(0, Math.min(2, (App.revision, X52.get("date_format"))))]) }
                        }
                        background: null
                    }
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Icon { name: "master"; size: 13; colour: Look.hudGreen; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            width: 110; height: 5; radius: 2.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Qt.rgba(1, 1, 1, 0.14)
                            Rectangle { height: parent.height; radius: 2.5; width: parent.width * side.brightness / 127; color: Look.hudGreen }
                        }
                        Text { text: Math.floor(side.brightness * 100 / 127) + " %"; color: Look.secondary; font.family: Look.mono
                               font.pixelSize: 11 }
                        Accessible.role: Accessible.StaticText
                        Accessible.name: "Screen brightness " + Math.floor(side.brightness * 100 / 127) + " percent"
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; Layout.maximumWidth: 232; text: side.calibrated; color: Look.secondary
                           font.pixelSize: Look.small; elide: Text.ElideRight
                           HoverHandler { id: calHover }
                           ToolTip.visible: calHover.hovered; ToolTip.delay: 800; ToolTip.text: side.calibrated }
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        UiButton { small: true; text: "Calibrate..."; tip: "Calibrate the stick: guided, half a minute"
                                   onClicked: App.ui.openCalibration() }
                        DemoButton { small: true; implicitHeight: 20 }
                    }
                    UiButton { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 170; small: true; text: "Program buttons"
                               onClicked: App.open(6) }
                }
            }
        }

        // ---- The armament display
        ArmamentPanel { Layout.fillWidth: true; Layout.preferredHeight: home.weapons }

        // ---- Buttons, Lights, Alarms, Axes, Test
        RowLayout {
            Layout.preferredHeight: home.tiles
            spacing: home.gap
            HomeCountsCard { Layout.preferredWidth: home.column; Layout.fillHeight: true }
            HomeLampsCard { Layout.preferredWidth: home.lamps; Layout.fillHeight: true }
            HomeAlarmsCard { Layout.preferredWidth: home.column; Layout.fillHeight: true }
            // The stick's position and the other analog controls, small, with where each is in numbers. Pointing at
            // one tells its dead zone and expo.
            ControlCard {
                id: axesCard
                Layout.preferredWidth: home.column; Layout.fillHeight: true
                title: "Axes"; icon: Look.pageIcon(7)
                note: App.connected ? "" : "No stick"
                onOpenPage: App.open(7)
                function setting(name, axis) {
                    return name + ": dead zone " + (App.revision, App.get("axis_" + axis + "_deadzone")) + " %, expo "
                        + (App.revision, App.get("axis_" + axis + "_expo")) + " %"
                }
                // Where one of the stick's two directions is, in words: "Left 20 %", "L/R centre", or a dash without a stick.
                function said(value, both, low, high) {
                    if (value < 0) return both + " –"
                    const far = Math.round(Math.abs(value * 2 - 1) * 100)
                    return far === 0 ? both + " centre" : (value < 0.5 ? low : high) + " " + far + " %"
                }
                RowLayout {
                    anchors.fill: parent
                    spacing: 8
                    Column {
                        Layout.preferredWidth: 66
                        Layout.alignment: Qt.AlignTop
                        spacing: 1
                        StickPad { width: 58; height: 58; anchors.horizontalCenter: parent.horizontalCenter; colour: Look.hudGreen
                                   x0: home.percent(0x30); y0: home.percent(0x31) }
                        Item { width: 1; height: 2 }
                        Text { width: 66; horizontalAlignment: Text.AlignHCenter; text: axesCard.said(home.percent(0x30), "L/R", "Left", "Right")
                               color: Look.secondary; font.pixelSize: 10; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                        Text { width: 66; horizontalAlignment: Text.AlignHCenter; text: axesCard.said(home.percent(0x31), "F/B", "Fwd", "Back")
                               color: Look.secondary; font.pixelSize: 10; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8 }
                        HoverHandler { id: padHover }
                        ToolTip.visible: padHover.hovered; ToolTip.delay: 800
                        ToolTip.text: axesCard.setting("Left / right", "roll") + "\n" + axesCard.setting("Fwd / back", "pitch")
                    }
                    Column {
                        id: smallBars
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Repeater {
                            // The rotaries and the slider have no dead zone or expo.
                            model: [["Twist", 0x35, "Twist", "yaw"], ["Thr", 0x32, "Throttle", "throttle"], ["Rot 1", 0x33, "Rotary 1", ""],
                                    ["Rot 2", 0x34, "Rotary 2", ""], ["Slider", 0x36, "Slider", ""]]
                            Item {
                                id: smallBar
                                readonly property real value: home.percent(modelData[1])
                                width: smallBars.width
                                height: smallBars.height / 5
                                Text { id: barName; width: 38; anchors.verticalCenter: parent.verticalCenter; text: modelData[0]
                                       color: Look.text; font.pixelSize: Look.small }
                                Rectangle {
                                    anchors.left: barName.right; anchors.leftMargin: 5
                                    anchors.right: barFigure.left; anchors.rightMargin: 5
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 5; radius: 2.5
                                    color: Qt.rgba(1, 1, 1, 0.14)
                                    Rectangle { height: parent.height; radius: 2.5; color: Look.hudGreen
                                                width: smallBar.value < 0 ? 0 : Math.max(5, parent.width * smallBar.value) }
                                }
                                Text { id: barFigure; width: 24; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                       horizontalAlignment: Text.AlignRight; text: smallBar.value < 0 ? "–" : Math.floor(smallBar.value * 100)
                                       color: Look.secondary; font.pixelSize: Look.small; font.features: { "tnum": 1 } }
                                HoverHandler { id: barHover }
                                ToolTip.visible: barHover.hovered; ToolTip.delay: 800
                                ToolTip.text: modelData[3] === "" ? modelData[2] : axesCard.setting(modelData[2], modelData[3])
                                Accessible.role: Accessible.StaticText
                                Accessible.name: modelData[2]
                                Accessible.description: value < 0 ? "no stick" : Math.floor(value * 100) + " percent"
                            }
                        }
                    }
                }
            }
            HomeHeldCard { Layout.preferredWidth: home.column; Layout.fillHeight: true }
        }
    }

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
}
