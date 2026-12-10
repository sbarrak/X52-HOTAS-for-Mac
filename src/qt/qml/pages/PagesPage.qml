// The Pages tab: the radio screens, an overview of the pages, and the button to the editor window (PagesTab).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: page
    spacing: 12
    readonly property int radioSide: (App.revision, App.get("radio_side"))
    HelpLine { topic: "screen pages"; short: "Screen pages of your own."
               info: "Screen pages of your own: rows of text, live dataref values, and links to more pages. The list is the left wheel's order: move any page, built-in ones too, or skip it with the eye." }
    UiCard {
        RowLayout {
            spacing: 8
            UiLabel { text: "Radio screens:"; Layout.alignment: Qt.AlignTop }
            ColumnLayout {
                spacing: 6
                UiRadio { text: "Classic: one radio per screen (COM1 / NAV1, COM2 / NAV2, ADF)"; checked: page.radioSide === 0; onClicked: App.set("radio_side", 0) }
                UiRadio { text: "Side by side: COM 1+2, NAV 1+2, ADF 1+2"; checked: page.radioSide === 1; onClicked: App.set("radio_side", 1) }
            }
        }
    }
    RowLayout {
        spacing: 10
        UiButton { text: "Open pages editor..."; onClicked: App.ui.openPagesEditor() }
        RestorePagesButton {}
    }
    UiCard {
        fill: true
        Layout.fillHeight: true
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 24
            Rectangle {
                Layout.preferredWidth: 300
                Layout.fillHeight: true
                Layout.minimumHeight: 240
                radius: 6
                color: "transparent"
                border.color: Qt.rgba(Look.gray.r, Look.gray.g, Look.gray.b, 0.25)
                WheelList { anchors.fill: parent; anchors.margins: 1 }
            }
            PagePreview { Layout.alignment: Qt.AlignTop }
            Item { Layout.fillWidth: true }
        }
    }
}
