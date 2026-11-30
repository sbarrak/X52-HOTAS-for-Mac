// The photos of the stick and throttle, with the buttons numbered. The photos are not part of the app: they are
// X-Plane's own (Resources/joystick configs), or pictures of the user's in the skin's folder.
import AppKit
import SwiftUI

enum DeviceSide: Int, CaseIterable {
    case stick, throttle, throttleTop

    var title: String { ["Stick", "Throttle", "Throttle, top"][rawValue] }
    var xplaneFile: String { ["Saitek_x52pro_stick.png", "Saitek_x52pro_throttle.png", "Saitek_X52_pro_throttle_top.png"][rawValue] }
    var skinFile: String { ["stick.png", "throttle.png", "throttle-top.png"][rawValue] }
    /// The size the button places below are measured in (X-Plane's pictures).
    var size: CGSize { self == .throttleTop ? CGSize(width: 552, height: 617) : CGSize(width: 750, height: 750) }
    /// (button, x, y), where X-Plane's own X52 Pro joystick file puts each button on its picture.
    var places: [(Int, CGFloat, CGFloat)] {
        switch self {
        case .stick: return [(1, 498, 209), (15, 462, 214), (2, 449, 78), (3, 479, 72), (4, 466, 119), (5, 386, 131),
                             (20, 395, 78), (40, 418, 142), (28, 527, 56), (6, 455, 393), (9, 186, 577), (10, 153, 629),
                             (11, 215, 588), (12, 189, 640), (13, 245, 596), (14, 223, 648)]
        case .throttle: return [(7, 633, 109), (8, 644, 24), (31, 604, 209), (16, 490, 260), (44, 543, 230), (33, 374, 568),
                                (34, 334, 599), (35, 319, 545), (36, 272, 594), (37, 437, 577), (38, 393, 621)]
        case .throttleTop: return [(24, 163, 63), (17, 154, 120), (18, 170, 140), (19, 143, 138)]
        }
    }
    static func of(_ button: Int) -> DeviceSide? { allCases.first { $0.places.contains { $0.0 == button } } }
}

/// Reads each picture once. A skin's own picture is used only when it has the size of X-Plane's, or the numbers
/// would point at nothing: it is then shown without them.
enum DevicePictures {
    private static var cache: [String: NSImage?] = [:]
    private static func image(_ path: String) -> NSImage? {
        if let known = cache[path] { return known }
        let img = NSImage(contentsOfFile: path)
        cache[path] = img
        return img
    }
    static func forget() { cache = [:] }
    static func find(_ side: DeviceSide, _ m: Model) -> (image: NSImage, numbered: Bool)? {
        let own = str(x52_skins_dir()) + "/" + m.skin.folder + "/" + side.skinFile
        if let img = image(own) {
            let rep = img.representations.first
            let fits = rep.map { $0.pixelsWide * Int(side.size.height) == $0.pixelsHigh * Int(side.size.width) } ?? false
            return (img, fits)
        }
        if !m.xplane.isEmpty, let img = image(m.xplane + "/Resources/joystick configs/" + side.xplaneFile) { return (img, true) }
        return nil
    }
}

/// A photo alone, for covers and stages.
struct DevicePhoto: View {
    @ObservedObject var m: Model
    let side: DeviceSide
    var body: some View {
        if let found = DevicePictures.find(side, m) {
            Image(nsImage: found.image).resizable().aspectRatio(contentMode: .fit).accessibilityHidden(true)
        }
    }
}

/// A photo with its buttons: a point on each button, a line, and the number set a little way off. A click on a
/// number or its point chooses the button; the arrows move to the nearest button in that direction.
struct ButtonPicture: View {
    @ObservedObject var m: Model
    let side: DeviceSide
    var onPick: () -> Void = {}

    var body: some View {
        if let found = DevicePictures.find(side, m) {
            GeometryReader { g in
                let scale = min(g.size.width / side.size.width, g.size.height / side.size.height)
                let shown = CGSize(width: side.size.width * scale, height: side.size.height * scale)
                ZStack(alignment: .topLeading) {
                    Image(nsImage: found.image).resizable().frame(width: shown.width, height: shown.height)
                        .accessibilityHidden(true)
                    // Smaller numbers on a small picture, so the buttons stay in sight.
                    if found.numbered { marks(shown, scale, radius: max(8, min(11, shown.width / 40))) }
                }
                .frame(width: shown.width, height: shown.height)
                .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            .arrowKeys(left: { move(-1, 0) }, right: { move(1, 0) }, up: { move(0, -1) }, down: { move(0, 1) })
            .accessibilityLabel("\(side.title). Arrow keys choose a button.")
        } else {
            Text("No picture: choose the X-Plane folder, or use the list.")
                .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private func marks(_ shown: CGSize, _ scale: CGFloat, radius: CGFloat) -> some View {
        let anchors = side.places.map { CGPoint(x: $0.1 * scale, y: $0.2 * scale) }
        let labels = Self.place(anchors, in: shown, radius: radius)
        // Lines and points, drawn dark with a light core, so they show on the black stick and on any background.
        Canvas { context, _ in
            for (i, a) in anchors.enumerated() {
                var line = Path()
                line.move(to: a)
                line.addLine(to: labels[i])
                let chosen = side.places[i].0 == m.btn
                context.stroke(line, with: .color(.black.opacity(0.85)), lineWidth: chosen ? 5 : 3.5)
                context.stroke(line, with: .color(chosen ? Color.accentSkin(m) : .white), lineWidth: chosen ? 2.5 : 1.5)
                let dot = Path(ellipseIn: CGRect(x: a.x - 3.5, y: a.y - 3.5, width: 7, height: 7))
                context.fill(dot, with: .color(chosen ? Color.accentSkin(m) : .white))
                context.stroke(dot, with: .color(.black), lineWidth: 1.5)
            }
        }
        .frame(width: shown.width, height: shown.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        ForEach(Array(side.places.enumerated()), id: \.element.0) { i, place in
            number(place.0, radius: radius).position(labels[i])
        }
    }

    // Worked out once for each size shown.
    private static var placed: [String: [CGPoint]] = [:]
    private static func place(_ anchors: [CGPoint], in size: CGSize, radius: CGFloat) -> [CGPoint] {
        let key = "\(anchors.count) \(Int(size.width)) \(Int(size.height)) \(Int(anchors.first?.x ?? 0))"
        if let known = placed[key] { return known }
        let flat = anchors.flatMap { [Double($0.x), Double($0.y)] }
        var out = [Double](repeating: 0, count: flat.count)
        x52_callouts(flat, Int32(anchors.count), Double(size.width), Double(size.height), Double(radius), &out)
        let result = stride(from: 0, to: out.count, by: 2).map { CGPoint(x: out[$0], y: out[$0 + 1]) }
        if placed.count > 200 { placed = [:] }
        placed[key] = result
        return result
    }

    private func number(_ button: Int, radius: CGFloat) -> some View {
        let chosen = m.btn == button
        let programmed = !str(x52_bind_summary(Int32(button), Int32(m.btnLayer))).isEmpty
        return Button { m.btn = button; onPick() } label: {
            Text("\(button)")
                .font(.system(size: radius * 0.92, weight: .bold).monospacedDigit())
                .foregroundStyle(chosen ? Color.onAccentSkin(m) : .black)
                .frame(width: radius * 2, height: radius * 2)
                .background(Circle().fill(chosen ? Color.accentSkin(m) : .white))
                .overlay(Circle().strokeBorder(.black.opacity(0.85), lineWidth: 1.5))
                .overlay(alignment: .topTrailing) {
                    if programmed {
                        Circle().fill(Color.green).frame(width: 8, height: 8)
                            .overlay(Circle().strokeBorder(.black, lineWidth: 1)).offset(x: 2, y: -2)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain).insideStop()
        .help(str(x52_button_name(Int32(button))))
        .accessibilityLabel("Button \(button), \(str(x52_button_name(Int32(button))))\(programmed ? ", programmed" : "")")
    }

    private func move(_ dx: CGFloat, _ dy: CGFloat) {
        let places = side.places
        guard let a = places.first(where: { $0.0 == m.btn }) else { if let f = places.first { m.btn = f.0; onPick() }; return }
        var best: (Int, CGFloat)?
        for h in places where h.0 != a.0 {
            let along = (h.1 - a.1) * dx + (h.2 - a.2) * dy
            if along <= 0 { continue }
            let score = along + 2 * (abs((h.1 - a.1) * dy) + abs((h.2 - a.2) * dx))
            if best == nil || score < best!.1 { best = (h.0, score) }
        }
        if let b = best { m.btn = b.0; onPick() }
    }
}

/// The Buttons page's picture: which side is shown follows the chosen button (from the list, search or the stick).
struct ButtonPicturePane: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 8) {
            Picker("Side", selection: Binding(get: { m.side }, set: { m.side = $0 })) {
                ForEach(DeviceSide.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .labelsHidden().pickerStyle(.segmented).fixedSize()
            ButtonPicture(m: m, side: m.side)
            Text("Buttons without a number here are in the List.").font(.caption).foregroundStyle(.secondary)
        }
        .onChange(of: m.btn) { now in
            if !m.side.places.contains(where: { $0.0 == now }), let other = DeviceSide.of(now) { m.side = other }
        }
    }
}
