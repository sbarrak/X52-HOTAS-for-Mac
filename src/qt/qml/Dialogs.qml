// The questions the app asks (the Mac app's NSAlert and open/save panels): a name, a yes or no, a message, a file or a
// folder. App.ui points here. Each one calls back when answered; Escape cancels.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import X52Native

Item {
    id: dialogs
    anchors.fill: parent
    // A question is up: the update offer waits rather than cover it.
    readonly property bool busy: nameBox.visible || confirmBox.visible || tellBox.visible
    signal openSetup()
    signal openUninstall()
    signal openSkins()
    signal openCalibration()
    signal openPagesEditor()

    // ---- A name: title, message, text, action, accept(name) -> "" or why not, done(ok)
    property var nameJob: null
    function askName(job) {
        nameJob = job
        nameProblem.text = ""
        nameField.text = job.text || ""
        nameBox.open()
        nameField.selectAll()
        nameField.forceActiveFocus()
    }
    Popup {
        id: nameBox
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 440
        modal: true
        closePolicy: Popup.CloseOnEscape
        padding: 20
        property bool answered: false
        onOpened: answered = false
        onClosed: if (!answered && dialogs.nameJob) { const j = dialogs.nameJob; dialogs.nameJob = null; if (j.done) j.done(false) }
        background: Rectangle { radius: 12; color: Look.window; border.color: Look.hairline }
        contentItem: ColumnLayout {
            spacing: 10
            Label { text: dialogs.nameJob ? dialogs.nameJob.title : ""; font.pixelSize: 15; font.weight: Font.DemiBold; color: Look.text }
            Label {
                Layout.fillWidth: true
                text: dialogs.nameJob ? dialogs.nameJob.message : ""
                wrapMode: Text.Wrap; color: Look.text; font.pixelSize: 12
            }
            UiField { id: nameField; Layout.fillWidth: true; onAccepted: nameBox.accept() }
            Label { id: nameProblem; Layout.fillWidth: true; visible: text !== ""; wrapMode: Text.Wrap; color: Look.orange; font.pixelSize: 12 }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                UiButton { text: "Cancel"; onClicked: nameBox.close() }
                UiButton { text: dialogs.nameJob ? dialogs.nameJob.action : "OK"; prominent: true; onClicked: nameBox.accept() }
            }
        }
        function accept() {
            const j = dialogs.nameJob
            if (!j) return
            const problem = j.accept ? j.accept(nameField.text) : ""
            if (problem) { nameProblem.text = problem; return }
            answered = true
            dialogs.nameJob = null
            close()
            if (j.done) j.done(true)
        }
    }

    // ---- Yes or no: the action happens only on yes
    property var confirmJob: null
    function confirm(title, message, action, yes) {
        confirmJob = { title: title, message: message, action: action, yes: yes }
        confirmBox.open()
    }
    Popup {
        id: confirmBox
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 420
        modal: true
        closePolicy: Popup.CloseOnEscape
        padding: 20
        background: Rectangle { radius: 12; color: Look.window; border.color: Look.hairline }
        contentItem: ColumnLayout {
            spacing: 10
            Label { text: dialogs.confirmJob ? dialogs.confirmJob.title : ""; font.pixelSize: 15; font.weight: Font.DemiBold; color: Look.text
                    Layout.fillWidth: true; wrapMode: Text.Wrap }
            Label { Layout.fillWidth: true; text: dialogs.confirmJob ? dialogs.confirmJob.message : ""; wrapMode: Text.Wrap; color: Look.text; font.pixelSize: 12 }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                UiButton { text: "Cancel"; onClicked: confirmBox.close() }
                UiButton {
                    text: dialogs.confirmJob ? dialogs.confirmJob.action : "OK"
                    destructive: true
                    onClicked: { const j = dialogs.confirmJob; confirmBox.close(); if (j && j.yes) j.yes() }
                }
            }
        }
    }

    // ---- A message, with an optional second button (e.g. "Show in folder")
    property var tellJob: null
    function tell(title, message, extra, extraAction) {
        tellJob = { title: title, message: message || "", extra: extra || "", extraAction: extraAction }
        tellBox.open()
    }
    Popup {
        id: tellBox
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: 420
        modal: true
        closePolicy: Popup.CloseOnEscape
        padding: 20
        background: Rectangle { radius: 12; color: Look.window; border.color: Look.hairline }
        contentItem: ColumnLayout {
            spacing: 10
            Label { text: dialogs.tellJob ? dialogs.tellJob.title : ""; font.pixelSize: 15; font.weight: Font.DemiBold; color: Look.text
                    Layout.fillWidth: true; wrapMode: Text.Wrap }
            Label { Layout.fillWidth: true; visible: text !== ""; text: dialogs.tellJob ? dialogs.tellJob.message : ""; wrapMode: Text.Wrap
                    color: Look.text; font.pixelSize: 12 }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 8
                UiButton {
                    visible: dialogs.tellJob && dialogs.tellJob.extra !== ""
                    text: dialogs.tellJob ? dialogs.tellJob.extra : ""
                    onClicked: { const j = dialogs.tellJob; tellBox.close(); if (j && j.extraAction) j.extraAction() }
                }
                UiButton { text: "OK"; prominent: true; onClicked: tellBox.close() }
            }
        }
    }

    // ---- Files and folders: the system's own dialogs
    property var fileDone: null
    function chooseFolder(title, done) { fileDone = done; folderDialog.title = title; folderDialog.open() }
    function chooseFile(title, filter, done) {
        fileDone = done
        fileDialog.title = title
        fileDialog.nameFilters = [filter]
        fileDialog.fileMode = FileDialog.OpenFile
        fileDialog.open()
    }
    function saveFile(title, name, filter, done) {
        fileDone = done
        fileDialog.title = title
        fileDialog.nameFilters = [filter]
        fileDialog.fileMode = FileDialog.SaveFile
        fileDialog.currentFile = "file:///" + name
        fileDialog.open()
    }
    FolderDialog {
        id: folderDialog
        onAccepted: { const d = dialogs.fileDone; dialogs.fileDone = null; if (d) d(Host.urlToPath(selectedFolder)) }
    }
    FileDialog {
        id: fileDialog
        onAccepted: { const d = dialogs.fileDone; dialogs.fileDone = null; if (d) d(Host.urlToPath(selectedFile)) }
    }
}
