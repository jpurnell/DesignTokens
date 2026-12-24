#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
#if canImport(Glibc)
import Glibc
#endif

/// A colour in Display P3, the wide gamut of Apple's displays: what a renderer that can draw P3 draws in place of a
/// colour's sRGB value. Added in 1.5.0.
///
/// The components are gamma-encoded, 0 to 1, as an asset catalog writes them. DesignTokens never measures a P3 colour:
/// every check runs on the sRGB value stored beside it, and ``Adaptive/withDisplayP3(light:dark:)`` holds the two to
/// the same colour (``srgb``).
public struct DisplayP3: Sendable, Hashable, Codable {
    /// Red, 0 to 1.
    public let red: Double
    /// Green, 0 to 1.
    public let green: Double
    /// Blue, 0 to 1.
    public let blue: Double

    /// Creates a P3 colour, or `nil` when a component is not finite or lies outside 0 to 1.
    ///
    /// ```swift
    /// let redWine = DisplayP3(red: 0.498, green: 0, blue: 0.090)
    /// ```
    ///
    /// - Parameters:
    ///   - red: Red, 0 to 1.
    ///   - green: Green, 0 to 1.
    ///   - blue: Blue, 0 to 1.
    public init?(red: Double, green: Double, blue: Double) {
        guard [red, green, blue].allSatisfy({ $0.isFinite && (0...1).contains($0) }) else { return nil }
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// The nearest 8-bit sRGB colour: converted through linear light (both spaces use the sRGB transfer curve and
    /// D65), each channel clamped to the sRGB gamut, then rounded.
    public var srgb: RGB {
        let linear = (Self.decode(red), Self.decode(green), Self.decode(blue))
        // Display P3 to XYZ, then XYZ to sRGB (both D65), multiplied out. Blue's terms in red and green are below 1e-6.
        let r = 1.224745 * linear.0 - 0.2249043 * linear.1
        let g = -0.0420578 * linear.0 + 1.042081 * linear.1
        let b = -0.0196423 * linear.0 - 0.0786549 * linear.1 + 1.0985372 * linear.2
        return RGB(red: Self.byte(r), green: Self.byte(g), blue: Self.byte(b))
    }

    private enum CodingKeys: String, CodingKey { case red, green, blue }

    /// Decodes a P3 colour, refusing a component outside 0 to 1.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let red = try c.decode(Double.self, forKey: .red)
        let green = try c.decode(Double.self, forKey: .green)
        let blue = try c.decode(Double.self, forKey: .blue)
        guard let value = DisplayP3(red: red, green: green, blue: blue) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "a Display P3 component lies outside 0 to 1"))
        }
        self = value
    }

    private static func decode(_ c: Double) -> Double {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    private static func byte(_ linear: Double) -> UInt8 {
        let clamped = min(max(linear, 0), 1)
        let encoded = clamped <= 0.0031308 ? 12.92 * clamped : 1.055 * pow(clamped, 1.0 / 2.4) - 0.055
        let scaled = min(max((encoded * 255).rounded(), 0), 255)
        // Components are finite by construction, so the clamp holds; a NaN (which no clamp catches) would read as black.
        guard scaled.isFinite, let value = UInt8(exactly: scaled) else { return 0 }
        return value
    }
}

/// The Display P3 values of an ``Adaptive`` colour, for its standard light and dark appearances. Added in 1.5.0.
///
/// Increased contrast has none: those values are authored to be measured and are drawn as stored.
public struct WideGamut: Sendable, Hashable, Codable {
    /// Light, or `nil` to draw the sRGB value.
    public let light: DisplayP3?
    /// Dark, or `nil` to draw the sRGB value.
    public let dark: DisplayP3?
}

/// Why P3 values could not be attached to a colour. Added in 1.5.0.
public enum WideGamutError: Error, Sendable, Equatable {
    /// The P3 value does not clamp to the sRGB value stored for that appearance, so what is drawn would not be what is
    /// measured. Carries the appearance (`"light"` or `"dark"`), the stored value and the P3 value's sRGB, as hex.
    case mismatch(appearance: String, declared: String, converted: String)
    /// A dark P3 value was given for a colour that has no dark value.
    case darkWithoutDark
}

public extension Adaptive {
    /// This colour with Display P3 values for its standard appearances. Each must convert to the sRGB value stored
    /// for that appearance (``DisplayP3/srgb``), so the colour drawn is the colour measured.
    ///
    /// ```swift
    /// let accent = try Adaptive(light: 0x8B0010, dark: 0xF54458)
    ///     .withDisplayP3(light: DisplayP3(red: 0.498, green: 0, blue: 0.090), dark: nil)
    /// ```
    ///
    /// - Parameters:
    ///   - light: The light value in P3, or `nil`.
    ///   - dark: The dark value in P3, or `nil`.
    /// - Returns: A copy carrying the values; `nil` for both removes them.
    /// - Throws: ``WideGamutError``.
    func withDisplayP3(light: DisplayP3?, dark: DisplayP3?) throws(WideGamutError) -> Adaptive {
        if let light, light.srgb != self.light.rgb {
            throw .mismatch(appearance: "light", declared: self.light.rgb.hex, converted: light.srgb.hex)
        }
        if let dark {
            guard let stored = self.dark else { throw .darkWithoutDark }
            if dark.srgb != stored.rgb {
                throw .mismatch(appearance: "dark", declared: stored.rgb.hex, converted: dark.srgb.hex)
            }
        }
        var copy = self
        copy.displayP3 = (light == nil && dark == nil) ? nil : WideGamut(light: light, dark: dark)
        return copy
    }

    /// The P3 value to draw for an appearance, or `nil` to draw ``value(in:increasedContrast:)``. Always `nil` with
    /// Increase Contrast on.
    ///
    /// - Parameters:
    ///   - appearance: Light or dark.
    ///   - increasedContrast: Whether Increase Contrast is on.
    func displayP3(in appearance: Appearance, increasedContrast: Bool) -> DisplayP3? {
        guard !increasedContrast, let displayP3 else { return nil }
        switch appearance {
        case .light: return displayP3.light
        case .dark: return dark == nil ? displayP3.light : displayP3.dark
        }
    }
}
