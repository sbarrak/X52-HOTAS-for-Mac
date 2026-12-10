// The skins in a window of their own, so a choice shows at once in the main window beside it.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Window {
    id: win
    width: Number(Host.setting("skinsWidth", 980)); height: Number(Host.setting("skinsHeight", 720))
    minimumWidth: 700; minimumHeight: 480
    title: "X52 Pro " + Host.version + ": Skins"
    color: Look.ground
    onClosing: { Host.setSetting("skinsWidth", width); Host.setSetting("skinsHeight", height) }
    function open() { App.reloadSkins(); show(); raise(); requestActivate() }
    Shortcut { sequences: ["Escape"]; onActivated: win.close() }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 10
        Loader { Layout.fillWidth: true; Layout.fillHeight: true; active: win.visible; sourceComponent: SkinsPanel {} }
        RowLayout {
            Item { Layout.fillWidth: true }
            UiButton { text: "Close"; onClicked: win.close() }
        }
    }
}
