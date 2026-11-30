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
        switch layout {
        case "sidebar", "menu": return CGSize(width: 1120, height: 640)
        case "workbench": return CGSize(width: 940, height: 660)
        case "home", "deck", "glass": return CGSize(width: 940, height: 680)
        default: return CGSize(width: 900, height: 600)
        }
    }
    /// Opens on an overview rather than on a page.
    var startsOnOverview: Bool { layout == "home" || layout == "deck" || layout == "menu" }
    /// The Buttons page offers the picture of the stick.
    var pictures: Bool { layout != "classic" }
    var summary: String {
        switch layout {
        case "glass": return "Pages fill the window, with a floating dock below."
        case "sidebar": return "A sidebar with every page, as in many Mac apps."
        case "workbench": return "The stick stays on view beside the pages."
        case "home": return "A board of tiles with live previews; a page opens full window."
        case "deck": return "An instrument panel of what the stick is doing, and the pages above it."
        case "menu": return "A menu column; pages slide in and out."
        default: return "The X52 Pro window as it has been."
        }
    }
}

extension Color {
    init?(hex: String) {
        guard hex.count == 7, hex.hasPrefix("#"), let v = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        self.init(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
    }
    static func accentSkin(_ m: Model) -> Color { Color(hex: m.skin.accent) ?? .accentColor }
    /// The chosen skin's colour, and what reads on it, for controls the app draws itself (set by applySkin).
    static var skinAccent = Color.accentColor
    static var onSkinAccent = Color.white
    /// Black on a light accent, white on a dark one.
    static func onAccentSkin(_ m: Model) -> Color {
        guard m.skin.accent.count == 7, let v = UInt32(m.skin.accent.dropFirst(), radix: 16) else { return .white }
        let light = 0.299 * Double((v >> 16) & 255) + 0.587 * Double((v >> 8) & 255) + 0.114 * Double(v & 255)
        return light > 150 ? .black : .white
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
        DevicePictures.forget()
        if found != skins { skins = found }
        let missing = skinFolder != "Classic" && skin.folder != skinFolder
        let note = missing ? "The skin “\(skinFolder)” cannot be used now, so Classic is shown." : ""
        if note != skinNotice { skinNotice = note }
        if overview && !skin.startsOnOverview { overview = false }
        applySkin()
    }

    func chooseSkin(_ folder: String) {
        skinFolder = folder
        UserDefaults.standard.set(folder, forKey: "skin")
        skinNotice = ""
        overview = false   // stay on the page: the choice was made on one
        applySkin()
    }

    /// Light or dark for every window of the app, and a window no smaller than the layout needs.
    func applySkin() {
        Color.skinAccent = Color.accentSkin(self)
        Color.onSkinAccent = Color.onAccentSkin(self)
        FocusGlow.shared.colour = Color(hex: skin.accent).map { NSColor($0) } ?? .controlAccentColor
        let look = skin.appearance
        NSApp.appearance = look == "light" ? NSAppearance(named: .aqua) : look == "dark" ? NSAppearance(named: .darkAqua) : nil
        (NSApp.delegate as? AppDelegate)?.fitWindow()
    }

    /// Opens a page.
    func open(_ number: Int) {
        slideForward = overview || position(number) >= position(tab)
        overview = false
        tab = number
    }
    func showOverview() {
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
            case "deck": DeckWindow(m: m)
            case "menu": MenuWindow(m: m)
            default: ClassicWindow(m: m)
            }
        }
        .frame(minWidth: skin.minimum.width, maxWidth: .infinity, minHeight: skin.minimum.height, maxHeight: .infinity)
        .tint(Color(hex: skin.accent))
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
    }
}

struct MenuWindow: View {
    @ObservedObject var m: Model
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                Text("X52 Pro").font(.title.weight(.bold))
                SearchBar(m: m)
                SkinPageList(m: m, chevrons: true)
                Divider()
                PluginSwitch(m: m)
                StickStatus(m: m).font(.callout)
                XPlaneFooter(m: m, stacked: true)
            }
            .padding(12)
            .frame(width: 238)
            .background(Color.accentSkin(m).opacity(0.07))
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    ProfileControls(m: m, minWidth: 180, maxWidth: 260)
                    Spacer(minLength: 0)
                    TopControls(m: m, title: false)
                }
                .zIndex(1)
                StatusStrip(m: m, pluginNote: true)
                HiddenPagesNotice(m: m)
                ZStack {
                    if m.overview {
                        cover.transition(still ? .identity : .asymmetric(
                            insertion: .offset(x: -60).combined(with: .opacity), removal: .identity))
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack {
                                Text(pageTitle(m.tab)).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                                Spacer()
                                Button { m.showOverview() } label: { Image(systemName: "xmark") }
                                    .keyboardShortcut("[", modifiers: .command)
                                    .help("Close the page (Command-[)").accessibilityLabel("Close page")
                            }
                            .padding(.horizontal, 14)
                            SlidingPage(m: m)
                        }
                    }
                }
                .animation(still ? nil : .easeOut(duration: 0.22), value: m.overview)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            }
            .padding(14)
        }
    }
    private var cover: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Flight controls").font(.largeTitle.weight(.bold))
            Text("Choose a page on the left.").foregroundStyle(.secondary)
            HStack(spacing: 16) {
                DevicePhoto(m: m, side: .throttle)
                DevicePhoto(m: m, side: .stick)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.accentSkin(m).opacity(0.08)))
        }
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

struct GlassSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var solid
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        if solid {
            content.background(shape.fill(Color(nsColor: .windowBackgroundColor)))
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
        content.background(.ultraThinMaterial, in: shape).overlay(shape.strokeBorder(Color.primary.opacity(0.12)))
    }
}

struct GlassWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                SearchBar(m: m).frame(minWidth: 160, maxWidth: 300)
                ProfileControls(m: m, minWidth: 180, maxWidth: 260)
                Spacer(minLength: 0)
                TopControls(m: m, title: false)
            }
            .zIndex(1)
            StatusStrip(m: m, pluginNote: true)
            HiddenPagesNotice(m: m)
            HStack {
                Text(pageTitle(m.tab)).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Spacer()
            }
            SlidingPage(m: m)
            HStack(spacing: 10) {
                StickStatus(m: m).font(.caption)
                Spacer(minLength: 8)
                XPlaneFooter(m: m, compact: true)
            }
            HStack(spacing: 10) {
                HStack(spacing: 8) { PluginSwitch(m: m) }
                    .padding(.horizontal, 12).frame(height: 46).modifier(GlassSurface())
                Spacer(minLength: 0)
                dock
                Spacer(minLength: 0)
                mode
            }
        }
        .padding(14)
        .background(alignment: .bottom) {
            LinearGradient(colors: [.clear, Color.accentSkin(m).opacity(0.18)], startPoint: .center, endPoint: .bottom)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
    private var dock: some View {
        let tabs = visibleTabs(m.advanced)
        return HStack(spacing: 2) {
            ForEach(Array(tabs.enumerated()), id: \.element.0) { n, entry in
                let on = m.tab == entry.0
                Button { m.open(entry.0) } label: {
                    HStack(spacing: 5) {
                        Image(systemName: pageSymbol(entry.0)).font(.system(size: 15, weight: .medium))
                        if on { Text(entry.1).font(.callout.weight(.semibold)).lineLimit(1).fixedSize() }
                    }
                    .padding(.horizontal, on ? 10 : 7).frame(minWidth: 30, minHeight: 32)
                    .foregroundStyle(on ? Color.onAccentSkin(m) : Color.primary)
                    .background(Capsule().fill(on ? Color.accentSkin(m) : Color.clear))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain).insideStop()
                .pageShortcut(n)
                .help(pageHelp(entry.1, n))
                .accessibilityLabel(entry.1)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .arrowKeys(left: { step(-1) }, right: { step(1) })
        .padding(.horizontal, 8).frame(height: 46).modifier(GlassSurface())
    }
    private func step(_ d: Int) {
        let tabs = visibleTabs(m.advanced)
        guard let i = tabs.firstIndex(where: { $0.0 == m.tab }) else { return }
        m.open(tabs[max(0, min(tabs.count - 1, i + d))].0)
    }
    /// The mode the stick's dial is in. It only shows it: the dial is on the stick.
    private var mode: some View {
        HStack(spacing: 6) {
            Text("MODE").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            ForEach(1...3, id: \.self) { n in
                Text("\(n)").font(.callout.weight(.bold).monospacedDigit()).frame(width: 22, height: 22)
                    .foregroundStyle(m.mode == n ? Color.onAccentSkin(m) : Color.secondary)
                    .background(Circle().fill(m.mode == n ? Color.accentSkin(m) : Color.clear))
            }
        }
        .padding(.horizontal, 12).frame(height: 46).modifier(GlassSurface())
        .help("The mode the stick's mode dial is in")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Stick mode \(m.mode)")
    }
}

/// A card on an overview.
private struct Panel<Content: View>: View {
    var fill = Color.secondary.opacity(0.1)
    @ViewBuilder let content: Content
    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 14).fill(fill))
    }
}

/// What a tile says about its page, from the profile in use and the stick.
private struct TilePreview: View {
    @ObservedObject var m: Model
    let tab: Int
    var body: some View {
        switch tab {
        case 6:
            let layer = Int32(max(1, min(3, m.mode)))
            let count = (1...51).filter { !str(x52_bind_summary(Int32($0), layer)).isEmpty }.count
            text("\(count) programmed", "in Mode \(layer)")
        case 3: screen
        case 7: text("Response curves", "and calibration")
        case 4: text(m.held.isEmpty ? "Nothing held" : m.held, "Held now")
        case 0: text("Colours", "for each mode")
        case 1: text("Lights that follow", "the simulator")
        case 2: text("Warnings", "on the stick")
        case 8: text("The stick's", "screen pages")
        case 5: text("Master switches", "and dimming")
        default: text(m.skin.name, "in use")
        }
    }
    private var screen: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(0..<3, id: \.self) { i in
                Text(i < m.screen.count && !m.screen[i].isEmpty ? m.screen[i] : " ").lineLimit(1)
            }
        }
        .font(.system(.caption, design: .monospaced)).foregroundStyle(Color.green)
        .padding(6).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.85)))
    }
    private func text(_ big: String, _ small: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(big).font(.callout.weight(.semibold)).lineLimit(1).truncationMode(.tail)
            Text(small).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}

struct HomeWindow: View {
    @ObservedObject var m: Model
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Button { m.showOverview() } label: { Label("Home", systemImage: "house") }
                    .keyboardShortcut("[", modifiers: .command)
                    .help("Home (Command-[)").disabled(m.overview)
                ProfileControls(m: m, minWidth: 180, maxWidth: 260)
                SearchBar(m: m).frame(minWidth: 150, maxWidth: 280)
                Spacer(minLength: 0)
                TopControls(m: m, title: false)
            }
            .zIndex(1)
            StatusStrip(m: m, pluginNote: true)
            HiddenPagesNotice(m: m)
            ZStack {
                if m.overview {
                    board.transition(still ? .identity : .asymmetric(
                        insertion: .offset(x: -60).combined(with: .opacity), removal: .identity))
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        TabStrip(m: m, symbols: true)
                        SlidingPage(m: m)
                    }
                }
            }
            .animation(still ? nil : .easeOut(duration: 0.22), value: m.overview)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            XPlaneFooter(m: m)
        }
        .padding(16)
    }
    private var board: some View {
        let tabs = visibleTabs(m.advanced)
        return ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    HStack(spacing: 12) {
                        DevicePhoto(m: m, side: .throttle)
                        VStack(spacing: 8) {
                            Text("YOUR X52 PRO").font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.7))
                            StickScreen(lines: m.screen)
                            Text(m.layerText).font(.callout.weight(.semibold)).foregroundStyle(.white)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        DevicePhoto(m: m, side: .stick)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 18).fill(LinearGradient(
                        colors: [Color(red: 0.2, green: 0.27, blue: 0.42), Color(red: 0.05, green: 0.06, blue: 0.1)],
                        startPoint: .bottomLeading, endPoint: .topTrailing)))
                    Panel {
                        VStack(alignment: .leading, spacing: 10) {
                            PluginSwitch(m: m)
                            StickStatus(m: m).font(.callout)
                        }
                    }
                    .frame(width: 240)
                }
                .frame(height: 260)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                    ForEach(Array(tabs.enumerated()), id: \.element.0) { n, entry in
                        Button { m.open(entry.0) } label: {
                            Panel {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 7) {
                                        Image(systemName: pageSymbol(entry.0)).foregroundStyle(Color.accentSkin(m))
                                        Text(entry.1).font(.callout.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                                    }
                                    TilePreview(m: m, tab: entry.0)
                                }
                            }
                            .frame(height: 112)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).insideStop()
                        .pageShortcut(n)
                        .help(pageHelp(entry.1, n))
                        .accessibilityLabel(entry.1)
                    }
                }
            }
        }
    }
}

struct DeckWindow: View {
    @ObservedObject var m: Model
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                PluginSwitch(m: m)
                ProfileControls(m: m, minWidth: 180, maxWidth: 260)
                SearchBar(m: m).frame(minWidth: 150, maxWidth: 280)
                Spacer(minLength: 0)
                TopControls(m: m, title: false)
            }
            .zIndex(1)
            HStack(spacing: 8) {
                Button { m.showOverview() } label: {
                    Image(systemName: "gauge.with.dots.needle.50percent").frame(width: 24)
                }
                .keyboardShortcut("[", modifiers: .command)
                .help("Controller monitor (Command-[)").accessibilityLabel("Controller monitor")
                .disabled(m.overview)
                TabStrip(m: m, symbols: true)
            }
            StatusStrip(m: m, pluginNote: true)
            HiddenPagesNotice(m: m)
            ZStack {
                if m.overview {
                    monitor.transition(still ? .identity : .asymmetric(
                        insertion: .offset(x: -60).combined(with: .opacity), removal: .identity))
                } else {
                    SlidingPage(m: m)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.25)))
                }
            }
            .animation(still ? nil : .easeOut(duration: 0.22), value: m.overview)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            StickStatus(m: m).font(.callout)
            XPlaneFooter(m: m)
        }
        .padding(16)
    }
    private var monitor: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Controller monitor").font(.largeTitle.weight(.bold)).foregroundStyle(.white)
            HStack(alignment: .top, spacing: 14) {
                DevicePhoto(m: m, side: .stick).frame(maxWidth: .infinity, maxHeight: .infinity)
                VStack(alignment: .leading, spacing: 12) {
                    reading("Held now", m.held.isEmpty ? "Nothing" : m.held)
                    reading("Last moved", m.moved.isEmpty ? "Nothing yet" : m.moved)
                    reading("Mode", m.layerText)
                }
                .frame(width: 270, alignment: .leading)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Stick display").font(.headline)
                    StickScreen(lines: m.screen)
                    Button("Open Test") { m.open(4) }
                    Button("Open Axes") { m.open(7) }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(.white)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 18).fill(LinearGradient(
            colors: [Color(red: 0.1, green: 0.17, blue: 0.23), Color(red: 0.05, green: 0.09, blue: 0.14)],
            startPoint: .top, endPoint: .bottom)))
        .environment(\.colorScheme, .dark)
    }
    // A reading keeps its two lines of room whatever it says, so nothing below it moves.
    private func reading(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Color.accentSkin(m))
            Text(value).font(.callout.monospacedDigit()).lineLimit(2).truncationMode(.tail)
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
    }
}

struct SkinsTab: View {
    @ObservedObject var m: Model
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("A skin changes how the window looks. Every skin has the same pages, and your profiles stay as they are.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !m.skinNotice.isEmpty {
                    Text(m.skinNotice).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250, maximum: 360), spacing: 12)], alignment: .leading, spacing: 12) {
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
    private func card(_ skin: SkinInfo) -> some View {
        let chosen = m.skin.folder == skin.folder
        let usable = skin.error.isEmpty
        return Button { m.chooseSkin(skin.folder) } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Circle().fill(Color(hex: skin.accent) ?? .accentColor).frame(width: 12, height: 12)
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.3)))
                    Text(skin.name).font(.headline).lineLimit(1)
                    Spacer()
                    if chosen { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentSkin(m)) }
                }
                Text(usable ? skin.summary : "Cannot be used: \(skin.error)")
                    .font(.callout).foregroundStyle(usable ? Color.secondary : Color.orange)
                    .lineLimit(3, reservesSpace: true).multilineTextAlignment(.leading)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(chosen ? 0.18 : 0.08)))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(chosen ? Color.accentSkin(m) : Color.clear, lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!usable)
        .accessibilityLabel("\(skin.name). \(usable ? skin.summary : "Cannot be used")")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
