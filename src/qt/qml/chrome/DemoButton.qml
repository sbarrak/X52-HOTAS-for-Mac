// A short show on the stick: lights, colours and the screen. Stop ends it early.
import QtQuick
import X52Native

UiButton {
    text: App.demoRunning ? "Stop" : "Demo"
    iconName: App.demoRunning ? "stop" : "play"
    implicitWidth: 76
    capsule: true
    enabled: App.demoRunning || (App.connected && !App.pluginActive)
    onClicked: { X52.demo(App.demoRunning ? 0 : 1); App.tick() }
    tip: App.pluginActive ? "The Demo is not available while X-Plane drives the stick."
         : !App.connected ? "Connect the stick to see the Demo."
         : "See what the stick can do: lights, colours and the screen, for a few seconds. Your profile is not changed."
}
