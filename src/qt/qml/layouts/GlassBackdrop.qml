// A quiet ground, with a glow of the page's colour rising from behind the dock (GlassBackdrop in glass.swift). In a
// see-through skin the system's glass lies under it, and the ground is as thin as the see-through setting says.
import QtQuick
import X52Native

Item {
    id: backdrop
    property color tint: Look.accent
    // How much of the ground covers what is behind (1 solid). See-through skins over the system's glass only.
    // The Military skin's window stays opaque: its panels let the camouflage through, as much as the setting says.
    readonly property real cover: App.skin.military ? 1 - App.seeThrough / 100
                                  : Window.window && Window.window.systemGlass && App.skin.seeThrough !== ""
                                  ? 1 - App.seeThrough / 100 : 1
    onCoverChanged: Look.cover = cover
    Component.onCompleted: Look.cover = cover
    Behavior on tint { enabled: !Host.reduceMotion(); ColorAnimation { duration: 450 } }
    // The Military skin: the camouflage behind every page, under a light dark wash; plain dark green without the picture.
    Rectangle {
        anchors.fill: parent
        visible: App.skin.military
        color: Qt.rgba(0.14, 0.18, 0.09, 1)
        clip: true
        Image { anchors.fill: parent; source: parent.visible ? "qrc:/art/military-camouflage-background.png" : ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.14) }
    }
    Item {
        anchors.fill: parent
        visible: !App.skin.military
        opacity: backdrop.cover
        Rectangle { anchors.fill: parent; color: Look.ground }
        Rectangle {   // the glow from below the dock
            anchors.fill: parent
            gradient: null
            color: "transparent"
            Canvas {
                id: glow
                anchors.fill: parent
                property color tint: backdrop.tint
                onTintChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    const t = tint
                    function glowAt(x, y, r, a) {
                        const g = ctx.createRadialGradient(x, y, 0, x, y, r)
                        g.addColorStop(0, Qt.rgba(t.r, t.g, t.b, a))
                        g.addColorStop(1, Qt.rgba(t.r, t.g, t.b, 0))
                        ctx.fillStyle = g
                        ctx.fillRect(0, 0, width, height)
                    }
                    glowAt(width / 2, height * 1.08, 700, 0.17)
                    glowAt(width, 0, 520, 0.05)
                }
            }
        }
    }
}
