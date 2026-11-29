#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The geometry of a theme's dock, in logical pixels. The drawing is the theme's ``SurfaceRole/dockTile`` recipe.
public struct DockMetrics: Sendable, Hashable, Codable {
    /// The side of a square tile, frame included.
    public var tileSize: Double
    /// The height of the label strip on a tile, or `nil` when tiles carry no label.
    public var labelHeight: Double?
    /// Space between the tile's top edge and its label strip.
    public var labelInset: Double
    /// How much a tile grows under the pointer, as a multiple of its size (1.5 is half again), or `nil` for a dock that does not magnify.
    /// Optional in JSON; absent means `nil`. The web stylesheet scales the tile from its foot, with a transition only for a reader who has not
    /// asked for reduced motion; a target without animation or transforms ignores it.
    public var magnification: Double?

    /// Creates dock metrics.
    public init(tileSize: Double, labelHeight: Double? = nil, labelInset: Double = 0, magnification: Double? = nil) {
        self.magnification = magnification
        self.tileSize = tileSize
        self.labelHeight = labelHeight
        self.labelInset = labelInset
    }
}
