// The pages in their groups (GlassDock in glass.swift). The open one shows its name; the others are an icon. A tinted
// shade under the open page glides to the next one; the name opens and the old one closes as it goes.
import QtQuick
import QtQuick.Controls.Basic
import X52Native

GlassSurface {
    id: dock
    readonly property var groups: [[-1], [6], [0, 1, 2], [3, 8, 5], [7, 4], [9]]
    readonly property var tabs: App.visibleTabs(App.advanced)
    readonly property var shown: groups.map(g => g.filter(id => id === -1 || tabs.some(t => t[0] === id))).filter(g => g.length > 0)
    readonly property var order: [].concat.apply([], shown)
    width: row.width + 10
    height: 50
    Behavior on width { enabled: !Host.reduceMotion(); NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }

    function step(d) {
        const i = order.indexOf(App.shownPage)
        if (i < 0) return
        App.open(order[Math.max(0, Math.min(order.length - 1, i + d))])
    }
    focus: true
    activeFocusOnTab: true
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    Accessible.role: Accessible.PageTabList
    Accessible.name: "Pages"

    // The shade under the open page, gliding from one to the next.
    Rectangle {
        id: shade
        property Item target: null
        // target.x and its group's x are read so the shade follows while the tabs open and close
        x: target ? (target.x, target.parent.x, target.width, row.width, target.mapToItem(dock, 0, 0).x) : 0
        y: 5
        width: target ? target.width : 0
        height: 40
        radius: 20
        color: Qt.rgba(Look.pageTint(App.shownPage).r, Look.pageTint(App.shownPage).g, Look.pageTint(App.shownPage).b, 0.22)
        visible: target !== null
        Behavior on x { enabled: !Host.reduceMotion(); NumberAnimation { duration: 420; easing.type: Easing.Bezier; easing.bezierCurve: [0.3, 0, 0.15, 1, 1, 1] } }
        Behavior on width { enabled: !Host.reduceMotion(); NumberAnimation { duration: 420; easing.type: Easing.Bezier; easing.bezierCurve: [0.3, 0, 0.15, 1, 1, 1] } }
        Behavior on color { enabled: !Host.reduceMotion(); ColorAnimation { duration: 420 } }
    }
    border.color: activeFocus ? Look.accent : (Look.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.1))

    Row {
        id: row
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
            model: dock.shown
            Row {
                spacing: 2
                Rectangle {   // the separator between groups
                    visible: index > 0
                    width: 1; height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    color: Look.faint
                }
                Item { visible: index > 0; width: 6; height: 1 }
                Repeater {
                    model: modelData
                    AbstractButton {
                        id: item
                        readonly property int page: modelData
                        readonly property bool on: App.shownPage === page
                        height: 40
                        width: label.implicitWidth + (on ? 24 : 10)
                        clip: true
                        focusPolicy: Qt.NoFocus
                        onOnChanged: if (on) shade.target = item
                        Component.onCompleted: if (on) shade.target = item
                        Behavior on width { enabled: !Host.reduceMotion(); NumberAnimation { duration: 220; easing.type: Easing.InOutQuad } }
                        onClicked: App.open(page)
                        Accessible.onPressAction: App.open(page)
                        Accessible.onToggleAction: App.open(page)
                        Accessible.name: App.pageTitle(page)
                        Accessible.role: Accessible.PageTab
                        ToolTip.visible: hovered
                        ToolTip.delay: 800
                        ToolTip.text: page === -1 ? "Home (Ctrl+[)" : App.pageTitle(page)
                        contentItem: Item {
                            Row {
                                id: label
                                anchors.centerIn: parent
                                spacing: 6
                                Icon {
                                    name: Look.pageIcon(item.page); size: 17
                                    colour: item.on ? Look.pageTint(item.page) : Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.7)
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                }
                                Text {
                                    visible: item.on
                                    // In the Military skin: the head-up display's capitals.
                                    text: Look.military ? App.pageTitle(item.page).toUpperCase() : App.pageTitle(item.page)
                                    color: Look.text
                                    font.pixelSize: Look.military ? 12 : 13
                                    font.family: Look.military ? Look.mono : Qt.application.font.family
                                    font.weight: Font.DemiBold
                                    anchors.verticalCenter: parent.verticalCenter
                                    opacity: item.on ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 150 } }
                                }
                            }
                        }
                        background: Item {}
                    }
                }
            }
        }
    }
}
