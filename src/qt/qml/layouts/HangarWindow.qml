// Hangar (HangarWindow in hangar.swift): dark graphite and the amber of the stick's lights. The stick or throttle is
// always on stage, with the screen and the chosen button below it; the groups beside it hold every page (and Skins).
// The window keeps its own title bar here (the Mac's reaches up into it).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Shapes
import X52Native

Rectangle {
    id: hangar
    color: Look.ground

    // The pages by what is being done. A bay with several shows them in a second row.
    readonly property var bays: [["Home", "home", [-1]], ["Assign", "buttons", [6]], ["Lights", "lights", [0, 1, 2]],
                                 ["Display", "display", [3, 8, 5]], ["Axes", "axes", [7]], ["Test", "test", [4]],
                                 ["Skins", "skins", [9]]]
    readonly property var tabs: App.visibleTabs(App.advanced)
    function pagesOf(bay) { return bay[2].filter(id => id === -1 || tabs.some(t => t[0] === id)) }
    readonly property var shownBays: bays.filter(b => pagesOf(b).length > 0)
    readonly property int bayNow: Math.max(0, shownBays.findIndex(b => b[2].indexOf(App.shownPage) >= 0))
    function stepBay(d) {
        const to = Math.max(0, Math.min(shownBays.length - 1, bayNow + d))
        if (to !== bayNow) App.open(pagesOf(shownBays[to])[0])
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ---- The bar on top
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            z: 1
            color: Look.card
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14; anchors.rightMargin: 14
                spacing: 10
                Image { source: "qrc:/qt/qml/X52Pro/icons/app.png"; sourceSize: Qt.size(56, 56); Layout.preferredWidth: 28
                        Layout.preferredHeight: 28; Accessible.ignored: true }
                Text { text: "X52 Pro"; color: Look.text; font.pixelSize: 14; font.weight: Font.DemiBold
                       Accessible.role: Accessible.Heading }
                Text { text: "· " + App.skin.name; color: Look.secondary; font.pixelSize: 14; font.weight: Font.DemiBold }
                ProfilePicker { Layout.preferredWidth: Math.max(160, Math.min(210, hangar.width - 960)) }
                ProfileMenu {}
                UndoRedoButtons {}
                UndoDeleteButton {}
                Item { Layout.fillWidth: true }
                SearchBar { Layout.preferredWidth: 220; Layout.minimumWidth: 140; Layout.fillWidth: false }
                StickStatus { Layout.maximumWidth: 210; clip: true }
                DemoButton {}
                PluginSwitch {}
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            // The pages need 860; what is more than that goes to the stage, up to a point.
            Stage { Layout.preferredWidth: Math.min(500, Math.max(360, hangar.width - 860)); Layout.fillWidth: false; Layout.fillHeight: true }
            Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Look.hairline }

            // ---- The bays and the page
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Look.card
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 12; Layout.bottomMargin: 10
                        spacing: 6
                        Row {
                            id: pills
                            spacing: 6
                            activeFocusOnTab: true
                            Keys.onLeftPressed: hangar.stepBay(-1)
                            Keys.onRightPressed: hangar.stepBay(1)
                            Accessible.role: Accessible.PageTabList
                            Accessible.name: "Pages"
                            Repeater {
                                model: hangar.shownBays
                                AbstractButton {
                                    id: pill
                                    readonly property bool on: index === hangar.bayNow
                                    readonly property var pages: hangar.pagesOf(modelData)
                                    implicitHeight: 30
                                    implicitWidth: pillRow.implicitWidth + 24
                                    focusPolicy: Qt.NoFocus
                                    onClicked: App.open(pages[0])
                                    Accessible.role: Accessible.PageTab
                                    Accessible.name: modelData[0]
                                    Accessible.selected: on
                                    Accessible.onPressAction: App.open(pages[0])
                                    Accessible.onToggleAction: App.open(pages[0])
                                    ToolTip.visible: hovered; ToolTip.delay: 800
                                    ToolTip.text: modelData[0] === "Home" ? "Home (Ctrl+[)" : pages.map(p => App.pageTitle(p)).join(", ")
                                    background: Rectangle {
                                        radius: 15
                                        color: pill.on ? Look.accent : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.07)
                                        border.color: Look.text
                                        border.width: pill.on && pills.activeFocus ? 2 : 0
                                    }
                                    contentItem: Item {
                                        Row {
                                            id: pillRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Icon { name: modelData[1]; size: 14; anchors.verticalCenter: parent.verticalCenter
                                                   colour: pill.on ? Look.onAccent : Look.text }
                                            Text { text: modelData[0]; anchors.verticalCenter: parent.verticalCenter
                                                   color: pill.on ? Look.onAccent : Look.text; font.pixelSize: Look.body
                                                   font.weight: pill.on ? Font.DemiBold : Font.Normal }
                                        }
                                    }
                                }
                            }
                        }
                        Item { Layout.fillWidth: true; Layout.minimumWidth: 6 }
                        ViewSwitch {}
                    }
                    UiSegmented {
                        readonly property var pages: hangar.pagesOf(hangar.shownBays[hangar.bayNow] || hangar.bays[1])
                        visible: pages.length > 1
                        Layout.leftMargin: 16; Layout.bottomMargin: 10
                        titles: pages.map(p => p === 0 ? "Colours" : App.pageTitle(p))
                        current: Math.max(0, pages.indexOf(App.tab))
                        onPicked: i => App.open(pages[i])
                        Accessible.name: "Page"
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 12; Layout.bottomMargin: 12
                        spacing: 8
                        // Home leaves out the ready-made notice and the like; an error still shows.
                        StatusStrip { visible: !App.liveHome || App.error !== ""; Layout.fillWidth: true; pluginNote: true }
                        PageContent { Layout.fillWidth: true; Layout.fillHeight: true }
                    }
                }
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: footer.implicitHeight + 16
            color: Look.card
            XPlaneFooter { id: footer; line: true; x: 16; y: 8; width: parent.width - 32 }
        }
    }
    PageKeys {}

    // ---- The stage: the stick or throttle with its numbered buttons, and what the stick shows now
    component Stage: ColumnLayout {
        id: stage
        spacing: 10
        readonly property int button: App.btn
        readonly property int chosenLayer: App.btnLayer
        readonly property string action: (App.revision, X52.bind_summary(button, chosenLayer))
        Connections {
            target: App
            // The side shown follows the chosen button, and on Home the control just pressed.
            function onBtnChanged() {
                if (!Devices.places[App.side].some(p => p[0] === App.btn)) {
                    const s = Devices.sideOf(App.btn)
                    if (s >= 0) App.side = s
                }
            }
            function onPressedAtChanged() {
                if (App.liveHome && !Devices.places[App.side].some(p => p[0] === App.pressed)) {
                    const s = Devices.sideOf(App.pressed)
                    if (s >= 0) App.side = s
                }
            }
            // The screen and what dims it are on the throttle.
            function onTabChanged() { if (App.tab === 3 || App.tab === 5) App.side = 1 }
        }
        UiSegmented {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 12
            titles: Devices.titles
            current: App.side
            onPicked: i => App.side = i
            Accessible.name: "Side"
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 14; Layout.rightMargin: 14
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.09)
                    strokeWidth: 1
                    fillGradient: RadialGradient {
                        centerX: stageBox.width / 2; centerY: stageBox.height / 2
                        focalX: centerX; focalY: centerY
                        centerRadius: 420; focalRadius: 20
                        GradientStop { position: 0; color: Look.dark ? Qt.rgba(0.20, 0.21, 0.25, 1) : Qt.rgba(0.99, 0.99, 0.99, 1) }
                        GradientStop { position: 1; color: Look.dark ? Qt.rgba(0.07, 0.075, 0.09, 1) : Qt.rgba(0.89, 0.89, 0.89, 1) }
                    }
                    PathRectangle { x: 0.5; y: 0.5; width: stageBox.width - 1; height: stageBox.height - 1; radius: 22 }
                }
            }
            Item { id: stageBox; anchors.fill: parent }
            ButtonPicture { anchors.fill: parent; anchors.margins: 8; side: App.side; onPicked: App.open(6) }
        }
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            Rectangle { width: 8; height: 8; radius: 4; color: Look.green; border.color: "black"; anchors.verticalCenter: parent.verticalCenter }
            UiNote { small: true; text: "Green dot: the button has an action here." }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.bottomMargin: 12
            spacing: 12
            Item { visible: App.liveHome; Layout.fillWidth: true }   // on Home the screen stands alone, centred
            StickScreen { lines: App.screen; Accessible.name: "On the stick's screen: " + App.screen.join(", ") }
            // Home says what the button does in every mode, beside the stage.
            ColumnLayout {
                visible: !App.liveHome
                Layout.fillWidth: true
                spacing: 2
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: X52.button_name(stage.button); color: Look.text
                       font.pixelSize: 17; font.weight: Font.DemiBold }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: "Button " + stage.button + " · " + X52.layer_name(stage.chosenLayer)
                       color: Look.secondary; font.pixelSize: Look.callout }
                Text { Layout.fillWidth: true; elide: Text.ElideRight; text: stage.action === "" ? "No action" : stage.action
                       color: stage.action === "" ? Look.secondary : Look.accent; font.pixelSize: Look.callout }
                Accessible.role: Accessible.StaticText
                Accessible.name: X52.button_name(stage.button) + ", button " + stage.button + ": " + (stage.action === "" ? "no action" : stage.action)
            }
            Item { visible: App.liveHome; Layout.fillWidth: true }
        }
    }
}
