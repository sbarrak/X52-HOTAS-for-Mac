// The bar below a glass-layout page: the stick and the plugin switch on the left, the pages in the middle, the
// stick's mode on the right. The plugin switch works; the page buttons show that only Home exists so far.
import QtQuick
import QtQuick.Controls.Basic

Item {
    id: dock
    height: 60
    signal openPage(int page)

    component Pill: Rectangle {
        radius: height / 2
        color: Look.card
        border.color: Look.cardEdge
    }

    // ---- The stick and the plugin
    Pill {
        anchors.left: parent.left; anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 205; height: 48
        Row {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Rectangle {
                width: 8; height: 8; radius: 4
                anchors.verticalCenter: parent.verticalCenter
                color: stick.connected ? Look.swatch[1] : Look.secondary
            }
            Text {
                width: 78
                anchors.verticalCenter: parent.verticalCenter
                text: stick.connected ? "X52 Pro" : "No stick"
                color: Look.text
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
        Switch {
            id: plugin
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            checked: stick.pluginEnabled
            onToggled: stick.setPluginEnabled(checked)
            indicator: Rectangle {
                implicitWidth: 44; implicitHeight: 24; radius: 12
                color: plugin.checked ? Look.swatch[1] : Look.faint
                Rectangle {
                    x: plugin.checked ? parent.width - width - 2 : 2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 20; radius: 10
                    color: "white"
                    Behavior on x { NumberAnimation { duration: 120 } }
                }
            }
            Accessible.name: "X-Plane plugin"
            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: checked ? "The X-Plane plugin is on" : "The X-Plane plugin is off: X-Plane's own joystick settings are in charge"
        }
    }

    // ---- The pages
    Pill {
        anchors.centerIn: parent
        height: 48
        width: pages.width + 12
        Row {
            id: pages
            anchors.centerIn: parent
            spacing: 4
            Rectangle {
                width: 90; height: 38; radius: 19
                color: Look.dark ? Qt.rgba(0.75, 0.45, 0.95, 0.35) : Qt.rgba(0.85, 0.65, 0.98, 0.55)
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Icon { name: "home"; size: 17; colour: Look.dark ? "#e7c4ff" : "#8a3ec2"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Home"; color: Look.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
            }
            Repeater {
                // [icon, page, separator before]
                model: [["buttons", 6, true], ["lights", 0, true], ["alarms", 2, false], ["clock", 3, true],
                        ["axes", 7, true], ["test", 4, false], ["skins", 8, true]]
                Row {
                    spacing: 4
                    Rectangle { visible: modelData[2]; width: 1; height: 22; color: Look.hairline; anchors.verticalCenter: parent.verticalCenter }
                    Item {
                        width: 38; height: 38
                        Icon { anchors.centerIn: parent; name: modelData[0]; size: 18 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dock.openPage(modelData[1]) }
                    }
                }
            }
        }
    }

    // ---- The stick's mode
    Pill {
        anchors.right: parent.right; anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 172; height: 48
        Row {
            anchors.centerIn: parent
            spacing: 4
            Text {
                text: "MODE"
                color: Look.secondary
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: 6
            }
            Repeater {
                model: 3
                Rectangle {
                    readonly property bool here: index + 1 === Math.max(1, Math.min(3, stick.mode))
                    width: 32; height: 32; radius: 16
                    color: here ? Qt.rgba(Look.blue.r, Look.blue.g, Look.blue.b, 0.25) : "transparent"
                    border.color: here ? Look.blue : "transparent"
                    border.width: 2
                    Text {
                        anchors.centerIn: parent
                        text: index + 1
                        color: Look.text
                        font.pixelSize: 14
                        font.weight: here ? Font.Bold : Font.Normal
                    }
                }
            }
        }
        Accessible.name: "The stick's mode: " + stick.mode
    }
}
