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

    /// How solid a dark panel is at what the See-through slider leaves (`cover`, 1 to 0.3). Towards the clear end it
    /// thins more slowly, to 0.55 at the most see-through, so grey words stay readable over the camouflage's beige.
    static func opacity(_ cover: Double) -> Double {
        cover >= 0.7 ? cover : 0.55 + max(0, cover - 0.3) * 0.375
    }

    /// The surface of a panel: dark, and as see-through as `cover` leaves it.
    static func surface(_ cover: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(panel.opacity(opacity(cover)))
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

/// The camouflage behind every page: the project's picture (assets/military-camouflage-background.png), filling the
/// window, under a light dark wash. Without the picture the ground is plain dark green.
struct CamoBackground: View {
    var body: some View {
        Color(red: 0.14, green: 0.18, blue: 0.09)
            .overlay {
                if let picture = Self.picture {
                    Image(nsImage: picture).resizable().aspectRatio(contentMode: .fill)
                }
            }
            .clipped()
            .overlay(Color.black.opacity(0.14))
            .allowsHitTesting(false).accessibilityHidden(true)
    }

    private static let picture = Bundle.main.url(forResource: "military-camouflage-background", withExtension: "png")
        .flatMap { NSImage(contentsOf: $0) }
}
