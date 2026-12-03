// Navigator's Home page: grouped rows, as in a Mac's settings (Buttons in each mode, the mode's lights, the alarms;
// Screen & clock, Axes, Test and Calibrate), beside a live column at the window's edge, where the Buttons page has
// its editor: the stick's screen and mode, the stick, the other analog controls and Program buttons. The sidebar
// has the profile, the plugin's switch and the stick's status, so they are not repeated here.
import AppKit
import SwiftUI

struct NavigatorHome: View {
    @ObservedObject var m: Model

    var body: some View {
        HStack(spacing: 0) {
            GeometryReader { space in
                let width = min(780, space.size.width - 14)
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        heading("Programming")
                        group {
                            ModesRow(m: m)
                            Divider()
                            // Eleven lamps in one line where they have room, in two lines otherwise.
                            LightsRow(m: m, lines: width >= 600 ? 1 : 2)
                            Divider()
                            AlarmsRow(m: m)
                        }
                        heading("Stick and screen").padding(.top, 10)
                        group {
                            GmtRow(m: m)
                            Divider()
                            AxesRow(m: m)
                            Divider()
                            TestRow(m: m)
                            Divider()
                            CalibrateRow(m: m)
                        }
                    }
                    .frame(width: max(0, width))
                    .padding(.trailing, 14).padding(.bottom, 14)
                    .frame(maxWidth: .infinity)
                }
            }
            Divider()
            LiveColumn(m: m).frame(width: 252)
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.callout.weight(.semibold)).foregroundStyle(.secondary).padding(.leading, 4)
            .accessibilityAddTraits(.isHeader)
    }

    private func group<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }.modifier(HomeCard(radius: 12))
    }
}

/// A row's badge, name and note.
private struct RowName: View {
    let page: Int?              // nil: the calibration, which has no page of its own
    let title: String
    var note = ""
    var body: some View {
        HStack(spacing: 9) {
            PageBadge(symbol: page.map(pageSymbol) ?? "scope", size: 24, colour: page.map(pageTint) ?? .gray)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                if !note.isEmpty { Text(note).font(.caption).foregroundStyle(.secondary).lineLimit(2) }
            }
        }
        .frame(width: 138, alignment: .leading)
    }
}

private struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary).accessibilityHidden(true)
    }
}

/// A row with controls of its own: its name and its arrow open the page.
private struct ControlsRow<Content: View>: View {
    @ObservedObject var m: Model
    let page: Int
    let title: String
    var note = ""
    @ViewBuilder let content: Content
    var body: some View {
        HStack(spacing: 10) {
            Button { m.open(page) } label: { RowName(page: page, title: title, note: note).contentShape(Rectangle()) }
                .buttonStyle(.plain).help("Open \(pageTitle(page))").accessibilityLabel("Open \(title)")
            content.frame(maxWidth: .infinity, alignment: .leading)
            Button { m.open(page) } label: { Chevron().frame(width: 14, height: 30).contentShape(Rectangle()) }
                .buttonStyle(.plain).accessibilityHidden(true)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(minHeight: 56)
    }
}

/// A row that only tells: all of it opens the page.
private struct PageRow<Content: View>: View {
    let page: Int?
    let title: String
    let open: () -> Void
    @ViewBuilder let content: Content
    var body: some View {
        Button(action: open) {
            HStack(spacing: 10) {
                RowName(page: page, title: title)
                content.frame(maxWidth: .infinity, alignment: .leading)
                Chevron().frame(width: 14)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(page.map { "Open \(pageTitle($0))" } ?? "Calibrate the stick")
    }
}

// MARK: - Rows

private struct ModesRow: View {
    @ObservedObject var m: Model
    var body: some View {
        PageRow(page: 6, title: "Buttons", open: { m.open(6) }) {
            HStack(spacing: 8) {
                ForEach(1...3, id: \.self) { mode in
                    let count = max(0, Int(x52_button_count(Int32(mode), 0)))
                    let pinkie = Int(x52_button_count(Int32(mode), 1))
                    let here = mode == m.mode
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text("M\(mode)").font(.callout.weight(here ? .bold : .regular))
                            Text("\(count)").font(.system(.title3, design: .rounded).weight(.semibold)).monospacedDigit()
                        }
                        Text(pinkie < 0 ? "no pinkie shift" : "\(pinkie) with pinkie").font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .frame(maxWidth: 150, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.skinAccent.opacity(here ? 0.16 : 0)))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Mode \(mode)\(here ? ", the stick's mode" : ""): \(count) programmed\(pinkie < 0 ? "" : ", \(pinkie) with the pinkie")")
                }
                Spacer(minLength: 0)
            }
        }
    }
}

private struct LightsRow: View {
    @ObservedObject var m: Model
    let lines: Int
    var body: some View {
        let pressed = m.connected ? m.pressed : 0
        let spots = lampGroups.flatMap { $0.spots }
        let across = (spots.count + lines - 1) / lines
        ControlsRow(m: m, page: 0, title: lightsTitle(m), note: pressedNote(pressed)) {
            VStack(spacing: 2) {
                ForEach(0..<lines, id: \.self) { line in
                    HStack(spacing: 2) {
                        ForEach(0..<across, id: \.self) { place in
                            if line * across + place < spots.count { LampView(m: m, spot: spots[line * across + place], pressed: pressed) }
                            else { Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                        }
                    }
                }
            }
        }
    }
}

private struct AlarmsRow: View {
    @ObservedObject var m: Model
    var body: some View {
        let count = Int(x52_alarm_count())
        let on = (0..<count).filter { $0 < m.alarmStates.count && m.alarmStates[$0] == 1 }.count
        let unknown = count > 0 && !m.alarmStates.contains { $0 >= 0 }
        ControlsRow(m: m, page: 2, title: "Alarms", note: on > 0 ? "\(on) active" : unknown ? "Waiting for X-Plane" : "") {
            if count == 0 {
                Text("No alarms yet").font(.callout).foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 4, alignment: .leading)], alignment: .leading, spacing: 2) {
                    ForEach(0..<count, id: \.self) { AlarmLamp(m: m, index: $0).frame(height: 22) }
                }
            }
        }
    }
}

private struct GmtRow: View {
    @ObservedObject var m: Model
    var body: some View {
        let brightness = max(0, min(127, m.get("mfd_brightness"))) * 100 / 127
        PageRow(page: 3, title: "Screen & clock", open: { m.open(3) }) {
            TimelineView(.periodic(from: .now, by: 1)) { clock in
                HStack(spacing: 8) {
                    Text(gmt(clock.date, "HH:mm")).font(.system(.title3, design: .rounded).weight(.semibold)).monospacedDigit()
                    Text("GMT · " + gmt(clock.date, ["dd-MM-yy", "MM-dd-yy", "yy-MM-dd"][max(0, min(2, m.get("date_format")))])
                         + " · brightness \(brightness) %")
                        .font(.callout).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
        }
    }
}

/// How the stick's two directions are set; where they are now is in the live column.
private struct AxesRow: View {
    @ObservedObject var m: Model
    private func set(_ name: String, _ axis: String) -> String {
        "\(name): dead zone \(m.get("axis_\(axis)_deadzone")) %, expo \(m.get("axis_\(axis)_expo")) %"
    }
    var body: some View {
        PageRow(page: 7, title: "Axes", open: { m.open(7) }) {
            Text(set("Left / right", "roll") + "\n" + set("Fwd / back", "pitch"))
                .font(.callout).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.leading).minimumScaleFactor(0.8)
        }
    }
}

private struct TestRow: View {
    @ObservedObject var m: Model
    var body: some View {
        PageRow(page: 4, title: "Test", open: { m.open(4) }) {
            VStack(alignment: .leading, spacing: 1) {
                Text(!m.connected ? "No stick" : "Held: \(m.held.isEmpty ? "nothing" : m.held)").font(.callout.weight(.semibold))
                Text(!m.connected || m.moved.isEmpty ? "Nothing moved yet" : "Last moved: \(m.moved)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1).truncationMode(.middle)
        }
    }
}

private struct CalibrateRow: View {
    @ObservedObject var m: Model
    var body: some View {
        let status = str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? ""
        PageRow(page: nil, title: "Calibrate", open: { m.openCalibration() }) {
            Text(status.isEmpty || status.hasPrefix("Not calibrated") ? "Not calibrated yet. Guided, half a minute." : status)
                .font(.callout).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.leading)
        }
    }
}

// MARK: - Live column

private struct LiveColumn: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }
    private func said(_ value: Double?, _ low: String, _ high: String) -> String {
        guard let v = value else { return "–" }
        let far = Int((abs(v * 2 - 1) * 100).rounded())
        return far == 0 ? "Centre" : "\(v < 0.5 ? low : high) \(far) %"
    }

    var body: some View {
        let x = percent(0x30), y = percent(0x31)
        ScrollView {
            VStack(spacing: 10) {
                StickScreen(lines: m.screen)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("On the stick's screen: " + m.screen.joined(separator: ", "))
                // The mode the stick's dial is in; the dial is on the stick.
                HStack(spacing: 3) {
                    ForEach(1...3, id: \.self) { n in
                        Text("Mode \(n)").font(.caption.weight(m.mode == n ? .semibold : .regular))
                            .foregroundStyle(m.mode == n ? Color.white : Color.secondary)
                            .frame(maxWidth: .infinity, minHeight: 22)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(m.mode == n ? Color.skinSelection : Color.primary.opacity(0.08)))
                    }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Stick mode \(m.mode)")
                StickPad(x: x, y: y).frame(height: 150)
                HStack {
                    Text(said(x, "Left", "Right"))
                    Spacer(minLength: 4)
                    Text(said(y, "Fwd", "Back"))
                }
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                .frame(width: 150)
                .accessibilityHidden(true)
                VStack(spacing: 5) {
                    ForEach([("Twist", 0x35), ("Throttle", 0x32), ("Rotary 1", 0x33), ("Rotary 2", 0x34), ("Slider", 0x36)], id: \.1) { axis in
                        AxisBar(name: axis.0, value: percent(axis.1))
                    }
                }
                if !m.connected { Text("No stick").font(.caption).foregroundStyle(.secondary) }
                Button { m.open(6) } label: { Text("Program buttons").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 14).padding(.bottom, 14)
        }
    }
}
