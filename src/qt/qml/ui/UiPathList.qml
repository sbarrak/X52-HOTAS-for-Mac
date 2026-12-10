// A folder or file list with a heading; nothing when the list is empty (PathList in setup.swift).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ColumnLayout {
    property string title: ""
    property var paths: []
    property color colour: Look.secondary
    visible: paths.length > 0
    spacing: 3
    Text { text: title; color: Look.text; font.pixelSize: Look.callout; font.weight: Font.Bold }
    Repeater {
        model: paths
        TextEdit {   // selectable, as the Mac's
            Layout.fillWidth: true
            text: modelData
            readOnly: true
            selectByMouse: true
            wrapMode: Text.WrapAnywhere
            color: parent.colour
            font.pixelSize: Look.small
        }
    }
}
