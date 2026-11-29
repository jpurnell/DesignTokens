import Foundation
import Testing
@testable import DesignTokens

/// The pulse is Aqua's default button breathing between two looks. The model is a period and an alternate gradient for one gradient layer; the
/// stylesheet crossfades the two, and only for a reader who has not asked for reduced motion.
@Suite("Pulse: the model")
struct PulseModelTests {
    private func gradient(_ a: String, _ b: String) -> GradientSpec {
        GradientSpec(literalAngle: 180, [GradientStop(colour: ColourReference(source: a), position: 0), GradientStop(colour: ColourReference(source: b), position: 1)])
    }

    private func recipe(layers: [SurfaceLayer], pulse: PulseSpec?) -> SurfaceRecipe {
        var recipe = SurfaceRecipe(layers: layers, edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ColourReference(source: "ink"), scale: .free)
        recipe.pulse = pulse
        return recipe
    }

    @Test("a recipe with no pulse writes no pulse key, so every existing theme file stays as it was")
    func absentWhenNil() throws {
        let plain = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: nil)
        let json = try #require(String(data: JSONEncoder().encode(plain), encoding: .utf8))
        #expect(!json.contains("pulse"))
    }

    @Test("a pulse survives the codec")
    func roundTrip() throws {
        let pulsing = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 0, period: 1, alternate: gradient("surface", "ink")))
        let back = try JSONDecoder().decode(SurfaceRecipe.self, from: JSONEncoder().encode(pulsing))
        #expect(back == pulsing)
        #expect(back.pulse?.layer == 0)
    }

    @Test("a valid pulse validates; a period that is zero, negative or not a number does not")
    func period() throws {
        try recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 0, period: 1, alternate: gradient("surface", "ink"))).validate()
        for bad in [0.0, -1, .nan, .infinity] {
            let r = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 0, period: bad, alternate: gradient("surface", "ink")))
            #expect(throws: SurfaceError.self, Comment(rawValue: "\(bad)")) { try r.validate() }
        }
    }

    @Test("the pulsed layer must exist and be a gradient")
    func layer() throws {
        let notGradient = recipe(layers: [.fill(ColourReference(source: "ink"))], pulse: PulseSpec(layer: 0, period: 1, alternate: gradient("surface", "ink")))
        #expect(throws: SurfaceError.pulseLayer(0)) { try notGradient.validate() }
        let missing = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 3, period: 1, alternate: gradient("surface", "ink")))
        #expect(throws: SurfaceError.pulseLayer(3)) { try missing.validate() }
    }

    @Test("the alternate has the same stops, in the same places, so the two can blend stop for stop")
    func stops() throws {
        let three = GradientSpec(literalAngle: 180, [GradientStop(colour: ColourReference(source: "ink"), position: 0), GradientStop(colour: ColourReference(source: "ink"), position: 0.5),
                                                      GradientStop(colour: ColourReference(source: "ink"), position: 1)])
        let r = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 0, period: 1, alternate: three))
        #expect(throws: SurfaceError.pulseStops) { try r.validate() }
        let moved = GradientSpec(literalAngle: 180, [GradientStop(colour: ColourReference(source: "ink"), position: 0), GradientStop(colour: ColourReference(source: "surface"), position: 0.9)])
        let r2 = recipe(layers: [.gradient(gradient("ink", "surface"))], pulse: PulseSpec(layer: 0, period: 1, alternate: moved))
        #expect(throws: SurfaceError.pulseStops) { try r2.validate() }
    }

    @Test("a pulsed recipe has no other background layer, because the animation owns the whole background image")
    func onlyLayer() throws {
        let stripe = PatternSpec(literal: 1, 1, [ColourReference(source: "ink")])
        let r = recipe(layers: [.gradient(gradient("ink", "surface")), .pattern(stripe)], pulse: PulseSpec(layer: 0, period: 1, alternate: gradient("surface", "ink")))
        #expect(throws: SurfaceError.pulseLayer(0)) { try r.validate() }
    }
}

@Suite("Pulse: Water's default button")
struct WaterPulseTests {
    private var water: Theme { Theme.water }

    @Test("only the resting default button pulses, once every second and a half or so, on its gel")
    func onlyTheDefault() throws {
        var pulsing: [String] = []
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states where recipe.pulse != nil { pulsing.append("\(role.rawValue)/\(state.rawValue)") }
        }
        #expect(pulsing == ["buttonDefault/rest"])
        let pulse = try #require(water.surfaces?.recipes[.buttonDefault]?[.rest]?.pulse)
        #expect(pulse.layer == 0)
        #expect(pulse.period >= 0.5 && pulse.period <= 2)
        #expect(pulse.alternate.stops.count == 11)
    }

    @Test("the stylesheet crossfades under no-preference motion only: an ::after carrying the paler gel, and not on a pressed, focused or disabled button")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        #expect(css.contains("@keyframes dt-pulse-water-buttonDefault"))
        #expect(!css.contains("@property"), "no registered properties: the floor stays where it was")
        let media = try #require(css.range(of: "@media (prefers-reduced-motion: no-preference) {"))
        let block = css[media.upperBound...]
        #expect(block.contains("animation: dt-pulse-water-buttonDefault"))
        #expect(block.contains("::after {") && block.contains(":not(:active)") && block.contains(":not(:focus-visible)") && block.contains(":not(:disabled)"))
        #expect(block.lowercased().contains("#b3e2ff"), "the paler gel's last stop")
        // the animation appears nowhere outside the media query
        #expect(!css[..<media.lowerBound].contains("animation:"))
    }

    @Test("no other theme writes a pulse")
    func others() throws {
        for theme in Theme.all where theme.id != "water" {
            let css = try ThemeCSSEmitter.emit(theme)
            #expect(!css.contains("dt-pulse"), Comment(rawValue: theme.id))
        }
    }

    @Test("the gallery shows the pulse as two still cells, rest and peak, and keeps its stage motionless")
    func gallery() throws {
        let files = try GalleryEmitter.emit()
        let html = try #require(files.first { $0.path == "gallery/index.html" }).contents
        #expect(html.contains("data-pulse=\"rest\"") && html.contains("data-pulse=\"peak\""))
        #expect(files.contains { $0.contents.contains("animation: none !important") }, "the stage stays motionless")
    }
}
