// Colours and sizes of the Crystal skin, light and dark, following the system's appearance (Crystal's "auto").
// The values copy the Mac app's (swatch in main.swift, the glass cards in crystalhome.swift).
pragma Singleton
import QtQuick

QtObject {
    readonly property bool dark: Qt.styleHints.colorScheme === Qt.ColorScheme.Dark

    readonly property color text: dark ? "#f2f2f7" : "#1d1d1f"
    readonly property color secondary: dark ? "#a1a1a8" : "#6e6e73"
    readonly property color faint: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color hairline: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color blue: dark ? "#0a84ff" : "#007aff"

    // The window behind the cards when the system draws no glass (the Mac build, older Windows).
    readonly property color windowTop: dark ? "#1f1f24" : "#ecebf0"
    readonly property color windowBottom: dark ? "#25212b" : "#ebe4ee"
    // A card: quiet glass, mostly white (dark: mostly black) with a soft edge.
    readonly property color card: dark ? Qt.rgba(0.17, 0.17, 0.19, 0.78) : Qt.rgba(1, 1, 1, 0.80)
    readonly property color cardEdge: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.9)
    readonly property real cardRadius: 18

    // The stick's light colours: off, green, amber, red.
    readonly property var swatch: [Qt.rgba(0.5, 0.5, 0.5, 0.25), Qt.rgba(0.2, 0.8, 0.3, 1), Qt.rgba(1.0, 0.7, 0.1, 1),
                                   Qt.rgba(0.95, 0.25, 0.2, 1)]
    readonly property var colourNames: ["off", "green", "amber", "red"]

    // The stick's screen: green letters on a dark glass.
    readonly property color lcd: "#1a260f"
    readonly property color lcdText: Qt.rgba(0.74, 0.95, 0.48, 1)

    readonly property string mono: Qt.platform.os === "windows" ? "Cascadia Mono" : "Menlo"
}
