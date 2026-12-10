// A brightness that follows a dataref: the value's range and the dimmest and brightest (BrightBlock).
import QtQuick
import QtQuick.Layouts
import X52Native

ColumnLayout {
    id: block
    property int which: 0
    property string title
    readonly property int rev: App.revision
    readonly property string ref: (rev, X52.bright_ref(which))
    readonly property bool on: ref !== ""
    readonly property int outLow: (rev, X52.bright_out_low(which))
    readonly property int outHigh: (rev, X52.bright_out_high(which))
    spacing: 8
    function write(c) {
        const w = which
        X52.bright_set(w, c.ref !== undefined ? c.ref : X52.bright_ref(w), c.inLow !== undefined ? c.inLow : X52.bright_in_low(w),
                       c.inHigh !== undefined ? c.inHigh : X52.bright_in_high(w), c.outLow !== undefined ? c.outLow : X52.bright_out_low(w),
                       c.outHigh !== undefined ? c.outHigh : X52.bright_out_high(w))
        App.tick()
    }
    UiHeading { text: block.title }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiLabel { text: "Dataref"; Layout.preferredWidth: 110 }
        UiLiveField { Layout.fillWidth: true; placeholderText: "empty: the fixed brightness slider applies"; value: block.ref
                      onCommit: t => block.write({ ref: t }); Accessible.name: "Dataref" }
    }
    UiNote {
        visible: block.on
        Layout.leftMargin: 118
        Layout.fillWidth: true
        text: { const s = App.liveStatus[App.statusKey(3, block.which, 0)]; return s ? s : " " }
    }
    RowLayout {
        visible: block.on
        spacing: 8
        UiLabel { text: "Value range"; Layout.preferredWidth: 110 }
        UiNumberField { implicitWidth: 80; value: (block.rev, X52.bright_in_low(block.which)); onCommit: v => block.write({ inLow: v }) }
        UiLabel { text: "(dim)  to" }
        UiNumberField { implicitWidth: 80; value: (block.rev, X52.bright_in_high(block.which)); onCommit: v => block.write({ inHigh: v }) }
        UiLabel { text: "(bright)" }
    }
    Repeater {
        model: block.on ? [["Dimmest", "outLow"], ["Brightest", "outHigh"]] : []
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            readonly property int value: block[modelData[1]]
            UiLabel { text: modelData[0]; Layout.preferredWidth: 110 }
            UiSlider { Layout.fillWidth: true; from: 0; to: 127; stepSize: 1; value: parent.value; Accessible.name: modelData[0]
                       onMoved: { const c = {}; c[modelData[1]] = Math.round(value); block.write(c) } }
            UiLabel { text: Math.floor(parent.value * 100 / 127) + " %"; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 48
                      font.features: { "tnum": 1 } }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        UiButton { text: "Use panel light dial"; onClicked: { X52.bright_set(block.which, "sim/cockpit2/electrical/instrument_brightness_ratio[0]", 0, 1, 10, 127); App.tick() } }
        UiButton { text: "Fixed brightness"; onClicked: { X52.bright_set(block.which, "", 0, 1, 10, 127); App.tick() } }
        Item { Layout.fillWidth: true }
        UiButton { text: "Try dim"; enabled: block.on && !App.pluginActive && App.connected; onClicked: { X52.bright_try(block.which, 0); App.tick() } }
        UiButton { text: "Try bright"; enabled: block.on && !App.pluginActive && App.connected; onClicked: { X52.bright_try(block.which, 1); App.tick() } }
        UiLabel { visible: App.brightTried === block.which; text: "Showing for a few seconds"; color: Look.secondary }
    }
}
