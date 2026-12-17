/// Physical units for paper: the point is the unit throughout (the print kit and these tokens both use it), and millimetres and
/// inches convert exactly.
///
/// `1 in = 72 pt` and `1 mm = 72 / 25.4 pt`. A length that arrives as NaN stays NaN; deciding what a non-finite length means is the
/// caller's, and every function that takes a length from a token in this package guards it.
///
/// ```swift
/// PrintUnits.points(millimetres: 3)   // 8.5039..., the default bleed
/// PrintUnits.points(inches: 0.75)     // 54, the standard margin
/// ```
public enum PrintUnits {
    /// Points in an inch.
    public static let pointsPerInch = 72.0
    /// Millimetres in an inch.
    public static let millimetresPerInch = 25.4

    /// Points in a length given in millimetres.
    public static func points(millimetres: Double) -> Double {
        millimetres * pointsPerInch / millimetresPerInch
    }

    /// Points in a length given in inches.
    public static func points(inches: Double) -> Double {
        inches * pointsPerInch
    }

    /// Millimetres in a length given in points.
    public static func millimetres(points: Double) -> Double {
        points * millimetresPerInch / pointsPerInch
    }

    /// Inches in a length given in points.
    public static func inches(points: Double) -> Double {
        points / pointsPerInch
    }
}

/// A rectangle in points, with the origin at the lower left and y up, as a PDF page box is written.
public struct PrintRect: Sendable, Hashable, Codable {
    /// The left edge.
    public var x: Double
    /// The bottom edge.
    public var y: Double
    /// The width.
    public var width: Double
    /// The height.
    public var height: Double

    /// Creates a rectangle.
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}
