// The stick's three photos and where each button is on them (DeviceSide in picture.swift). The places are measured on
// X-Plane's pictures (750 x 750, the throttle's top 552 x 617): [button, x, y].
pragma Singleton
import QtQuick
import X52Native

QtObject {
    readonly property var titles: ["Stick", "Throttle", "Throttle, top"]
    readonly property var xplaneFiles: ["Saitek_x52pro_stick.png", "Saitek_x52pro_throttle.png", "Saitek_X52_pro_throttle_top.png"]
    readonly property var skinFiles: ["stick.png", "throttle.png", "throttle-top.png"]
    readonly property var sizes: [[750, 750], [750, 750], [552, 617]]
    readonly property var places: [
        [[1, 479, 192], [15, 474, 217], [2, 449, 81], [3, 475, 71], [4, 464, 119], [5, 391, 132], [20, 398, 79],
         [40, 418, 145], [28, 527, 56], [6, 455, 393], [9, 144, 587], [10, 158, 614], [11, 188, 597], [12, 188, 624],
         [13, 206, 613], [14, 221, 634]],
        [[7, 619, 111], [8, 624, 49], [31, 611, 209], [16, 483, 245], [44, 524, 224], [33, 369, 546], [34, 360, 580],
         [35, 308, 545], [36, 277, 556], [37, 415, 561], [38, 396, 590]],
        [[24, 168, 76], [17, 173, 117], [18, 177, 145], [19, 164, 131]]
    ]
    // What the device fills of its picture [x, y, width, height], and where its two columns of numbers part.
    readonly property var boxes: [[108, 13, 561, 733], [32, 45, 686, 648], [5, 14, 538, 600]]
    readonly property var splits: [430, 460, 156]
    function sideOf(button) {
        for (let s = 0; s < 3; ++s) if (places[s].some(p => p[0] === button)) return s
        return -1
    }

    // The picture of a side: the skin's own if it has one, else X-Plane's ({path, numbered}, or null). A skin's that
    // is not X-Plane's size has no numbers.
    function photo(side) {
        const own = X52.skins_dir() + "/" + App.skin.folder + "/" + skinFiles[side]
        if (Host.exists(own)) {
            const s = Host.imageSize(own), size = sizes[side]
            return { path: own, numbered: s.width * size[1] === s.height * size[0] }
        }
        const x = App.xplane + "/Resources/joystick configs/" + xplaneFiles[side]
        if (App.xplane !== "" && Host.exists(x)) return { path: x, numbered: true }
        return null
    }
}
