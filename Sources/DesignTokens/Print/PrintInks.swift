#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(WASILibc)
import WASILibc
#endif

/// How a print is inked: in colour, or in grayscale for a black-and-white printer or a photocopy.
///
/// Every colour ink has a grayscale form (``PrintInks/grayscale()``) and every contrast pair holds in both, so a page that is
/// legible in colour is legible when copied. Open: a mode may be added in a minor release.
public enum PrintInkMode: String, Sendable, Hashable, Codable, CaseIterable {
    /// The inks as derived.
    case colour
    /// Each ink replaced by the grey with its Rec. 709 luminance.
    case grayscale
}

/// The paper-safe inks of one set of print tokens: light-surface colours that hold their contrast on white paper.
///
/// The paper is white and nothing is printed to the page edge unless asked, so there are no dark backgrounds. Text, rules, marks
/// and status colours are each derived (see ``PrintTokens/make(for:overrides:)``) to meet the ratio in ``PrintTokens/pairs``:
/// body text 7:1 on the paper, secondary text and any text on a fill 4.5:1, rules and chart marks 3:1. Status is never colour
/// alone; the colours here are for a mark that also has a word or a shape.
///
/// All colours are opaque except ``scrim``, which is a dark veil drawn at ``scrimOpacity`` behind an overlaid caption.
public struct PrintInks: Sendable, Hashable, Codable {
    /// The paper: white.
    public var paper: ColorValue
    /// Body text: at least 7:1 on ``paper``, and 4.5:1 on ``fill``.
    public var text: ColorValue
    /// Secondary text (credits, notes): at least 4.5:1 on ``paper`` and on ``fill``.
    public var secondaryText: ColorValue
    /// A rule or a border: at least 3:1 on ``paper``.
    public var rule: ColorValue
    /// A light fill behind text (a card, a stripe): light enough that ``text`` and ``secondaryText`` hold 4.5:1 on it.
    public var fill: ColorValue
    /// The accent, as text or a mark: at least 4.5:1 on ``paper`` and on ``fill``.
    public var emphasis: ColorValue
    /// A positive status, as text or a mark: at least 4.5:1 on ``paper`` and on ``positiveFill``.
    public var positive: ColorValue
    /// A negative status: at least 4.5:1 on ``paper`` and on ``negativeFill``.
    public var negative: ColorValue
    /// A warning status: at least 4.5:1 on ``paper`` and on ``warningFill``.
    public var warning: ColorValue
    /// The light tint behind a positive status.
    public var positiveFill: ColorValue
    /// The light tint behind a negative status.
    public var negativeFill: ColorValue
    /// The light tint behind a warning status.
    public var warningFill: ColorValue
    /// The chart series, in the theme's order: each at least 3:1 on ``paper``, and neighbours at least 1.5:1 apart from each
    /// other, so two adjacent series are still two in grayscale. A series further apart is told apart by a direct label.
    public var series: [ColorValue]
    /// The veil behind a caption set over an image, drawn at ``scrimOpacity``.
    public var scrim: ColorValue
    /// The caption ink on the scrim: at least 4.5:1 on the scrim over the lightest image, white.
    public var onScrim: ColorValue

    /// The opacity the scrim is drawn at.
    public static let scrimOpacity = 0.85

    /// Creates a set of inks.
    public init(paper: ColorValue, text: ColorValue, secondaryText: ColorValue, rule: ColorValue, fill: ColorValue,
                emphasis: ColorValue, positive: ColorValue, negative: ColorValue, warning: ColorValue,
                positiveFill: ColorValue, negativeFill: ColorValue, warningFill: ColorValue, series: [ColorValue],
                scrim: ColorValue, onScrim: ColorValue) {
        self.paper = paper
        self.text = text
        self.secondaryText = secondaryText
        self.rule = rule
        self.fill = fill
        self.emphasis = emphasis
        self.positive = positive
        self.negative = negative
        self.warning = warning
        self.positiveFill = positiveFill
        self.negativeFill = negativeFill
        self.warningFill = warningFill
        self.series = series
        self.scrim = scrim
        self.onScrim = onScrim
    }

    /// These inks with each colour replaced by the grey with the same Rec. 709 relative luminance.
    ///
    /// The scrim keeps its opacity. A hue that carried a distinction is gone, which is the point: the contrast pairs are measured
    /// on this set too.
    public func grayscale() -> PrintInks {
        func grey(_ colour: ColorValue) -> ColorValue {
            ColorValue(PrintColour.grey(luminance: Contrast.luminance(colour.rgb)), alpha: colour.alpha)
        }
        return PrintInks(paper: grey(paper), text: grey(text), secondaryText: grey(secondaryText), rule: grey(rule),
                         fill: grey(fill), emphasis: grey(emphasis), positive: grey(positive), negative: grey(negative),
                         warning: grey(warning), positiveFill: grey(positiveFill), negativeFill: grey(negativeFill),
                         warningFill: grey(warningFill), series: series.map(grey), scrim: grey(scrim), onScrim: grey(onScrim))
    }

    /// The total ink of a colour by the naive RGB to CMYK formula, as a fraction (2.4 is 240%): `C + M + Y + K` with
    /// `K = 1 - max(R, G, B)`.
    ///
    /// A printer's real conversion differs, so this is a screen against fills that would flood the paper, not a prediction.
    public static func totalInk(of colour: ColorValue) -> Double {
        let r = Double(colour.rgb.red) / 255
        let g = Double(colour.rgb.green) / 255
        let b = Double(colour.rgb.blue) / 255
        let key = 1 - max(r, g, b)
        let remaining = 1 - key
        guard remaining > 0 else { return 1 }
        return (1 - r - key) / remaining + (1 - g - key) / remaining + (1 - b - key) / remaining + key
    }
}

/// Colour arithmetic for the derivation: scaling and mixing in linear light, which keeps a colour's chromaticity as its
/// luminance moves, and the contrast searches built on it. Every search returns a state it has measured, so a returned colour
/// always meets the ratio it was asked for.
enum PrintColour {
    /// The 8-bit sRGB channel for a linear-light value, clamped to 0...1. A value that is not a number is no light: 0.
    static func encode(_ linear: Double) -> UInt8 {
        guard linear.isFinite else { return 0 }
        let value = linear < 0 ? 0 : (linear > 1 ? 1 : linear)
        let encoded = value <= 0.0031308 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
        guard let byte = UInt8(exactly: (encoded * 255).rounded()) else { return 0 }
        return byte
    }

    /// The grey whose relative luminance is `luminance`.
    static func grey(luminance: Double) -> RGB {
        let channel = encode(luminance)
        return RGB(red: channel, green: channel, blue: channel)
    }

    /// A colour with each linear channel multiplied by `factor` (0 is black, 1 is the colour).
    static func scaled(_ colour: RGB, by factor: Double) -> RGB {
        RGB(red: encode(OKLab.linear(colour.red) * factor), green: encode(OKLab.linear(colour.green) * factor),
            blue: encode(OKLab.linear(colour.blue) * factor))
    }

    /// A colour mixed toward white by `amount` (0 is the colour, 1 is white), in linear light.
    static func lightened(_ colour: RGB, by amount: Double) -> RGB {
        func mix(_ channel: UInt8) -> UInt8 {
            let linear = OKLab.linear(channel)
            return encode(linear + (1 - linear) * amount)
        }
        return RGB(red: mix(colour.red), green: mix(colour.green), blue: mix(colour.blue))
    }

    /// The colour moved to the given relative luminance, darkening or lightening as needed.
    static func moved(_ colour: RGB, toLuminance target: Double) -> RGB {
        let current = Contrast.luminance(colour)
        if current > target {
            return scaled(colour, by: target / current)
        }
        guard current < 1 else { return colour }
        return lightened(colour, by: (target - current) / (1 - current))
    }

    /// The colour lightened until its luminance is at least `floor`; a colour already that light is returned as it is.
    static func atLeastLuminance(_ colour: RGB, _ floor: Double) -> RGB {
        Contrast.luminance(colour) >= floor ? colour : moved(colour, toLuminance: floor)
    }

    /// A constraint: contrast of the colour against `background` of at least `ratio`.
    typealias Constraint = (background: RGB, ratio: Double)

    /// Whether a colour meets every constraint.
    static func meets(_ colour: RGB, _ constraints: [Constraint]) -> Bool {
        constraints.allSatisfy { Contrast.ratio(colour, $0.background) >= $0.ratio }
    }

    /// The colour itself if it meets every constraint, otherwise the lightest darkening of it that does (a bisection on the
    /// factor of ``scaled(_:by:)``, 40 steps), and black if no darkening does.
    static func darkened(_ colour: RGB, toMeet constraints: [Constraint]) -> RGB {
        if meets(colour, constraints) { return colour }
        let black = RGB(red: 0, green: 0, blue: 0)
        guard meets(black, constraints) else { return black }
        var passing = 0.0
        var failing = 1.0
        for _ in 0 ..< 40 {
            let middle = (passing + failing) / 2
            if meets(scaled(colour, by: middle), constraints) { passing = middle } else { failing = middle }
        }
        return scaled(colour, by: passing)
    }
}
