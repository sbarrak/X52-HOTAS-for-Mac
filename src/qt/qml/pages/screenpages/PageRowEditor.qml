// One row of a page: text, a dataref's value, or a link to another page (PageRowEditor). A value row puts its label
// and format beside the kind in a wide column, on a line of their own in a narrow one.
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: ed
    property int page
    property int row
    readonly property int rev: App.revision
    readonly property int kind: (rev, X52.row_kind(page, row))
    readonly property string format: (rev, X52.row_format(page, row))
    readonly property string target: (rev, X52.row_target(page, row))
    readonly property bool wide: width >= 720
    spacing: 6
    function write(c) {
        const p = page, r = row
        X52.row_set(p, r, c.kind !== undefined ? c.kind : X52.row_kind(p, r), c.text !== undefined ? c.text : X52.row_text(p, r),
                    c.format !== undefined ? c.format : X52.row_format(p, r), c.dataref !== undefined ? c.dataref : X52.row_dataref(p, r),
                    c.target !== undefined ? c.target : X52.row_target(p, r))
        App.tick()
    }
    component KindPicker: UiSegmented { fixed: true; cellWidth: 54; titles: ["Text", "Value", "Link"]; current: ed.kind
                                        onPicked: i => ed.write({ kind: i }); Accessible.name: "Row kind" }
    component MoveButtons: Row {
        spacing: 4
        UiButton { iconName: "arrow-up"; enabled: ed.row > 0; tip: "Move up"; Accessible.name: "Move up"
                   onClicked: { X52.row_move(ed.page, ed.row, -1); App.tick() } }
        UiButton { iconName: "arrow-down"; enabled: ed.row < (ed.rev, X52.row_count(ed.page)) - 1; tip: "Move down"; Accessible.name: "Move down"
                   onClicked: { X52.row_move(ed.page, ed.row, 1); App.tick() } }
        UiButton { iconName: "close"; tip: "Remove this row"; Accessible.name: "Remove this row"
                   onClicked: { X52.row_remove(ed.page, ed.row); App.tick() } }
    }
    component ValueFields: RowLayout {
        spacing: 8
        UiLabel { text: "Label"; Layout.leftMargin: 6 }
        UiLiveField { Layout.preferredWidth: 110; placeholderText: "e.g. Fuel"; value: (ed.rev, X52.row_text(ed.page, ed.row))
                      onCommit: t => ed.write({ text: t }); Accessible.name: "Label" }
        UiLabel { text: "Format"; Layout.leftMargin: 6 }
        UiLiveField { Layout.preferredWidth: 90; mono: true; placeholderText: "format"; value: ed.format
                      onCommit: t => ed.write({ format: t }); Accessible.name: "Format"
                      tip: "One number: %.0f (no decimals), %.1f (one), %d (whole number), %g (as needed), with words around it, e.g. %.0f kg" }
        UiLabel { text: "→ " + X52.format_example(ed.format, 1234.5); Layout.preferredWidth: 84; elide: Text.ElideRight
                  color: Look.secondary; font.family: Look.mono; font.pixelSize: Look.callout }
    }

    Item { implicitHeight: 4 }
    // A value row.
    RowLayout {
        visible: ed.kind === 1
        Layout.fillWidth: true
        spacing: 8
        KindPicker {}
        ValueFields { visible: ed.wide }
        Item { Layout.fillWidth: true }
        MoveButtons {}
    }
    ValueFields { visible: ed.kind === 1 && !ed.wide }
    RowLayout {
        visible: ed.kind === 1
        Layout.fillWidth: true
        spacing: 8
        UiLabel { text: "Dataref"; Layout.alignment: Qt.AlignTop; topPadding: 4 }
        CatalogField { Layout.fillWidth: true; kind: 1; placeholder: "e.g. sim/flightmodel/weight/m_fuel_total, or name[3]"
                       value: (ed.rev, X52.row_dataref(ed.page, ed.row)); onCommit: t => ed.write({ dataref: t }) }
    }
    // A text or link row.
    RowLayout {
        visible: ed.kind !== 1
        Layout.fillWidth: true
        spacing: 8
        KindPicker {}
        UiLiveField { Layout.fillWidth: true; placeholderText: ed.kind === 0 ? "words, up to 15 characters show" : "label"
                      value: (ed.rev, X52.row_text(ed.page, ed.row)); onCommit: t => ed.write({ text: t }); Accessible.name: "Words" }
        MoveButtons {}
    }
    RowLayout {
        visible: ed.kind === 2
        Layout.leftMargin: 170
        Layout.fillWidth: true
        spacing: 8
        readonly property var pages: (ed.rev, PageLists.outline().map(r => r[0]).filter(i => i !== ed.page))
        UiLabel { text: "Opens" }
        UiMenu {
            implicitWidth: 240
            model: ["Choose a page"].concat(parent.pages.map(i => PageLists.name(i)))
            currentIndex: { const k = parent.pages.findIndex(i => X52.page_id(i) === ed.target); return k + 1 }
            onActivated: i => ed.write({ target: i === 0 ? "" : X52.page_id(parent.pages[i - 1]) })
            Accessible.name: "Opens"
        }
        UiButton { text: "New page inside this one"
                   onClicked: { const n = X52.page_add("New page", X52.page_id(ed.page)); if (n >= 0) ed.write({ target: X52.page_id(n) }) } }
        // Takes what room is left, so a narrow column cuts it short instead of making the row wider.
        UiLabel { Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight; opacity: ed.target === "" ? 1 : 0
                  text: "The wheel does nothing on this row yet."; color: Look.orange; font.pixelSize: Look.small }
    }
    Item { implicitHeight: 4 }
}
