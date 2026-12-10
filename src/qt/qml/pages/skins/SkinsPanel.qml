// The skins: appearance, see-through, a card for each skin, and the skins folder (SkinsTab in skins.swift). The
// cards are one Tab stop: the arrows move over them, Space or Return chooses (a choice changes the whole window,
// so the arrows only point).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ScrollView {
    id: panel
    contentWidth: availableWidth
    readonly property int columns: 4
    property string cursor: ""
    property bool cursorShown: false
    Component.onCompleted: App.reloadSkins()
    function point(by) {
        cursorShown = true
        let from = App.skins.findIndex(s => s.folder === cursor)
        if (from < 0) from = App.skins.findIndex(s => s.folder === App.skin.folder)
        if (from < 0) return
        const to = from + by
        if (to >= 0 && to < App.skins.length) cursor = App.skins[to].folder
    }

    ColumnLayout {
        width: panel.availableWidth
        spacing: 12
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary
                  text: "A skin changes how the window looks. Every skin has the same pages, and your profiles stay as they are." }
        UiLabel { visible: App.skinNotice !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.orange; text: App.skinNotice }
        AppearanceChooser {}
        // Its room stays when it is not shown, so the cards below do not jump when a see-through skin is chosen.
        RowLayout {
            readonly property bool shown: App.skin.seeThrough !== "" || App.skin.military
            opacity: shown ? 1 : 0
            enabled: shown
            spacing: 14
            UiHeading { text: "See-through" }
            UiSlider { Layout.preferredWidth: 240; from: 0; to: 70; stepSize: 5; value: App.seeThrough
                       onMoved: App.chooseSeeThrough(Math.round(value)); Accessible.name: "See-through"
                       ToolTip.visible: hovered; ToolTip.delay: 800; ToolTip.text: "How much of what is behind shows through" }
            UiLabel { text: App.seeThrough + " %"; Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight; font.features: { "tnum": 1 } }
        }
        // Four in a row in every skin, so each keeps its place wherever the skin puts its menu.
        FocusScope {
            id: grid
            Layout.fillWidth: true
            implicitHeight: cards.implicitHeight
            activeFocusOnTab: true
            onActiveFocusChanged: if (activeFocus) panel.cursor = App.skin.folder; else panel.cursorShown = false
            Keys.onLeftPressed: panel.point(-1)
            Keys.onRightPressed: panel.point(1)
            Keys.onUpPressed: panel.point(-panel.columns)
            Keys.onDownPressed: panel.point(panel.columns)
            function choose() {
                panel.cursorShown = true
                const at = App.skins.find(s => s.folder === panel.cursor)
                if (at && at.error === "") App.chooseSkin(at.folder)
            }
            Keys.onSpacePressed: choose()
            Keys.onReturnPressed: choose()
            Keys.onTabPressed: event => { panel.cursorShown = true; event.accepted = false }
            GridLayout {
                id: cards
                width: parent.width
                columns: panel.columns
                columnSpacing: 12
                rowSpacing: 12
                Repeater {
                    model: App.skins
                    SkinCard {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 150
                        Layout.maximumWidth: 240
                        skin: modelData
                        pointed: grid.activeFocus && panel.cursorShown && panel.cursor === modelData.folder
                        // A click puts the arrow keys' place on the chosen card and hides its outline until the keys are used.
                        onClicked: { panel.cursor = modelData.folder; panel.cursorShown = false; App.chooseSkin(modelData.folder) }
                    }
                }
            }
        }
        RowLayout {
            spacing: 8
            UiButton { text: "Open skins folder"; onClicked: App.openSkinsFolder() }
            UiButton { text: "Read the folder again"; onClicked: App.reloadSkins() }
            UiButton { visible: App.skins.length < 2; text: "Install the skins..."; onClicked: App.ui.openSetup() }
        }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary; font.pixelSize: Look.callout
                  text: "To make a skin of your own, copy a folder in Skins under a new name and edit its skin.txt. The " + (Look.computer === "Mac" ? "menu bar" : "tray") + " icon's menu can always go back to Classic." }
    }
}
