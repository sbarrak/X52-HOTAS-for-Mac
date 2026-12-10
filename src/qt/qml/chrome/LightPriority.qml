// Which colours win, shown above the Lights pages in the glass skins (LightPriority in glass.swift).
import QtQuick
import QtQuick.Controls.Basic

Row {
    id: prio
    property int here: 0   // 0 Lights, 1 Live lights, 2 Alarms: the chip of this page is stressed
    visible: Look.glassPages
    spacing: 8
    HoverHandler { id: hover }
    ToolTip.visible: hover.hovered
    ToolTip.delay: 800
    ToolTip.text: "An alarm overrules the live lights, and those overrule these colours"
    component Chip: Rectangle {
        property string text
        property bool on: false
        implicitWidth: label.implicitWidth + 20
        implicitHeight: label.implicitHeight + 6
        radius: height / 2
        readonly property color tint: Look.flatPanels ? Look.accent : Look.pageTint(prio.here === 0 ? 0 : prio.here === 1 ? 1 : 2)
        color: on ? Qt.rgba(tint.r, tint.g, tint.b, 0.2) : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.07)
        anchors.verticalCenter: parent.verticalCenter
        Text { id: label; anchors.centerIn: parent; text: parent.text; color: Look.text; font.pixelSize: Look.body
               font.weight: parent.on ? Font.DemiBold : Font.Normal }
    }
    UiLabel { text: "Light priority"; color: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
    Chip { text: "Alarms"; on: prio.here === 2 }
    Icon { name: "chevron"; size: 9; colour: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
    Chip { text: "Live lights"; on: prio.here === 1 }
    Icon { name: "chevron"; size: 9; colour: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
    Chip { text: "Lights"; on: prio.here === 0 }
}
