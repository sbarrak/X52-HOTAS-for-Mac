// A field for an X-Plane command (kind 0) or dataref (kind 1) that suggests matches from X-Plane's own lists
// (Commands.txt, DataRefs.txt) while you type (CatalogField in main.swift). What is typed is a search until it is
// picked or committed: a name keeps no blanks, so a text with blanks goes back to what the step has.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: cat
    property int kind: 0
    property string placeholder
    property string value
    signal commit(string text)
    property int selected: -1
    readonly property real rowHeight: 24
    spacing: 2

    readonly property var rows: field.activeFocus && field.text !== "" ? matches(field.text) : []
    readonly property bool listShown: rows.length > 0 && !(rows.length === 1 && rows[0][0] === field.text)
    function matches(q) {
        return X52.catalog_search(kind, q, 50).split("\n").map(r => r.split("\t")).filter(r => r.length >= 3)
    }
    function pick(name) {
        field.text = name
        if (name !== value) commit(name)
        field.focus = false
        cat.forceActiveFocus()
    }
    function finish() {
        const t = field.text.trim()
        if (/\s/.test(t)) { field.text = value; return }
        field.text = t
        if (t !== value) commit(t)
    }

    UiField {
        id: field
        Layout.fillWidth: true
        placeholderText: cat.placeholder
        Binding on text { value: cat.value; when: !field.activeFocus; restoreMode: Binding.RestoreNone }
        onActiveFocusChanged: { if (activeFocus) cat.selected = -1; else cat.finish() }
        onTextEdited: cat.selected = -1
        onAccepted: cat.finish()
        Keys.onDownPressed: event => {
            if (!cat.listShown) { event.accepted = false; return }
            cat.selected = Math.min(cat.selected + 1, cat.rows.length - 1)
        }
        Keys.onUpPressed: event => {
            if (cat.selected < 0) { event.accepted = false; return }
            cat.selected = cat.selected - 1
        }
        Keys.onReturnPressed: event => {
            if (cat.selected >= 0 && cat.selected < cat.rows.length) cat.pick(cat.rows[cat.selected][0])
            else event.accepted = false
        }
        Keys.onEnterPressed: event => Keys.returnPressed(event)
    }
    Rectangle {
        visible: cat.listShown
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(240, cat.rows.length * cat.rowHeight)
        radius: 6
        color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.12)
        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: cat.listShown ? cat.rows : []
            currentIndex: cat.selected
            highlightMoveDuration: 100
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: Rectangle {
                width: list.width; height: cat.rowHeight
                color: index === cat.selected ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.3) : "transparent"
                Row {
                    x: 6; spacing: 8
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: modelData[0]; color: Look.text; font.pixelSize: Look.body; elide: Text.ElideMiddle
                           width: Math.min(implicitWidth, list.width * 0.62) }
                    Text { text: modelData[1] + (modelData[2] === "0" ? "  (read-only)" : ""); color: Look.secondary; font.pixelSize: Look.body
                           elide: Text.ElideRight; width: Math.max(0, list.width - x - 12) }
                }
                MouseArea { anchors.fill: parent; onPressed: mouse => { mouse.accepted = true }; onClicked: cat.pick(modelData[0]) }
            }
        }
    }
}
