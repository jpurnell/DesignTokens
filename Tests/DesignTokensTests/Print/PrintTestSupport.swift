import Foundation
import DesignTokens

/// Reference arithmetic for the print tests, written here and not taken from the package, so a test that compares the two is
/// comparing two implementations of the WCAG 2.x definitions and not a function with itself.
enum PrintReference {
    /// The channels of a `#RRGGBB` (or `#RRGGBBAA`) string, 0 to 255.
    static func channels(_ hex: String) -> (r: Double, g: Double, b: Double) {
        let digits = Array(hex.dropFirst())
        func byte(_ i: Int) -> Double { Double(Int(String(digits[i ..< i + 2]), radix: 16) ?? 0) }
        return (byte(0), byte(2), byte(4))
    }

    /// WCAG 2.x relative luminance of an sRGB colour.
    static func luminance(_ hex: String) -> Double {
        let c = channels(hex)
        func lin(_ v: Double) -> Double {
            let s = v / 255
            return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
    }

    /// WCAG 2.x contrast ratio between two `#RRGGBB` strings.
    static func contrast(_ a: String, _ b: String) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// The naive RGB to CMYK total ink (C + M + Y + K), as a fraction (2.4 is 240%).
    static func totalInk(_ hex: String) -> Double {
        let c = channels(hex)
        let r = c.r / 255, g = c.g / 255, b = c.b / 255
        let k = 1 - max(r, g, b)
        guard k < 1 else { return 1 }
        let d = 1 - k
        return ((1 - r - k) / d) + ((1 - g - k) / d) + ((1 - b - k) / d) + k
    }

    /// The hex of a `ColorValue` with its alpha dropped, so a test reads the opaque ink.
    static func opaque(_ colour: ColorValue) -> String { colour.rgb.hex }

    /// The absolute tolerance for points: a thousandth of a point.
    static let pointTolerance = 0.001
}

func near(_ a: Double, _ b: Double, _ tolerance: Double = PrintReference.pointTolerance) -> Bool {
    abs(a - b) <= tolerance
}
