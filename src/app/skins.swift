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
    var id: String { folder }

    /// The smallest window this layout works in.
    var minimum: CGSize {
        layout == "classic" ? CGSize(width: 900, height: 600) : CGSize(width: 1120, height: 700)
    }
    /// Opens on an overview rather than on a page.
    var startsOnOverview: Bool { layout == "home" }
    /// The Buttons page offers the picture of the stick.
    var pictures: Bool { layout != "classic" }
    var summary: String {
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
    static func shades(of accent: NSColor, tinted: Bool) {
        let hue = accent.usingColorSpace(.sRGB)?.hueComponent ?? 0.6
        func shade(_ light: NSColor, _ saturation: CGFloat, _ brightness: CGFloat) -> Color {
            Color(nsColor: NSColor(name: nil) { appearance in
                guard tinted, appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua else { return light }
                return NSColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
            })
        }
        skinGround = shade(.windowBackgroundColor, 0.42, 0.17)
        skinCard = shade(.controlBackgroundColor, 0.34, 0.235)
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
        let found = str(x52_skins()).split(separator: "\n").compactMap { line -> SkinInfo? in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            return f.count == 6 ? SkinInfo(folder: f[0], name: f[1], layout: f[2], appearance: f[3], accent: f[4], error: f[5]) : nil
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
        if overview && !skin.startsOnOverview { overview = false }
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
            overview = false   // stay on the page: the choice was made on one
            applySkin()
        }
    }

    /// Light or dark for every window of the app, and a window no smaller than the layout needs.
    func applySkin() {
        Color.skinAccent = Color.accentSkin(self)
        Color.onSkinAccent = Color.onAccentSkin(self)
        FocusGlow.shared.colour = Color.tint(skin.accent).map { NSColor($0) } ?? .controlAccentColor
        skinApplied = true
        // Classic keeps the Mac's own light and dark, as it always had.
        Color.shades(of: Color(hex: skin.accent).map { NSColor($0) } ?? .controlAccentColor, tinted: skin.layout != "classic")
        let look = lookInUse
        let name: NSAppearance.Name? = look == "light" ? .aqua : look == "dark" ? .darkAqua : nil
        if NSApp.appearance?.name != name { NSApp.appearance = name.flatMap { NSAppearance(named: $0) } }
        (NSApp.delegate as? AppDelegate)?.fitWindow()
    }

    /// "auto", "light" or "dark": what was chosen, or else what the skin comes with.
    var lookInUse: String { look.isEmpty ? skin.appearance : look }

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
        slides = true
        slideForward = overview || position(number) >= position(tab)
        overview = false
        tab = number
        readPage()   // before the page is drawn, so nothing arrives late and pushes it about
    }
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
            case "sidebar": SidebarWindow(m: m)
            case "workbench": WorkbenchWindow(m: m)
            case "home": HomeWindow(m: m)
            default: ClassicWindow(m: m)
            }
        }
        .frame(minWidth: skin.minimum.width, maxWidth: .infinity, minHeight: skin.minimum.height, maxHeight: .infinity)
        .tint(Color.tint(skin.accent))
        .overlay { if m.searchOpen { SearchPanel(m: m) } }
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
            HiddenPagesNotice(m: m)
            PageContent(m: m)
                .padding(14)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
            XPlaneFooter(m: m)
        }
        .padding(16)
    }
}

/// The line of controls most layouts have above their pages. Without a title it takes only the room it needs, so
/// the profile and search fields beside it are the ones that shrink in a narrow window.
private struct TopControls: View {
    @ObservedObject var m: Model
    var title = true
    var body: some View {
        HStack(spacing: 10) {
            if title {
                Text(m.overview ? "Overview" : pageTitle(m.tab)).font(.title2.weight(.semibold)).lineLimit(1)
                    .frame(minWidth: 170, alignment: .leading).accessibilityAddTraits(.isHeader)
            }
            if title { Spacer(minLength: 0) }
            UndoDeleteButton(m: m)
            DemoButton(m: m)
            UndoRedoButtons(m: m)
            ViewSwitch(m: m)
        }
        .fixedSize(horizontal: !title, vertical: false)
    }
}

struct SidebarWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                SearchBar(m: m)
                ProfileControls(m: m, minWidth: 150, maxWidth: .infinity).zIndex(1)
                SkinPageList(m: m)
                Divider()
                PluginSwitch(m: m)
                StickStatus(m: m).font(.callout)
                XPlaneFooter(m: m, stacked: true)
            }
            .padding(12)
            .frame(width: 238)
            .background(Color.secondary.opacity(0.08))
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                TopControls(m: m)
                StatusStrip(m: m, pluginNote: true)
                HiddenPagesNotice(m: m)
                PageContent(m: m)
            }
            .padding(14)
        }
        .background(Color.skinGround)
    }
}

struct WorkbenchWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("X52 Pro").font(.title3.weight(.bold))
                ProfileControls(m: m, minWidth: 170, maxWidth: 240)
                SearchBar(m: m).frame(minWidth: 150, maxWidth: 260)
                Spacer(minLength: 0)
                StickStatus(m: m).font(.callout).frame(maxWidth: 240)
                PluginSwitch(m: m)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .zIndex(1)
            Divider()
            GeometryReader { g in
                HStack(spacing: 0) {
                    // The stage needs room of its own: a narrow window gives it all to the pages, which need 960.
                    if g.size.width >= 1320 {
                        stage.frame(width: min(420, g.size.width - 960))
                        Divider()
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Spacer(minLength: 0); TopControls(m: m, title: false) }
                        TabStrip(m: m, symbols: true)
                        StatusStrip(m: m, pluginNote: true)
                        HiddenPagesNotice(m: m)
                        PageContent(m: m).environment(\.stageShown, g.size.width >= 1320)
                    }
                    .padding(14)
                }
            }
            Divider()
            XPlaneFooter(m: m).padding(.horizontal, 14).padding(.vertical, 8)
        }
        .background(Color.skinGround)
    }
    private var stage: some View {
        VStack(spacing: 10) {
            Picker("Side", selection: Binding(get: { m.side }, set: { m.side = $0 })) {
                ForEach(DeviceSide.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .labelsHidden().pickerStyle(.segmented).fixedSize()
            // A click on a number opens that button in the Buttons page.
            ButtonPicture(m: m, side: m.side) { m.open(6) }
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 14).fill(
                    RadialGradient(colors: [Color.gray.opacity(0.45), Color.gray.opacity(0.12)],
                                   center: .center, startRadius: 0, endRadius: 420)))
            PictureKey()
            StickScreen(lines: m.screen)
        }
        .padding(12)
        .onChange(of: m.btn) { now in
            if !m.side.places.contains(where: { $0.0 == now }), let other = DeviceSide.of(now) { m.side = other }
        }
    }
}

/// What a skin puts behind a window.
struct SkinBackdrop: View {
    @ObservedObject var m: Model
    var body: some View {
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
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.18)))
                .padding(3)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(on ? Color.skinAccent : Color.clear, lineWidth: 3))
                Text(title).font(.callout.weight(on ? .semibold : .regular))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).insideStop()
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

struct SkinsTab: View {
    @ObservedObject var m: Model
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("A skin changes how the window looks. Every skin has the same pages, and your profiles stay as they are.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !m.skinNotice.isEmpty {
                    Text(m.skinNotice).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                AppearanceChooser(m: m)
                // Four in a row in every skin, so each keeps its place wherever the skin puts its menu.
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 150, maximum: 240), spacing: 12), count: 4),
                          alignment: .leading, spacing: 12) {
                    ForEach(m.skins) { card($0) }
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
        .onAppear { m.reloadSkins() }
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
            : Color(hue: hue, saturation: 0.4, brightness: 0.2)
        let ink = dark ? Color.white : Color.black
        return Button { m.chooseSkin(skin.folder) } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(skin.name).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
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
        .buttonStyle(.plain)
        .disabled(!usable)
        .accessibilityLabel("\(skin.name). \(usable ? skin.summary : "Cannot be used")")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
    private static func reads(on accent: String) -> Color {
        guard accent.count == 7, let v = UInt32(accent.dropFirst(), radix: 16) else { return .white }
        let light = 0.299 * Double((v >> 16) & 255) + 0.587 * Double((v >> 8) & 255) + 0.114 * Double(v & 255)
        return light > 150 ? .black : .white
    }
}
