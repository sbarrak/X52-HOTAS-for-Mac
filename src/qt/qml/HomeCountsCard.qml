// How many of the 51 buttons are programmed in each mode; the stick's mode stands out (ModeCountsTile in
// frosthome.swift). On Frost's and Military's Home.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ControlCard {
    title: "Buttons"; icon: Look.pageIcon(6); tinted: true; tint: Look.pageTint(6); note: "of 51"
    onOpenPage: App.open(6)
    Column {
        anchors.fill: parent
        Repeater {
            model: 3
            Item {
                id: countRow
                readonly property int m: index + 1
                readonly property int count: (App.revision, Math.max(0, X52.button_count(m, 0)))
                readonly property int pinkie: (App.revision, X52.button_count(m, 1))
                readonly property bool here: m === Math.max(1, Math.min(3, App.mode))
                width: parent.width
                height: parent.height / 3
                Text { id: modeName; anchors.verticalCenter: parent.verticalCenter; width: 26; text: "M" + countRow.m
                       color: Look.text; font.pixelSize: Look.callout; font.bold: countRow.here }
                Rectangle {
                    anchors.left: modeName.right; anchors.leftMargin: 8
                    anchors.right: figure.left; anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    height: 7; radius: 3.5
                    color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.1)
                    Rectangle { height: parent.height; radius: 3.5; width: parent.width * Math.min(1, countRow.count / 51)
                                color: Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, countRow.here ? 1 : 0.5) }
                }
                Text { id: figure; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       width: 28; horizontalAlignment: Text.AlignRight; text: countRow.count; color: Look.text
                       font.pixelSize: 19; font.bold: countRow.here; font.features: { "tnum": 1 } }
                HoverHandler { id: countHover }
                ToolTip.visible: countHover.hovered; ToolTip.delay: 800
                ToolTip.text: "Mode " + m + ": " + count + " programmed" + (pinkie < 0 ? "" : ", " + pinkie + " with the pinkie")
                Accessible.role: Accessible.StaticText
                Accessible.name: "Mode " + m + (here ? ", the stick's mode" : "") + ": " + count + " of 51 programmed"
                                 + (pinkie < 0 ? "" : ", " + pinkie + " with the pinkie")
            }
        }
    }
}
