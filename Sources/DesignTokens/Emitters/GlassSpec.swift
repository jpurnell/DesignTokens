/// A glass surface's recipe resolved to plain numbers for one appearance: the tint and its alpha, the backdrop blur and colour lift, the edge
/// line, the corner and the solid colour used when transparency is reduced. Pure data with no UI framework, so an app draws the model's glass
/// from it and cannot drift from the theme.
public struct GlassSpec: Sendable, Hashable {
    /// Tint red, 0 to 255.
    public let red: UInt8
    /// Tint green, 0 to 255.
    public let green: UInt8
    /// Tint blue, 0 to 255.
    public let blue: UInt8
    /// The tint's alpha, 0 to 1 (the colour's own alpha times the reference's opacity).
    public let tintAlpha: Double
    /// Backdrop blur as a Gaussian sigma in points.
    public let blur: Double
    /// Multiplier on the backdrop's saturation (1 leaves it alone).
    public let saturation: Double
    /// Alpha of the black edge line, 0 to 1; 0 when the recipe has no edge.
    public let edgeAlpha: Double
    /// The corner radius.
    public let radius: CornerRadius
    /// The solid colour for reduced transparency.
    public let solid: ColorValue

    /// Resolves `role`'s rest recipe in `theme` for an appearance, or `nil` when the theme has no recipe for it, the recipe does not blur
    /// its backdrop, or it has no tint fill.
    public init?(theme: Theme, role: SurfaceRole, dark: Bool) {
        guard let recipe = theme.surfaces?.recipes[role]?[.rest], let blur = recipe.backdropBlur, blur > 0 else { return nil }
        func resolve(_ reference: ColourReference) -> ColorValue? {
            guard let adaptive = ColorRole(rawValue: reference.source).map({ theme.palette[$0] }) ?? theme.palette.extras[reference.source] else { return nil }
            return dark ? (adaptive.dark ?? adaptive.light) : adaptive.light
        }
        var tint: (ColorValue, Double)?
        for layer in recipe.layers {
            if case .fill(let reference) = layer, let value = resolve(reference) { tint = (value, value.alpha * reference.opacity); break }
        }
        guard let (value, alpha) = tint else { return nil }
        guard let fallback = recipe.opaqueFallback, let solid = resolve(fallback) else { return nil }
        var edge = 0.0
        if let step = recipe.edges?.top.first, let line = resolve(step.colour) { edge = line.alpha * step.colour.opacity }
        self.red = value.rgb.red
        self.green = value.rgb.green
        self.blue = value.rgb.blue
        self.tintAlpha = alpha
        self.blur = blur
        self.saturation = recipe.backdropSaturation ?? 1
        self.edgeAlpha = edge
        self.radius = recipe.radius
        self.solid = solid
    }
}

/// The flat greys the web gallery offers as backdrops, shared with the SwiftUI app so the two agree.
public enum GalleryBackdrop {
    /// Nine grey levels, black to white: steps of 32, the last of 31.
    public static let greys: [Int] = [0, 32, 64, 96, 128, 160, 192, 224, 255]
}
