// The calibration window's drawings (StickTarget and TwistRing in main.swift). `twist` false: the stick seen from
// above, a bar growing from the centre towards each edge as far as it has gone, and where it is now; with
// `centreZone` the middle zone it must rest in instead. `twist` true: an arc each way from the top, and a pointer.
import QtQuick

Canvas {
    id: cv
    property var x1: null      // left/right (or the twist)
    property var y1: null      // fwd/back
    property bool twist: false
    property bool centreZone: false
    readonly property real done: 0.9
    implicitWidth: 260
    implicitHeight: 260
    onX1Changed: requestPaint()
    onY1Changed: requestPaint()
    onCentreZoneChanged: requestPaint()
    Connections { target: Look; function onAccentChanged() { cv.requestPaint() } function onTextChanged() { cv.requestPaint() } }

    function mid(a) { return (a.min + a.max) / 2 }
    function pos(a) { return a && a.max > a.min ? Math.max(-1, Math.min(1, (a.value - mid(a)) / ((a.max - a.min) / 2))) : 0 }
    function lowReach(a) { return a && a.max > a.min ? Math.max(0, Math.min(1, (mid(a) - a.lo) / (mid(a) - a.min))) : 0 }
    function highReach(a) { return a && a.max > a.min ? Math.max(0, Math.min(1, (a.hi - mid(a)) / (a.max - mid(a)))) : 0 }
    function css(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha === undefined ? c.a : alpha) }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const r = Math.min(width, height) / 2 - 16, cx = width / 2, cy = height / 2
        const grey = Look.gray
        ctx.lineWidth = 2
        ctx.strokeStyle = css(grey, 0.6)
        ctx.beginPath(); ctx.arc(cx, cy, r, 0, 2 * Math.PI); ctx.stroke()
        function dot(x, y, rad, colour) { ctx.fillStyle = colour; ctx.beginPath(); ctx.arc(x, y, rad, 0, 2 * Math.PI); ctx.fill() }
        ctx.lineCap = "round"
        if (!twist) {
            ctx.lineWidth = 1
            ctx.strokeStyle = css(grey, 0.25)
            ctx.beginPath(); ctx.moveTo(cx - r, cy); ctx.lineTo(cx + r, cy); ctx.moveTo(cx, cy - r); ctx.lineTo(cx, cy + r); ctx.stroke()
            if (centreZone) {
                const inside = Math.abs(x1 ? pos(x1) : 1) <= 0.3 && Math.abs(y1 ? pos(y1) : 1) <= 0.3
                dot(cx, cy, r * 0.3, css(inside ? Look.green : Look.orange, 0.25))
            } else {
                // up: stick forward (the low end of fwd/back), down: back, left / right: the ends of left/right
                const sides = [[0, -1, lowReach(y1)], [0, 1, highReach(y1)], [-1, 0, lowReach(x1)], [1, 0, highReach(x1)]]
                for (const [dx, dy, reach] of sides) {
                    ctx.lineWidth = 10
                    ctx.strokeStyle = css(reach >= done ? Look.green : Look.accent)
                    if (reach > 0) { ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(cx + dx * r * reach, cy + dy * r * reach); ctx.stroke() }
                    dot(cx + dx * r, cy + dy * r, 9, reach >= done ? css(Look.green) : css(grey, 0.5))
                }
            }
            dot(cx + r * pos(x1), cy + r * pos(y1), 7, css(Look.text))
        } else {
            const sweep = 135
            function point(deg, rad) { const a = (deg - 90) * Math.PI / 180; return [cx + rad * Math.cos(a), cy + rad * Math.sin(a)] }
            for (const [sign, reach] of [[-1, lowReach(x1)], [1, highReach(x1)]]) {
                ctx.lineWidth = 10
                ctx.strokeStyle = css(reach >= done ? Look.green : Look.accent)
                if (reach > 0) {
                    const start = -Math.PI / 2, end = (-90 + sign * sweep * reach) * Math.PI / 180
                    ctx.beginPath(); ctx.arc(cx, cy, r, start, end, sign < 0); ctx.stroke()
                }
                const d = point(sign * sweep, r)
                dot(d[0], d[1], 9, reach >= done ? css(Look.green) : css(grey, 0.5))
            }
            const n = point(sweep * pos(x1), r - 14)
            ctx.lineWidth = 4
            ctx.strokeStyle = css(Look.text)
            ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(n[0], n[1]); ctx.stroke()
            dot(cx, cy, 6, css(Look.text))
        }
    }
}
