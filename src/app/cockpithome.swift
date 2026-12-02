// Glass Cockpit's Home page: dark instrument displays, in light and in dark. Gauges (twist, throttle, both rotaries,
// the slider and the screen's brightness) beside large alarm blocks; below, the stick's marker, the stick's screen
// with its mode and button counts, and the mode's lights; and a strip with the plugin's button, Demo, Test and
// Calibrate. A display's title opens its page. The lights are the same lamps as on Crystal's and Frost's Home.
import AppKit
import SwiftUI

private let cyan = Color(red: 0.33, green: 0.84, blue: 0.95)
private let magenta = Color(red: 0.95, green: 0.37, blue: 0.82)
private let lcdGreen = Color(red: 0.37, green: 0.89, blue: 0.48)
private let glass = Color(red: 0.043, green: 0.059, blue: 0.086)
private let bezel = Color(red: 0.165, green: 0.188, blue: 0.235)
private let unlit = Color(red: 0.145, green: 0.173, blue: 0.227)

struct CockpitHome: View {
    @ObservedObject var m: Model

    private let gap: CGFloat = 9
    private let strip: CGFloat = 58

    var body: some View {
        GeometryReader { space in
            // The two rows of displays share what the strip leaves, within what reads well.
            let room = space.size.height - strip - 2 * gap
            let top = max(206, min(290, (room * 0.52).rounded(.down)))
            let middle = max(196, min(270, (room - top).rounded(.down)))
            let width = min(1100, space.size.width)
            let side = ((width - 2 * gap) / 3.35).rounded(.down)
            ScrollView {
                VStack(spacing: gap) {
                    HStack(spacing: gap) {
                        GaugesDisplay(m: m)
                        AlarmBlocks(m: m)
                    }
                    .frame(height: top)
                    HStack(spacing: gap) {
                        StickDisplay(m: m).frame(width: side)
                        ScreenDisplay(m: m)
                        LightsDisplay(m: m).frame(width: side)
                    }
                    .frame(height: middle)
                    SwitchStrip(m: m).frame(height: strip)
                }
                .frame(width: width)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
            .environment(\.colorScheme, .dark)
        }
    }
}

/// The dark glass of a display in its bezel.
private struct Bezel: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        content.background(shape.fill(glass)).overlay(shape.strokeBorder(bezel, lineWidth: 3))
    }
}

private struct Display<Content: View>: View {
    @ObservedObject var m: Model
    let title: String
    let page: Int
    var note = ""
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Button { m.open(page) } label: {
                    HStack(spacing: 5) {
                        Text(title.uppercased()).font(.system(.callout, design: .monospaced).weight(.semibold)).lineLimit(1).fixedSize()
                        Image(systemName: "chevron.right").font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(cyan)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Open \(pageTitle(page))")
                .accessibilityLabel("Open \(pageTitle(page))")
                Spacer(minLength: 4)
                Text(note).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            }
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(Bezel())
    }
}

// MARK: - Gauges

private struct GaugesDisplay: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }

    var body: some View {
        let brightness = Double(max(0, min(127, m.get("mfd_brightness")))) / 127
        Display(m: m, title: "Axes and screen", page: 7, note: m.connected ? "%" : "No stick") {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    Gauge(name: "Twist", value: percent(0x35))
                    Gauge(name: "Throttle", value: percent(0x32))
                    Gauge(name: "Rotary 1", value: percent(0x33))
                }
                HStack(spacing: 4) {
                    Gauge(name: "Rotary 2", value: percent(0x34))
                    Gauge(name: "Slider", value: percent(0x36))
                    Button { m.open(3) } label: { Gauge(name: "Screen", value: brightness, colour: magenta) }
                        .buttonStyle(.plain).help("Screen brightness: open Screen & clock")
                }
            }
        }
    }
}

/// A round gauge, open at the bottom, filling clockwise, with a white dot at the value and the figure in the middle.
private struct Gauge: View {
    let name: String
    let value: Double?      // 0...1; nil without a stick
    var colour = cyan

    var body: some View {
        VStack(spacing: 1) {
            GeometryReader { space in
                let side = min(space.size.width, space.size.height)
                Canvas { context, size in
                    let line = max(4, size.width * 0.085), radius = size.width / 2 - line
                    let centre = CGPoint(x: size.width / 2, y: size.height / 2)
                    func arc(_ to: Double) -> Path {
                        var p = Path()
                        p.addArc(center: centre, radius: radius, startAngle: .degrees(135), endAngle: .degrees(135 + 270 * to), clockwise: false)
                        return p
                    }
                    context.stroke(arc(1), with: .color(unlit), style: StrokeStyle(lineWidth: line, lineCap: .round))
                    guard let v = value else { return }
                    if v > 0.004 { context.stroke(arc(min(1, v)), with: .color(colour), style: StrokeStyle(lineWidth: line, lineCap: .round)) }
                    let a = (135 + 270 * min(1, v)) * .pi / 180
                    let dot = CGPoint(x: centre.x + radius * cos(a), y: centre.y + radius * sin(a))
                    context.fill(Path(ellipseIn: CGRect(x: dot.x - line * 0.42, y: dot.y - line * 0.42, width: line * 0.84, height: line * 0.84)),
                                 with: .color(.white))
                }
                .overlay(Text(value.map { "\(Int(($0 * 100).rounded()))" } ?? "–")
                    .font(.system(size: max(12, side * 0.23), weight: .semibold, design: .monospaced)))
                .frame(width: side, height: side)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Text(name).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(value.map { "\(Int(($0 * 100).rounded())) percent" } ?? "no stick")
    }
}

// MARK: - Alarms

/// A block per alarm, two across: one that is on lights up in its colour and pulses. A click tries it on the stick.
private struct AlarmBlocks: View {
    @ObservedObject var m: Model
    private let least: CGFloat = 30

    private func active(_ i: Int) -> Bool { i < m.alarmStates.count && m.alarmStates[i] == 1 }

    var body: some View {
        let count = Int(x52_alarm_count())
        let on = (0..<count).filter { active($0) }
        let unknown = count > 0 && !m.alarmStates.contains { $0 >= 0 }
        Display(m: m, title: "Alarms", page: 2,
                note: !on.isEmpty ? "\(on.count) active" : unknown ? "Waiting for X-Plane" : "") {
            if count == 0 {
                Text("No alarms yet").font(.callout).foregroundStyle(.secondary)
            } else {
                GeometryReader { space in
                    let rows = max(1, Int((space.size.height + 6) / (least + 6)))
                    let fit = rows * 2
                    // When they do not all fit, the active ones come first, so none is on out of sight.
                    let all = count <= fit ? Array(0..<count) : on + (0..<count).filter { !active($0) }
                    let shown = Array(all.prefix(count <= fit ? count : fit - 1))
                    let places = shown.count + (shown.count < count ? 1 : 0)
                    VStack(spacing: 6) {
                        ForEach(0..<(places + 1) / 2, id: \.self) { row in
                            HStack(spacing: 6) {
                                ForEach(0..<2, id: \.self) { column in
                                    let place = row * 2 + column
                                    if place < shown.count { block(shown[place]) }
                                    else if place < places { more(count - shown.count) }
                                    else { Color.clear }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func more(_ n: Int) -> some View {
        Button { m.open(2) } label: {
            Text("\(n) more").font(.system(.callout, design: .monospaced)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(bezel, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func block(_ i: Int) -> some View {
        let on = active(i)
        let level = max(1, min(3, Int(x52_alarm_color(Int32(i)))))
        let name = str(x52_alarm_name(Int32(i)))
        let canTry = !m.pluginActive && m.connected
        return Button {
            if canTry { x52_alarm_try(Int32(i)); m.tick() } else { m.open(2) }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(Color(red: 0.07, green: 0.094, blue: 0.137))
                if on { Pulsing { RoundedRectangle(cornerRadius: 7).fill(swatch[level]) } }
                HStack(spacing: 7) {
                    // Its colour, so that the blocks can be told apart before any is on.
                    if !on { Circle().fill(swatch[level].opacity(0.45)).frame(width: 7, height: 7) }
                    Text(name).font(.system(.callout, design: .monospaced).weight(on ? .bold : .regular))
                        .foregroundStyle(on ? (level == 3 ? Color.white : Color.black) : Color.secondary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 6)
            }
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(on ? swatch[level] : bezel, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(canTry ? "Try \(name) on the stick" : "Open Alarms")
        .accessibilityLabel(name)
        .accessibilityValue(on ? "Active" : "Not active")
    }
}

/// Brighter and dimmer in turn; steady with Reduce Motion.
private struct Pulsing<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        if still {
            content
        } else {
            TimelineView(.periodic(from: .now, by: 0.5)) { beat in
                let bright = Int(beat.date.timeIntervalSinceReferenceDate * 2) % 2 == 0
                content.opacity(bright ? 1 : 0.6).animation(calmly(.easeInOut(duration: 0.45)), value: bright)
            }
        }
    }
}

// MARK: - Stick, screen and lights

/// Where the stick is: a magenta marker on crossed lines, forward at the top, and each direction in words.
private struct StickDisplay: View {
    @ObservedObject var m: Model

    // -1 (left, or forward) to 1 (right, or back); 0 is the centre.
    private func off(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { max(-1, min(1, Double($0.percent) / 50 - 1)) } : nil
    }
    private func said(_ value: Double?, _ low: String, _ high: String) -> String {
        guard let v = value else { return "–" }
        let far = Int((abs(v) * 100).rounded())
        return far == 0 ? "Centre" : "\(v < 0 ? low : high) \(far) %"
    }

    var body: some View {
        let x = off(0x30), y = off(0x31)
        let across = said(x, "Left", "Right"), along = said(y, "Fwd", "Back")
        Display(m: m, title: "Stick", page: 7) {
            VStack(spacing: 6) {
                Canvas { context, size in
                    let side = min(size.width, size.height)
                    let box = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side).insetBy(dx: 1, dy: 1)
                    let frame = Path(roundedRect: box, cornerRadius: 8)
                    context.fill(frame, with: .color(Color(red: 0.063, green: 0.094, blue: 0.149)))
                    context.stroke(frame, with: .color(bezel), lineWidth: 1)
                    var cross = Path()
                    cross.move(to: CGPoint(x: box.midX, y: box.minY + 7)); cross.addLine(to: CGPoint(x: box.midX, y: box.maxY - 7))
                    cross.move(to: CGPoint(x: box.minX + 7, y: box.midY)); cross.addLine(to: CGPoint(x: box.maxX - 7, y: box.midY))
                    context.stroke(cross, with: .color(bezel), lineWidth: 1)
                    guard let x = x, let y = y else { return }
                    let at = CGPoint(x: box.midX + x * (box.width / 2 - 8), y: box.midY + y * (box.height / 2 - 8))
                    var line = Path()
                    line.move(to: CGPoint(x: box.midX, y: box.midY)); line.addLine(to: at)
                    context.stroke(line, with: .color(cyan), lineWidth: 1.5)
                    context.fill(Path(ellipseIn: CGRect(x: at.x - 6, y: at.y - 6, width: 12, height: 12)), with: .color(magenta))
                }
                HStack {
                    Text(across)
                    Spacer(minLength: 4)
                    Text(along)
                }
                .font(.system(.caption, design: .monospaced)).lineLimit(1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Stick position")
            .accessibilityValue(x == nil ? "no stick" : "\(across), \(along)")
        }
    }
}

/// The stick's screen, the mode its dial is in, how many buttons each mode has, and the way to program them.
private struct ScreenDisplay: View {
    @ObservedObject var m: Model
    var body: some View {
        // The minute is enough here, and the page is redrawn far more often than that.
        TimelineView(.periodic(from: .now, by: 1)) { clock in
            Display(m: m, title: "Screen", page: 3, note: gmt(clock.date, "HH:mm") + " GMT") {
                VStack(spacing: 0) {
                    StickScreen(lines: m.screen)
                    Spacer(minLength: 4)
                    ZStack(alignment: .topLeading) {
                        SqueezeContour(count: 3, selected: m.mode - 1, width: 62, height: 22, gap: 2, radius: 11,
                                       accent: .skinAccent, layout: "home")
                        HStack(spacing: 2) {
                            ForEach(1...3, id: \.self) { n in
                                Text("Mode \(n)").font(.caption.weight(m.mode == n ? .semibold : .regular))
                                    .foregroundStyle(.white.opacity(m.mode == n ? 1 : 0.6))
                                    .frame(width: 62, height: 22)
                            }
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Stick mode \(m.mode)")
                    Spacer(minLength: 4)
                    Button { m.open(6) } label: {
                        HStack(spacing: 11) {
                            Text("Buttons").foregroundStyle(.secondary)
                            ForEach(1...3, id: \.self) { n in
                                Text("M\(n) \(max(0, Int(x52_button_count(Int32(n), 0))))").foregroundStyle(n == m.mode ? lcdGreen : .white)
                            }
                        }
                        .font(.system(.caption, design: .monospaced)).lineLimit(1)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).help("Buttons programmed in each mode, of 51")
                    Spacer(minLength: 4)
                    Button { m.open(6) } label: { Text("Program buttons").frame(width: 180) }
                }
            }
        }
    }
}

private struct LightsDisplay: View {
    @ObservedObject var m: Model
    var body: some View {
        let pressed = m.connected ? m.pressed : 0
        let spots = lampGroups.flatMap { $0.spots }
        Display(m: m, title: lightsTitle(m), page: 0, note: pressed > 0 ? pressedNote(pressed) : "") {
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

// MARK: - Strip

private struct SwitchStrip: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 12) {
            PowerButton(m: m, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                SteadyText(m.pluginEnabled ? "Plugin on" : "Plugin off", widest: pluginSwitchWords)
                    .font(.system(.callout, design: .monospaced).weight(.semibold))
                HStack(spacing: 8) {
                    StickStatus(m: m).font(.caption)
                    if m.xplane.isEmpty || m.pluginState != 2 {
                        Text(m.xplane.isEmpty ? "X-Plane 12 not found" : m.pluginState == 1 ? "Plugin out of date" : "Plugin not installed")
                            .font(.caption).foregroundStyle(.orange).lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            DemoButton(m: m)
            Button { m.open(4) } label: {
                Text("Test · held \(!m.connected || m.held.isEmpty ? "nothing" : m.held)").lineLimit(1).frame(maxWidth: 210)
            }
            .help(!m.connected || m.moved.isEmpty ? "Open Test" : "Last moved: \(m.moved)")
            Button("Calibrate stick...") { m.openCalibration() }
                .help(str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? "Not calibrated")
        }
        .padding(.horizontal, 15)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(Bezel())
    }
}
