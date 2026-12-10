// The stick's own centre and ends, measured in the calibration window or in X-Plane's plugin window (CalibrationRow).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: cal
    readonly property string status: App.calibration.length > 0 ? App.calibration[0] : ""
    readonly property var measured: App.calibration.slice(1)
    spacing: 6
    RowLayout {
        spacing: 12
        UiLabel { text: "Calibration"; Layout.preferredWidth: 120 }
        UiButton { text: "Calibrate stick..."; onClicked: App.ui.openCalibration()
                   tip: "Opens a window that guides you step by step: the stick to its four edges, the twist both ways, let go, save." }
        UiButton { text: "Reset"; enabled: cal.measured.length > 0 && !App.calibrating
                   onClicked: { X52.calibrate(3); App.tick() }
                   tip: "Forget the calibration: the stick's full range is used again." }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; text: App.calibrating ? "Calibrating..." : cal.status
                  color: App.calibrating ? Look.orange : Look.secondary }
    }
    Repeater {
        model: App.advanced ? cal.measured : []
        UiLabel { text: modelData; Layout.leftMargin: 132; color: Look.secondary; font.pixelSize: Look.callout; font.features: { "tnum": 1 } }
    }
    HelpLine {
        topic: "calibration"
        short: "Calibrate on the ground or paused: the stick still flies the aircraft."
        info: "Measures where your stick really rests and how far it really goes (min .. centre .. max), so the centre is exactly zero and the ends give full travel. It belongs to the stick, not to a profile, and is used by the plugin while it drives the stick. Do it with the aircraft on the ground or paused: the stick still flies the aircraft meanwhile."
    }
}
