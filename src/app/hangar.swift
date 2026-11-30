// Hangar, after mockup "Claude MU 02": dark graphite and the amber of the stick's lights. The stick or throttle is
// always on stage, with the screen and the chosen button below it; five groups beside it hold every page (and Skins).
import AppKit
import SwiftUI

/// The pages by what is being done. A group with several shows them in a second row.
private enum Bay: String, CaseIterable, Identifiable {
    case assign = "Assign", lights = "Lights", display = "Display", axes = "Axes", test = "Test", skins = "Skins"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .assign: return "circle.circle"
        case .lights: return "lightbulb"
        case .display: return "display"
        case .axes: return "arrow.up.and.down.and.arrow.left.and.right"
        case .test: return "checkmark.seal"
        case .skins: return "paintpalette"
        }
    }
    private var all: [Int] {
        switch self {
        case .assign: return [6]
        case .lights: return [0, 1, 2]
        case .display: return [3, 8, 5]
        case .axes: return [7]
        case .test: return [4]
        case .skins: return [9]
        }
    }
    /// Those the view in use (Basic or Advanced) offers.
    func pages(_ advanced: Bool) -> [Int] { all.filter { id in visibleTabs(advanced).contains { $0.0 == id } } }
    static func of(_ page: Int) -> Bay { allCases.first { $0.all.contains(page) } ?? .assign }
}

/// A colour that is one thing in a light window and another in a dark one.
private func either(_ light: Double, _ dark: (Double, Double, Double)) -> Color {
    Color(nsColor: NSColor(name: nil) { look in
        look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: dark.0, green: dark.1, blue: dark.2, alpha: 1) : NSColor(white: light, alpha: 1)
    })
}

struct HangarWindow: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 0) {
            bar.zIndex(1)
            Divider()
            GeometryReader { g in
                HStack(spacing: 0) {
                    // The pages need 860; what is more than that goes to the stage, up to a point.
                    HangarStage(m: m).frame(width: min(500, max(360, g.size.width - 860)))
                    Divider()
                    panel.background(Color.skinCard)
                }
            }
            Divider()
            XPlaneFooter(m: m, line: true)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Color.skinCard)
        }
        .background(Color.skinGround)
        .ignoresSafeArea()
    }

    /// The top of the window, where the title bar otherwise is.
    private var bar: some View {
        HStack(spacing: 10) {
            Color.clear.frame(width: 66, height: 1)   // the window's own three buttons are here
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 28, height: 28).accessibilityHidden(true)
                Text("X52 Pro").font(.headline).fixedSize().accessibilityAddTraits(.isHeader)
            }
            .allowsHitTesting(false)
            ProfileControls(m: m, minWidth: 160, maxWidth: 210)
            UndoRedoButtons(m: m)
            UndoDeleteButton(m: m)
            Spacer(minLength: 0)
            SearchBar(m: m).frame(minWidth: 140, maxWidth: 220)
            StickStatus(m: m).font(.callout).frame(maxWidth: 210, alignment: .trailing).fixedSize(horizontal: false, vertical: true)
            DemoButton(m: m)
            PluginSwitch(m: m)
        }
        .padding(.trailing, 14).frame(height: 54)
        .background(TitleDrag())
        .background(Color.skinCard)
    }

    private var panel: some View {
        let bay = Bay.of(m.tab), pages = bay.pages(m.advanced)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(Bay.allCases.filter { !$0.pages(m.advanced).isEmpty }) { pill($0, on: $0 == bay) }
                }
                .arrowKeys(left: { step(-1) }, right: { step(1) })
                Spacer(minLength: 6)
                ViewSwitch(m: m)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 10)
            if pages.count > 1 {
                Picker("Page", selection: Binding(get: { m.tab }, set: { m.open($0) })) {
                    ForEach(pages, id: \.self) { Text($0 == 0 ? "Colours" : pageTitle($0)).tag($0) }
                }
                .labelsHidden().pickerStyle(.segmented).fixedSize()
                .padding(.horizontal, 16).padding(.bottom, 10)
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                StatusStrip(m: m, pluginNote: true)
                HiddenPagesNotice(m: m)
                PageContent(m: m).environment(\.stageShown, true)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(PageKeys(m: m))
    }

    private func step(_ d: Int) {
        let bays = Bay.allCases.filter { !$0.pages(m.advanced).isEmpty }
        guard let i = bays.firstIndex(of: Bay.of(m.tab)),
              let page = bays[max(0, min(bays.count - 1, i + d))].pages(m.advanced).first else { return }
        if Bay.of(page) != Bay.of(m.tab) { m.open(page) }
    }

    private func pill(_ bay: Bay, on: Bool) -> some View {
        Button { if let first = bay.pages(m.advanced).first { m.open(first) } } label: {
            HStack(spacing: 5) {
                Image(systemName: bay.symbol).accessibilityHidden(true)
                Text(bay.rawValue).fontWeight(on ? .semibold : .regular).lineLimit(1)
            }
            .fixedSize()
            .foregroundStyle(on ? Color.onSkinAccent : Color.primary)
            .padding(.horizontal, 12).frame(height: 30)
            .background(Capsule().fill(on ? Color.skinAccent : Color.primary.opacity(0.07)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).insideStop()
        .help(bay.pages(m.advanced).map { pageTitle($0) }.joined(separator: ", "))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The stick or throttle with its numbered buttons, the controls that open a page, and what the stick shows now.
private struct HangarStage: View {
    @ObservedObject var m: Model

    /// What on the photo is not a button, and the page that sets it up (places in the picture's own pixels).
    private var zones: [PhotoZone] {
        let axes = "arrow.up.and.down.and.arrow.left.and.right"
        let all: [PhotoZone]
        switch m.side {
        case .stick: all = [PhotoZone(label: "Stick axes", symbol: axes, x: 372, y: 470, page: 7)]
        case .throttle: all = [
            PhotoZone(label: "Throttle", symbol: "slider.vertical.3", x: 330, y: 400, page: 7),
            // The dials and the slider: beside their control, clear of the button points and the lines to their numbers.
            PhotoZone(label: "Slider", symbol: "slider.horizontal.3", x: 500, y: 120, page: 7),
            PhotoZone(label: "Dial", symbol: "dial.medium", x: 535, y: 50, page: 7),
            PhotoZone(label: "Dial", symbol: "dial.medium", x: 495, y: 185, page: 7),
            PhotoZone(label: "Screen", symbol: "display", x: 470, y: 497, page: 3)]
        case .throttleTop: all = []
        }
        return all.filter { zone in visibleTabs(m.advanced).contains { $0.0 == zone.page } }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let button = Int32(m.btn), layer = Int32(m.btnLayer)
        let action = str(x52_bind_summary(button, layer))
        return VStack(spacing: 10) {
            SidePicker(m: m).padding(.top, 12)
            ButtonPicture(m: m, side: m.side, zones: zones) { m.open(6) }
                .padding(8)
                .background(shape.fill(RadialGradient(colors: [either(0.99, (0.20, 0.21, 0.25)), either(0.89, (0.07, 0.075, 0.09))],
                                                      center: .center, startRadius: 20, endRadius: 420)))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.09)).allowsHitTesting(false))
                .padding(.horizontal, 14)
            PictureKey()
            HStack(spacing: 12) {
                StickScreen(lines: m.screen)
                VStack(alignment: .leading, spacing: 2) {
                    Text(str(x52_button_name(button))).font(.title3.weight(.semibold))
                    Text("Button \(m.btn) · \(str(x52_layer_name(layer)))").font(.callout).foregroundStyle(.secondary)
                    Text(action.isEmpty ? "No action" : action).font(.callout)
                        .foregroundStyle(action.isEmpty ? Color.secondary : Color.skinAccent)
                }
                .lineLimit(1)
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
        .onChange(of: m.btn) { now in
            if !m.side.places.contains(where: { $0.0 == now }), let other = DeviceSide.of(now) { m.side = other }
        }
        // The screen and what dims it are on the throttle.
        .onChange(of: m.tab) { now in if now == 3 || now == 5 { m.side = .throttle } }
    }
}
