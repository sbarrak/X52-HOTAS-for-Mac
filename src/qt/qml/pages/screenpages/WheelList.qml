// The list of pages: every page the left wheel reaches, built-in ones too, in its order (the eye shows or skips it),
// the user's sub-pages indented under their page (WheelList). Up / Down move the selection; Space or Return shows
// or skips the selected page.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

FocusScope {
    id: wl
    readonly property int rev: App.revision
    readonly property var rows: (rev, PageLists.wheelRows())
    readonly property var all: (rev, PageLists.outline())
    activeFocusOnTab: true
    function pick(sel) { App.pageSel = sel; App.pageNote = ""; App.tick() }
    function step(d) {
        const order = PageLists.selectionOrder()
        if (order.length === 0) return
        let at = order.indexOf(App.pageSel)
        if (at < 0) at = d > 0 ? -1 : order.length
        pick(order[Math.max(0, Math.min(order.length - 1, at + d))])
    }
    function toggleSkip() {
        const e = PageLists.wheelRows().find(r => PageLists.selOf(r) === App.pageSel)
        if (!e) return
        X52.wheel_hide(e.token, e.hidden ? 0 : 1)
        App.tick()
    }
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onSpacePressed: toggleSkip()
    Keys.onReturnPressed: toggleSkip()

    ColumnLayout {
        anchors.fill: parent
        spacing: 4
        // A menu, not segments: four segments are wider than the list at larger text sizes.
        RowLayout {
            Layout.leftMargin: 6; Layout.topMargin: 6
            spacing: 6
            UiLabel { text: "Order for:" }
            UiMenu {
                implicitWidth: 120
                model: ["Every mode", "Mode 1", "Mode 2", "Mode 3"]
                currentIndex: App.wheelMode
                onActivated: i => { App.wheelMode = i; X52.wheel_edit_mode(i); App.tick() }
                Accessible.name: "Order for"
            }
        }
        UiCheck {
            visible: App.wheelMode !== 0
            Layout.leftMargin: 6
            text: "Same as every mode"
            checked: (wl.rev, X52.wheel_mode_own(App.wheelMode)) === 0
            onToggled: { X52.wheel_set_mode_own(App.wheelMode, checked ? 0 : 1); App.tick() }
            tip: "Off: this mode has its own order, and turning the mode dial to it opens its first page"
        }
        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitWidth: 0   // its width comes from the layout, not from what it shows (that is as wide as it)
            contentWidth: availableWidth
            clip: true
            Column {
                id: column
                width: scroll.availableWidth
                spacing: 2
                UiNote { x: 6; width: parent.width - 12; font.pixelSize: Look.small
                         text: "The left wheel, in order. The eye: shown or skipped. A lock: a built-in page." }
                Repeater {
                    model: wl.rows
                    Column {
                        width: column.width
                        spacing: 2
                        readonly property var e: modelData
                        readonly property string sel: PageLists.selOf(modelData)
                        Row {
                            spacing: 4
                            width: parent.width
                            AbstractButton {
                                width: 18; height: 24
                                focusPolicy: Qt.NoFocus
                                onClicked: { X52.wheel_hide(e.token, e.hidden ? 0 : 1); App.tick() }
                                contentItem: Icon { name: e.hidden ? "eye-slash" : "eye"; size: 14; colour: e.hidden ? Look.secondary : Look.text }
                                Accessible.name: e.hidden ? "Show " + e.title : "Skip " + e.title
                                ToolTip.visible: hovered; ToolTip.delay: 800
                                ToolTip.text: e.hidden ? "Skipped by the left wheel: click to show it" : "Shown by the left wheel: click to skip it"
                            }
                            PageRowButton {
                                width: parent.width - 22
                                on: App.pageSel === sel
                                iconName: e.builtin ? "lock" : "pages"
                                title: e.title
                                struck: e.hidden
                                dim: e.hidden || e.builtin
                                count: e.builtin ? "" : String((wl.rev, X52.row_count(App.pageIndex(e.token.slice(1)))))
                                onClicked: wl.pick(sel)
                            }
                        }
                        Repeater {
                            model: e.builtin ? [] : PageLists.subPages(e.token.slice(1), wl.all)
                            PageRowButton {
                                readonly property string id: X52.page_id(modelData[0])
                                x: 22
                                width: column.width - 22
                                indent: modelData[1] * 16 + 6
                                on: App.pageSel === id
                                iconName: "arrow-turn"
                                title: PageLists.name(modelData[0])
                                onClicked: wl.pick(id)
                            }
                        }
                    }
                }
            }
        }
    }
}
