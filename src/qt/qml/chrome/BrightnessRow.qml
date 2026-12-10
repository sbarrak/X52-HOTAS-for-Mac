// A brightness of the profile, 0 to 127, shown in percent (BrightnessRow in main.swift).
import QtQuick
import QtQuick.Layouts

RowLayout {
    property string title
    property string name
    readonly property int value: (App.revision, App.get(name))
    spacing: 8
    UiLabel { text: parent.title; Layout.preferredWidth: 130 }
    UiSlider {
        Layout.fillWidth: true
        from: 0; to: 127; stepSize: 1
        value: parent.value
        onMoved: App.set(parent.name, Math.round(value))
        Accessible.name: parent.title
    }
    UiLabel { text: Math.floor(parent.value * 100 / 127) + " %"; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 48
              font.features: { "tnum": 1 } }
}
