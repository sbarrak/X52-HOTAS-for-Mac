// Frost's Home page: the dark banner of the stick across the top (the plugin's button, the stick's screen and mode,
// Demo and Program buttons, and the pictures of the devices where there are any), and two rows of live tiles below:
// Buttons, Lights, Alarms and Screen & clock; Axes (double width), Test and Calibrate. It shares the lights, the
// alarms and the axis bars with Crystal's Home.
import AppKit
import SwiftUI

struct FrostHome: View {
    @ObservedObject var m: Model

    private let gap: CGFloat = 12

    var body: some View {
        GeometryReader { space in
            // The banner and the two rows share the height there is, within what reads well.
            let banner = max(150, min(230, (space.size.height * 0.3).rounded(.down)))
            let row = max(180, min(240, ((space.size.height - banner - 2 * gap) / 2).rounded(.down)))
            let width = min(1100, space.size.width)
            let column = ((width - 3 * gap) / 4).rounded(.down)
            ScrollView {
                VStack(spacing: gap) {
                    FrostBanner(m: m).frame(height: banner)
                    HStack(spacing: gap) {
                        ModeCountsTile(m: m).frame(width: column)
                        LampTile(m: m).frame(width: column)
                        AlarmLampsCard(m: m).frame(width: column)
                        ClockTile(m: m).frame(width: column)
                    }
                    .frame(height: row)
                    HStack(spacing: gap) {
                        StickBarsTile(m: m).frame(width: 2 * column + gap)
                        HeldTile(m: m).frame(width: column)
                        CalibrateTile(m: m).frame(width: column)
                    }
                    .frame(height: row)
                }
                .frame(width: 4 * column + 3 * gap)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
        }
    }
}

private struct FrostBanner: View {
    @ObservedObject var m: Model

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        HStack(spacing: 12) {
            VStack(spacing: 6) {
                PowerButton(m: m)
                SteadyText(m.pluginEnabled ? "Plugin on" : "Plugin off", widest: pluginSwitchWords)
                    .font(.system(.headline, design: .rounded))
                StickStatus(m: m).font(.caption)
                if m.xplane.isEmpty || m.pluginState != 2 {
                    Text(m.xplane.isEmpty ? "X-Plane 12 not found" : m.pluginState == 1 ? "Out of date in X-Plane 12"
                         : "Not installed in X-Plane 12")
                        .font(.caption).foregroundStyle(.orange).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .frame(width: 190)
            device(.throttle)
            VStack(spacing: 7) {
                Text("YOUR X52 PRO").font(.caption.weight(.semibold)).tracking(1.4).foregroundStyle(.white.opacity(0.55))
                StickScreen(lines: m.screen)
                // The mode the stick's dial is in; the dial is on the stick.
                ZStack(alignment: .topLeading) {
                    SqueezeContour(count: 3, selected: m.mode - 1, width: 62, height: 24, gap: 2, radius: 12,
                                   accent: .skinAccent, layout: "home")
                    HStack(spacing: 2) {
                        ForEach(1...3, id: \.self) { n in
                            Text("Mode \(n)").font(.callout.weight(m.mode == n ? .semibold : .regular))
                                .foregroundStyle(.white.opacity(m.mode == n ? 1 : 0.6))
                                .frame(width: 62, height: 24)
                        }
                    }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Stick mode \(m.mode)")
            }
            .fixedSize()
            device(.stick)
            VStack(spacing: 10) {
                DemoButton(m: m)
                Button { m.open(6) } label: { Text("Program buttons").frame(width: 130) }
                    .buttonStyle(.borderedProminent)
            }
            .frame(width: 190)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(RadialGradient(colors: [Color.skinAccent.opacity(0.38), .clear], center: .bottomLeading,
                                              startRadius: 10, endRadius: 340)))
        .background(shape.fill(LinearGradient(colors: [Color(red: 0.14, green: 0.16, blue: 0.22), Color(red: 0.045, green: 0.055, blue: 0.085)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(shape.strokeBorder(.white.opacity(0.1)))
        .environment(\.colorScheme, .dark)
    }

    /// The picture of a device, where there is one; its room stays empty otherwise.
    private func device(_ side: DeviceSide) -> some View {
        ZStack {
            Color.clear
            DevicePhoto(m: m, side: side).shadow(color: .black.opacity(0.5), radius: 10, y: 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { m.open(6) }
        .help("Program the buttons")
    }
}

/// How many of the 51 buttons are programmed in each mode; the stick's mode stands out.
struct ModeCountsTile: View {
    @ObservedObject var m: Model
    var body: some View {
        ControlCard(m: m, title: "Buttons", page: 6, note: "of 51") {
            VStack(spacing: 0) {
                ForEach(1...3, id: \.self) { mode in
                    let count = max(0, Int(x52_button_count(Int32(mode), 0)))
                    let pinkie = Int(x52_button_count(Int32(mode), 1))
                    let here = mode == m.mode
                    HStack(spacing: 8) {
                        Text("M\(mode)").font(.callout.weight(here ? .bold : .regular)).frame(width: 26, alignment: .leading)
                        GeometryReader { track in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.1))
                                Capsule().fill(Color.skinAccent.opacity(here ? 1 : 0.5)).frame(width: track.size.width * min(1, Double(count) / 51))
                            }
                        }
                        .frame(height: 7)
                        Text("\(count)").font(.system(.title3, design: .rounded).weight(here ? .bold : .regular)).monospacedDigit()
                            .frame(width: 28, alignment: .trailing)
                    }
                    .frame(maxHeight: .infinity)
                    .help(pinkie < 0 ? "Mode \(mode): \(count) programmed" : "Mode \(mode): \(count) programmed, \(pinkie) with the pinkie")
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Mode \(mode)\(here ? ", the stick's mode" : ""): \(count) of 51 programmed\(pinkie < 0 ? "" : ", \(pinkie) with the pinkie")")
                }
            }
        }
    }
}

/// The eleven lights in one grid; they behave as on Crystal's Lights card.
struct LampTile: View {
    @ObservedObject var m: Model
    var body: some View {
        let pressed = m.connected ? m.pressed : 0
        let spots = lampGroups.flatMap { $0.spots }
        // On Military's display the heading with the pinkie leaves no room for the note; the lamp's ring still shows
        // what is pressed.
        ControlCard(m: m, title: lightsTitle(m), page: 0, note: pressed > 0 && !(HUD.on && m.shift) ? pressedNote(pressed) : "") {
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

/// The time at Greenwich and the screen's brightness. (The screen itself is in the banner.)
private struct ClockTile: View {
    @ObservedObject var m: Model
    var body: some View {
        let brightness = max(0, min(127, m.get("mfd_brightness")))
        ControlCard(m: m, title: "Screen & clock", page: 3) {
            VStack(spacing: 4) {
                Spacer(minLength: 0)
                TimelineView(.periodic(from: .now, by: 1)) { clock in
                    VStack(spacing: 0) {
                        Text(gmt(clock.date, "HH:mm")).font(.system(size: 34, weight: .semibold, design: .rounded)).monospacedDigit()
                        Text("GMT · " + gmt(clock.date, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][max(0, min(2, m.get("date_format")))]))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    Image(systemName: "sun.max.fill").foregroundStyle(Color.skinAccent).accessibilityHidden(true)
                    ProgressView(value: Double(brightness), total: 127)
                    Text("\(brightness * 100 / 127) %").monospacedDigit().foregroundStyle(.secondary).fixedSize()
                }
                .font(.callout)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Screen brightness \(brightness * 100 / 127) percent")
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// The two directions' colours, a pair that stays apart with colour-blindness, in light and in dark.
private func pairColour(light: UInt32, dark: UInt32) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        let c = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        return NSColor(srgbRed: CGFloat(c >> 16 & 0xff) / 255, green: CGFloat(c >> 8 & 0xff) / 255, blue: CGFloat(c & 0xff) / 255, alpha: 1)
    })
}
private let rollColour = pairColour(light: 0x2a78d6, dark: 0x3987e5)
private let pitchColour = pairColour(light: 0xeb6834, dark: 0xd95926)

/// The stick's two directions as bars that fill from the centre, each lying the way it moves (left and right across,
/// forward up and back down), and the other analog controls as bars.
private struct StickBarsTile: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }

    var body: some View {
        ControlCard(m: m, title: "Axes", page: 7, note: m.connected ? "" : "No stick") {
            HStack(spacing: 16) {
                direction("Left / right", "roll", 0x30, rollColour, upright: false, ends: ("Left", "Right"))
                    .frame(width: 160)
                direction("Fwd / back", "pitch", 0x31, pitchColour, upright: true, ends: ("Fwd", "Back"))
                    .frame(width: 76)
                VStack(spacing: 0) {
                    ForEach([("Twist", 0x35), ("Throttle", 0x32), ("Rotary 1", 0x33), ("Rotary 2", 0x34), ("Slider", 0x36)], id: \.1) { axis in
                        AxisBar(name: axis.0, value: percent(axis.1)).frame(maxHeight: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// One direction: its name in its colour, the bar from the centre, and how far it is to which side.
    private func direction(_ name: String, _ axis: String, _ usage: Int, _ colour: Color, upright: Bool,
                           ends: (String, String)) -> some View {
        // -1 (left, or forward) to 1 (right, or back); 0 is the centre.
        let off = percent(usage).map { max(-1, min(1, $0 * 2 - 1)) }
        let far = off.map { Int((abs($0) * 100).rounded()) }
        let said = far.map { $0 == 0 ? "Centre" : "\((off ?? 0) < 0 ? ends.0 : ends.1) \($0) %" } ?? "–"
        let dead = m.get("axis_\(axis)_deadzone"), expo = m.get("axis_\(axis)_expo")
        return VStack(spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(colour).frame(width: 8, height: 8)
                Text(name).font(.caption).lineLimit(1).fixedSize()
            }
            CentreBar(off: off, dead: Double(dead) / 100, colour: colour, upright: upright)
                .frame(maxWidth: upright ? 20 : .infinity, maxHeight: upright ? .infinity : 22)
                .frame(maxHeight: .infinity)
            if !upright {
                HStack { Text(ends.0); Spacer(); Text(ends.1) }.font(.caption2).foregroundStyle(.secondary)
            }
            Text(said).font(.callout.weight(.semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
        }
        .help("\(name): dead zone \(dead) %, expo \(expo) %")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(off == nil ? "no stick" : said)
    }
}

/// A track with a mark at its middle, filled from there towards the side the control is on. The dead zone is the
/// darker piece around the middle.
private struct CentreBar: View {
    let off: Double?        // -1...1; nil without a stick
    let dead: Double        // part of each half
    let colour: Color
    let upright: Bool       // -1 at the top; otherwise -1 at the left
    var body: some View {
        Canvas { context, size in
            let length = upright ? size.height : size.width, thick = upright ? size.width : size.height
            let middle = length / 2
            func piece(_ from: CGFloat, _ to: CGFloat) -> CGRect {
                let low = min(from, to), long = abs(to - from)
                return upright ? CGRect(x: 0, y: low, width: thick, height: long) : CGRect(x: low, y: 0, width: long, height: thick)
            }
            let track = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 5)
            context.fill(track, with: .color(.primary.opacity(0.09)))
            context.clip(to: track)
            context.fill(Path(piece(middle - middle * dead, middle + middle * dead)), with: .color(.primary.opacity(0.12)))
            if let off = off, abs(off) > 0.005 { context.fill(Path(piece(middle, middle + middle * off)), with: .color(colour)) }
            context.fill(Path(piece(middle - 0.75, middle + 0.75)), with: .color(.primary.opacity(0.55)))
        }
    }
}

struct HeldTile: View {
    @ObservedObject var m: Model
    var body: some View {
        ControlCard(m: m, title: "Test", page: 4, note: m.connected ? "" : "No stick") {
            VStack(alignment: .leading, spacing: 4) {
                Text("Held now").font(.callout).foregroundStyle(.secondary)
                Text(!m.connected || m.held.isEmpty ? "Nothing" : m.held)
                    .font(.system(.title3, design: .rounded).weight(.semibold)).lineLimit(2).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text(!m.connected || m.moved.isEmpty ? "Nothing moved yet" : "Last moved: \(m.moved)")
                    .font(.callout).foregroundStyle(.secondary).lineLimit(2).help(m.moved)
                Text("Write on the screen, try alarms").font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
    }
}

private struct CalibrateTile: View {
    @ObservedObject var m: Model
    var body: some View {
        let status = str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? ""
        ControlCard(m: m, title: "Calibrate", page: 7, calibration: true) {
            VStack(alignment: .leading, spacing: 8) {
                Text(status.isEmpty || status.hasPrefix("Not calibrated") ? "Not calibrated yet." : status)
                    .font(.callout).foregroundStyle(.secondary).lineLimit(3)
                Spacer(minLength: 0)
                Button { m.openCalibration() } label: { Text("Calibrate stick...").frame(maxWidth: .infinity) }
                Text("Guided, half a minute").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
