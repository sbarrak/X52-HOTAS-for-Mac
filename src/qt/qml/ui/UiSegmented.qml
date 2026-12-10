// The Mac's segmented picker: one of a few choices, side by side. `titles` the words, `current` the chosen index.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

FocusScope {
    id: seg
    property var titles: []
    property int current: 0
    property bool small: false
    property var tips: []
    property bool fill: false      // stretch over the width given
    property real cellWidth: 0     // every choice as wide (the Mac's FixedSegments)
    signal picked(int index)
    // The glass layout tints the chosen one (the Mac's SqueezePicker, there for FixedSegments too). Elsewhere the
    // chosen one is filled, and `fixed` (the Mac's FixedSegments) is a plain strip.
    readonly property bool tinted: App.skin.layout === "glass"
    property bool fixed: false
    readonly property bool strip: fixed && !tinted
    implicitHeight: small ? 20 : tinted ? 26 : 24
    implicitWidth: row.implicitWidth + 4
    activeFocusOnTab: true
    Keys.onLeftPressed: if (current > 0) picked(current - 1)
    Keys.onRightPressed: if (current < titles.length - 1) picked(current + 1)
    Accessible.role: Accessible.PageTabList

    Rectangle {
        anchors.fill: parent
        radius: seg.strip ? 6 : height / 2
        color: seg.strip ? Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.15) : Look.fill
        border.color: seg.activeFocus ? Look.accent : Look.hairline
        border.width: seg.activeFocus ? 2 : 1
    }
    Row {
        id: row
        x: seg.strip ? 0 : 2; y: seg.strip ? 0 : 2
        height: parent.height - (seg.strip ? 0 : 4)
        Repeater {
            model: seg.titles
            Rectangle {
                id: cell
                readonly property bool on: index === seg.current
                width: seg.fill ? (seg.width - 4) / seg.titles.length : seg.cellWidth > 0 ? seg.cellWidth : label.implicitWidth + (seg.small ? 14 : 20)
                height: row.height
                radius: seg.strip ? (index === 0 || index === seg.titles.length - 1 ? 6 : 0) : height / 2
                border.color: on && seg.tinted ? Look.accent : "transparent"
                border.width: 1.5
                color: !on ? "transparent" : seg.tinted ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.2) : Look.accent
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: modelData
                    color: !cell.on ? Look.text : seg.tinted ? Look.accent : Look.onAccent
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
