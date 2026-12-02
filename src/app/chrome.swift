// The controls around the pages. Every skin's window is put together from these, so each one offers the same
// things: the pages, search, the profile, the plugin switch, the status, Demo, undo, the view, and X-Plane.
import AppKit
import SwiftUI

/// The pages the window offers now, as (number, title).
func pageTitle(_ tab: Int) -> String { tab == -1 ? "Home" : tabList.first { $0.0 == tab }?.1 ?? "" }

func pageSymbol(_ tab: Int) -> String {
    switch tab {
    case -1: return "house"
    case 6: return "target"
    case 0: return "lightbulb"
    case 1: return "waveform.path.ecg"
    case 2: return "bell"
    case 3: return "clock"
    case 8: return "square.stack"
    case 5: return "sun.max"
    case 7: return "arrow.up.and.down.and.arrow.left.and.right"
    case 4: return "checkmark.seal"
    default: return "paintpalette"
    }
}

extension View {
    /// Command-1 to Command-9 for the first nine pages shown, Command-0 for the one after them (Skins).
    @ViewBuilder func pageShortcut(_ position: Int) -> some View {
        if position < 10 { keyboardShortcut(KeyEquivalent(Character(String((position + 1) % 10))), modifiers: .command) }
        else { self }
    }
}
/// An animation, or none with Reduce Motion on in System Settings.
func calmly(_ animation: Animation) -> Animation? {
    NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : animation
}
func pageHelp(_ title: String, _ position: Int) -> String {
    position < 10 ? "\(title) (Command-\((position + 1) % 10))" : title
}

let pluginSwitchHelp = "Switches the X-Plane plugin on or off. Off: the plugin does nothing in X-Plane, and X-Plane's own Joystick settings are in charge. Takes effect within a second and is kept until you switch it back on."

/// Text that changes with a state, in the width of the widest it can be, so nothing around it moves when it changes.
/// The font, line limit and colour are set outside, as on any Text.
struct SteadyText: View {
    let text: String
    var widest: [String]
    init(_ text: String, widest: [String]) {
        self.text = text
        self.widest = widest
    }
    var body: some View {
        ZStack(alignment: .leading) {
            ForEach(widest, id: \.self) { Text($0).hidden() }   // only to hold the room
            Text(text)
        }
    }
}

let pluginSwitchWords = ["Plugin on", "Plugin off"]
let pluginStateWords = ["Plugin installed", "Plugin out of date", "Plugin not installed"]
let pluginActionWords = ["Update plugin", "Install plugin"]
/// Every form of the stick's status line; the two longest hold the room.
let stickStatusWidest = ["X-Plane is driving the stick (Pinkie + 3)", "Stick not connected, plugin off"]

struct PluginSwitch: View {
    @ObservedObject var m: Model
    var body: some View {
        Button {   // the switch for the X-Plane plugin: green on, red off
            x52_set_plugin_enabled(m.pluginEnabled ? 0 : 1)
            m.tick()
        } label: {
            HStack(spacing: 6) {
                Circle().fill(m.pluginEnabled ? Color.green : Color.red).frame(width: 9, height: 9)
                SteadyText(m.pluginEnabled ? "Plugin on" : "Plugin off", widest: pluginSwitchWords).lineLimit(1)
            }
        }
        .fixedSize()
        .help(pluginSwitchHelp)
    }
}

struct StickStatus: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(m.pluginActive ? Color.blue : m.connected ? Color.green : Color.gray).frame(width: 9, height: 9)
            SteadyText(m.statusText, widest: stickStatusWidest).lineLimit(1).truncationMode(.middle).help(m.statusText)
        }
    }
}

struct UndoDeleteButton: View {
    @ObservedObject var m: Model
    var body: some View {
        if !m.lastDeleted.isEmpty {
            Button("Undo delete") { m.undoDelete() }
                .fixedSize()
                .help("Brings back “\(profileTitle(m.lastDeleted))”")
        }
    }
}

struct ViewSwitch: View {
    @ObservedObject var m: Model
    var body: some View {
        Group {
            if SqueezeLook.controlsOn {
                SqueezePicker(titles: ["Basic", "Advanced"], selection: Binding(get: { m.advanced ? 1 : 0 }, set: { m.setAdvanced($0 == 1) }), label: "View")
            } else {
                Picker("View", selection: Binding(get: { m.advanced }, set: { m.setAdvanced($0) })) {
                    Text("Basic").tag(false)
                    Text("Advanced").tag(true)
                }
                .labelsHidden().pickerStyle(.segmented).fixedSize().accessibilityLabel("View")
            }
        }
        .help("Basic shows the everyday settings, Advanced shows everything. Your profiles are not changed.")
    }
}

struct ProfileMenu: View {
    @ObservedObject var m: Model
    var body: some View {
        Menu {
            Button("New blank profile...") { m.newBlank() }
            Button("Save as new profile...") { x52_copy_ask(); m.tick() }
            Divider()
            Button("Export Current Template...") { m.exportManual() }
                .help("Fills the manual template with the profile in use and saves it as a Word file (for a PDF, use Save as PDF in Word)")
            Button("Save a Built-In Template Blank Copy...") { m.saveBuiltInTemplateCopy() }
                .help("Saves a blank copy of the built-in template, to open in Word and make a template of your own from")
            Button("Choose Custom Template...") { m.chooseManualTemplate() }
                .help("Uses a Word template of your own when you export the manual")
            if !m.customTemplate.isEmpty {
                Button("Use the Built-In Template") { m.useBuiltInTemplate() }
                    .help("Goes back to the template that comes with the app")
            }
            Divider()
            Button("Delete this profile...") { m.deleteCurrent() }.disabled(!m.canDelete)
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton).fixedSize()
        .help(m.canDelete ? "New, copy or delete a profile, or export its manual (Export Current Template)" : "New or copy a profile, or export its manual with Export Current Template (Default and ready-made profiles are never deleted)")
    }
}

/// The profile in use and what can be done with it.
struct ProfileControls: View {
    @ObservedObject var m: Model
    var minWidth: CGFloat = 200
    var maxWidth: CGFloat = 280
    var body: some View {
        HStack(spacing: 8) {
            ProfilePicker(m: m) { m.select($0) }
                .frame(minWidth: minWidth, maxWidth: maxWidth)
            ProfileMenu(m: m)
        }
    }
}

private final class Arrival: ObservableObject { @Published var strength = 0.55 }

/// A mark in the skin's colour behind a line that has just moved: bright for a moment, then gentle.
struct ArrivalMark: View {
    @StateObject private var arrival = Arrival()
    var body: some View {
        RoundedRectangle(cornerRadius: 6).fill(Color.skinAccent.opacity(arrival.strength))
            .onAppear { withAnimation(calmly(.easeOut(duration: 0.9))) { arrival.strength = 0.18 } }
    }
}

/// In the glass skin a form keeps to a readable width, in the middle of the window.
struct NarrowColumn: ViewModifier {
    @Environment(\.glass) private var glass
    func body(content: Content) -> some View {
        if glass { content.frame(maxWidth: 760).frame(maxWidth: .infinity) } else { content }
    }
}

/// The page that is open. The same in every skin.
struct PageContent: View {
    @ObservedObject var m: Model
    var page: Int? = nil   // a page being left stays itself while it fades; nil: whichever is open
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let number = page ?? m.shownPage
            if number == -1 { DashboardTab(m: m) } else {
            switch number {
            case 6: ButtonsTab(m: m)
            case 0: LightsTab(m: m)
            case 1: LiveTab(m: m)
            case 2: AlarmsTab(m: m)
            case 3: ScreenTab(m: m)
            case 5: MasterTab(m: m)
            case 7: AxesTab(m: m)
            case 8: PagesTab(m: m)
            case 9: SkinsTab(m: m)
            default: TestTab(m: m)
            }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension Notification.Name {
    /// The next page is built and starts to come in.
    static let pageArrives = Notification.Name("X52PageArrives")
}

private final class Fading<Key: Hashable>: ObservableObject {
    @Published var shown: Key?       // what is drawn; it trails the key while the old one fades out
    @Published var opacity = 1.0
    @Published var offset: CGFloat = 0
    var turn = 0                     // counts the changes, so a newer one overtakes an older one
    var waiting = false              // the next is on its way and has not been brought into view yet
}

/// One thing gives way to the next without a jump: the old one fades out at once, the next is built while nothing
/// shows (building a page takes a moment), and it fades and glides in from one side only once it is there. The two
/// are never drawn on top of each other. With Reduce Motion, or when nothing was moved to, the next is simply there.
struct FadeThrough<Key: Hashable, Content: View>: View {
    let key: Key
    // Asked when needed: the handler of a change still sees the values from before it.
    let moving: () -> Bool
    let fromRight: () -> Bool
    @ViewBuilder let content: (Key) -> Content
    @StateObject private var fading = Fading<Key>()
    var body: some View {
        ZStack {
            content(fading.shown ?? key)
                .onAppear { arrive() }   // before .id, so each one reports that it has appeared
                .id(fading.shown ?? key)
        }
        .opacity(fading.opacity)
        .offset(x: fading.offset)
        .allowsHitTesting(fading.opacity > 0)
        .onAppear { if fading.shown == nil { fading.shown = key } }
        .onChange(of: key) { next in leave(for: next) }
    }
    private func leave(for next: Key) {
        fading.turn += 1
        fading.waiting = false
        let turn = fading.turn
        if !moving() || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            fading.shown = next
            fading.opacity = 1
            fading.offset = 0
            return
        }
        withAnimation(.easeOut(duration: 0.1)) { fading.opacity = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            guard turn == fading.turn else { return }
            if fading.shown == next { settle(); return }   // went back before it had left
            fading.offset = fromRight() ? 40 : -40
            fading.waiting = true
            fading.shown = next
            // Should it never report appearing (a window out of sight), it is not left invisible.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { if turn == fading.turn { arrive() } }
        }
    }
    private func arrive() {
        guard fading.waiting else { return }
        let turn = fading.turn
        // A moment later, so that its first drawing is done and the movement does not skip its start.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
            guard turn == fading.turn, fading.waiting else { return }
            fading.waiting = false
            settle()
        }
    }
    private func settle() {
        NotificationCenter.default.post(name: .pageArrives, object: nil)
        withAnimation(.easeOut(duration: 0.25)) {
            fading.opacity = 1
            fading.offset = 0
        }
    }
}

/// The page, giving way to the next: a later page comes from the right, an earlier one from the left.
struct SlidingPage: View {
    @ObservedObject var m: Model
    /// What goes above the page and changes with it (a skin's subtitle row), so it fades with the page and the space
    /// the page has never changes while one gives way to the next (#196).
    var top: ((Int) -> AnyView)? = nil
    var body: some View {
        // In Home Base the board is not drawn here: while the way goes back to it, the page left stays as it is.
        FadeThrough(key: m.overview && m.skin.layout == "home" ? m.tab : m.shownPage,
                    moving: { m.slides }, fromRight: { m.slideForward }) { page in
            VStack(alignment: .leading, spacing: 10) {
                if let top = top { top(page).zIndex(1) }
                PageContent(m: m, page: page)
                    .padding(.horizontal, 14)
                    .padding(.vertical, page == -1 && m.skin.liveHome ? 6 : 14)
            }
        }
        .clipped()
    }
}

/// The row of page buttons.
struct TabStrip: View {
    @ObservedObject var m: Model
    var symbols = false
    private func stepTab(_ d: Int) {
        let tabs = visibleTabs(m.advanced)
        guard let i = tabs.firstIndex(where: { $0.0 == m.tab }) else { return }
        m.open(tabs[max(0, min(tabs.count - 1, i + d))].0)
    }
    var body: some View {
        // With symbols when they all fit; otherwise as tightly as it takes; and in a window narrower still it
        // scrolls, so no tab is ever hidden behind a ">>" menu.
        if symbols {
            ViewThatFits(in: .horizontal) {
                row(symbols: true, padding: 9, spacing: 6)
                row(symbols: false, padding: 10, spacing: 5)
                scrolling
            }
        } else {
            scrolling
        }
    }
    private var scrolling: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                row(symbols: false, padding: symbols ? 9 : 12, spacing: 6)
            }
            .onChange(of: m.tab) { now in proxy.scrollTo(now) }
        }
    }
    private func row(symbols: Bool, padding: CGFloat, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(Array(visibleTabs(m.advanced).enumerated()), id: \.element.0) { n, entry in
                let on = m.tab == entry.0 && !m.overview
                Button { m.open(entry.0) } label: {
                    HStack(spacing: 5) {
                        if symbols { Image(systemName: pageSymbol(entry.0)).accessibilityHidden(true) }
                        Text(entry.1).lineLimit(1).fixedSize()
                    }
                    .padding(.horizontal, padding).frame(height: 26)
                    .background(on ? Color.accentSkin(m) : Color.secondary.opacity(0.15))
                    .foregroundStyle(on ? Color.onAccentSkin(m) : Color.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain).insideStop()
                .pageShortcut(n)
                .help(pageHelp(entry.1, n))
                .id(entry.0)
            }
        }
        .arrowKeys(left: { stepTab(-1) }, right: { stepTab(1) })
    }
}

/// A page's symbol on a small square of its own colour, as in many Mac sidebars.
private struct PageIcon: View {
    let tab: Int
    private var colour: Color {
        switch tab {
        case -1: return .cyan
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
    var body: some View {
        Image(systemName: pageSymbol(tab))
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(LinearGradient(colors: [colour.opacity(0.8), colour], startPoint: .top, endPoint: .bottom)))
            .accessibilityHidden(true)
    }
}

/// A column of page buttons, in groups.
struct SkinPageList: View {
    @ObservedObject var m: Model
    private static let groups: [(String, [Int])] = [
        ("Overview", [-1]), ("Program", [6]), ("Lights", [0, 1, 2]), ("Screen", [3, 8, 5]), ("Stick", [7, 4]), ("App", [9])
    ]
    private func step(_ d: Int) {
        let order = Self.groups.flatMap { $0.1 }.filter { id in id == -1 || visibleTabs(m.advanced).contains { $0.0 == id } }
        guard let i = order.firstIndex(of: m.shownPage) else { return }
        m.open(order[max(0, min(order.count - 1, i + d))])
    }
    var body: some View {
        let tabs = visibleTabs(m.advanced)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Self.groups, id: \.0) { group in
                    let ids = group.1.filter { id in id == -1 || tabs.contains { $0.0 == id } }
                    if !ids.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(group.0).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                .padding(.leading, 8).accessibilityAddTraits(.isHeader)
                            ForEach(ids, id: \.self) { id in row(id, tabs) }
                        }
                    }
                }
            }
            .arrowKeys(up: { step(-1) }, down: { step(1) })
        }
    }
    private func row(_ id: Int, _ tabs: [(Int, String)]) -> some View {
        let n = tabs.firstIndex { $0.0 == id } ?? 10
        let on = m.shownPage == id
        // How many rules, alarms and pages of your own the profile has.
        let count = id == 1 ? Int(x52_rule_count()) : id == 2 ? Int(x52_alarm_count()) : id == 8 ? Int(x52_page_count()) : 0
        return Button { m.open(id) } label: {
            HStack(spacing: 8) {
                PageIcon(tab: id)
                Text(pageTitle(id)).fontWeight(on ? .semibold : .regular).lineLimit(1)
                Spacer(minLength: 4)
                if count > 0 {
                    Text("\(count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                }
            }
            .padding(.horizontal, 8).frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(on ? 0.12 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).insideStop()
        .pageShortcut(n)
        .help(id == -1 ? "Home (Command-[)" : pageHelp(pageTitle(id), n))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// X-Plane: the plugin's state, the messages, the folders and the guides.
struct XPlaneFooter: View {
    @ObservedObject var m: Model
    var stacked = false   // one thing under the other, for a narrow column
    var compact = false   // one line without the folder paths, which are in the tips
    var line = false      // one line with the folder paths, across a wide window
    // The folder paths: always in Advanced, and in Basic only while X-Plane (or its command list) is not found.
    private var showFolders: Bool { m.advanced || m.xplane.isEmpty || x52_catalog_size(0) == 0 }
    var body: some View {
        if compact { oneLine } else if line { wideLine } else { full }
    }
    private var wideLine: some View {
        HStack(spacing: 10) {
            if showFolders && !m.xplane.isEmpty { xplanePath }
            SteadyText(m.xplane.isEmpty ? "X-Plane 12 was not found. Choose its folder to install the plugin."
                 : m.pluginState == 2 ? "Plugin installed" : m.pluginState == 1 ? "Plugin out of date" : "Plugin not installed",
                       widest: m.xplane.isEmpty ? [] : pluginStateWords)
                .font(.caption).foregroundStyle(!m.xplane.isEmpty && m.pluginState == 2 ? Color.green : Color.orange)
                .lineLimit(1).fixedSize()
            if !m.xplane.isEmpty && m.pluginState != 2 {
                Button { m.installPlugin() } label: { SteadyText(m.pluginState == 1 ? "Update plugin" : "Install plugin", widest: pluginActionWords) }.controlSize(.small).fixedSize()
            }
            if !m.pluginMessage.isEmpty {
                Text(m.pluginMessage).font(.caption).lineLimit(1).truncationMode(.tail).help(m.pluginMessage)
            }
            if showFolders {
                Text(m.folder).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.head)
                    .help("Where the profiles are saved")
            }
            Spacer(minLength: 8)
            Button("Open guides") { m.openGuides() }.controlSize(.small).fixedSize()
                .help("The folder with the manual and the button maps (Documents/X52 Pro)")
            if showFolders {
                Button("X-Plane folder...") { m.chooseXPlaneFolder() }.controlSize(.small).fixedSize()
                    .help("Profiles are saved in \(m.folder)")
            }
        }
    }
    private var oneLine: some View {
        HStack(spacing: 8) {
            if !m.pluginMessage.isEmpty {
                Text(m.pluginMessage).font(.caption).lineLimit(1).truncationMode(.tail).help(m.pluginMessage)
            }
            SteadyText(m.xplane.isEmpty ? "X-Plane 12 was not found" : m.pluginState == 2 ? "Plugin installed"
                 : m.pluginState == 1 ? "Plugin out of date" : "Plugin not installed", widest: m.xplane.isEmpty ? [] : pluginStateWords)
                .font(.caption).foregroundStyle(!m.xplane.isEmpty && m.pluginState == 2 ? Color.green : Color.orange)
                .lineLimit(1).fixedSize().help(m.xplane.isEmpty ? "Choose its folder to install the plugin" : "X-Plane: \(m.xplane)")
            if !m.xplane.isEmpty && m.pluginState != 2 {
                Button { m.installPlugin() } label: { SteadyText(m.pluginState == 1 ? "Update plugin" : "Install plugin", widest: pluginActionWords) }.controlSize(.small).fixedSize()
            }
            Button("Open guides") { m.openGuides() }.controlSize(.small).fixedSize()
                .help("The folder with the manual and the button maps (Documents/X52 Pro)")
            if showFolders {
                Button("X-Plane folder...") { m.chooseXPlaneFolder() }.controlSize(.small).fixedSize()
                    .help("Profiles are saved in \(m.folder)")
            }
        }
    }
    private var full: some View {
        VStack(alignment: .leading, spacing: stacked ? 6 : 12) {
            HStack {
                if m.xplane.isEmpty {
                    Text("X-Plane 12 was not found. Choose its folder to install the plugin.")
                        .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                } else {
                    if showFolders && !stacked { xplanePath }
                    SteadyText(m.pluginState == 2 ? "Plugin installed" : m.pluginState == 1 ? "Plugin out of date" : "Plugin not installed",
                               widest: pluginStateWords)
                        .font(.caption).foregroundStyle(m.pluginState == 2 ? Color.green : Color.orange)
                    if m.pluginState != 2 {
                        Button { m.installPlugin() } label: { SteadyText(m.pluginState == 1 ? "Update plugin" : "Install plugin", widest: pluginActionWords) }
                            .controlSize(.small)
                    }
                }
                Spacer(minLength: 0)
            }
            if stacked && showFolders && !m.xplane.isEmpty { xplanePath }
            if !m.pluginMessage.isEmpty {
                Text(m.pluginMessage).font(.caption).fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if showFolders {
                    if stacked {
                        // In a narrow column the profiles folder is in the button's tip.
                    } else {
                        Text(m.folder).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.head)
                            .help("Where the profiles are saved")
                    }
                }
                if !stacked { Spacer() }
                Button("Open guides") { m.openGuides() }.controlSize(.small).fixedSize()
                    .help("The folder with the manual and the button maps (Documents/X52 Pro)")
                if showFolders {
                    Button("X-Plane folder...") { m.chooseXPlaneFolder() }.controlSize(.small).fixedSize()
                        .help("Profiles are saved in \(m.folder)")
                }
                if stacked { Spacer(minLength: 0) }
            }
        }
    }
    private var xplanePath: some View {
        Text("X-Plane: \(m.xplane)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            .truncationMode(.head).help("The X-Plane 12 folder in use")
    }
}

/// No system focus box around this: what has the keyboard shows it itself.
/// (The wash over the focused control is drawn by focus.swift.)
struct QuietFocus: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 14, *) { content.focusEffectDisabled() } else { content }
    }
}
