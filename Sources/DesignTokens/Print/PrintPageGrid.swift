#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The margins of a page, in points.
public struct PrintMargins: Sendable, Hashable, Codable {
    /// The top margin.
    public var top: Double
    /// The bottom margin.
    public var bottom: Double
    /// The leading (left) margin.
    public var leading: Double
    /// The trailing (right) margin.
    public var trailing: Double

    /// Creates margins.
    public init(top: Double, bottom: Double, leading: Double, trailing: Double) {
        self.top = top
        self.bottom = bottom
        self.leading = leading
        self.trailing = trailing
    }

    /// The same margin on every side.
    public init(all margin: Double) {
        self.init(top: margin, bottom: margin, leading: margin, trailing: margin)
    }
}

/// The page grid of one paper class: columns, gutter, margins and the baseline unit, all in points.
///
/// Every width is arithmetic on a paper's width, so the same token serves A5 and Tabloid: a column is
/// `(content - (columns - 1) * gutter) / columns`, and a span of `n` columns is `n * column + (n - 1) * gutter`. On A4 with 54 pt
/// margins and a 16 pt gutter, six of twelve columns is 235.64 pt, 3.273 in.
public struct PrintPageGridTokens: Sendable, Hashable, Codable {
    /// The number of columns: 6 on a compact sheet, 12 otherwise.
    public var columns: Int
    /// The gutter between columns, in points (the screen grid's 16).
    public var gutter: Double
    /// The page margins, in points.
    public var margins: PrintMargins
    /// The baseline unit, in points: the body leading of the class, so text on a grid lines up.
    public var baseline: Double

    /// Creates a grid.
    public init(columns: Int, gutter: Double, margins: PrintMargins, baseline: Double) {
        self.columns = columns
        self.gutter = gutter
        self.margins = margins
        self.baseline = baseline
    }

    /// The width inside the margins of a page `pageWidth` points wide.
    public func contentWidth(on pageWidth: Double) -> Double {
        pageWidth - margins.leading - margins.trailing
    }

    /// The height inside the margins of a page `pageHeight` points tall.
    public func contentHeight(on pageHeight: Double) -> Double {
        pageHeight - margins.top - margins.bottom
    }

    /// The width of one column on a page `pageWidth` points wide, or 0 when the margins and gutters leave no room.
    public func columnWidth(on pageWidth: Double) -> Double {
        guard columns >= 1, pageWidth.isFinite else { return 0 }
        let room = contentWidth(on: pageWidth) - Double(columns - 1) * gutter
        guard room > 0 else { return 0 }
        return room / Double(columns)
    }

    /// The width of `count` columns and the gutters between them, or `nil` when `count` is outside `1...columns` or the page
    /// has no room for a column.
    public func span(_ count: Int, on pageWidth: Double) -> Double? {
        guard count >= 1, count <= columns else { return nil }
        let column = columnWidth(on: pageWidth)
        guard column > 0 else { return nil }
        return Double(count) * column + Double(count - 1) * gutter
    }

    /// The left edge of a column (1-based) on a page `pageWidth` points wide, or `nil` outside `1...columns` or with no room.
    public func columnX(_ column: Int, on pageWidth: Double) -> Double? {
        guard column >= 1, column <= columns else { return nil }
        let width = columnWidth(on: pageWidth)
        guard width > 0 else { return nil }
        return margins.leading + Double(column - 1) * (width + gutter)
    }
}

/// Bleed and crop-mark geometry, in points.
///
/// Geometry only: the media box grows, the trim box stays, and the marks are drawn in registration-safe black. The default
/// bleed is 3 mm, the marks are 5 mm long and start 3 mm from the trim (so never inside the bleed). Colour is sRGB; there is no
/// CMYK conversion (see the stability notes).
public struct PrintBleedTokens: Sendable, Hashable, Codable {
    /// The bleed beyond the trim on every side.
    public var bleed: Double
    /// The length of a crop mark.
    public var cropMarkLength: Double
    /// The distance from the trim edge to the start of a crop mark.
    public var cropMarkOffset: Double
    /// The weight a crop mark is drawn at.
    public var cropMarkWeight: Double
    /// The ink the marks are drawn in: black.
    public var registrationInk: ColorValue

    /// Creates bleed tokens.
    public init(bleed: Double, cropMarkLength: Double, cropMarkOffset: Double, cropMarkWeight: Double, registrationInk: ColorValue) {
        self.bleed = bleed
        self.cropMarkLength = cropMarkLength
        self.cropMarkOffset = cropMarkOffset
        self.cropMarkWeight = cropMarkWeight
        self.registrationInk = registrationInk
    }

    /// The default: 3 mm bleed, 5 mm marks starting 3 mm out, a 0.25 pt mark in black.
    public static let standard = PrintBleedTokens(
        bleed: PrintUnits.points(millimetres: 3), cropMarkLength: PrintUnits.points(millimetres: 5),
        cropMarkOffset: PrintUnits.points(millimetres: 3), cropMarkWeight: 0.25, registrationInk: ColorValue(RGB(rgb: 0x000000)))

    /// The page boxes of a sheet trimmed to `trimWidth` by `trimHeight`, in a media box whose origin is (0, 0), or `nil` for a
    /// sheet with no area or a non-finite size.
    ///
    /// Without crop marks the media box is the bleed box. With them the media box also holds the marks, which start
    /// `cropMarkOffset` from the trim and run `cropMarkLength` outward (and is never smaller than the bleed box).
    public func boxes(trimWidth: Double, trimHeight: Double, cropMarks: Bool) -> PrintPageBoxes? {
        guard trimWidth.isFinite, trimHeight.isFinite, trimWidth > 0, trimHeight > 0 else { return nil }
        let outer = cropMarks ? max(cropMarkOffset + cropMarkLength, bleed) : bleed
        let media = PrintRect(x: 0, y: 0, width: trimWidth + 2 * outer, height: trimHeight + 2 * outer)
        let trim = PrintRect(x: outer, y: outer, width: trimWidth, height: trimHeight)
        let bleedBox = PrintRect(x: outer - bleed, y: outer - bleed, width: trimWidth + 2 * bleed, height: trimHeight + 2 * bleed)
        return PrintPageBoxes(media: media, bleed: bleedBox, trim: trim)
    }
}

/// The boxes of a page that is printed with a bleed.
public struct PrintPageBoxes: Sendable, Hashable, Codable {
    /// The media box: the whole sheet, marks included.
    public var media: PrintRect
    /// The bleed box: the trim and the bleed.
    public var bleed: PrintRect
    /// The trim box: the finished page.
    public var trim: PrintRect

    /// Creates the boxes.
    public init(media: PrintRect, bleed: PrintRect, trim: PrintRect) {
        self.media = media
        self.bleed = bleed
        self.trim = trim
    }
}
