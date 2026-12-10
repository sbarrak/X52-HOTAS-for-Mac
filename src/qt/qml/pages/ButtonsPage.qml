// Buttons: what each of the stick's buttons does, for every layer (ButtonsTab in main.swift). The glass skins show
// the picture or list on the left with its controls above and the editor on glass on the right; Classic the controls
// above and the two side by side.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import X52Native

Item {
    id: page
    readonly property bool glass: App.skin.layout === "glass" || App.skin.layout === "home"
    // How the parts are laid out: on glass, in Navigator's columns, beside Hangar's stage, or Classic's plain page.
    readonly property string mode: glass ? "stage" : App.skin.layout === "sidebar" ? "columns"
        : App.skin.layout === "workbench" ? "bench" : "plain"
    // Hangar has the picture on its stage, so its page is the list.
    readonly property bool pictures: App.skin.pictures && mode !== "bench"
    readonly property string numbersHelp: "The numbers are the usual X52 button numbers (JOY1 to JOY39 in Windows lists): 9 and 10 are toggle 1 up and down, 11 and 12 toggle 2, 13 and 14 toggle 3, 15 the trigger's second stage, 16 the mouse button, 17 to 19 the scroll wheel, 20 to 23 the stick's hat, 24 to 27 the throttle's hat, 40 to 43 the stick's main hat (POV 1, which the stick reports as a hat switch, not as buttons: a diagonal holds two), 44 to 47 the throttle's mouse nub (arrows), 48 to 51 the nub pushed all the way (Shift + arrows, a faster pan), 28 to 30 the mode dial, 31 the clutch."

    // The side shown follows the chosen button (from the list, search or the stick).
    Connections {
        target: App
        function onBtnChanged() {
            if (!Devices.places[App.side].some(p => p[0] === App.btn)) {
                const s = Devices.sideOf(App.btn)
                if (s >= 0) App.side = s
            }
        }
    }

    // ---- The parts, shared by the layouts
    component Warning: HelpLine {
        topic: "programming buttons"
        short: "Set each button you program here to Do nothing in X-Plane's Settings > Joystick."
        info: "To use the buttons here, start from a blank profile (New blank profile in the menu next to the profile picker), or import what X-Plane has on the stick's buttons into a new profile. Each button you program here must then be set to Do nothing in X-Plane's Settings > Joystick, or X-Plane and the plugin both act on it.\n\nSearches use X-Plane's own lists of commands and datarefs, so this works without X-Plane running. A button you program here must be set to Do nothing in X-Plane's Settings > Joystick."
    }
    component LayerPicker: Row {
        spacing: 8
        UiLabel { text: "Programming for"; color: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
        UiMenu {
            width: 150
            model: [0, 1, 2, 3, 4, 5, 6].map(l => X52.layer_name(l))
            currentIndex: App.btnLayer
            onActivated: i => App.btnLayer = i
            Accessible.name: "Programming for"
        }
    }
    component ShowPicker: UiSegmented {
        titles: ["Picture", "List"]
        current: App.pictureView ? 0 : 1
        onPicked: i => App.pictureView = i === 0
        Accessible.name: "Show buttons as"
    }
    component SidePicker: UiSegmented {
        titles: Devices.titles
        current: App.side
        onPicked: i => App.side = i
        Accessible.name: "Side"
    }
    component ImportButton: UiButton {
        text: "Import what X-Plane has..."
        onClicked: {
            const names = X52.xplane_profiles().split("\n").filter(s => s !== "")
            App.importFrom = names.length ? names[0] : ""
            App.importName = X52.import_suggest(App.importFrom)
            App.importNote = ""
            App.importOpen = true
        }
    }
    component ImportPanel: ColumnLayout {
        spacing: 6
        readonly property var names: X52.xplane_profiles().split("\n").filter(s => s !== "")
        RowLayout {
            spacing: 8
            UiLabel { text: "Import from"; Layout.preferredWidth: 80 }
            UiMenu {
                Layout.preferredWidth: 240
                model: parent.parent.names
                currentIndex: Math.max(0, parent.parent.names.indexOf(App.importFrom))
                onActivated: i => { App.importFrom = parent.parent.names[i]; App.importName = X52.import_suggest(App.importFrom) }
                Accessible.name: "Import from"
            }
        }
        RowLayout {
            spacing: 8
            UiLabel { text: "New profile"; Layout.preferredWidth: 80 }
            UiField {
                Layout.preferredWidth: 240
                placeholderText: "name"
                text: App.importName
                onTextEdited: App.importName = text
                Accessible.name: "New profile"
            }
            UiButton {
                text: "Create"
                onClicked: {
                    const n = X52.import_profile(App.importFrom, App.importName)
                    App.importNote = X52.import_message()
                    if (n >= 0) App.importOpen = false
                    App.tick()
                }
            }
            UiButton { text: "Cancel"; onClicked: { App.importOpen = false; App.importNote = "" } }
        }
        UiNote { text: "A new profile is made; existing profiles are never changed." }
    }
    component ButtonList: Rectangle {
        id: listBox
        color: "transparent"
        clip: true
        ListView {
            id: list
            anchors.fill: parent
            model: 51
            currentIndex: App.btn - 1
            activeFocusOnTab: true
            keyNavigationEnabled: false
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            Keys.onUpPressed: App.btn = Math.max(1, App.btn - 1)
            Keys.onDownPressed: App.btn = Math.min(51, App.btn + 1)
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
            ScrollBar.vertical: ScrollBar {}
            Accessible.role: Accessible.List
            Accessible.name: "Buttons"
            delegate: Rectangle {
                readonly property int b: index + 1
                readonly property bool sel: App.btn === b
                readonly property bool reserved: X52.button_reserved(b) !== 0
                width: list.width
                height: 26
                color: sel ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.25) : "transparent"
                border.color: sel && list.activeFocus ? Look.accent : "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6; anchors.rightMargin: 6
                    spacing: 8
                    ButtonLightDot { button: b }
                    UiLabel { text: b; color: Look.secondary; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 24 }
                    UiLabel { text: X52.button_name(b); elide: Text.ElideRight; Layout.preferredWidth: implicitWidth; Layout.minimumWidth: Math.min(implicitWidth, 60) }
                    UiLabel {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        text: reserved ? "reserved" : (App.revision, X52.bind_summary(b, App.btnLayer))
                        color: reserved ? Look.secondary : Look.green
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: { list.forceActiveFocus(); App.btn = b } }
                Accessible.role: Accessible.ListItem
                Accessible.name: b + " " + X52.button_name(b)
                Accessible.selected: sel
            }
        }
    }
    component PicturePane: ColumnLayout {
        spacing: 8
        ButtonPicture { Layout.fillWidth: true; Layout.fillHeight: true }
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 5
            Rectangle { width: 8; height: 8; radius: 4; color: Look.green; border.color: "black"; anchors.verticalCenter: parent.verticalCenter }
            UiNote { small: true; text: "Green dot: the button has an action here." }
        }
        UiNote { Layout.alignment: Qt.AlignHCenter; small: true; text: "Buttons without a number here are in the List." }
    }
    component Editor: ColumnLayout {
        id: editor
        readonly property int b: App.btn
        readonly property int l: App.btnLayer
        readonly property int rev: App.revision
        readonly property bool reserved: X52.button_reserved(b) !== 0
        spacing: 14
        ColumnLayout {
            visible: page.mode !== "plain"   // the big name everywhere but Classic
            spacing: 2
            RowLayout {
                spacing: 8
                Text { text: X52.button_name(editor.b); color: Look.text; font.pixelSize: 22; font.bold: true; Accessible.role: Accessible.Heading }
                Rectangle { visible: (editor.rev, X52.bind_exists(editor.b, editor.l)) !== 0; width: 10; height: 10; radius: 5; color: Look.green
                            Accessible.name: "Programmed" }
            }
            UiLabel { text: "Button " + editor.b + " · " + X52.layer_name(editor.l); color: Look.secondary }
        }
        UiHeading { visible: page.mode === "plain"; text: editor.b + "  " + X52.button_name(editor.b) + "  -  " + X52.layer_name(editor.l) }
        UiLabel {
            visible: editor.reserved
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Look.secondary
            text: "The mode dial, the pinkie switch and the clutch work as switches and cannot carry assignments."
        }
        ColumnLayout {
            visible: !editor.reserved
            Layout.fillWidth: true
            spacing: 14
            UiLabel {
                visible: (App.slowTick, X52.catalog_size(0)) === 0
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Look.orange
                text: "X-Plane's command list was not found (the X-Plane folder is shown at the bottom of the window). You can still type names by hand."
            }
            StepList { Layout.fillWidth: true; hold: 0; title: "When pressed" }
            Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
            // Basic shows these two only when the button already has something there, so nothing acts unseen.
            readonly property bool showHeld: App.advanced || (editor.rev, X52.step_count(editor.b, editor.l, 1)) > 0 || X52.bind_label(editor.b, editor.l, 1) !== ""
            readonly property bool showReleased: App.advanced || (editor.rev, X52.step_count(editor.b, editor.l, 2)) > 0
            StepList { visible: parent.showHeld; Layout.fillWidth: true; hold: 1; title: "When held longer than 0.4 s (optional)" }
            Rectangle { visible: parent.showHeld; Layout.fillWidth: true; height: 1; color: Look.hairline }
            StepList { visible: parent.showReleased; Layout.fillWidth: true; hold: 2; title: "When released (optional)" }
            Rectangle { visible: parent.showReleased; Layout.fillWidth: true; height: 1; color: Look.hairline }
            UiButton {
                text: "Clear this button in " + X52.layer_name(editor.l)
                enabled: (editor.rev, X52.bind_exists(editor.b, editor.l)) !== 0
                onClicked: {
                    const b = editor.b, l = editor.l
                    App.ui.confirm("Clear button " + b + " in " + X52.layer_name(l) + "?",
                                   "Its commands, keys and name on the screen are removed.", "Clear",
                                   () => { X52.bind_clear(b, l); App.tick() })
                }
            }
        }
    }

    // ---- Glass: the picture or list on the left, the editor on glass on the right
    Component {
        id: stageLayout
        RowLayout {
            spacing: 16
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8
                RowLayout {
                    visible: page.pictures
                    spacing: 10
                    ShowPicker {}
                    SidePicker { visible: App.pictureView && !App.clearOpen }
                    Item { Layout.fillWidth: true }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    LayerPicker {}
                    Item { Layout.fillWidth: true }
                    ImportButton { visible: !App.importOpen }
                }
                UiCard { visible: App.importOpen; Layout.fillWidth: true; ImportPanel {} }
                UiNote { visible: !App.importOpen && App.importNote !== ""; Layout.fillWidth: true; text: App.importNote }
                Warning {}
                Item {
                    visible: !App.clearOpen
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    PicturePane { anchors.fill: parent; visible: page.pictures && App.pictureView }
                    Rectangle {
                        anchors.fill: parent
                        visible: !(page.pictures && App.pictureView)
                        radius: 16
                        color: "transparent"
                        border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.09)
                        ButtonList { anchors.fill: parent; anchors.margins: 1; radius: 16 }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: App.clearOpen
                    ClearList { Layout.fillWidth: true; Layout.fillHeight: true; Layout.alignment: Qt.AlignTop }
                    InfoButton { visible: App.advanced && !App.clearOpen; topic: "button numbers"; info: page.numbersHelp; Layout.alignment: Qt.AlignTop }
                }
            }
            Item {
                Layout.preferredWidth: 420
                Layout.fillHeight: true
                RectangularShadow {
                    anchors.fill: editorGlass
                    radius: 24
                    blur: 36
                    offset.y: 8
                    color: Qt.rgba(0, 0, 0, 0.12)
                }
                GlassSurface {
                    id: editorGlass
                    anchors.fill: parent
                    cornerRadius: 24
                    clip: true
                    ScrollView {
                        anchors.fill: parent
                        contentWidth: availableWidth
                        Editor { x: 18; y: 18; width: parent.width - 36 }
                    }
                }
            }
        }
    }

    // ---- Classic: the controls above, the list or picture beside the editor
    Component {
        id: plainLayout
        ColumnLayout {
            spacing: 10
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: plainTop.implicitHeight + 16
                radius: 6
                color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.1)
                ColumnLayout {
                    id: plainTop
                    x: 8; y: 8
                    width: parent.width - 16
                    spacing: 6
                    Warning {}
                    ImportPanel { visible: App.importOpen }
                    ImportButton { visible: !App.importOpen }
                    UiNote { visible: App.importNote !== ""; Layout.fillWidth: true; text: App.importNote }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                LayerPicker {}
                Item { Layout.fillWidth: true }
                ShowPicker { visible: page.pictures }
            }
            RowLayout {
                visible: !App.clearOpen
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14
                ColumnLayout {
                    visible: page.pictures && App.pictureView
                    Layout.minimumWidth: 320
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    SidePicker { Layout.alignment: Qt.AlignHCenter }
                    PicturePane { Layout.fillWidth: true; Layout.fillHeight: true }
                }
                Rectangle {
                    visible: !(page.pictures && App.pictureView)
                    Layout.preferredWidth: 275
                    Layout.fillHeight: true
                    radius: 6
                    color: "transparent"
                    border.color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.25)
                    ButtonList { anchors.fill: parent; anchors.margins: 1 }
                }
                ScrollView {
                    Layout.minimumWidth: page.pictures ? 420 : 330
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: availableWidth
                    Editor { width: parent.width - 8 }
                }
            }
            ClearList { Layout.fillWidth: true; Layout.fillHeight: App.clearOpen }
            HelpLine { visible: App.advanced; topic: "button numbers"; short: "Button numbers"; info: page.numbersHelp }
        }
    }

    // ---- Navigator: the picture or list with its controls above, the editor in a column down the window's side
    Component {
        id: columnsLayout
        RowLayout {
            spacing: 0
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.rightMargin: 14
                Layout.bottomMargin: 12
                spacing: 8
                RowLayout {
                    visible: page.pictures
                    spacing: 10
                    ShowPicker {}
                    SidePicker { visible: App.pictureView && !App.clearOpen }
                    Item { Layout.fillWidth: true }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    LayerPicker {}
                    Item { Layout.fillWidth: true }
                    ImportButton { visible: !App.importOpen }
                }
                ImportPanel { visible: App.importOpen; Layout.fillWidth: true }
                UiNote { visible: !App.importOpen && App.importNote !== ""; Layout.fillWidth: true; text: App.importNote }
                Item {
                    visible: !App.clearOpen
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    PicturePane { anchors.fill: parent; visible: page.pictures && App.pictureView }
                    Rectangle {
                        anchors.fill: parent
                        visible: !(page.pictures && App.pictureView)
                        radius: 10
                        color: "transparent"
                        border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12)
                        ButtonList { anchors.fill: parent; anchors.margins: 1; radius: 10 }
                    }
                }
                Warning {}
                ClearList { Layout.fillWidth: true; Layout.fillHeight: App.clearOpen }
                HelpLine { visible: App.advanced; topic: "button numbers"; short: "Button numbers"; info: page.numbersHelp }
            }
            Rectangle { visible: !App.inspectorHidden; Layout.preferredWidth: 1; Layout.fillHeight: true; color: Look.hairline }
            Rectangle {
                visible: !App.inspectorHidden
                Layout.preferredWidth: 388
                Layout.fillHeight: true
                color: Qt.rgba(Look.card.r, Look.card.g, Look.card.b, 0.5)
                ScrollView {
                    anchors.fill: parent
                    contentWidth: availableWidth
                    Editor { x: 13; y: 13; width: parent.width - 26 }
                }
            }
        }
    }

    // ---- Hangar: the picture is on the window's stage, so the page is the list and the chosen button's editor
    Component {
        id: benchLayout
        ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                LayerPicker {}
                Item { Layout.fillWidth: true }
                ImportButton { visible: !App.importOpen }
            }
            ImportPanel { visible: App.importOpen; Layout.fillWidth: true }
            UiNote { visible: !App.importOpen && App.importNote !== ""; Layout.fillWidth: true; text: App.importNote }
            RowLayout {
                visible: !App.clearOpen
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                ButtonList { Layout.preferredWidth: 260; Layout.fillHeight: true; radius: 10 }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.045)
                    clip: true
                    ScrollView {
                        anchors.fill: parent
                        contentWidth: availableWidth
                        Editor { x: 14; y: 14; width: parent.width - 28 }
                    }
                }
            }
            Warning {}
            ClearList { Layout.fillWidth: true; Layout.fillHeight: App.clearOpen }
            HelpLine { visible: App.advanced; topic: "button numbers"; short: "Button numbers"; info: page.numbersHelp }
        }
    }

    Loader {
        anchors.fill: parent
        anchors.bottomMargin: page.mode === "stage" ? 4 : 0
        sourceComponent: page.mode === "stage" ? stageLayout : page.mode === "columns" ? columnsLayout
            : page.mode === "bench" ? benchLayout : plainLayout
    }
}
