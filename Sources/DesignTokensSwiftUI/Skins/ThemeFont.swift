#if canImport(SwiftUI)
import DesignTokens
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// A theme's text face in SwiftUI: the first face of its family chain that is installed, else the system's. Nothing is bundled; a face the
/// machine lacks falls to the chain's next entry, as the web stylesheet's font stack does.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public enum ThemeFont {
    /// What a family chain resolves to on a machine.
    public enum Resolved: Equatable {
        /// An installed face, by name.
        case face(String)
        /// The system sans.
        case system
        /// The system monospace.
        case monospaced
        /// The system serif.
        case serif
    }

    /// Whether a face is installed on this machine.
    public static func isInstalled(_ name: String) -> Bool {
        #if canImport(AppKit)
        NSFont(name: name, size: 12) != nil
        #elseif canImport(UIKit)
        UIFont(name: name, size: 12) != nil
        #else
        false
        #endif
    }

    /// The first entry of `family` that `installed` accepts; a system family needs no lookup.
    public static func resolve(_ family: FontFamilyRef, installed: (String) -> Bool = ThemeFont.isInstalled) -> Resolved {
        switch family {
        case .sans: .system
        case .mono: .monospaced
        case .serifNewYork, .serifGaramond: .serif
        case .named(let name, let fallback): installed(name) ? .face(name) : resolve(fallback, installed: installed)
        }
    }

    /// The SwiftUI font for a text role, at its own size unless `size` is given.
    public static func font(for spec: TextSpec, size: Double? = nil, installed: (String) -> Bool = ThemeFont.isInstalled) -> Font {
        let points = CGFloat(size ?? spec.size)
        let weight = Font.Weight(cssWeight: spec.weight)
        switch resolve(spec.family, installed: installed) {
        case .face(let name): return Font.custom(name, size: points).weight(weight)
        case .system: return Font.system(size: points, weight: weight)
        case .monospaced: return Font.system(size: points, weight: weight, design: .monospaced)
        case .serif: return Font.system(size: points, weight: weight, design: .serif)
        }
    }
}

@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
extension Font.Weight {
    /// The nearest SwiftUI weight to a CSS weight, 100 to 900.
    init(cssWeight: Int) {
        switch cssWeight {
        case ..<150: self = .ultraLight
        case ..<250: self = .thin
        case ..<350: self = .light
        case ..<450: self = .regular
        case ..<550: self = .medium
        case ..<650: self = .semibold
        case ..<750: self = .bold
        case ..<850: self = .heavy
        default: self = .black
        }
    }
}
#endif
