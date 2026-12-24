#if canImport(SwiftUI)
import DesignTokens
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// What a renderer draws for a colour in one appearance: its Display P3 value when it has one there, else its stored sRGB
/// value. Added in 1.5.0.
enum DrawnColour: Equatable {
    /// The stored value.
    case srgb(ColorValue)
    /// The P3 value, at the stored value's opacity.
    case displayP3(DisplayP3, alpha: Double)

    /// The SwiftUI colour.
    @available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
    var color: Color {
        switch self {
        case .srgb(let value): value.color
        case .displayP3(let p3, let alpha): Color(.displayP3, red: p3.red, green: p3.green, blue: p3.blue, opacity: alpha)
        }
    }

    #if canImport(AppKit)
    /// The AppKit colour, in the colour's own space.
    var nsColor: NSColor {
        switch self {
        case .srgb(let value):
            NSColor(srgbRed: CGFloat(value.rgb.red) / 255, green: CGFloat(value.rgb.green) / 255,
                    blue: CGFloat(value.rgb.blue) / 255, alpha: CGFloat(value.alpha))
        case .displayP3(let p3, let alpha):
            NSColor(displayP3Red: CGFloat(p3.red), green: CGFloat(p3.green), blue: CGFloat(p3.blue), alpha: CGFloat(alpha))
        }
    }
    #elseif canImport(UIKit)
    /// The UIKit colour, in the colour's own space.
    var uiColor: UIColor {
        switch self {
        case .srgb(let value):
            UIColor(red: CGFloat(value.rgb.red) / 255, green: CGFloat(value.rgb.green) / 255,
                    blue: CGFloat(value.rgb.blue) / 255, alpha: CGFloat(value.alpha))
        case .displayP3(let p3, let alpha):
            UIColor(displayP3Red: CGFloat(p3.red), green: CGFloat(p3.green), blue: CGFloat(p3.blue), alpha: CGFloat(alpha))
        }
    }
    #endif
}

extension Adaptive {
    /// What this colour draws in an appearance (``DrawnColour``).
    func drawn(in appearance: Appearance, increasedContrast: Bool) -> DrawnColour {
        let value = value(in: appearance, increasedContrast: increasedContrast)
        guard let p3 = displayP3(in: appearance, increasedContrast: increasedContrast) else { return .srgb(value) }
        return .displayP3(p3, alpha: value.alpha)
    }
}
#endif
