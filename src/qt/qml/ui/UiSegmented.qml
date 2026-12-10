// The Mac's segmented picker: one of a few choices, side by side. `titles` the words, `current` the chosen index.
import QtQuick
import QtQuick.Controls.Basic

FocusScope {
    id: seg
    property var titles: []
    property int current: 0
    property bool small: false
    property var tips: []
    property bool fill: false      // stretch over the width given
    signal picked(int index)
    implicitHeight: small ? 20 : 24
    implicitWidth: row.implicitWidth + 4
    activeFocusOnTab: true
    Keys.onLeftPressed: if (current > 0) picked(current - 1)
    Keys.onRightPressed: if (current < titles.length - 1) picked(current + 1)
    Accessible.role: Accessible.PageTabList

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: Look.fill
        border.color: seg.activeFocus ? Look.accent : Look.hairline
        border.width: seg.activeFocus ? 2 : 1
    }
    Row {
        id: row
        x: 2; y: 2
        height: parent.height - 4
        Repeater {
            model: seg.titles
            Rectangle {
                id: cell
                readonly property bool on: index === seg.current
                width: seg.fill ? (seg.width - 4) / seg.titles.length : label.implicitWidth + (seg.small ? 14 : 20)
                height: row.height
                radius: 5
                color: on ? (Look.dark ? Qt.rgba(1, 1, 1, 0.22) : "white") : "transparent"
                border.color: on && !Look.dark ? Look.hairline : "transparent"
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: modelData
                    color: Look.text
                    font.pixelSize: seg.small ? Look.small : Look.body
                    font.weight: cell.on ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: { seg.forceActiveFocus(); seg.picked(index) }
                }
                ToolTip.visible: area.containsMouse && seg.tips.length > index && seg.tips[index] !== ""
                ToolTip.delay: 800
                ToolTip.text: seg.tips.length > index ? seg.tips[index] : ""
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData
                Accessible.onPressAction: seg.picked(index)
                Accessible.onToggleAction: seg.picked(index)
            }
        }
    }
}
