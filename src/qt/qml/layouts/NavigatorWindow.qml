// Navigator (NavigatorWindow in navigator.swift): a full-height sidebar with a coloured symbol for every page, one
// bar across the top with the page's name and the tools, and the Buttons page's editor in a column of its own.
// The window keeps its own title bar here (the Mac's reaches up into it).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Rectangle {
    color: Look.ground
    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---- The sidebar
        Rectangle {
            Layout.preferredWidth: 238
            Layout.fillHeight: true
            z: 1
            color: Qt.rgba(Look.secondary.r, Look.secondary.g, Look.secondary.b, 0.08)
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 10; anchors.bottomMargin: 12
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.StyledText
                    text: "<b>X52 Pro</b><font color=\"" + Look.secondary + "\">  · " + App.skin.name + "</font>"
                    color: Look.text
                    font.pixelSize: 14
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                    Accessible.name: "X52 Pro, " + App.skin.name
                }
                ProfilePicker { Layout.fillWidth: true; z: 1 }
                SkinPageList { Layout.fillWidth: true; Layout.fillHeight: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                PluginSwitch {}
                StickStatus { Layout.fillWidth: true; clip: true }
                XPlaneFooter { Layout.fillWidth: true; stacked: true }
            }
        }
        Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Look.hairline }

        // ---- The bar and the page
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                Layout.leftMargin: 14; Layout.rightMargin: 14
                spacing: 10
                z: 1
                ColumnLayout {
                    spacing: 0
                    Layout.minimumWidth: 130
                    Text { text: App.pageTitle(App.shownPage); color: Look.text; font.pixelSize: 14; font.weight: Font.DemiBold
                           Accessible.role: Accessible.Heading }
                    Text { text: App.profileTitle(App.key); color: Look.secondary; font.pixelSize: Look.small
                           elide: Text.ElideMiddle; Layout.maximumWidth: 260 }
                }
                Item { Layout.fillWidth: true }
                UndoDeleteButton {}
                SearchBar { Layout.preferredWidth: 220; Layout.minimumWidth: 140; Layout.fillWidth: false }
                DemoButton {}
                UndoRedoButtons {}
                ViewSwitch {}
                ProfileMenu {}
                UiButton {
                    visible: App.tab === 6 && !App.overview
                    iconName: "sidebar"; implicitWidth: 34
                    onClicked: App.inspectorHidden = !App.inspectorHidden
                    tip: App.inspectorHidden ? "Show the button's editor" : "Hide the button's editor"
                    Accessible.name: "Button editor"
                    Accessible.description: App.inspectorHidden ? "Hidden" : "Shown"
                }
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
            ColumnLayout {
                // The Buttons page's editor column and Home's live column reach the window's edges.
                readonly property bool column: (App.tab === 6 && !App.overview) || App.liveHome
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 14
                Layout.topMargin: 10
                Layout.rightMargin: column ? 0 : 14
                Layout.bottomMargin: column ? 0 : 14
                spacing: 8
                // Home leaves out the ready-made notice and the like; an error still shows.
                StatusStrip {
                    visible: !App.liveHome || App.error !== ""
                    Layout.fillWidth: true
                    Layout.rightMargin: parent.column ? 14 : 0
                    pluginNote: true
                }
                PageContent { Layout.fillWidth: true; Layout.fillHeight: true }
            }
        }
    }
    PageKeys {}
}
