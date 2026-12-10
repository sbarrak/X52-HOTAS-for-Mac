// What the editor writes in the profile file, read back after every change (PageSource).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: ps
    readonly property string path: App.folder + "/" + App.key + ".x52"
    readonly property string source: (App.revision, X52.pages_source())
    spacing: 4
    RowLayout {
        Layout.fillWidth: true
        UiLabel { text: "In the profile file"; color: Look.secondary }
        Item { Layout.fillWidth: true }
        UiButton { small: true; text: "Show file"; onClicked: Host.showFile(ps.path) }
    }
    UiLabel { Layout.fillWidth: true; text: ps.path; elide: Text.ElideLeft; color: Look.secondary; font.pixelSize: Look.small
              ToolTip.visible: pathHover.hovered; ToolTip.delay: 800; ToolTip.text: ps.path
              HoverHandler { id: pathHover } }
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 6
        color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.08)
        ScrollView {
            anchors.fill: parent
            anchors.margins: 6
            clip: true
            TextEdit {
                readOnly: true
                selectByMouse: true
                text: ps.source === "" ? "(no page lines: the built-in pages only)" : ps.source
                color: Look.text
                font.family: Look.mono
                font.pixelSize: Look.small
            }
        }
    }
}
