// A number of the profile, written when the field is left or Return is pressed.
import QtQuick

UiField {
    id: f
    property real value: 0
    property bool whole: false
    signal commit(real value)
    horizontalAlignment: TextInput.AlignRight
    validator: RegularExpressionValidator { regularExpression: f.whole ? /-?\d{0,9}/ : /-?\d{0,9}([.,]\d{0,6})?/ }
    function shown(v) { return f.whole ? String(Math.round(v)) : String(Math.round(v * 1e6) / 1e6) }
    Binding on text { value: f.shown(f.value); when: !f.activeFocus; restoreMode: Binding.RestoreNone }
    onEditingFinished: {
        const n = Number(text.replace(",", "."))
        if (text.trim() === "" || isNaN(n)) { text = shown(value); return }
        if (n !== value) commit(whole ? Math.round(n) : n)
    }
}
