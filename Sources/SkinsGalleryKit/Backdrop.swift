#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SwiftUI

/// What sits behind the glass in the gallery app.
public enum GlassBackdropKind: Equatable {
    /// A flat grey, 0 to 255.
    case grey(Int)
    /// A colour field: a diagonal gradient with two soft colour spots.
    case colour
    /// A detailed backdrop: a 4 pt checker with diagonal stripes over it, so blur and refraction show.
    case detail
    /// A picture the owner chose. It is held in memory only; nothing copies or remembers it.
    case picture(NSImage)
}

/// Draws a backdrop at the size it is given.
@available(macOS 14.0, *)
public struct BackdropView: View {
    let kind: GlassBackdropKind

    /// Creates the view.
    public init(_ kind: GlassBackdropKind) { self.kind = kind }

    /// The view's content.

    public var body: some View {
        switch kind {
        case .grey(let level):
            Color(.sRGB, white: Double(min(max(level, 0), 255)) / 255, opacity: 1)
        case .colour:
            ZStack {
                LinearGradient(colors: [Color(red: 0.16, green: 0.36, blue: 0.82), Color(red: 0.93, green: 0.45, blue: 0.20)], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(red: 0.2, green: 0.8, blue: 0.5), .clear], center: .init(x: 0.25, y: 0.7), startRadius: 0, endRadius: 140)
                RadialGradient(colors: [Color(red: 0.95, green: 0.85, blue: 0.2), .clear], center: .init(x: 0.8, y: 0.25), startRadius: 0, endRadius: 120)
            }
        case .detail:
            Canvas { context, size in
                let cell: CGFloat = 4
                var row = 0
                for y in stride(from: CGFloat(0), to: size.height, by: cell) {
                    var column = 0
                    for x in stride(from: CGFloat(0), to: size.width, by: cell) {
                        if (row + column) % 2 == 0 { context.fill(Path(CGRect(x: x, y: y, width: cell, height: cell)), with: .color(.black.opacity(0.85))) }
                        column += 1
                    }
                    row += 1
                }
                var x: CGFloat = -size.height
                while x < size.width {
                    var stripe = Path()
                    stripe.move(to: CGPoint(x: x, y: size.height))
                    stripe.addLine(to: CGPoint(x: x + 6, y: size.height))
                    stripe.addLine(to: CGPoint(x: x + 6 + size.height, y: 0))
                    stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                    context.fill(stripe, with: .color(Color(red: 0.95, green: 0.7, blue: 0.2).opacity(0.7)))
                    x += 24
                }
            }
            .background(Color.white)
        case .picture(let image):
            Image(nsImage: image).resizable().scaledToFill()
        }
    }
}
#endif
