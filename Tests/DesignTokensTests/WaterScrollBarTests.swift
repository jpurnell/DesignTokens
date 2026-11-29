import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the numbers in `project/docs/technical/SkinMeasurements.md` ("Water, scroll bar" and "Water, inactive window", a live
/// Mac OS X 10.3). The pressed thumb and the arrow glyph are chosen there. A recipe is written for a horizontal bar and turned for a vertical one.
@Suite("Water theme: the scroll bar")
struct WaterScrollBarTests {
    private var water: Theme { Theme.water }

    private func hex(_ name: String) throws -> String {
        let reference = ColourReference(source: name)
        let adaptive = try #require(ColorRole(rawValue: reference.source).map { water.palette[$0] } ?? water.palette.extras[reference.source], "no colour \(name)")
        return adaptive.light.hex.uppercased()
    }

    private func recipe(_ role: SurfaceRole, _ state: ComponentState = .rest) throws -> SurfaceRecipe {
        try #require(water.surfaces?.recipes[role]?[state], "no \(role.rawValue) \(state.rawValue) recipe")
    }

    private func gradient(_ recipe: SurfaceRecipe) throws -> GradientSpec {
        guard case .gradient(let spec)? = recipe.layers.first else { throw SurfaceError.stopCount(0) }
        return spec
    }

    // MARK: Turning a gradient

    @Test("turning a recipe about its diagonal turns its gradients: top to bottom becomes left to right and back")
    func gradientsTurn() throws {
        func angle(_ degrees: Double) -> Double {
            let spec = GradientSpec(literalAngle: degrees, [GradientStop(colour: ColourReference(source: "ink"), position: 0), GradientStop(colour: ColourReference(source: "surface"), position: 1)])
            let recipe = SurfaceRecipe(layers: [.gradient(spec)], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ColourReference(source: "ink"), scale: .free)
            guard case .gradient(let turned)? = recipe.transposed.layers.first else { return .nan }
            return turned.angleDegrees
        }
        // CSS degrees: 0 up, 90 right, 180 down, 270 left; the diagonal swaps x and y
        #expect(abs(angle(180) - 90) < 1e-9)
        #expect(abs(angle(90) - 180) < 1e-9)
        #expect(abs(angle(0) - 270) < 1e-9)
        #expect(abs(angle(270) - 0) < 1e-9)
        #expect(abs(angle(135) - 135) < 1e-9, "a diagonal along the diagonal stays")
    }

    @Test("turning it twice gives the recipe back")
    func turnTwice() throws {
        let spec = GradientSpec(literalAngle: 160, [GradientStop(colour: ColourReference(source: "ink"), position: 0), GradientStop(colour: ColourReference(source: "surface"), position: 1)])
        let recipe = SurfaceRecipe(layers: [.gradient(spec)], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ColourReference(source: "ink"), scale: .free)
        #expect(recipe.transposed.transposed == recipe)
    }

    // MARK: Geometry

    @Test("the bar is 14 px thick with both arrows together at the foot, each 14 px long")
    func metrics() throws {
        let bar = try #require(water.scrollBar)
        #expect(abs(bar.thickness - 14) < 1e-12 && abs(bar.arrowLength - 14) < 1e-12)
        #expect(bar.arrows == .together)
    }

    // MARK: Track and thumb

    @Test("the track is a recessed groove: #B8B8B8 at one side rising to #FCFCFC and settling to #EFEFEF, outlined #ABABAB at its leading side")
    func track() throws {
        let track = try recipe(.scrollTrack)
        let spec = try gradient(track)
        #expect(try spec.stops.map { try hex($0.colour.source) } == ["#B8B8B8", "#D3D3D3", "#EBEBEB", "#FCFCFC", "#EFEFEF"])
        #expect(abs(spec.angleDegrees - 180) < 1e-12, "written for a horizontal bar: across its thickness")
        let edges = try #require(track.edges)
        #expect(try edges.top.map { try hex($0.colour.source) } == ["#ABABAB"])
        #expect(track.scale == .free)
    }

    @Test("the thumb is a capsule cylinder: light, then a dark centre band #6495E0, then bright #B1E5FC, with a #1538AC and a #5C5C5C side")
    func thumb() throws {
        let thumb = try recipe(.scrollThumb)
        #expect(thumb.radius == .capsule)
        let spec = try gradient(thumb)
        let colours = try spec.stops.map { try hex($0.colour.source) }
        #expect(colours.first == "#80A5DB")
        #expect(colours.contains("#6495E0") && colours.contains("#B1E5FC"))
        let sums = try spec.stops.map { try luminance($0) }
        let darkest = try #require(sums.indices.min { sums[$0] < sums[$1] })
        #expect(colours[darkest] == "#6495E0", "the cylinder's darkest band")
        let edges = try #require(thumb.edges)
        #expect(try hex(edges.top[0].colour.source) == "#1538AC")
        #expect(try hex(edges.bottom[0].colour.source) == "#5C5C5C")
    }

    private func luminance(_ stop: GradientStop) throws -> Int {
        let value = try hex(stop.colour.source).dropFirst()
        return value.chunked(2).reduce(0) { $0 + (Int($1, radix: 16) ?? 0) }
    }

    @Test("a thumb in an inactive window is the grey cylinder, #8C8C8C one side and #5C5C5C the other")
    func inactiveThumb() throws {
        let thumb = try recipe(.scrollThumb, .disabled)
        let spec = try gradient(thumb)
        #expect(try spec.stops.map { try hex($0.colour.source) } == ["#E1E1E1", "#F6F6F6", "#DADADA", "#E7E7E7", "#EEEEEE", "#F7F7F7"])
        let edges = try #require(thumb.edges)
        #expect(try hex(edges.top[0].colour.source) == "#8C8C8C")
        #expect(try hex(edges.bottom[0].colour.source) == "#5C5C5C")
        #expect(thumb.radius == .capsule)
    }

    @Test("a held thumb is darker than a resting one, band for band")
    func heldThumb() throws {
        let rest = try gradient(try recipe(.scrollThumb)).stops
        let held = try gradient(try recipe(.scrollThumb, .active)).stops
        #expect(rest.count == held.count)
        for (a, b) in zip(rest, held) { #expect(try luminance(b) < luminance(a)) }
    }

    // MARK: Arrows

    @Test("an arrow is a 14 px grey square with a #9E9E9E hairline and a #434343 triangle, pointing opposite ways at the two ends")
    func arrows() throws {
        for role in [SurfaceRole.scrollArrowStart, .scrollArrowEnd] {
            let arrow = try recipe(role)
            guard case .pattern(let tile)? = arrow.layers.last else { Issue.record("no glyph tile for \(role)"); continue }
            #expect(tile.width == 14 && tile.height == 14, "\(role.rawValue)")
            let drawn = try Set(tile.cells.filter { $0.opacity > 0.99 }.map { try hex($0.source) })
            #expect(drawn == ["#434343"])
            let edges = try #require(arrow.edges)
            #expect(try hex(edges.top[0].colour.source) == "#9E9E9E")
        }
        let start = try #require({ () -> PatternSpec? in if case .pattern(let t)? = try? recipe(.scrollArrowStart).layers.last { return t } else { return nil } }())
        let end = try #require({ () -> PatternSpec? in if case .pattern(let t)? = try? recipe(.scrollArrowEnd).layers.last { return t } else { return nil } }())
        #expect(start.cells != end.cells)
    }

    @Test("the stylesheet draws a vertical bar with the track's gradient turned to run across the bar")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        let scope = "[data-theme-name=\"water\"]"
        // the selector appears twice: once for layout and once for the drawing; the drawing is the one with a background
        let selector = "\(scope) .dt-scrollbar[data-orientation=\"vertical\"] .dt-scrollbar__track {"
        var bodies: [Substring] = []
        var from = css.startIndex
        while let rule = css.firstRange(of: selector, in: from..<css.endIndex) {
            bodies.append(css[rule.upperBound...].prefix(while: { $0 != "}" }))
            from = rule.upperBound
        }
        let body = try #require(bodies.first { $0.contains("background-image") }, "a drawing rule")
        #expect(body.contains("linear-gradient(90deg"), "\(body)")
    }

    @Test("the whole theme stays consistent and every recipe validates")
    func whole() throws {
        #expect(water.consistencyProblems.isEmpty, "\(water.consistencyProblems)")
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states { #expect(throws: Never.self, Comment(rawValue: "\(role.rawValue) \(state.rawValue)")) { try recipe.validate() } }
        }
    }
}

private extension Substring {
    func chunked(_ size: Int) -> [Substring] {
        stride(from: 0, to: count, by: size).map { self[index(startIndex, offsetBy: $0)..<index(startIndex, offsetBy: Swift.min($0 + size, count))] }
    }
}
