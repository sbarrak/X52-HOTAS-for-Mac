// The setup window: finds X-Plane 12, asks what to install and installs it (SetupView in setup.swift). The file work
// is the shared C++ (src/platform/setup.cpp). On Windows the installer has put the app in place already, so the
// Mac's "drag it to Applications first" step has no counterpart.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Window {
    id: win
    width: 580; height: 580
    minimumWidth: 580; maximumWidth: 580; minimumHeight: 580; maximumHeight: 580
    title: "X52 Pro " + Host.version + ": Setup"
    color: Look.ground
    flags: Qt.Dialog | Qt.WindowTitleHint | Qt.WindowCloseButtonHint | Qt.WindowMinimizeButtonHint

    property int step: 0            // 0 X-Plane folder, 1 what to install, 2 result
    property var found: []
    property string folder: ""      // the X-Plane folder shown, or confirmed after step 0
    property string note: ""
    property bool plugin: true
    property bool profiles: true
    property bool guides: true
    property var done: []
    property var kept: []
    property var failed: []
    property var beside: []
    property bool xplaneRunning: false
    property int profileCount: 0

    function lines(s) { return s.split("\n").filter(l => l !== "") }
    function begin() {
        const current = App.xplane
        let list = lines(X52.find_xplane())
        if (current !== "" && list.indexOf(current) < 0) list.unshift(current)
        found = list
        folder = current === "" ? (list[0] || "") : current
        step = 0
        note = ""
        const last = X52.setup_last_choice()
        plugin = last === 0 || (last & 1) !== 0
        profiles = last === 0 || (last & 2) !== 0
        guides = last === 0 || (last & 4) !== 0
        done = []; kept = []; failed = []; beside = []
        profileCount = X52.setup_profile_count()
    }
    // Opened by itself on a computer already set up (a newer app): straight to "What to install".
    function resume() { if (X52.setup_last_choice() !== 0 && folder !== "") step = 1 }
    function open(byItself) {
        if (!visible) begin()
        if (byItself) resume()
        show(); raise(); requestActivate()
    }
    function useFolder(path) {
        if (!X52.valid_xplane(path)) { note = "That folder is not an X-Plane 12 install (it has no Resources/plugins)."; return }
        note = ""
        if (found.indexOf(path) < 0) found = found.concat([path])
        folder = path
    }
    // Without an X-Plane folder only the guides can be installed.
    function guidesOnly() { folder = ""; plugin = false; profiles = false; guides = true; step = 1 }
    function install() {
        X52.setup_install(folder, plugin ? 1 : 0, profiles ? 1 : 0, guides ? 1 : 0)
        done = lines(X52.setup_report(0))
        kept = lines(X52.setup_report(1))
        failed = lines(X52.setup_report(2))
        beside = lines(X52.setup_report(3))
        step = 2
        App.reloadSkins()      // the skins may be new
        App.sync()             // and so may the profiles
        App.refreshPlugin()
    }
    onStepChanged: if (step === 1) xplaneRunning = Host.xplaneRunning()

    FolderDialog {
        id: folderDialog
        title: "Choose your X-Plane 12 folder"
        onAccepted: win.useFolder(Host.urlToPath(selectedFolder))
    }
    Shortcut { sequences: ["Escape"]; onActivated: win.close() }
    // Return presses the step's main button.
    Shortcut {
        sequences: ["Return", "Enter"]
        onActivated: {
            if (win.step === 0) { if (win.folder === "") folderDialog.open(); else { App.useXPlane(win.folder); win.step = 1 } }
            else if (win.step === 1) { if (win.plugin || win.profiles || win.guides) win.install() }
            else win.close()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        // ---- 0: the X-Plane folder
        ColumnLayout {
            visible: win.step === 0
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 14
            Text { text: "Set up X52 Pro: your X-Plane 12 folder"; color: Look.text; font.pixelSize: 20; font.bold: true }
            UiLabel {
                Layout.fillWidth: true; wrapMode: Text.Wrap
                text: win.found.length === 0 && win.folder === "" ? "X-Plane 12 was not found. Choose its folder (the one that holds Resources)."
                    : win.found.length > 1 ? "X-Plane 12 was found in these places. Pick the one to use." : "X-Plane 12 was found here:"
            }
            ColumnLayout {
                spacing: 6
                ButtonGroup { id: places }
                Repeater {
                    model: win.found
                    UiRadio { text: modelData; checked: win.folder === modelData; ButtonGroup.group: places; onClicked: win.folder = modelData }
                }
            }
            UiLabel { visible: win.note !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.orange; text: win.note }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 8
                UiButton { text: "Not now"; onClicked: win.close() }
                Item { Layout.fillWidth: true }
                UiButton { visible: win.folder === ""; text: "Install the guides only"; onClicked: win.guidesOnly() }
                UiButton { text: win.folder === "" ? "Choose folder..." : "Choose another..."; prominent: win.folder === ""
                           onClicked: folderDialog.open() }
                UiButton { visible: win.folder !== ""; text: "Use this folder"; prominent: true
                           onClicked: { App.useXPlane(win.folder); win.step = 1 } }
            }
        }

        // ---- 1: what to install
        ColumnLayout {
            visible: win.step === 1
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 14
            Text { text: "What to install"; color: Look.text; font.pixelSize: 20; font.bold: true }
            UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; color: Look.secondary; font.pixelSize: Look.callout
                      text: win.folder === "" ? "No X-Plane folder: only the guides can be installed." : "Into " + win.folder }
            UiCheck { text: "The X-Plane plugin"; checked: win.plugin; enabled: win.folder !== ""; onToggled: win.plugin = checked }
            UiCheck { text: win.profileCount + " ready-made aircraft profiles"; checked: win.profiles; enabled: win.folder !== ""
                      onToggled: win.profiles = checked }
            UiCheck { Layout.fillWidth: true; checked: win.guides; onToggled: win.guides = checked
                      text: "Guides and skins: the manual, the button maps and the skins, in Documents/X52 Pro" }
            UiLabel { text: "Your own profiles, and guides or skins you edited, are never overwritten."; font.pixelSize: Look.callout }
            UiLabel { visible: win.xplaneRunning; text: "X-Plane is running: restart it after installing."; color: Look.orange }
            Item { Layout.fillHeight: true }
            RowLayout {
                spacing: 8
                UiButton { text: "Not now"; onClicked: win.close() }
                Item { Layout.fillWidth: true }
                UiButton { text: "Back"; onClicked: win.step = 0 }
                UiButton { text: "Install"; prominent: true; enabled: win.plugin || win.profiles || win.guides; onClicked: win.install() }
            }
        }

        // ---- 2: the result
        ColumnLayout {
            visible: win.step === 2
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 14
            Text { text: win.failed.length === 0 ? "Installed" : "Installed, with problems"; color: Look.text; font.pixelSize: 20; font.bold: true }
            ScrollView {
                id: result
                Layout.fillWidth: true; Layout.fillHeight: true
                implicitWidth: 0
                contentWidth: availableWidth
                ColumnLayout {
                    width: result.availableWidth
                    spacing: 10
                    UiLabel { text: App.plural(win.done.length, "file") + " installed." }
                    UiPathList { Layout.fillWidth: true; title: "Could not install"; paths: win.failed; colour: Look.orange }
                    UiPathList { Layout.fillWidth: true; title: "Your own files, left as they are"; paths: win.kept }
                    UiPathList { Layout.fillWidth: true; title: "New versions, saved beside the files you edited"; paths: win.beside }
                    ColumnLayout {
                        visible: win.done.some(p => p.endsWith(".xpl") || p.endsWith(".x52"))
                        Layout.fillWidth: true
                        spacing: 10
                        UiLabel { text: "Restart X-Plane to load what was installed."; font.bold: true }
                        EmptyProfileAdvice { Layout.fillWidth: true }
                        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: Look.callout; color: Look.secondary
                                  text: "X52 Pro needs no keyboard permission, and the ready-made profiles type no keys." }
                    }
                }
            }
            RowLayout {
                spacing: 8
                UiButton { visible: win.guides; text: "Open guides"; onClicked: App.openGuides() }
                Item { Layout.fillWidth: true }
                UiButton { visible: win.failed.length > 0; text: "Try again"; onClicked: win.step = 1 }
                UiButton { text: "Done"; prominent: true; onClicked: win.close() }
            }
        }
    }
}
