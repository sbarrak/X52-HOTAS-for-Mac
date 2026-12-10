// Test: what the stick sends and shows, writing on its screen, and each alarm tried on the stick (TestTab).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: page
    readonly property int alarms: (App.revision, X52.alarm_count())
    spacing: 12
    UiCard {
        RowLayout {
            spacing: 24
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 4
                UiLabel { text: "On the stick's screen"; color: Look.secondary }
                Rectangle {
                    implicitWidth: 190
                    implicitHeight: lines.implicitHeight + 16
                    radius: 6
                    color: Qt.rgba(0, 0, 0, 0.8)
                    Column {
                        id: lines
                        x: 8; y: 8
                        spacing: 2
                        Repeater {
                            model: 3
                            Text { text: App.screen[index] === "" ? " " : App.screen[index]; color: Qt.rgba(0.4, 0.95, 0.5, 1)
                                   font.family: Look.mono; font.pixelSize: Look.body }
                        }
                    }
                }
                UiNote { visible: App.pluginActive; text: "Shown by X-Plane right now." }
            }
            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                spacing: 8
                UiLabel { text: "Held now"; color: Look.secondary }
                UiLabel { text: App.held === "" ? "Nothing" : App.held; wrapMode: Text.Wrap; Layout.fillWidth: true }
                UiLabel { text: "Last moved"; color: Look.secondary }
                UiLabel { text: App.moved === "" ? "Move the stick, throttle, a rotary or the slider" : App.moved; Layout.fillWidth: true; wrapMode: Text.Wrap }
            }
        }
    }
    UiDivider {}
    UiCard {
        UiLabel { text: "Write on the stick's screen (16 characters a line)"; color: Look.secondary }
        Repeater {
            model: 3
            UiField {
                implicitWidth: 220
                mono: true
                maximumLength: 16
                placeholderText: "Line " + (index + 1)
                text: App.testLines[index]
                onTextEdited: { const l = App.testLines.slice(); l[index] = text; App.testLines = l }
                Accessible.name: "Screen line " + (index + 1)
            }
        }
        RowLayout {
            spacing: 8
            enabled: !App.pluginActive && App.connected
            UiButton { text: "Show on stick"; onClicked: { X52.text(App.testLines[0], App.testLines[1], App.testLines[2]); App.tick() } }
            UiButton { text: "Back to normal"; onClicked: { X52.clear_text(); App.tick() } }
        }
    }
    UiDivider {}
    UiLabel { text: "Alarms: see how each one looks on the stick"; color: Look.secondary }
    UiLabel { visible: page.alarms === 0; text: "No alarms yet. Add some on the Alarms tab."; color: Look.secondary }
    // Takes whatever height the window has left, so a taller window shows more alarms.
    ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        Column {
            spacing: 6
            Repeater {
                model: page.alarms
                Row {
                    spacing: 10
                    UiButton { text: "Try"; enabled: !App.pluginActive && App.connected; onClicked: { X52.alarm_try(index); App.tick() } }
                    UiLabel { text: X52.alarm_name(index); font.weight: Font.Medium; width: 140; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter }
                    UiLabel { text: X52.led_title(X52.alarm_led(index)) + ", " + Rules.effectText(index); color: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
                    UiLabel { visible: App.tried === index; text: "showing for a few seconds"; color: Look.secondary; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
}
