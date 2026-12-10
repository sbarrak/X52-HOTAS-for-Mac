// A question or message inside a window of its own (the Mac's NSAlert), in the app's look: a title, words, and
// up to two buttons. `main` is pressed by Return; `other` ("" for none) closes it, as Escape does.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

Popup {
    id: alert
    property string title: ""
    property string message: ""
    property string main: "OK"
    property string other: ""
    property bool destructive: false
    property string link: ""        // an address shown under the words, e.g. the release page
    property string linkText: ""
    signal accepted()
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 420
    modal: true
    closePolicy: other !== "" ? Popup.CloseOnEscape : Popup.NoAutoClose
    padding: 20
    onOpened: mainButton.forceActiveFocus()
    background: Rectangle { radius: 12; color: Look.window; border.color: Look.hairline }
    contentItem: ColumnLayout {
        spacing: 10
        Label { text: alert.title; font.pixelSize: 15; font.weight: Font.DemiBold; color: Look.text; Layout.fillWidth: true; wrapMode: Text.Wrap }
        Label { Layout.fillWidth: true; visible: text !== ""; text: alert.message; wrapMode: Text.Wrap; color: Look.text; font.pixelSize: 12 }
        Label {
            visible: alert.link !== ""
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.StyledText
            text: "<a href=\"" + alert.link + "\">" + alert.linkText + "</a>"
            linkColor: Look.accent
            font.pixelSize: Look.small
            onLinkActivated: url => Host.openUrl(url)
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 8
            UiButton { visible: alert.other !== ""; text: alert.other; onClicked: alert.close() }
            UiButton {
                id: mainButton
                text: alert.main
                destructive: alert.destructive
                prominent: !alert.destructive
                onClicked: { alert.close(); alert.accepted() }
                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
            }
        }
    }
}
