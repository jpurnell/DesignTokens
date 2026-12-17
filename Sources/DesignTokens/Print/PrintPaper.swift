/// The three paper classes, decided by a sheet's short edge: compact (a small sheet held in the hand), standard (the office
/// sheet) and large (read at arm's length or pinned up).
///
/// A class chooses the type scale, the grid and the hairline weight, so one token set serves A5 and Tabloid. The boundaries are
/// 504 pt (7 in) and 720 pt (10 in) of short edge: A5 (419.5) is compact; Letter, A4 and Legal (595.3 to 612) are standard; A3
/// and Tabloid (792 and over) are large. Open: a class may be added in a minor release, so switch with `@unknown default`.
public enum PaperClassName: String, Sendable, Hashable, Codable, CaseIterable {
    /// A small sheet: A5, a half-letter handout, a 4 by 6 in card.
    case compact
    /// The office sheet: Letter, A4, Legal.
    case standard
    /// A big sheet: A3, Tabloid.
    case large

    /// Short edges under this, in points, are ``compact``: 7 in.
    public static let compactBelowShortEdge = 504.0
    /// Short edges from this, in points, are ``large``: 10 in.
    public static let largeFromShortEdge = 720.0

    /// The class of a sheet with this short edge, in points, or `nil` for a length that is not a positive, finite number.
    public static func forShortEdge(_ points: Double) -> PaperClassName? {
        guard points.isFinite, points > 0 else { return nil }
        if points < compactBelowShortEdge { return .compact }
        if points < largeFromShortEdge { return .standard }
        return .large
    }

    /// The narrowest short edge, in points, a sheet of this class is taken to have when a margin is checked: 4 in, 7 in, 10 in.
    ///
    /// An override whose margins would leave no content on a sheet this narrow is refused.
    public var smallestShortEdge: Double {
        switch self {
        case .compact: 288
        case .standard: Self.compactBelowShortEdge
        case .large: Self.largeFromShortEdge
        }
    }
}

/// One value for each paper class.
///
/// Encodes as `{"compact": ..., "standard": ..., "large": ...}`, so the JSON a non-Swift reader sees has the names and not an
/// array of unlabelled pairs.
public struct PerClass<Value: Sendable & Hashable & Codable>: Sendable, Hashable, Codable {
    /// The value for ``PaperClassName/compact``.
    public var compact: Value
    /// The value for ``PaperClassName/standard``.
    public var standard: Value
    /// The value for ``PaperClassName/large``.
    public var large: Value

    /// Creates the three values.
    public init(compact: Value, standard: Value, large: Value) {
        self.compact = compact
        self.standard = standard
        self.large = large
    }

    /// Creates the same value for every class.
    public init(all value: Value) {
        self.init(compact: value, standard: value, large: value)
    }

    /// The value for a class.
    public subscript(name: PaperClassName) -> Value {
        switch name {
        case .compact: compact
        case .standard: standard
        case .large: large
        }
    }

    /// The three values transformed.
    public func map<Result: Sendable & Hashable & Codable>(_ transform: (Value) -> Result) -> PerClass<Result> {
        PerClass<Result>(compact: transform(compact), standard: transform(standard), large: transform(large))
    }
}

/// A paper class as data: its name and the range of short edges, in points, it covers.
public struct PaperClassDefinition: Sendable, Hashable, Codable {
    /// The class.
    public var name: PaperClassName
    /// The smallest short edge in the class, in points.
    public var minimumShortEdge: Double
    /// The short edge the next class starts at, in points, or `nil` for the largest class.
    public var maximumShortEdge: Double?

    /// Creates a definition.
    public init(name: PaperClassName, minimumShortEdge: Double, maximumShortEdge: Double?) {
        self.name = name
        self.minimumShortEdge = minimumShortEdge
        self.maximumShortEdge = maximumShortEdge
    }

    /// The three classes, smallest first.
    public static let all: [PaperClassDefinition] = [
        PaperClassDefinition(name: .compact, minimumShortEdge: 0, maximumShortEdge: PaperClassName.compactBelowShortEdge),
        PaperClassDefinition(name: .standard, minimumShortEdge: PaperClassName.compactBelowShortEdge,
                             maximumShortEdge: PaperClassName.largeFromShortEdge),
        PaperClassDefinition(name: .large, minimumShortEdge: PaperClassName.largeFromShortEdge, maximumShortEdge: nil),
    ]
}

/// A sheet of paper in points, portrait, so a token's arithmetic can be shown on a real size.
///
/// The print kit has its own `PaperSize`; this is the data a token needs (a width, a height, a class) and nothing more.
public struct PrintPaperSize: Sendable, Hashable, Codable {
    /// The name, such as `"A4"`.
    public var name: String
    /// The width in points, portrait.
    public var width: Double
    /// The height in points, portrait.
    public var height: Double

    /// Creates a paper size.
    public init(name: String, width: Double, height: Double) {
        self.name = name
        self.width = width
        self.height = height
    }

    /// The shorter edge, in points.
    public var shortEdge: Double { min(width, height) }

    /// The paper class of this sheet. A sheet with no area is ``PaperClassName/standard``.
    public var paperClass: PaperClassName { PaperClassName.forShortEdge(shortEdge) ?? .standard }

    /// ISO A3: 297 by 420 mm.
    public static let a3 = PrintPaperSize(name: "A3", width: PrintUnits.points(millimetres: 297), height: PrintUnits.points(millimetres: 420))
    /// ISO A4: 210 by 297 mm.
    public static let a4 = PrintPaperSize(name: "A4", width: PrintUnits.points(millimetres: 210), height: PrintUnits.points(millimetres: 297))
    /// ISO A5: 148 by 210 mm.
    public static let a5 = PrintPaperSize(name: "A5", width: PrintUnits.points(millimetres: 148), height: PrintUnits.points(millimetres: 210))
    /// US Letter: 8.5 by 11 in.
    public static let letter = PrintPaperSize(name: "Letter", width: 612, height: 792)
    /// US Legal: 8.5 by 14 in.
    public static let legal = PrintPaperSize(name: "Legal", width: 612, height: 1008)
    /// US Tabloid: 11 by 17 in.
    public static let tabloid = PrintPaperSize(name: "Tabloid", width: 792, height: 1224)

    /// The sizes above, smallest first.
    public static let all: [PrintPaperSize] = [.a5, .a4, .letter, .legal, .a3, .tabloid]
}
