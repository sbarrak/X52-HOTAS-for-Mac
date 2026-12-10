// A number with - and + beside it (the Mac's Stepper and the app's QuickStepper: held down, it keeps going and
// speeds up). `format` turns the value into its words.
import QtQuick
import QtQuick.Controls.Basic

Row {
    id: st
    property int value: 0
    property int from: 0
    property int to: 100
    property int step: 1
    property var format: v => String(v)
    property int textWidth: 0
    property string tip: ""
    signal changed(int value)
    spacing: 6
    function nudge(by) {
        const v = Math.max(from, Math.min(to, value + by))
        if (v !== value) changed(v)
    }
    Text {
        width: st.textWidth > 0 ? st.textWidth : implicitWidth
        anchors.verticalCenter: parent.verticalCenter
        text: st.format(st.value)
        color: Look.text
        font.pixelSize: Look.body
        font.features: { "tnum": 1 }
        horizontalAlignment: Text.AlignRight
    }
    Rectangle {
        width: 34; height: 22; radius: 6
        anchors.verticalCenter: parent.verticalCenter
        color: Look.fill
        border.color: st.activeFocus || focusPad.activeFocus ? Look.accent : Look.hairline
        Item {
            id: focusPad
            anchors.fill: parent
            activeFocusOnTab: true
            Keys.onUpPressed: st.nudge(st.step)
            Keys.onDownPressed: st.nudge(-st.step)
            Keys.onRightPressed: st.nudge(st.step)
            Keys.onLeftPressed: st.nudge(-st.step)
            Accessible.role: Accessible.SpinBox
            Accessible.name: st.format(st.value)
        }
        Repeater {
            model: 2   // 0: minus, 1: plus
            Item {
                x: index * parent.width / 2
                width: parent.width / 2; height: parent.height
                Text {
                    anchors.centerIn: parent
                    text: index === 0 ? "−" : "+"
                    color: (index === 0 ? st.value > st.from : st.value < st.to) ? Look.text : Look.tertiary
                    font.pixelSize: 14
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    property int held: 0
                    onPressed: { held = 0; st.nudge(index === 0 ? -st.step : st.step); repeat.restart() }
                    onReleased: repeat.stop()
                    onCanceled: repeat.stop()
                    Timer {
                        id: repeat
                        interval: press.held === 0 ? 400 : press.held < 10 ? 90 : 40
                        repeat: true
                        onTriggered: { press.held++; st.nudge((index === 0 ? -1 : 1) * st.step * (press.held > 20 ? 5 : 1)) }
                    }
                }
            }
        }
        Rectangle { x: parent.width / 2; y: 4; width: 1; height: parent.height - 8; color: Look.hairline }
    }
    ToolTip.visible: tip !== "" && hover.hovered
    ToolTip.delay: 800
    ToolTip.text: tip
    HoverHandler { id: hover }
}
