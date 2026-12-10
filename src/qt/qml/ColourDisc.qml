// A light's colours as the guide draws them: one disc, in halves or thirds when it has more than one.
// `colours` are bits: 1 green, 2 amber, 4 red; none is a dim disc.
import QtQuick

Canvas {
    property int colours: 0
    property real size: 13
    width: size
    height: size
    onColoursChanged: requestPaint()
    Connections {
        target: Look
        function onDarkChanged() { requestPaint() }
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const parts = [1, 2, 3].filter(c => colours & (1 << (c - 1)))
        const r = width / 2
        if (parts.length < 2) {
            ctx.fillStyle = parts.length ? Look.swatch[parts[0]] : Look.faint
            ctx.beginPath()
            ctx.arc(r, r, r, 0, 2 * Math.PI)
            ctx.fill()
            return
        }
        const turn = 2 * Math.PI / parts.length
        const first = parts.length === 2 ? Math.PI / 2 : -Math.PI / 2   // two colours stand left and right
        for (let i = 0; i < parts.length; ++i) {
            ctx.fillStyle = Look.swatch[parts[i]]
            ctx.beginPath()
            ctx.moveTo(r, r)
            ctx.arc(r, r, r, first + i * turn, first + (i + 1) * turn)
            ctx.closePath()
            ctx.fill()
        }
    }
}
