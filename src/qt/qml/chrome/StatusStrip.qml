// One line of status under the header, always the same height so nothing below it moves: an error, else the
// ready-made notice, else (main window) the note about the plugin.
import QtQuick

Item {
    property bool pluginNote: false
    implicitHeight: 34
    Text {
        anchors.fill: parent
        visible: App.error !== ""
        text: App.error
        color: Look.red
        font.pixelSize: Look.callout
        wrapMode: Text.Wrap
        maximumLineCount: 2
        verticalAlignment: Text.AlignVCenter
    }
    StandardBanner {
        anchors.fill: parent
        visible: App.error === "" && App.isStandard
    }
    UiNote {
        anchors.fill: parent
        visible: App.error === "" && !App.isStandard && parent.pluginNote && App.pluginActive
        text: "Changes you make here are saved, and X-Plane applies them within a second."
        verticalAlignment: Text.AlignVCenter
    }
}
