// The words of the tests shared by live lights, alarms and the master switches (main.swift). kind 0 is a live light
// rule, 1 an alarm, 2 a master switch (index 0 screen, 1 lights).
pragma Singleton
import QtQuick
import X52Native

QtObject {
    readonly property var ops: [">", ">=", "<", "<=", "==", "!="]
    readonly property var joins: ["Only this test", "AND", "OR"]
    readonly property var effects: ["Steady", "Blink", "Alternate"]
    // printf's %g: up to six significant digits, no trailing zeros
    function number(v) {
        if (!isFinite(v)) return String(v)
        if (v === 0) return "0"
        const e = Math.floor(Math.log10(Math.abs(v)))
        if (e < -4 || e >= 6) {
            const m = parseFloat((v / Math.pow(10, e)).toPrecision(6))
            return m + "e" + (e < 0 ? "-" : "+") + (Math.abs(e) < 10 ? "0" : "") + Math.abs(e)
        }
        return String(parseFloat(v.toPrecision(6)))
    }
    function condition(kind, index, which) {
        const ref = X52.trg_ref(kind, index, which)
        if (ref === "") return "no dataref yet"
        const core = ref + " " + ops[X52.trg_op(kind, index, which)] + " " + number(X52.trg_value(kind, index, which))
        return X52.trg_negate(kind, index, which) ? "NOT (" + core + ")" : core
    }
    function summary(kind, index) {
        const join = X52.trg_join(kind, index)
        if (join === 0) return condition(kind, index, 0)
        let text = condition(kind, index, 0) + " " + joins[join] + " " + condition(kind, index, 1)
        if (X52.trg_ref(kind, index, 2) !== "") text += " " + joins[join] + " " + condition(kind, index, 2)
        return text
    }
    function effectText(a) {
        const effect = X52.alarm_effect(a)
        if (effect === 0) return "steady"
        return (effect === 1 ? "blinks" : "alternates") + (X52.alarm_fast(a) ? " fast" : " slowly")
    }
    // The open or ticked rows are kept as lists of numbers.
    function has(list, i) { return list.indexOf(i) >= 0 }
    function toggled(list, i) { return has(list, i) ? list.filter(x => x !== i) : list.concat([i]) }
}
