// The selected page: its title, where it opens from, and its rows (PageDetail).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: pd
    property int page
    readonly property int rev: App.revision
    readonly property string parentId: (rev, X52.page_parent(page))
    readonly property var others: (rev, PageLists.outline().map(r => r[0]).filter(i => i !== page))
    readonly property int rows: (rev, X52.row_count(page))
    spacing: 10
    RowLayout {
        spacing: 8
        UiLabel { text: "Title"; Layout.preferredWidth: 90 }
        UiLiveField { Layout.preferredWidth: 260; placeholderText: "shown when the page has no rows"; value: (pd.rev, X52.page_title(pd.page))
                      onCommit: t => { X52.page_set(pd.page, t, X52.page_parent(pd.page)); App.tick() }; Accessible.name: "Title" }
        UiLabel { text: "id " + (pd.rev, X52.page_id(pd.page)); color: Look.secondary; font.pixelSize: Look.small
                  ToolTip.visible: idHover.hovered; ToolTip.delay: 800
                  ToolTip.text: "How the profile file and link rows name this page. It stays the same when you rename the page."
                  HoverHandler { id: idHover } }
    }
    // The words about it beside the picker, or under it in a narrow column.
    GridLayout {
        columns: pd.width >= 700 ? 3 : 2
        columnSpacing: 8
        rowSpacing: 4
        UiLabel { text: "Opens from"; Layout.preferredWidth: 90 }
        UiMenu {
            implicitWidth: 260
            model: ["The left wheel (top level)"].concat(pd.others.map(i => "Inside “" + PageLists.name(i) + "”"))
            currentIndex: pd.parentId === "" ? 0 : pd.others.findIndex(i => X52.page_id(i) === pd.parentId) + 1
            onActivated: i => {
                const to = i === 0 ? "" : X52.page_id(pd.others[i - 1])
                App.pageNote = X52.page_set(pd.page, X52.page_title(pd.page), to) === 0 ? "That page is inside this one: a page cannot open itself." : ""
                App.tick()
            }
            Accessible.name: "Opens from"
        }
        Item { visible: pd.width < 700; implicitWidth: 1 }
        UiLabel { text: pd.parentId === "" ? "The left wheel reaches it; its place is set in the list on the left." : "Only a link row on that page opens it."
                  color: Look.secondary; font.pixelSize: Look.small }
    }
    UiLabel { visible: App.pageNote !== ""; text: App.pageNote; color: Look.orange }
    Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
    UiLabel { text: "Rows (the right wheel moves the cursor; pressing it on a link opens the page)"; color: Look.secondary }
    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        implicitWidth: 0   // its width comes from the layout, not from what it shows (that is as wide as it)
        contentWidth: availableWidth
        clip: true
        ColumnLayout {
            width: scroll.availableWidth - 8
            spacing: 2
            UiLabel { visible: pd.rows === 0; text: "No rows: the stick shows the title alone."; color: Look.secondary }
            Repeater {
                model: pd.rows
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    PageRowEditor { Layout.fillWidth: true; page: pd.page; row: index }
                    Rectangle { Layout.fillWidth: true; height: 1; color: Look.hairline }
                }
            }
        }
    }
    RowLayout {
        spacing: 8
        UiButton { text: "+ Text"; onClicked: { X52.row_add(pd.page, 0); App.tick() } }
        UiButton { text: "+ Value"; onClicked: { X52.row_add(pd.page, 1); App.tick() } }
        UiButton { text: "+ Link"; onClicked: { X52.row_add(pd.page, 2); App.tick() } }
    }
}
