// A photo of the stick or throttle with its buttons (ButtonPicture in picture.swift): a point on each button, and its
// number out in a column beside the device, joined by a line. A click on a number chooses the button; the arrows move
// to the nearest button in that direction. The photos are X-Plane's own, or the skin's (same size, or shown without
// numbers).
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import X52Native

FocusScope {
    id: pic
    property int side: App.side
    property bool shadowed: App.skin.layout !== "classic" && App.skin.layout !== "sidebar" && App.skin.layout !== "home"
    readonly property bool hangar: App.skin.layout === "workbench"
    signal picked()
    activeFocusOnTab: true
    Accessible.role: Accessible.Graphic
    Accessible.name: Devices.titles[side] + ". Arrow keys choose a button."

    // The picture: the skin's own if it has one, else X-Plane's. A skin's that is not X-Plane's size has no numbers.
    readonly property var found: {
        const own = X52.skins_dir() + "/" + App.skin.folder + "/" + Devices.skinFiles[side]
        if (Host.exists(own)) {
            const s = Host.imageSize(own), size = Devices.sizes[side]
            return { path: own, numbered: s.width * size[1] === s.height * size[0] }
        }
        const x = App.xplane + "/Resources/joystick configs/" + Devices.xplaneFiles[side]
        if (App.xplane !== "" && Host.exists(x)) return { path: x, numbered: true }
        return null
    }

    readonly property real radius: Math.max(8, Math.min(11, width / 38))
    readonly property real gap: radius * 3.2
    readonly property real room: found && found.numbered ? gap + radius + 3 : 0
    readonly property var box: found && found.numbered ? Devices.boxes[side] : [0, 0, Devices.sizes[side][0], Devices.sizes[side][1]]
    readonly property real scale: Math.max(0.05, Math.min((width - 2 * room) / box[2], (height - 8) / box[3]))
    readonly property real ox: width / 2 - (box[0] + box[2] / 2) * scale
    readonly property real oy: height / 2 - (box[1] + box[3] / 2) * scale
    readonly property var places: Devices.places[side]
    readonly property var anchorPoints: places.map(p => [ox + p[1] * scale, oy + p[2] * scale])
    readonly property var labels: {
        if (!found || !found.numbered || width <= 0) return []
        const flat = [].concat.apply([], anchorPoints)
        const out = Host.callouts(flat, ox + box[0] * scale - gap, ox + (box[0] + box[2]) * scale + gap,
                                  ox + Devices.splits[side] * scale, height, radius)
        const pts = []
        for (let i = 0; i + 1 < out.length; i += 2) pts.push([out[i], out[i + 1]])
        return pts
    }

    function move(dx, dy) {
        const a = places.find(p => p[0] === App.btn)
        if (!a) { if (places.length) { App.btn = places[0][0]; picked() } return }
        let best = null
        for (const h of places) {
            if (h[0] === a[0]) continue
            const along = (h[1] - a[1]) * dx + (h[2] - a[2]) * dy
            if (along <= 0) continue
            const score = along + 2 * (Math.abs((h[1] - a[1]) * dy) + Math.abs((h[2] - a[2]) * dx))
            if (best === null || score < best[1]) best = [h[0], score]
        }
        if (best) { App.btn = best[0]; picked() }
    }
    Keys.onLeftPressed: move(-1, 0)
    Keys.onRightPressed: move(1, 0)
    Keys.onUpPressed: move(0, -1)
    Keys.onDownPressed: move(0, 1)

    Rectangle {   // where the keyboard is
        anchors.fill: parent
        radius: 12
        color: "transparent"
        border.color: Look.accent
        border.width: 2
        visible: pic.activeFocus
        opacity: 0.6
    }

    UiNote {
        visible: !pic.found
        anchors.centerIn: parent
        text: "No picture: choose the X-Plane folder, or use the list."
    }

    Item {
        anchors.fill: parent
        visible: pic.found !== null
        clip: !pic.shadowed
        Image {
            id: photo
            x: pic.ox; y: pic.oy
            width: Devices.sizes[pic.side][0] * pic.scale
            height: Devices.sizes[pic.side][1] * pic.scale
            source: pic.found ? Host.fileUrl(pic.found.path) : ""
            sourceSize: Qt.size(Devices.sizes[pic.side][0], Devices.sizes[pic.side][1])
            smooth: true
            mipmap: true
            asynchronous: true
            visible: !pic.shadowed
        }
        MultiEffect {   // the glass stage's soft shadow under the device
            source: photo
            anchors.fill: photo
            visible: pic.shadowed
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: pic.hangar && Look.dark ? 0.45 : pic.hangar ? 0.2 : 0.28
            shadowBlur: 1
            blurMax: 32
            shadowVerticalOffset: 10
            shadowHorizontalOffset: 0
        }
        Canvas {   // lines and points: dark with a light core, so they show on the black stick and on any ground
            id: lines
            anchors.fill: parent
            visible: pic.labels.length > 0
            property var labels: pic.labels
            property int chosen: App.btn
            property color accent: Look.accent
            onLabelsChanged: requestPaint()
            onChosenChanged: requestPaint()
            onAccentChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const n = Math.min(pic.anchorPoints.length, labels.length)
                const order = []
                for (let i = 0; i < n; ++i) if (pic.places[i][0] !== chosen) order.push(i)
                for (let i = 0; i < n; ++i) if (pic.places[i][0] === chosen) order.push(i)   // the chosen line on top
                for (const i of order) {
                    const a = pic.anchorPoints[i], t = labels[i], on = pic.places[i][0] === chosen
                    ctx.lineCap = "round"
                    ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(t[0], t[1])
                    ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.7); ctx.lineWidth = on ? 4.5 : 3; ctx.stroke()
                    ctx.beginPath(); ctx.moveTo(a[0], a[1]); ctx.lineTo(t[0], t[1])
                    ctx.strokeStyle = on ? accent : Qt.rgba(1, 1, 1, 0.9); ctx.lineWidth = on ? 2.5 : 1; ctx.stroke()
                    const r = on ? 4.5 : 3
                    ctx.beginPath(); ctx.arc(a[0], a[1], r, 0, 2 * Math.PI)
                    ctx.fillStyle = on ? accent : "white"; ctx.fill()
                    ctx.strokeStyle = Qt.rgba(0, 0, 0, 0.85); ctx.lineWidth = 1.2; ctx.stroke()
                }
            }
        }
        Repeater {
            model: pic.labels.length
            AbstractButton {
                id: number
                readonly property int button: pic.places[index][0]
                readonly property bool chosen: App.btn === button
                readonly property bool programmed: (App.revision, X52.bind_summary(button, App.btnLayer)) !== ""
                readonly property color amber: Look.hexColour(App.skin.accent) || Look.accent
                x: pic.labels[index][0] - pic.radius
                y: pic.labels[index][1] - pic.radius
                width: pic.radius * 2; height: width
                focusPolicy: Qt.NoFocus
                onClicked: { App.btn = button; pic.forceActiveFocus(); pic.picked() }
                Accessible.name: "Button " + button + ", " + X52.button_name(button) + (programmed ? ", programmed" : "")
                ToolTip.visible: hovered
                ToolTip.delay: 800
                ToolTip.text: X52.button_name(button)
                background: Rectangle {
                    radius: width / 2
                    color: pic.hangar ? (number.chosen ? number.amber : Qt.rgba(0, 0, 0, 0.78)) : number.chosen ? Look.accent : "white"
                    border.color: pic.hangar ? number.amber : Qt.rgba(0, 0, 0, 0.85)
                    border.width: 1.5
                }
                contentItem: Text {
                    text: number.button
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: pic.radius * 0.92
                    font.bold: true
                    font.features: { "tnum": 1 }
                    color: pic.hangar ? (number.chosen ? "black" : "white") : number.chosen ? Look.onAccent : "black"
                }
                Rectangle {   // the button has an action here
                    visible: number.programmed
                    width: 8; height: 8; radius: 4
                    x: parent.width - 6; y: -2
                    color: Look.green
                    border.color: "black"
                    border.width: 1
                }
            }
        }
    }
}
