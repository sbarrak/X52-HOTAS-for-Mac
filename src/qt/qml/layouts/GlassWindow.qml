// Crystal, Frost and Glass Cockpit (GlassWindow in glass.swift): the page fills the window over a glow of its own
// colour, and what you steer with floats below it on glass: the status and plugin switch, a dock with the pages, the
// mode. The pages are the shared ones.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Item {
    id: glassWindow

    // ---- The ground: a quiet colour with a glow of the page's colour rising from behind the dock
    GlassBackdrop { anchors.fill: parent; tint: Look.pageTint(App.shownPage) }

    // The Military skin: the header on a strip of the head-up display's dark.
    Rectangle {
        visible: Look.military
        width: parent.width
        height: header.height + 18
        color: Qt.rgba(Look.hudPanel.r, Look.hudPanel.g, Look.hudPanel.b, Look.hudOpacity(Look.cover))
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ---- Header
        RowLayout {
            id: header
            Layout.fillWidth: true
            Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 9; Layout.bottomMargin: 9
            spacing: 12
            ColumnLayout {
                spacing: 1
                Layout.minimumWidth: App.liveHome ? 0 : 150
                Text { text: Look.military ? App.pageTitle(App.shownPage).toUpperCase() : App.pageTitle(App.shownPage)
                       color: Look.text; font.pixelSize: 14; font.weight: Font.DemiBold
                       font.family: Look.military ? Look.mono : Qt.application.font.family
                       Accessible.role: Accessible.Heading }
                Text { visible: !App.liveHome; text: App.profileTitle(App.key); color: Look.secondary; font.pixelSize: Look.small
                       elide: Text.ElideRight; Layout.maximumWidth: 220 }
            }
            ProfileControls { visible: App.liveHome; pickerWidth: 230 }
            Item { Layout.fillWidth: true }
            SearchBar {}
            UndoDeleteButton {}
            DemoButton {}
            UndoRedoButtons {}
            ViewSwitch {}
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }

        // ---- The page
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 10
            // The Military skin: a page lies on a panel of the head-up display (Home has its own panels); the margin
            // stays on Home too, so the page keeps its size when the panel comes or goes.
            HudSurface { anchors.fill: parent; visible: Look.military && !App.liveHome }
            SlidingPage {
                anchors.fill: parent
                anchors.margins: Look.military ? 10 : 0
                above: pageTop
            }
        }

        // ---- The bar below: status, the pages, the mode
        Item {
            Layout.fillWidth: true
            Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 8; Layout.bottomMargin: 14
            implicitHeight: 50
            GlassStatus { anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter }
            GlassDock { anchors.centerIn: parent }
            GlassMode { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
        }
    }

    // Above a page: its symbol, what it is for and the profile, and the status strip. Home has none (its own top shows
    // the profile).
    Component {
        id: pageTop
        ColumnLayout {
            spacing: 10
            readonly property int number: parent ? parent.page : App.shownPage
            readonly property bool home: number === -1 && App.skin.liveHome
            StatusStrip { Layout.fillWidth: true; visible: parent.home && App.error !== "" }
            RowLayout {
                visible: !parent.home
                Layout.fillWidth: true
                spacing: 10
                Icon { name: Look.pageIcon(parent.parent.number); size: 18; colour: Look.pageTint(parent.parent.number) }
                Text { text: Look.pageSubtitle(parent.parent.number); color: Look.secondary; font.pixelSize: 15; elide: Text.ElideRight
                       Layout.fillWidth: true }
                UiButton {
                    visible: parent.parent.number === 7 || parent.parent.number === 4
                    text: "Calibrate stick..."; iconName: "scope"
                    onClicked: App.ui.openCalibration()
                }
                ProfileControls { pickerWidth: 240 }
            }
            StatusStrip { visible: !parent.home; Layout.fillWidth: true; pluginNote: true }
        }
    }

    PageKeys {}
}
