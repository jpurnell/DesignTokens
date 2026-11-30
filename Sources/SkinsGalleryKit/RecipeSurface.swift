#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import SwiftUI

/// The backdrop a translucent recipe blurs: what it is, how big the stage is and where this surface sits in it (top-left, in points).
public struct RecipeBackdrop {
    /// The backdrop.
    public var kind: GlassBackdropKind
    /// The stage's size.
    public var stage: CGSize
    /// Where the surface's top-left corner sits in the stage.
    public var origin: CGPoint

    /// Creates a backdrop context.
    public init(kind: GlassBackdropKind, stage: CGSize, origin: CGPoint) {
        self.kind = kind
        self.stage = stage
        self.origin = origin
    }
}

/// Resolves a theme's colour references for one appearance.
struct SkinColours {
    let theme: Theme
    let dark: Bool

    func value(_ reference: ColourReference) -> ColorValue? {
        guard let adaptive = ColorRole(rawValue: reference.source).map({ theme.palette[$0] }) ?? theme.palette.extras[reference.source] else { return nil }
        return dark ? (adaptive.dark ?? adaptive.light) : adaptive.light
    }

    func color(_ reference: ColourReference) -> Color {
        guard let v = value(reference) else { return .clear }
        return Color(.sRGB, red: Double(v.rgb.red) / 255, green: Double(v.rgb.green) / 255, blue: Double(v.rgb.blue) / 255, opacity: v.alpha * reference.opacity)
    }
}

/// One recipe of a theme drawn in SwiftUI: its layers (flat colours, gradients, repeating patterns, shadows, the gloss inset), its per-side
/// edge stripes, its corner, and, for glass, the backdrop blurred, lifted and tinted. A pulse is not animated here, and a shadow's spread is
/// not drawn.
@available(macOS 14.0, *)
public struct RecipeSurface: View {
    let recipe: SurfaceRecipe
    let theme: Theme
    let dark: Bool
    let size: CGSize
    let backdrop: RecipeBackdrop?
    let label: String?

    /// Creates a surface of `size` for `recipe`; `backdrop` is what a translucent recipe blurs (without it a translucent recipe draws its
    /// opaque fallback, as a reader who reduces transparency would see).
    public init(recipe: SurfaceRecipe, theme: Theme, dark: Bool, size: CGSize, backdrop: RecipeBackdrop? = nil, label: String? = nil) {
        self.recipe = recipe
        self.theme = theme
        self.dark = dark
        self.size = size
        self.backdrop = backdrop
        self.label = label
    }

    /// A sensible size to show a role at.
    public static func defaultSize(for role: SurfaceRole) -> CGSize {
        switch role {
        case .window, .desktop: CGSize(width: 240, height: 120)
        case .panel: CGSize(width: 240, height: 110)
        case .titleBar: CGSize(width: 240, height: 22)
        case .titleStripes: CGSize(width: 240, height: 18)
        case .menuBar: CGSize(width: 320, height: 22)
        case .menu: CGSize(width: 160, height: 110)
        case .menuItem, .selection: CGSize(width: 160, height: 19)
        case .menuTitle, .menuBarItem: CGSize(width: 70, height: 22)
        case .menuSeparator: CGSize(width: 160, height: 3)
        case .menuArrow: CGSize(width: 10, height: 10)
        case .dockShelf: CGSize(width: 260, height: 56)
        case .dockTile: CGSize(width: 56, height: 56)
        case .dockLabel: CGSize(width: 56, height: 14)
        case .scrollBar, .scrollTrack: CGSize(width: 14, height: 120)
        case .scrollThumb: CGSize(width: 14, height: 50)
        case .scrollGrip: CGSize(width: 14, height: 8)
        case .scrollArrowStart, .scrollArrowEnd, .windowBox, .windowBoxZoom, .windowBoxMinimize: CGSize(width: 14, height: 14)
        case .field: CGSize(width: 140, height: 22)
        case .button, .buttonDefault: CGSize(width: 110, height: 28)
        }
    }

    /// The start and end of a CSS linear gradient (180 degrees runs top to bottom) across a box, as unit points.
    static func gradientPoints(angleDegrees: Double, size: CGSize) -> (start: UnitPoint, end: UnitPoint) {
        let radians = angleDegrees * .pi / 180
        let dx = sin(radians)
        let dy = -cos(radians)
        let length = abs(size.width * dx) + abs(size.height * dy)
        guard size.width > 0, size.height > 0 else { return (.top, .bottom) }
        let cx = size.width / 2
        let cy = size.height / 2
        return (UnitPoint(x: (cx - dx * length / 2) / size.width, y: (cy - dy * length / 2) / size.height),
                UnitPoint(x: (cx + dx * length / 2) / size.width, y: (cy + dy * length / 2) / size.height))
    }

    private var colours: SkinColours { SkinColours(theme: theme, dark: dark) }

    private var parentRadius: Double {
        if case .uniform(let value)? = theme.surfaces?.recipes[.panel]?[.rest]?.radius { return value }
        return 0
    }

    private func shape(for radius: CornerRadius?) -> AnyInsettableShape {
        switch radius ?? recipe.radius {
        case .capsule: AnyInsettableShape(Capsule())
        case .uniform(let value): AnyInsettableShape(RoundedRectangle(cornerRadius: value, style: .continuous))
        case .concentric(let inset): AnyInsettableShape(RoundedRectangle(cornerRadius: max(0, parentRadius - inset), style: .continuous))
        }
    }

    private func gradient(_ spec: GradientSpec, in box: CGSize) -> some View {
        let stops = spec.stops.map { Gradient.Stop(color: colours.color($0.colour), location: $0.position) }
        return Group {
            switch spec.kind {
            case .linear:
                let points = Self.gradientPoints(angleDegrees: spec.angleDegrees, size: box)
                Rectangle().fill(LinearGradient(stops: stops, startPoint: points.start, endPoint: points.end))
            case .radial:
                Rectangle().fill(RadialGradient(stops: stops, center: .center, startRadius: 0, endRadius: max(box.width, box.height) / 2))
            }
        }
    }

    private func pattern(_ spec: PatternSpec) -> some View {
        Canvas { context, canvasSize in
            guard spec.width > 0, spec.height > 0 else { return }
            for y in stride(from: CGFloat(0), to: canvasSize.height, by: CGFloat(spec.height)) {
                for x in stride(from: CGFloat(0), to: canvasSize.width, by: CGFloat(spec.width)) {
                    for cellRow in 0..<spec.height {
                        for cellColumn in 0..<spec.width {
                            let index = cellRow * spec.width + cellColumn
                            guard spec.cells.indices.contains(index) else { continue }
                            context.fill(Path(CGRect(x: x + CGFloat(cellColumn), y: y + CGFloat(cellRow), width: 1, height: 1)), with: .color(colours.color(spec.cells[index])))
                        }
                    }
                }
            }
        }
    }

    private func insetShadow(_ layer: ShadowLayer, shape outline: AnyInsettableShape) -> some View {
        let spec = layer.shadow
        return Rectangle().fill(colours.color(spec.colour))
            .mask {
                Rectangle().overlay { outline.offset(x: spec.x, y: spec.y).blendMode(.destinationOut) }.compositingGroup()
            }
            .blur(radius: spec.radius / 2)
    }

    @ViewBuilder
    private func layerView(_ layer: SurfaceLayer, outline: AnyInsettableShape) -> some View {
        switch layer {
        case .fill(let reference): colours.color(reference)
        case .gradient(let spec): gradient(spec, in: size)
        case .pattern(let spec): pattern(spec)
        case .shadow(let shadow): if shadow.inset { insetShadow(shadow, shape: outline) }
        case .inset(let by, let height, let radius, let paint):
            let width = max(0, size.width - by.leading - by.trailing)
            let tall = height.map { $0 * size.height } ?? max(0, size.height - by.top - by.bottom)
            let box = CGSize(width: width, height: tall)
            Group {
                switch paint {
                case .fill(let reference): colours.color(reference)
                case .gradient(let spec): gradient(spec, in: box)
                }
            }
            .frame(width: box.width, height: box.height)
            .clipShape(shape(for: radius ?? recipe.radius))
            .offset(x: by.leading, y: by.top)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
    }

    private func edgeStripes(_ steps: [EdgeStep]) -> [(Color, Double, Double)] {
        var offset = 0.0
        return steps.map { step in
            defer { offset += step.width }
            return (colours.color(step.colour), offset, step.width)
        }
    }

    @ViewBuilder
    private func edges(_ edges: Edges, outline: AnyInsettableShape) -> some View {
        if edges.top == edges.bottom, edges.top == edges.leading, edges.top == edges.trailing {
            // the same stripes all round follow the corner, so a capsule's outline is a capsule
            ZStack {
                ForEach(Array(edgeStripes(edges.top).enumerated()), id: \.offset) { _, stripe in
                    outline.inset(by: stripe.1).strokeBorder(stripe.0, lineWidth: stripe.2)
                }
            }
        } else {
            ZStack(alignment: .topLeading) {
                ForEach(Array(edgeStripes(edges.leading).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: s.2, height: size.height).offset(x: s.1)
                }
                ForEach(Array(edgeStripes(edges.trailing).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: s.2, height: size.height).offset(x: size.width - s.1 - s.2)
                }
                ForEach(Array(edgeStripes(edges.top).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: size.width, height: s.2).offset(y: s.1)
                }
                ForEach(Array(edgeStripes(edges.bottom).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: size.width, height: s.2).offset(y: size.height - s.1 - s.2)
                }
            }
        }
    }

    /// The view's content.
    public var body: some View {
        let outline = shape(for: nil)
        let outer = recipe.layers.compactMap { layer -> ShadowSpec? in if case .shadow(let s) = layer, !s.inset { return s.shadow } else { return nil } }
        ZStack(alignment: .topLeading) {
            if recipe.backdropBlur != nil {
                if let backdrop {
                    BackdropView(backdrop.kind).frame(width: backdrop.stage.width, height: backdrop.stage.height).clipped()
                        .offset(x: -backdrop.origin.x, y: -backdrop.origin.y)
                        .blur(radius: recipe.backdropBlur ?? 0).saturation(recipe.backdropSaturation ?? 1)
                } else if let fallback = recipe.opaqueFallback {
                    colours.color(fallback)
                }
            }
            ForEach(Array(recipe.layers.enumerated()), id: \.offset) { _, layer in layerView(layer, outline: outline) }
            if let edgeSet = recipe.edges { edges(edgeSet, outline: outline) }
            if let label {
                Text(label).font(.system(size: 12)).foregroundStyle(colours.color(recipe.ink))
                    .frame(width: size.width, height: size.height)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipShape(outline)
        .shadow(color: outer.first.map { colours.color($0.colour) } ?? .clear, radius: outer.first?.radius ?? 0, x: outer.first?.x ?? 0, y: outer.first?.y ?? 0)
    }
}

/// A type-erased `InsettableShape`, so a recipe's corner can be chosen at run time and still be inset for an outline.
struct AnyInsettableShape: InsettableShape {
    private let pathIn: @Sendable (CGRect) -> Path
    private let insetter: @Sendable (CGFloat) -> AnyInsettableShape

    init<S: InsettableShape>(_ shape: S) {
        pathIn = { shape.path(in: $0) }
        insetter = { AnyInsettableShape(shape.inset(by: $0)) }
    }

    func path(in rect: CGRect) -> Path { pathIn(rect) }
    func inset(by amount: CGFloat) -> AnyInsettableShape { insetter(amount) }
}
#endif
