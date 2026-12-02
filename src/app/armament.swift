// The Military skin's armament display: a missile, a machine gun and a bomb, symbols for whatever the aircraft
// carries. Each shows the buttons that fire it in the profile now (or None), and follows them as they are held on the
// stick. It sends nothing.
import AppKit
import SwiftUI

struct ArmamentPanel: View {
    @ObservedObject var m: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Armament").modifier(HUDHeading(size: 14)).foregroundStyle(HUD.green).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text(m.connected ? "MODE \(m.mode)\(m.shift ? " + PINKIE" : "")" : "NO STICK")
                    .font(HUD.font(12)).foregroundStyle(m.connected ? HUD.green : HUD.amber)
            }
            GeometryReader { space in
                let gap: CGFloat = 10
                // The gun lies across and takes the most room.
                let side = max(120, ((space.size.width - 2 * gap) * 0.29).rounded(.down))
                HStack(spacing: gap) {
                    WeaponStation(m: m, weapon: .missile).frame(width: side)
                    WeaponStation(m: m, weapon: .gun).frame(maxWidth: .infinity)
                    WeaponStation(m: m, weapon: .bomb).frame(width: side)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .modifier(MilitaryCard())
    }
}

/// The three weapons, numbered as in x52_weapon_buttons.
private enum Armament: Int {
    case missile, gun, bomb
    var name: String { ["Missile", "Machine gun", "Bomb"][rawValue] }
    var busyWord: String { ["AWAY", "FIRING", "AWAY"][rawValue] }
    /// The shortest show of a tap, and what follows it while the weapon is reloaded.
    var least: Double { self == .gun ? 0.4 : 0.6 }
    var reload: Double { self == .gun ? 0 : 0.3 }
}

/// What a button does now: in the stick's mode, with the pinkie while it is held, Any mode included.
private struct WeaponOrders {
    var action = ""
    var hold = ""
    var layer = 1          // where Buttons opens to change it

    init(_ m: Model, _ button: Int) {
        let mode = max(1, min(3, m.mode))
        // With the pinkie held, a mode without a pinkie shift still does its plain action.
        let wanted = m.shift && x52_button_count(Int32(mode), 1) >= 0 ? mode + 3 : mode
        let b = Int32(button)
        let found = Int(x52_bind_layer(b, Int32(wanted)))
        layer = found >= 0 ? found : wanted
        guard found >= 0 else { return }
        let l = Int32(found)
        action = str(x52_bind_summary(b, l))
        if x52_step_count(b, l, 1) > 0 {
            let held = str(x52_bind_label(b, l, 1))
            hold = "Hold: \(held.isEmpty ? "an action" : held)"
        }
    }
}

/// When a weapon's show began and when it is to end, from what the stick reports. A tap shorter than a refresh is
/// seen by the count of presses, and plays in full.
private final class Show: ObservableObject {
    @Published private(set) var began: Date?
    @Published private(set) var ends: Date?      // nil while the button is held
    private var last: WeaponState?
    private var run = 0

    var active: Bool { began != nil }
    /// Held or just fired: the words and the amber. (The reload that follows is not.)
    func busy(_ now: Date) -> Bool { began != nil && (ends.map { now < $0 } ?? true) }

    func follow(_ state: WeaponState?, _ weapon: Armament) {
        defer { last = state }
        // The first reading, and one for other buttons (another mode, the pinkie, another profile), is where things
        // stand, not a press.
        guard let state = state, let last = last, state.buttons == last.buttons else {
            if state?.buttons != last?.buttons || state == nil { stop() }
            return
        }
        let now = Date()
        if state.presses > last.presses {
            run += 1
            began = now
            ends = nil
            if !state.down { finish(at: now.addingTimeInterval(weapon.least), weapon) }
        } else if last.down && !state.down, let began = began {
            finish(at: max(now, began.addingTimeInterval(weapon.least)), weapon)
        }
    }
    func stop() {
        run += 1
        if began != nil { began = nil }
        if ends != nil { ends = nil }
    }
    private func finish(at end: Date, _ weapon: Armament) {
        ends = end
        let this = run
        let wait = max(0, end.timeIntervalSinceNow)
        // Two looks: when the words change back, and when all is at rest.
        DispatchQueue.main.asyncAfter(deadline: .now() + wait + 0.01) { [weak self] in
            if self?.run == this { self?.objectWillChange.send() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + wait + weapon.reload + 0.02) { [weak self] in
            if self?.run == this { self?.stop() }
        }
    }
}

private struct StationFrame: ViewModifier {
    let hot: Bool
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        content
            .padding(.horizontal, 6).padding(.vertical, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill((hot ? HUD.amber : HUD.green).opacity(hot ? 0.16 : 0.045)))
            .overlay(shape.strokeBorder(hot ? HUD.amber : HUD.green.opacity(0.3), lineWidth: hot ? 2 : 1))
            .contentShape(shape)
    }
}

private struct WeaponStation: View {
    @ObservedObject var m: Model
    let weapon: Armament
    @StateObject private var show = Show()
    @Environment(\.accessibilityReduceMotion) private var still

    /// What the stick reports, nil while it is not known or there is no stick.
    private var state: WeaponState? { m.connected && m.weapons.count == 3 ? m.weapons[weapon.rawValue] : nil }

    var body: some View {
        // Which buttons they are is the profile's, known with or without a stick.
        let buttons: [Int] = m.weapons.count == 3 ? m.weapons[weapon.rawValue].buttons : []
        let none = buttons.isEmpty
        let hot = show.busy(Date())
        let held = state?.down ?? false
        let word: String = hot ? weapon.busyWord : none ? "NONE" : "READY"
        let wordColour: Color = hot ? HUD.amber : none ? Color.secondary : HUD.green
        let names: String = none ? "None" : buttons.map { str(x52_button_name(Int32($0))) }.joined(separator: " · ")
        let orders: WeaponOrders? = buttons.first.map { WeaponOrders(m, $0) }
        let does: String = orders?.action ?? "No button assigned"
        let hold: String = orders?.hold ?? ""
        let spoken: String = "\(weapon.name): \(none ? "no button assigned" : "\(names), \(does)")" + (hold.isEmpty ? "" : ", \(hold)")
        let tip: String = spoken + (none ? "\nClick to open Buttons" : "\nClick to program this button")
        return Button { open(buttons.first, orders) } label: {
            VStack(spacing: 3) {
                picture(hot: hot)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .saturation(none ? 0 : 1)
                    .opacity(none ? 0.35 : 1)
                    .clipped()
                Text(word).font(HUD.font(11, .bold)).foregroundStyle(wordColour)
                Text(weapon.name.uppercased()).font(HUD.font(13, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(names).font(.callout.weight(.semibold)).foregroundStyle(none ? Color.secondary : Color.primary).lineLimit(1)
                    .minimumScaleFactor(0.8)
                // The line keeps its room, so no station grows when the mode changes.
                Text(hold.isEmpty ? does : "\(does) · \(hold)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            .modifier(StationFrame(hot: hot))
        }
        .buttonStyle(.plain)
        .help(tip)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityValue(held ? "held" : none ? "none" : "ready")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open(buttons.first, orders) }
        .onAppear { show.follow(state, weapon) }
        .onChange(of: state) { now in show.follow(now, weapon) }
    }

    private func open(_ button: Int?, _ orders: WeaponOrders?) {
        if let button = button, let orders = orders {
            m.btn = button
            m.btnLayer = orders.layer
        }
        m.open(6)
    }

    @ViewBuilder private func picture(hot: Bool) -> some View {
        // The gun is still as soon as it stops; missile and bomb also move while they are reloaded.
        let moving = !still && (weapon == .gun ? hot : show.active)
        if moving {
            TimelineView(.animation) { clock in drawing(at: clock.date) }
        } else {
            drawing(at: nil)
        }
    }

    /// The weapon at a moment of its show; nil: at rest. Missile and bomb leave (up, or down), stay away until the
    /// button is let go, and slide back from the other side.
    private func moment(_ now: Date?) -> (gone: Double, clock: Double?) {
        var gone = 0.0                 // how far it has left, in station heights; negative: on its way back
        var clock: Double?             // runs while it fires
        if let now = now, let began = show.began {
            if let ends = show.ends, now >= ends {
                let back = min(1, now.timeIntervalSince(ends) / max(0.01, weapon.reload))
                gone = -(1 - back) * (1 - back)
            } else {
                let t = min(1, max(0, now.timeIntervalSince(began) / 0.45))
                gone = t * t * 1.25
                clock = now.timeIntervalSinceReferenceDate
            }
        }
        return (gone, clock)
    }

    @ViewBuilder private func drawing(at now: Date?) -> some View {
        let (gone, clock) = moment(now)
        switch weapon {
        case .missile: MissileDrawing(rise: gone, flame: clock)
        case .gun: GunDrawing(firing: clock)
        case .bomb: BombDrawing(drop: gone)
        }
    }
}

// MARK: - Drawings

/// A bomb hanging from its rack. `drop`: how far it has fallen, in station heights (negative: above, coming back).
private struct BombDrawing: View {
    let drop: Double
    var body: some View {
        Canvas { context, size in
            let height = size.height * 0.78, wide = min(size.width * 0.34, height * 0.36)
            let x = size.width / 2, top = size.height * 0.14 + drop * size.height
            // The rack and its two hooks stay where they are.
            context.fill(Path(CGRect(x: x - wide * 1.2, y: 1, width: wide * 2.4, height: 4)), with: .color(HUD.green.opacity(0.55)))
            for side in [-1.0, 1.0] {
                context.fill(Path(CGRect(x: x + side * wide * 0.35 - 1, y: 4, width: 2, height: size.height * 0.1)),
                             with: .color(HUD.green.opacity(0.4)))
            }
            func point(_ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: x + dx * wide, y: top + dy * height) }
            // Nose down: the fins and their ring are at the top.
            let fin = Color(red: 0.36, green: 0.42, blue: 0.28)
            for side in [-1.0, 1.0] {
                var p = Path()
                p.addLines([point(side * 0.16, 0.24), point(side * 0.72, 0.03), point(side * 0.72, 0.2), point(side * 0.24, 0.36)])
                p.closeSubpath()
                context.fill(p, with: .color(fin))
            }
            context.fill(Path(CGRect(x: x - wide * 0.74, y: top, width: wide * 1.48, height: height * 0.045)), with: .color(fin))
            context.fill(Path(CGRect(x: x - wide * 0.05, y: top, width: wide * 0.1, height: height * 0.28)), with: .color(fin))
            var body = Path()
            body.move(to: point(-0.16, 0.22))
            body.addLine(to: point(0.16, 0.22))
            body.addCurve(to: point(0, 1), control1: point(0.68, 0.46), control2: point(0.62, 0.9))
            body.addCurve(to: point(-0.16, 0.22), control1: point(-0.62, 0.9), control2: point(-0.68, 0.46))
            context.fill(body, with: .linearGradient(
                Gradient(colors: [Color(red: 0.2, green: 0.24, blue: 0.14), Color(red: 0.56, green: 0.62, blue: 0.4), Color(red: 0.17, green: 0.2, blue: 0.12)]),
                startPoint: point(-0.55, 0.5), endPoint: point(0.55, 0.5)))
            var band = context
            band.clip(to: body)
            band.fill(Path(CGRect(x: x - wide, y: top + height * 0.79, width: 2 * wide, height: height * 0.045)), with: .color(HUD.amber))
            if drop > 0.01 {   // lines of the air it falls through
                for i in -1...1 {
                    context.fill(Path(CGRect(x: x + Double(i) * wide * 0.45, y: top - height * (0.3 - 0.07 * Double(abs(i))), width: 1.5, height: height * 0.22)),
                                 with: .color(.white.opacity(0.45)))
                }
            }
        }
    }
}

/// A missile standing on its rail. `rise`: how far it has travelled, in station heights (negative: below, coming
/// back). `flame`: a clock for the exhaust while it burns.
private struct MissileDrawing: View {
    let rise: Double
    let flame: Double?
    var body: some View {
        Canvas { context, size in
            let height = size.height * 0.94, wide = min(size.width * 0.2, height * 0.13)
            let x = size.width / 2, top = size.height * 0.03 - rise * size.height
            // The rail and its two shoes stay where they are.
            for side in [-1.0, 1.0] {
                context.fill(Path(CGRect(x: x + side * wide * 1.9 - 1, y: size.height * 0.12, width: 2, height: size.height * 0.86)),
                             with: .color(HUD.green.opacity(0.35)))
            }
            context.fill(Path(CGRect(x: x - wide * 1.9, y: size.height - 3, width: wide * 3.8, height: 3)),
                         with: .color(HUD.green.opacity(0.55)))
            func point(_ dx: Double, _ dy: Double) -> CGPoint { CGPoint(x: x + dx * wide, y: top + dy * height) }
            func shape(_ points: [CGPoint]) -> Path {
                var p = Path()
                p.addLines(points)
                p.closeSubpath()
                return p
            }
            if let flame = flame {
                let flicker = 0.8 + 0.2 * sin(flame * 47) + 0.1 * sin(flame * 83)
                let tongues: [(Color, Double, Double)] = [(HUD.red, 0.75, 0.34), (HUD.amber, 0.5, 0.25), (.white, 0.26, 0.13)]
                for (colour, w, long) in tongues {
                    context.fill(shape([point(-w, 0.9), point(w, 0.9), point(0, 0.9 + long * flicker)]), with: .color(colour.opacity(0.92)))
                }
                for i in 0..<5 {   // smoke puffs falling behind
                    let phase = (flame * 2.4 + Double(i) * 0.2).truncatingRemainder(dividingBy: 1)
                    let r = wide * (0.35 + phase)
                    let at = point(sin(Double(i) * 2.1) * 0.7 * phase, 1.04 + phase * 0.45)
                    context.fill(Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: 2 * r, height: 2 * r)),
                                 with: .color(.white.opacity(0.28 * (1 - phase))))
                }
            }
            let fin = Color(red: 0.36, green: 0.42, blue: 0.28)
            for side in [-1.0, 1.0] {
                context.fill(shape([point(side * 0.45, 0.25), point(side * 1.25, 0.36), point(side * 1.25, 0.40), point(side * 0.45, 0.39)]), with: .color(fin))
                context.fill(shape([point(side * 0.45, 0.68), point(side * 1.6, 0.86), point(side * 1.6, 0.91), point(side * 0.45, 0.88)]), with: .color(fin))
            }
            var body = Path()
            body.move(to: point(0, 0))
            body.addQuadCurve(to: point(0.5, 0.19), control: point(0.47, 0.06))
            body.addLine(to: point(0.5, 0.9))
            body.addLine(to: point(-0.5, 0.9))
            body.addLine(to: point(-0.5, 0.19))
            body.addQuadCurve(to: point(0, 0), control: point(-0.47, 0.06))
            context.fill(body, with: .linearGradient(
                Gradient(colors: [Color(white: 0.48), Color(red: 0.9, green: 0.9, blue: 0.84), Color(white: 0.4)]),
                startPoint: point(-0.5, 0.5), endPoint: point(0.5, 0.5)))
            var nose = context
            nose.clip(to: body)
            nose.fill(Path(CGRect(x: x - wide, y: top, width: 2 * wide, height: height * 0.12)), with: .color(Color(red: 0.2, green: 0.22, blue: 0.17)))
            nose.fill(Path(CGRect(x: x - wide, y: top + height * 0.2, width: 2 * wide, height: height * 0.028)), with: .color(HUD.amber))
            nose.fill(Path(CGRect(x: x - wide, y: top + height * 0.58, width: 2 * wide, height: height * 0.018)), with: .color(HUD.red))
            context.fill(shape([point(-0.32, 0.9), point(0.32, 0.9), point(0.4, 0.93), point(-0.4, 0.93)]), with: .color(Color(white: 0.25)))
        }
    }
}

/// A belt-fed machine gun seen from the side, muzzle to the right, drawn in a box of 240 by 100. `firing`: a clock
/// for the flash, the tracers and the moving belt; nil at rest.
private struct GunDrawing: View {
    let firing: Double?
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 240, size.height / 100)
            context.translateBy(x: (size.width - 240 * scale) / 2, y: (size.height - 100 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            // A sight's reticle behind the gun.
            let reticle = HUD.green.opacity(firing == nil ? 0.16 : 0.3)
            for r in [26.0, 44.0] {
                context.stroke(Path(ellipseIn: CGRect(x: 120 - r, y: 46 - r, width: 2 * r, height: 2 * r)), with: .color(reticle), lineWidth: 1)
            }
            context.fill(Path(CGRect(x: 4, y: 45.5, width: 232, height: 1)), with: .color(reticle))
            context.fill(Path(CGRect(x: 119.5, y: 0, width: 1, height: 92)), with: .color(reticle))

            let kick = firing.map { Int($0 * 22) % 2 == 0 ? -2.5 : 0.0 } ?? 0
            var gun = context
            gun.translateBy(x: kick, y: 0)
            let steel = Color(red: 0.62, green: 0.66, blue: 0.58), dark = Color(red: 0.3, green: 0.34, blue: 0.27)
            func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ colour: Color, round: Double = 1.5) {
                gun.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: round), with: .color(colour))
            }
            func shape(_ points: [(Double, Double)], _ colour: Color) {
                var p = Path()
                p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                p.closeSubpath()
                gun.fill(p, with: .color(colour))
            }
            // Tripod, stock and grip.
            shape([(104, 56), (82, 94), (89, 94), (110, 58)], dark)
            shape([(112, 56), (134, 94), (141, 94), (119, 56)], dark)
            box(76, 92, 20, 3, steel)
            box(128, 92, 20, 3, steel)
            shape([(46, 36), (14, 33), (14, 62), (24, 62), (34, 49), (46, 48)], dark)
            box(11, 32, 5, 31, steel)
            shape([(66, 54), (57, 76), (67, 79), (78, 55)], dark)
            // Receiver, feed cover and rear sight.
            box(44, 32, 86, 24, steel, round: 3)
            box(56, 26, 54, 8, dark)
            box(50, 22, 6, 11, steel)
            box(52, 40, 70, 2, dark)
            // Barrel in its jacket with cooling holes, front sight and muzzle.
            box(130, 38, 62, 13, dark)
            for i in 0..<7 { gun.fill(Path(ellipseIn: CGRect(x: 135 + Double(i) * 8, y: 41.5, width: 5, height: 6)), with: .color(.black.opacity(0.75))) }
            box(192, 41, 18, 7, steel)
            box(186, 30, 3, 9, steel)
            box(208, 39, 8, 11, dark)
            // Ammunition box and the belt of rounds up into the feed.
            box(80, 62, 30, 24, dark, round: 3)
            box(83, 66, 24, 2, steel.opacity(0.5))
            let shift = firing.map { ($0 * 9).truncatingRemainder(dividingBy: 1) } ?? 0
            for i in 0..<6 {
                let t = (Double(i) + shift) / 6
                let x = 100 + sin(t * .pi) * 22 - t * 12, y = 66 - t * 36
                box(x - 6, y, 12, 3.6, HUD.amber.opacity(0.95), round: 1.8)
                box(x + 6, y + 0.6, 4, 2.4, Color(red: 0.8, green: 0.45, blue: 0.25), round: 1.2)
            }
            guard let t = firing else { return }
            if Int(t * 18) % 3 != 2 {
                let big = Int(t * 18) % 3 == 0 ? 1.0 : 0.72
                let rings: [(Color, Double)] = [(HUD.red, 24), (HUD.amber, 17), (.white, 9)]
                for (colour, reach) in rings {
                    var star = Path()
                    for k in 0..<14 {
                        let angle = Double(k) / 14 * 2 * .pi, far = reach * big * (k % 2 == 0 ? 1 : 0.4)
                        let p = CGPoint(x: 218 + cos(angle) * far * 1.15, y: 44.5 + sin(angle) * far * 0.7)
                        if k == 0 { star.move(to: p) } else { star.addLine(to: p) }
                    }
                    star.closeSubpath()
                    context.fill(star, with: .color(colour.opacity(0.95)))
                }
            }
            for i in 0..<3 {   // tracers leaving to the right
                let p = (t * 3.1 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                context.fill(Path(CGRect(x: 222 + p * 70, y: 42 + Double(i - 1) * p * 9, width: 16, height: 2)), with: .color(HUD.amber.opacity(1 - p * 0.6)))
            }
            for i in 0..<3 {   // empty cases thrown out below
                let p = (t * 2.3 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                context.fill(Path(roundedRect: CGRect(x: 66 - p * 30, y: 58 + p * p * 36, width: 6, height: 2.6), cornerRadius: 1), with: .color(HUD.amber.opacity(1 - p)))
            }
        }
    }
}
