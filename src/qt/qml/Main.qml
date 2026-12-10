// The app's window: the chosen skin's layout around the open page (SettingsView in skins.swift), the dialogs, and the
// search over it. Closing it leaves the app running in the tray, as the Mac app stays in the menu bar.
import QtQuick
import QtQuick.Window
import X52Native

Window {
    id: window
    property bool systemGlass: false
    width: Math.max(App.skin.minWidth, 1120)
    height: Math.max(App.skin.minHeight, 752)
    minimumWidth: App.skin.minWidth
    minimumHeight: App.skin.minHeight
    visible: true
    title: "X52 Pro " + Host.version + " - " + App.skin.name
    color: systemGlass && App.skin.seeThrough !== "" ? "transparent" : Look.ground

    onVisibilityChanged: { App.windowVisible = window.visible && window.visibility !== Window.Minimized; App.sightChanged() }
    onActiveChanged: if (active) App.sync()

    Component.onCompleted: {
        App.ui = dialogs
        App.start()
        systemGlass = Host.applyGlass(window)
    }

    Loader {
        id: layout
        anchors.fill: parent
        sourceComponent: {
            switch (App.skin.layout) {
            default: return glass
            }
        }
    }
    Component { id: glass; GlassWindow {} }

    Dialogs {
        id: dialogs
        onOpenSkins: skinsWindow.show()
        onOpenCalibration: calibrationWindow.open()
        onOpenPagesEditor: pagesWindow.open()
    }
    SkinsWindow { id: skinsWindow }
    CalibrationWindow { id: calibrationWindow }
    PagesWindow { id: pagesWindow }
}
