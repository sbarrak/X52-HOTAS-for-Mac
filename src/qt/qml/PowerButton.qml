// The plugin's switch as one round button (PowerButton in home.swift): green when the plugin is on and red when it
// is off. `size` is the disc; a ring of its colour goes round it.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import X52Native

AbstractButton {
    id: power
    property real size: 62
    readonly property color colour: App.pluginEnabled ? Look.green : Look.red
    implicitWidth: size + 8; implicitHeight: size + 8
    focusPolicy: Qt.StrongFocus
    onClicked: { X52.set_plugin_enabled(App.pluginEnabled ? 0 : 1); App.tick() }
    Accessible.name: "X-Plane plugin"
    Accessible.description: App.pluginEnabled ? "On" : "Off"
    ToolTip.visible: hovered; ToolTip.delay: 800
    ToolTip.text: "Switches the X-Plane plugin on or off. Off: the plugin does nothing in X-Plane, and X-Plane's own Joystick settings are in charge. Takes effect within a second and is kept until you switch it back on."
    background: Item {
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: 3
            border.color: power.visualFocus ? Look.accent : Qt.rgba(power.colour.r, power.colour.g, power.colour.b, 0.35)
        }
        Rectangle {
            anchors.centerIn: parent
            width: power.size; height: power.size; radius: power.size / 2
            color: power.colour
            border.color: Qt.rgba(1, 1, 1, 0.35)
            opacity: power.down ? 0.8 : 1
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(power.colour.r, power.colour.g, power.colour.b, 0.45)
                                        shadowBlur: App.pluginEnabled ? 0.6 : 0.2; shadowVerticalOffset: 2 }
        }
    }
    contentItem: Item { Icon { anchors.centerIn: parent; name: "power"; size: Math.round(power.size * 0.45); colour: "white" } }
}
