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
    /// What the device fills of its picture (the rest is transparent), and where its two columns of numbers part.
    var box: CGRect {
        switch self {
        case .stick: return CGRect(x: 108, y: 13, width: 561, height: 733)
        case .throttle: return CGRect(x: 32, y: 45, width: 686, height: 648)
        case .throttleTop: return CGRect(x: 5, y: 14, width: 538, height: 600)
        }
    }
    var split: CGFloat { self == .stick ? 430 : self == .throttle ? 460 : 156 }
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

/// Something on a photo that opens a page, at a place in the picture's own pixels.
struct PhotoZone: Identifiable {
    let label: String
    let symbol: String
    let x: CGFloat
    let y: CGFloat
    let page: Int
    var id: String { "\(label) \(x) \(y)" }
}

/// A photo with its buttons: a point on each button, and its number out in a column beside the device, joined by
/// a line. A click on a number chooses the button; the arrows move to the nearest button in that direction.
struct ButtonPicture: View {
    @ObservedObject var m: Model
    let side: DeviceSide
    var zones: [PhotoZone] = []
    var onPick: () -> Void = {}
    @Environment(\.glass) private var glass
    @Environment(\.colorScheme) private var scheme
    /// Hangar: dark numbers ringed in the skin's colour, and a soft shadow under the device.
    private var hangar: Bool { m.skin.layout == "workbench" }
    private var shadowed: Bool { glass || hangar }

    var body: some View {
        if let found = DevicePictures.find(side, m) {
            GeometryReader { g in
                // Smaller numbers on a small picture. The device leaves room for them on both sides.
                let radius = max(8, min(11, g.size.width / 38))
                let gap = radius * 3.2                              // from the device to a column's middle
                let room = found.numbered ? gap + radius + 3 : 0
                let box = found.numbered ? side.box : CGRect(origin: .zero, size: side.size)
                let scale = max(0.05, min((g.size.width - 2 * room) / box.width, (g.size.height - 8) / box.height))
                let origin = CGPoint(x: g.size.width / 2 - box.midX * scale, y: g.size.height / 2 - box.midY * scale)
                ZStack(alignment: .topLeading) {
                    Image(nsImage: found.image).resizable()
                        .frame(width: side.size.width * scale, height: side.size.height * scale)
                        .shadow(color: .black.opacity(!shadowed ? 0 : hangar && scheme == .dark ? 0.45 : hangar ? 0.2 : 0.28),
                                radius: shadowed ? 16 : 0,
                                y: shadowed ? 10 : 0)
                        .offset(x: origin.x, y: origin.y)
                        .accessibilityHidden(true)
                    if found.numbered {
                        marks(g.size, anchors: side.places.map { CGPoint(x: origin.x + $0.1 * scale, y: origin.y + $0.2 * scale) },
                              left: origin.x + box.minX * scale - gap, right: origin.x + box.maxX * scale + gap,
                              split: origin.x + side.split * scale, radius: radius)
                        ForEach(zones) { zone in
                            chip(zone).position(x: origin.x + zone.x * scale, y: origin.y + zone.y * scale)
                        }
                    }
                }
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                .modifier(ClipUnlessShadowed(shadowed: shadowed))
            }
            .modifier(QuietFocus())
            .arrowKeys(left: { move(-1, 0) }, right: { move(1, 0) }, up: { move(0, -1) }, down: { move(0, 1) })
            .accessibilityLabel("\(side.title). Arrow keys choose a button.")
        } else {
            Text("No picture: choose the X-Plane folder, or use the list.")
                .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder private func marks(_ size: CGSize, anchors: [CGPoint], left: CGFloat, right: CGFloat, split: CGFloat,
                                    radius: CGFloat) -> some View {
        let labels = Self.place(anchors, left: left, right: right, split: split, height: size.height, radius: radius)
        // Lines and points, drawn dark with a light core, so they show on the black stick and on any background.
        Canvas { context, _ in
            // The chosen button's line last, on top of the others.
            let order = anchors.indices.sorted { a, _ in side.places[a].0 != m.btn }
            for i in order {
                let a = anchors[i], chosen = side.places[i].0 == m.btn
                var line = Path()
                line.move(to: a)
                line.addLine(to: labels[i])
                context.stroke(line, with: .color(.black.opacity(0.7)), lineWidth: chosen ? 4.5 : 3)
                context.stroke(line, with: .color(chosen ? Color.accentSkin(m) : .white.opacity(0.9)), lineWidth: chosen ? 2.5 : 1)
                let r: CGFloat = chosen ? 4.5 : 3
                let dot = Path(ellipseIn: CGRect(x: a.x - r, y: a.y - r, width: r * 2, height: r * 2))
                context.fill(dot, with: .color(chosen ? Color.accentSkin(m) : .white))
                context.stroke(dot, with: .color(.black.opacity(0.85)), lineWidth: 1.2)
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        ForEach(Array(side.places.enumerated()), id: \.element.0) { i, place in
            number(place.0, radius: radius).position(labels[i])
        }
    }

    private static func place(_ anchors: [CGPoint], left: CGFloat, right: CGFloat, split: CGFloat, height: CGFloat,
                              radius: CGFloat) -> [CGPoint] {
        let flat = anchors.flatMap { [Double($0.x), Double($0.y)] }
        var out = [Double](repeating: 0, count: flat.count)
        x52_callouts(flat, Int32(anchors.count), Double(left), Double(right), Double(split), Double(height), Double(radius), &out)
        return stride(from: 0, to: out.count, by: 2).map { CGPoint(x: out[$0], y: out[$0 + 1]) }
    }

    private func number(_ button: Int, radius: CGFloat) -> some View {
        let chosen = m.btn == button
        let programmed = !str(x52_bind_summary(Int32(button), Int32(m.btnLayer))).isEmpty
        // The skin's colour as it is, not deepened for a light window: the numbers bring their own ground.
        let amber = Color(hex: m.skin.accent) ?? .accentColor
        let ink: Color = hangar ? (chosen ? .black : .white) : chosen ? Color.onAccentSkin(m) : .black
        let fill: Color = hangar ? (chosen ? amber : .black.opacity(0.78)) : chosen ? Color.accentSkin(m) : .white
        return Button { m.btn = button; onPick() } label: {
            Text("\(button)")
                .font(.system(size: radius * 0.92, weight: .bold).monospacedDigit())
                .foregroundStyle(ink)
                .frame(width: radius * 2, height: radius * 2)
                .background(Circle().fill(fill))
                .overlay(Circle().strokeBorder(hangar ? amber : .black.opacity(0.85), lineWidth: 1.5))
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

    private func chip(_ zone: PhotoZone) -> some View {
        let on = m.tab == zone.page
        let cyan = Color(red: 0.36, green: 0.82, blue: 0.95)
        return Button { m.open(zone.page) } label: {
            HStack(spacing: 4) {
                Image(systemName: zone.symbol).font(.system(size: 9, weight: .semibold)).accessibilityHidden(true)
                Text(zone.label).font(.system(size: 10, weight: .semibold)).lineLimit(1)
            }
            .fixedSize()
            .foregroundStyle(on ? .black : cyan)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(on ? cyan : .black.opacity(0.72)))
            .overlay(Capsule().strokeBorder(cyan, lineWidth: 1.2))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain).insideStop()
        .help("\(zone.label): \(pageTitle(zone.page))")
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

/// What the marks on a picture say.
struct PictureKey: View {
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(Color.green).frame(width: 8, height: 8).overlay(Circle().strokeBorder(.black, lineWidth: 1))
                .accessibilityHidden(true)
            Text("Green dot: the button has an action here.")
        }
        .font(.caption).foregroundStyle(.secondary)
    }
}

/// Cut to its room, except on the glass stage, where the photo's soft shadow must not end in a straight edge.
private struct ClipUnlessShadowed: ViewModifier {
    let shadowed: Bool
    func body(content: Content) -> some View {
        if shadowed { content } else { content.clipped() }
    }
}

struct SidePicker: View {
    @ObservedObject var m: Model
    var body: some View {
        Picker("Side", selection: Binding(get: { m.side }, set: { m.side = $0 })) {
            ForEach(DeviceSide.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .labelsHidden().pickerStyle(.segmented).fixedSize()
    }
}

/// The Buttons page's picture: which side is shown follows the chosen button (from the list, search or the stick).
struct ButtonPicturePane: View {
    @ObservedObject var m: Model
    var sides = true   // false where the layout puts the side picker elsewhere
    var surface = false   // the photo on a quiet rounded surface of its own
    var body: some View {
        VStack(spacing: 8) {
            if sides { SidePicker(m: m) }
            ButtonPicture(m: m, side: m.side)
                .padding(surface ? 8 : 0)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.primary.opacity(surface ? 0.05 : 0)))
            PictureKey()
            Text("Buttons without a number here are in the List.").font(.caption).foregroundStyle(.secondary)
        }
        .onChange(of: m.btn) { now in
            if !m.side.places.contains(where: { $0.0 == now }), let other = DeviceSide.of(now) { m.side = other }
        }
    }
}
