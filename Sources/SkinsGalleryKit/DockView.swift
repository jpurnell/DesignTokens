#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI

/// The numbers of a dock drawn from a theme's ``DockMetrics``, the same ones the web stylesheet uses: a shelf padding of a sixth of a tile, a
/// gap of a twelfth, and a hovered tile scaled by the magnification from its foot.
struct DockGeometry: Equatable {
    let metrics: DockMetrics
    let tiles: Int

    /// The scale of a tile: the magnification when hovered and it is a real enlargement, else 1.
    static func scale(hovered: Bool, magnification: Double?) -> Double {
        guard hovered, let magnification, magnification.isFinite, magnification > 1 else { return 1 }
        return magnification
    }

    var padding: Double { metrics.tileSize / 6 }
    var gap: Double { metrics.tileSize / 12 }

    /// The shelf at rest: its tiles, the gaps between them and its padding.
    var shelf: CGSize {
        let count = Double(max(0, tiles))
        let gaps = max(0, count - 1)
        return CGSize(width: count * metrics.tileSize + gaps * gap + 2 * padding, height: metrics.tileSize + 2 * padding)
    }

    /// Room above the shelf for a hovered tile grown from its foot.
    var headroom: Double { metrics.tileSize * (DockGeometry.scale(hovered: true, magnification: metrics.magnification) - 1) }

    /// The shelf and the headroom above it.
    var total: CGSize { CGSize(width: shelf.width, height: shelf.height + headroom) }
}

/// A theme's dock: the shelf, a tile for each of its icons, and the pointer's tile magnified from its foot. Drawn only for a theme that has
/// dock metrics and icons.
@available(macOS 14.0, *)
public struct DockView: View {
    let theme: Theme
    @State private var hovered: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates the dock; `hovered` is the tile the pointer starts on, which a still picture or a test uses to show the magnified state.
    public init(theme: Theme, hovered: Int? = nil) {
        self.theme = theme
        _hovered = State(initialValue: hovered)
    }

    private var icons: [Icon] { theme.icons?.icons ?? [] }

    private func tile(_ icon: Icon, index: Int, metrics: DockMetrics) -> some View {
        let side = CGFloat(metrics.tileSize)
        let recipe = theme.surfaces?.recipes[.dockTile]?[.rest]
        let framed = !(recipe?.layers.isEmpty ?? true) || recipe?.edges != nil
        let label = theme.surfaces?.recipes[.dockLabel]?[.rest]
        let scale = DockGeometry.scale(hovered: hovered == index, magnification: metrics.magnification)
        return ZStack(alignment: .top) {
            if let recipe, framed {
                RecipeSurface(recipe: recipe, theme: theme, dark: false, size: CGSize(width: side, height: side), backdrop: nil)
            }
            IconView(icon: icon, side: framed ? side - 16 : side)
                .frame(width: side, height: side)
            if let height = metrics.labelHeight, let label {
                RecipeSurface(recipe: label, theme: theme, dark: false, size: CGSize(width: side, height: CGFloat(height)), backdrop: nil)
                    .overlay {
                        Text(icon.name).font(ThemeFont.font(for: theme.structure.type.label, size: max(6, height - 3))).lineLimit(1).minimumScaleFactor(0.6)
                            .foregroundStyle(SkinColours(theme: theme, dark: false).color(label.ink))
                    }
                    .offset(y: CGFloat(metrics.labelInset))
            }
        }
        .frame(width: side, height: side)
        .contentShape(Rectangle())
        .onHover { inside in
            if inside { hovered = index } else if hovered == index { hovered = nil }
        }
        .scaleEffect(scale, anchor: .bottom)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: hovered)
        .zIndex(hovered == index ? 1 : 0)
    }

    /// The view's content.
    public var body: some View {
        if let metrics = theme.dock, !icons.isEmpty {
            let geometry = DockGeometry(metrics: metrics, tiles: icons.count)
            ZStack(alignment: .bottomLeading) {
                if let shelf = theme.surfaces?.recipes[.dockShelf]?[.rest] {
                    RecipeSurface(recipe: shelf, theme: theme, dark: false, size: geometry.shelf, backdrop: nil)
                }
                HStack(alignment: .bottom, spacing: CGFloat(geometry.gap)) {
                    ForEach(Array(icons.enumerated()), id: \.offset) { index, icon in tile(icon, index: index, metrics: metrics) }
                }
                .padding(CGFloat(geometry.padding))
            }
            .frame(width: geometry.total.width, height: geometry.total.height, alignment: .bottomLeading)
        }
    }
}
#endif
