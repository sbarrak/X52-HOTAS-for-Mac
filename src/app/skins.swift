// Skins: which one is chosen, the window layout of each, and the Skins page. A skin file (core/skin.h) picks one
// of these layouts and its colours; the pages inside are the same in all of them.
import AppKit
import SwiftUI

private struct StageShownKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The window already shows the stick's picture beside the page.
    var stageShown: Bool {
        get { self[StageShownKey.self] }
        set { self[StageShownKey.self] = newValue }
    }
}

struct SkinInfo: Identifiable, Equatable {
    var folder = "Classic", name = "Classic", layout = "classic", appearance = "auto", accent = "", error = ""
    var seeThrough = ""   // "glass", "frost": the desktop shows through; "": solid
    var theme = ""        // "military": camouflage behind the pages, a head-up display
    var military: Bool { theme == "military" }
    var id: String { folder }

    /// The smallest window this layout works in.
    var minimum: CGSize {
        switch layout {
        case "classic": return CGSize(width: 900, height: 600)
        case "workbench": return CGSize(width: 1220, height: 720)   // the stage and a page side by side
        default: return CGSize(width: 1120, height: 700)
        }
    }
    /// What the window holds reaches its top edge, where the title bar otherwise is.
    var reachesTop: Bool { layout == "sidebar" || layout == "workbench" }
    /// Has a Home page: the board of Home Base, or the dashboard that takes a page's place in the other skins.
    var hasHome: Bool { layout != "classic" }
    /// Home shows the controls and their states (crystalhome.swift) instead of a card for every page. Crystal first;
    /// the other skins follow one at a time.
    var liveHome: Bool { ["glass", "sidebar", "workbench"].contains(layout) }
    /// The Buttons page offers the picture of the stick.
    var pictures: Bool { layout != "classic" }
    var summary: String {
        if military { return "Military: camouflage, a head-up display and live weapons." }
        if seeThrough == "glass" { return "Apple's glass: what is behind the window shows through." }
        if seeThrough == "frost" { return "Frosted: what is behind shows through, softly blurred." }
        switch layout {
        case "glass": return "Pages fill the window, with a floating dock below."
        case "sidebar": return "A sidebar with every page, as in many Mac apps."
        case "workbench": return "The stick stays on view beside the pages."
        case "home": return "A board of tiles with live previews; a page opens full window."
        default: return "The X52 Pro window as it has been."
        }
    }
}

extension Color {
    /// The ground of a skin's window and the surface of its cards: the usual ones when light, a deep and a less
    /// deep shade of the skin's colour when dark (not black). Set by applySkin.
    static var skinGround = Color(nsColor: .windowBackgroundColor)
    static var skinCard = Color(nsColor: .controlBackgroundColor)
    static func shades(of accent: NSColor, tinted: Bool, graphite: Bool = false) {
        let hue = accent.usingColorSpace(.sRGB)?.hueComponent ?? 0.6
        func shade(_ light: NSColor, _ saturation: CGFloat, _ brightness: CGFloat, hue other: CGFloat? = nil) -> Color {
            Color(nsColor: NSColor(name: nil) { appearance in
                guard tinted, appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua else { return light }
                return NSColor(hue: other ?? hue, saturation: saturation, brightness: brightness, alpha: 1)
            })
        }
        // Hangar's dark is a blue-black graphite, as in its mockup, so the amber stands out.
        skinGround = graphite ? shade(.windowBackgroundColor, 0.27, 0.075, hue: 0.625) : shade(.windowBackgroundColor, 0.42, 0.17)
        skinCard = graphite ? shade(.controlBackgroundColor, 0.21, 0.12, hue: 0.625) : shade(.controlBackgroundColor, 0.34, 0.235)
    }
    init?(hex: String) {
        guard hex.count == 7, hex.hasPrefix("#"), let v = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        self.init(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }
    /// A skin's colour as it is used on controls. A pale one (amber) is deepened when the window is light, so words
    /// in that colour can be read. nil: the Mac's accent colour.
    static func tint(_ hex: String) -> Color? {
        guard let plain = Color(hex: hex) else { return nil }
        guard isPale(hex), let base = NSColor(plain).usingColorSpace(.sRGB) else { return plain }
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? base
                : NSColor(hue: base.hueComponent, saturation: min(1, base.saturationComponent + 0.25),
                          brightness: base.brightnessComponent * 0.62, alpha: 1)
        })
    }
    static func isPale(_ hex: String) -> Bool {
        guard hex.count == 7, let v = UInt32(hex.dropFirst(), radix: 16) else { return false }
        return 0.299 * Double((v >> 16) & 255) + 0.587 * Double((v >> 8) & 255) + 0.114 * Double(v & 255) > 150
    }
    static func accentSkin(_ m: Model) -> Color { tint(m.skin.accent) ?? .accentColor }
    /// The chosen skin's colour, and what reads on it, for controls the app draws itself (set by applySkin).
    static var skinAccent = Color.accentColor
    static var onSkinAccent = Color.white
    /// The bar under a chosen row with white words (search, the pages list): a pale accent is deepened in both appearances.
    static var skinSelection = Color.accentColor
    static func selectionSkin(_ m: Model) -> Color {
        guard let plain = Color(hex: m.skin.accent) else { return .accentColor }
        guard isPale(m.skin.accent), let base = NSColor(plain).usingColorSpace(.sRGB) else { return plain }
        return Color(nsColor: NSColor(hue: base.hueComponent, saturation: min(1, base.saturationComponent + 0.25),
                                      brightness: base.brightnessComponent * 0.45, alpha: 1))
    }
    /// What reads on the accent: black on a pale one (as it shows in a dark window), white otherwise.
    static func onAccentSkin(_ m: Model) -> Color {
        guard isPale(m.skin.accent) else { return .white }
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .black : .white })
    }
}

extension Model {
    var skin: SkinInfo { skins.first { $0.folder == skinFolder && $0.error.isEmpty } ?? SkinInfo() }


    /// Reads the skins folder again. The chosen skin missing: Classic is shown, and the choice is kept for when
    /// it is back.
    func reloadSkins() {
        let found = str(x52_skins(appleGlassAvailable ? 1 : 0)).split(separator: "\n").compactMap { line -> SkinInfo? in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            return f.count == 8 ? SkinInfo(folder: f[0], name: f[1], layout: f[2], appearance: f[3], accent: f[4], error: f[5],
                                           seeThrough: f[6], theme: f[7]) : nil
        }
        let before = skin
        DevicePictures.forget()
        if found != skins { skins = found }
        // Briefing became Navigator.
        if skinFolder == "Briefing" && !skins.contains(where: { $0.folder == "Briefing" }) {
            skinFolder = "Navigator"
            UserDefaults.standard.set(skinFolder, forKey: "skin")
        }
        let missing = skinFolder != "Classic" && skin.folder != skinFolder
        let note = missing ? "The skin “\(skinFolder)” cannot be used now, so Classic is shown." : ""
        if note != skinNotice { skinNotice = note }
        if overview && !skin.hasHome { overview = false }
        if skin != before || !skinApplied { applySkin() }
    }

    func chooseSkin(_ folder: String) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) {
            slides = false   // the new window appears as it is
            skinFolder = folder
            UserDefaults.standard.set(folder, forKey: "skin")
            skinNotice = ""
            // The page on show stays where it is (Home too, where the new skin has one; the check is in reloadSkins).
            if overview && !skin.hasHome { overview = false }
            applySkin()
        }
    }

    /// Light or dark for every window of the app, and a window no smaller than the layout needs.
    func applySkin() {
        Color.skinAccent = Color.accentSkin(self)
        SqueezeLook.controlsOn = skin.layout == "glass"  
        HUD.on = skin.military
        Color.onSkinAccent = Color.onAccentSkin(self)
        Color.skinSelection = Color.selectionSkin(self)
        FocusGlow.shared.colour = Color.tint(skin.accent).map { NSColor($0) } ?? .controlAccentColor
        skinApplied = true
        // Classic keeps the Mac's own light and dark, as it always had.
        Color.shades(of: Color(hex: skin.accent).map { NSColor($0) } ?? .controlAccentColor, tinted: skin.layout != "classic",
                     graphite: skin.layout == "workbench")
        let look = lookInUse
        let name: NSAppearance.Name? = look == "light" ? .aqua : look == "dark" ? .darkAqua : nil
        if NSApp.appearance?.name != name { NSApp.appearance = name.flatMap { NSAppearance(named: $0) } }
        (NSApp.delegate as? AppDelegate)?.fitWindow()
    }

    /// "auto", "light" or "dark": what was chosen, or else what the skin comes with.
    var lookInUse: String { skin.military ? "dark" : look.isEmpty ? skin.appearance : look }

    func chooseLook(_ value: String) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) {
            look = value
            UserDefaults.standard.set(value, forKey: "look")
            applySkin()
        }
    }

    /// Opens a page.
    func open(_ number: Int) {
        if number == -1 { showOverview(); return }   // Home
        if number == 9 { (NSApp.delegate as? AppDelegate)?.openSkinsWindow(); return }   // the skins have a window of their own
        slides = true
        slideForward = overview || position(number) >= position(tab)
        overview = false
        tab = number
        readPage()   // before the page is drawn, so nothing arrives late and pushes it about
    }
    /// The page on show: Home (-1) or a page's number.
    var shownPage: Int { overview ? -1 : tab }
    func showOverview() {
        slides = true
        slideForward = false
        overview = true
        sightChanged()
    }
    private func position(_ number: Int) -> Int { tabList.firstIndex { $0.0 == number } ?? 0 }
}

/// The window: the chosen skin's layout, with what every layout shares.
struct SettingsView: View {
    @ObservedObject var m: Model
    var body: some View {
        let skin = m.skin
        Group {
            switch skin.layout {
            case "glass": GlassWindow(m: m)
            case "sidebar": NavigatorWindow(m: m)
            case "workbench": HangarWindow(m: m)
            case "home": HomeWindow(m: m)
            default: ClassicWindow(m: m)
            }
        }
        .frame(minWidth: skin.minimum.width, maxWidth: .infinity, minHeight: skin.minimum.height, maxHeight: .infinity)
        .tint(Color.tint(skin.accent))
        .overlay { if m.searchOpen { SearchPanel(m: m) } }
        .modifier(SeeThroughWindow(m: m))
    }
}

struct ClassicWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SearchBar(m: m)
            HStack {
                PluginSwitch(m: m)
                Divider().frame(height: 14)
                StickStatus(m: m)
                DemoButton(m: m)
                Spacer()
                UndoDeleteButton(m: m)
                UndoRedoButtons(m: m)
                ViewSwitch(m: m)
                ProfileControls(m: m)
            }
            .zIndex(1)
            StatusStrip(m: m, pluginNote: true)
            TabStrip(m: m)
            PageContent(m: m)
                .padding(14)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
            XPlaneFooter(m: m)
        }
        .padding(16)
    }
}

/// What a skin puts behind a window.
struct SkinBackdrop: View {
    @ObservedObject var m: Model
    @Environment(\.seeThrough) private var through
    var body: some View {
        if m.skin.military {
            // The words of these windows lie on the ground itself: a panel's shade goes over the whole camouflage,
            // never a solid one, so the camouflage stays in sight.
            GlassBackdrop(tint: Color.accentSkin(m))
                .overlay(HUD.panel.opacity(HUD.opacity(min(through.cover, 0.7))).ignoresSafeArea().allowsHitTesting(false))
        } else if !through.kind.isEmpty {
            GlassBackdrop(tint: Color.accentSkin(m))
        } else {
            solid
        }
    }
    private var solid: some View {
        Group {
            switch m.skin.layout {
            case "glass":
                LinearGradient(colors: [.clear, Color.accentSkin(m).opacity(0.22)], startPoint: .center, endPoint: .bottom)
            case "home":
                Color.accentSkin(m).opacity(0.06)
            default:
                Color.clear
            }
        }
        .background(m.skin.layout == "classic" ? Color.clear : Color.skinGround)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// The skin of the other windows (pages editor, calibration): its colour and backdrop, and in the glass skin the
/// parts of the window on glass.
struct SkinnedWindow: ViewModifier {
    @ObservedObject var m: Model
    func body(content: Content) -> some View {
        content
            .tint(Color.tint(m.skin.accent))
            .background(SkinBackdrop(m: m))
            .modifier(SeeThroughWindow(m: m, titleBar: true))
    }
}
struct SkinPane: ViewModifier {
    @ObservedObject var m: Model
    func body(content: Content) -> some View {
        if m.skin.layout == "glass" {
            content.padding(12).modifier(GlassSurface())
        } else {
            content
        }
    }
}

/// Why the choice is greyed out; other skins get no tooltip at all, rather than an empty one.
private struct AlwaysDarkHint: ViewModifier {
    let on: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if on { content.help("Military is always dark") } else { content }
    }
}

/// As the plain style, but an off button is not dimmed: its content says so itself.
private struct UndimmedStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.7 : 1) }
}

/// Auto, Light or Dark as three small pictures of a window, as in the Mac's own settings.
private struct AppearanceChooser: View {
    @ObservedObject var m: Model
    private static let looks = [("auto", "Auto"), ("light", "Light"), ("dark", "Dark")]
    private func step(_ d: Int) {
        guard let i = Self.looks.firstIndex(where: { $0.0 == m.lookInUse }) else { return }
        let to = max(0, min(Self.looks.count - 1, i + d))
        if to != i { m.chooseLook(Self.looks[to].0) }
    }
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text("Appearance").font(.headline).frame(height: 54).accessibilityAddTraits(.isHeader)
            HStack(spacing: 12) {
                ForEach(Self.looks, id: \.0) { look in choice(look.0, look.1) }
            }
            .arrowKeys(left: { step(-1) }, right: { step(1) })
            .disabled(m.skin.military)
            .modifier(AlwaysDarkHint(on: m.skin.military))
        }
    }
    private func choice(_ value: String, _ title: String) -> some View {
        let on = m.lookInUse == value
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return Button { m.chooseLook(value) } label: {
            VStack(spacing: 5) {
                ZStack {
                    miniature(dark: value == "dark")
                    // Auto: light on one half, dark on the other.
                    if value == "auto" { miniature(dark: true).mask(HStack(spacing: 0) { Color.clear; Color.black }) }
                }
                .frame(width: 84, height: 54)
                .opacity(m.skin.military ? 0.5 : 1)   // off: the pictures are dimmed, the words stay readable
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.18)))
                .padding(3)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(on ? Color.skinAccent : Color.clear, lineWidth: 3))
                Text(title).font(.callout.weight(on ? .semibold : .regular))
                    .foregroundStyle(m.skin.military ? Color.secondary : Color.primary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(UndimmedStyle()).insideStop()
        .help(value == "auto" ? "Follows the Mac, in every skin" : "\(title), in every skin")
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
    private func miniature(dark: Bool) -> some View {
        let ink = dark ? Color.white : Color.black
        return ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color.skinAccent.opacity(0.55), Color.skinAccent.opacity(0.2)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .background(dark ? Color.black : Color.white)
            VStack(alignment: .leading, spacing: 4) {
                Capsule().fill(Color.skinAccent).frame(width: 26, height: 5)
                Capsule().fill(ink.opacity(0.45)).frame(width: 44, height: 4)
                Capsule().fill(ink.opacity(0.25)).frame(width: 34, height: 4)
            }
            .padding(7)
            .frame(width: 72, height: 42, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 5).fill(dark ? Color(white: 0.16) : Color.white))
            .offset(x: 12, y: 12)
        }
        .frame(width: 84, height: 54)
        .accessibilityHidden(true)
    }
}

/// Whether a key was pressed a moment ago: focus arrives a little after the Tab that moved it, so the key event itself
/// is gone by then.
enum KeyPresses {
    private static var last = 0.0
    private static var monitor: Any?
    static func watch() {
        if monitor != nil { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in last = ProcessInfo.processInfo.systemUptime; return event }
    }
    static var recent: Bool { ProcessInfo.processInfo.systemUptime - last < 0.5 }
}

struct SkinsTab: View {
    @ObservedObject var m: Model
    var close: (() -> Void)? = nil   // in a window of its own: the button that closes it
    @Environment(\.colorScheme) private var scheme
    @FocusState private var gridFocused: Bool
    private static let columns = 4
    var body: some View {
        VStack(spacing: 10) {
            scrolling
            if let close = close {
                HStack { Spacer(); Button("Close", action: close).keyboardShortcut(.cancelAction) }
            }
        }
    }
    private var scrolling: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("A skin changes how the window looks. Every skin has the same pages, and your profiles stay as they are.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !m.skinNotice.isEmpty {
                    Text(m.skinNotice).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                AppearanceChooser(m: m)
                // Its room stays when it is not shown, so the cards below do not jump when a see-through skin is chosen.
                SeeThroughSlider().opacity(m.skin.seeThrough.isEmpty && !m.skin.military ? 0 : 1)
                    .allowsHitTesting(!m.skin.seeThrough.isEmpty || m.skin.military)
                    .accessibilityHidden(m.skin.seeThrough.isEmpty && !m.skin.military)
                // Four in a row in every skin, so each keeps its place wherever the skin puts its menu.
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 150, maximum: 240), spacing: 12), count: Self.columns),
                          alignment: .leading, spacing: 12) {
                    ForEach(m.skins) { card($0) }
                }
                // One Tab stop for the cards: the arrows move over them, Space or Return chooses (a choice changes the
                // whole window, so the arrows only point).
                .arrowKeys(left: { point(-1) }, right: { point(1) }, up: { point(-Self.columns) }, down: { point(Self.columns) },
                           activate: {
                               m.skinCursorShown = true
                               if let at = m.skins.first(where: { $0.folder == m.skinCursor }), at.error.isEmpty { m.chooseSkin(at.folder) }
                           })
                .focused($gridFocused)
                // The place starts on the chosen skin. It is outlined only when the keyboard brought it here (Tab), not
                // when the window opened or a card was clicked: like other Mac apps, the mouse leaves no outline behind.
                .onChange(of: gridFocused) { now in
                    if now {
                        m.skinCursor = m.skin.folder
                        m.skinCursorShown = KeyPresses.recent
                    }
                }
                HStack {
                    Button("Open skins folder") { m.openSkinsFolder() }
                    Button("Read the folder again") { m.reloadSkins() }
                    if m.skins.count < 2 {
                        Button("Install the skins...") { (NSApp.delegate as? AppDelegate)?.openSetup() }
                    }
                }
                Text("To make a skin of your own, copy a folder in Skins under a new name and edit its skin.txt. The menu bar icon's menu can always go back to Classic.")
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { m.reloadSkins(); KeyPresses.watch() }
    }
    /// Moves the arrow keys' place over the cards, one step or one row, and stays where it is at an edge.
    private func point(_ by: Int) {
        m.skinCursorShown = true
        guard let from = m.skins.firstIndex(where: { $0.folder == m.skinCursor }) ?? m.skins.firstIndex(where: { $0.folder == m.skin.folder }) else { return }
        let to = from + by
        if m.skins.indices.contains(to) { m.skinCursor = m.skins[to].folder }
    }
    /// A skin's button, in that skin's own colours: light or dark, with its accent.
    private func card(_ skin: SkinInfo) -> some View {
        let chosen = m.skin.folder == skin.folder
        let usable = skin.error.isEmpty
        let accent = Color(hex: skin.accent) ?? .accentColor
        // The card shows the skin as it would look now.
        let wanted = m.look.isEmpty ? skin.appearance : m.look
        let dark = wanted == "dark" || (wanted == "auto" && scheme == .dark)
        let hue = NSColor(accent).usingColorSpace(.sRGB)?.hueComponent ?? 0.6
        let paper = !dark ? Color.white : skin.layout == "classic" ? Color(red: 0.16, green: 0.16, blue: 0.17)
            : skin.layout == "workbench" ? Color(hue: 0.625, saturation: 0.21, brightness: 0.12)
            : Color(hue: hue, saturation: 0.4, brightness: 0.2)
        let ink = dark ? Color.white : Color.black
        return Button {
            // A click puts the arrow keys' place on the chosen card and hides its outline until the keys are used.
            m.skinCursor = skin.folder
            m.skinCursorShown = false
            m.chooseSkin(skin.folder)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(skin.name).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    if squeezeConfigurable(skin.layout) { Color.clear.frame(width: 24, height: 1) }   // room for the cog
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle").accessibilityHidden(true)
                }
                .foregroundStyle(Self.reads(on: skin.accent))
                .padding(.horizontal, 10).frame(height: 36)
                .background(accent)
                Text(usable ? skin.summary : "Cannot be used: \(skin.error)")
                    .font(.callout).foregroundStyle(usable ? ink.opacity(0.75) : Color.orange)
                    .lineLimit(3, reservesSpace: true).multilineTextAlignment(.leading)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(paper)
            }
            .background(paper)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(chosen ? accent : Color.primary.opacity(0.15),
                                                                     lineWidth: chosen ? 3 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).insideStop()
        .disabled(!usable)
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.7), style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
            .opacity(gridFocused && m.skinCursorShown && m.skinCursor == skin.folder ? 1 : 0).allowsHitTesting(false))
        .accessibilityLabel("\(skin.name). \(usable ? skin.summary : "Cannot be used")")
        .accessibilityAddTraits(chosen ? .isSelected : [])
        // The cog is beside the choice circle, for the skins that have settings.
        .overlay(alignment: .topTrailing) {
            if usable && squeezeConfigurable(skin.layout) {
                Button { SqueezeConfig.shared.open(layout: skin.layout, skinName: skin.name) } label: {
                    Image(systemName: "gearshape.fill").foregroundStyle(Self.reads(on: skin.accent)).frame(width: 28, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 32)
                .help("Movement of the contour")
                .accessibilityLabel("Settings for \(skin.name): movement of the contour")
            }
        }
    }
    private static func reads(on accent: String) -> Color {
        guard accent.count == 7, let v = UInt32(accent.dropFirst(), radix: 16) else { return .white }
        let light = 0.299 * Double((v >> 16) & 255) + 0.587 * Double((v >> 8) & 255) + 0.114 * Double(v & 255)
        return light > 150 ? .black : .white
    }
}
