// Home Base's board (HomeBoard in home.swift): the profile and tools on top, the stick and throttle on a dark stage
// with the stick's screen and mode, the plugin's switch and the state, and a tile for every page with a small
// picture of it. The tiles are Tab stops; the arrows move between them.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import X52Native

Flickable {
    id: board
    readonly property int columns: 5
    readonly property int mode: Math.max(1, Math.min(3, App.mode))
    // The pages but Skins (it has its button above), then the calibration (-2).
    readonly property var items: App.visibleTabs(App.advanced).map(t => t[0]).filter(p => p !== 9).concat([-2])
    readonly property int programmed: {
        App.revision
        let n = 0
        for (let b = 1; b <= 51; ++b) if (X52.bind_summary(b, mode) !== "") ++n
        return n
    }
    readonly property string shortcutPrefix: Qt.platform.os === "osx" ? "⌘" : "Ctrl+"
    contentHeight: Math.max(height, column.implicitHeight + 32)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}

    ColumnLayout {
        id: column
        width: Math.min(1180, board.width) - 56
        x: (board.width - width) / 2
        // In the middle of the window, across and down.
        y: Math.max(16, (board.contentHeight - implicitHeight) / 2)
        spacing: 14

        // ---- The top line
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            z: 1
            Text { text: "X52 Pro"; color: Look.text; font.pixelSize: 30; font.bold: true; Accessible.role: Accessible.Heading }
            ProfileControls { pickerWidth: Math.max(180, Math.min(240, board.width - 900)) }
            Item { Layout.fillWidth: true; Layout.minimumWidth: 8 }
            SearchBar { Layout.preferredWidth: Math.max(180, Math.min(300, board.width - 900)) }
            UndoDeleteButton {}
            UndoRedoButtons {}
            ViewSwitch {}
            UiButton {
                readonly property int position: App.visibleTabs(App.advanced).findIndex(t => t[0] === 9)
                text: "Skins"; iconName: "skins"
                tip: position >= 0 && position < 10 ? "Skins (Ctrl+" + ((position + 1) % 10) + ")" : "Skins"
                onClicked: App.open(9)
            }
        }
        StatusStrip { Layout.fillWidth: true; pluginNote: true }

        // ---- The stage and the state
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 250
            spacing: 14
            Rectangle {
                id: hero
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 24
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
                        GradientStop { position: 0.35; color: "transparent" }
                        GradientStop { position: 1; color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.30) }
                    }
                    opacity: 0.9
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8
                    Device { side: 1 }
                    ColumnLayout {
                        Layout.fillWidth: false
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 10
                        Text { Layout.alignment: Qt.AlignHCenter; text: "YOUR X52 PRO"; color: Qt.rgba(1, 1, 1, 0.55)
                               font.pixelSize: Look.small; font.weight: Font.DemiBold; font.letterSpacing: 1.4 }
                        StickScreen { Layout.alignment: Qt.AlignHCenter; lines: App.screen
                                      Accessible.name: "On the stick's screen: " + App.screen.join(", ") }
                        ModeContour { Layout.alignment: Qt.AlignHCenter; selected: App.mode - 1 }
                        UiButton { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 180; implicitHeight: 30
                                   prominent: true; text: "Program buttons"; onClicked: App.open(6) }
                    }
                    Device { side: 0 }
                }
            }
            HomeGroup {
                Layout.preferredWidth: 290
                Layout.fillHeight: true
                radius: 24
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 16
                    spacing: 12
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        spacing: 14
                        PowerButton {}
                        ColumnLayout {
                            spacing: 1
                            Layout.fillWidth: true
                            Text { text: App.pluginEnabled ? "Plugin on" : "Plugin off"; color: Look.text; font.pixelSize: 17; font.bold: true }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: App.xplane === "" ? "X-Plane 12 not found" : App.pluginState === 2 ? "Installed in X-Plane 12"
                                    : App.pluginState === 1 ? "Out of date in X-Plane 12" : "Not installed in X-Plane 12"
                                color: App.xplane !== "" && App.pluginState === 2 ? Look.secondary : Look.orange
                                font.pixelSize: Look.callout
                            }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                    StickStatus { Layout.fillWidth: true; clip: true }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "On the stick"; color: Look.secondary; font.pixelSize: Look.callout }
                        Item { Layout.fillWidth: true }
                        DemoButton {}
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Buttons programmed"; color: Look.secondary; font.pixelSize: Look.callout }
                        Item { Layout.fillWidth: true }
                        Text { text: board.programmed + " in Mode " + board.mode; color: Look.text; font.pixelSize: Look.callout }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }

        // ---- The tiles
        GridLayout {
            id: tiles
            Layout.fillWidth: true
            columns: board.columns
            columnSpacing: 14
            rowSpacing: 14
            Repeater {
                id: tileRepeater
                model: board.items
                Tile { page: modelData; place: index }
            }
        }
        XPlaneFooter { Layout.fillWidth: true; compact: true }
    }

    // ---- Parts
    component Device: MouseArea {
        property int side
        Layout.fillWidth: true
        Layout.fillHeight: true
        cursorShape: Qt.PointingHandCursor
        onClicked: App.open(6)
        hoverEnabled: true
        ToolTip.visible: containsMouse; ToolTip.delay: 800; ToolTip.text: "Program the buttons"
        DevicePhoto {
            id: photo
            anchors.fill: parent
            side: parent.side
            visible: false
        }
        MultiEffect {
            anchors.fill: photo
            source: photo
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.5)
            shadowBlur: 0.7
            shadowVerticalOffset: 8
        }
    }

    // The plugin's switch on the board: one large round button, green when the plugin is on and red when it is off.
    component PowerButton: AbstractButton {
        id: power
        readonly property color colour: App.pluginEnabled ? Look.green : Look.red
        implicitWidth: 70; implicitHeight: 70
        focusPolicy: Qt.StrongFocus
        onClicked: { X52.set_plugin_enabled(App.pluginEnabled ? 0 : 1); App.tick() }
        Accessible.name: "X-Plane plugin"
        Accessible.description: App.pluginEnabled ? "On" : "Off"
        ToolTip.visible: hovered; ToolTip.delay: 800
        ToolTip.text: "Switches the X-Plane plugin on or off. Off: the plugin does nothing in X-Plane, and X-Plane's own Joystick settings are in charge. Takes effect within a second and is kept until you switch it back on."
        background: Item {
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: 3
                border.color: power.visualFocus ? Look.accent : Qt.rgba(power.colour.r, power.colour.g, power.colour.b, 0.35)
            }
            Rectangle {
                anchors.centerIn: parent
                width: 62; height: 62; radius: 31
                color: power.colour
                border.color: Qt.rgba(1, 1, 1, 0.35)
                opacity: power.down ? 0.8 : 1
                layer.enabled: true
                layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(power.colour.r, power.colour.g, power.colour.b, 0.45)
                                            shadowBlur: App.pluginEnabled ? 0.6 : 0.2; shadowVerticalOffset: 2 }
            }
        }
        contentItem: Item { Icon { anchors.centerIn: parent; name: "power"; size: 28; colour: "white" } }
    }

    // A page's tile: its badge, name and key, and a small picture of it from the profile and the stick.
    component Tile: AbstractButton {
        id: tile
        property int page
        property int place
        readonly property int position: App.visibleTabs(App.advanced).findIndex(t => t[0] === page)
        readonly property string title: page === -2 ? "Calibrate stick" : App.pageTitle(page)
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 124
        focusPolicy: Qt.StrongFocus
        padding: 12
        onClicked: page === -2 ? App.ui.openCalibration() : App.open(page)
        function move(d) {
            const to = place + d
            if (to >= 0 && to < board.items.length) tileRepeater.itemAt(to).forceActiveFocus()
        }
        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        Keys.onUpPressed: move(-board.columns)
        Keys.onDownPressed: move(board.columns)
        Keys.onReturnPressed: clicked()
        Keys.onSpacePressed: clicked()
        Accessible.name: title
        ToolTip.visible: hovered; ToolTip.delay: 800
        ToolTip.text: position >= 0 && position < 10 ? title + " (Ctrl+" + ((position + 1) % 10) + ")" : title
        background: Item {
            RectangularShadow { anchors.fill: card; radius: 18; blur: 16; offset.y: 2; color: Qt.rgba(0, 0, 0, 0.06) }
            Rectangle {
                id: card
                anchors.fill: parent
                radius: 18
                color: Look.card
                border.width: tile.activeFocus ? 2 : 1
                border.color: tile.activeFocus ? Look.accent : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.07)
            }
        }
        contentItem: ColumnLayout {
            spacing: 9
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                PageBadge { symbol: tile.page === -2 ? "scope" : Look.pageIcon(tile.page); colour: Look.accent }
                Text { Layout.fillWidth: true; text: tile.title; color: Look.text; font.pixelSize: 14; font.weight: Font.DemiBold
                       elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
                Text { visible: tile.position >= 0 && tile.position < 9; text: board.shortcutPrefix + (tile.position + 1)
                       color: Qt.rgba(Look.secondary.r, Look.secondary.g, Look.secondary.b, 0.6); font.pixelSize: Look.small }
            }
            Loader {
                Layout.fillWidth: true
                sourceComponent: tile.page === 6 ? buttonsPreview : tile.page === 0 ? lightsPreview : tile.page === 1 ? rulesPreview
                    : tile.page === 2 ? alarmsPreview : tile.page === 3 ? screenPreview : tile.page === 8 ? pagesPreview
                    : tile.page === 5 ? masterPreview : tile.page === 7 ? axesPreview : tile.page === 4 ? testPreview : calibratePreview
            }
            Item { Layout.fillHeight: true }
        }
    }
    component Caption: Text { color: Look.secondary; font.pixelSize: Look.callout; wrapMode: Text.Wrap; maximumLineCount: 2
                              elide: Text.ElideRight; Layout.fillWidth: true }
    component Strong: Text { color: Look.text; font.pixelSize: Look.callout; font.weight: Font.DemiBold; elide: Text.ElideRight
                             Layout.fillWidth: true }
    component Bar: Rectangle {
        property real value: 0
        height: 4; radius: 2
        color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.1)
        Rectangle { height: parent.height; radius: 2; width: parent.width * Math.max(0, Math.min(1, parent.value)); color: Look.accent }
    }

    Component {
        id: buttonsPreview
        ColumnLayout {
            spacing: 6
            Row {
                spacing: 5
                Text { id: count; text: board.programmed; color: Look.accent; font.pixelSize: 28; font.bold: true }
                Text { text: "of 51 · Mode " + board.mode; color: Look.secondary; font.pixelSize: Look.callout; anchors.baseline: count.baseline }
            }
            Bar { Layout.fillWidth: true; value: board.programmed / 51 }
        }
    }
    Component {
        id: lightsPreview
        ColumnLayout {
            spacing: 9
            readonly property int count: X52.led_count()
            Row {
                spacing: 4
                Repeater {
                    model: parent.parent.count
                    Rectangle { width: 9; height: 9; radius: 4.5
                                color: [Qt.rgba(0.5, 0.5, 0.5, 0.35), Look.green, Look.orange, Look.red][Math.max(0, Math.min(3, (App.revision, App.led(board.mode, index))))] }
                }
            }
            Caption { text: parent.count + " lights, Mode " + board.mode }
        }
    }
    Component {
        id: rulesPreview
        ColumnLayout {
            spacing: 4
            readonly property int count: (App.revision, X52.rule_count())
            Strong { text: App.plural(parent.count, "rule") }
            Caption { visible: parent.count > 0; elide: Text.ElideMiddle; maximumLineCount: 1; wrapMode: Text.NoWrap
                      text: parent.count > 0 ? (App.revision, X52.led_title(X52.rule_led(0)) + ": " + Rules.summary(0, 0)) : "" }
        }
    }
    Component {
        id: alarmsPreview
        ColumnLayout {
            spacing: 4
            readonly property int count: (App.revision, X52.alarm_count())
            Caption { visible: parent.count === 0; text: "No alarms yet" }
            Repeater {
                model: Math.min(parent.count, 3)
                RowLayout {
                    spacing: 6
                    Rectangle { width: 8; height: 8; radius: 4
                                color: [Look.gray, Look.green, Look.orange, Look.red][Math.max(0, Math.min(3, X52.alarm_color(index)))] }
                    Strong { text: X52.alarm_name(index) }
                }
            }
        }
    }
    Component {
        id: screenPreview
        Rectangle {
            implicitHeight: lines.implicitHeight + 12
            radius: 6
            color: Qt.rgba(0, 0, 0, 0.85)
            Column {
                id: lines
                x: 6; y: 6
                spacing: 1
                Repeater {
                    model: 3
                    Text { text: index < App.screen.length && App.screen[index] !== "" ? App.screen[index] : " "
                           color: Qt.rgba(0.4, 0.95, 0.5, 1); font.family: Look.mono; font.pixelSize: Look.small }
                }
            }
        }
    }
    Component {
        id: pagesPreview
        ColumnLayout {
            spacing: 4
            Strong { text: (App.revision, App.plural(X52.page_count(), "page")) + " of your own" }
            Caption { text: (App.revision, X52.wheel_entries().split("\n").map(l => l.split("\t")).filter(f => f.length === 4 && f[2] !== "1").length)
                            + " on the left wheel" }
        }
    }
    Component {
        id: masterPreview
        ColumnLayout {
            spacing: 8
            readonly property int bright: (App.revision, Math.max(0, Math.min(127, App.get("mfd_brightness"))))
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Icon { name: "master"; size: 14; colour: Look.accent }
                Bar { Layout.fillWidth: true; value: parent.parent.bright / 127 }
                Text { text: Math.floor(parent.parent.bright * 100 / 127) + " %"; color: Look.secondary; font.pixelSize: Look.callout
                       font.features: { "tnum": 1 } }
            }
            Caption { text: (App.revision, X52.trg_ref(2, 0, 0)) === "" ? "Screen always on" : "Screen follows a dataref" }
        }
    }
    Component {
        id: axesPreview
        ColumnLayout {
            spacing: 4
            readonly property int dead: (App.revision, App.get("axis_roll_deadzone"))
            readonly property int expo: (App.revision, App.get("axis_roll_expo"))
            // The shape of the axis's response, as on the Axes page.
            Canvas {
                id: curve
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                readonly property real dead: parent.dead / 100
                readonly property real expo: parent.expo / 100
                readonly property color accent: Look.accent
                readonly property color line: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12)
                onDeadChanged: requestPaint()
                onExpoChanged: requestPaint()
                onAccentChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"), w = width, h = height
                    c.reset()
                    c.strokeStyle = line; c.lineWidth = 1
                    c.beginPath(); c.moveTo(0, h / 2); c.lineTo(w, h / 2); c.moveTo(w / 2, 0); c.lineTo(w / 2, h); c.stroke()
                    c.strokeStyle = accent; c.lineWidth = 2.2; c.lineCap = "round"; c.lineJoin = "round"
                    c.beginPath()
                    for (let i = 0; i <= 60; ++i) {
                        const x = -1 + 2 * i / 60
                        let y = 0
                        if (Math.abs(x) > dead && dead < 1) {
                            const t = (Math.abs(x) - dead) / (1 - dead)
                            y = expo * t * t * t + (1 - expo) * t
                        }
                        if (x < 0) y = -y
                        const px = (x + 1) / 2 * w, py = (1 - (y + 1) / 2) * h
                        if (i === 0) c.moveTo(px, py); else c.lineTo(px, py)
                    }
                    c.stroke()
                }
                Accessible.ignored: true
            }
            Caption { maximumLineCount: 1; text: "Dead zone " + parent.dead + " % · expo " + parent.expo + " %"
                      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
        }
    }
    Component {
        id: testPreview
        ColumnLayout {
            spacing: 4
            Caption { text: "Held now" }
            Strong { text: App.held === "" ? "Nothing" : App.held }
            Caption { maximumLineCount: 1; text: "Write on the screen, try alarms"; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
        }
    }
    Component {
        id: calibratePreview
        ColumnLayout {
            spacing: 8
            readonly property string status: (App.revision, X52.calibration().split("\n")[0] || "")
            Caption { text: parent.status === "" || parent.status.startsWith("Not calibrated") ? "Not calibrated yet." : parent.status }
            Rectangle {
                implicitWidth: guided.implicitWidth + 20
                implicitHeight: guided.implicitHeight + 6
                radius: height / 2
                color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.15)
                Text { id: guided; anchors.centerIn: parent; text: "Guided, half a minute"; color: Look.accent
                       font.pixelSize: Look.callout; font.weight: Font.DemiBold }
            }
        }
    }
}
