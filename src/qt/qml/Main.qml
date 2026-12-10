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
    // Started with Windows (--hidden): only the tray icon, as the Mac app at login. With no tray, the window shows.
    visible: !Qt.application.arguments.includes("--hidden") || !Tray.available()
    title: "X52 Pro " + Host.version + " - " + App.skin.name
    color: systemGlass && App.skin.seeThrough !== "" ? "transparent" : Look.ground

    onVisibilityChanged: { App.windowVisible = window.visible && window.visibility !== Window.Minimized; App.sightChanged() }
    onActiveChanged: if (active) App.sync()

    Component.onCompleted: {
        App.ui = dialogs
        App.start()
        systemGlass = Host.applyGlass(window)
        Tray.setStatus(trayStatus)
        Tray.setLoginItem(trayLogin)
        // On top: not set up yet, or a newer app found older files (not when started hidden with Windows).
        if (window.visible && X52.setup_needed(App.xplane)) setupWindow.open(true)
    }

    Loader {
        id: layout
        anchors.fill: parent
        sourceComponent: {
            switch (App.skin.layout) {
            case "glass": return glass
            case "sidebar": return navigator
            case "workbench": return hangarWindow
            case "home": return homeWindow
            default: return classic
            }
        }
    }
    Component { id: glass; GlassWindow {} }
    Component { id: classic; ClassicWindow {} }
    Component { id: navigator; NavigatorWindow {} }
    Component { id: hangarWindow; HangarWindow {} }
    Component { id: homeWindow; HomeWindow {} }

    function bringUp() {
        if (window.visibility === Window.Minimized || !window.visible) window.showNormal()
        window.raise()
        window.requestActivate()
    }
    // The tray menu (the Mac's menu bar icon).
    Connections {
        target: Tray
        function onChosen(what) {
            switch (what) {
            case "open": window.bringUp(); break
            case "about":
                window.bringUp()
                dialogs.tell("X52 Pro " + Host.version,
                             "Modes, macros, screen and lights for the Saitek / Logitech X52 and X52 Pro, for X-Plane 12.\n\n"
                             + "Developed by Sergio Barrak\nhttps://github.com/sbarrak/X52-HOTAS-for-Mac\n\n"
                             + "MIT licence. Not affiliated with Laminar Research, Logitech or Saitek.")
                break
            case "update": updates.checkByHand(); break
            case "autoUpdate": updates.toggleAutomatic(); break
            case "feedback": Host.openUrl(X52.feedback_url(Host.version, Host.systemVersion)); break
            case "pages": pagesWindow.open(); break
            case "calibrate": calibrationWindow.open(); break
            case "guides": App.openGuides(); break
            case "setup": setupWindow.open(false); break
            case "classic": App.chooseSkin("Classic"); break
            case "uninstall": uninstallWindow.open(); break
            case "login": App.setLoginItem(!App.loginItem); break
            case "quit": Qt.quit(); break
            }
        }
    }
    readonly property string trayStatus: App.statusText
    onTrayStatusChanged: Tray.setStatus(trayStatus)
    readonly property bool trayLogin: App.loginItem
    onTrayLoginChanged: Tray.setLoginItem(trayLogin)

    Dialogs {
        id: dialogs
        onOpenSetup: setupWindow.open(false)
        onOpenUninstall: uninstallWindow.open()
        onOpenSkins: skinsWindow.open()
        onOpenCalibration: calibrationWindow.open()
        onOpenPagesEditor: pagesWindow.open()
    }
    UpdateFlow { id: updates }
    SetupWindow { id: setupWindow }
    UninstallWindow {
        id: uninstallWindow
        onCloseOthers: { setupWindow.close(); skinsWindow.close(); calibrationWindow.close(); pagesWindow.close() }
    }
    SkinsWindow { id: skinsWindow }
    CalibrationWindow { id: calibrationWindow }
    PagesWindow { id: pagesWindow }
}
