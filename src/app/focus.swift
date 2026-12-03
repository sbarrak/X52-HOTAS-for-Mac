// What has the keyboard: instead of the system's blue box, a soft wash of the skin's colour over the control,
// brighter for a moment when it arrives. Shown while the keyboard is being used (and on a text field being typed
// in), so a click does not leave a mark behind. It is drawn in a see-through window laid on the app's window, so no
// skin's own layers can cover it.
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
    private lazy var overlay: NSWindow = {
        let w = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.isReleasedWhenClosed = false
        w.isExcludedFromWindowsMenu = true
        w.setAccessibilityElement(false)
        w.contentView = glow
        return w
    }()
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
            guard event.type == .keyDown, [48, 123, 124, 125, 126].contains(Int(event.keyCode)), let window = event.window
            else { return event }
            let moved = FocusGlow.tabbedOn(event)
            // The windows redraw a moment after the key: look then, and flash again even when the same menu keeps the
            // keyboard. (A Tab handled here sends no event on, so nothing else would ask.)
            for wait in [0.02, 0.15] {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
                    if wait < 0.1 { self?.target = nil }
                    self?.update(window)
                }
            }
            return moved ? nil : event
        }
        for name in [NSWindow.willCloseNotification, NSWindow.didResignKeyNotification, NSWindow.didMiniaturizeNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                if let self = self, let w = note.object as? NSWindow, self.overlay.parent === w { self.hide() }
            }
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
        if window === overlay { return }
        guard window.isKeyWindow, let found = focused(in: window), found.typing || keyboard else {
            if overlay.parent === window { hide() }
            return
        }
        let view = found.view
        view.focusRingType = .none
        (window.firstResponder as? NSView)?.focusRingType = .none
        // The part of the control that can be seen (newer macOS reports a visible rect larger than the view).
        let seen = view.visibleRect.intersection(view.bounds)
        guard !seen.isEmpty else { hide(); return }
        let rect = view.convert(seen, to: nil).insetBy(dx: -2, dy: -2)
        // A whole list or picture has its own mark on the chosen item: only the faintest wash.
        let large = rect.height > 60
        let moved = target !== view
        let onScreen = window.convertToScreen(rect)
        if overlay.frame != onScreen { overlay.setFrame(onScreen, display: true) }
        if overlay.parent !== window {
            overlay.parent?.removeChildWindow(overlay)
            window.addChildWindow(overlay, ordered: .above)
        }
        guard let layer = glow.layer else { return }
        layer.cornerRadius = min(7, rect.height / 2)
        layer.backgroundColor = colour.withAlphaComponent(large ? 0.07 : 0.18).cgColor
        layer.borderColor = colour.withAlphaComponent(large ? 0.4 : 0.55).cgColor
        layer.borderWidth = 1
        if moved {
            target = view
            layer.removeAnimation(forKey: "arrive")
            if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                let arrive = CABasicAnimation(keyPath: "backgroundColor")
                arrive.fromValue = colour.withAlphaComponent(large ? 0.25 : 0.55).cgColor
                arrive.duration = 0.45
                layer.add(arrive, forKey: "arrive")
            }
        }
    }

    private func hide() {
        target = nil
        guard let parent = overlay.parent else { return }
        parent.removeChildWindow(overlay)
        overlay.orderOut(nil)
    }
}
