// Simulator of the squeeze selector: choices as plain text, with only a contour that moves. Not part of the app.
// Parameters and behaviour: ../README.md. Build with ./build.sh.
import SwiftUI
import AppKit
import Combine

enum Style: String, CaseIterable { case squeeze = "Squeeze", liquid = "Liquid", bounce = "Bounce", slide = "Slide" }

struct Tuning {
    var style = Style.squeeze
    var thin = 0.70
    var neck = 60.0      // Squeeze: length of the fixed narrow area; it may reach under the words
    var showAreas = false
    var ends = 0.0       // Liquid: how much the round ends give way
    var stretch = 0.0
    var duration = 1.5
    var gap = 4.0
    var radius = 19.0
    var line = 2.5
    var glass = true
}

struct Slot { var left: CGFloat; var right: CGFloat }
struct Move { var from: Slot; var to: Slot; var start: Date; var waist: CGFloat = 0 }

/// Liquid: thin in the middle of the way, full at both ends. A new change mid-way starts from the current waist.
func waistOf(_ m: Move, _ now: Date, _ t: Tuning) -> CGFloat {
    let p = now.timeIntervalSince(m.start) / t.duration
    if t.style != .liquid || p >= 1 || abs(m.to.left - m.from.left) < 0.5 { return 0 }
    return max(t.thin * sin(.pi * ease(p)), m.waist * (1 - ease(p * 2)))
}

/// The outline between `left` and `right`: narrowed over the gaps (`pinch`) or in its own middle (`waist`).
struct ContourShape: Shape {
    var left: CGFloat, right: CGFloat
    var gaps: [CGFloat]
    var pinch: CGFloat, waist: CGFloat, radius: CGFloat
    var ends: CGFloat = 0   // how much lower the round ends are than at rest
    var neck: CGFloat = 18  // length of each narrow area

    func path(in rect: CGRect) -> Path {
        let width = right - left
        guard width > 0 else { return Path() }
        let half = rect.height / 2 * (1 - ends), r = min(radius * (1 - ends), half, width / 2)
        // What the middle still has to give once the ends have shrunk.
        let inner = max(0, (waist - ends) / (1 - ends))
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
            let s = sin(min(1, max(0, (x - left) / width)) * .pi)
            return h * (1 - max(pinch * p, inner * s * s))
        }
        var path = Path()
        path.move(to: CGPoint(x: left, y: rect.midY - height(left)))
        for x in xs { path.addLine(to: CGPoint(x: x, y: rect.midY - height(x))) }
        for x in xs.reversed() { path.addLine(to: CGPoint(x: x, y: rect.midY + height(x))) }
        path.closeSubpath()
        return path
    }
}

func ease(_ t: Double) -> Double { let c = min(1, max(0, t)); return c * c * c * (c * (c * 6 - 15) + 10) }
func overshoot(_ t: Double, _ amount: Double) -> Double {
    let x = min(1, max(0, t)) - 1
    return 1 + (amount + 1) * x * x * x + amount * x * x
}

func edges(_ m: Move, _ now: Date, _ t: Tuning) -> Slot {
    let p = now.timeIntervalSince(m.start) / t.duration
    if p >= 1 { return m.to }
    let lag: Double
    switch t.style {
    case .squeeze, .liquid, .bounce, .slide: lag = 0   // both sides leave and arrive together
    }
    func f(_ x: Double) -> Double { t.style == .bounce ? overshoot(x, 1.4 + 2 * t.stretch) : ease(x) }
    let front = f(p / (1 - lag)), back = f((p - lag) / (1 - lag))
    let rightward = m.to.left + m.to.right > m.from.left + m.from.right
    let l = rightward ? back : front, r = rightward ? front : back
    return Slot(left: m.from.left + (m.to.left - m.from.left) * l, right: m.from.right + (m.to.right - m.from.right) * r)
}

final class MoveBox: ObservableObject { @Published var move: Move? }

struct ModeRow: View {
    let titles: [String]
    let width: CGFloat
    @Binding var selected: Int
    var tuning: Tuning
    @StateObject private var state = MoveBox()
    private let height: CGFloat = 38

    private var slots: [Slot] {
        titles.indices.map { let x = CGFloat($0) * (width + tuning.gap); return Slot(left: x, right: x + width) }
    }
    private var total: CGFloat { CGFloat(titles.count) * width + CGFloat(titles.count - 1) * tuning.gap }
    private func rest() { state.move = Move(from: slots[selected], to: slots[selected], start: .distantPast) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            TimelineView(.animation) { time in
                contour(state.move.map { edges($0, time.date, tuning) } ?? slots[selected],
                        waist: state.move.map { waistOf($0, time.date, tuning) } ?? 0)
            }
            HStack(spacing: tuning.gap) {
                ForEach(titles.indices, id: \.self) { i in
                    Button { selected = i } label: {
                        Text(titles[i])
                            .font(.system(size: 14, weight: selected == i ? .semibold : .regular, design: .rounded))
                            .foregroundStyle(selected == i ? Color.primary : Color.secondary)
                            .frame(width: width, height: height).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(width: total, height: height)
        .onAppear { rest() }
        .onChange(of: tuning.gap) { _ in DispatchQueue.main.async { rest() } }
        .onChange(of: selected) { now in
            let time = Date()
            let here = state.move.map { edges($0, time, tuning) } ?? slots[now]
            let waist = state.move.map { waistOf($0, time, tuning) } ?? 0
            state.move = Move(from: here, to: slots[now], start: time, waist: waist)
        }
    }

    @ViewBuilder private func contour(_ s: Slot, waist: CGFloat) -> some View {
        let all = slots
        // The narrow areas stay where they are: only the part of the contour inside one is squeezed.
        // An area longer than the space also reaches a resting contour, so there it fades in as the contour leaves.
        let neck = tuning.neck
        let away = all.map { abs(s.left - $0.left) + abs(s.right - $0.right) }.min() ?? 0
        let fade = neck > tuning.gap ? ease(away / 40) : 1
        let pinch = tuning.style == .squeeze ? tuning.thin * fade : 0
        let shape = ContourShape(left: s.left, right: s.right, gaps: all.dropLast().map { $0.right + tuning.gap / 2 },
                                 pinch: pinch, waist: waist, radius: tuning.radius,
                                 ends: tuning.thin > 0 ? waist / tuning.thin * min(tuning.ends, tuning.thin) : 0, neck: neck)
        ZStack(alignment: .topLeading) {
            if tuning.showAreas {
                ForEach(all.dropLast().indices, id: \.self) { i in
                    Rectangle().fill(Color.orange.opacity(0.22)).frame(width: neck, height: height)
                        .offset(x: all[i].right + (tuning.gap - neck) / 2)
                }
                Color.clear
            }
            if tuning.glass {
                if #available(macOS 26.0, *) {
                    Color.clear.glassEffect(Glass.clear.tint(Color.accentColor.opacity(0.35)), in: shape)
                } else {
                    shape.fill(.ultraThinMaterial)
                }
            }
            shape.stroke(Color.accentColor, style: StrokeStyle(lineWidth: tuning.line, lineJoin: .round))
        }
        .frame(width: total, height: height)
        .allowsHitTesting(false)
    }
}

final class Settings: ObservableObject {
    @Published var mode = 0
    @Published var tuning = Tuning()
    @Published var slow = false
    @Published var stick = false
    @Published var dark = true
    var step = 1
}

struct DemoView: View {
    @StateObject private var s = Settings()
    private let clock = Timer.publish(every: 1.2, on: .main, in: .common).autoconnect()
    private var used: Tuning { var t = s.tuning; if s.slow { t.duration *= 5 }; return t }

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 24) {
                ModeRow(titles: ["Mode 1", "Mode 2", "Mode 3"], width: 80, selected: $s.mode, tuning: used)
                ModeRow(titles: ["1", "2", "3"], width: 38, selected: $s.mode, tuning: used)
            }
            .padding(.vertical, 26).frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.primary.opacity(0.05)))
            Picker("Movement", selection: $s.tuning.style) {
                ForEach(Style.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden()
            Grid(alignment: .leading, verticalSpacing: 8) {
                slider("Thinness", $s.tuning.thin, 0...0.95, "%.2f")
                slider("Squeeze area", $s.tuning.neck, 4...100, "%.0f pt")
                slider("Ends squeeze", $s.tuning.ends, 0...0.9, "%.2f")
                slider("Stretch", $s.tuning.stretch, 0...1, "%.2f")
                slider("Duration", $s.tuning.duration, 0.15...3, "%.2f s")
                slider("Space between", $s.tuning.gap, 4...40, "%.0f pt")
                slider("Roundness", $s.tuning.radius, 4...19, "%.0f pt")
                slider("Line width", $s.tuning.line, 0.5...4, "%.1f pt")
            }
            HStack(spacing: 16) {
                Toggle("Slow motion", isOn: $s.slow)
                Toggle("Stick moves it", isOn: $s.stick)
                Toggle("Glass inside", isOn: $s.tuning.glass)
                Toggle("Dark", isOn: $s.dark)
            }
            HStack(spacing: 16) {
                Toggle("Show squeeze areas", isOn: $s.tuning.showAreas)
            }
            Text("Click a mode. Simulator, not part of the app.").font(.caption).foregroundStyle(.secondary)
        }
        .padding(22).frame(width: 480)
        .preferredColorScheme(s.dark ? .dark : .light)
        .onReceive(clock) { _ in
            guard s.stick else { return }
            if s.mode + s.step > 2 || s.mode + s.step < 0 { s.step = -s.step }
            s.mode += s.step
        }
    }

    private func slider(_ name: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, _ format: String) -> some View {
        GridRow {
            Text(name)
            Slider(value: value, in: range)
            Text(String(format: format, value.wrappedValue)).monospacedDigit().frame(width: 56, alignment: .trailing)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) { NSApp.activate(ignoringOtherApps: true) }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
}

@main struct DemoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { WindowGroup("Squeeze selector") { DemoView() }.windowResizability(.contentSize) }
}
