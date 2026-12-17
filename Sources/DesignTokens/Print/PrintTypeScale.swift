#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// One text style for paper, in points: the theme's face, weight and capitals, at a size authored for reading on a sheet.
public struct PrintTextStyle: Sendable, Hashable, Codable {
    /// The face, from the theme.
    public var family: FontFamilyRef
    /// Size in points, never below ``PrintTypeScale/minimumSize``.
    public var size: Double
    /// Weight, 100 to 900, from the theme.
    public var weight: Int
    /// Letter spacing in em, from the theme.
    public var tracking: Double
    /// Whether it is italic, from the theme.
    public var italic: Bool
    /// Whether it is set in capitals, from the theme.
    public var uppercase: Bool
    /// The unitless line height, the theme's, held to a range that reads on paper.
    public var lineHeight: Double
    /// The line to line distance in points: `size * lineHeight`, rounded to half a point, and never under the size.
    public var leading: Double

    /// Creates a style.
    public init(family: FontFamilyRef, size: Double, weight: Int, tracking: Double, italic: Bool, uppercase: Bool,
                lineHeight: Double, leading: Double) {
        self.family = family
        self.size = size
        self.weight = weight
        self.tracking = tracking
        self.italic = italic
        self.uppercase = uppercase
        self.lineHeight = lineHeight
        self.leading = leading
    }
}

/// The type scale for paper: six roles (the roles of ``TypeStyle``) in points, for each paper class.
///
/// Sizes are authored for reading a sheet, not derived from screen pixels: a handheld sheet sets body in 10 to 10.5 pt, and a
/// large sheet (A3, Tabloid), read at arm's length or pinned up, sets it in 12 pt. Nothing is under the 8 pt floor
/// (``minimumSize``), the same floor the print kit's paginator holds. The face, weight, tracking and capitals of each role are the
/// theme's, so a theme that sets its labels in small capitals does so in print.
public struct PrintTypeScale: Sendable, Hashable, Codable {
    /// The smallest size, in points, any text is set in.
    public static let minimumSize = 8.0

    /// Small capitals that name things.
    public var label: PerClass<PrintTextStyle>
    /// Captions and credits.
    public var caption: PerClass<PrintTextStyle>
    /// Running text.
    public var body: PerClass<PrintTextStyle>
    /// Group and row headings.
    public var heading: PerClass<PrintTextStyle>
    /// Page and section titles.
    public var title: PerClass<PrintTextStyle>
    /// One large statement per page.
    public var display: PerClass<PrintTextStyle>

    /// Creates a scale.
    public init(label: PerClass<PrintTextStyle>, caption: PerClass<PrintTextStyle>, body: PerClass<PrintTextStyle>,
                heading: PerClass<PrintTextStyle>, title: PerClass<PrintTextStyle>, display: PerClass<PrintTextStyle>) {
        self.label = label
        self.caption = caption
        self.body = body
        self.heading = heading
        self.title = title
        self.display = display
    }

    /// The styles of a role, for each class.
    public func styles(for role: TypeStyle) -> PerClass<PrintTextStyle> {
        switch role {
        case .label: label
        case .caption: caption
        case .body: body
        case .heading: heading
        case .title: title
        case .display: display
        }
    }

    /// The style of a role on a class of paper.
    public func style(_ role: TypeStyle, for name: PaperClassName) -> PrintTextStyle {
        styles(for: role)[name]
    }

    /// The authored sizes, in points, for a role on each class (compact, standard, large).
    static func authoredSizes(for role: TypeStyle) -> PerClass<Double> {
        switch role {
        case .label: PerClass(compact: 8, standard: 8, large: 9)
        case .caption: PerClass(compact: 8, standard: 8.5, large: 10)
        case .body: PerClass(compact: 10, standard: 10.5, large: 12)
        case .heading: PerClass(compact: 12.5, standard: 13, large: 16)
        case .title: PerClass(compact: 18, standard: 22, large: 28)
        case .display: PerClass(compact: 28, standard: 36, large: 48)
        }
    }

    /// The line height range, unitless, a role is held to: body-sized text needs air, display type is set tighter.
    static func lineHeightRange(for role: TypeStyle) -> ClosedRange<Double> {
        switch role {
        case .label, .caption, .body: 1.25 ... 1.6
        case .heading, .title, .display: 1.1 ... 1.6
        }
    }

    /// Half a point, the step the leading is rounded to.
    static let leadingStep = 0.5

    /// The style for a theme's role at a size.
    static func style(from spec: TextSpec, role: TypeStyle, size: Double) -> PrintTextStyle {
        let range = lineHeightRange(for: role)
        let raw = spec.lineHeight.isFinite ? spec.lineHeight : 1.4
        let lineHeight = min(max(raw, range.lowerBound), range.upperBound)
        let leading = max(size, (size * lineHeight / leadingStep).rounded() * leadingStep)
        return PrintTextStyle(family: spec.family, size: size, weight: spec.weight, tracking: spec.tracking, italic: spec.italic,
                              uppercase: spec.uppercase, lineHeight: lineHeight, leading: leading)
    }
}

/// The theme's text spec behind each print role.
extension TypeRoles {
    func spec(for role: TypeStyle) -> TextSpec {
        switch role {
        case .label: label
        case .caption: caption
        case .body: body
        case .heading: heading
        case .title: uiTitle
        case .display: display
        }
    }
}

/// Rule weights for paper, in points.
///
/// The hairline is 0.5 pt on a standard sheet, where an office printer draws it cleanly, and 1 pt on a compact or a large sheet,
/// where the viewing distance or the print resolution asks for more; nothing is drawn lighter than ``minimumDrawn``, below which a
/// laser printer drops the line. The section rule (3 pt) and the page rule (8 pt) keep the screen's weights.
public struct PrintRules: Sendable, Hashable, Codable {
    /// The lightest weight, in points, any rule is drawn at.
    public static let minimumDrawn = 0.5

    /// Hairlines: captions, row separation, gridlines.
    public var hairline: PerClass<Double>
    /// The new-section rule.
    public var section: Double
    /// The page-header rule.
    public var page: Double

    /// Creates the rule weights.
    public init(hairline: PerClass<Double>, section: Double, page: Double) {
        self.hairline = hairline
        self.section = section
        self.page = page
    }
}
