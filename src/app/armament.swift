// The Military skin's armament display: a missile, an aircraft cannon and a bomb, symbols for whatever the aircraft
// carries (the maintainer's pictures, assets/weapons). Each shows the buttons that fire it in the profile now (or
// None), and flashes while one is held on the stick. It sends nothing.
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
            HStack(spacing: 10) {
                WeaponStation(m: m, weapon: .missile)
                WeaponStation(m: m, weapon: .gun)
                WeaponStation(m: m, weapon: .bomb)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .modifier(MilitaryCard())
    }
}

/// The three weapons, numbered as in x52_weapon_buttons.
private enum Armament: Int {
    case missile, gun, bomb
    var name: String { ["Missile", "Cannon", "Bomb"][rawValue] }
    var busyWord: String { ["AWAY", "FIRING", "AWAY"][rawValue] }
    private var file: String { ["missile", "cannon", "bomb"][rawValue] }
    private static let pictures: [NSImage?] = [Armament.missile, .gun, .bomb].map { weapon in
        Bundle.main.url(forResource: weapon.file, withExtension: "png", subdirectory: "weapons")
            .flatMap { NSImage(contentsOf: $0) }
    }
    var picture: NSImage? { Self.pictures[rawValue] }
}

/// A weapon of the armament display (numbered as in x52_weapon_buttons): the buttons that fire it now and what the
/// first one does, whether one is held, and how often they went down.
struct WeaponState: Equatable {
    var buttons: [Int] = []
    var names = ""         // of the buttons
    var action = ""        // the first button's, with its hold action
    var hold = ""
    var layer = 1          // where Buttons opens to change it
    var down = false
    var presses = 0
}

/// Reads the weapons. Which buttons fire them and what they do can only change with the profile, the stick's mode or
/// the pinkie, so that is looked up then; every other refresh reads the buttons alone.
final class ArmamentReader {
    private var asked = [-1]
    private var orders: [WeaponState] = []

    func read(revision: Int, mode: Int, shift: Bool) -> [WeaponState] {
        let now = [revision, mode, shift ? 1 : 0]
        if now != asked {
            asked = now
            orders = (0..<3).map { Self.lookUp($0, mode: mode, shift: shift) }
        }
        return orders.map { weapon in
            var weapon = weapon
            weapon.down = weapon.buttons.contains { x52_button_down(Int32($0)) != 0 }
            weapon.presses = weapon.buttons.reduce(0) { $0 + Int(x52_button_presses(Int32($1))) }
            return weapon
        }
    }

    private static func lookUp(_ weapon: Int, mode: Int, shift: Bool) -> WeaponState {
        var found = WeaponState()
        found.buttons = str(x52_weapon_buttons(Int32(weapon))).split(separator: " ").compactMap { Int($0) }
        found.names = found.buttons.map { str(x52_button_name(Int32($0))) }.joined(separator: " · ")
        guard let first = found.buttons.first else { return found }
        let mode = max(1, min(3, mode))
        // With the pinkie held, a mode without a pinkie shift still does its plain action.
        let wanted = shift && x52_button_count(Int32(mode), 1) >= 0 ? mode + 3 : mode
        let b = Int32(first)
        let layer = Int(x52_bind_layer(b, Int32(wanted)))
        found.layer = layer >= 0 ? layer : wanted
        guard layer >= 0 else { return found }
        let l = Int32(layer)
        found.action = str(x52_bind_summary(b, l))
        if x52_step_count(b, l, 1) > 0 {
            let held = str(x52_bind_label(b, l, 1))
            found.hold = "Hold: \(held.isEmpty ? "an action" : held)"
        }
        return found
    }
}

/// Since when a weapon flashes, from what the stick reports: while its button is held, and for a short tap (seen by
/// the count of presses, even between two refreshes) a moment of its own.
private final class Flash: ObservableObject {
    @Published private(set) var began: Date?
    private var last: WeaponState?
    private var run = 0
    private let least = 0.8

    func follow(_ state: WeaponState?) {
        defer { last = state }
        // The first reading, and one for other buttons (another mode, the pinkie, another profile), is where things
        // stand, not a press.
        guard let state = state, let last = last, state.buttons == last.buttons else {
            if state == nil || state?.buttons != last?.buttons { stop() }
            return
        }
        if state.presses > last.presses {
            run += 1
            began = Date()
            if !state.down { finish() }
        } else if last.down && !state.down && began != nil {
            finish()
        }
    }
    private func stop() {
        run += 1
        if began != nil { began = nil }
    }
    private func finish() {
        guard let began = began else { return }
        let this = run
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, least + began.timeIntervalSinceNow)) { [weak self] in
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
    @StateObject private var flash = Flash()
    @Environment(\.accessibilityReduceMotion) private var still

    /// What the stick reports, nil while it is not known or there is no stick.
    private var state: WeaponState? { m.connected && m.weapons.count == 3 ? m.weapons[weapon.rawValue] : nil }

    var body: some View {
        // Which buttons they are is the profile's, known with or without a stick.
        let read: WeaponState? = m.weapons.count == 3 ? m.weapons[weapon.rawValue] : nil
        let buttons: [Int] = read?.buttons ?? []
        let none = buttons.isEmpty
        let away = !m.connected
        let hot = flash.began != nil
        let held = state?.down ?? false
        // Without a stick nothing is ready, whatever the profile gives it.
        let word: String = hot ? weapon.busyWord : none ? "NONE" : away ? "NO STICK" : "READY"
        let wordColour: Color = hot || (away && !none) ? HUD.amber : none ? Color.secondary : HUD.green
        let names: String = none ? "None" : read?.names ?? ""
        let does: String = none ? "No button assigned" : read?.action ?? ""
        let hold: String = read?.hold ?? ""
        let spoken: String = "\(weapon.name): \(none ? "no button assigned" : "\(names), \(does)")" + (hold.isEmpty ? "" : ", \(hold)")
        let tip: String = spoken + (none ? "\nClick to open Buttons" : "\nClick to program this button")
        return Button { open(read) } label: {
            VStack(spacing: 3) {
                picture(none: none)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(word).font(HUD.font(11, .bold)).foregroundStyle(wordColour)
                Text(weapon.name.uppercased()).font(HUD.font(13, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(names).font(.callout.weight(.semibold)).foregroundStyle(none ? Color.secondary : Color.primary).lineLimit(1)
                    .minimumScaleFactor(0.8)
                // The line keeps its room, so no station grows when the mode changes.
                Text(hold.isEmpty ? does : "\(does) · \(hold)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            .modifier(StationFrame(hot: false))
            .overlay { if hot { flashing } }
        }
        .buttonStyle(.plain)
        .help(tip)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityValue(held ? "held" : none ? "none" : away ? "no stick" : "ready")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { open(read) }
        .onAppear { flash.follow(state) }
        .onChange(of: state) { now in flash.follow(now) }
    }

    private func open(_ weapon: WeaponState?) {
        if let weapon = weapon, let button = weapon.buttons.first {
            m.btn = button
            m.btnLayer = weapon.layer
        }
        m.open(6)
    }

    /// A weapon takes the same part of its station at any window size, so it grows and shrinks with the window.
    private func scaled<Picture: View>(_ picture: Picture) -> some View {
        GeometryReader { room in
            picture.frame(width: room.size.width * 0.68, height: room.size.height * 0.72)
                .frame(width: room.size.width, height: room.size.height)
        }
    }

    private func picture(none: Bool) -> some View {
        scaled(Group {
            if let image = weapon.picture {
                Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            } else {
                Color.clear
            }
        })
        .saturation(none ? 0 : 1)
        .opacity(none ? 0.35 : 1)
        .accessibilityHidden(true)
    }

    /// The triggered weapon flashes: an amber light over its station, on and off, a little under three times a
    /// second. With Reduce Motion it stays lit.
    @ViewBuilder private var flashing: some View {
        if still {
            light(true)
        } else {
            TimelineView(.periodic(from: flash.began ?? Date(), by: 0.18)) { beat in
                light(Int(max(0, beat.date.timeIntervalSince(flash.began ?? beat.date)) / 0.18) % 2 == 0)
            }
        }
    }
    private func light(_ on: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        return ZStack {
            if let image = weapon.picture {
                // The weapon itself lights up, in its own shape.
                VStack(spacing: 3) {
                    scaled(Image(nsImage: image).resizable().renderingMode(.template).aspectRatio(contentMode: .fit)
                        .foregroundStyle(HUD.amber.opacity(0.75))
                        .shadow(color: HUD.amber, radius: 14))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // The words' room, so the light lies on the picture.
                    wordsRoom
                }
                .padding(6)
            }
            shape.fill(HUD.amber.opacity(0.14))
            shape.strokeBorder(HUD.amber, lineWidth: 3)
        }
        .opacity(on ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
    private var wordsRoom: some View {
        VStack(spacing: 3) {
            Text(" ").font(HUD.font(11, .bold))
            Text(" ").font(HUD.font(13, .bold))
            Text(" ").font(.callout.weight(.semibold))
            Text(" ").font(.caption)
        }
        .hidden()
    }
}
