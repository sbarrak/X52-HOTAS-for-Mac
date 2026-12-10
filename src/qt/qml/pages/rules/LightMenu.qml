// One of the stick's lights.
import QtQuick
import X52Native

UiMenu {
    property int selection: 0
    signal picked(int led)
    implicitWidth: 180
    model: { const n = X52.led_count(), names = []; for (let i = 0; i < n; ++i) names.push(X52.led_title(i)); return names }
    currentIndex: selection
    onActivated: i => { if (i !== selection) picked(i) }
    Accessible.name: "Light"
}
