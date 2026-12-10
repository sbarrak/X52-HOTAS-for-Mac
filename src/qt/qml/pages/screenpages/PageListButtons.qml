// Under the pages list: add, move and remove (PageListButtons). A built-in or top-level page moves in the left
// wheel's order; a sub-page among its siblings.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: lb
    readonly property int rev: App.revision
    readonly property int sel: (rev, App.pageIndex(App.pageSel))
    readonly property bool builtin: App.pageSel.startsWith("#")
    readonly property string wheelToken: builtin ? App.pageSel.slice(1)
                                         : sel >= 0 && (rev, X52.page_parent(sel)) === "" ? "@" + App.pageSel : ""
    readonly property bool canMove: sel >= 0 || wheelToken !== ""
    spacing: 6
    function select(i) { if (i >= 0) App.pageSel = X52.page_id(i); App.pageNote = ""; App.tick() }
    function move(dir) { if (wheelToken !== "") X52.wheel_move(wheelToken, dir); else X52.page_move(sel, dir); App.tick() }
    RowLayout {
        spacing: 6
        UiButton { text: "Add page"; onClicked: lb.select(X52.page_add("New page", "")) }
        UiButton { text: "Add inside"; enabled: lb.sel >= 0; tip: "A page that only a link row on the selected page opens"
                   onClicked: lb.select(X52.page_add("New page", App.pageSel)) }
    }
    RowLayout {
        spacing: 6
        UiButton { iconName: "arrow-up"; enabled: lb.canMove; tip: "Move up"; Accessible.name: "Move up"; onClicked: lb.move(-1) }
        UiButton { iconName: "arrow-down"; enabled: lb.canMove; tip: "Move down"; Accessible.name: "Move down"; onClicked: lb.move(1) }
        UiButton {
            text: "Remove"
            enabled: lb.sel >= 0
            tip: "Removes the page and the pages inside it; links to them are cleared"
            onClicked: {
                const i = lb.sel
                App.ui.confirm("Remove the page “" + PageLists.name(i) + "”?", "The pages inside it go too, and links to them are cleared.", "Remove", () => {
                    X52.page_remove(i)
                    const first = PageLists.outline()[0]
                    App.pageSel = first ? X52.page_id(first[0]) : ""
                    App.tick()
                })
            }
        }
    }
}
