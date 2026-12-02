// The squeeze selector: a contour, with glass inside, that marks the chosen one of several side-by-side choices. When
// the choice changes it travels to the new one and is squeezed thinner in the places between choices. The choices are
// plain text drawn on top by whoever uses it; only the contour moves. How it moves and looks comes from a values file
// (ui-objects/squeeze-selector/RULES.md): the one built into the app, and a copy in the support folder that wins
// and is applied while the app runs. Used by the mode indicators of Home Base and Glass Cockpit (Crystal, Frost).
import AppKit
import SwiftUI

/// The values of the squeeze selector, for the skins that have it.
final class SqueezeLook: ObservableObject {
    static let shared = SqueezeLook()

    struct Values: Equatable {
        var thinness = 0.70, area = 0.71, fade = 0.48, duration = 1.50
        var frost = "clear"
        var tint = 0.35, border = 2.5, borderOpacity = 1.0, distortion = 0.0
    }

    /// Changes whenever the files are read again, so what draws from them draws again.
    @Published private(set) var revision = 0
    private var builtIn = ""
    private var local = ""
    private var cache: [String: Values] = [:]
    private var sources: [DispatchSourceFileSystemObject] = []
    private var pending: DispatchWorkItem?

    private static var builtInPath: String { (Bundle.main.resourcePath ?? "") + "/squeeze-values.json" }
    private static var support: String { userHome + "/Library/Application Support/X52Pro" }
    static var localPath: String { support + "/squeeze-values.json" }
    /// Whether the clicked segmented controls use the contour (the glass layout).
    static var controlsOn = false
    private var dirty = false

    private init() {
        load()
        watch()
    }

    /// The values for a skin layout ("glass", "home"), as the core reads them from the files.
    func values(_ layout: String) -> Values {
        if let v = cache[layout] { return v }
        let f = x52_squeeze(builtIn, local, layout).map { String(cString: $0).split(separator: "\t", omittingEmptySubsequences: false).map(String.init) } ?? []
        var v = Values()
        if f.count == 9 {
            v = Values(thinness: Double(f[0]) ?? v.thinness, area: Double(f[1]) ?? v.area, fade: Double(f[2]) ?? v.fade,
                       duration: Double(f[3]) ?? v.duration, frost: f[4], tint: Double(f[5]) ?? v.tint,
                       border: Double(f[6]) ?? v.border, borderOpacity: Double(f[7]) ?? v.borderOpacity,
                       distortion: Double(f[8]) ?? v.distortion)
        }
        cache[layout] = v
        return v
    }

    /// Sets the values of a layout ("glass", "home", "controls"): drawn at once, kept only when `commit` is called.
    func set(_ layout: String, _ v: Values) {
        remember()
        cache[layout] = v
        revision += 1
    }

    // Undo and redo: a run of changes within a moment (a slider being dragged) is one step.
    private var undoStack: [[String: Values]] = []
    private var redoStack: [[String: Values]] = []
    private var lastChange = Date.distantPast
    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }
    private func remember() {
        if Date().timeIntervalSince(lastChange) > 0.6 { undoStack.append(snapshot()); redoStack = [] }
        lastChange = Date()
    }
    func clearHistory() { undoStack = []; redoStack = []; lastChange = .distantPast }
    func undo() {
        guard let back = undoStack.popLast() else { return }
        redoStack.append(snapshot()); restore(back); lastChange = .distantPast
    }
    func redo() {
        guard let again = redoStack.popLast() else { return }
        undoStack.append(snapshot()); restore(again); lastChange = .distantPast
    }

    /// The values now, to go back to with `restore`.
    func snapshot() -> [String: Values] { ["glass", "home", "controls"].reduce(into: [:]) { $0[$1] = values($1) } }
    func restore(_ s: [String: Values]) {
        for (k, v) in s { cache[k] = v }
        revision += 1
    }

    private func json(_ v: Values) -> String {
        "{ \"thinness\": \(v.thinness), \"area\": \(v.area), \"fade\": \(v.fade), \"duration\": \(v.duration), \"frost\": \"\(v.frost)\", \"tint\": \(v.tint), \"border\": \(v.border), \"borderOpacity\": \(v.borderOpacity), \"distortion\": \(v.distortion) }"
    }

    /// Keeps the values now in use in the support folder.
    func commit() {
        let text = "{\n  \"standard\": \(json(Values())),\n  \"skins\": {\n    \"Glass Cockpit\": \(json(values("glass"))),\n    \"Home Base\": \(json(values("home"))),\n    \"Controls\": \(json(values("controls")))\n  }\n}\n"
        local = text
        dirty = true
        try? FileManager.default.createDirectory(atPath: Self.support, withIntermediateDirectories: true)
        try? text.write(toFile: Self.localPath, atomically: true, encoding: .utf8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.dirty = false; self?.watch() }
    }

    /// Back to the values built into the app.
    func reset() {
        undoStack.append(snapshot()); redoStack = []; lastChange = .distantPast
        try? FileManager.default.removeItem(atPath: Self.localPath)
        load()
        revision += 1
    }

    private func load() {
        builtIn = (try? String(contentsOfFile: Self.builtInPath, encoding: .utf8)) ?? ""
        local = (try? String(contentsOfFile: Self.localPath, encoding: .utf8)) ?? ""
        cache = [:]
    }

    /// Watches the support folder (a file replaced by a new one) and the file itself (written in place).
    private func watch() {
        sources.forEach { $0.cancel() }
        sources = []
        try? FileManager.default.createDirectory(atPath: Self.support, withIntermediateDirectories: true)
        for path in [Self.support, Self.localPath] {
            let fd = open(path, O_EVTONLY)
            if fd < 0 { continue }
            let s = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .delete, .rename, .extend],
                                                              queue: .main)
            s.setEventHandler { [weak self] in self?.changed() }
            s.setCancelHandler { close(fd) }
            s.resume()
            sources.append(s)
        }
    }

    /// Reads the files again a moment after the last change (a save arrives as several events).
    private func changed() {
        if dirty { return }   // our own save: what is drawn is already right
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            self.load()
            self.watch()   // the file may be a new one now
            self.revision += 1
        }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: item)
    }
}

private struct SqueezeSlot: Equatable { var left: CGFloat; var right: CGFloat }
private struct SqueezeMove { var from: SqueezeSlot; var to: SqueezeSlot; var start: Date; var duration: Double }

/// The smooth start and stop of a movement: the fifth-degree "smootherstep" curve.
private func squeezeEase(_ t: Double) -> Double { let c = min(1, max(0, t)); return c * c * c * (c * (c * 6 - 15) + 10) }

/// Where both edges of the contour are at `now`: they leave and arrive together.
private func squeezeEdges(_ m: SqueezeMove, _ now: Date) -> SqueezeSlot {
    let p = now.timeIntervalSince(m.start) / m.duration
    if p >= 1 { return m.to }
    let e = CGFloat(squeezeEase(p))
    return SqueezeSlot(left: m.from.left + (m.to.left - m.from.left) * e, right: m.from.right + (m.to.right - m.from.right) * e)
}

/// The outline between `left` and `right`, thinner inside each squeeze area (`gaps` are their middles).
private struct SqueezeShape: Shape {
    var left: CGFloat, right: CGFloat
    var gaps: [CGFloat]
    var pinch: CGFloat, radius: CGFloat, neck: CGFloat

    func path(in rect: CGRect) -> Path {
        let width = right - left
        guard width > 0 else { return Path() }
        let half = rect.height / 2, r = min(radius, half, width / 2)
        var xs: [CGFloat] = []
        for i in 0...16 {
            let d = r * (1 - cos(CGFloat(i) / 16 * .pi / 2))
            xs.append(left + d); xs.append(right - d)
        }
        var x = left + r
        while x < right - r { xs.append(x); x += 0.5 }
        xs.sort()
        func height(_ x: CGFloat) -> CGFloat {
            let d = max(0, min(x - left, right - x))
            var h = half
            if d < r { h = half - r + max(0, r * r - (r - d) * (r - d)).squareRoot() }
            var p: CGFloat = 0
            for g in gaps where abs(x - g) < neck / 2 { p = max(p, (1 + cos((x - g) / (neck / 2) * .pi)) / 2) }
            return h * (1 - pinch * p)
        }
        var path = Path()
        path.move(to: CGPoint(x: left, y: rect.midY - height(left)))
        for x in xs { path.addLine(to: CGPoint(x: x, y: rect.midY - height(x))) }
        for x in xs.reversed() { path.addLine(to: CGPoint(x: x, y: rect.midY + height(x))) }
        path.closeSubpath()
        return path
    }
}

/// Where the contour is: at rest, or on its way (the only time it is redrawn all the time).
private final class SqueezeState: ObservableObject {
    @Published var rest: SqueezeSlot?
    @Published var move: SqueezeMove?
    init(rest: SqueezeSlot?) { self.rest = rest }
}

/// The contour behind a row of `count` choices, each `width` by `height` and `gap` apart (the same geometry as the
/// row it sits behind). `selected` is 0-based; outside 0..<count there is no contour. `layout` names which skin's
/// values it follows. It only shows the selection: it takes no clicks and tells accessibility nothing.
struct SqueezeContour: View {
    let widths: [CGFloat]
    let selected: Int
    let height: CGFloat
    let gap: CGFloat
    let radius: CGFloat
    let accent: Color
    let layout: String

    @ObservedObject private var look = SqueezeLook.shared
    @StateObject private var state: SqueezeState
    @Environment(\.accessibilityReduceTransparency) private var solid

    /// Choices of equal width.
    init(count: Int, selected: Int, width: CGFloat, height: CGFloat, gap: CGFloat, radius: CGFloat, accent: Color, layout: String) {
        self.init(widths: Array(repeating: width, count: count), selected: selected, height: height, gap: gap, radius: radius,
                  accent: accent, layout: layout)
    }

    init(widths: [CGFloat], selected: Int, height: CGFloat, gap: CGFloat, radius: CGFloat, accent: Color, layout: String) {
        self.widths = widths; self.selected = selected; self.height = height
        self.gap = gap; self.radius = radius; self.accent = accent; self.layout = layout
        let slots = Self.slots(widths, gap)
        _state = StateObject(wrappedValue: SqueezeState(rest: selected >= 0 && selected < widths.count ? slots[selected] : nil))
    }

    private static func slots(_ widths: [CGFloat], _ gap: CGFloat) -> [SqueezeSlot] {
        var x: CGFloat = 0
        return widths.map { w in defer { x += w + gap }; return SqueezeSlot(left: x, right: x + w) }
    }
    private var count: Int { widths.count }
    private var total: CGFloat { widths.reduce(0, +) + CGFloat(max(0, count - 1)) * gap }
    /// One step: the choice's width and the space, on average.
    private var step: CGFloat { count > 0 ? (total + gap) / CGFloat(count) : 1 }
    private func slot(_ i: Int) -> SqueezeSlot { Self.slots(widths, gap)[i] }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let move = state.move {
                TimelineView(.animation) { time in contour(squeezeEdges(move, time.date)) }
            } else if let rest = state.rest {
                contour(rest)
            }
        }
        .frame(width: total, height: height, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: selected) { now in go(to: now) }
    }

    /// A new choice: travels there from where the contour is, also when it is already on its way.
    private func go(to now: Int) {
        guard now >= 0 && now < count else { state.move = nil; state.rest = nil; return }
        let to = slot(now)
        let v = look.values(layout)
        let time = Date()
        let here = state.move.map { squeezeEdges($0, time) } ?? state.rest
        // Reduce Motion, or nothing to travel from: change place without the journey.
        guard let from = here, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            state.move = nil; state.rest = to
            return
        }
        let move = SqueezeMove(from: from, to: to, start: time, duration: v.duration)
        state.move = move
        DispatchQueue.main.asyncAfter(deadline: .now() + v.duration + 0.05) {
            // Only the movement that is still the latest ends here; a newer one ends itself.
            guard let current = state.move, current.start == move.start else { return }
            state.rest = move.to
            state.move = nil
        }
    }

    @ViewBuilder private func contour(_ s: SqueezeSlot) -> some View {
        let v = look.values(layout)
        // The squeeze areas stay where they are: only the part of the contour inside one is thinner. An area longer
        // than the space also reaches a resting contour, so there it fades in as the contour leaves its place.
        let away = (0..<count).map { abs(s.left - slot($0).left) + abs(s.right - slot($0).right) }.min() ?? 0
        let neck = CGFloat(v.area) * step
        let fade = neck > gap ? squeezeEase(Double(away / (CGFloat(v.fade) * step))) : 1
        let shape = SqueezeShape(left: s.left, right: s.right, gaps: (0..<max(0, count - 1)).map { slot($0).right + gap / 2 },
                                 pinch: CGFloat(v.thinness * fade), radius: radius, neck: neck)
        ZStack(alignment: .topLeading) {
            inside(shape, v)
            shape.stroke(accent.opacity(v.borderOpacity), style: StrokeStyle(lineWidth: CGFloat(v.border), lineJoin: .round))
        }
        .frame(width: total, height: height)
    }

    /// The glass inside: Apple's glass on macOS 26 (clear or regular), a thin material before it; solid with Reduce
    /// Transparency; nothing when the values say "off".
    @ViewBuilder private func inside(_ shape: SqueezeShape, _ v: SqueezeLook.Values) -> some View {
        if v.frost == "off" {
            EmptyView()
        } else if solid {
            shape.fill(accent.opacity(0.85))
        } else {
            #if compiler(>=6.2)
            if #available(macOS 26.0, *), v.frost != "material" {
                let tint = accent.opacity(v.tint)
                Color.clear.glassEffect(v.frost == "regular" ? Glass.regular.tint(tint) : Glass.clear.tint(tint), in: shape)
            } else {
                shape.fill(.ultraThinMaterial)
            }
            #else
            shape.fill(.ultraThinMaterial)
            #endif
        }
    }
}


/// A segmented control whose choices are plain text on a pill, marked by the squeeze contour. `width` makes
/// every choice that wide; without it each is as wide as its words. `layout` names the values it follows.
struct SqueezePicker: View {
    let titles: [String]
    @Binding var selection: Int
    var label = ""
    var width: CGFloat? = nil
    var layout = "controls"
    private let height: CGFloat = 26, inset: CGFloat = 3, gap: CGFloat = 2

    private var widths: [CGFloat] {
        let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        return titles.map { width ?? ceil(($0 as NSString).size(withAttributes: [.font: font]).width) + 28 }
    }

    var body: some View {
        let w = widths
        let total = w.reduce(0, +) + gap * CGFloat(max(0, w.count - 1))
        ZStack(alignment: .topLeading) {
            Capsule().fill(Color.primary.opacity(0.07)).frame(width: total + 2 * inset, height: height + 2 * inset)
            SqueezeContour(widths: w, selected: selection, height: height, gap: gap, radius: height / 2, accent: .skinAccent,
                           layout: layout)
                .offset(x: inset, y: inset)
            HStack(spacing: gap) {
                ForEach(titles.indices, id: \.self) { i in
                    let on = selection == i
                    Button { selection = i } label: {
                        Text(titles[i]).lineLimit(1)
                            .font(.system(size: 13, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? Color.primary : Color.secondary)
                            .frame(width: w[i], height: height).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).insideStop()
                    .accessibilityLabel(titles[i])
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .offset(x: inset, y: inset)
        }
        .frame(width: total + 2 * inset, height: height + 2 * inset, alignment: .topLeading)
        .arrowKeys(left: { selection = max(0, selection - 1) }, right: { selection = min(titles.count - 1, selection + 1) })
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// What the preview of a group keeps: which choice is chosen.
private final class SqueezePick: ObservableObject { @Published var index = 0 }

/// The skins that have a setting window, and its groups: which layouts' values it sets.
func squeezeConfigurable(_ layout: String) -> Bool { layout == "glass" || layout == "home" }

/// The window with the sliders. Every change shows in the app at once; Save keeps them, Drop changes (or closing the
/// window) goes back to what was there when it opened.
final class SqueezeConfig: NSObject, NSWindowDelegate {
    static let shared = SqueezeConfig()
    private var window: NSWindow?
    private var before: [String: SqueezeLook.Values] = [:]
    private var saved = false

    func open(layout: String, skinName: String) {
        window?.close()
        before = SqueezeLook.shared.snapshot()
        SqueezeLook.shared.clearHistory()
        saved = false
        let groups: [SqueezeGroupSpec] = layout == "home"
            ? [SqueezeGroupSpec(title: "Mode 1, 2, 3 (the stick's dial)", layout: "home", titles: ["Mode 1", "Mode 2", "Mode 3"], width: 70, numbers: true)]
            : [SqueezeGroupSpec(title: "Mode 1, 2, 3 (the stick's dial)", layout: "glass", titles: ["Mode 1", "Mode 2", "Mode 3"], width: 70, numbers: true),
               SqueezeGroupSpec(title: "Clicked controls (Basic / Advanced, Picture / List, Stick / Throttle ...)", layout: "controls",
                                titles: ["Stick", "Throttle", "Throttle, top"], width: nil)]
        let view = SqueezeConfigView(skin: skinName, groups: groups, drop: { [weak self] in self?.drop() }, save: { [weak self] in self?.save() })
        let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Movement of the contour: \(skinName)"
        w.contentView = NSHostingView(rootView: view)
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.center()
        window = w
        w.makeKeyAndOrderFront(nil)
    }
    private func drop() { window?.close() }
    private func save() { SqueezeLook.shared.commit(); saved = true; window?.close() }
    func windowWillClose(_ notification: Notification) {
        if !saved { SqueezeLook.shared.restore(before) }
        window = nil
    }
}

struct SqueezeGroupSpec: Identifiable {
    let title: String
    let layout: String
    let titles: [String]
    let width: CGFloat?
    var numbers = false   // also a sample with the numbers 1 2 3 alone
    var id: String { layout }
}

struct SqueezeConfigView: View {
    let skin: String
    let groups: [SqueezeGroupSpec]
    let drop: () -> Void
    let save: () -> Void
    @ObservedObject private var look = SqueezeLook.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Move a slider and the app changes at once: click the sample, or the mode, or any of the controls, to see it.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ForEach(groups) { SqueezeGroup(spec: $0) }
            HStack {
                Button { look.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                    .keyboardShortcut("z", modifiers: .command).disabled(!look.canUndo).help("Undo (Command-Z)")
                    .accessibilityLabel("Undo")
                Button { look.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                    .keyboardShortcut("z", modifiers: [.command, .shift]).disabled(!look.canRedo).help("Redo (Command-Shift-Z)")
                    .accessibilityLabel("Redo")
                Button("Back to built-in values") { look.reset() }
                Spacer()
                Button("Drop changes", action: drop).keyboardShortcut(.cancelAction)
                Button("Save", action: save).keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 560)
    }
}

private struct SqueezeGroup: View {
    let spec: SqueezeGroupSpec
    private var layout: String { spec.layout }
    @ObservedObject private var look = SqueezeLook.shared
    @StateObject private var pick = SqueezePick()

    private func number(_ name: String, _ key: WritableKeyPath<SqueezeLook.Values, Double>, _ range: ClosedRange<Double>,
                        _ step: Double, _ format: String) -> some View {
        GridRow {
            Text(name)
            Slider(value: Binding(get: { look.values(layout)[keyPath: key] },
                                  set: { var v = look.values(layout); v[keyPath: key] = ($0 / step).rounded() * step; look.set(layout, v) }),
                   in: range).labelsHidden().accessibilityLabel(name)
            Text(String(format: format, look.values(layout)[keyPath: key])).monospacedDigit().frame(width: 60, alignment: .trailing)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Text(spec.title).fontWeight(.semibold)
                Spacer()
                SqueezePicker(titles: spec.titles, selection: Binding(get: { pick.index }, set: { pick.index = $0 }),
                              label: "Try it", width: spec.width, layout: layout)
                if spec.numbers {
                    SqueezePicker(titles: ["1", "2", "3"], selection: Binding(get: { pick.index }, set: { pick.index = $0 }),
                                  label: "Try it, numbers", width: 34, layout: layout)
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                number("Speed", \.duration, 0.05...3, 0.05, "%.2f s")
                number("Squeeze", \.thinness, 0...0.95, 0.05, "%.2f")
                number("Squeeze length", \.area, 0.1...1.5, 0.05, "%.2f")
                number("Fade distance", \.fade, 0.1...1.5, 0.05, "%.2f")
                number("Border", \.border, 0...5, 0.5, "%.1f pt")
                number("Glass tint", \.tint, 0...1, 0.05, "%.2f")
                GridRow {
                    Text("Glass inside")
                    Picker("Glass inside", selection: Binding(get: { look.values(layout).frost },
                                                              set: { var v = look.values(layout); v.frost = $0; look.set(layout, v) })) {
                        Text("Off").tag("off"); Text("Clear").tag("clear"); Text("Regular").tag("regular"); Text("Frosted").tag("material")
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Color.clear.frame(width: 0, height: 0)
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
    }
}
