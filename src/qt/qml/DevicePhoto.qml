// The stick's or throttle's photo alone, fitted (DevicePhoto in picture.swift).
import QtQuick
import X52Native

Image {
    property int side: 0
    readonly property var found: Devices.photo(side)
    source: found ? "file:" + found.path : ""
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
    Accessible.ignored: true
}
