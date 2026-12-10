// The profile in use, and a list to choose another: "Your profiles" and "Ready-made profiles", each folding open
// (ProfilePicker in main.swift). The group of the profile in use opens unfolded; picking a profile closes it.
import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: picker
    implicitHeight: 24
    implicitWidth: 220
    focusPolicy: Qt.StrongFocus
    readonly property var mine: App.profiles.filter(k => App.standardKeys.indexOf(k) < 0)
    readonly property var ready: App.profiles.filter(k => App.standardKeys.indexOf(k) >= 0)
    property bool openMine: true
    property bool openReady: false
    property string cursor: ""
    readonly property var rows: (mine.length ? ["#mine"].concat(openMine ? mine : []) : [])
                                .concat(ready.length ? ["#ready"].concat(openReady ? ready : []) : [])
    Accessible.name: "Profile in use: " + App.profileTitle(App.key)
    contentItem: Item {
        Text {
            anchors.left: parent.left; anchors.leftMargin: 10
            anchors.right: chev.left; anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: App.profileTitle(App.key)
            color: Look.text
            font.pixelSize: Look.body
            elide: Text.ElideRight
        }
        Icon { id: chev; name: "updown"; size: 12; colour: Look.secondary
               anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter }
    }
    background: Rectangle {
        radius: 6
        color: picker.down ? Look.faint : Look.fill
        border.color: picker.visualFocus ? Look.accent : Look.hairline
        border.width: picker.visualFocus ? 2 : 1
    }
    onClicked: openList()
    Keys.onReturnPressed: openList()
    function openList() {
        const inReady = App.standardKeys.indexOf(App.key) >= 0
        openMine = !inReady || ready.length === 0
        openReady = inReady || mine.length === 0
        cursor = App.key
        list.open()
    }
    function step(d) {
        if (!rows.length) return
        let at = rows.indexOf(cursor)
        if (at < 0) at = d > 0 ? -1 : rows.length
        cursor = rows[Math.max(0, Math.min(rows.length - 1, at + d))]
    }
    function fold(open) {
        if (cursor === "#mine") openMine = open
        else if (cursor === "#ready") openReady = open
        else if (!open) cursor = ready.indexOf(cursor) >= 0 ? "#ready" : "#mine"
    }
    function choose() {
        if (cursor === "#mine") openMine = !openMine
        else if (cursor === "#ready") openReady = !openReady
        else if (rows.indexOf(cursor) >= 0) { list.close(); App.select(cursor) }
    }
    Popup {
        id: list
        y: picker.height + 4
        width: 290
        height: Math.min(column.implicitHeight + 16, (picker.Window.window ? picker.Window.window.height : 600) - 80)
        padding: 8
        focus: true
        background: Rectangle { radius: 10; color: Look.card; border.color: Look.faint }
        contentItem: Flickable {
            id: flick
            clip: true
            contentHeight: column.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            focus: true
            Keys.onUpPressed: picker.step(-1)
            Keys.onDownPressed: picker.step(1)
            Keys.onLeftPressed: picker.fold(false)
            Keys.onRightPressed: picker.fold(true)
            Keys.onReturnPressed: picker.choose()
            Keys.onSpacePressed: picker.choose()
            Column {
                id: column
                width: flick.width
                spacing: 2
                Repeater {
                    model: [["Your profiles", "#mine", picker.mine], ["Ready-made profiles", "#ready", picker.ready]]
                    Column {
                        id: group
                        readonly property bool opened: modelData[1] === "#mine" ? picker.openMine : picker.openReady
                        width: column.width
                        visible: modelData[2].length > 0
                        spacing: 2
                        Rectangle {
                            width: parent.width; height: 24; radius: 4
                            color: picker.cursor === modelData[1] ? Look.selection : "transparent"
                            Row {
                                x: 4; spacing: 6
                                anchors.verticalCenter: parent.verticalCenter
                                Icon { name: group.opened ? "minus-square" : "plus-square"; size: 14
                                       colour: picker.cursor === modelData[1] ? "white" : Look.text }
                                Text { text: modelData[0]; font.pixelSize: Look.body; font.weight: Font.DemiBold
                                       color: picker.cursor === modelData[1] ? "white" : Look.text }
                                Text { text: "(" + modelData[2].length + ")"; font.pixelSize: Look.body
                                       color: picker.cursor === modelData[1] ? Qt.rgba(1, 1, 1, 0.8) : Look.secondary }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { picker.cursor = modelData[1]; if (modelData[1] === "#mine") picker.openMine = !picker.openMine
                                             else picker.openReady = !picker.openReady }
                            }
                        }
                        Repeater {
                            model: group.opened ? modelData[2] : []
                            Rectangle {
                                readonly property bool on: picker.cursor === modelData
                                x: 16; width: group.width - 16; height: 22; radius: 4
                                color: on ? Look.accent : modelData === App.key ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.18) : "transparent"
                                Row {
                                    x: 4; spacing: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    Icon { name: "check"; size: 12; opacity: modelData === App.key ? 1 : 0; colour: parent.parent.on ? Look.onAccent : Look.text }
                                    Text { text: App.profileTitle(modelData); font.pixelSize: Look.body; elide: Text.ElideRight
                                           width: group.width - 50; color: parent.parent.on ? Look.onAccent : Look.text }
                                }
                                MouseArea { anchors.fill: parent; onClicked: { list.close(); App.select(modelData) } }
                                Accessible.role: Accessible.ListItem
                                Accessible.name: App.profileTitle(modelData)
                            }
                        }
                    }
                }
            }
        }
        onOpened: flick.forceActiveFocus()
    }
}
