// The Military skin's look: camouflage behind the pages, and head-up display colours, lettering and panels.
import AppKit
import SwiftUI

enum HUD {
    /// The Military skin is in use (set by applySkin), for the helpers that are not handed the model.
    static var on = false
    static let green = Color(red: 0.49, green: 0.97, blue: 0.48)
    static let amber = Color(red: 1.0, green: 0.72, blue: 0.25)
    static let red = Color(red: 1.0, green: 0.36, blue: 0.3)
    static let panel = Color(red: 0.035, green: 0.065, blue: 0.04)
    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

/// A panel's edge as on a head-up display: a thin line, and brighter brackets on the corners.
struct HUDBrackets: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: HUD.radius, style: .continuous).strokeBorder(HUD.green.opacity(0.28))
            Corners().stroke(HUD.green.opacity(0.9), lineWidth: 2)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
    private struct Corners: Shape {
        func path(in r: CGRect) -> Path {
            let r = r.insetBy(dx: 1, dy: 1), long = min(11, min(r.width, r.height) / 3)
            var p = Path()
            for (x, dx) in [(r.minX, long), (r.maxX, -long)] {
                for (y, dy) in [(r.minY, long), (r.maxY, -long)] {
                    p.move(to: CGPoint(x: x + dx, y: y))
                    p.addLine(to: CGPoint(x: x, y: y))
                    p.addLine(to: CGPoint(x: x, y: y + dy))
                }
            }
            return p
        }
    }
}

extension HUD {
    static let radius: CGFloat = 5

    /// The surface of a panel: dark, and as see-through as `cover` leaves it.
    static func surface(_ cover: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(panel.opacity(cover))
            HUDBrackets()
        }
    }
}

/// A heading: capitals in the display's lettering in the Military skin, as given elsewhere.
struct HUDHeading: ViewModifier {
    var size: CGFloat = 13
    var usual: Font = .headline
    func body(content: Content) -> some View {
        if HUD.on { content.font(HUD.font(size)).textCase(.uppercase) } else { content.font(usual) }
    }
}

/// Camouflage in dark green, olive and beige under a dark wash. It is drawn once, from a fixed pattern, so it is the
/// same at every start and costs nothing while the stick moves.
struct CamoBackground: View {
    var body: some View {
        Color.clear
            .overlay(Image(nsImage: Self.picture).resizable().aspectRatio(contentMode: .fill))
            .clipped()
            .overlay(Color.black.opacity(0.28))
            .allowsHitTesting(false).accessibilityHidden(true)
    }

    private static let picture: NSImage = {
        let size = NSSize(width: 1600, height: 1100)
        let darkGreen = NSColor(srgbRed: 0.14, green: 0.21, blue: 0.11, alpha: 1)
        let olive = NSColor(srgbRed: 0.36, green: 0.38, blue: 0.18, alpha: 1)
        let beige = NSColor(srgbRed: 0.68, green: 0.61, blue: 0.43, alpha: 1)
        let deep = NSColor(srgbRed: 0.07, green: 0.11, blue: 0.065, alpha: 1)
        var seed: UInt64 = 0x5852_3532
        func random(_ low: CGFloat, _ high: CGFloat) -> CGFloat {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return low + (high - low) * CGFloat(seed >> 40) / CGFloat(1 << 24)
        }
        // An irregular patch: points around a centre at uneven distances, wider than tall, joined by curves.
        func patch(_ centre: CGPoint, _ radius: CGFloat) -> NSBezierPath {
            let count = 11
            let points = (0..<count).map { i -> CGPoint in
                let angle = CGFloat(i) / CGFloat(count) * 2 * .pi, far = radius * random(0.45, 1.35)
                return CGPoint(x: centre.x + cos(angle) * far * 1.5, y: centre.y + sin(angle) * far * 0.8)
            }
            func middle(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
            let path = NSBezierPath()
            path.move(to: middle(points[count - 1], points[0]))
            for i in 0..<count {
                let from = path.currentPoint, via = points[i], to = middle(points[i], points[(i + 1) % count])
                path.curve(to: to,
                           controlPoint1: CGPoint(x: from.x + (via.x - from.x) * 0.85, y: from.y + (via.y - from.y) * 0.85),
                           controlPoint2: CGPoint(x: to.x + (via.x - to.x) * 0.85, y: to.y + (via.y - to.y) * 0.85))
            }
            path.close()
            return path
        }
        // The patches are made first and the picture draws them, so a redraw gives the same picture.
        var patches: [(NSColor, NSBezierPath)] = []
        for (colour, columns, rows, radius) in [(olive, 6, 5, CGFloat(105)), (deep, 5, 4, 80), (beige, 5, 4, 66), (darkGreen, 6, 5, 48)] {
            for row in 0..<rows {
                for column in 0..<columns {
                    let cell = CGSize(width: size.width / CGFloat(columns), height: size.height / CGFloat(rows))
                    let centre = CGPoint(x: (CGFloat(column) + random(0, 1)) * cell.width,
                                         y: (CGFloat(row) + random(0, 1)) * cell.height)
                    patches.append((colour, patch(centre, radius * random(0.7, 1.25))))
                }
            }
        }
        return NSImage(size: size, flipped: false) { rect in
            darkGreen.setFill()
            rect.fill()
            for (colour, path) in patches {
                colour.setFill()
                path.fill()
            }
            return true
        }
    }()
}
