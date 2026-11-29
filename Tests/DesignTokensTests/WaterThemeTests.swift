import Foundation
import Testing
@testable import DesignTokens

/// Expected colours in this file are the numbers written in `project/docs/technical/SkinMeasurements.md` (the "Aqua (Mac OS X 10.0)" section
/// for the pinstripe and the title bar's line, the Water sections for the lights read from a live Mac OS X 10.3), not the theme's own output.
@Suite("Water theme: the window layer")
struct WaterThemeTests {
    private var water: Theme { Theme.water }

    /// The colour a palette key resolves to, as #RRGGBB.
    private func hex(_ name: String) throws -> String {
        let reference = ColourReference(source: name)
        let adaptive = try #require(ColorRole(rawValue: reference.source).map { water.palette[$0] } ?? water.palette.extras[reference.source], "no colour \(name)")
        return adaptive.light.hex.uppercased()
    }

    private func recipe(_ role: SurfaceRole, _ state: ComponentState = .rest) throws -> SurfaceRecipe {
        try #require(water.surfaces?.recipes[role]?[state], "no \(role.rawValue) \(state.rawValue) recipe")
    }

    // MARK: Registration

    @Test("Water is registered under the id water, named Water, light only")
    func registered() throws {
        #expect(Theme.named("water") == water)
        #expect(Theme.all.filter { $0.id == "water" }.count == 1)
        #expect(water.id == "water" && water.name.hasPrefix("Water"))
        #expect(!water.name.contains("Aqua"), "the registered name is Water, not the era's own")
        #expect(water.appearances == .lightOnly)
    }

    @Test("the theme is consistent and survives the canonical codec")
    func consistent() throws {
        #expect(water.consistencyProblems.isEmpty, "\(water.consistencyProblems)")
        #expect(try ThemeCodec.decode(ThemeCodec.encode(water)) == water)
    }

    @Test("every recipe draws at any scale: Water is a free-scale skin")
    func freeScale() throws {
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states { #expect(recipe.scale == .free, "\(role.rawValue) \(state.rawValue)") }
        }
    }

    // MARK: The pinstripe (Aqua 10.0, measured)

    @Test("the pinstripe is four rows, #F1F1F1 #FFFFFF #F1F1F1 #EAEAEA, smooth, over a #F1F1F1 ground")
    func pinstripe() throws {
        let window = try recipe(.window)
        guard case .fill(let base) = try #require(window.layers.first), case .pattern(let tile) = try #require(window.layers.dropFirst().first) else {
            Issue.record("a window is a fill and a pattern"); return
        }
        #expect(try hex(base.source) == "#F1F1F1")
        #expect(tile.width == 1 && tile.height == 4)
        #expect(try tile.cells.map { try hex($0.source) } == ["#F1F1F1", "#FFFFFF", "#F1F1F1", "#EAEAEA"])
        #expect(tile.smooth)
    }

    @Test("the window has a 1 px #7E7E7E outline and a shadow, and an inactive window keeps both")
    func windowFrame() throws {
        for state in [ComponentState.rest, .disabled] {
            let window = try recipe(.window, state)
            let edges = try #require(window.edges)
            for side in [edges.top, edges.leading, edges.bottom, edges.trailing] {
                #expect(side.count == 1 && abs(side[0].width - 1) < 1e-12)
                #expect(try hex(side[0].colour.source) == "#7E7E7E")
            }
            #expect(window.layers.contains { if case .shadow = $0 { return true } else { return false } }, "\(state)")
        }
    }

    @Test("the title bar is the same pinstripe with a #7E7E7E line along its foot only")
    func titleBar() throws {
        let bar = try recipe(.titleBar)
        let window = try recipe(.window)
        #expect(bar.layers == window.layers.filter { if case .shadow = $0 { return false } else { return true } })
        let edges = try #require(bar.edges)
        #expect(edges.top.isEmpty && edges.leading.isEmpty && edges.trailing.isEmpty)
        #expect(edges.bottom.count == 1)
        #expect(try hex(edges.bottom[0].colour.source) == "#7E7E7E")
    }

    // MARK: The lights (live Mac OS X 10.3)

    /// Each disc's stops top to bottom, as written in `SkinMeasurements.md` ("Water, ..." and the lights' reading in `scripts` of 2026-11-28).
    private let discs: [(role: SurfaceRole, stops: [String], rim: String)] = [
        (.windowBox, ["#B86860", "#C7675B", "#E99288", "#EFB9AE", "#D9A69C"], "#795048"),
        (.windowBoxMinimize, ["#D8A95D", "#ECB556", "#F7DB7C", "#FDFC9F", "#E6E38E"], "#848241"),
        (.windowBoxZoom, ["#90B55F", "#95C156", "#C0E980", "#E1FCA2", "#CCE391"], "#6D8243"),
    ]

    @Test("close, minimize and zoom are round: a capsule recipe, and the title bar says circle")
    func lightsAreRound() throws {
        #expect(water.windowControls?.titleBar?.controlShape == .circle)
        for disc in discs { #expect(try recipe(disc.role).radius == .capsule, "\(disc.role.rawValue)") }
    }

    @Test("each light's fill runs the five stops read from a live Mac OS X 10.3, evenly spaced top to bottom")
    func lightStops() throws {
        for disc in discs {
            let light = try recipe(disc.role)
            guard case .gradient(let spec)? = light.layers.first else { Issue.record("\(disc.role) has no gradient"); continue }
            #expect(try spec.stops.map { try hex($0.colour.source) } == disc.stops, "\(disc.role.rawValue)")
            #expect(zip(spec.stops, [0.0, 0.25, 0.5, 0.75, 1.0]).allSatisfy { abs($0.position - $1) < 1e-12 }, "\(disc.role.rawValue)")
            #expect(abs(spec.angleDegrees - 180) < 1e-12, "top to bottom")
        }
    }

    @Test("a light's rim is near black on top and a dark tint of its fill at the sides and the foot")
    func lightRims() throws {
        for disc in discs {
            let edges = try #require(try recipe(disc.role).edges)
            #expect(try hex(edges.top[0].colour.source) == "#1A1A1A", "\(disc.role.rawValue)")
            for side in [edges.leading, edges.bottom, edges.trailing] { #expect(try hex(side[0].colour.source) == disc.rim, "\(disc.role.rawValue)") }
        }
    }

    @Test("an inactive window's three lights are one grey disc, with a #494949 top rim and a #989898 rest")
    func inactiveLights() throws {
        let close = try recipe(.windowBox, .disabled)
        #expect(try recipe(.windowBoxMinimize, .disabled) == close)
        #expect(try recipe(.windowBoxZoom, .disabled) == close)
        guard case .gradient(let spec)? = close.layers.first else { Issue.record("no gradient"); return }
        #expect(try spec.stops.map { try hex($0.colour.source) } == ["#CCCCCC", "#BEBEBE", "#CFCFCF", "#DEDEDE", "#CCCCCC"])
        let edges = try #require(close.edges)
        #expect(try hex(edges.top[0].colour.source) == "#494949")
        #expect(try hex(edges.bottom[0].colour.source) == "#989898")
    }

    @Test("the title bar's lights are 14 px across, 6 px apart, and the bar is 22 px high")
    func titleBarMetrics() throws {
        let bar = try #require(water.windowControls?.titleBar)
        #expect(abs(bar.height - 22) < 1e-12 && abs(bar.boxSize - 14) < 1e-12 && abs(bar.boxGap - 6) < 1e-12)
        #expect(water.windowControls?.leading == [.close, .minimize, .zoom])
        #expect(water.windowControls?.trailing == [])
    }

    // MARK: Type

    @Test("the face is Lucida Grande, with Lucida Sans Unicode and then the system sans behind it")
    func face() {
        let body = water.structure.type.body.family
        #expect(body == .named("Lucida Grande", fallback: .named("Lucida Sans Unicode", fallback: .sans)))
    }

    // MARK: In the stylesheet

    @Test("the stylesheet draws a free-scale skin: a smooth pinstripe, round lights, no pixelated sampling")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        let scope = "[data-theme-name=\"water\"]"
        #expect(css.contains("\(scope) .dt-page {"))
        #expect(!css.contains("image-rendering: pixelated"))
        #expect(!css.contains("crispEdges"))
        #expect(css.contains("geometricPrecision") || css.contains("geometricprecision"))
        // the box is drawn by its recipe's rule first and sized by the title bar's rule after it
        var sized = false
        var from = css.startIndex
        while let rule = css.firstRange(of: "\(scope) .dt-titlebar__box {", in: from..<css.endIndex) {
            if css[rule.upperBound...].prefix(while: { $0 != "}" }).contains("inline-size: 14px;") { sized = true }
            from = rule.upperBound
        }
        #expect(sized, "a 14 px light")
        #expect(css.contains("border-radius: 9999px"))
    }

    // MARK: In the gallery

    @Test("the gallery marks a free-scale skin, so it does not tell Water's reader that skins are drawn for whole scales")
    func galleryScalePolicy() throws {
        let files = try GalleryEmitter.emit()
        let html = try #require(files.first { $0.path == "gallery/index.html" }).contents
        func button(_ id: String) throws -> Substring {
            try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-theme=\"\(id)\"") && $0.contains("data-appearances") })
        }
        #expect(try button("water").contains("data-scale-policy=\"free\""))
        for pixel in ["system7", "platinum", "openstep"] { #expect(!(try button(pixel)).contains("data-scale-policy"), Comment(rawValue: pixel)) }
        let script = try #require(files.first { $0.path == "gallery/gallery.js" }).contents
        #expect(script.contains("data-scale-policy") && script.contains("scales freely"))
        let fractional = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-scale=\"1.5\"") })
        #expect(fractional.contains("pixel skins"), "the 1.5x hint is about the pixel skins")
    }
}
