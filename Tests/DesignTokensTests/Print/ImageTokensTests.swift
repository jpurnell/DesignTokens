import Foundation
import Testing
import DesignTokens

@Suite("Print: image tokens, aspect arithmetic, sizes in columns, DPI, crop and focal point")
struct ImageTokensTests {
    private func images() throws -> ImageTokens { try PrintTokens.make(for: .swiss).images }

    @Test("the aspect ratios are width over height: 1:1, 4:3, 3:2, 16:9, 2:1, 3:4, 2:3 and the A series")
    func aspects() throws {
        let a = try images().aspects
        #expect(a["square"] == 1)
        #expect(near(try #require(a["standard"]), 4.0 / 3, 1e-12))
        #expect(near(try #require(a["photo"]), 1.5, 1e-12))
        #expect(near(try #require(a["wide"]), 16.0 / 9, 1e-12))
        #expect(a["banner"] == 2)
        #expect(near(try #require(a["portrait"]), 0.75, 1e-12))
        #expect(near(try #require(a["portraitPhoto"]), 2.0 / 3, 1e-12))
        #expect(near(try #require(a["paper"]), 1 / 2.0.squareRoot(), 1e-12), "A series portrait: 1 : root two")
        #expect(near(try #require(a["paperLandscape"]), 2.0.squareRoot(), 1e-12))
        #expect(near(try #require(a["letter"]), 8.5 / 11, 1e-12))
        #expect(Set(a.keys) == ["square", "standard", "photo", "wide", "banner", "portrait", "portraitPhoto", "paper",
                                "paperLandscape", "letter"])
        #expect(a.values.allSatisfy { $0 > 0 && $0.isFinite })
        // A portrait ratio and its landscape twin multiply to 1.
        #expect(near(try #require(a["portrait"]) * (4.0 / 3), 1, 1e-12))
    }

    @Test("height from width and aspect, and the guard against a zero or non-finite ratio")
    func heightFromWidth() throws {
        let tokens = try images()
        #expect(near(try #require(tokens.height(forWidth: 300, aspect: "photo")), 200))
        #expect(near(try #require(tokens.height(forWidth: 160, aspect: "wide")), 90))
        #expect(tokens.height(forWidth: 300, aspect: "nosuch") == nil)
        #expect(tokens.height(forWidth: .nan, aspect: "photo") == nil)
        #expect(tokens.height(forWidth: -1, aspect: "photo") == nil)
        #expect(tokens.height(forWidth: 0, aspect: "photo") == 0)
        #expect(ImageTokens.height(forWidth: 100, aspectRatio: 0) == nil, "no division by zero")
    }

    @Test("sizes are grid columns: twelfths on a 12 column grid, halved on the 6 column compact grid")
    func sizesInColumns() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let sizes = tokens.images.sizes
        #expect(Set(sizes.keys) == ["thumbnail", "inline", "half", "twoThirds", "full", "fullBleed", "hero"])
        let expected: [(String, Int, Int)] = [("thumbnail", 2, 1), ("inline", 4, 2), ("half", 6, 3), ("twoThirds", 8, 4),
                                              ("full", 12, 6)]
        for (name, twelve, six) in expected {
            let size = try #require(sizes[name])
            #expect(size.columns(in: tokens.grids.standard) == twelve, "\(name)")
            #expect(size.columns(in: tokens.grids.large) == twelve, "\(name)")
            #expect(size.columns(in: tokens.grids.compact) == six, "\(name)")
        }
    }

    @Test("a size in points per paper: half of A4 is the proposal's 235.65 pt and thumbnail never has no width")
    func sizesInPoints() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let half = try #require(tokens.images.sizes["half"])
        #expect(near(try #require(half.width(on: .a4, grid: tokens.grid(for: .a4), bleed: tokens.bleed.bleed, bleedOn: false)),
                     235.6378, 0.01))
        // The same token on A5 (compact) is 3 of 6 columns: half the content width less half a gutter.
        let a5 = tokens.grid(for: .a5)
        #expect(near(try #require(half.width(on: .a5, grid: a5, bleed: tokens.bleed.bleed, bleedOn: false)),
                     (PrintPaperSize.a5.width - 72 - 16) / 2))
        for paper in [PrintPaperSize.a5, .a4, .letter, .a3, .tabloid] {
            let grid = tokens.grid(for: paper)
            for (name, size) in tokens.images.sizes {
                let width = try #require(size.width(on: paper, grid: grid, bleed: tokens.bleed.bleed, bleedOn: false), "\(name) \(paper.name)")
                #expect(width > 0 && width <= paper.width + 2 * tokens.bleed.bleed, "\(name) \(paper.name)")
            }
        }
    }

    @Test("full bleed is the page and the bleed; hero is the page and the bleed only when bleed is on")
    func bleedSizes() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let bleed = tokens.bleed.bleed
        let grid = tokens.grid(for: .a4)
        let fullBleed = try #require(tokens.images.sizes["fullBleed"])
        let hero = try #require(tokens.images.sizes["hero"])
        let full = try #require(tokens.images.sizes["full"])
        let page = PrintPaperSize.a4.width
        #expect(near(try #require(fullBleed.width(on: .a4, grid: grid, bleed: bleed, bleedOn: false)), page + 2 * bleed))
        #expect(near(try #require(hero.width(on: .a4, grid: grid, bleed: bleed, bleedOn: true)), page + 2 * bleed))
        #expect(near(try #require(hero.width(on: .a4, grid: grid, bleed: bleed, bleedOn: false)), page - 108))
        #expect(near(try #require(full.width(on: .a4, grid: grid, bleed: bleed, bleedOn: true)), page - 108), "full never bleeds")
    }

    @Test("height bounds: full is 60% of the content height, hero 45% of the page, fullBleed the page")
    func heightBounds() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let grid = tokens.grid(for: .a4)
        let contentHeight = PrintPaperSize.a4.height - 108
        func bound(_ name: String) throws -> Double? {
            try #require(tokens.images.sizes[name]).maxHeight(on: .a4, grid: grid)
        }
        #expect(near(try #require(try bound("full")), 0.6 * contentHeight))
        #expect(near(try #require(try bound("hero")), 0.45 * PrintPaperSize.a4.height))
        #expect(near(try #require(try bound("fullBleed")), PrintPaperSize.a4.height))
        #expect(try bound("half") == nil)
        #expect(try bound("thumbnail") == nil)
    }

    @Test("the step-down ladder runs from full to thumbnail and names only sizes that exist")
    func ladder() throws {
        let tokens = try images()
        #expect(tokens.sizeSteps == ["full", "twoThirds", "half", "inline", "thumbnail"])
        #expect(tokens.sizeSteps.allSatisfy { tokens.sizes.keys.contains($0) })
        let widths = tokens.sizeSteps.compactMap { tokens.sizes[$0]?.twelfths }
        #expect(widths == widths.sorted(by: >), "each step is narrower than the last")
    }

    @Test("positions: leading, trailing, top, bottom, centred, fullBleed and margin; margin needs 1.5 in or falls back")
    func positions() throws {
        let tokens = try images()
        #expect(tokens.positions.map(\.name) == ["leading", "trailing", "top", "bottom", "centred", "fullBleed", "margin"])
        #expect(tokens.resolvedPosition("leading", margin: 54) == ImageTokens.ResolvedPosition(name: "leading", fellBack: false))
        #expect(tokens.resolvedPosition("margin", margin: 108) == ImageTokens.ResolvedPosition(name: "margin", fellBack: false))
        #expect(tokens.resolvedPosition("margin", margin: 107.9) == ImageTokens.ResolvedPosition(name: "trailing", fellBack: true))
        #expect(tokens.resolvedPosition("margin", margin: 54)?.fellBack == true)
        #expect(tokens.resolvedPosition("nosuch", margin: 54) == nil)
        // A 1 in large margin is under the 1.5 in the position needs, so on every shipped paper class `margin` falls back.
        for name in PaperClassName.allCases {
            let grid = try PrintTokens.make(for: .swiss).grids[name]
            #expect(tokens.resolvedPosition("margin", margin: grid.margins.trailing)?.fellBack == true, "\(name)")
        }
    }

    // MARK: Resolution

    @Test("DPI policy: 300 target, 150 minimum, the action below the minimum is draw, and the data says so")
    func dpiPolicy() throws {
        let tokens = try images()
        #expect(tokens.targetDPI == 300 && tokens.minimumDPI == 150)
        #expect(tokens.minimumDPIAction == .draw)
        #expect(near(tokens.jpegQuality, 0.85, 1e-12))
        #expect(MinimumDPIAction.allCases == [.draw, .shrinkSlot, .placeholder, .fail])
        #expect(tokens.altTextRequired)
    }

    @Test("the proposal's DPI trace: 6000 px in a half slot on A4 is 1833 dpi and 982 px at 300 dpi")
    func dpiTrace() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let width = try #require(tokens.images.sizes["half"]).width(on: .a4, grid: tokens.grid(for: .a4),
                                                                    bleed: tokens.bleed.bleed, bleedOn: false)
        let points = try #require(width)
        let inches = points / 72
        #expect(near(inches, 3.2728, 0.001))
        let dpi6000 = try #require(tokens.images.effectiveDPI(pixels: 6000, widthPoints: points))
        #expect(near(dpi6000, 6000 / inches, 1e-9))
        #expect(near(dpi6000, 1833.2, 0.5))
        #expect(tokens.images.dpiStatus(dpi6000) == .meetsTarget)
        #expect(tokens.images.targetPixelWidth(forWidthPoints: points) == 982)
        // 1200 px: 366.6 dpi, drawn as it is.
        let dpi1200 = try #require(tokens.images.effectiveDPI(pixels: 1200, widthPoints: points))
        #expect(near(dpi1200, 366.7, 0.2))
        #expect(tokens.images.dpiStatus(dpi1200) == .meetsTarget)
        // 600 px: 183 dpi, above the minimum, under the target: a note.
        let dpi600 = try #require(tokens.images.effectiveDPI(pixels: 600, widthPoints: points))
        #expect(near(dpi600, 183.3, 0.2))
        #expect(tokens.images.dpiStatus(dpi600) == .belowTarget)
        // 400 px: 122 dpi, under the minimum.
        let dpi400 = try #require(tokens.images.effectiveDPI(pixels: 400, widthPoints: points))
        #expect(near(dpi400, 122.2, 0.2))
        #expect(tokens.images.dpiStatus(dpi400) == .belowMinimum)
    }

    @Test("DPI status edges: exactly the minimum and exactly the target pass their band")
    func dpiEdges() throws {
        let tokens = try images()
        #expect(tokens.dpiStatus(150) == .belowTarget)
        #expect(tokens.dpiStatus(149.999) == .belowMinimum)
        #expect(tokens.dpiStatus(300) == .meetsTarget)
        #expect(tokens.dpiStatus(299.999) == .belowTarget)
    }

    @Test("no DPI for a zero, negative or non-finite width or pixel count, and no pixel width for them either")
    func dpiGuards() throws {
        let tokens = try images()
        #expect(tokens.effectiveDPI(pixels: 100, widthPoints: 0) == nil)
        #expect(tokens.effectiveDPI(pixels: 100, widthPoints: -3) == nil)
        #expect(tokens.effectiveDPI(pixels: 100, widthPoints: .nan) == nil)
        #expect(tokens.effectiveDPI(pixels: 0, widthPoints: 100) == nil, "a 0 pixel image is rejected, not 0 dpi")
        #expect(tokens.effectiveDPI(pixels: -4, widthPoints: 100) == nil)
        #expect(tokens.targetPixelWidth(forWidthPoints: 0) == nil)
        #expect(tokens.targetPixelWidth(forWidthPoints: .infinity) == nil)
        #expect(tokens.targetPixelWidth(forWidthPoints: 72) == 300)
    }

    // MARK: Crop and focal point

    @Test("crop cap 35%: the share of the image a cover crop removes is 1 - min/max of the two aspects")
    func cropFraction() throws {
        let tokens = try images()
        #expect(near(tokens.maxCropFraction, 0.35, 1e-12))
        #expect(near(try #require(ImageTokens.cropFraction(imageAspect: 1.5, slotAspect: 1.5)), 0))
        #expect(near(try #require(ImageTokens.cropFraction(imageAspect: 1.5, slotAspect: 1)), 1 - 1 / 1.5), "3:2 in a square loses a third")
        #expect(near(try #require(ImageTokens.cropFraction(imageAspect: 1, slotAspect: 1.5)), 1 - 1 / 1.5), "symmetric")
        #expect(near(try #require(ImageTokens.cropFraction(imageAspect: 20, slotAspect: 1)), 0.95), "a 20:1 strip in a square")
        // The proposal's A4 full-bleed trace: root-two image into the page plus 3 mm all round, 0.8% of the height.
        let slot = (PrintPaperSize.a4.width + 2 * PrintUnits.points(millimetres: 3))
            / (PrintPaperSize.a4.height + 2 * PrintUnits.points(millimetres: 3))
        let paperAspect = try #require(tokens.aspects["paper"])
        let crop = try #require(ImageTokens.cropFraction(imageAspect: paperAspect, slotAspect: slot))
        #expect(near(crop, 0.0081, 0.0005), "\(crop)")
        #expect(ImageTokens.cropFraction(imageAspect: 0, slotAspect: 1) == nil)
        #expect(ImageTokens.cropFraction(imageAspect: 1, slotAspect: -1) == nil)
        #expect(ImageTokens.cropFraction(imageAspect: .nan, slotAspect: 1) == nil)
    }

    @Test("fill crops to the slot up to the cap; beyond it the mode is fit, which keeps the whole image")
    func fitMode() throws {
        let tokens = try images()
        #expect(tokens.fitModes == ["fill", "fit"], "never stretch")
        #expect(tokens.defaultFit == "fill")
        #expect(tokens.fitMode(imageAspect: 1.5, slotAspect: 1.5) == .fill)
        #expect(tokens.fitMode(imageAspect: 1.5, slotAspect: 1) == .fill, "33.3% is under the cap")
        #expect(tokens.fitMode(imageAspect: 4.0 / 3, slotAspect: 2) == .fill, "33.3%")
        #expect(tokens.fitMode(imageAspect: 1.5, slotAspect: 1.5 * 0.65) == .fill, "exactly the cap is allowed")
        #expect(tokens.fitMode(imageAspect: 1.5, slotAspect: 1.5 * 0.649) == .fitInsteadOfFill)
        #expect(tokens.fitMode(imageAspect: 20, slotAspect: 1) == .fitInsteadOfFill)
        #expect(tokens.fitMode(imageAspect: 0, slotAspect: 1) == .fitInsteadOfFill, "no aspect, no crop")
    }

    @Test("a crop window has the slot's aspect, stays inside the image and never discards the focal point")
    func cropWindow() throws {
        let tokens = try images()
        #expect(tokens.defaultFocalPoint == ImageTokens.FocalPoint(x: 0.5, y: 0.5))
        // A 3:2 image into a square: a 2/3-wide window, centred by default.
        let centred = try #require(ImageTokens.cropWindow(imageAspect: 1.5, slotAspect: 1, focal: tokens.defaultFocalPoint))
        #expect(near(centred.width, 2.0 / 3, 1e-12) && near(centred.height, 1, 1e-12))
        #expect(near(centred.x, 1.0 / 6, 1e-12) && near(centred.y, 0, 1e-12))
        // A focal point near the left edge pulls the window to the left edge, and is still inside it.
        let left = try #require(ImageTokens.cropWindow(imageAspect: 1.5, slotAspect: 1, focal: .init(x: 0.05, y: 0.5)))
        #expect(near(left.x, 0, 1e-12))
        #expect(left.x <= 0.05 && 0.05 <= left.x + left.width)
        // And the right edge.
        let right = try #require(ImageTokens.cropWindow(imageAspect: 1.5, slotAspect: 1, focal: .init(x: 1, y: 0.5)))
        #expect(near(right.x + right.width, 1, 1e-12))
        // Taller image into a wide slot: the window is full width, short, and follows the focal point vertically.
        let tall = try #require(ImageTokens.cropWindow(imageAspect: 0.75, slotAspect: 1.5, focal: .init(x: 0.5, y: 0.1)))
        #expect(near(tall.width, 1, 1e-12) && near(tall.y, 0, 1e-12) && tall.height < 1)
        // Property over a grid of focal points and aspects: the window's own aspect is the slot's, it is inside the image, it holds the focal point.
        for imageAspect in [0.5, 0.75, 1.0, 1.5, 2.0, 5.0] {
            for slotAspect in [0.5, 1.0, 1.5, 2.0] {
                for fx in stride(from: 0.0, through: 1.0, by: 0.25) {
                    for fy in stride(from: 0.0, through: 1.0, by: 0.25) {
                        let w = try #require(ImageTokens.cropWindow(imageAspect: imageAspect, slotAspect: slotAspect,
                                                                    focal: .init(x: fx, y: fy)))
                        #expect(w.x >= -1e-12 && w.y >= -1e-12 && w.x + w.width <= 1 + 1e-12 && w.y + w.height <= 1 + 1e-12)
                        #expect(w.x <= fx + 1e-12 && fx <= w.x + w.width + 1e-12, "x \(imageAspect) \(slotAspect) \(fx)")
                        #expect(w.y <= fy + 1e-12 && fy <= w.y + w.height + 1e-12, "y \(imageAspect) \(slotAspect) \(fy)")
                        // Window aspect in image units: (w.width * imageAspect) / w.height is the slot's.
                        #expect(near(w.width * imageAspect / w.height, slotAspect, 1e-9))
                    }
                }
            }
        }
        // A focal point outside 0...1 is clamped, a non-finite one is refused.
        let clamped = try #require(ImageTokens.cropWindow(imageAspect: 1.5, slotAspect: 1, focal: .init(x: -3, y: 9)))
        #expect(near(clamped.x, 0, 1e-12) && near(clamped.y, 0, 1e-12), "a focal point past the corner is the corner")
        #expect(ImageTokens.cropWindow(imageAspect: 1.5, slotAspect: 1, focal: .init(x: .nan, y: 0)) == nil)
        #expect(ImageTokens.cropWindow(imageAspect: 0, slotAspect: 1, focal: .init(x: 0.5, y: 0.5)) == nil)
    }

    // MARK: Captions

    @Test("captions: below by default, beside or overlay; overlay needs the scrim; never below 8 pt")
    func captions() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let caption = tokens.images.caption
        #expect(caption.placements == ["below", "beside", "overlay"])
        #expect(caption.defaultPlacement == "below")
        #expect(caption.overlayRequiresScrim)
        #expect(caption.creditInk == "secondaryText")
        #expect(caption.minimumSize == 8)
        #expect(caption.gap > 0)
        for name in PaperClassName.allCases {
            #expect(tokens.type.caption[name].size >= caption.minimumSize)
        }
        // The scrim the overlay draws on is one of the contrast pairs.
        #expect(tokens.pairs.contains { $0.name == "onScrim on scrim" })
    }
}
