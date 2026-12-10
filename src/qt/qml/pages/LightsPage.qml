// Lights: a colour for every light, in every mode, with the pinkie released or held (LightsTab in main.swift). The
// cells come in as a wave from the top left once the page has arrived and stopped moving.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ScrollView {
    id: page
    contentWidth: availableWidth
    readonly property int count: X52.led_count()
    property bool shown: false
    property var cells: ({})
    Timer { interval: 350 + 270; running: !page.shown; onTriggered: page.shown = true }
    Component.onCompleted: if (Host.reduceMotion()) shown = true
    function delay(row, column) { return (row + column) * 35 + ((row * 7 + column * 13) % 5) * 12 }

    ColumnLayout {
        width: page.availableWidth - 8
        spacing: 10
        LightPriority { here: 0 }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            UiLabel { text: "Colours for" }
            UiSegmented {
                titles: ["Pinkie released", "Pinkie held"]
                cellWidth: 148
                current: App.lightsPinkie ? 1 : 0
                onPicked: i => App.lightsPinkie = i === 1
                Accessible.name: "Colours for"
            }
            Item { Layout.fillWidth: true }
            UiLabel { text: "On the stick now: " + App.layerText; font.bold: true }
        }
        UiCard {
            GridLayout {
                columns: 4
                columnSpacing: 18
                rowSpacing: 9
                UiLabel { text: "Light"; color: Look.secondary; Layout.fillWidth: true }
                Repeater {
                    model: 3
                    Row {
                        Layout.fillWidth: true
                        readonly property int mode: index + 1
                        readonly property bool here: App.mode === mode && App.shift === App.lightsPinkie
                        spacing: 4
                        Item {   // the column keeps its width whether or not it is the one in use
                            width: wide.implicitWidth; height: wide.implicitHeight
                            UiLabel { id: wide; text: "Pinkie + " + parent.parent.mode; font.bold: true; opacity: 0 }
                            UiLabel { text: App.lightsPinkie ? "Pinkie + " + parent.parent.mode : "Mode " + parent.parent.mode; font.bold: parent.parent.here }
                        }
                        UiLabel { text: "(now)"; color: Look.secondary; opacity: parent.here && App.connected ? 1 : 0 }
                    }
                }
                Rectangle { Layout.columnSpan: 4; Layout.fillWidth: true; height: 1; color: Look.hairline }
                Repeater {
                    model: page.count * 4
                    Item {
                        readonly property int led: Math.floor(index / 4)
                        readonly property int column: index % 4
                        Layout.fillWidth: true
                        implicitWidth: column === 0 ? title.implicitWidth : 110
                        implicitHeight: 16
                        UiLabel { id: title; visible: parent.column === 0; text: X52.led_title(parent.led); anchors.verticalCenter: parent.verticalCenter }
                        LightCell {
                            id: cell
                            visible: parent.column > 0
                            mode: parent.column
                            led: parent.led
                            opacity: page.shown ? 1 : 0
                            Behavior on opacity {
                                enabled: !Host.reduceMotion()
                                SequentialAnimation {
                                    PauseAnimation { duration: page.delay(cell.led, cell.mode - 1) }
                                    NumberAnimation { duration: 300; easing.type: Easing.OutQuad }
                                }
                            }
                            Component.onCompleted: if (parent.column > 0) page.cells[mode * 100 + led] = cell
                            onMoveTo: l => { const c = page.cells[mode * 100 + l]; if (c) c.forceActiveFocus() }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.topMargin: 4
            spacing: 8
            UiLabel { text: "Copy to all modes from"; color: Look.secondary }
            Repeater {
                model: 3
                UiButton {
                    text: App.lightsPinkie ? "Pinkie + " + (index + 1) : "Mode " + (index + 1)
                    implicitWidth: 84
                    onClicked: { X52.copy_mode(index + 1, App.lightsPinkie ? 1 : 0); App.tick() }
                }
            }
        }
        UiDivider {}
        UiCard { BrightnessRow { Layout.fillWidth: true; title: "Light brightness"; name: "led_brightness" } }
        HelpLine {
            topic: "the light columns"
            short: "The mode dial and the pinkie pick the column."
            info: "The mode dial on the stick picks the column, and holding the pinkie switch picks the Pinkie set. Changing the lights of another mode does not change what the stick shows now; it shows them when you turn the dial to that mode."
        }
        UiLabel { visible: !App.isPro; color: Look.orange; text: "This stick is a standard X52: button colours need the X52 Pro." }
    }
}
