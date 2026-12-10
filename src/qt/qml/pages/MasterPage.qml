// Master & brightness: the screen and the lights on only while a dataref says so, and brightness that follows one
// (MasterTab in main.swift).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

ScrollView {
    id: page
    contentWidth: availableWidth
    ColumnLayout {
        width: page.availableWidth - 8
        spacing: 14
        HelpLine { topic: "master switches"; short: "The screen and lights can follow a dataref."
                   info: "A master switch keeps the screen, or every light, on only while a dataref has the value you choose, for example while the avionics are powered. When it is false the screen goes blank or the lights go dark. With no dataref chosen, or if X-Plane does not know it, it stays on." }
        UiCard { MasterBlock { Layout.fillWidth: true; which: 0; title: "Screen" } }
        UiDivider {}
        UiCard { MasterBlock { Layout.fillWidth: true; which: 1; title: "Lights" } }
        UiDivider {}
        HelpLine { topic: "brightness"; short: "Brightness can follow a dataref too."
                   info: "Brightness can follow a dataref instead of the fixed sliders, for example the panel light dial: the value runs between the two points and the brightness between dimmest and brightest. With no dataref, or one X-Plane does not know, the slider on the Lights and Screen tabs applies." }
        UiCard { BrightBlock { Layout.fillWidth: true; which: 0; title: "Screen brightness" } }
        UiDivider {}
        UiCard { BrightBlock { Layout.fillWidth: true; which: 1; title: "Light brightness" } }
    }
}
