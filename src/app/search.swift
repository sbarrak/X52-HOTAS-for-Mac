// Search: the field at the top of the window, the panel of results it opens (also Command-K), and the window that
// lists everything findable (/help). What can be found and what matches is decided in C++ (core/search.cpp).
import AppKit
import SwiftUI

let searchPrompt = "/help with search"

struct SearchResult: Identifiable, Equatable {
    let group, title, detail, target: String
    let advanced: Bool   // the Basic view hides it: choosing it switches to Advanced
    var id: String { group + "|" + target + "|" + title }
}

/// "group TAB title TAB detail TAB target TAB advanced", one a line.
private func parseResults(_ text: String) -> [SearchResult] {
    text.split(separator: "\n").compactMap { line in
        let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        return f.count == 5 ? SearchResult(group: f[0], title: f[1], detail: f[2], target: f[3], advanced: f[4] == "1") : nil
    }
}

extension Model {
    /// What the typed text finds, leaving out what cannot be done now.
    func searchResults(_ query: String) -> [SearchResult] {
        usable(parseResults(str(x52_search(query, Int32(btnLayer)))))
    }
    /// Everything findable, for the /help window.
    func searchEverything() -> [SearchResult] {
        usable(parseResults(str(x52_search_all(Int32(btnLayer)))))
    }
    private func usable(_ all: [SearchResult]) -> [SearchResult] {
        all.filter { !($0.target == "action:demo" && !demoRunning && (!connected || pluginActive)) }
    }

    /// Goes where a result points. Nothing here changes a profile.
    func go(_ r: SearchResult) {
        let app = NSApp.delegate as? AppDelegate
        app?.openSettings()
        if r.advanced && !advanced { setAdvanced(true) }
        let parts = r.target.split(separator: ":", maxSplits: 1).map(String.init)
        guard let kind = parts.first else { return }
        let rest = parts.count > 1 ? parts[1] : ""
        func show(_ number: Int, _ place: String = "") {
            open(number)
            reveal = place
        }
        switch kind {
        case "tab":
            let p = rest.split(separator: ":").map(String.init)
            if let n = p.first.flatMap({ Int($0) }) { show(n, p.count > 1 ? p[1] : "") }
        case "button":
            let p = rest.split(separator: ":").compactMap { Int($0) }
            if p.count == 2 { btnLayer = p[1]; btn = p[0]; show(6) }
        case "rule":
            if let i = Int(rest) { liveOpen = [i]; show(1, "rule.\(i)") }
        case "alarm":
            if let i = Int(rest) { alarmOpen = [i]; show(2, "alarm.\(i)") }
        case "page":
            pageSel = rest
            pageNote = ""
            show(8)
        case "profile":
            select(rest)
        case "action":
            // After the panel has closed, so a question or a panel it opens is not underneath it.
            DispatchQueue.main.async { [self] in perform(rest) }
        default:
            break
        }
        tick()
    }

    private func perform(_ action: String) {
        let app = NSApp.delegate as? AppDelegate
        switch action {
        case "calibrate": openCalibration()
        case "pages": openPagesEditor()
        case "demo": x52_demo(demoRunning ? 0 : 1)
        case "plugin": x52_set_plugin_enabled(pluginEnabled ? 0 : 1)
        case "view": setAdvanced(!advanced)
        case "import":
            let names = str(x52_xplane_profiles()).split(separator: "\n").map(String.init)
            importFrom = names.first ?? ""
            importName = str(x52_import_suggest(importFrom))
            importNote = ""
            importOpen = true
            open(6)
        case "new_blank": newBlank()
        case "save_as": x52_copy_ask()
        case "delete": if canDelete { deleteCurrent() }
        case "export": exportManual()
        case "template_copy": saveBuiltInTemplateCopy()
        case "template_choose": chooseManualTemplate()
        case "guides": openGuides()
        case "folder": chooseXPlaneFolder()
        case "setup": app?.openSetup()
        case "updates": app?.checkForUpdatesByHand()
        case "about": app?.showAbout()
        default: break
        }
        tick()
    }
}

/// Scrolls a tab to the place the search asked for.
struct Revealing: ViewModifier {
    @ObservedObject var m: Model
    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .onAppear { go(proxy) }
                .onChange(of: m.reveal) { _ in go(proxy) }
        }
    }
    private func go(_ proxy: ScrollViewProxy) {
        let place = m.reveal
        guard !place.isEmpty else { return }
        // Once the tab is on screen and an opened rule has its height.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(calmly(.default)) { proxy.scrollTo(place, anchor: .top) }
            if m.reveal == place { m.reveal = "" }
        }
    }
}

extension View {
    func revealing(_ m: Model) -> some View { modifier(Revealing(m: m)) }
}

/// The field at the very top of the window. Clicking it (or Command-K) opens the search.
struct SearchBar: View {
    @ObservedObject var m: Model
    var body: some View {
        Button { m.searchOpen = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text(searchPrompt).lineLimit(1)
                Spacer(minLength: 8)
                Text("⌘K").font(.caption.weight(.medium))
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10).frame(maxWidth: .infinity).frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color(nsColor: .textBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.secondary.opacity(0.3)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Find any tab, button, setting, profile or action (Command-K). Type /help to see everything.")
        .accessibilityLabel("Search")
    }
}

final class SearchState: ObservableObject {
    @Published var text = ""
    @Published var results: [SearchResult] = []
    @Published var selected = 0
    private var monitor: Any?
    // While the panel is open: the handler gets each key first and says whether it used it.
    func listen(_ handler: @escaping (NSEvent) -> Bool) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in handler(e) ? nil : e }
    }
    func stop() {
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
    }
    deinit { stop() }
}

private let helpResult = SearchResult(group: "Help", title: "Help with search",
                                      detail: "Type /help, or press Return: everything you can find", target: "help", advanced: false)

/// The panel over the window: what you type, and what it finds.
struct SearchPanel: View {
    @ObservedObject var m: Model
    @StateObject private var s = SearchState()
    @FocusState private var focused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.22).onTapGesture { close() }
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField(searchPrompt, text: $s.text).textFieldStyle(.plain).font(.title3).focused($focused)
                }
                .padding(.horizontal, 14).padding(.vertical, 11)
                Divider()
                list
                Divider()
                HStack {
                    Text("Up and Down move, Return opens, Escape closes").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(plural(s.results.count, "result")).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14).padding(.vertical, 7)
            }
            .frame(width: 620)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .windowBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.35)))
            .shadow(radius: 24, y: 10)
            .padding(.top, 8)
        }
        .onAppear {
            update()
            s.listen { e in handle(e) }
            DispatchQueue.main.async { focused = true }
        }
        .onDisappear { s.stop() }
        .onChange(of: s.text) { _ in update() }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    if s.results.isEmpty {
                        Text("Nothing found. Type /help to see everything you can search for.")
                            .foregroundStyle(.secondary).padding(14)
                    }
                    ForEach(Array(s.results.enumerated()), id: \.element.id) { i, r in
                        if i == 0 || s.results[i - 1].group != r.group {
                            Text(r.group).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 2)
                        }
                        SearchRow(result: r, selected: i == s.selected) { choose(r) }.id(i)
                    }
                }
                .padding(6)
            }
            .frame(height: 360)
            .onChange(of: s.selected) { i in proxy.scrollTo(i) }
        }
    }

    private func update() {
        let typed = s.text.trimmingCharacters(in: .whitespaces)
        if typed.lowercased() == "/help" { openHelp(); return }
        s.results = typed.hasPrefix("/") ? [helpResult] : m.searchResults(typed)
        s.selected = 0
    }
    private func handle(_ e: NSEvent) -> Bool {
        // Only the settings window's keys: the pages editor and a question that opens keep theirs.
        guard e.window === (NSApp.delegate as? AppDelegate)?.window,
              e.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        let last = max(s.results.count - 1, 0)
        switch e.keyCode {
        case 125: s.selected = min(s.selected + 1, last)             // down
        case 126: s.selected = max(s.selected - 1, 0)                // up
        case 48: s.selected = e.modifierFlags.contains(.shift) ? max(s.selected - 1, 0) : min(s.selected + 1, last)   // Tab
        case 36, 76: if s.selected < s.results.count { choose(s.results[s.selected]) }
        case 53: close()                                             // Escape
        default: return false
        }
        return true
    }
    private func close() {
        s.stop()
        m.searchOpen = false
    }
    private func choose(_ r: SearchResult) {
        if r.target == "help" { openHelp(); return }
        close()
        m.go(r)
    }
    private func openHelp() {
        DispatchQueue.main.async {
            close()
            (NSApp.delegate as? AppDelegate)?.openSearchHelp()
        }
    }
}

struct SearchRow: View {
    let result: SearchResult
    var selected = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(result.title).fontWeight(.medium).lineLimit(1).frame(width: 230, alignment: .leading)
                Text(result.detail).lineLimit(1).truncationMode(.middle)
                    .foregroundStyle(selected ? Color.white.opacity(0.85) : Color.secondary)
                Spacer(minLength: 0)
                if result.advanced { Text("Advanced").font(.caption).foregroundStyle(selected ? Color.white : Color.secondary) }
            }
            .padding(.horizontal, 8).frame(height: 26)
            .background(RoundedRectangle(cornerRadius: 5).fill(selected ? Color.skinSelection : Color.clear))
            .foregroundStyle(selected ? Color.white : Color.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(result.detail)
    }
}

private let searchGroupHelp: [String: String] = [
    "Go to": "Every tab of the window. Try “axes”.",
    "Buttons": "By name, number, the name on the screen or what it runs. Try “gear” or “button 3”.",
    "Lights": "The eleven lights. Try “clutch”.",
    "Live lights": "The profile's live lights, by light or dataref.",
    "Alarms": "The profile's alarms, by name, light or dataref. Try “stall”.",
    "Screen pages": "Built-in pages and yours, with the text and datarefs on them.",
    "Settings": "Opens the tab and goes to the setting. Try “dead zone” or “clutch”.",
    "Actions": "Things the app does. Try “calibrate” or “export”.",
    "Profiles": "Switches to a profile.",
]

/// The window behind /help: everything that can be found, by group. Click a row to go there.
struct SearchHelpView: View {
    @ObservedObject var m: Model
    let close: () -> Void
    var body: some View {
        let all = m.searchEverything()
        let groups = all.reduce(into: [String]()) { if !$0.contains($1.group) { $0.append($1.group) } }
        VStack(alignment: .leading, spacing: 10) {
            Text("What you can search for").font(.title2.weight(.semibold))
            Text("Press Command-K and type any word of what you want; several words narrow it. This list is for the profile in use, “\(profileTitle(m.key))”. Searching never changes a profile.")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(groups, id: \.self) { g in
                        let rows = all.filter { $0.group == g }
                        Text("\(g)  (\(rows.count))").font(.headline).padding(.top, 10)
                        Text(searchGroupHelp[g] ?? "").font(.caption).foregroundStyle(.secondary).padding(.bottom, 3)
                        ForEach(rows) { r in SearchRow(result: r) { close(); m.go(r) } }
                    }
                }
                .padding(.trailing, 8)
            }
            HStack {
                Text("\(all.count) things to find").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Close", action: close).keyboardShortcut(.cancelAction)
            }
        }
        .padding(16)
        .frame(minWidth: 620, minHeight: 480)
    }
}
