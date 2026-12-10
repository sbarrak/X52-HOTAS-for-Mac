// Colours of the window, as the Mac app sets them for the chosen skin (applySkin and Color.shades in skins.swift,
// pageTint in glass.swift): light or dark as the skin or the Appearance choice says, the skin's accent on controls,
// and in the dark a deep shade of the accent's hue rather than black. System colours are Apple's light/dark pairs.
pragma Singleton
import QtQuick

QtObject {
    id: look
    readonly property var skin: App.skin
    readonly property bool systemDark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark
    readonly property bool dark: App.lookInUse === "dark" || (App.lookInUse === "auto" && systemDark)
    readonly property bool classic: skin.layout === "classic"
    readonly property bool workbench: skin.layout === "workbench"
    readonly property bool military: skin.military
    // The pages' own look: cards on glass in the glass skins and Home Base (Home Base's flat), plain in the others.
    readonly property bool glassPages: skin.layout === "glass" || skin.layout === "home"
    readonly property bool flatPanels: skin.layout === "home"
    // How much the window's paper covers what is behind it (1 solid): set by the window when the system draws glass.
    property real cover: 1

    // ---- The Military skin's head-up display (HUD in military.swift)
    readonly property color hudGreen: Qt.rgba(0.49, 0.97, 0.48, 1)
    readonly property color hudAmber: Qt.rgba(1.0, 0.72, 0.25, 1)
    readonly property color hudRed: Qt.rgba(1.0, 0.36, 0.3, 1)
    readonly property color hudPanel: Qt.rgba(0.035, 0.065, 0.04, 1)
    // How solid a dark panel is at what the see-through setting leaves (`cover`, 1 to 0.3). Towards the clear end it
    // thins more slowly, to 0.55 at the most see-through, so grey words stay readable over the camouflage's beige.
    function hudOpacity(c) { return c >= 0.7 ? c : 0.55 + Math.max(0, c - 0.3) * 0.375 }

    function pick(light, darkColour) { return dark ? darkColour : light }

    // Apple's system colours
    readonly property color systemBlue: pick("#007aff", "#0a84ff")
    readonly property color green: pick("#28cd41", "#32d74b")
    readonly property color orange: pick("#ff9500", "#ff9f0a")
    readonly property color red: pick("#ff3b30", "#ff453a")
    readonly property color yellow: pick("#ffcc00", "#ffd60a")
    readonly property color teal: pick("#59adc4", "#6ac4dc")
    readonly property color indigo: pick("#5856d6", "#5e5ce6")
    readonly property color gray: pick("#8e8e93", "#98989d")
    readonly property color pink: pick("#ff2d55", "#ff375f")
    readonly property color purple: pick("#af52de", "#bf5af2")
    readonly property color cyan: pick("#32ade6", "#64d2ff")
    readonly property color blue: systemBlue

    readonly property color text: pick("#1d1d1f", "#f2f2f7")
    readonly property color secondary: pick(Qt.rgba(0, 0, 0, 0.5), Qt.rgba(1, 1, 1, 0.55))
    readonly property color tertiary: pick(Qt.rgba(0, 0, 0, 0.26), Qt.rgba(1, 1, 1, 0.25))
    readonly property color faint: pick(Qt.rgba(0, 0, 0, 0.12), Qt.rgba(1, 1, 1, 0.16))
    readonly property color hairline: pick(Qt.rgba(0, 0, 0, 0.09), Qt.rgba(1, 1, 1, 0.12))
    readonly property color fill: pick(Qt.rgba(0, 0, 0, 0.05), Qt.rgba(1, 1, 1, 0.08))   // a control's quiet ground

    // The skin's colour: its accent, else the system's blue. A pale one (Hangar's amber) is deepened when light.
    function hexColour(h) { return /^#[0-9a-fA-F]{6}$/.test(h) ? Qt.color(h) : null }
    // Black or white, whichever reads on a colour given as #rrggbb (white when it is not one).
    function readsOn(h) {
        const c = hexColour(h)
        if (!c) return "white"
        return 0.299 * c.r * 255 + 0.587 * c.g * 255 + 0.114 * c.b * 255 > 150 ? "black" : "white"
    }
    function isPale(h) {
        const c = hexColour(h)
        return c ? 0.299 * c.r * 255 + 0.587 * c.g * 255 + 0.114 * c.b * 255 > 150 : false
    }
    readonly property color plainAccent: hexColour(skin.accent) || systemBlue
    readonly property color accent: {
        const c = hexColour(skin.accent)
        if (!c) return systemBlue
        if (!isPale(skin.accent) || dark) return c
        return Qt.hsva(c.hsvHue, Math.min(1, c.hsvSaturation + 0.25), c.hsvValue * 0.62, 1)
    }
    readonly property color onAccent: isPale(skin.accent) && dark ? "black" : "white"
    readonly property color selection: {
        const c = hexColour(skin.accent)
        if (!c) return systemBlue
        return isPale(skin.accent) ? Qt.hsva(c.hsvHue, Math.min(1, c.hsvSaturation + 0.25), c.hsvValue * 0.45, 1) : c
    }
    function onColour(h) { return isPale(h) ? "black" : "white" }   // what reads on a skin's own colour

    // The window's ground and the cards on it.
    readonly property real hue: plainAccent.hsvHue >= 0 ? plainAccent.hsvHue : 0.6
    readonly property color ground: !dark ? "#ececec" : classic ? "#1e1e1e"
        : workbench ? Qt.hsva(0.625, 0.27, 0.075, 1) : Qt.hsva(hue, 0.42, 0.17, 1)
    readonly property color card: !dark ? "#ffffff" : classic ? "#1e1e1e"
        : workbench ? Qt.hsva(0.625, 0.21, 0.12, 1) : Qt.hsva(hue, 0.34, 0.235, 1)
    readonly property color window: ground

    // Crystal's Home cards and the window behind them (when the system draws no glass)
    readonly property color windowTop: dark ? Qt.darker(ground, 1.05) : "#ecebf0"
    readonly property color windowBottom: dark ? ground : "#ebe4ee"
    readonly property color homeCard: dark ? Qt.rgba(card.r, card.g, card.b, 0.85) : Qt.rgba(1, 1, 1, 0.80)
    readonly property color cardEdge: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.9)
    readonly property real cardRadius: 18

    // Each page's colour in the glass skins (pageTint), and on the sidebar's icons.
    function pageTint(tab) {
        if (military) return tab === 2 ? hudAmber : hudGreen
        switch (tab) {
        case -1: return cyan
        case 6: return blue
        case 0: return yellow
        case 1: return green
        case 2: return red
        case 3: return teal
        case 8: return indigo
        case 5: return gray
        case 7: return pink
        case 4: return orange
        default: return purple
        }
    }
    function pageIcon(tab) {
        switch (tab) {
        case -1: return "home"
        case 6: return "buttons"
        case 0: return "lights"
        case 1: return "live"
        case 2: return "alarms"
        case 3: return "clock"
        case 8: return "pages"
        case 5: return "master"
        case 7: return "axes"
        case 4: return "test"
        default: return "skins"
        }
    }
    function pageSubtitle(tab) {
        switch (tab) {
        case -1: return "Your setup at a glance."
        case 6: return "Give any button an action, for every layer."
        case 8: return "Choose what the stick's screen shows, and in which order."
        case 0: return "A colour for every light, in every mode."
        case 1: return "Lights that follow the simulator instead of the mode dial."
        case 2: return "Warnings that blink on a light and overrule everything else."
        case 3: return "Clocks, brightness, mode names and the clutch."
        case 5: return "Dim or switch off the screen and the lights with the aircraft's power."
        case 7: return "Dead zone, curve and direction for every axis."
        case 4: return "See what the stick sends and write on its screen."
        default: return "How the window looks."
        }
    }

    // The stick's light colours: off, green, amber, red.
    readonly property var swatch: [Qt.rgba(0.5, 0.5, 0.5, 0.25), Qt.rgba(0.2, 0.8, 0.3, 1), Qt.rgba(1.0, 0.7, 0.1, 1),
                                   Qt.rgba(0.95, 0.25, 0.2, 1)]
    readonly property var colourNames: ["Off", "Green", "Amber", "Red"]

    // The stick's screen: green letters on a dark glass.
    readonly property color lcd: "#1a260f"
    readonly property color lcdText: Qt.rgba(0.74, 0.95, 0.48, 1)

    // What the computer is called in the app's words: the Mac's text says "Mac" where Windows says "PC".
    readonly property string computer: Qt.platform.os === "osx" ? "Mac" : "PC"
    readonly property string mono: Qt.platform.os === "windows" ? "Cascadia Mono" : "Menlo"
    readonly property int body: 13      // the Mac's body text
    readonly property int small: 11     // .caption
    readonly property int callout: 12
}
