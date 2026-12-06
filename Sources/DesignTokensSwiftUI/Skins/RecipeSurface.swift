#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// The backdrop a translucent recipe blurs: a view that draws it, how big the stage is and where this surface sits in it (top-left, in
/// points). An app that wants the real look of glass passes the view it has put behind the control; without one a translucent recipe draws
/// its opaque fallback.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct RecipeBackdrop {
    /// The view that draws the backdrop, at the size of `stage`.
    public var content: AnyView
    /// The stage's size.
    public var stage: CGSize
    /// Where the surface's top-left corner sits in the stage.
    public var origin: CGPoint

    /// Creates a backdrop context.
    public init(content: AnyView, stage: CGSize, origin: CGPoint) {
        self.content = content
        self.stage = stage
        self.origin = origin
    }
}

/// Resolves a theme's colour references for one appearance.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct SkinColours {
    let theme: Theme
    let dark: Bool

    /// Creates a resolver for `theme` in one appearance.
    public init(theme: Theme, dark: Bool) {
        self.theme = theme
        self.dark = dark
    }

    /// The value a reference names (a palette role or an extra) in this appearance, or `nil` if the theme has no such colour.
    public func value(_ reference: ColourReference) -> ColorValue? {
        guard let adaptive = ColorRole(rawValue: reference.source).map({ theme.palette[$0] }) ?? theme.palette.extras[reference.source] else { return nil }
        return dark ? (adaptive.dark ?? adaptive.light) : adaptive.light
    }

    /// The SwiftUI colour a reference names, with its opacity; clear if the theme has no such colour.
    public func color(_ reference: ColourReference) -> Color {
        guard let v = value(reference) else { return .clear }
        return Color(.sRGB, red: Double(v.rgb.red) / 255, green: Double(v.rgb.green) / 255, blue: Double(v.rgb.blue) / 255, opacity: v.alpha * reference.opacity)
    }
}

/// One recipe of a theme drawn in SwiftUI: its layers (flat colours, gradients, repeating patterns, shadows, the gloss inset), its per-side
/// edge stripes, its corner, and, for glass, the backdrop blurred, lifted and tinted. This view is still: a pulse is shown at the phase it is
/// given (``PulsingSurface`` animates it), and an outer shadow is drawn with its spread, offset and blur.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct RecipeSurface: View {
    let recipe: SurfaceRecipe
    let theme: Theme
    let dark: Bool
    let size: CGSize
    let backdrop: RecipeBackdrop?
    let label: String?
    let pulsePhase: Double

    /// Creates a surface of `size` for `recipe`; `backdrop` is what a translucent recipe blurs (without it a translucent recipe draws its
    /// opaque fallback, as a reader who reduces transparency would see).
    /// `pulsePhase` is how far a pulsing recipe has faded to its alternate gradient, 0 (the recipe as it is) to 1 (the peak); a recipe with no
    /// pulse ignores it.
    public init(recipe: SurfaceRecipe, theme: Theme, dark: Bool, size: CGSize, backdrop: RecipeBackdrop? = nil, label: String? = nil, pulsePhase: Double = 0) {
        self.recipe = recipe
        self.theme = theme
        self.dark = dark
        self.size = size
        self.backdrop = backdrop
        self.label = label
        self.pulsePhase = pulsePhase.isFinite ? min(1, max(0, pulsePhase)) : 0
    }

    /// How far a pulse has faded to its peak `time` seconds in: 0 at the start, 1 one `period` later, 0 again after two, smoothly (a cosine
    /// ease, as a CSS alternating ease-in-out), repeating. An invalid time or period is 0.
    public static func pulsePhase(at time: Double, period: Double) -> Double {
        guard time.isFinite, period.isFinite, time >= 0, period > 0 else { return 0 }
        return 0.5 - 0.5 * cos(Double.pi * time / period)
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
        case .checkbox, .checkboxChecked: CGSize(width: 14, height: 14)
        case .popupButton: CGSize(width: 120, height: 21)
        case .sliderTrack: CGSize(width: 120, height: 5)
        case .sliderThumb: CGSize(width: 16, height: 19)
        case .sheet: CGSize(width: 240, height: 120)
        case .banner: CGSize(width: 260, height: 34)
        case .chip: CGSize(width: 80, height: 20)
        }
    }

    /// The text drawn on a role's sample: a real title for a push button ("Done" on the default one, the title measured on 10.3), the role's name on
    /// a box large enough to hold it, and nothing on a small part (a thumb, a field, a grip).
    public static func sampleTitle(for role: SurfaceRole) -> String? {
        switch role {
        case .button: "Cancel"
        case .buttonDefault: "Done"
        case .popupButton: "Home"
        case .window, .desktop, .panel, .titleBar, .titleStripes, .menuBar, .menu, .menuItem, .selection, .menuTitle, .menuBarItem, .dockShelf, .dockTile, .banner, .chip: role.rawValue
        default: nil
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
    private func layerView(_ layer: SurfaceLayer, index: Int, outline: AnyInsettableShape) -> some View {
        switch layer {
        case .fill(let reference): colours.color(reference)
        case .gradient(let spec):
            ZStack {
                gradient(spec, in: size)
                if let pulse = recipe.pulse, pulse.layer == index, pulsePhase > 0 { gradient(pulse.alternate, in: size).opacity(pulsePhase) }
            }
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
        } else if edges.stacking == .bottomTrailingFirst {
            // a stripe is a box shadow and the first listed is on top, so the bottom and trailing sides own the corners they meet
            ZStack(alignment: .topLeading) {
                ForEach(Array(edgeStripes(edges.leading).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: s.2, height: size.height).offset(x: s.1)
                }
                ForEach(Array(edgeStripes(edges.top).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: size.width, height: s.2).offset(y: s.1)
                }
                ForEach(Array(edgeStripes(edges.trailing).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: s.2, height: size.height).offset(x: size.width - s.1 - s.2)
                }
                ForEach(Array(edgeStripes(edges.bottom).enumerated()), id: \.offset) { _, s in
                    s.0.frame(width: size.width, height: s.2).offset(y: size.height - s.1 - s.2)
                }
            }
        } else {
            mitredEdges(edges)
        }
    }

    /// The corner radius as a number of points for this size.
    private var cornerValue: Double {
        switch recipe.radius {
        case .capsule: min(size.width, size.height) / 2
        case .uniform(let value): value
        case .concentric(let inset): max(0, parentRadius - inset)
        }
    }

    /// The running total of a side's stripe widths, one entry per level boundary; a side with fewer stripes than `levels` stops growing.
    private func cumulative(_ steps: [EdgeStep], levels: Int) -> [Double] {
        var totals = [0.0]
        for level in 0..<levels { totals.append(totals[level] + (level < steps.count ? steps[level].width : 0)) }
        return totals
    }

    /// Edges whose sides differ, each side owning the wedge between the diagonals from the outer corners to the inner ones (a mitre), the
    /// stripes following a rounded corner. Deeper levels are filled first so a corner pixel takes the shallower of the two sides' stripes.
    private func mitredEdges(_ edges: Edges) -> some View {
        let levels = max(edges.top.count, edges.leading.count, edges.bottom.count, edges.trailing.count)
        let top = cumulative(edges.top, levels: levels), lead = cumulative(edges.leading, levels: levels)
        let bottom = cumulative(edges.bottom, levels: levels), trail = cumulative(edges.trailing, levels: levels)
        let width = size.width, height = size.height, radius = cornerValue
        let (tT, tL, tB, tR) = (top[levels], lead[levels], bottom[levels], trail[levels])
        func polygon(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            path.closeSubpath()
            return path
        }
        // each mitre runs from a corner through the inner corner and on past it, far enough to cover a rounded corner but never beyond the middle
        func along(_ corner: CGPoint, _ dx: Double, _ dy: Double) -> CGPoint {
            let longest = max(abs(dx), abs(dy))
            guard longest > 0 else { return corner }
            var reach = (radius + abs(dx) + abs(dy) + 2) / longest
            if dx != 0 { reach = min(reach, width / 2 / abs(dx)) }
            if dy != 0 { reach = min(reach, height / 2 / abs(dy)) }
            reach = max(reach, 1)
            return CGPoint(x: corner.x + dx * reach, y: corner.y + dy * reach)
        }
        let topLeft = CGPoint(x: 0, y: 0), topRight = CGPoint(x: width, y: 0), bottomRight = CGPoint(x: width, y: height), bottomLeft = CGPoint(x: 0, y: height)
        let inTL = along(topLeft, tL, tT), inTR = along(topRight, -tR, tT), inBR = along(bottomRight, -tR, -tB), inBL = along(bottomLeft, tL, -tB)
        let sides: [(steps: [EdgeStep], wedge: Path)] = [
            (edges.top, polygon([topLeft, topRight, inTR, inTL])),
            (edges.leading, polygon([topLeft, inTL, inBL, bottomLeft])),
            (edges.bottom, polygon([bottomLeft, bottomRight, inBR, inBL])),
            (edges.trailing, polygon([topRight, bottomRight, inBR, inTR])),
        ]
        func box(_ level: Int) -> Path {
            let rect = CGRect(x: lead[level], y: top[level], width: max(0, width - lead[level] - trail[level]), height: max(0, height - top[level] - bottom[level]))
            let inset = min(lead[level], top[level], bottom[level], trail[level])
            return Path(roundedRect: rect, cornerRadius: max(0, radius - inset), style: .continuous)
        }
        return Canvas { context, _ in
            for level in stride(from: levels - 1, through: 0, by: -1) {
                var ring = box(level)
                ring.addPath(box(level + 1))
                for side in sides where level < side.steps.count {
                    context.drawLayer { layer in
                        layer.clip(to: side.wedge)
                        layer.fill(ring, with: .color(colours.color(side.steps[level].colour)), style: FillStyle(eoFill: true))
                    }
                }
            }
        }
        .frame(width: width, height: height)
    }

    /// The view's content.
    public var body: some View {
        let outline = shape(for: nil)
        let outer = recipe.layers.compactMap { layer -> ShadowLayer? in if case .shadow(let s) = layer, !s.inset { return s } else { return nil } }
        ZStack(alignment: .topLeading) {
            if recipe.backdropBlur != nil {
                if let backdrop {
                    backdrop.content.frame(width: backdrop.stage.width, height: backdrop.stage.height).clipped()
                        .offset(x: -backdrop.origin.x, y: -backdrop.origin.y)
                        .blur(radius: recipe.backdropBlur ?? 0).saturation(recipe.backdropSaturation ?? 1)
                } else if let fallback = recipe.opaqueFallback {
                    colours.color(fallback)
                }
            }
            ForEach(Array(recipe.layers.enumerated()), id: \.offset) { index, layer in layerView(layer, index: index, outline: outline) }
            if let edgeSet = recipe.edges { edges(edgeSet, outline: outline) }
            if let label {
                Text(label).font(ThemeFont.font(for: theme.structure.type.label)).foregroundStyle(colours.color(recipe.ink))
                    .frame(width: size.width, height: size.height)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipShape(outline)
        .compositingGroup()
        .background(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                // the first listed shadow is on top, as in CSS, so draw the list backwards
                ForEach(Array(outer.enumerated().reversed()), id: \.offset) { _, layer in outerShadow(layer, outline: outline) }
            }
        }
    }

    /// An outer box shadow: the outline grown by the spread, moved, blurred, and cut away where the surface is, so it shows outside only.
    private func outerShadow(_ layer: ShadowLayer, outline: AnyInsettableShape) -> some View {
        let spec = layer.shadow
        return outline.inset(by: -layer.spread).fill(colours.color(spec.colour))
            .frame(width: size.width, height: size.height)
            .offset(x: spec.x, y: spec.y)
            .blur(radius: spec.radius / 2)
            .overlay { outline.fill(Color.black).blendMode(.destinationOut) }
            .compositingGroup()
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

/// A ``RecipeSurface`` that breathes: a recipe with a pulse fades to its alternate gradient and back over twice the pulse's period, forever. A
/// recipe with no pulse, or a reader who has asked for reduced motion, gets the still surface.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct PulsingSurface: View {
    let recipe: SurfaceRecipe
    let theme: Theme
    let dark: Bool
    let size: CGSize
    let backdrop: RecipeBackdrop?
    let label: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates the surface; the parameters are those of ``RecipeSurface``.
    public init(recipe: SurfaceRecipe, theme: Theme, dark: Bool, size: CGSize, backdrop: RecipeBackdrop? = nil, label: String? = nil) {
        self.recipe = recipe
        self.theme = theme
        self.dark = dark
        self.size = size
        self.backdrop = backdrop
        self.label = label
    }

    /// The view's content.
    public var body: some View {
        if let pulse = recipe.pulse, !reduceMotion {
            TimelineView(.animation) { timeline in
                RecipeSurface(recipe: recipe, theme: theme, dark: dark, size: size, backdrop: backdrop, label: label,
                              pulsePhase: RecipeSurface.pulsePhase(at: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2 * max(pulse.period, 0.001)), period: pulse.period))
            }
        } else {
            RecipeSurface(recipe: recipe, theme: theme, dark: dark, size: size, backdrop: backdrop, label: label)
        }
    }
}
#endif
