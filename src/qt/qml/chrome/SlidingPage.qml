// The page, giving way to the next (SlidingPage and FadeThrough in chrome.swift): the old one fades out at once, the
// next fades and glides in from one side, a later page from the right and an earlier one from the left. The two are
// never drawn over each other. With reduced motion, or when nothing was moved to, the next is simply there.
// `top` (a Component, given the page number as `page`) goes above the page and changes with it.
import QtQuick
import QtQuick.Layouts
import X52Native

Item {
    id: slider
    property Component above: null
    property int key: App.shownPage
    property int shown: key
    property real padV: 14
    clip: true

    onKeyChanged: leave()
    function leave() {
        if (!App.slides || Host.reduceMotion()) { arrive.stop(); fadeOut.stop(); shown = key; body.opacity = 1; body.x = 0; return }
        arrive.stop()
        fadeOut.restart()
    }
    NumberAnimation { id: fadeOut; target: body; property: "opacity"; to: 0; duration: 100; easing.type: Easing.OutQuad
                      onFinished: { slider.shown = slider.key; body.x = App.slideForward ? 40 : -40; arrive.restart() } }
    ParallelAnimation {
        id: arrive
        NumberAnimation { target: body; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutQuad }
        NumberAnimation { target: body; property: "x"; to: 0; duration: 250; easing.type: Easing.OutQuad }
    }

    ColumnLayout {
        id: body
        width: parent.width
        height: parent.height
        spacing: 10
        enabled: opacity > 0.5
        Loader {
            Layout.fillWidth: true
            active: slider.above !== null
            sourceComponent: slider.above
            property int page: slider.shown
            // Bound, not left to the Loader: one whose item is 0 high falls back to its old height.
            Layout.preferredHeight: item ? item.implicitHeight : 0
            z: 1
        }
        PageContent {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.topMargin: slider.shown === -1 && App.skin.liveHome ? 6 : slider.padV
            Layout.bottomMargin: slider.shown === -1 && App.skin.liveHome ? 6 : slider.padV
            page: slider.shown
        }
    }
}
