// Glass Cockpit, after mockup "Claude MU 04": the page fills the window over a glow of its own colour, and what
// you steer with floats below it on glass (status and plugin switch, a dock with the pages, the mode). The pages
// are the shared ones; here their groups sit on cards, and Buttons is a stage with the editor on glass beside it.
// Liquid Glass needs macOS 26; older systems get a plain material.
import AppKit
import SwiftUI

private struct GlassKey: EnvironmentKey { static let defaultValue = false }
private struct FlatKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The page's panels are plain surfaces (Home Base) rather than glass.
    var flatPanels: Bool {
        get { self[FlatKey.self] }
        set { self[FlatKey.self] = newValue }
    }
    /// The page's groups are drawn on cards (the glass skin, and Home Base).
    var glass: Bool {
        get { self[GlassKey.self] }
        set { self[GlassKey.self] = newValue }
    }
}

/// A group of a page: on a card in the glass skin, as it is elsewhere. `title` heads the card there.
struct SkinCard: ViewModifier {
    var title = ""
    var wide = true
    @Environment(\.glass) private var glass
    @Environment(\.flatPanels) private var flat
    @Environment(\.seeThrough) private var through
    func body(content: Content) -> some View {
        if glass {
            VStack(alignment: .leading, spacing: 6) {
                if !title.isEmpty {
                    Text(title).modifier(HUDHeading()).padding(.leading, 4).accessibilityAddTraits(.isHeader)
                }
                content
                    .padding(14)
                    .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
                    // Nearly the window's own paper over the glow, so colours on the card stay true.
                    .background {
                        if HUD.on {
                            HUD.surface(through.cover)
                        } else {
                            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                            shape.fill(flat ? Color.primary.opacity(0.04) : Color.skinCard.opacity(0.72 * through.cover))
                                .overlay(shape.strokeBorder(Color.primary.opacity(0.09)))
                        }
                    }
            }
        } else {
            content
        }
    }
}
extension View {
    func skinCard(_ title: String = "", wide: Bool = true) -> some View { modifier(SkinCard(title: title, wide: wide)) }
}

/// The line between two groups; the glass skin's cards need none.
struct SkinDivider: View {
    @Environment(\.glass) private var glass
    var body: some View { if !glass { Divider() } }
}

/// Which colours win, shown above the Lights page in the glass skin.
struct LightPriority: View {
    @Environment(\.glass) private var glass
    @Environment(\.flatPanels) private var flat
    var body: some View {
        if glass {
            HStack(spacing: 8) {
                Text("Light priority").foregroundStyle(.secondary)
                chip("Alarms", false)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
                chip("Live lights", false)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
                chip("Lights", true)
            }
            .help("An alarm overrules the live lights, and those overrule these colours")
        }
    }
    private func chip(_ text: String, _ here: Bool) -> some View {
        Text(text).fontWeight(here ? .semibold : .regular).padding(.horizontal, 10).padding(.vertical, 3)
            .background(Capsule().fill(here ? (flat ? Color.skinAccent : pageTint(0)).opacity(0.2) : Color.primary.opacity(0.07)))
    }
}

/// Each page's colour in the glass skin.
func pageTint(_ tab: Int) -> Color {
    if HUD.on { return tab == 2 ? HUD.amber : HUD.green }
    switch tab {
    case 6: return .blue
    case 0: return .yellow
    case 1: return .green
    case 2: return .red
    case 3: return .teal
    case 8: return .indigo
    case 5: return .gray
    case 7: return .pink
    case 4: return .orange
    default: return .purple
    }
}

func pageSubtitle(_ tab: Int) -> String {
    switch tab {
    case -1: return "Your setup at a glance."
    case 6: return "Give any button an action, for every layer."
    case 8: return "Choose what the stick's screen shows, and in which order."
    case 0: return "A colour for every light, in every mode."
    case 1: return "Lights that follow the simulator instead of the mode dial."
    case 2: return "Warnings that blink on a light and overrule everything else."
    case 3: return "Clocks, brightness, mode names and the clutch."
    case 5: return "Dim or switch off the screen and the lights with the aircraft's power."
    case 7: return "Dead zone, curve and direction for every axis."
    case 4: return "See what the stick sends and write on its screen."
    default: return "How the window looks."
    }
}

struct GlassSurface: ViewModifier {
    var radius: CGFloat = 22
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.flatPanels) private var flat
    @Environment(\.colorScheme) private var scheme
    @Environment(\.seeThrough) private var through
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if HUD.on && !flat {
            content.background(HUD.surface(through.cover))
        } else if !through.kind.isEmpty && !flat {
            // In a see-through skin the panels fade with the rest.
            content.background(shape.fill(Color.skinCard.opacity(through.cover)))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.14)))
        } else if scheme == .dark && !flat {
            // In the dark a solid shade of the skin's colour: glass over a dark ground left its words hard to read.
            content.background(shape.fill(Color.skinCard)).overlay(shape.strokeBorder(Color.white.opacity(0.14)))
        } else if flat {
            content.background(shape.fill(Color.primary.opacity(0.04))).overlay(shape.strokeBorder(Color.primary.opacity(0.07)))
        } else if solid {
            content.background(shape.fill(Color.skinGround))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.2)))
        } else {
            glass(content, shape)
        }
    }
    @ViewBuilder private func glass(_ content: Content, _ shape: RoundedRectangle) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            frosted(content, shape)
        }
        #else
        frosted(content, shape)
        #endif
    }
    private func frosted(_ content: Content, _ shape: RoundedRectangle) -> some View {
        content.background(.regularMaterial, in: shape).overlay(shape.strokeBorder(Color.primary.opacity(0.1)))
    }
}

/// A quiet ground, with a glow of the page's colour rising from behind the dock. In a see-through skin the desktop
/// lies under it, and the ground is as thin as the slider says.
struct GlassBackdrop: View {
    let tint: Color
    var camo = HUD.on
    @Environment(\.seeThrough) private var through
    var body: some View {
        if camo {
            CamoBackground().ignoresSafeArea()
        } else {
            glow
        }
    }
    private var glow: some View {
        ZStack {
            if !through.kind.isEmpty { DesktopBackdrop(glass: through.kind == "glass").id(through.kind) }
            ZStack {
                Color.skinGround
                RadialGradient(colors: [tint.opacity(0.17), .clear], center: UnitPoint(x: 0.5, y: 1.08), startRadius: 0, endRadius: 700)
                RadialGradient(colors: [tint.opacity(0.05), .clear], center: .topTrailing, startRadius: 0, endRadius: 520)
            }
            .compositingGroup()
            .opacity(through.cover)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(calmly(.easeInOut(duration: 0.45)), value: tint)
    }
}

struct GlassWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 0) {
            header.zIndex(1)
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                SlidingPage(m: m, top: { page in AnyView(GlassPageTop(m: m, page: page)) })
                    .environment(\.glass, true)
                    // What scrolls on towards the bar fades out rather than ending in a straight edge.
                    .mask(VStack(spacing: 0) {
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 14)
                    })
            }
            .modifier(HUDPage(military: m.skin.military, on: m.skin.military && !m.liveHome))
            .padding(.horizontal, 16).padding(.top, 10)
            bar
        }
        .background(HomeKey(m: m))
        .background(GlassBackdrop(tint: pageTint(m.shownPage)))
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(pageTitle(m.shownPage)).modifier(HUDHeading(size: 14)).lineLimit(1).accessibilityAddTraits(.isHeader)
                if !m.liveHome {
                    Text(profileTitle(m.key)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .frame(minWidth: m.liveHome ? nil : 150, alignment: .leading)
            if m.liveHome { ProfileControls(m: m, minWidth: 150, maxWidth: 230) }
            Spacer(minLength: 8)
            SearchBar(m: m).frame(width: 220)
            UndoDeleteButton(m: m)
            DemoButton(m: m)
            UndoRedoButtons(m: m)
            ViewSwitch(m: m)
        }
        .padding(.horizontal, 16).padding(.vertical, 9)
        .modifier(HUDStrip(on: m.skin.military))
    }

    private var bar: some View {
        ZStack {
            HStack(spacing: 0) {
                GlassStatus(m: m)
                Spacer(minLength: 0)
                GlassMode(m: m)
            }
            GlassDock(m: m)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 14)
    }
}

/// The Military skin's top bar, and the ground of a page: over camouflage, words need a panel under them.
private struct HUDStrip: ViewModifier {
    let on: Bool
    @Environment(\.seeThrough) private var through
    func body(content: Content) -> some View {
        content.background(on ? HUD.panel.opacity(HUD.opacity(through.cover)) : Color.clear)
    }
}
/// Above a page: its symbol, what it is for and the profile, and the status strip. Part of the page, so it comes and
/// goes with it. Home of these skins has none (its own top shows the profile).
private struct GlassPageTop: View {
    @ObservedObject var m: Model
    let page: Int
    var body: some View {
        if page == -1 && m.skin.liveHome {
            if !m.error.isEmpty { StatusStrip(m: m).environment(\.glass, false) }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: pageSymbol(page)).font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(pageTint(page)).accessibilityHidden(true)
                    Text(pageSubtitle(page)).font(.title3).foregroundStyle(.secondary).lineLimit(1)
                    Spacer(minLength: 12)
                    if page == 7 || page == 4 {
                        Button { m.openCalibration() } label: { Label("Calibrate stick...", systemImage: "scope") }
                            .fixedSize()
                    }
                    ProfileControls(m: m, minWidth: 190, maxWidth: 240)
                }
                .zIndex(1)
                StatusStrip(m: m, pluginNote: true).environment(\.glass, true)
            }
        }
    }
}

private struct HUDPage: ViewModifier {
    let military: Bool   // the margin stays on Home too, so the page keeps its size when the panel comes or goes
    let on: Bool
    @Environment(\.seeThrough) private var through
    func body(content: Content) -> some View {
        content.padding(military ? 10 : 0).background { if on { HUD.surface(through.cover) } }
    }
}

private final class Popped: ObservableObject { @Published var shown = false }

/// Bottom left: the connection, the plugin switch, and behind the (i) the full status and X-Plane.
private struct GlassStatus: View {
    @ObservedObject var m: Model
    @StateObject private var details = Popped()
    private var short: String {
        !m.pluginEnabled ? "Plugin off" : m.pluginActive ? "X-Plane drives" : m.connected ? "Connected" : "No stick"
    }
    private var colour: Color {
        !m.pluginEnabled ? .red : m.pluginActive ? .blue : m.connected ? .green : .gray
    }
    private var attention: Bool { m.xplane.isEmpty || m.pluginState != 2 || !m.pluginMessage.isEmpty }
    var body: some View {
        HStack(spacing: 8) {
            Circle().fill(colour).frame(width: 9, height: 9).shadow(color: colour.opacity(0.7), radius: 4)
            SteadyText(short, widest: ["Plugin off", "X-Plane drives", "Connected", "No stick"])
                .font(.callout.weight(.medium)).lineLimit(1).fixedSize()
            Toggle("Plugin", isOn: Binding(get: { m.pluginEnabled }, set: { x52_set_plugin_enabled($0 ? 1 : 0); m.tick() }))
                .toggleStyle(.switch).labelsHidden().controlSize(.small)
                .help("Switches the X-Plane plugin on or off. Off: X-Plane's own Joystick settings are in charge.")
            Button { details.shown.toggle() } label: {
                Image(systemName: attention ? "exclamationmark.circle.fill" : "info.circle")
                    .font(.system(size: 15)).foregroundStyle(attention ? Color.orange : Color.primary)
            }
            .buttonStyle(.plain)
            .help(attention ? "X-Plane or the plugin needs attention" : "Status, X-Plane folder and guides")
            .accessibilityLabel(attention ? "X-Plane needs attention" : "Status and X-Plane")
            .popover(isPresented: $details.shown, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    StickStatus(m: m)
                    Divider()
                    XPlaneFooter(m: m, stacked: true)
                }
                .padding(14).frame(width: 340, alignment: .leading)
            }
        }
        .padding(.horizontal, 14).frame(height: 50)
        .modifier(GlassSurface(radius: 25))
        .help(m.statusText)
    }
}

/// Where the page bar's callout is: which pages show their name and which one has the shade.
private final class DockSteps: ObservableObject {
    /// What the bar is doing, so the shade moves on the same curve and timing as the buttons.
    enum Motion { case open, glide, close }
    @Published var named: Set<Int> = []   // the pages showing their name
    @Published var shade: Int? = nil      // the page under the tinted shade
    @Published var frames: [Int: CGRect] = [:]   // where each page's button is heading in the current step
    var motion = Motion.open
    var turn = 0                          // the latest click; older steps still waiting give way to it
}

/// Where each page's button is heading in the bar.
private struct DockFrames: PreferenceKey {
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) { value.merge(nextValue()) { $1 } }
}

/// The tinted shade under the open page. It is drawn by Core Animation, which keeps it moving smoothly even while
/// the app is busy building the next page; SwiftUI would hold it still meanwhile. Each step of the bar (a name
/// opening, the glide, a name closing) is told where its button is heading, as the step starts, with the same timing
/// and curve as the button. The steps are added on top of each other rather than restarted, so when a name closes
/// while the shade is still gliding, the shade takes on the button's movement without a jump or a pause.
private struct DockShade: NSViewRepresentable {
    let page: Int?
    let rect: CGRect?
    let colour: NSColor
    let motion: DockSteps.Motion
    final class Shade: NSView {
        let capsule = CALayer()
        var page: Int?
        var rect: CGRect?
        var moves = 0
        override var isFlipped: Bool { true }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
            layer?.addSublayer(capsule)
        }
        required init?(coder: NSCoder) { nil }
    }
    func makeNSView(context: Context) -> Shade { Shade() }
    func updateNSView(_ view: Shade, context: Context) {
        guard let rect = rect else { view.capsule.opacity = 0; return }
        if view.page == page && view.rect == rect { return }   // nothing new: a running step goes on undisturbed
        let still = view.page == nil || view.inLiveResize || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let old = view.rect
        let oldColour = view.capsule.backgroundColor
        let newColour = colour.withAlphaComponent(0.22).cgColor
        // The shade is put where it is heading at once; each step then plays out as an offset that shrinks to nothing.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        view.capsule.frame = rect
        view.capsule.cornerRadius = rect.height / 2
        view.capsule.backgroundColor = newColour
        view.capsule.opacity = 1
        if still { view.capsule.removeAllAnimations() }
        CATransaction.commit()
        if !still, let old = old {
            let glide = view.page != page
            let (duration, curve): (Double, CAMediaTimingFunction) = {
                if glide { return (0.42, CAMediaTimingFunction(controlPoints: 0.3, 0, 0.15, 1)) }
                switch motion {   // the same as SwiftUI's easeOut(0.1) and easeInOut(0.22) on the buttons
                case .open: return (0.1, CAMediaTimingFunction(name: .easeOut))
                default: return (0.22, CAMediaTimingFunction(name: .easeInEaseOut))
                }
            }()
            func offset(_ key: String, _ from: NSValue, _ zero: NSValue) {
                let a = CABasicAnimation(keyPath: key)
                a.isAdditive = true
                a.fromValue = from
                a.toValue = zero
                a.duration = duration
                a.timingFunction = curve
                view.moves += 1
                view.capsule.add(a, forKey: "move\(view.moves)")
            }
            offset("position", NSValue(point: NSPoint(x: old.midX - rect.midX, y: old.midY - rect.midY)), NSValue(point: .zero))
            offset("bounds.size", NSValue(size: NSSize(width: old.width - rect.width, height: old.height - rect.height)),
                   NSValue(size: .zero))
            offset("cornerRadius", NSNumber(value: Double(old.height - rect.height) / 2), NSNumber(value: 0))
            if glide, let from = oldColour {
                let c = CABasicAnimation(keyPath: "backgroundColor")
                c.fromValue = from
                c.toValue = newColour
                c.duration = duration
                c.timingFunction = curve
                view.capsule.add(c, forKey: "colour")
            }
        }
        view.page = page
        view.rect = rect
    }
}

/// The pages in their groups. The open one shows its name; the others are an icon. A click plays out like a callout:
/// the page opens to show its name (0.1 s); the tinted shade glides there (about 0.4 s); as it arrives, the page
/// before closes back to its icon. Icons do not open under the pointer: that would move the one
/// being aimed at. With Reduce Motion the bar changes at once.
private struct GlassDock: View {
    @ObservedObject var m: Model
    @StateObject private var bar = DockSteps()
    private static let groups = [[-1], [6], [0, 1, 2], [3, 8, 5], [7, 4], [9]]
    private func step(_ d: Int) {
        let order = Self.groups.flatMap { $0 }.filter { id in id == -1 || visibleTabs(m.advanced).contains { $0.0 == id } }
        guard let i = order.firstIndex(of: m.shownPage) else { return }
        m.open(order[max(0, min(order.count - 1, i + d))])
    }
    private func follow(_ page: Int) {
        bar.turn += 1
        let now = bar.turn
        guard calmly(.default) != nil, bar.shade != nil else {
            bar.named = [page]; bar.shade = page
            return
        }
        bar.motion = .open
        withAnimation(.easeOut(duration: 0.1)) { _ = bar.named.insert(page) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard now == bar.turn else { return }
            bar.motion = .glide
            bar.shade = page
            // As the shade nears it, the page before closes, timed to end with the glide; the shade takes on the
            // button's movement as it does.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                guard now == bar.turn else { return }
                bar.motion = .close
                withAnimation(.easeInOut(duration: 0.22)) { bar.named = [page] }
            }
        }
    }
    var body: some View {
        let tabs = visibleTabs(m.advanced)
        let shown = Self.groups.map { $0.filter { id in id == -1 || tabs.contains { $0.0 == id } } }.filter { !$0.isEmpty }
        // The bar stays centred, so it widens both ways as a name opens. The shade is measured from the dock's whole
        // width, which never moves, rather than from the bar's left end, which does (by half the name's width).
        return ZStack {
            // The glass under the buttons, the same size as the bar.
            row(shown, open: isOpen, measure: false).padding(5).hidden().modifier(GlassSurface(radius: 25))
            // An invisible copy laid out without animation: where each button is heading in the current step.
            row(shown, open: isOpen, measure: true).padding(5).fixedSize().hidden()
                .transaction { $0.animation = nil }
            let page = bar.shade ?? m.shownPage
            DockShade(page: page, rect: bar.frames[page], colour: NSColor(pageTint(page)), motion: bar.motion)
                .frame(maxWidth: .infinity).frame(height: 50).allowsHitTesting(false)
            HStack(spacing: 2) {
                ForEach(Array(shown.enumerated()), id: \.element) { g, group in
                    if g > 0 { separator }
                    ForEach(group, id: \.self) { id in item(id, tabs) }
                }
            }
            .arrowKeys(left: { step(-1) }, right: { step(1) })
            .padding(5)
        }
        .frame(maxWidth: .infinity)
        .coordinateSpace(name: "dockArea")
        .accessibilityElement(children: .contain)
        .onPreferenceChange(DockFrames.self) { bar.frames = $0 }
        .onAppear { bar.named = [m.shownPage]; bar.shade = m.shownPage }
        .onChange(of: m.shownPage) { page in follow(page) }
    }
    /// The bar's buttons as plain labels, for the glass and the measuring copy.
    private func row(_ shown: [[Int]], open: @escaping (Int) -> Bool, measure: Bool) -> some View {
        HStack(spacing: 2) {
            ForEach(Array(shown.enumerated()), id: \.element) { g, group in
                if g > 0 { separator }
                ForEach(group, id: \.self) { id in
                    label(id, open: open(id))
                        .background(GeometryReader { g in
                            Color.clear.preference(key: DockFrames.self, value: measure ? [id: g.frame(in: .named("dockArea"))] : [:])
                        })
                }
            }
        }
        .accessibilityHidden(true)
    }
    private var separator: some View {
        Capsule().fill(Color.primary.opacity(0.14)).frame(width: 1, height: 22).padding(.horizontal, 4)
    }
    private func isOpen(_ id: Int) -> Bool { bar.named.contains(id) || (bar.shade == nil && m.shownPage == id) }
    /// A page's icon, and its name when open.
    private func label(_ id: Int, open: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: pageSymbol(id)).font(.system(size: 16, weight: .semibold))
                .foregroundStyle(open ? pageTint(id) : Color.primary.opacity(0.7))
                .frame(width: 22)
            if open {
                Text(pageTitle(id)).modifier(HUDHeading(size: 12, usual: .system(size: 13, weight: .semibold))).lineLimit(1).fixedSize()
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, open ? 12 : 5).frame(height: 40)
    }
    private func item(_ id: Int, _ tabs: [(Int, String)]) -> some View {
        let n = tabs.firstIndex { $0.0 == id } ?? 10
        let on = m.shownPage == id
        return Button { m.open(id) } label: {
            label(id, open: isOpen(id))
                .clipShape(Capsule())   // the name is uncovered as the page widens, and covered as it narrows
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).insideStop()
        .pageShortcut(n)
        .help(id == -1 ? "Home (Command-[)" : pageHelp(pageTitle(id), n))
        .accessibilityLabel(pageTitle(id))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The mode the stick's dial is in. It only shows it: the dial is on the stick.
private struct GlassMode: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 6) {
            SteadyText(m.shift ? "PINKIE" : "MODE", widest: ["PINKIE", "MODE"])
                .font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(.secondary)
            // The numbers are plain text; only the contour behind them, with glass inside, marks the mode and travels.
            ZStack(alignment: .topLeading) {
                SqueezeContour(count: 3, selected: m.mode - 1, width: 30, height: 30, gap: 6, radius: 15,
                               accent: .skinAccent, layout: "glass")
                HStack(spacing: 6) {
                    ForEach(1...3, id: \.self) { n in
                        Text("\(n)").font(.system(size: 14, weight: m.mode == n ? .bold : .semibold, design: .rounded))
                            .frame(width: 30, height: 30)
                            .foregroundStyle(m.mode == n ? Color.primary : Color.primary.opacity(0.6))
                    }
                }
            }
        }
        .padding(.horizontal, 12).frame(height: 50)
        .modifier(GlassSurface(radius: 25))
        .help("The mode the stick's mode dial is in")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stick mode \(m.mode)\(m.shift ? ", pinkie held" : "")")
    }
}
