// The Military skin's Home page, on Frost's plan: the stick across the top (with the clock, the brightness and
// Calibrate), the armament display in the middle, and a row of small live tiles: Buttons, Lights, Alarms, Axes, Test.
import AppKit
import SwiftUI

/// A panel of Home on the head-up display, as see-through as the slider says.
struct MilitaryCard: ViewModifier {
    @Environment(\.seeThrough) private var through
    func body(content: Content) -> some View {
        content.background(HUD.surface(through.cover))
    }
}

struct MilitaryHome: View {
    @ObservedObject var m: Model

    private let gap: CGFloat = 10

    var body: some View {
        GeometryReader { space in
            // Banner, armament and tiles share the height there is. The armament's height follows the window's width, as
            // the weapons' size does, so its stations keep their shape.
            let width = min(1500, space.size.width)
            let banner = max(136, min(210, (space.size.height * 0.25).rounded(.down)))
            let tiles = max(162, min(240, (space.size.height * 0.29).rounded(.down)))
            let room = space.size.height - banner - tiles - 2 * gap
            let weapons = max(216, min((width * 0.21).rounded(.down), room))
            let column = ((width - 4 * gap) / 5).rounded(.down)
            ScrollView {
                VStack(spacing: gap) {
                    MilitaryBanner(m: m).frame(height: banner)
                    ArmamentPanel(m: m).frame(height: weapons)
                    HStack(spacing: gap) {
                        ModeCountsTile(m: m).frame(width: column)
                        LampTile(m: m).frame(width: column)
                        AlarmLampsCard(m: m).frame(width: column)
                        SmallAxesTile(m: m).frame(width: column)
                        HeldTile(m: m).frame(width: column)
                    }
                    .frame(height: tiles)
                }
                .frame(width: 5 * column + 4 * gap)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
        }
    }
}

private struct MilitaryBanner: View {
    @ObservedObject var m: Model

    var body: some View {
        HStack(spacing: 10) {
            VStack(spacing: 4) {
                PowerButton(m: m, size: 46)
                SteadyText(m.pluginEnabled ? "Plugin on" : "Plugin off", widest: pluginSwitchWords)
                    .font(HUD.font(12)).textCase(.uppercase)
                StickStatus(m: m).font(.caption)
                if m.xplane.isEmpty || m.pluginState != 2 {
                    Text(m.xplane.isEmpty ? "X-Plane 12 not found" : m.pluginState == 1 ? "Out of date in X-Plane 12"
                         : "Not installed in X-Plane 12")
                        .font(.caption).foregroundStyle(HUD.amber).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .frame(width: 190)
            device(.throttle)
            VStack(spacing: 6) {
                StickScreen(lines: m.screen)
                // The mode the stick's dial is in; the dial is on the stick.
                ZStack(alignment: .topLeading) {
                    SqueezeContour(count: 3, selected: m.mode - 1, width: 62, height: 22, gap: 2, radius: 11,
                                   accent: .skinAccent, layout: "home")
                    HStack(spacing: 2) {
                        ForEach(1...3, id: \.self) { n in
                            Text("MODE \(n)").font(HUD.font(11, m.mode == n ? .bold : .regular))
                                .foregroundStyle(.white.opacity(m.mode == n ? 1 : 0.6))
                                .frame(width: 62, height: 22)
                        }
                    }
                }
                .accessibilityElement(children: .ignore).accessibilityLabel("Stick mode \(m.mode)")
            }
            .fixedSize()
            device(.stick)
            side.frame(width: 232)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(MilitaryCard())
    }

    /// The time at Greenwich (it opens Screen & clock), the screen's brightness, Calibrate, Demo and Program buttons.
    private var side: some View {
        let brightness = max(0, min(127, m.get("mfd_brightness")))
        return VStack(spacing: 6) {
            Button { m.open(3) } label: {
                TimelineView(.periodic(from: .now, by: 1)) { clock in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(gmt(clock.date, "HH:mm")).font(HUD.font(24, .bold)).foregroundStyle(HUD.green)
                        Text("GMT").font(HUD.font(11)).foregroundStyle(.secondary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Open Screen & clock")
            HStack(spacing: 8) {
                Image(systemName: "sun.max.fill").foregroundStyle(HUD.green).accessibilityHidden(true)
                ProgressView(value: Double(brightness), total: 127).frame(width: 110)
                Text("\(brightness * 100 / 127) %").font(HUD.font(11)).foregroundStyle(.secondary).fixedSize()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Screen brightness \(brightness * 100 / 127) percent")
            HStack(spacing: 8) {
                Button("Calibrate...") { m.openCalibration() }
                    .help(str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? "Calibrate the stick")
                DemoButton(m: m)
            }
            Button { m.open(6) } label: { Text("Program buttons").frame(width: 170) }
        }
        .controlSize(.small)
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

/// The stick's position and the other analog controls, small.
private struct SmallAxesTile: View {
    @ObservedObject var m: Model

    // Without a stick the last values it sent are not where anything is now.
    private func percent(_ usage: Int) -> Double? {
        m.connected ? m.axes.first { $0.usage == usage }.map { Double($0.percent) / 100 } : nil
    }

    var body: some View {
        ControlCard(m: m, title: "Axes", page: 7, note: m.connected ? "" : "No stick") {
            HStack(spacing: 8) {
                StickPad(x: percent(0x30), y: percent(0x31), colour: HUD.green)
                    .frame(width: 66, height: 66)
                VStack(spacing: 0) {
                    ForEach([("Twist", 0x35), ("Thr", 0x32), ("Rot 1", 0x33), ("Rot 2", 0x34), ("Slider", 0x36)], id: \.1) { axis in
                        bar(axis.0, percent(axis.1)).frame(maxHeight: .infinity)
                    }
                }
            }
        }
    }

    private func bar(_ name: String, _ value: Double?) -> some View {
        HStack(spacing: 5) {
            Text(name).font(.caption).lineLimit(1).frame(width: 38, alignment: .leading)
            GeometryReader { track in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.14))
                    Capsule().fill(HUD.green).frame(width: max(value == nil ? 0 : 5, track.size.width * (value ?? 0)))
                }
            }
            .frame(height: 5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(value.map { "\(Int($0 * 100)) percent" } ?? "no stick")
    }
}
