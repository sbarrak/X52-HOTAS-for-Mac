// A field showing a value of the profile. While it has the keyboard what is typed stays as typed; `live` writes each
// keystroke (as the Mac's bound text fields do), else it is written when the field is left or Return is pressed.
import QtQuick

UiField {
    id: f
    property string value
    property bool live: true
    signal commit(string text)
    Binding on text { value: f.value; when: !f.activeFocus; restoreMode: Binding.RestoreNone }
    onTextEdited: if (live) commit(text)
    onEditingFinished: if (!live) commit(text)
}
