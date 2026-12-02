// Crystal's Home page: the controls and their states, on six quiet glass cards in three centred columns. Axes over
// Test; Buttons over Screen & clock; Lights over Alarms. Colour is kept for live values and states. The plugin
// switch and the stick's mode are on the bar below, so they are not repeated. A card's title opens its page.
import AppKit
import SwiftUI

struct CrystalHome: View {
    @ObservedObject var m: Model

    private let gap: CGFloat = 12

    var body: some View {
        GeometryReader { space in
            // Both rows share the height there is, within what reads well; a larger window gets wider margins.
            // Only with less height than the cards can be drawn in does the page scroll.
            let height = max(214, min(275, ((space.size.height - gap) / 2).rounded(.down)))
            ScrollView {
                HStack(alignment: .top, spacing: gap) {
                    column(height) { AxesCard(m: m) } below: { TryCard(m: m) }
                    column(height) { ButtonsCard(m: m) } below: { ScreenCard(m: m) }
                    column(height) { LampsCard(m: m) } below: { AlarmLampsCard(m: m) }
                }
                .frame(maxWidth: 980)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
        }
    }

    private func column<A: View, B: View>(_ height: CGFloat, @ViewBuilder _ above: () -> A, @ViewBuilder below: () -> B) -> some View {
        VStack(spacing: gap) {
            above().frame(height: height)
            below().frame(height: height)
        }
        .frame(maxWidth: .infinity)
    }
}

/// A rounded glass card headed by a badge and a title; the heading opens the page.
struct ControlCard<Content: View>: View {
    @ObservedObject var m: Model
    let title: String
    let page: Int
    var note = ""
    var calibration = false      // the card of the calibration, which has no page of its own
    @ViewBuilder let content: Content
    /// Frost's tiles have a badge of the page's colour on a solid card; Crystal's cards are quiet glass.
    private var frost: Bool { m.skin.seeThrough == "frost" }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Button { if calibration { m.openCalibration() } else { m.open(page) } } label: {
                    HStack(spacing: 7) {
                        let symbol = calibration ? "scope" : pageSymbol(page)
                        if HUD.on {
                            EmptyView()
                        } else if frost {
                            PageBadge(symbol: symbol, size: 22, colour: calibration ? .gray : pageTint(page))
                        } else {
                            Image(systemName: symbol)
                                .font(.system(size: 12, weight: .semibold))
                                .frame(width: 22, height: 22)
                                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.09)))
                                .accessibilityHidden(true)
                        }
                        Text(title).modifier(HUDHeading(usual: .system(.headline, design: .rounded))).lineLimit(1).fixedSize()
                        Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Open \(title)")
                .accessibilityLabel("Open \(title)")
                Spacer(minLength: 4)
                Text(note).font(.callout).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
            }
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .modifier(CardSurface(frost: frost))
    }
}

private struct CardSurface: ViewModifier {
    let frost: Bool
    func body(content: Content) -> some View {
        if frost { content.modifier(HomeCard(radius: 18)) } else { content.modifier(GlassSurface(radius: 18)) }
    }
}

/// A round light: lit, it has a halo of its colour; off, it is a dim bead.
struct Bead: View {
    let colour: Color?
    var size: CGFloat = 12
    var halo: CGFloat = 3
    var body: some View {
        Circle().fill(colour ?? Color.primary.opacity(0.18))
            .frame(width: size, height: size)
            .shadow(color: colour?.opacity(0.8) ?? .clear, radius: halo)
    }
}

/// A light's colours as the guide draws them (tools/make_light_icons.py): one disc, in halves or thirds when it has
/// more than one. `colours` are bits: 1 green, 2 amber, 4 red; none is a dim disc.
private struct ColourDisc: View {
    let colours: Int
    var size: CGFloat = 13
    var body: some View {
        let parts = (1...3).filter { colours & (1 << ($0 - 1)) != 0 }
        Canvas { context, box in
            let whole = CGRect(origin: .zero, size: box)
            if parts.count < 2 {
                context.fill(Path(ellipseIn: whole), with: .color(parts.first.map { swatch[$0] } ?? Color.primary.opacity(0.18)))
                return
            }
            let centre = CGPoint(x: box.width / 2, y: box.height / 2)
            let turn = 360 / Double(parts.count)
            let first: Double = parts.count == 2 ? 90 : -90   // two colours stand left and right
            for (i, colour) in parts.enumerated() {
                var slice = Path()
                slice.move(to: centre)
                slice.addArc(center: centre, radius: box.width / 2, startAngle: .degrees(first + Double(i) * turn),
                             endAngle: .degrees(first + Double(i + 1) * turn), clockwise: false)
                slice.closeSubpath()
                context.fill(slice, with: .color(swatch[colour]))
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Axes

private struct AxesCard: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }

    var body: some View {
        ControlCard(m: m, title: "Axes", page: 7, note: m.connected ? "" : "No stick") {
            VStack(spacing: 8) {
                StickPad(x: percent(0x30), y: percent(0x31))
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                VStack(spacing: 5) {
                    bar("Twist", 0x35)
                    bar("Throttle", 0x32)
                    bar("Rotary 1", 0x33)
                    bar("Rotary 2", 0x34)
                    bar("Slider", 0x36)
                }
            }
        }
    }

    private func bar(_ name: String, _ usage: Int) -> some View { AxisBar(name: name, value: percent(usage)) }
}

/// One analog control: its name, how far it is, and the figure.
struct AxisBar: View {
    let name: String
    let value: Double?      // 0...1; nil without a stick
    var body: some View {
        HStack(spacing: 8) {
            Text(name).font(.caption).lineLimit(1).frame(width: 58, alignment: .leading)
            GeometryReader { track in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.12))
                    Capsule().fill(Color.blue).frame(width: max(value == nil ? 0 : 6, track.size.width * (value ?? 0)))
                }
            }
            .frame(height: 6)
            Text(value.map { "\(Int($0 * 100))" } ?? "–").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                .frame(width: 24, alignment: .trailing)
        }
        .frame(height: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(value.map { "\(Int($0 * 100)) percent" } ?? "no stick")
    }
}

/// Where the stick is: left to right, and forward at the top.
struct StickPad: View {
    let x: Double?
    let y: Double?
    var colour = Color.blue
    var body: some View {
        GeometryReader { pad in
            let side = min(pad.size.width, pad.size.height), dot: CGFloat = 14
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.primary.opacity(0.08))
                Rectangle().fill(Color.primary.opacity(0.16)).frame(width: 1, height: max(0, side - 10)).offset(x: side / 2, y: 5)
                Rectangle().fill(Color.primary.opacity(0.16)).frame(width: max(0, side - 10), height: 1).offset(x: 5, y: side / 2)
                if let x = x, let y = y {
                    Bead(colour: colour, size: dot, halo: 4).offset(x: x * (side - dot), y: y * (side - dot))
                }
            }
            .frame(width: side, height: side)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stick position")
        .accessibilityValue(x.flatMap { x in y.map { "\(Int(x * 100)) percent across, \(Int($0 * 100)) percent down" } } ?? "no stick")
    }
}

// MARK: - Buttons

private struct ButtonsCard: View {
    @ObservedObject var m: Model
    var body: some View {
        ControlCard(m: m, title: "Buttons", page: 6, note: "programmed") {
            VStack(spacing: 3) {
                row("", ["Standard", "Pinkie"], heading: true)
                    .frame(height: 18)
                    .accessibilityHidden(true)
                ForEach(1...3, id: \.self) { mode in
                    let counts = [0, 1].map { Int(x52_button_count(Int32(mode), Int32($0))) }
                    let here = mode == m.mode
                    row("M\(mode)", counts.map { $0 < 0 ? "–" : "\($0)" }, heading: false)
                        .frame(maxHeight: .infinity)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.blue.opacity(here ? 0.16 : 0)))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Mode \(mode)\(here ? ", the stick's mode" : ""): \(spoken(counts[0])) standard, \(spoken(counts[1])) with the pinkie")
                }
            }
        }
    }

    private func spoken(_ n: Int) -> String { n < 0 ? "no pinkie shift" : "\(n)" }

    private func row(_ name: String, _ values: [String], heading: Bool) -> some View {
        HStack(spacing: 6) {
            Text(name).font(.callout.weight(.semibold)).frame(width: 34, alignment: .leading)
            ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                Text(value)
                    .font(heading ? .caption : .system(.title2, design: .rounded).weight(.semibold))
                    .foregroundStyle(heading ? Color.secondary : Color.primary)
                    .monospacedDigit().lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.horizontal, 9)
    }
}

// MARK: - Test

private struct TryCard: View {
    @ObservedObject var m: Model
    var body: some View {
        let blocked = m.pluginActive || !m.connected
        ControlCard(m: m, title: "Test", page: 4,
                    note: m.pluginActive ? "X-Plane drives" : m.connected ? "" : "No stick") {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    TextField("Line \(i + 1)", text: Binding(get: { m.testLines[i] }, set: { m.testLines[i] = String($0.prefix(16)) }))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(.callout, design: .monospaced))
                        .accessibilityLabel("Screen line \(i + 1)")
                }
                HStack(spacing: 7) {
                    Button("Show on stick") { x52_text(m.testLines[0], m.testLines[1], m.testLines[2]); m.tick() }
                    Button("Back to normal") { x52_clear_text(); m.tick() }
                }
                .controlSize(.small)
                .disabled(blocked)
                Spacer(minLength: 0)
                Text(!m.connected || m.moved.isEmpty ? "Nothing moved yet" : "Last moved: \(m.moved)")
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                    .help(m.moved)
            }
        }
    }
}

// MARK: - Screen & clock

private struct ScreenCard: View {
    @ObservedObject var m: Model
    var body: some View {
        let brightness = max(0, min(127, m.get("mfd_brightness")))
        ControlCard(m: m, title: "Screen & clock", page: 3, note: "\(brightness * 100 / 127) %") {
            VStack(spacing: 4) {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(0..<3, id: \.self) { i in
                        // Padded to the screen's 16 characters, so the glass keeps its width whatever it says.
                        Text((i < m.screen.count ? m.screen[i] : "").padding(toLength: 16, withPad: " ", startingAt: 0))
                            .lineLimit(1)
                    }
                }
                .font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundStyle(Color(red: 0.74, green: 0.95, blue: 0.48))
                .padding(.horizontal, 13).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(red: 0.1, green: 0.15, blue: 0.07)))
                .fixedSize()
                .accessibilityElement(children: .combine)
                .accessibilityLabel("On the stick's screen: " + m.screen.joined(separator: ", "))
                Spacer(minLength: 0)
                TimelineView(.periodic(from: .now, by: 1)) { clock in
                    VStack(spacing: 0) {
                        Text(time(clock.date, "HH:mm")).font(.system(size: 28, weight: .semibold, design: .rounded)).monospacedDigit()
                        Text("GMT · " + time(clock.date, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][max(0, min(2, m.get("date_format")))]))
                            .font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func time(_ date: Date, _ format: String) -> String { gmt(date, format) }
}

/// The time or date at Greenwich, as the stick's clock shows it.
func gmt(_ date: Date, _ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = format
        return f.string(from: date)
}

// MARK: - Lights

/// One lamp of the card: its light's number (see x52_led_title) and the short name under it.
struct LampSpot {
    let led: Int
    let name: String
}

let lampGroups: [(title: String, spots: [LampSpot])] = [
    ("Stick", [LampSpot(led: 0, name: "Fire"), LampSpot(led: 1, name: "A"), LampSpot(led: 2, name: "B"), LampSpot(led: 8, name: "POV")]),
    ("Base toggles", [LampSpot(led: 5, name: "T1/T2"), LampSpot(led: 6, name: "T3/T4"), LampSpot(led: 7, name: "T5/T6")]),
    ("Throttle", [LampSpot(led: 3, name: "D"), LampSpot(led: 4, name: "E"), LampSpot(led: 9, name: "Clutch"), LampSpot(led: 10, name: "Lever")]),
]

func lightsTitle(_ m: Model) -> String { "Lights / M\(max(1, min(3, m.mode)))\(m.shift ? " + Pinkie" : "")" }
func pressedNote(_ pressed: Int) -> String {
    pressed > 0 ? "\(toggleName(pressed) ?? str(x52_button_name(Int32(pressed)))) pressed" : "Press a button"
}

/// Buttons 9 to 14 are the base toggles' two ways each: T1 to T6.
func toggleName(_ button: Int) -> String? { (9...14).contains(button) ? "T\(button - 8)" : nil }

/// The stick's lights in its mode (and the pinkie, while held), in rows by where they are. Each is a disc of the
/// colours it has in that mode. Pushing its button turns it on in the colour it has right now, and rings it; for a
/// toggle, the way it was pushed flashes under it.
struct LampsCard: View {
    @ObservedObject var m: Model

    var body: some View {
        let pressed = m.connected ? m.pressed : 0
        ControlCard(m: m, title: lightsTitle(m), page: 0, note: pressedNote(pressed)) {
            VStack(spacing: 0) {
                ForEach(lampGroups, id: \.title) { group in
                    VStack(alignment: .leading, spacing: 3) {
                        Divider()
                        Text(group.title).font(.caption).foregroundStyle(.secondary)
                        // Four equal places in every row, so the lamps stand in columns.
                        HStack(spacing: 3) {
                            ForEach(0..<4, id: \.self) { place in
                                if place < group.spots.count { LampView(m: m, spot: group.spots[place], pressed: pressed) }
                                else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
            }
        }
    }

}

/// One light with its name, as described at LampsCard.
struct LampView: View {
    @ObservedObject var m: Model
    let spot: LampSpot
    let pressed: Int
    var body: some View {
        let led = Int32(spot.led)
        let mode = Int32(max(1, min(3, m.mode)))
        let colours = Int(x52_led_colours(mode, led, m.shift ? 1 : 0))
        let here = pressed > 0 && Int(x52_button_led(Int32(pressed))) == spot.led
        let now = max(0, min(3, spot.led < m.ledsNow.count ? m.ledsNow[spot.led] : Int(x52_get_led(mode, led, m.shift ? 1 : 0))))
        let names = (1...3).filter { colours & (1 << ($0 - 1)) != 0 }.map { x52_led_single(led) != 0 ? "on" : colorNames[$0] }
        let state = here ? (x52_led_single(led) != 0 && now > 0 ? "on" : colorNames[now])
                         : (names.isEmpty ? colorNames[0] : names.joined(separator: " or "))
        let way = here ? toggleName(pressed) : nil
        return VStack(spacing: 3) {
            Group {
                if here { Bead(colour: now == 0 ? nil : swatch[now], size: 13, halo: 7) }
                else { ColourDisc(colours: colours) }
            }
            .frame(height: 14)
            if let way = way {
                FlashingName(way: way, usual: spot.name, since: m.pressedAt).id(m.pressedAt)
            } else {
                Text(spot.name).font(.caption).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(here ? 0.1 : 0)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(here ? 0.85 : 0), lineWidth: 1.5))
        .help("\(str(x52_led_title(led))): \(state)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(spot.name): \(state)\(here ? ", \(way ?? "") pressed" : "")")
    }
}

/// The toggle's way ("T4") flashing for a moment after the push, then the pair's name again. With Reduce Motion it
/// stands still for that moment.
private struct FlashingName: View {
    let way: String
    let usual: String
    let since: Date
    private let lasts = 2.4
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.periodic(from: since, by: 0.3)) { beat in
            let gone = beat.date.timeIntervalSince(since)
            let fresh = gone < lasts
            Text(fresh ? way : usual)
                .font(.caption.weight(fresh ? .bold : .regular))
                .foregroundStyle(fresh ? Color.blue : Color.primary)
                .opacity(fresh && !still && Int(max(0, gone) / 0.3) % 2 == 1 ? 0.15 : 1)
                .lineLimit(1)
        }
    }
}

// MARK: - Alarms

/// A lamp per alarm: one that is on pulses in its colour. A click tries the alarm on the stick.
struct AlarmLampsCard: View {
    @ObservedObject var m: Model
    private let line: CGFloat = 20

    private func active(_ i: Int) -> Bool { i < m.alarmStates.count && m.alarmStates[i] == 1 }

    var body: some View {
        let count = Int(x52_alarm_count())
        let on = (0..<count).filter { active($0) }
        let unknown = count > 0 && !m.alarmStates.contains { $0 >= 0 }
        ControlCard(m: m, title: "Alarms", page: 2,
                    note: !on.isEmpty ? "\(on.count) active" : unknown ? "Waiting for X-Plane" : "") {
            if count == 0 {
                Text("No alarms yet").font(.callout).foregroundStyle(.secondary)
            } else {
                GeometryReader { space in
                    let fit = max(1, Int(space.size.height / line))
                    // When they do not all fit, the active ones come first, so none is on out of sight.
                    let all = count <= fit ? Array(0..<count) : on + (0..<count).filter { !active($0) }
                    let shown = Array(all.prefix(count <= fit ? count : fit - 1))
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(shown, id: \.self) { AlarmLamp(m: m, index: $0).frame(height: line) }
                        if shown.count < count {
                            Button("\(count - shown.count) more") { m.open(2) }
                                .buttonStyle(.plain).font(.callout).foregroundStyle(.secondary)
                                .padding(.horizontal, 5).frame(height: line)
                        }
                    }
                }
            }
        }
    }
}

/// One alarm's lamp and name. A click tries it on the stick, or opens Alarms when it cannot be tried.
struct AlarmLamp: View {
    @ObservedObject var m: Model
    let index: Int

    var body: some View {
        let i = index
        let on = i < m.alarmStates.count && m.alarmStates[i] == 1
        let colour = swatch[max(1, min(3, Int(x52_alarm_color(Int32(i)))))]
        let name = str(x52_alarm_name(Int32(i)))
        let canTry = !m.pluginActive && m.connected
        return Button {
            if canTry { x52_alarm_try(Int32(i)); m.tick() } else { m.open(2) }
        } label: {
            HStack(spacing: 8) {
                PulsingLamp(on: on, colour: colour)
                Text(name).font(.callout.weight(on ? .semibold : .regular)).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 5)
            .frame(maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(colour.opacity(on ? 0.18 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(canTry ? "Try \(name) on the stick" : "Open Alarms")
        .accessibilityLabel(name)
        .accessibilityValue(on ? "Active" : "Not active")
    }
}

/// Dim when off; when on it pulses, or glows steadily with Reduce Motion.
struct PulsingLamp: View {
    let on: Bool
    let colour: Color
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        if on && !still {
            TimelineView(.periodic(from: .now, by: 0.5)) { beat in
                lamp(bright: Int(beat.date.timeIntervalSinceReferenceDate * 2) % 2 == 0)
            }
        } else {
            lamp(bright: on)
        }
    }
    private func lamp(bright: Bool) -> some View {
        Bead(colour: on ? colour.opacity(bright ? 1 : 0.35) : nil, size: 11, halo: bright ? 6 : 0)
            .animation(calmly(.easeInOut(duration: 0.45)), value: bright)
    }
}
