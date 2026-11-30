// What has the keyboard: instead of the system's blue box, a soft wash of the skin's colour over the control,
// brighter for a moment when it arrives. Shown while the keyboard is being used (and on a text field being typed
// in), so a click does not leave a mark behind.
import AppKit

/// Never in the way of the mouse or of VoiceOver.
private final class GlowView: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func isAccessibilityElement() -> Bool { false }
}

final class FocusGlow {
    static let shared = FocusGlow()
    var colour = NSColor.controlAccentColor

    private let glow = GlowView()
    private weak var target: NSView?
    var keyboard = false
    private var started = false

    func start() {
        if started { return }
        started = true
        glow.wantsLayer = true
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            // Tab and the arrows move the keyboard; a click puts it away.
            if event.type != .keyDown { self?.keyboard = false }
            else if [48, 123, 124, 125, 126].contains(Int(event.keyCode)) { self?.keyboard = true }
            if event.type == .keyDown && FocusGlow.tabbedOn(event) { return nil }
            return event
        }
        // Posted after each turn of events: the focus, scrolling and resizing are all followed from here.
        NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: nil, queue: .main) { [weak self] note in
            if let w = note.object as? NSWindow { self?.update(w) }
        }
    }

    /// Tab and Shift-Tab always move to the next or previous control, also out of a menu that is moved through with
    /// the arrows (which otherwise kept the keyboard). A text being typed keeps its own handling of Tab, and so do
    /// windows that are not drawn by this app (file panels).
    private static func tabbedOn(_ event: NSEvent) -> Bool {
        guard event.keyCode == 48, event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
              let window = event.window, let content = window.contentView,
              String(describing: type(of: content)).contains("NSHostingView"),
              !(window.firstResponder is NSTextView) else { return false }
        let before = window.firstResponder
        if event.modifierFlags.contains(.shift) { window.selectPreviousKeyView(nil) } else { window.selectNextKeyView(nil) }
        return window.firstResponder !== before   // nowhere to go: let the system try
    }

    /// The control that has the keyboard in `window`, and whether it is a text being typed.
    private func focused(in window: NSWindow) -> (view: NSView, typing: Bool)? {
        guard var view = window.firstResponder as? NSView else { return nil }
        var typing = false
        if let editor = view as? NSTextView, editor.isFieldEditor {
            // The field around the editor (the editor's delegate is not always the field).
            var around = editor.superview
            while let a = around, !(a is NSTextField) { around = a.superview }
            guard let field = around ?? editor.superview else { return nil }
            view = field
            typing = true
        }
        // The window's own content having the keyboard is no control.
        if view === window.contentView || view.superview == nil { return nil }
        return (view, typing)
    }

    private func update(_ window: NSWindow) {
        // Never into the window frame itself: a view added there upsets the title bar.
        guard window.isKeyWindow, let found = focused(in: window), found.typing || keyboard,
              let content = window.contentView else {
            if glow.window === window { hide() }
            return
        }
        let view = found.view
        view.focusRingType = .none
        (window.firstResponder as? NSView)?.focusRingType = .none
        // The part of the control that can be seen (newer macOS reports a visible rect larger than the view).
        let seen = view.visibleRect.intersection(view.bounds)
        guard !seen.isEmpty else { hide(); return }
        // A text field is washed from inside (it is drawn above the window's content); anything else from the content.
        let home = found.typing ? view : content
        let rect = found.typing ? view.bounds : view.convert(seen, to: content).insetBy(dx: -2, dy: -2)
        // A whole list or picture has its own mark on the chosen item: only the faintest wash.
        let large = rect.height > 60
        let moved = target !== view
        if home.subviews.last !== glow { home.addSubview(glow, positioned: .above, relativeTo: nil) }
        if glow.frame != rect { glow.frame = rect }
        glow.isHidden = false
        guard let layer = glow.layer else { return }
        layer.cornerRadius = min(7, rect.height / 2)
        layer.backgroundColor = colour.withAlphaComponent(large ? 0.05 : 0.16).cgColor
        layer.borderColor = colour.withAlphaComponent(large ? 0.25 : 0.45).cgColor
        layer.borderWidth = 1
        if moved {
            target = view
            layer.removeAnimation(forKey: "arrive")
            if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                let arrive = CABasicAnimation(keyPath: "backgroundColor")
                arrive.fromValue = colour.withAlphaComponent(large ? 0.15 : 0.45).cgColor
                arrive.duration = 0.45
                layer.add(arrive, forKey: "arrive")
            }
        }
    }

    private func hide() {
        target = nil
        if !glow.isHidden { glow.isHidden = true }
    }
}
