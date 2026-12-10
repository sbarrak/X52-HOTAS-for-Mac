// The pages editor's own window: pages on the left, the selected page in the middle, the stick and the file on the
// right (PagesEditor in main.swift). While it is open the app asks X-Plane for the values the pages show.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Window {
    id: win
    width: Number(Host.setting("pagesWidth", 1320)); height: Number(Host.setting("pagesHeight", 760))
    minimumWidth: 1020; minimumHeight: 580
    title: "X52 Pro " + Host.version + ": Pages"
    color: Look.ground
    readonly property int sel: (App.revision, App.pageIndex(App.pageSel))
    readonly property bool glassPanes: App.skin.layout === "glass"

    function open() {
        App.pagesOpen = true
        X52.pages_watch(1)
        if (App.pageIndex(App.pageSel) < 0 && !App.pageSel.startsWith("#")) {
            const first = PageLists.outline()[0]
            App.pageSel = first ? X52.page_id(first[0]) : ""
        }
        App.tick(); App.sightChanged()
        show(); raise(); requestActivate()
    }
    onClosing: {
        Host.setSetting("pagesWidth", width); Host.setSetting("pagesHeight", height)
        App.pagesOpen = false
        X52.pages_watch(0)
    }
    // A profile picked here starts with no page chosen.
    Connections {
        target: App
        enabled: win.visible
        function onProfileSwitched() { App.pageSel = ""; App.pageNote = "" }
    }

    // The glass layout puts each pane on glass (SkinPane).
    component Pane: Item {
        default property alias content: inner.data
        Rectangle { anchors.fill: parent; visible: win.glassPanes; radius: 16
                    color: Look.dark ? Look.card : Qt.rgba(1, 1, 1, 0.72)
                    border.color: Look.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.1) }
        Item { id: inner; anchors.fill: parent; anchors.margins: win.glassPanes ? 12 : 0 }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            UiHeading { text: "Pages of the profile" }
            ProfilePicker { Layout.preferredWidth: 280 }
            Item { Layout.fillWidth: true }
            RestorePagesButton {}
        }
        StatusStrip { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14
            Pane {
                Layout.preferredWidth: 210 + (win.glassPanes ? 24 : 0)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    WheelList { Layout.fillWidth: true; Layout.fillHeight: true }
                    PageListButtons {}
                }
            }
            Rectangle { Layout.fillHeight: true; width: 1; color: Look.hairline }
            Pane {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Loader {
                    anchors.fill: parent
                    sourceComponent: App.pageSel.startsWith("#") ? builtin : win.sel >= 0 ? detail : none
                }
                Component { id: builtin; BuiltinDetail { token: App.pageSel.slice(1) } }
                Component { id: detail; PageDetail { page: win.sel } }
                Component { id: none; Item { UiLabel { color: Look.secondary
                    text: (App.revision, X52.page_count()) === 0 ? "Add a page to begin." : "Choose a page on the left." } } }
            }
            Rectangle { Layout.fillHeight: true; width: 1; color: Look.hairline }
            Pane {
                Layout.preferredWidth: 250 + (win.glassPanes ? 24 : 0)
                Layout.fillHeight: true
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 12
                    PagePreview {}
                    PageSource { Layout.fillWidth: true; Layout.fillHeight: true }
                }
            }
        }
    }
}
