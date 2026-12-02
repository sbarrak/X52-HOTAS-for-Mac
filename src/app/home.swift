// Home Base, after mockup "Claude MU 03": it opens on a board (the stick and throttle around the stick's screen, a
// status card, then a tile for every page with a small picture of what is in it), and a page opens full window on
// one card. One colour throughout, so the eye is not pulled around.
import AppKit
import SwiftUI

/// The rounded surface a page and a tile sit on.
private struct HomeCard: ViewModifier {
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.skinCard))
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.primary.opacity(0.07)))
            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

/// A page's symbol on a square of the skin's colour.
private struct PageBadge: View {
    let symbol: String
    var size: CGFloat = 24
    var colour = Color.skinAccent
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).fill(colour))
            .accessibilityHidden(true)
    }
}

/// The plugin's switch on the board: one large round button, green when the plugin is on and red when it is off.
private struct PowerButton: View {
    @ObservedObject var m: Model
    var body: some View {
        let colour: Color = m.pluginEnabled ? .green : .red
        Button {
            x52_set_plugin_enabled(m.pluginEnabled ? 0 : 1)
            m.tick()
        } label: {
            Image(systemName: "power")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(Circle().fill(colour))
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                .padding(4)
                .overlay(Circle().strokeBorder(colour.opacity(0.35), lineWidth: 3))
                .shadow(color: colour.opacity(0.45), radius: m.pluginEnabled ? 9 : 3, y: 2)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(pluginSwitchHelp)
        .accessibilityLabel("X-Plane plugin")
        .accessibilityValue(m.pluginEnabled ? "On" : "Off")
    }
}

struct HomeWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        ZStack {
            if m.overview {
                HomeBoard(m: m).modifier(SlideIn(fromRight: false, moving: m.slides))
            } else {
                HomePage(m: m)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .background(
            ZStack {
                Color.skinGround
                RadialGradient(colors: [Color.skinAccent.opacity(0.18), .clear], center: .topLeading, startRadius: 0, endRadius: 760)
                RadialGradient(colors: [Color.skinAccent.opacity(0.07), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 600)
            }
            .accessibilityHidden(true))
    }
}

/// A page, full window, with the way back and everything the board's top line offers.
private struct HomePage: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button { m.showOverview() } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left").font(.system(size: 15, weight: .bold))
                        Text("Home").font(.system(.headline, design: .rounded))
                    }
                    .foregroundStyle(Color.black.opacity(0.85))
                    .padding(.leading, 12).padding(.trailing, 15).frame(height: 42)
                    .background(Capsule().fill(Color.homeButton))
                    .shadow(color: Color.homeButton.opacity(0.45), radius: 5, y: 2)
                    .contentShape(Capsule())
                }
                    .buttonStyle(.plain).fixedSize()
                    .keyboardShortcut("[", modifiers: .command)
                    .help("Back to Home (Command-[ or Escape)")
                    .accessibilityLabel("Home")
                PageBadge(symbol: pageSymbol(m.tab), size: 42)
                VStack(alignment: .leading, spacing: 1) {
                    Text(pageTitle(m.tab)).font(.system(size: 24, weight: .bold, design: .rounded)).lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                    Text(pageSubtitle(m.tab)).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                ProfileControls(m: m, minWidth: 170, maxWidth: 220)
                SearchBar(m: m).frame(width: 200)
            }
            .zIndex(1)
            HStack(spacing: 10) {
                StickStatus(m: m).font(.callout)
                Spacer(minLength: 8)
                UndoDeleteButton(m: m)
                DemoButton(m: m)
                UndoRedoButtons(m: m)
                ViewSwitch(m: m)
            }
            StatusStrip(m: m, pluginNote: true)
            SlidingPage(m: m)
                .environment(\.glass, true)
                .environment(\.flatPanels, true)
                .modifier(HomeCard())
            XPlaneFooter(m: m, compact: true)
        }
        .padding(.horizontal, 24).padding(.vertical, 14)
        .background(PageKeys(m: m))
    }
}

/// Command-1 to 9 and 0 where no button of every page is on show (a page of Home Base, Hangar's groups).
struct PageKeys: View {
    @ObservedObject var m: Model
    var body: some View {
        ZStack {
            ForEach(Array(visibleTabs(m.advanced).enumerated()), id: \.element.0) { n, entry in
                Button(entry.1) { m.open(entry.0) }.pageShortcut(n).focusable(false)
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}

private struct HomeBoard: View {
    @ObservedObject var m: Model
    @FocusState private var tile: Int?
    private let columns = 5

    /// The pages but Skins (it has its button above), then the calibration.
    private var items: [Int?] { visibleTabs(m.advanced).map { $0.0 }.filter { $0 != 9 }.map { Optional($0) } + [nil] }

    var body: some View {
        GeometryReader { window in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    StatusStrip(m: m, pluginNote: true)
                    HStack(alignment: .top, spacing: 14) {
                        hero
                        status.frame(width: 290)
                    }
                    .frame(height: 250)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: columns), spacing: 14) {
                        ForEach(Array(items.enumerated()), id: \.offset) { i, page in tileView(i, page) }
                    }
                    XPlaneFooter(m: m, compact: true)
                }
                .padding(.horizontal, 28).padding(.vertical, 16)
                .frame(maxWidth: 1180)
                // In the middle of the window, across and down.
                .frame(maxWidth: .infinity, minHeight: window.size.height, alignment: .center)
            }
        }
    }

    private var header: some View {
        let skins = visibleTabs(m.advanced).firstIndex { $0.0 == 9 } ?? 10
        return HStack(spacing: 12) {
            Text("X52 Pro").font(.system(size: 30, weight: .bold, design: .rounded)).fixedSize()
                .accessibilityAddTraits(.isHeader)
            ProfileControls(m: m, minWidth: 180, maxWidth: 240)
            Spacer(minLength: 8)
            SearchBar(m: m).frame(minWidth: 180, maxWidth: 300)
            UndoDeleteButton(m: m)
            UndoRedoButtons(m: m)
            ViewSwitch(m: m)
            Button { m.open(9) } label: { Label("Skins", systemImage: pageSymbol(9)) }
                .pageShortcut(skins).fixedSize().help(pageHelp("Skins", skins))
        }
        .zIndex(1)
    }

    private var hero: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return HStack(spacing: 8) {
            device(.throttle)
            VStack(spacing: 10) {
                Text("YOUR X52 PRO").font(.caption.weight(.semibold)).tracking(1.4).foregroundStyle(.white.opacity(0.55))
                StickScreen(lines: m.screen)
                // The mode the stick's dial is in; the dial is on the stick.
                // The words are plain text; only the contour behind them, with glass inside, marks the mode and travels.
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
                Button { m.open(6) } label: { Text("Program buttons").frame(width: 180) }
                    .buttonStyle(.borderedProminent).controlSize(.large)
            }
            .fixedSize(horizontal: true, vertical: false)
            device(.stick)
        }
        .padding(.horizontal, 12).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(RadialGradient(colors: [Color.skinAccent.opacity(0.38), .clear], center: .bottomLeading,
                                              startRadius: 10, endRadius: 340)))
        .background(shape.fill(LinearGradient(colors: [Color(red: 0.14, green: 0.16, blue: 0.22), Color(red: 0.045, green: 0.055, blue: 0.085)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(shape.strokeBorder(.white.opacity(0.1)))
        .environment(\.colorScheme, .dark)
    }

    private func device(_ side: DeviceSide) -> some View {
        DevicePhoto(m: m, side: side)
            .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { m.open(6) }
            .help("Program the buttons")
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 12) {
            Spacer(minLength: 0)
            HStack(spacing: 14) {
                PowerButton(m: m)
                VStack(alignment: .leading, spacing: 1) {
                    SteadyText(m.pluginEnabled ? "Plugin on" : "Plugin off", widest: pluginSwitchWords).font(.system(.title3, design: .rounded).weight(.bold))
                    Text(m.xplane.isEmpty ? "X-Plane 12 not found" : m.pluginState == 2 ? "Installed in X-Plane 12"
                         : m.pluginState == 1 ? "Out of date in X-Plane 12" : "Not installed in X-Plane 12")
                        .font(.callout).foregroundStyle(!m.xplane.isEmpty && m.pluginState == 2 ? Color.secondary : Color.orange)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
            }
            Divider()
            StickStatus(m: m).font(.callout)
            Divider()
            HStack { Text("On the stick").foregroundStyle(.secondary); Spacer(); DemoButton(m: m) }.font(.callout)
            HStack {
                Text("Buttons programmed").foregroundStyle(.secondary)
                Spacer()
                Text("\(programmed) in Mode \(mode)")
            }
            .font(.callout)
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxHeight: .infinity)
        .modifier(HomeCard(radius: 24))
    }

    private var mode: Int { max(1, min(3, m.mode)) }
    private var programmed: Int { (1...51).filter { !str(x52_bind_summary(Int32($0), Int32(mode))).isEmpty }.count }

    private func tileView(_ i: Int, _ page: Int?) -> some View {
        let position = page.flatMap { p in visibleTabs(m.advanced).firstIndex { $0.0 == p } }
        let title = page.map(pageTitle) ?? "Calibrate stick"
        let open = { if let p = page { m.open(p) } else { m.openCalibration() } }
        let move = { (d: Int) in if items.indices.contains(i + d) { tile = i + d } }
        return Button(action: open) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    PageBadge(symbol: page.map(pageSymbol) ?? "scope")
                    Text(title).font(.system(.headline, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 2)
                    if let n = position, n < 9 { Text("⌘\(n + 1)").font(.caption).foregroundStyle(.tertiary) }
                }
                preview(page).frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 124, maxHeight: 124, alignment: .topLeading)
            .modifier(HomeCard(radius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(tile == i ? Color.skinAccent : Color.clear, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain).insideStop()   // the tile is the one Tab stop, not also its button
        .modifier(TileShortcut(position: position, title: title))
        .arrowKeys(left: { move(-1) }, right: { move(1) }, up: { move(-columns) }, down: { move(columns) }, activate: open)
        .focused($tile, equals: i)
        .accessibilityLabel(title)
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.callout).foregroundStyle(.secondary).lineLimit(2)
    }
    private func strong(_ text: String) -> some View {
        Text(text).font(.callout.weight(.semibold)).lineLimit(1).truncationMode(.tail)
    }

    /// A small picture of the page, from the profile in use and the stick.
    @ViewBuilder private func preview(_ page: Int?) -> some View {
        switch page {
        case 6?:
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(programmed)").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Color.skinAccent)
                    caption("of 51 · Mode \(mode)")
                }
                ProgressView(value: Double(programmed), total: 51)
            }
        case 0?:
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 4) {
                    ForEach(0..<Int(x52_led_count()), id: \.self) { led in
                        Circle().fill([Color.gray.opacity(0.35), .green, .orange, .red][max(0, min(3, m.led(mode, led)))])
                            .frame(width: 9, height: 9)
                    }
                }
                caption("\(Int(x52_led_count())) lights, Mode \(mode)")
            }
        case 1?:
            let n = Int(x52_rule_count())
            VStack(alignment: .leading, spacing: 4) {
                strong(plural(n, "rule"))
                if n > 0 { caption("\(str(x52_led_title(x52_rule_led(0)))): \(triggerSummary(0, 0))").truncationMode(.middle) }
            }
        case 2?:
            let n = Int(x52_alarm_count())
            VStack(alignment: .leading, spacing: 4) {
                if n == 0 { caption("No alarms yet") }
                ForEach(0..<min(n, 3), id: \.self) { i in
                    HStack(spacing: 6) {
                        Circle().fill([Color.gray, .green, .orange, .red][Int(max(0, min(3, x52_alarm_color(Int32(i)))))])
                            .frame(width: 8, height: 8)
                        strong(str(x52_alarm_name(Int32(i))))
                    }
                }
            }
        case 3?:
            VStack(alignment: .leading, spacing: 1) {
                ForEach(0..<3, id: \.self) { i in
                    Text(i < m.screen.count && !m.screen[i].isEmpty ? m.screen[i] : " ").lineLimit(1)
                }
            }
            .font(.system(.caption, design: .monospaced)).foregroundStyle(Color(red: 0.4, green: 0.95, blue: 0.5))
            .padding(6).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.85)))
        case 8?:
            VStack(alignment: .leading, spacing: 4) {
                strong(plural(Int(x52_page_count()), "page") + " of your own")
                caption("\(wheelEntryRows().filter { !$0.hidden }.count) on the left wheel")
            }
        case 5?:
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill").foregroundStyle(Color.skinAccent).accessibilityHidden(true)
                    ProgressView(value: Double(max(0, min(127, m.get("mfd_brightness")))), total: 127)
                    Text("\(m.get("mfd_brightness") * 100 / 127) %").monospacedDigit().foregroundStyle(.secondary).fixedSize()
                }
                .font(.callout)
                caption(str(x52_trg_ref(2, 0, 0)).isEmpty ? "Screen always on" : "Screen follows a dataref")
            }
        case 7?:
            let dead = m.get("axis_roll_deadzone"), expo = m.get("axis_roll_expo")
            VStack(alignment: .leading, spacing: 4) {
                ResponseCurve(deadzone: Double(dead) / 100, expo: Double(expo) / 100).frame(height: 48)
                caption("Dead zone \(dead) % · expo \(expo) %").lineLimit(1).minimumScaleFactor(0.8)
            }
        case 4?:
            VStack(alignment: .leading, spacing: 4) {
                caption("Held now")
                strong(m.held.isEmpty ? "Nothing" : m.held)
                caption("Write on the screen, try alarms").lineLimit(1).minimumScaleFactor(0.8)
            }
        default:
            VStack(alignment: .leading, spacing: 8) {
                let status = str(x52_calibration()).split(separator: "\n").first.map(String.init) ?? ""
                caption(status.isEmpty || status.hasPrefix("Not calibrated") ? "Not calibrated yet." : status)
                Text("Guided, half a minute").font(.callout.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 3)
                    .background(Capsule().fill(Color.skinAccent.opacity(0.15)))
                    .foregroundStyle(Color.skinAccent)
            }
        }
    }
}

private struct TileShortcut: ViewModifier {
    let position: Int?
    let title: String
    func body(content: Content) -> some View {
        if let n = position { content.pageShortcut(n).help(pageHelp(title, n)) } else { content.help(title) }
    }
}

/// The shape of an axis's response, as on the Axes page.
private struct ResponseCurve: View {
    let deadzone: Double
    let expo: Double
    var body: some View {
        Canvas { context, size in
            var cross = Path()
            cross.move(to: CGPoint(x: 0, y: size.height / 2))
            cross.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            cross.move(to: CGPoint(x: size.width / 2, y: 0))
            cross.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            context.stroke(cross, with: .color(.primary.opacity(0.12)), lineWidth: 1)
            var curve = Path()
            for i in 0...60 {
                let x = -1 + 2 * Double(i) / 60
                var y = 0.0
                if abs(x) > deadzone && deadzone < 1 {
                    let t = (abs(x) - deadzone) / (1 - deadzone)
                    y = expo * t * t * t + (1 - expo) * t
                }
                if x < 0 { y = -y }
                let point = CGPoint(x: (x + 1) / 2 * size.width, y: (1 - (y + 1) / 2) * size.height)
                if i == 0 { curve.move(to: point) } else { curve.addLine(to: point) }
            }
            context.stroke(curve, with: .color(.skinAccent), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

extension Color {
    /// The Home button: a soft colour opposite the skin's accent on the colour wheel, so it stands out from the theme.
    static var homeButton: Color {
        let c = NSColor(skinAccent).usingColorSpace(.sRGB) ?? NSColor.systemBlue
        var h: CGFloat = 0, sat: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getHue(&h, saturation: &sat, brightness: &b, alpha: &a)
        return Color(hue: Double((h + 0.5).truncatingRemainder(dividingBy: 1)), saturation: 0.45, brightness: 0.96)
    }
}
