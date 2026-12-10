// The row of page buttons (TabStrip in chrome.swift): the open page in the skin's colour. In a window too narrow for
// them all it scrolls, so no page is hidden behind a ">>" menu. One Tab stop; the arrows move between pages.
import QtQuick
import QtQuick.Controls.Basic

Flickable {
    id: strip
    readonly property var tabs: App.visibleTabs(App.advanced)
    implicitHeight: 26
    contentWidth: row.width
    contentHeight: 26
    clip: true
    flickableDirection: Flickable.HorizontalFlick
    boundsBehavior: Flickable.StopAtBounds
    activeFocusOnTab: true
    Accessible.role: Accessible.PageTabList
    Accessible.name: "Pages"
    function step(d) {
        const i = tabs.findIndex(t => t[0] === App.tab)
        if (i >= 0) App.open(tabs[Math.max(0, Math.min(tabs.length - 1, i + d))][0])
    }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    // The open page stays in sight.
    function reveal() {
        for (let i = 0; i < buttons.count; ++i) {
            const b = buttons.itemAt(i)
            if (b && b.on) {
                if (b.x < contentX) contentX = b.x
                else if (b.x + b.width > contentX + width) contentX = b.x + b.width - width
            }
        }
    }
    Connections { target: App; function onTabChanged() { Qt.callLater(strip.reveal) } }
    Row {
        id: row
        spacing: 6
        Repeater {
            id: buttons
            model: strip.tabs
            AbstractButton {
                readonly property bool on: App.tab === modelData[0] && !App.overview
                focusPolicy: Qt.NoFocus
                implicitWidth: label.implicitWidth + 24
                implicitHeight: 26
                onClicked: App.open(modelData[0])
                Accessible.name: modelData[1]
                Accessible.role: Accessible.PageTab
                Accessible.selected: on
                Accessible.onPressAction: App.open(modelData[0])
                Accessible.onToggleAction: App.open(modelData[0])
                ToolTip.visible: hovered; ToolTip.delay: 800
                ToolTip.text: index < 10 ? modelData[1] + " (Ctrl+" + ((index + 1) % 10) + ")" : modelData[1]
                background: Rectangle {
                    radius: 6
                    color: parent.on ? Look.accent : Qt.rgba(Look.secondary.r, Look.secondary.g, Look.secondary.b, 0.15)
                    border.width: strip.activeFocus && parent.on ? 2 : 0
                    border.color: Look.text
                }
                contentItem: Text {
                    id: label
                    text: modelData[1]
                    color: parent.on ? Look.onAccent : Look.text
                    font.pixelSize: Look.body
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
