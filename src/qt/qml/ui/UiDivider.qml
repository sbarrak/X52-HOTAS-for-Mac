// The line between two groups (SkinDivider); the glass skins' cards need none.
import QtQuick
import QtQuick.Layouts

Rectangle {
    visible: !Look.glassPages
    Layout.fillWidth: true
    implicitHeight: 1
    color: Look.hairline
}
