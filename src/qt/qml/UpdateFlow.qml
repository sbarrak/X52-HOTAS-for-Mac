// Updates (the AppDelegate's update parts in main.swift): a check when the app starts and every ten minutes while
// it runs, asking GitHub at most once a day; the offer shown by itself at most once a day, never during a flight;
// "Check for updates..." in the tray asks at once. The work is in updater.cpp.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Window
import X52Native

Item {
    id: flow
    anchors.fill: parent
    property bool automatic: Host.flag("checkForUpdates", true)
    property var newRelease: null
    property bool byHand: false
    property bool checking: false

    function now() { return Host.now() }
    function due(key) { return X52.new_day(Number(Host.setting(key, 0)), now()) }
    function remembered() {
        try {
            const r = JSON.parse(Host.setting("updateFound", ""))
            if (r && r.version && X52.version_newer(Host.version, r.version) && Updater.trustedAddress(r.page)) return r
        } catch (e) {}
        return null
    }
    function setNewRelease(r) {
        newRelease = r
        Host.setSetting("updateFound", JSON.stringify(r))
        Tray.setUpdateLine("Update available: " + r.version + "...", true)
    }
    function clearNewRelease() {
        newRelease = null
        Host.removeSetting("updateFound")
        Tray.setUpdateLine("Check for updates...", true)
    }
    function automaticCheck() {
        if (!automatic || checking) return
        if (!due("lastUpdateCheck")) { prompt(); return }
        checking = true
        byHand = false
        Updater.check()
    }
    // At most once a day, and never over a flight (while X-Plane drives the stick) or over another question.
    function prompt() {
        if (!automatic || !due("lastUpdatePrompt") || !newRelease || App.pluginActive || offer.visible || App.ui.busy) return
        showOffer(newRelease)
    }
    function checkByHand() {
        if (newRelease) { showOffer(newRelease); return }
        Tray.setUpdateLine("Check for updates...", false)
        checking = true
        byHand = true
        Updater.check()
    }
    function toggleAutomatic() {
        automatic = !automatic
        Host.setSetting("checkForUpdates", automatic)
        Tray.setAutoUpdate(automatic)
        if (automatic) Qt.callLater(automaticCheck)
    }
    function showOffer(r) {
        Host.setSetting("lastUpdatePrompt", now())   // by hand too: it has been seen today
        const window = flow.Window.window
        if (window) { window.showNormal(); window.raise(); window.requestActivate() }
        offer.release = r
        offer.inPlace = Updater.canUpdate(r)
        offer.open()
    }

    Component.onCompleted: {
        Tray.setAutoUpdate(automatic)
        const r = remembered()
        if (r) setNewRelease(r)
        firstCheck.start()
    }
    Timer { id: firstCheck; interval: 1000; onTriggered: flow.automaticCheck() }
    Timer { interval: 600000; repeat: true; running: true; onTriggered: flow.automaticCheck() }

    Connections {
        target: Updater
        function onChecked(result) {
            flow.checking = false
            Tray.setUpdateLine(flow.newRelease ? "Update available: " + flow.newRelease.version + "..." : "Check for updates...", true)
            if (result.outcome !== "failed") Host.setSetting("lastUpdateCheck", flow.now())
            if (result.outcome === "newer") flow.setNewRelease({ version: result.version, page: result.page,
                                                                 installer: result.installer, signature: result.signature,
                                                                 summary: result.summary })
            if (result.outcome === "current") flow.clearNewRelease()
            if (!flow.byHand) { flow.prompt(); return }
            flow.byHand = false
            if (result.outcome === "newer") flow.showOffer(flow.newRelease)
            else if (result.outcome === "current") App.ui.tell("X52 Pro is up to date", "You have the latest version (" + Host.version + ").")
            else App.ui.tell("Could not check for updates", result.why + " Check your internet connection and try again.")
        }
        function onProgress(fraction, text, cancellable) {
            progressWindow.text = text
            progressWindow.fraction = fraction
            progressWindow.cancellable = cancellable
            if (!progressWindow.visible) { progressWindow.show(); progressWindow.raise() }
        }
        function onFailed(why, page) {
            progressWindow.close()
            failure.page = page
            failure.message = why + " You can download the new version from the release page."
            const window = flow.Window.window
            if (window) { window.showNormal(); window.raise() }
            failure.open()
        }
        function onInstalling() { Qt.quit() }
    }

    UiAlert {
        id: offer
        property var release: null
        property bool inPlace: false
        title: release ? "A new version is available: " + release.version : ""
        message: "There is a new update." + (release && release.summary ? " " + release.summary : "") + "\n\n"
                 + "You have " + Host.version + ". " + (inPlace
                    ? "Update and restart downloads the new version, checks it and opens it. Later keeps the one you have."
                    : "The release page has the download and what changed.")
                 + "\n\nThank you for using X52 Pro."
        link: release ? release.page : ""
        linkText: release ? "See what is new in " + release.version : ""
        main: inPlace ? "Update and restart" : "Open release page"
        other: "Later"
        onAccepted: if (inPlace) Updater.start(release); else Host.openUrl(release.page)
    }
    UiAlert {
        id: failure
        property string page: ""
        title: "X52 Pro was not updated"
        main: "Open release page"
        other: "Close"
        onAccepted: if (page !== "") Host.openUrl(page)
    }

    Window {
        id: progressWindow
        property string text: ""
        property real fraction: 0
        property bool cancellable: true
        width: 360; height: 110
        minimumWidth: 360; maximumWidth: 360; minimumHeight: 110; maximumHeight: 110
        title: "Updating X52 Pro"
        color: Look.ground
        flags: Qt.Dialog | Qt.WindowTitleHint
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8
            UiLabel { text: progressWindow.text }
            ProgressBar {
                Layout.fillWidth: true
                from: 0; to: 1
                value: Math.max(0, progressWindow.fraction)
                indeterminate: progressWindow.fraction < 0
            }
            RowLayout {
                Item { Layout.fillWidth: true }
                UiButton { text: "Cancel"; enabled: progressWindow.cancellable; onClicked: { Updater.cancel(); progressWindow.close() } }
            }
        }
    }
}
