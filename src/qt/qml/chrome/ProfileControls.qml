// The profile in use and what can be done with it.
import QtQuick

Row {
    property real pickerWidth: 220
    spacing: 8
    ProfilePicker { width: parent.pickerWidth }
    ProfileMenu {}
}
