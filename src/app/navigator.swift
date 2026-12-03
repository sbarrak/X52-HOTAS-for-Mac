// Navigator, after mockup "Claude MU 01": a full-height sidebar with a coloured symbol for every page, one bar
// across the top with the page's name and the tools, and the chosen button's editor in a column of its own.
import AppKit
import SwiftUI

private struct InspectorKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The Buttons page puts its editor in a column at the window's edge.
    var inspectorColumn: Bool {
        get { self[InspectorKey.self] }
        set { self[InspectorKey.self] = newValue }
    }
}

/// The empty part of the top of the window, which moves it as a title bar does: the content reaches up to the
/// top edge here, over the place of the title bar.
struct TitleDrag: NSViewRepresentable {
    final class Area: NSView {
        override var mouseDownCanMoveWindow: Bool { false }
        override func mouseDown(with event: NSEvent) {
            guard event.clickCount == 2 else { window?.performDrag(with: event); return }
            // What the Mac is set to do on a double click on a title bar.
            switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
            case "Minimize": window?.performMiniaturize(nil)
            case "None": break
            default: window?.performZoom(nil)
            }
        }
    }
    func makeNSView(context: Context) -> Area { Area() }
    func updateNSView(_ view: Area, context: Context) {}
}

struct NavigatorWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        HStack(spacing: 0) {
            sidebar.zIndex(1)
            Divider()
            VStack(spacing: 0) {
                bar.zIndex(1)
                Divider()
                page
            }
        }
        .background(HomeKey(m: m))
        .background(Color.skinGround)
        .ignoresSafeArea()
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The window's own three buttons are at the left here; the app and the skin are named beside them.
            TitleDrag().frame(height: 24)
                .overlay(alignment: .leading) {
                    (Text("X52 Pro").font(.headline) + Text("  · \(m.skin.name)").font(.callout).foregroundColor(.secondary))
                        .lineLimit(1).padding(.leading, 66).offset(y: -4)
                        .allowsHitTesting(false).accessibilityAddTraits(.isHeader)
                }
            ProfilePicker(m: m) { m.select($0) }.zIndex(1)
            SkinPageList(m: m)
            Divider()
            PluginSwitch(m: m)
            StickStatus(m: m).font(.callout)
            XPlaneFooter(m: m, stacked: true)
        }
        .padding([.horizontal, .bottom], 12).padding(.top, 8)
        .frame(width: 238)
        .background(Color.secondary.opacity(0.08))
    }

    private var bar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(pageTitle(m.shownPage)).font(.headline).lineLimit(1).accessibilityAddTraits(.isHeader)
                Text(profileTitle(m.key)).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            .frame(minWidth: 130, alignment: .leading)
            .allowsHitTesting(false)   // the name moves the window too
            Spacer(minLength: 0)
            UndoDeleteButton(m: m)
            SearchBar(m: m).frame(minWidth: 140, maxWidth: 220)
            DemoButton(m: m)
            UndoRedoButtons(m: m)
            ViewSwitch(m: m)
            ProfileMenu(m: m)
            if m.tab == 6 && !m.overview {
                Button { m.inspectorHidden.toggle() } label: { Image(systemName: "sidebar.right") }
                    .help(m.inspectorHidden ? "Show the button's editor" : "Hide the button's editor")
                    .accessibilityLabel("Button editor")
                    .accessibilityValue(m.inspectorHidden ? "Hidden" : "Shown")
            }
        }
        .padding(.horizontal, 14).frame(height: 54)
        .background(TitleDrag())
    }

    private var page: some View {
        let buttons = m.tab == 6 && !m.overview
        // The Buttons page's editor column and Home's live column reach the window's edges.
        let column = buttons || m.liveHome
        return VStack(alignment: .leading, spacing: 8) {
            // Home leaves out the ready-made notice and the like; an error still shows.
            if !m.liveHome || !m.error.isEmpty {
                StatusStrip(m: m, pluginNote: true)
                    .padding(.trailing, column ? 14 : 0)
            }
            PageContent(m: m).environment(\.inspectorColumn, true)
        }
        .padding(.leading, 14).padding(.top, 10)
        .padding(.trailing, column ? 0 : 14).padding(.bottom, column ? 0 : 14)
    }
}
