// Hangar's Home page, a workbench beside the stage: the button last pressed on the stick and what it does in each
// mode (the stage's picture marks it); the stick and levers for the other analog controls; the mode's lights; an
// annunciator panel for the alarms; and a strip with the time, Test and Calibrate. The profile, the plugin's switch
// and the stick's status are in the top bar, and the stick's screen is on the stage, so they are not repeated.
import AppKit
import SwiftUI

struct HangarHome: View {
    @ObservedObject var m: Model

    private let gap: CGFloat = 10

    var body: some View {
        GeometryReader { space in
            // The axes and lights take what the other panels leave, within what reads well.
            let middle = max(188, min(240, (space.size.height - 122 - 128 - 46 - 3 * gap).rounded(.down)))
            ScrollView {
                VStack(spacing: gap) {
                    PressedPanel(m: m)
                    HStack(spacing: gap) {
                        LeversPanel(m: m)
                        LampsPanel(m: m).frame(width: 246)
                    }
                    .frame(height: middle)
                    AnnunciatorPanel(m: m)
                    BenchStrip(m: m)
                }
                .frame(maxWidth: 940)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct Panel<Content: View>: View {
    @ObservedObject var m: Model
    let title: String
    let page: Int
    var note = ""
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button { m.open(page) } label: {
                    HStack(spacing: 5) {
                        Text(title).font(.system(.headline, design: .rounded)).lineLimit(1).fixedSize()
                        Image(systemName: "chevron.right").font(.caption2.weight(.bold)).foregroundStyle(Color.skinAccent)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Open \(pageTitle(page))")
                .accessibilityLabel("Open \(title)")
                Spacer(minLength: 4)
                Text(note).font(.callout).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            }
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .modifier(HomeCard(radius: 14))
    }
}

// MARK: - The pressed button

/// The button last pressed on the stick (before any press, the one chosen on the picture), and what it does in each
/// of the three modes; with the pinkie held, what it does with the pinkie.
private struct PressedPanel: View {
    @ObservedObject var m: Model

    var body: some View {
        let pressed = m.connected && m.pressed > 0
        let button = pressed ? m.pressed : m.btn
        let reserved = x52_button_reserved(Int32(button)) != 0
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text(str(x52_button_name(Int32(button)))).font(.system(.title2, design: .rounded).weight(.bold)).lineLimit(1)
                Text("Button \(button) · \(pressed ? "last pressed" : "press one on the stick")\(m.shift ? " · with the pinkie" : "")")
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 6)
                Button("Program it") {
                    m.btn = button
                    let layer = Int(x52_bind_layer(Int32(button), Int32(m.mode + (m.shift ? 3 : 0))))
                    m.btnLayer = layer >= 0 ? layer : m.mode + (m.shift ? 3 : 0)
                    m.open(6)
                }
                .disabled(reserved)
                .help(reserved ? "This control cannot be programmed" : "Open Buttons at this one")
            }
            if reserved {
                Text("The mode dial, the pinkie as shift and the clutch as safe mode carry no actions.")
                    .font(.callout).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 66, alignment: .topLeading)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(1...3, id: \.self) { mode in column(button, mode) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 122, alignment: .topLeading)
        .modifier(HomeCard(radius: 14))
    }

    private func column(_ button: Int, _ mode: Int) -> some View {
        // With the pinkie held, a mode without a pinkie shift still does its plain action.
        let shifted = m.shift && x52_button_count(Int32(mode), 1) >= 0
        let found = Int(x52_bind_layer(Int32(button), Int32(shifted ? mode + 3 : mode)))
        let layer = Int32(max(0, found))
        let b = Int32(button)
        let steps = (0...2).map { found < 0 ? 0 : Int(x52_step_count(b, layer, Int32($0))) }
        let label = found < 0 ? "" : str(x52_bind_label(b, layer, 0))
        let main = found < 0 ? "No action" : steps[0] > 0 || !label.isEmpty ? str(x52_bind_summary(b, layer)) : "Nothing when pressed"
        let held = steps[1] > 0 ? str(x52_bind_label(b, layer, 1)) : ""
        var more: [String] = []
        if steps[1] > 0 { more.append("Hold: \(held.isEmpty ? "an action" : held)") }
        if steps[2] > 0 { more.append("Has a release action") }
        if found == 0 { more.append("From Any mode") }
        let here = mode == m.mode
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return VStack(alignment: .leading, spacing: 2) {
            Text("Mode \(mode)").font(.caption.weight(.semibold)).foregroundStyle(here ? Color.skinAccent : Color.secondary)
            Text(main).font(.callout.weight(.semibold)).foregroundStyle(found < 0 ? Color.secondary : Color.primary).lineLimit(2)
            ForEach(more, id: \.self) { Text($0).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
        }
        .padding(.horizontal, 9).padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 66, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(Color.skinAccent.opacity(here ? 0.12 : 0)))
        .overlay(shape.strokeBorder(here ? Color.skinAccent : Color.primary.opacity(0.14)))
        .help(([main] + more).joined(separator: "\n"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mode \(mode)\(here ? ", the stick's mode" : ""): " + ([main] + more).joined(separator: ", "))
    }
}

// MARK: - Axes and lights

private struct LeversPanel: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }

    var body: some View {
        Panel(m: m, title: "Axes", page: 7, note: m.connected ? "" : "No stick") {
            HStack(spacing: 14) {
                StickPad(x: percent(0x30), y: percent(0x31), colour: .skinAccent)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 160, maxHeight: .infinity)
                HStack(spacing: 4) {
                    ForEach([("Throttle", 0x32), ("Twist", 0x35), ("Rotary 1", 0x33), ("Rotary 2", 0x34), ("Slider", 0x36)], id: \.1) { axis in
                        Lever(name: axis.0, value: percent(axis.1))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

/// An analog control as a lever in its slot: the handle's height is how far it is.
private struct Lever: View {
    let name: String
    let value: Double?      // 0...1; nil without a stick
    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { slot in
                let travel = max(0, slot.size.height - 9)
                ZStack(alignment: .bottom) {
                    Capsule().fill(Color.primary.opacity(0.12)).frame(width: 8)
                    if let v = value {
                        RoundedRectangle(cornerRadius: 3).fill(Color.skinAccent).frame(width: 24, height: 9)
                            .offset(y: -travel * max(0, min(1, v)))
                    }
                }
                .frame(width: slot.size.width, height: slot.size.height)
            }
            Text(name).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            Text(value.map { "\(Int(($0 * 100).rounded()))" } ?? "–").font(.callout.weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(value.map { "\(Int(($0 * 100).rounded())) percent" } ?? "no stick")
    }
}

/// The eleven lights in one grid; they behave as on Crystal's Lights card.
private struct LampsPanel: View {
    @ObservedObject var m: Model
    var body: some View {
        let pressed = m.connected ? m.pressed : 0
        let spots = lampGroups.flatMap { $0.spots }
        Panel(m: m, title: lightsTitle(m), page: 0) {
            VStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { line in
                    HStack(spacing: 3) {
                        ForEach(0..<4, id: \.self) { place in
                            if line * 4 + place < spots.count { LampView(m: m, spot: spots[line * 4 + place], pressed: pressed) }
                            else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
    }
}

// MARK: - Alarms

/// A caption per alarm, four across, as on a cockpit's annunciator panel: dark until it is on, then lit in its colour
/// and pulsing. A click tries it on the stick.
private struct AnnunciatorPanel: View {
    @ObservedObject var m: Model

    private func active(_ i: Int) -> Bool { i < m.alarmStates.count && m.alarmStates[i] == 1 }

    var body: some View {
        let count = Int(x52_alarm_count())
        let on = (0..<count).filter { active($0) }.count
        let unknown = count > 0 && !m.alarmStates.contains { $0 >= 0 }
        Panel(m: m, title: "Alarms", page: 2, note: on > 0 ? "\(on) active" : unknown ? "Waiting for X-Plane" : "") {
            if count == 0 {
                Text("No alarms yet").font(.callout).foregroundStyle(.secondary).frame(minHeight: 32)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                    ForEach(0..<count, id: \.self) { caption($0) }
                }
            }
        }
        .frame(minHeight: 128)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func caption(_ i: Int) -> some View {
        let on = active(i)
        let level = max(1, min(3, Int(x52_alarm_color(Int32(i)))))
        let name = str(x52_alarm_name(Int32(i)))
        let canTry = !m.pluginActive && m.connected
        let shape = RoundedRectangle(cornerRadius: 5, style: .continuous)
        return Button {
            if canTry { x52_alarm_try(Int32(i)); m.tick() } else { m.open(2) }
        } label: {
            ZStack {
                shape.fill(Color.primary.opacity(0.05))
                if on { Pulsing { shape.fill(swatch[level]) } }
                HStack(spacing: 6) {
                    // Its colour, so that the captions can be told apart before any is on.
                    if !on { Circle().fill(swatch[level].opacity(0.5)).frame(width: 7, height: 7) }
                    Text(name).font(.callout.weight(on ? .bold : .regular))
                        .foregroundStyle(on ? (level == 3 ? Color.white : Color.black) : Color.secondary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 6)
            }
            .frame(height: 32)
            .overlay(shape.strokeBorder(on ? swatch[level] : Color.primary.opacity(0.14), lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(canTry ? "Try \(name) on the stick" : "Open Alarms")
        .accessibilityLabel(name)
        .accessibilityValue(on ? "Active" : "Not active")
    }
}

// MARK: - Strip

private struct BenchStrip: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 12) {
            Button { m.open(3) } label: {
                TimelineView(.periodic(from: .now, by: 1)) { clock in
                    Text("\(gmt(clock.date, "HH:mm")) GMT · screen \(max(0, min(127, m.get("mfd_brightness"))) * 100 / 127) %")
                        .font(.callout.weight(.semibold)).monospacedDigit().lineLimit(1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).help("Open Screen & clock")
            Spacer(minLength: 8)
            Button { m.open(4) } label: {
                Text("Test · held \(!m.connected || m.held.isEmpty ? "nothing" : m.held)").lineLimit(1).frame(maxWidth: 230)
            }
            .help(!m.connected || m.moved.isEmpty ? "Open Test" : "Last moved: \(m.moved)")
            Button("Calibrate stick...") { m.openCalibration() }
                .help(str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? "Not calibrated")
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 46)
        .modifier(HomeCard(radius: 14))
    }
}
