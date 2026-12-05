#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SwiftUI
import Testing
@testable import DesignTokens
@testable import SkinsGalleryKit
import DesignTokensSwiftUI

/// Expected values are the numbers written in `docs/SkinMeasurements.md` for Water (a Mac OS X 10.3 push button, the 10.0
/// pinstripe, the 10.3 field) and the glass fits, not what the renderer draws.
@MainActor
@Suite("RecipeSurface: a theme's recipes drawn in SwiftUI")
struct RecipeSurfaceTests {
    private func recipe(_ theme: Theme, _ role: SurfaceRole, _ state: ComponentState = .rest) throws -> SurfaceRecipe {
        try #require(theme.surfaces?.recipes[role]?[state], "no \(role.rawValue) \(state.rawValue)")
    }

    private func draw(_ recipe: SurfaceRecipe, theme: Theme = .water, size: CGSize, dark: Bool = false, backdrop: RecipeBackdrop? = nil) throws -> NSBitmapImageRep {
        let view = RecipeSurface(recipe: recipe, theme: theme, dark: dark, size: size, backdrop: backdrop)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
    }

    /// Red channel as stored, 0 to 255 (the surfaces under test are grey).
    private func level(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) throws -> Double {
        Double(try #require(rep.colorAt(x: x, y: y), "no pixel").redComponent) * 255
    }

    private func near(_ value: Double, _ wanted: Double, _ tolerance: Double = 3) -> Bool { abs(value - wanted) <= tolerance }

    // MARK: Mitred corners (Platinum bevels)

    private func bevel(top: [EdgeStep], leading: [EdgeStep], radius: Double = 0, stacking: EdgeStacking? = nil) -> SurfaceRecipe {
        SurfaceRecipe(layers: [.fill(ColourReference(source: "background"))], edges: Edges(top: top, leading: leading, bottom: [], trailing: [], stacking: stacking),
                      radius: .uniform(radius), backdropBlur: nil, ink: ColourReference(source: "ink"), scale: .integer)
    }

    private func steps(_ name: String, _ width: Double) -> [EdgeStep] { [EdgeStep(literal: ColourReference(source: name), width)] }

    @Test("where a black top edge meets a white leading edge, the corner is split on the diagonal, not owned by one side")
    func mitre() throws {
        let rep = try draw(bevel(top: steps("ink", 4), leading: steps("surface", 4)), theme: .platinum, size: CGSize(width: 20, height: 20))
        #expect(try level(rep, 10, 1) < 10, "the top edge is black")
        #expect(try level(rep, 1, 10) > 245, "the leading edge is white")
        #expect(try level(rep, 3, 0) < 10, "above the diagonal is the top edge's")
        #expect(try level(rep, 0, 3) > 245, "below the diagonal is the leading edge's, not painted over by the top edge")
    }

    @Test("a rounded corner's edge stripes follow it, so no stripe sticks out past the curve")
    func roundedBevel() throws {
        let rep = try draw(bevel(top: steps("ink", 1), leading: steps("ink", 1), radius: 6), theme: .platinum, size: CGSize(width: 30, height: 30))
        #expect(try near(level(rep, 15, 0), 0, 8), "the top row is the edge")
        let corner = try #require(rep.colorAt(x: 0, y: 0))
        #expect(corner.alphaComponent < 0.05, "the very corner is clipped away")
        let arc = try #require(rep.colorAt(x: 1, y: 2))
        #expect(arc.alphaComponent > 0.5 && arc.redComponent < 0.5, "the curve carries the edge: the pixel the arc crosses is dark")
        #expect(try level(rep, 5, 5) > 200, "inside the curve is the fill")
    }

    @Test("OPENSTEP's bottom and trailing stripes still own the corners they meet")
    func stackingOwnership() throws {
        let recipe = SurfaceRecipe(layers: [.fill(ColourReference(source: "background"))],
                                   edges: Edges(top: steps("surface", 3), leading: steps("surface", 3), bottom: steps("ink", 3), trailing: steps("ink", 3), stacking: .bottomTrailingFirst),
                                   radius: .uniform(0), backdropBlur: nil, ink: ColourReference(source: "ink"), scale: .integer)
        let rep = try draw(recipe, theme: .platinum, size: CGSize(width: 20, height: 20))
        #expect(try level(rep, 18, 1) < 10, "the dark trailing edge owns the top-right corner")
    }

    @Test("an outer drop shadow falls outside the surface only: it adds nothing to the pixels inside, edge stripes included")
    func shadowStaysOutside() throws {
        let plain = bevel(top: steps("surface", 1), leading: steps("surface", 1))
        var shadowed = plain
        shadowed.layers.append(.shadow(ShadowLayer(shadow: ShadowSpec(colour: ColourReference(source: "ink"), radius: 0, x: 2, y: 2), spread: 0)))
        let size = CGSize(width: 24, height: 24)
        let a = try draw(plain, theme: .platinum, size: size)
        let b = try draw(shadowed, theme: .platinum, size: size)
        for (x, y) in [(10, 1), (1, 10), (10, 10), (2, 2), (20, 20)] {
            #expect(try near(level(a, x, y), level(b, x, y), 1), "pixel \(x),\(y) is the same with and without the shadow")
        }
    }

    // MARK: Shadow spread (the focus rings of System 7, Platinum, OPENSTEP and Water are spread shadows)

    /// Draws with 8 pt of room all round, so a shadow outside the surface is not clipped by the layout frame; the surface starts at (8, 8).
    private func drawPadded(_ recipe: SurfaceRecipe, theme: Theme = .platinum, size: CGSize) throws -> NSBitmapImageRep {
        let view = RecipeSurface(recipe: recipe, theme: theme, dark: false, size: size, backdrop: nil).padding(8)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
    }

    private func ringed(spread: Double, x: Double = 0, y: Double = 0) -> SurfaceRecipe {
        var recipe = SurfaceRecipe(layers: [.fill(ColourReference(source: "background"))], edges: nil, radius: .uniform(0), backdropBlur: nil,
                                   ink: ColourReference(source: "ink"), scale: .integer)
        recipe.layers.append(.shadow(ShadowLayer(shadow: ShadowSpec(colour: ColourReference(source: "ink"), radius: 0, x: x, y: y), spread: spread)))
        return recipe
    }

    private func alpha(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) throws -> Double {
        Double(try #require(rep.colorAt(x: x, y: y), "no pixel").alphaComponent)
    }

    @Test("a 2 pt spread shadow is a 2 pt ring outside the surface: solid at 1 and 2 pt out, clear at 3 pt out, and the inside is unchanged")
    func spreadRing() throws {
        let size = CGSize(width: 24, height: 24)
        let rep = try drawPadded(ringed(spread: 2), size: size)
        let plain = try drawPadded(ringed(spread: 0), size: size)
        #expect(try alpha(rep, 7, 20) > 0.95, "1 pt left of the surface is ring")
        #expect(try alpha(rep, 6, 20) > 0.95, "2 pt left of the surface is ring")
        #expect(try alpha(rep, 5, 20) < 0.05, "3 pt left of the surface is clear")
        #expect(try alpha(rep, 20, 6) > 0.95, "2 pt above the surface is ring")
        #expect(try near(level(rep, 20, 20), level(plain, 20, 20), 1), "the inside is unchanged")
    }

    @Test("a -1 pt spread shifted 2 pt right shows a 1 pt strip beyond the right edge and nothing beyond the left (Platinum's window edge)")
    func spreadNegative() throws {
        let size = CGSize(width: 24, height: 24)
        let rep = try drawPadded(ringed(spread: -1, x: 2), size: size)
        #expect(try alpha(rep, 8 + 24, 20) > 0.95, "the first column past the right edge is the strip")
        #expect(try alpha(rep, 8 + 25, 20) < 0.05, "the second column past it is clear")
        #expect(try alpha(rep, 7, 20) < 0.05, "nothing past the left edge")
    }

    // MARK: Pulse (the default button breathes between its gel and the peak gel)

    private func rgb(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) throws -> [Double] {
        let c = try #require(rep.colorAt(x: x, y: y))
        return [Double(c.redComponent) * 255, Double(c.greenComponent) * 255, Double(c.blueComponent) * 255]
    }

    @Test("a button shows a real title (Cancel, Done for the default) and a field none; other roles keep their name only where they are large enough")
    func sampleTitles() {
        #expect(RecipeSurface.sampleTitle(for: .button) == "Cancel")
        #expect(RecipeSurface.sampleTitle(for: .buttonDefault) == "Done")
        #expect(RecipeSurface.sampleTitle(for: .field) == nil)
        #expect(RecipeSurface.sampleTitle(for: .window) == "window")
        #expect(RecipeSurface.sampleTitle(for: .scrollThumb) == nil)
    }

    @Test("the new control roles have their measured sizes: a 14 px checkbox, a 120 by 21 popup, a 5 px slider groove and a 16 by 19 thumb; only the popup has a title")
    func controlRoles() {
        #expect(RecipeSurface.defaultSize(for: .checkbox) == CGSize(width: 14, height: 14))
        #expect(RecipeSurface.defaultSize(for: .checkboxChecked) == CGSize(width: 14, height: 14))
        #expect(RecipeSurface.defaultSize(for: .popupButton) == CGSize(width: 120, height: 21))
        #expect(RecipeSurface.defaultSize(for: .sliderTrack) == CGSize(width: 120, height: 5))
        #expect(RecipeSurface.defaultSize(for: .sliderThumb) == CGSize(width: 16, height: 19))
        #expect(RecipeSurface.sampleTitle(for: .popupButton) == "Home")
        #expect(RecipeSurface.sampleTitle(for: .checkbox) == nil && RecipeSurface.sampleTitle(for: .sliderThumb) == nil)
    }

    @Test("a checked Water checkbox draws a #000058 top row and a #353535 foot row at its measured 14 px size, and an unchecked one a #666666 top")
    func checkboxPixels() throws {
        let on = try draw(recipe(.water, .checkboxChecked), size: RecipeSurface.defaultSize(for: .checkboxChecked))
        let off = try draw(recipe(.water, .checkbox), size: RecipeSurface.defaultSize(for: .checkbox))
        #expect(try near(level(on, 7, 0), 0x00, 2) && near(level(on, 7, 13), 0x35, 2), "checked: navy top, grey foot")
        #expect(try near(level(off, 7, 0), 0x66, 2) && near(level(off, 7, 13), 0x34, 2), "unchecked: grey top, dark foot")
        #expect(try level(on, 7, 8) < level(off, 7, 8) - 40, "the checked gel is blue where the unchecked one is light")
    }

    @Test("the pulse runs from 0 up to 1 over one period and back to 0 over the next, smoothly, and repeats")
    func pulseCurve() {
        #expect(abs(RecipeSurface.pulsePhase(at: 0, period: 1)) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 0.5, period: 1) - 0.5) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 1, period: 1) - 1) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 2, period: 1)) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 3, period: 1) - 1) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 0.75, period: 1.5) - 0.5) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: 5, period: 0)) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: .nan, period: 1)) < 1e-12)
        #expect(abs(RecipeSurface.pulsePhase(at: -1, period: 1)) < 1e-12)
    }

    @Test("Water's default button at the peak is the palest frame's gel at 72% (#86C8FB), at rest it is not, and half way it is half way")
    func pulseColours() throws {
        let recipe = try recipe(.water, .buttonDefault)
        let size = CGSize(width: 100, height: 44)
        func sample(_ phase: Double) throws -> [Double] {
            let view = RecipeSurface(recipe: recipe, theme: .water, dark: false, size: size, backdrop: nil, pulsePhase: phase)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            return try rgb(NSBitmapImageRep(cgImage: try #require(renderer.cgImage)), 50, 31)
        }
        let still = try sample(0), half = try sample(0.5), peak = try sample(1)
        #expect(zip(peak, [133.9, 199.7, 251.1]).allSatisfy { abs($0 - $1) <= 3 }, "peak \(peak)")
        #expect(zip(still, peak).contains { abs($0 - $1) > 8 }, "the still gel \(still) differs from the peak \(peak)")
        #expect(zip(half, zip(still, peak)).allSatisfy { abs($0 - ($1.0 + $1.1) / 2) <= 3 }, "half way \(half) between \(still) and \(peak)")
    }

    @Test("a recipe with no pulse draws the same whatever phase it is given")
    func noPulse() throws {
        let recipe = try recipe(.water, .button)
        let a = try draw(recipe, size: CGSize(width: 100, height: 44))
        let view = RecipeSurface(recipe: recipe, theme: .water, dark: false, size: CGSize(width: 100, height: 44), backdrop: nil, pulsePhase: 1)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let b = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        for y in stride(from: 2, to: 42, by: 5) { #expect(try near(level(a, 50, y), level(b, 50, y), 0.5), "row \(y)") }
    }

    // MARK: Water push button (10.3)

    @Test("a Water button has a #6D6D6D outline on its top row and a hard step in its fill at 55% of the height")
    func button() throws {
        let rep = try draw(recipe(.water, .button), size: CGSize(width: 100, height: 44))
        #expect(try near(level(rep, 50, 0), 0x6D))
        let above = try level(rep, 50, 22)
        let below = try level(rep, 50, 26)
        #expect(above - below > 10, "above the step \(above), below \(below)")
        #expect(above > 225 && above < 245)
    }

    @Test("a held button is blue where the rest button is grey")
    func pressed() throws {
        let rest = try draw(recipe(.water, .button), size: CGSize(width: 100, height: 44))
        let held = try draw(recipe(.water, .button, .active), size: CGSize(width: 100, height: 44))
        let r = try #require(rest.colorAt(x: 50, y: 30))
        let h = try #require(held.colorAt(x: 50, y: 30))
        #expect(abs(r.redComponent - r.blueComponent) < 0.02, "rest is grey")
        #expect(h.blueComponent - h.redComponent > 0.1, "held is blue")
    }

    @Test("the default button at rest is the darkest frame of the live pulse: #24248E top row, a hard step at 45% from #6CA4E0 to #3C87DA")
    func defaultGel() throws {
        let rep = try draw(recipe(.water, .buttonDefault), size: CGSize(width: 100, height: 44))
        #expect(try near(level(rep, 50, 0), 0x24, 2), "the navy top row")
        // closed form: red between the stops either side of the row's position (row + 0.5) / 44
        #expect(try near(level(rep, 50, 17), 110.5, 3), "above the step, between #72A5DA at 32.5% and #6CA4E0 at 45%")
        #expect(try near(level(rep, 50, 22), 67.3, 3), "below the step, between #3C87DA at 45% and #4591E3 at 52.5%")
    }

    // MARK: Water window pinstripe (10.0)

    @Test("the window's pinstripe repeats #F1F1F1 #FFFFFF #F1F1F1 #EAEAEA down the rows, inside a #7E7E7E outline")
    func pinstripe() throws {
        let rep = try draw(recipe(.water, .window, .rest), size: CGSize(width: 120, height: 60))
        #expect(try near(level(rep, 60, 0), 0x7E))
        #expect(try near(level(rep, 60, 9), 0xFF, 2), "row 9 is the second row of its tile")
        #expect(try near(level(rep, 60, 11), 0xEA, 2), "row 11 is the fourth")
        #expect(try near(level(rep, 60, 10), 0xF1, 2))
    }

    // MARK: Water field (10.3)

    @Test("a field's top is #7C7C7C then #C3C3C3, and its foot #7C7C7C then #DDDDDD")
    func field() throws {
        let rep = try draw(recipe(.water, .field), size: CGSize(width: 120, height: 22))
        #expect(try near(level(rep, 60, 0), 0x7C) && near(level(rep, 60, 1), 0xC3))
        #expect(try near(level(rep, 60, 21), 0x7C) && near(level(rep, 60, 20), 0xDD))
    }

    @Test("three stripes all round run outside in: rows 0, 1 and 2 are the first, second and third, and the fill shows from row 3")
    func stripesOutsideIn() throws {
        let water = Theme.water
        let stripes = try [("#000000", 1.0), ("#808080", 1.0), ("#FFFFFF", 1.0)].map { hexValue, width -> EdgeStep in
            let name = "stripe" + hexValue.dropFirst()
            return try EdgeStep(colour: ColourReference(source: name), width: width)
        }
        var theme = water
        for (hexValue, _) in [("#000000", 1.0), ("#808080", 1.0), ("#FFFFFF", 1.0)] {
            let value = try #require(ColorValue(hex: hexValue))
            theme.palette.extras["stripe" + hexValue.dropFirst()] = Adaptive(light: value)
        }
        let edges = Edges(top: stripes, leading: stripes, bottom: stripes, trailing: stripes)
        let flat = SurfaceRecipe(layers: [.fill(ColourReference(source: "stripe000000"))], edges: edges, radius: .uniform(0), backdropBlur: nil,
                                 ink: ColourReference(source: "stripe000000"), scale: .free)
        let rep = try draw(flat, theme: theme, size: CGSize(width: 40, height: 40))
        #expect(try near(level(rep, 20, 0), 0, 1) && near(level(rep, 20, 1), 0x80, 1) && near(level(rep, 20, 2), 0xFF, 1))
        #expect(try near(level(rep, 0, 20), 0, 1) && near(level(rep, 1, 20), 0x80, 1) && near(level(rep, 2, 20), 0xFF, 1))
        #expect(try near(level(rep, 20, 39), 0, 1) && near(level(rep, 20, 38), 0x80, 1))
        #expect(try near(level(rep, 20, 20), 0, 1), "the fill is the black stripe000000")
    }

    // MARK: Glass

    @Test("liquid glass's field over a flat 128 reads 0.33*218 + 0.67*128 = 158 inside, and its backdrop outside is untouched")
    func glassField() throws {
        let stage = CGSize(width: 200, height: 100)
        let at = CGPoint(x: 40, y: 20)
        let size = CGSize(width: 120, height: 44)
        let theme = Theme.liquidGlass
        let glass = try recipe(theme, .field)
        let view = ZStack(alignment: .topLeading) {
            BackdropView(.grey(128)).frame(width: stage.width, height: stage.height)
            RecipeSurface(recipe: glass, theme: theme, dark: false, size: size, backdrop: RecipeBackdrop(kind: .grey(128), stage: stage, origin: at)).offset(x: at.x, y: at.y)
        }.frame(width: stage.width, height: stage.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let rep = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        #expect(try near(level(rep, 100, 40), 0.33 * 218 + 0.67 * 128, 3))
        #expect(try near(level(rep, 5, 5), 128, 1))
    }

    // MARK: Every recipe

    @Test("every recipe of every registered theme draws at its size without trapping")
    func everything() throws {
        for theme in Theme.all {
            for (role, states) in theme.surfaces?.recipes ?? [:] {
                for (state, recipe) in states {
                    let size = RecipeSurface.defaultSize(for: role)
                    let rep = try draw(recipe, theme: theme, size: size)
                    #expect(rep.pixelsWide == Int(size.width) && rep.pixelsHigh == Int(size.height), Comment(rawValue: "\(theme.id) \(role.rawValue) \(state.rawValue)"))
                }
            }
        }
    }
}
#endif
