#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// What to do with an image whose effective resolution is under ``ImageTokens/minimumDPI``. Open: an action may be added in a
/// minor release.
public enum MinimumDPIAction: String, Sendable, Hashable, Codable, CaseIterable {
    /// Draw it and record the effective resolution as a warning. The default: a 2x screen capture is a legitimate image.
    case draw
    /// Reduce the slot, one size step at a time down to the thumbnail, until the resolution reaches the minimum.
    case shrinkSlot
    /// Replace the image with a placeholder in the same slot.
    case placeholder
    /// Refuse: for professional output.
    case fail
}

/// Where an effective resolution stands against the policy. Open.
public enum ImageDPIStatus: String, Sendable, Hashable, Codable, CaseIterable {
    /// Under the minimum: the ``MinimumDPIAction`` applies.
    case belowMinimum
    /// At or over the minimum and under the target: drawn, with a note.
    case belowTarget
    /// At or over the target: downsample to the target before drawing.
    case meetsTarget
}

/// Whether an image is cropped to its slot or shown whole. Open.
public enum ImageFitDecision: String, Sendable, Hashable, Codable, CaseIterable {
    /// Crop to the slot around the focal point.
    case fill
    /// The crop would remove more than the cap allows: show the whole image on a mat instead.
    case fitInsteadOfFill
}

/// Whether an image size reaches the edge of the page. Open.
public enum ImageBleedMode: String, Sendable, Hashable, Codable, CaseIterable {
    /// Stays inside the margins.
    case never
    /// Always runs to the page edge and the bleed.
    case always
    /// Runs to the page edge and the bleed when the page has bleed on, and to the content width otherwise.
    case whenBleedOn
}

/// What a size's height bound is a fraction of. Open.
public enum ImageHeightBasis: String, Sendable, Hashable, Codable, CaseIterable {
    /// The page height inside the margins.
    case contentHeight
    /// The page height.
    case pageHeight
}

/// A named image size, in the page grid and never in absolute points, so one token serves A5 and Tabloid.
public struct ImageSizeToken: Sendable, Hashable, Codable {
    /// The width in twelfths of the content width: 6 is half. On the 6 column compact grid the same token is half as many
    /// columns (a thumbnail of 2 twelfths is 1 of 6).
    public var twelfths: Int
    /// Whether the image runs to the page edge.
    public var bleed: ImageBleedMode
    /// The tallest the image may be, as a fraction of ``heightBasis``, or `nil` for no bound.
    public var maxHeightFraction: Double?
    /// What ``maxHeightFraction`` is a fraction of; `nil` with no bound.
    public var heightBasis: ImageHeightBasis?

    /// Creates a size.
    public init(twelfths: Int, bleed: ImageBleedMode = .never, maxHeightFraction: Double? = nil, heightBasis: ImageHeightBasis? = nil) {
        self.twelfths = twelfths
        self.bleed = bleed
        self.maxHeightFraction = maxHeightFraction
        self.heightBasis = heightBasis
    }

    /// The number of columns of `grid` this size spans: `twelfths * columns / 12`, at least 1.
    public func columns(in grid: PrintPageGridTokens) -> Int {
        min(max(twelfths * grid.columns / 12, 1), max(grid.columns, 1))
    }

    /// The width in points on a sheet, or `nil` when the grid leaves no room for it.
    ///
    /// - Parameters:
    ///   - paper: The sheet.
    ///   - grid: The grid of the sheet's paper class.
    ///   - bleed: The bleed in points, used when the size runs to the page edge.
    ///   - bleedOn: Whether the page is printed with a bleed.
    public func width(on paper: PrintPaperSize, grid: PrintPageGridTokens, bleed: Double, bleedOn: Bool) -> Double? {
        let toEdge = self.bleed == .always || (self.bleed == .whenBleedOn && bleedOn)
        if toEdge { return paper.width + 2 * bleed }
        return grid.span(columns(in: grid), on: paper.width)
    }

    /// The height bound in points on a sheet, or `nil` when the size has none.
    public func maxHeight(on paper: PrintPaperSize, grid: PrintPageGridTokens) -> Double? {
        guard let fraction = maxHeightFraction, let basis = heightBasis else { return nil }
        switch basis {
        case .contentHeight: return fraction * grid.contentHeight(on: paper.height)
        case .pageHeight: return fraction * paper.height
        }
    }
}

/// A named position of an image on the page.
public struct ImagePositionToken: Sendable, Hashable, Codable {
    /// The name: `leading`, `trailing`, `top`, `bottom`, `centred`, `fullBleed` or `margin`.
    public var name: String
    /// The margin, in points, the position needs, or `nil` for none.
    public var minimumMargin: Double?
    /// The position used when the margin is too narrow, or `nil` for none.
    public var fallback: String?

    /// Creates a position.
    public init(name: String, minimumMargin: Double? = nil, fallback: String? = nil) {
        self.name = name
        self.minimumMargin = minimumMargin
        self.fallback = fallback
    }
}

/// Where a caption and a credit go, and what they may not do.
public struct CaptionTokens: Sendable, Hashable, Codable {
    /// The placements: `below`, `beside` (for a leading or trailing image) and `overlay`.
    public var placements: [String]
    /// The placement when none is chosen.
    public var defaultPlacement: String
    /// Whether an `overlay` caption must be set on the scrim (``PrintInks/scrim``): without it, the placement is refused.
    public var overlayRequiresScrim: Bool
    /// The ink of the credit line, a field name of ``PrintInks``: the credit is a second line in the caption role.
    public var creditInk: String
    /// The smallest size, in points, a caption or credit is set in.
    public var minimumSize: Double
    /// The space between an image and its caption, in points.
    public var gap: Double

    /// Creates caption tokens.
    public init(placements: [String], defaultPlacement: String, overlayRequiresScrim: Bool, creditInk: String,
                minimumSize: Double, gap: Double) {
        self.placements = placements
        self.defaultPlacement = defaultPlacement
        self.overlayRequiresScrim = overlayRequiresScrim
        self.creditInk = creditInk
        self.minimumSize = minimumSize
        self.gap = gap
    }
}

/// Image values for paper: aspect ratios, sizes in grid columns, positions, fit and crop, resolution policy and captions.
///
/// These are data and guarantees; the print kit holds the mechanism that places an image. Every number is a plain value, so the
/// JSON reads the same on the web and in a spreadsheet. The arithmetic a guarantee depends on (effective resolution, the share a
/// crop removes, the crop window around a focal point) is here, so it is stated once.
public struct ImageTokens: Sendable, Hashable, Codable {
    /// The aspect ratios, width over height, by name: `square` 1:1, `standard` 4:3, `photo` 3:2, `wide` 16:9, `banner` 2:1,
    /// `portrait` 3:4, `portraitPhoto` 2:3, `paper` 1:root two (A series, portrait), `paperLandscape` root two:1, and `letter`
    /// 8.5:11.
    public var aspects: [String: Double]
    /// The sizes by name: `thumbnail`, `inline`, `half`, `twoThirds`, `full`, `fullBleed` and `hero`.
    public var sizes: [String: ImageSizeToken]
    /// The order a size steps down in when an image does not fit, widest first, ending at the thumbnail.
    public var sizeSteps: [String]
    /// The positions.
    public var positions: [ImagePositionToken]
    /// The fit modes: `fill` crops to the slot and `fit` shows the whole image. There is no stretch.
    public var fitModes: [String]
    /// The fit mode when none is chosen.
    public var defaultFit: String
    /// The share of an image's area a `fill` crop may remove: 0.35. Beyond it the mode is ``ImageFitDecision/fitInsteadOfFill``.
    public var maxCropFraction: Double
    /// The focal point used when an image names none: the centre.
    public var defaultFocalPoint: FocalPoint
    /// The resolution an image is downsampled to, in dots per inch.
    public var targetDPI: Int
    /// The resolution under which ``minimumDPIAction`` applies, in dots per inch.
    public var minimumDPI: Int
    /// What happens under the minimum.
    public var minimumDPIAction: MinimumDPIAction
    /// The JPEG quality, 0 to 1, for a photograph.
    public var jpegQuality: Double
    /// Whether an image must carry alt text (or be marked decorative).
    public var altTextRequired: Bool
    /// Caption and credit placement.
    public var caption: CaptionTokens

    /// A point in an image, each axis 0 to 1 from the top left.
    public struct FocalPoint: Sendable, Hashable, Codable {
        /// Horizontal, 0 (left) to 1 (right).
        public var x: Double
        /// Vertical, 0 (top) to 1 (bottom).
        public var y: Double

        /// Creates a focal point.
        public init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }
    }

    /// A window in an image, in fractions of its width and height from the top left.
    public struct CropWindow: Sendable, Hashable, Codable {
        /// The left edge, 0 to 1.
        public var x: Double
        /// The top edge, 0 to 1.
        public var y: Double
        /// The width, 0 to 1.
        public var width: Double
        /// The height, 0 to 1.
        public var height: Double

        /// Creates a window.
        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }
    }

    /// A position after the margin was checked.
    public struct ResolvedPosition: Sendable, Hashable {
        /// The position to use.
        public var name: String
        /// Whether it is the fallback and not the one asked for.
        public var fellBack: Bool

        /// Creates a resolved position.
        public init(name: String, fellBack: Bool) {
            self.name = name
            self.fellBack = fellBack
        }
    }

    /// Creates image tokens.
    public init(aspects: [String: Double], sizes: [String: ImageSizeToken], sizeSteps: [String], positions: [ImagePositionToken],
                fitModes: [String], defaultFit: String, maxCropFraction: Double, defaultFocalPoint: FocalPoint, targetDPI: Int,
                minimumDPI: Int, minimumDPIAction: MinimumDPIAction, jpegQuality: Double, altTextRequired: Bool,
                caption: CaptionTokens) {
        self.aspects = aspects
        self.sizes = sizes
        self.sizeSteps = sizeSteps
        self.positions = positions
        self.fitModes = fitModes
        self.defaultFit = defaultFit
        self.maxCropFraction = maxCropFraction
        self.defaultFocalPoint = defaultFocalPoint
        self.targetDPI = targetDPI
        self.minimumDPI = minimumDPI
        self.minimumDPIAction = minimumDPIAction
        self.jpegQuality = jpegQuality
        self.altTextRequired = altTextRequired
        self.caption = caption
    }

    /// The tokens every theme starts from: the values are the print design's and do not depend on the theme.
    public static let standard = ImageTokens(
        aspects: [
            "square": 1, "standard": 4.0 / 3, "photo": 3.0 / 2, "wide": 16.0 / 9, "banner": 2, "portrait": 3.0 / 4,
            "portraitPhoto": 2.0 / 3, "paper": 1 / 2.0.squareRoot(), "paperLandscape": 2.0.squareRoot(), "letter": 8.5 / 11,
        ],
        sizes: [
            "thumbnail": ImageSizeToken(twelfths: 2),
            "inline": ImageSizeToken(twelfths: 4),
            "half": ImageSizeToken(twelfths: 6),
            "twoThirds": ImageSizeToken(twelfths: 8),
            "full": ImageSizeToken(twelfths: 12, maxHeightFraction: 0.60, heightBasis: .contentHeight),
            "fullBleed": ImageSizeToken(twelfths: 12, bleed: .always, maxHeightFraction: 1, heightBasis: .pageHeight),
            "hero": ImageSizeToken(twelfths: 12, bleed: .whenBleedOn, maxHeightFraction: 0.45, heightBasis: .pageHeight),
        ],
        sizeSteps: ["full", "twoThirds", "half", "inline", "thumbnail"],
        positions: [
            ImagePositionToken(name: "leading"), ImagePositionToken(name: "trailing"), ImagePositionToken(name: "top"),
            ImagePositionToken(name: "bottom"), ImagePositionToken(name: "centred"), ImagePositionToken(name: "fullBleed"),
            ImagePositionToken(name: "margin", minimumMargin: PrintUnits.points(inches: 1.5), fallback: "trailing"),
        ],
        fitModes: ["fill", "fit"], defaultFit: "fill", maxCropFraction: 0.35, defaultFocalPoint: FocalPoint(x: 0.5, y: 0.5),
        targetDPI: 300, minimumDPI: 150, minimumDPIAction: .draw, jpegQuality: 0.85, altTextRequired: true,
        caption: CaptionTokens(placements: ["below", "beside", "overlay"], defaultPlacement: "below", overlayRequiresScrim: true,
                               creditInk: "secondaryText", minimumSize: PrintTypeScale.minimumSize, gap: 6))

    // MARK: Aspect and size arithmetic

    /// The height for a width at an aspect ratio (width over height), or `nil` for a ratio that is not positive and finite, or
    /// a width that is not finite or is negative.
    public static func height(forWidth width: Double, aspectRatio: Double) -> Double? {
        guard aspectRatio.isFinite, aspectRatio > 0, width.isFinite, width >= 0 else { return nil }
        return width / aspectRatio
    }

    /// The height for a width at a named aspect, or `nil` for an unknown name or a width that has no height.
    public func height(forWidth width: Double, aspect name: String) -> Double? {
        guard let ratio = aspects[name] else { return nil }
        return Self.height(forWidth: width, aspectRatio: ratio)
    }

    /// The position to use for a name given the page's outer margin in points, or `nil` for an unknown name.
    ///
    /// A position that needs a wider margin than the page has falls back to its ``ImagePositionToken/fallback`` (`margin` falls
    /// back to `trailing`), and says so.
    public func resolvedPosition(_ name: String, margin: Double) -> ResolvedPosition? {
        guard let position = positions.first(where: { $0.name == name }) else { return nil }
        guard let needed = position.minimumMargin, !(margin >= needed), let fallback = position.fallback else {
            return ResolvedPosition(name: name, fellBack: false)
        }
        return ResolvedPosition(name: fallback, fellBack: true)
    }

    // MARK: Resolution arithmetic

    /// The effective resolution of an image drawn `widthPoints` wide: `pixels / (widthPoints / 72)`, or `nil` for a width that is
    /// not positive and finite or an image with no pixels.
    public func effectiveDPI(pixels: Int, widthPoints: Double) -> Double? {
        guard pixels > 0, widthPoints.isFinite, widthPoints > 0 else { return nil }
        let inches = widthPoints / PrintUnits.pointsPerInch
        guard inches > 0 else { return nil }
        return Double(pixels) / inches
    }

    /// Where a resolution stands: under the minimum, under the target, or at the target.
    public func dpiStatus(_ dpi: Double) -> ImageDPIStatus {
        if dpi < Double(minimumDPI) { return .belowMinimum }
        if dpi < Double(targetDPI) { return .belowTarget }
        return .meetsTarget
    }

    /// The pixel width an image drawn `widthPoints` wide is downsampled to: `widthPoints / 72 * targetDPI`, rounded, or `nil`
    /// for a width that is not positive and finite.
    public func targetPixelWidth(forWidthPoints widthPoints: Double) -> Int? {
        guard widthPoints.isFinite, widthPoints > 0 else { return nil }
        let pixels = (widthPoints / PrintUnits.pointsPerInch * Double(targetDPI)).rounded()
        guard pixels >= 1, pixels < Double(Int32.max) else { return nil }
        return Int(pixels)
    }

    // MARK: Crop arithmetic

    /// The share of an image's area a cover crop removes to fill a slot: `1 - min(a, b) / max(a, b)` for the two aspects, or
    /// `nil` for an aspect that is not positive and finite.
    ///
    /// A 3:2 image in a square slot loses a third; the A-series image in the A4 page plus 3 mm of bleed loses 0.8%.
    public static func cropFraction(imageAspect: Double, slotAspect: Double) -> Double? {
        guard imageAspect.isFinite, slotAspect.isFinite, imageAspect > 0, slotAspect > 0 else { return nil }
        return 1 - min(imageAspect, slotAspect) / max(imageAspect, slotAspect)
    }

    /// Whether the image is cropped to the slot or shown whole: ``ImageFitDecision/fill`` when the crop removes no more than
    /// ``maxCropFraction`` (the cap itself is allowed), otherwise ``ImageFitDecision/fitInsteadOfFill``. An aspect that cannot be
    /// measured is shown whole.
    public func fitMode(imageAspect: Double, slotAspect: Double) -> ImageFitDecision {
        guard let crop = Self.cropFraction(imageAspect: imageAspect, slotAspect: slotAspect) else { return .fitInsteadOfFill }
        return crop <= maxCropFraction + 1e-12 ? .fill : .fitInsteadOfFill
    }

    /// The crop window that fills a slot of `slotAspect` from an image of `imageAspect`, as fractions of the image, placed as
    /// close to centred on `focal` as the image's edges allow, so the focal point is always inside it. `nil` for an aspect that
    /// is not positive and finite, or a focal point that is not finite; a focal point outside 0 to 1 is clamped to it.
    public static func cropWindow(imageAspect: Double, slotAspect: Double, focal: FocalPoint) -> CropWindow? {
        guard imageAspect.isFinite, slotAspect.isFinite, imageAspect > 0, slotAspect > 0, focal.x.isFinite, focal.y.isFinite else {
            return nil
        }
        let fx = min(max(focal.x, 0), 1)
        let fy = min(max(focal.y, 0), 1)
        let width: Double
        let height: Double
        if imageAspect > slotAspect {
            width = slotAspect / imageAspect
            height = 1
        } else {
            width = 1
            height = imageAspect / slotAspect
        }
        // Every operand is finite (the inputs were checked and width and height are in 0...1), so the window is placed with
        // comparisons: as far toward the focal point as the image's edge allows, and never outside it.
        let wantedX = fx - width / 2
        let wantedY = fy - height / 2
        let lastX = 1 - width
        let lastY = 1 - height
        let x = wantedX < 0 ? 0 : (wantedX > lastX ? lastX : wantedX)
        let y = wantedY < 0 ? 0 : (wantedY > lastY ? lastY : wantedY)
        return CropWindow(x: x, y: y, width: width, height: height)
    }
}
