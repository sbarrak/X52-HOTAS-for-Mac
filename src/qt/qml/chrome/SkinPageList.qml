// A column of page buttons in groups (SkinPageList in chrome.swift), with how many rules, alarms and pages of your
// own the profile has. One Tab stop; the up and down arrows move between pages.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

Flickable {
    id: list
    readonly property var groups: [["Overview", [-1]], ["Program", [6]], ["Lights", [0, 1, 2]], ["Screen", [3, 8, 5]],
                                   ["Stick", [7, 4]], ["App", [9]]]
    readonly property var tabs: App.visibleTabs(App.advanced)
    readonly property var shown: groups.map(g => [g[0], g[1].filter(id => id === -1 || tabs.some(t => t[0] === id))])
                                       .filter(g => g[1].length > 0)
    readonly property var order: [].concat.apply([], shown.map(g => g[1]))
    contentHeight: column.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    activeFocusOnTab: true
    Accessible.role: Accessible.PageTabList
    Accessible.name: "Pages"
    ScrollBar.vertical: ScrollBar { policy: list.contentHeight > list.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
    function step(d) {
        const i = order.indexOf(App.shownPage)
        if (i >= 0) App.open(order[Math.max(0, Math.min(order.length - 1, i + d))])
    }
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)

    Column {
        id: column
        width: list.width
        spacing: 10
        Repeater {
            model: list.shown
            Column {
                width: column.width
                spacing: 2
                Text {
                    x: 8
                    text: modelData[0]
                    color: Look.secondary
                    font.pixelSize: Look.small
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                Repeater {
                    model: modelData[1]
                    AbstractButton {
                        id: row
                        readonly property int page: modelData
                        readonly property bool on: App.shownPage === page
                        readonly property int position: list.tabs.findIndex(t => t[0] === page)
                        readonly property int count: (App.revision, page === 1 ? X52.rule_count() : page === 2 ? X52.alarm_count()
                                                      : page === 8 ? X52.page_count() : 0)
                        width: column.width
                        height: 30
                        focusPolicy: Qt.NoFocus
                        onClicked: App.open(page)
                        Accessible.role: Accessible.PageTab
                        Accessible.name: App.pageTitle(page)
                        Accessible.selected: on
                        Accessible.onPressAction: App.open(page)
                        Accessible.onToggleAction: App.open(page)
                        ToolTip.visible: hovered
                        ToolTip.delay: 800
                        ToolTip.text: page === -1 ? "Home (Ctrl+[)"
                            : position >= 0 && position < 10 ? App.pageTitle(page) + " (Ctrl+" + ((position + 1) % 10) + ")"
                            : App.pageTitle(page)
                        background: Rectangle {
                            radius: 7
                            color: row.on ? Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.12)
                                 : row.hovered ? Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.05) : "transparent"
                            border.width: row.on && list.activeFocus ? 2 : 0
                            border.color: Look.accent
                        }
                        contentItem: Item {
                            PageIcon { id: icon; x: 8; anchors.verticalCenter: parent.verticalCenter; page: row.page }
                            Text {
                                anchors.left: icon.right; anchors.leftMargin: 8
                                anchors.right: badge.left; anchors.rightMargin: 4
                                anchors.verticalCenter: parent.verticalCenter
                                text: App.pageTitle(row.page)
                                color: Look.text
                                font.pixelSize: Look.body
                                font.weight: row.on ? Font.DemiBold : Font.Normal
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                id: badge
                                anchors.right: parent.right; anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                visible: row.count > 0
                                width: visible ? number.implicitWidth + 12 : 0
                                height: 16
                                radius: 8
                                color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.08)
                                Text {
                                    id: number
                                    anchors.centerIn: parent
                                    text: row.count
                                    color: Look.secondary
                                    font.pixelSize: Look.small
                                    font.features: { "tnum": 1 }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
