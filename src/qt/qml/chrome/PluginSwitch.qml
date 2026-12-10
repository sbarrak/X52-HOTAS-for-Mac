// The switch for the X-Plane plugin: green on, red off.
import QtQuick
import X52Native

UiButton {
    readonly property string helpText: "Switches the X-Plane plugin on or off. Off: the plugin does nothing in X-Plane, and X-Plane's own Joystick settings are in charge. Takes effect within a second and is kept until you switch it back on."
    text: App.pluginEnabled ? "Plugin on" : "Plugin off"
    implicitWidth: 104
    onClicked: { X52.set_plugin_enabled(App.pluginEnabled ? 0 : 1); App.tick() }
    tip: helpText
    Rectangle {
        width: 9; height: 9; radius: 4.5
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        color: App.pluginEnabled ? Look.green : Look.red
    }
}
