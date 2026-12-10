// What to do about X-Plane's own button commands, in a highlighted box (EmptyProfileAdvice in setup.swift).
import QtQuick
import QtQuick.Layouts

Rectangle {
    // The joystick profile with nothing assigned that setup puts in X-Plane (named like its files in assets/xplane-profile).
    readonly property string emptyProfileName: "X52 - No assignments"
    implicitHeight: col.implicitHeight + 24
    radius: 8
    color: Qt.rgba(Look.orange.r, Look.orange.g, Look.orange.b, 0.15)
    border.color: Look.orange
    border.width: 1.5
    ColumnLayout {
        id: col
        x: 12; y: 12; width: parent.width - 24
        spacing: 8
        UiHeading { text: "Select the empty X-Plane profile" }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap
                  text: "X-Plane has its own commands on the stick's buttons (brakes, quick looks, reverse and more). X52 Pro uses the same buttons, so with X-Plane's own profile one press can do two things, or the wrong one, and it can look as if X52 Pro is not working." }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.StyledText
                  text: "Setup added a profile with nothing assigned. In X-Plane open Settings &gt; Joystick and, next to Active Profile, choose <b>" + emptyProfileName + "</b>. Do the same for each aircraft you fly: X-Plane keeps the choice per aircraft." }
        UiLabel { Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: Look.callout
                  text: "The stick and the throttle axes are driven by X52 Pro. To let X-Plane control them instead, untick \"The plugin drives the stick and twist\" and \"The plugin drives the throttle\" on the Axes page." }
    }
}
