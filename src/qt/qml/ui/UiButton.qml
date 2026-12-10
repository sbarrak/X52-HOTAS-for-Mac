// A push button as the Mac draws one: a quiet rounded ground, the skin's colour when it is the main action
// (`prominent`), red words for one that deletes (`destructive`). `small` is the Mac's .controlSize(.small).
import QtQuick
import QtQuick.Controls.Basic

AbstractButton {
    id: b
    property bool prominent: false
    property bool destructive: false
    property bool small: false
    property bool capsule: false   // the glass bar's round-ended buttons
    property string iconName: ""        // one of src/qt/icons, before the words
    property string tip: ""
    property color ink: Look.text      // the words' colour, and the ground's tint (on a dark display: white)
    implicitHeight: small ? 20 : 24
    // A button with only an icon is square-ish; with words it is at least 60 wide, as the Mac's.
    implicitWidth: text === "" ? (small ? 24 : 30) : Math.max(small ? 40 : 60, row.implicitWidth + (small ? 14 : 20))
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5
            Icon {
                visible: b.iconName !== ""
                name: b.iconName
                size: b.small ? 11 : 13
                colour: label.color
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                id: label
                visible: b.text !== ""
                text: b.text
                color: b.prominent ? Look.onAccent : b.destructive ? Look.red : b.ink
                font.pixelSize: b.small ? Look.small : Look.body
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    opacity: enabled ? 1 : 0.4
    background: Rectangle {
        radius: b.capsule ? height / 2 : b.small ? 5 : 6
        color: b.prominent ? (b.down ? Qt.darker(Look.accent, 1.15) : Look.accent)
             : b.down ? Qt.rgba(b.ink.r, b.ink.g, b.ink.b, 0.18) : b.hovered ? Qt.rgba(b.ink.r, b.ink.g, b.ink.b, 0.12) : Qt.rgba(b.ink.r, b.ink.g, b.ink.b, 0.08)
        border.color: b.visualFocus ? Look.accent : b.capsule && !b.prominent ? Look.hairline : "transparent"
        border.width: b.visualFocus ? 2 : 1
    }
    ToolTip.visible: tip !== "" && hovered
    ToolTip.delay: 800
    ToolTip.text: tip
    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
}
