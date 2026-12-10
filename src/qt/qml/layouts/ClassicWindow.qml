// Classic (ClassicWindow in skins.swift): the X52 Pro window as it has been. Search on top, a row of controls, the
// status, the page buttons, the open page in a frame, and X-Plane below. No Home page.
import QtQuick
import QtQuick.Layouts
import X52Native

Rectangle {
    color: Look.ground
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12
        SearchBar { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            z: 1
            PluginSwitch {}
            Rectangle { width: 1; height: 14; color: Look.hairline }
            StickStatus {}
            DemoButton {}
            Item { Layout.fillWidth: true }
            UndoDeleteButton {}
            UndoRedoButtons {}
            ViewSwitch {}
            ProfileControls {}
        }
        StatusStrip { Layout.fillWidth: true; pluginNote: true }
        TabStrip { Layout.fillWidth: true }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 8
            color: "transparent"
            border.color: Qt.rgba(Look.secondary.r, Look.secondary.g, Look.secondary.b, 0.25)
            PageContent {
                anchors.fill: parent
                anchors.margins: 14
            }
        }
        XPlaneFooter { Layout.fillWidth: true }
    }
    PageKeys {}
}
