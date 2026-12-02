// The Home page of every skin but Classic and Home Base (which has its own board): a summary dashboard of the
// controls. It takes a page's place, so each skin keeps its own frame (the dock, the sidebar, the bays) and gets a
// Home entry first in its page list. The stick and throttle around the stick's screen (where the window does not
// already show the stick), the status card, and a tile for every page with a small picture of what is in it.
// Hangar adds a cockpit panel of round gauges.
import AppKit
import SwiftUI

/// Command-[ goes Home, in the skins that have a Home page. (Home Base has its own button for it.)
struct HomeKey: View {
    @ObservedObject var m: Model
    var body: some View {
        Button("Home") { if m.skin.hasHome && m.skin.layout != "home" { m.showOverview() } }
            .keyboardShortcut("[", modifiers: .command)
            .focusable(false)
            .frame(width: 0, height: 0).opacity(0)
            .accessibilityHidden(true)
    }
}

struct DashboardTab: View {
    @ObservedObject var m: Model
    @Environment(\.stageShown) private var stageShown
    @Environment(\.glass) private var glass

    /// Every page but Skins (it has its own window), then the calibration.
    private var items: [Int?] { visibleTabs(m.advanced).map { $0.0 }.filter { $0 != 9 }.map { Optional($0) } + [nil] }

    var body: some View {
        if !m.skin.liveHome { cards }
        else if m.skin.layout == "sidebar" { NavigatorHome(m: m) }
        else if m.skin.seeThrough == "glass" { CrystalHome(m: m) }
        else if m.skin.seeThrough == "frost" { FrostHome(m: m) }
        else { CockpitHome(m: m) }
    }

    private var cards: some View {
        let board = HomeBoard(m: m)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if stageShown {
                    // The stage beside the page already shows the stick; the cockpit takes its place here.
                    HStack(alignment: .top, spacing: 14) {
                        board.status.frame(width: 270, height: 250)
                        CockpitPanel(m: m, programmed: board.programmed, mode: board.mode).frame(height: 250)
                    }
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        board.hero
                        board.status.frame(width: 270)
                    }
                    .frame(height: 232)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 14)], spacing: 14) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, page in tile(board, page) }
                }
            }
            .padding(.bottom, 4)
        }
    }

    private func tile(_ board: HomeBoard, _ page: Int?) -> some View {
        let title = page.map(pageTitle) ?? "Calibrate stick"
        return Button { if let p = page { m.open(p) } else { m.openCalibration() } } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    PageBadge(symbol: page.map(pageSymbol) ?? "scope", colour: glass ? page.map(pageTint) ?? .gray : Color.skinAccent)
                    Text(title).font(.system(.headline, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 2)
                }
                board.preview(page).frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 124, maxHeight: 124, alignment: .topLeading)
            .modifier(HomeCard(radius: 18))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain).insideStop()
        .help("Open \(title)")
        .accessibilityLabel(title)
    }
}

/// Hangar's gauges: how much of the stick is programmed, the screen's brightness, the lights that are on, and the mode.
private struct CockpitPanel: View {
    @ObservedObject var m: Model
    let programmed: Int
    let mode: Int

    private var lights: (on: Int, all: Int) {
        let all = Int(x52_led_count())
        return ((0..<all).filter { m.led(mode, $0) > 0 }.count, all)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        let brightness = max(0, min(127, m.get("mfd_brightness")))
        let lit = lights
        return VStack(alignment: .leading, spacing: 10) {
            Text("COCKPIT").font(.caption.weight(.semibold)).tracking(1.4).foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Dial(value: Double(programmed) / 51, big: "\(programmed)", small: "of 51 buttons")
                Dial(value: Double(brightness) / 127, big: "\(brightness * 100 / 127)%", small: "screen")
                Dial(value: lit.all == 0 ? 0 : Double(lit.on) / Double(lit.all), big: "\(lit.on)", small: "of \(lit.all) lights")
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        ForEach(1...3, id: \.self) { n in
                            Circle().fill(n == mode ? Color.skinAccent : Color.primary.opacity(0.12))
                                .frame(width: 18, height: 18)
                                .shadow(color: n == mode ? Color.skinAccent.opacity(0.7) : .clear, radius: 5)
                        }
                    }
                    Text("Mode \(mode)").font(.system(.title3, design: .rounded).weight(.bold))
                    Text("of the dial").font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore).accessibilityLabel("Stick mode \(mode)")
            }
            .frame(maxHeight: .infinity)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(shape.fill(Color.skinCard))
        .overlay(shape.strokeBorder(Color.primary.opacity(0.07)))
        .clipShape(shape)
    }
}

/// A round gauge: an open ring that fills clockwise from the lower left, with the figure in the middle.
private struct Dial: View {
    let value: Double
    let big: String
    let small: String
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().trim(from: 0.125, to: 0.875)
                    .stroke(Color.primary.opacity(0.12), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Circle().trim(from: 0.125, to: 0.125 + 0.75 * max(0.001, min(1, value)))
                    .stroke(Color.skinAccent, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(90))
                Text(big).font(.system(size: 20, weight: .bold, design: .rounded)).monospacedDigit()
                    .minimumScaleFactor(0.7).lineLimit(1)
            }
            .frame(width: 84, height: 84)
            Text(small).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(big), \(small)")
    }
}
