// The buttons this profile programs: each needs to be set to Do nothing in X-Plane's Settings > Joystick (ClearList).
// When open it takes the place of the buttons and their editor, and scrolls.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: clear
    readonly property var rows: (App.revision, App.slowTick, X52.bound_buttons()).split("\n").map(r => r.split("\t")).filter(r => r.length >= 5)
    readonly property int still: rows.filter(r => r[4] !== "" && r[4] !== "sim/none/none").length
    readonly property string title: "Set to Do nothing in X-Plane: " + App.plural(rows.length, "button") + (still > 0 ? ", " + still + " still set in X-Plane" : "")
    spacing: 0
    AbstractButton {
        id: head
        focusPolicy: Qt.StrongFocus
        implicitWidth: headRow.implicitWidth + 12
        implicitHeight: headRow.implicitHeight + 8
        onClicked: App.clearOpen = !App.clearOpen
        Accessible.name: clear.title
        Accessible.description: App.clearOpen ? "open" : "closed"
        background: Rectangle {
            radius: 6
            color: App.clearOpen ? Qt.rgba(Look.accent.r, Look.accent.g, Look.accent.b, 0.14) : "transparent"
            border.color: head.visualFocus ? Look.accent : "transparent"
            border.width: 2
        }
        contentItem: Row {
            id: headRow
            x: 6; spacing: 6
            Icon { name: "chevron"; size: 10; rotation: App.clearOpen ? 90 : 0; anchors.verticalCenter: parent.verticalCenter
                   colour: App.clearOpen ? Look.accent : Look.secondary }
            UiLabel { text: clear.title; font.weight: App.clearOpen ? Font.DemiBold : Font.Normal }
        }
    }
    ScrollView {
        visible: App.clearOpen
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 4
        contentWidth: availableWidth
        ColumnLayout {
            width: parent.width
            spacing: 3
            UiNote { visible: clear.rows.length === 0; text: "No button is programmed here yet." }
            Repeater {
                model: clear.rows
                RowLayout {
                    spacing: 8
                    UiLabel { text: modelData[0]; color: Look.secondary; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 24; Layout.alignment: Qt.AlignTop }
                    UiLabel { text: modelData[1]; Layout.preferredWidth: 90; elide: Text.ElideRight; Layout.alignment: Qt.AlignTop }
                    UiLabel { text: modelData[2]; color: Look.secondary; Layout.preferredWidth: 200; wrapMode: Text.Wrap; Layout.alignment: Qt.AlignTop }
                    UiLabel {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        wrapMode: Text.Wrap
                        text: modelData[3] === "-1" ? "X-Plane Btn: not known yet"
                            : modelData[4] === "" ? "X-Plane Btn " + modelData[3]
                            : modelData[4] === "sim/none/none" ? "X-Plane Btn " + modelData[3] + ": Do nothing, as it should be"
                            : "X-Plane Btn " + modelData[3] + ": still " + modelData[4]
                        color: modelData[3] === "-1" || modelData[4] === "" ? Look.secondary
                             : modelData[4] === "sim/none/none" ? Look.green : Look.orange
                        HoverHandler { id: h; enabled: modelData[3] === "-1" }
                        ToolTip.visible: h.hovered
                        ToolTip.delay: 800
                        ToolTip.text: "With X-Plane running and the plugin loaded, press this button on the stick once; the plugin finds X-Plane's number for it."
                    }
                }
            }
            UiNote {
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: "In X-Plane: Settings > Joystick > Buttons, press each button on the stick and choose Do nothing. Otherwise X-Plane and the plugin both act on it. The number is the Btn number X-Plane shows for that button; the plugin learns it when you press the button with X-Plane running. Assignments are read from X-Plane's file " + X52.assignment_source() + " (the one for the aircraft last loaded), which X-Plane saves when you leave its settings."
            }
        }
    }
}
