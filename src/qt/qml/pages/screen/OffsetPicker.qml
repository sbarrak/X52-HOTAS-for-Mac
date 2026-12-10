// Minutes from GMT, in half hours (an odd value from the file is kept and shown too) (OffsetPicker).
import QtQuick

UiMenu {
    id: pick
    property string name
    readonly property int value: (App.revision, App.get(name))
    function label(minutes) {
        const a = Math.abs(minutes)
        return minutes === 0 ? "GMT" : "GMT " + (minutes < 0 ? "-" : "+") + Math.floor(a / 60) + ":" + String(a % 60).padStart(2, "0")
    }
    readonly property var values: {
        const v = []
        for (let m = -720; m <= 840; m += 30) v.push(m)
        if (value % 30 !== 0) v.push(value)
        return v
    }
    implicitWidth: 150
    model: values.map(label)
    currentIndex: values.indexOf(value)
    onActivated: i => App.set(name, values[i])
    Accessible.name: "Time zone"
}
