// Uninstall (UninstallView and UninstallState in setup.swift): the plugin, ready-made profiles and guides go, the
// user's own setup is kept or moved to the Recycle Bin, start with Windows is turned off. The program itself is
// removed last, by the installer's uninstaller, once the app has quit.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Window {
    id: win
    width: 620; height: 600
    minimumWidth: 620; maximumWidth: 620; minimumHeight: 600; maximumHeight: 600
    title: "X52 Pro " + Host.version + ": Uninstall"
    color: Look.ground
    flags: Qt.Dialog | Qt.WindowTitleHint | Qt.WindowCloseButtonHint | Qt.WindowMinimizeButtonHint
    signal closeOthers()
    // What is there may have changed while it was in the background (setup run meanwhile).
    onActiveChanged: if (active && !askBox.visible && !doneBox.visible && failed.length === 0) look(App.xplane)

    property bool deleteCustom: false
    property var remove: []
    property var custom: []
    property var unknown: []
    property var missing: []
    property var failed: []
    property bool blocked: false      // X-Plane is running
    property string finalText: ""
    readonly property string bin: Host.platform === "windows" ? "Recycle Bin" : "Trash"
    readonly property string byHand: Host.resources + "/guides/Uninstall by hand.pdf"

    function lines(s) { return s.split("\n").filter(l => l !== "") }
    function look(chosen) {
        X52.uninstall_plan(chosen)
        remove = lines(X52.uninstall_list(0))
        custom = lines(X52.uninstall_list(1))
        unknown = lines(X52.uninstall_list(2))
        missing = lines(X52.uninstall_list(3))
        blocked = Host.sandbox === "" && Host.xplaneRunning()
    }
    function open() {
        if (!visible) { deleteCustom = false; failed = []; look(App.xplane) }
        show(); raise(); requestActivate()
    }

    // Takes everything out, except the program itself. Fills `failed`; a failed step does not stop the others.
    function perform() {
        const chosen = App.xplane
        App.stop()                 // nothing writes into the folders while they are emptied
        look(chosen)               // what is there now
        if (blocked) { App.start(); return }
        let problems = lines(X52.uninstall_remove())
        if (deleteCustom)
            for (const path of custom) { const p = Host.moveToTrash(path); if (p !== "") problems.push(p) }
        X52.uninstall_prune()
        if (Host.loginItem() && !Host.setLoginItem(false)) problems.push("Start with Windows could not be turned off.")
        // Kept after a failure: they hold the chosen X-Plane folder, which a second run needs.
        if (deleteCustom && problems.length === 0) { const p = Host.forgetSettings(); if (p !== "") problems.push(p) }
        if (problems.length === 0) {
            problems = lines(X52.uninstall_forget())
            X52.uninstall_prune()
        }
        failed = problems
        if (problems.length > 0) { App.start(); look(chosen) }
    }
    function run() {
        closeOthers()
        perform()
        if (failed.length > 0 || blocked) return
        let text = deleteCustom ? "Your own profiles and settings are in the " + bin + "." : "Your own profiles and settings were kept."
        if (unknown.length > 0) text += "\n\nLeft in place (not made by X52 Pro):\n" + unknown.join("\n")
        if (missing.length > 0) text += "\n\nNot reachable, so not cleaned:\n" + missing.join("\n")
        text += Host.uninstaller() !== "" ? "\n\nThe X52 Pro program is removed when you quit."
                                          : "\n\nNow delete the X52 Pro program itself."
        finalText = text
        doneBox.open()
    }

    UiAlert {
        id: askBox
        title: "Uninstall X52 Pro?"
        message: win.deleteCustom
            ? "The plugin, ready-made profiles and guides are deleted. Your own profiles and settings go to the " + win.bin + "."
            : "The plugin, ready-made profiles and guides are deleted. Your own profiles and settings are kept."
        other: "Cancel"
        main: "Uninstall"
        destructive: true
        onAccepted: win.run()
    }
    UiAlert {
        id: doneBox
        title: "X52 Pro is uninstalled"
        message: win.finalText
        main: "Quit"
        onAccepted: { Host.runUninstaller(); Qt.quit() }
    }
    Shortcut { sequences: ["Escape"]; enabled: !askBox.visible && !doneBox.visible; onActivated: win.close() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12
        Text { text: "Uninstall X52 Pro"; color: Look.text; font.pixelSize: 20; font.bold: true }
        RowLayout {
            visible: win.blocked
            spacing: 8
            UiLabel { text: "X-Plane is running. Quit it first."; color: Look.orange }
            UiButton { text: "Check again"; onClicked: win.look(App.xplane) }
        }
        UiLabel { text: "Your custom setup: your profiles, calibration and settings." }
        ColumnLayout {
            spacing: 6
            ButtonGroup { id: keep }
            UiRadio { text: "Keep my custom setup"; checked: !win.deleteCustom; ButtonGroup.group: keep; onClicked: win.deleteCustom = false }
            UiRadio { text: "Delete it too (moved to the " + win.bin + ")"; checked: win.deleteCustom; ButtonGroup.group: keep
                      onClicked: win.deleteCustom = true }
        }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: Look.callout
                  text: "Also removed: " + (Host.platform === "windows" ? "start with Windows" : "start at login")
                        + ", the app's settings when you delete your setup, and the program itself. X-Plane's own settings are not touched." }
        ScrollView {
            id: lists
            Layout.fillWidth: true; Layout.fillHeight: true
            implicitWidth: 0
            contentWidth: availableWidth
            ColumnLayout {
                width: lists.availableWidth
                spacing: 10
                UiPathList { Layout.fillWidth: true; title: "Could not remove"; paths: win.failed; colour: Look.orange }
                UiPathList { Layout.fillWidth: true; title: win.deleteCustom ? "Your own files, moved to the " + win.bin : "Your own files, kept"; paths: win.custom }
                UiPathList { Layout.fillWidth: true; title: "Not made by X52 Pro, left in place"; paths: win.unknown }
                UiPathList { Layout.fillWidth: true; title: "X-Plane folders that cannot be reached"; paths: win.missing }
                UiPathList { Layout.fillWidth: true; title: "Will be removed"; paths: win.remove }
            }
        }
        RowLayout {
            spacing: 8
            UiButton { visible: Host.exists(win.byHand); text: "How to remove it by hand"; onClicked: Host.openFolder(win.byHand) }
            Item { Layout.fillWidth: true }
            UiButton { text: "Cancel"; onClicked: win.close() }
            UiButton { text: "Uninstall..."; destructive: true; enabled: !win.blocked; onClicked: askBox.open() }
        }
    }
}
