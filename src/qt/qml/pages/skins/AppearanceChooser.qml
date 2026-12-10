// Auto, Light or Dark as three small pictures of a window, as in the system's own settings (AppearanceChooser).
// Military is always dark: the pictures are dimmed there and do nothing.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

RowLayout {
    id: chooser
    readonly property var looks: [["auto", "Auto"], ["light", "Light"], ["dark", "Dark"]]
    readonly property bool off: App.skin.military
    spacing: 14
    function step(d) {
        const i = looks.findIndex(l => l[0] === App.lookInUse)
        const to = Math.max(0, Math.min(looks.length - 1, i + d))
        if (i >= 0 && to !== i) App.chooseLook(looks[to][0])
    }
    UiHeading { text: "Appearance"; Layout.alignment: Qt.AlignTop; Layout.preferredHeight: 54; verticalAlignment: Text.AlignVCenter }
    FocusScope {
        implicitWidth: row.implicitWidth
        implicitHeight: row.implicitHeight
        activeFocusOnTab: !chooser.off
        Keys.onLeftPressed: chooser.step(-1)
        Keys.onRightPressed: chooser.step(1)
        Row {
            id: row
            spacing: 12
            Repeater {
                model: chooser.looks
                AbstractButton {
                    id: choice
                    readonly property bool on: App.lookInUse === modelData[0]
                    enabled: !chooser.off
                    focusPolicy: Qt.NoFocus
                    implicitWidth: 90
                    implicitHeight: 60 + 5 + label.implicitHeight
                    onClicked: App.chooseLook(modelData[0])
                    Accessible.name: modelData[1]
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: on
                    ToolTip.visible: hovered; ToolTip.delay: 800
                    ToolTip.text: chooser.off ? "Military is always dark"
                                : modelData[0] === "auto" ? "Follows " + (Look.computer === "Mac" ? "the Mac" : "Windows") + ", in every skin"
                                : modelData[1] + ", in every skin"
                    contentItem: Item {
                        Rectangle {   // the outline of the chosen one
                            width: 90; height: 60; radius: 12
                            color: "transparent"
                            border.width: 3
                            border.color: choice.on ? Look.accent : choice.parent.parent.parent.activeFocus && choice.on ? Look.accent : "transparent"
                        }
                        Item {
                            x: 3; y: 3; width: 84; height: 54
                            opacity: chooser.off ? 0.5 : 1
                            layer.enabled: true
                            Miniature { anchors.fill: parent; dark: modelData[0] === "dark" }
                            // Auto: light on one half, dark on the other.
                            Item {
                                visible: modelData[0] === "auto"
                                x: 42; width: 42; height: 54; clip: true
                                Miniature { x: -42; width: 84; height: 54; dark: true }
                            }
                            Rectangle { anchors.fill: parent; radius: 9; color: "transparent"; border.color: Qt.rgba(Look.text.r, Look.text.g, Look.text.b, 0.18) }
                        }
                        Text {
                            id: label
                            y: 65
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData[1]
                            font.pixelSize: Look.callout
                            font.weight: choice.on ? Font.DemiBold : Font.Normal
                            color: chooser.off ? Look.secondary : Look.text
                        }
                    }
                }
            }
        }
    }
}
