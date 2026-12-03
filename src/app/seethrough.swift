// The see-through skins, Crystal (Apple's glass) and Frost (the system's blur): the window lets the desktop show,
// and the glass layout's ground, cards and panels fade by the amount chosen on the Skins page. With Reduce
// Transparency (System Settings > Accessibility) they are solid.
import AppKit
import SwiftUI

/// How see-through, in percent; one setting for both skins. Its own object, so that moving the slider redraws only
/// what fades.
final class SeeThrough: ObservableObject {
    static let shared = SeeThrough()
    @Published private(set) var percent = Int(x52_see_through(Int32(UserDefaults.standard.object(forKey: "seeThrough") as? Int ?? -1)))
    func choose(_ value: Int) {
        let to = Int(x52_see_through(Int32(max(0, value))))
        guard to != percent else { return }
        percent = to
        UserDefaults.standard.set(to, forKey: "seeThrough")
    }
}

/// Whether this Mac can draw Apple's glass (macOS 26, and an app built with its tools).
var appleGlassAvailable: Bool {
    #if compiler(>=6.2)
    if #available(macOS 26.0, *) { return true }
    #endif
    return false
}

/// What a window's content is told: through what the desktop shows ("glass", "frost", "": not at all), and how much.
struct SeeThroughLook: Equatable {
    var kind = ""
    var amount = 0.0   // 0 to 0.7
    /// The Military skin. The panels read HUD.on, which SwiftUI cannot watch; this redraws them when it changes, also
    /// when nothing is see-through (Reduce Transparency).
    var hud = false
    /// What is left of a surface's own opacity.
    var cover: Double { 1 - amount }
}
private struct SeeThroughKey: EnvironmentKey { static let defaultValue = SeeThroughLook() }
extension EnvironmentValues {
    var seeThrough: SeeThroughLook {
        get { self[SeeThroughKey.self] }
        set { self[SeeThroughKey.self] = newValue }
    }
}

/// Makes a window of the app see-through, or solid again, as the chosen skin wants. `titleBar`: the window's title
/// bar is looked after here too (the main window's is, in fitWindow).
struct SeeThroughWindow: ViewModifier {
    @ObservedObject var m: Model
    var titleBar = false
    @ObservedObject private var look = SeeThrough.shared
    @Environment(\.accessibilityReduceTransparency) private var solid
    func body(content: Content) -> some View {
        // "camo": what shows through the panels is the Military skin's camouflage, in a window that stays opaque.
        let kind = solid ? "" : m.skin.military ? "camo" : m.skin.seeThrough
        content
            .environment(\.seeThrough, SeeThroughLook(kind: kind, amount: kind.isEmpty ? 0 : Double(look.percent) / 100,
                                                     hud: m.skin.military))
            .background(WindowClarity(clear: kind == "glass" || kind == "frost", titleBar: titleBar))
    }
}

private struct WindowClarity: NSViewRepresentable {
    let clear: Bool
    let titleBar: Bool
    final class Probe: NSView {
        var clear = false
        var titleBar = false
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }
        func apply() {
            // After this pass of the layout: changing the window's style inside it would start another.
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let w = self.window else { return }
                if w.isOpaque == self.clear {
                    w.isOpaque = !self.clear
                    w.backgroundColor = self.clear ? .clear : .windowBackgroundColor
                    w.invalidateShadow()
                }
                if self.titleBar && w.styleMask.contains(.fullSizeContentView) != self.clear {
                    let before = w.frame
                    if self.clear { w.styleMask.insert(.fullSizeContentView) } else { w.styleMask.remove(.fullSizeContentView) }
                    w.titlebarAppearsTransparent = self.clear
                    w.setFrame(before, display: true)
                }
            }
        }
    }
    func makeNSView(context: Context) -> Probe { Probe() }
    func updateNSView(_ view: Probe, context: Context) {
        view.clear = clear
        view.titleBar = titleBar
        view.apply()
    }
}

/// What is behind the window: through Apple's glass, or softly blurred.
struct DesktopBackdrop: NSViewRepresentable {
    let glass: Bool
    func makeNSView(context: Context) -> NSView {
        #if compiler(>=6.2)
        if glass, #available(macOS 26.0, *) {
            let view = NSGlassEffectView()
            view.style = .regular   // "clear" lets sharp words from behind compete with the page's own
            view.cornerRadius = 0   // the window rounds its corners itself
            return view
        }
        #endif
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.state = .active
        view.material = .fullScreenUI
        return view
    }
    func updateNSView(_ view: NSView, context: Context) {}
}

/// The Skins page's slider, while a see-through skin is chosen.
struct SeeThroughSlider: View {
    @ObservedObject private var look = SeeThrough.shared
    @Environment(\.accessibilityReduceTransparency) private var solid
    var body: some View {
        HStack(spacing: 14) {
            Text("See-through").font(.headline).accessibilityAddTraits(.isHeader)
            Slider(value: Binding(get: { Double(look.percent) }, set: { look.choose(Int($0.rounded())) }), in: 0...70, step: 5)
                .labelsHidden()
                .frame(width: 240)
                .disabled(solid)
                .accessibilityLabel("See-through")
                .accessibilityValue("\(look.percent) percent")
            Text("\(look.percent) %").monospacedDigit().frame(width: 44, alignment: .trailing)
            if solid {
                Text("Off while Reduce Transparency is on in System Settings.")
                    .font(.callout).foregroundStyle(.secondary).frame(idealWidth: 100, maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .help("How much of what is behind shows through")
    }
}
