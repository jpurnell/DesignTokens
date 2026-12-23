#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
#if canImport(CoreText)
import CoreText
#endif

/// One font file, embedded in a NetNewsWire stylesheet as an `@font-face` with a base64 `data:` source.
///
/// NetNewsWire loads nothing from a theme's folder, so a face the reader does not have installed can only travel inside the stylesheet.
/// The committed bundles embed nothing: the faces they name are licensed. An embedded bundle is made for one machine's owner from the
/// fonts installed there (``InstalledFonts``), written outside the repository, and is not for distribution.
public struct EmbeddedFont: Sendable, Hashable {
    /// A font file's format, as `@font-face` names it.
    public enum Format: String, Sendable, Hashable, CaseIterable {
        /// A `.otf` file.
        case opentype
        /// A `.ttf` file.
        case truetype
        /// A `.woff` file.
        case woff
        /// A `.woff2` file.
        case woff2

        /// The media type of the `data:` URL.
        public var mediaType: String {
            switch self {
            case .opentype: "font/otf"
            case .truetype: "font/ttf"
            case .woff: "font/woff"
            case .woff2: "font/woff2"
            }
        }

        /// The format for a file extension, case ignored; `nil` for a collection (`.ttc`, `.otc`) or anything else, which a single
        /// `@font-face` cannot name.
        public init?(fileExtension: String) {
            switch fileExtension.lowercased() {
            case "otf": self = .opentype
            case "ttf": self = .truetype
            case "woff": self = .woff
            case "woff2": self = .woff2
            default: return nil
            }
        }
    }

    /// The family name the stylesheet's stacks use for it.
    public let family: String
    /// The CSS weight, 1 to 1000.
    public let weight: Int
    /// Whether the face is italic.
    public let italic: Bool
    /// The file's format.
    public let format: Format
    /// The file's bytes.
    public let data: Data

    /// Creates an embedded face. Nothing is checked: the bytes are written as given.
    public init(family: String, weight: Int, italic: Bool, format: Format, data: Data) {
        self.family = family
        self.weight = weight
        self.italic = italic
        self.format = format
        self.data = data
    }
}

/// The fonts a NetNewsWire bundle embeds, and the faces it names that were not found to embed.
public struct FontEmbedding: Sendable, Hashable {
    /// The faces to embed, in the order they are written.
    public let fonts: [EmbeddedFont]
    /// The named faces that were not installed, so the stack falls through to its fallbacks for them.
    public let missing: [String]

    /// Creates an embedding.
    public init(fonts: [EmbeddedFont], missing: [String]) {
        self.fonts = fonts
        self.missing = missing
    }

    /// The embedding for a set of font stacks: each stack's first face the lookup finds, every file of it, once. The faces before it
    /// are missing; the faces after it are never reached (the browser stops at the first it has), so they are neither embedded nor
    /// missing.
    ///
    /// - Parameters:
    ///   - stacks: Each stack's named faces, in order (``NetNewsWireEmitter/faceStacks(_:)``).
    ///   - lookup: A face's installed files; empty when it is not installed.
    /// - Throws: What `lookup` throws.
    public static func firstInstalled(in stacks: [[String]], lookup: (String) throws -> [EmbeddedFont]) rethrows -> FontEmbedding {
        var fonts: [EmbeddedFont] = []
        var missing: [String] = []
        var embedded: Set<String> = []
        for stack in stacks {
            for family in stack {
                if embedded.contains(family) { break }
                let found = try lookup(family)
                if found.isEmpty {
                    if !missing.contains(family) { missing.append(family) }
                    continue
                }
                fonts += found
                embedded.insert(family)
                break
            }
        }
        return FontEmbedding(fonts: fonts, missing: missing)
    }
}

#if canImport(CoreText)
/// The fonts installed on this machine, read as files for ``EmbeddedFont``.
public enum InstalledFonts {
    /// Every installed face of a family whose file a single `@font-face` can name. Collections (`.ttc`, `.otc`) are not returned.
    ///
    /// The weight is the file's own `OS/2` weight class and the style its `fsSelection` italic bit, so a face called Light whose
    /// file says 300 is embedded at 300. A file without an `OS/2` table is taken as 400 and read as italic from its traits.
    ///
    /// - Parameter family: The family name, exactly as installed.
    /// - Returns: The faces, ordered by weight then upright before italic; empty when the family is not installed.
    /// - Throws: A file error when an installed face's file cannot be read.
    public static func faces(family: String) throws -> [EmbeddedFont] {
        let request = CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute as String: family] as CFDictionary)
        let mandatory = Set([kCTFontFamilyNameAttribute as String]) as CFSet
        let matches = (CTFontDescriptorCreateMatchingFontDescriptors(request, mandatory) as? [CTFontDescriptor]) ?? []
        var seen: Set<String> = []
        var faces: [EmbeddedFont] = []
        for descriptor in matches {
            guard let url = CTFontDescriptorCopyAttribute(descriptor, kCTFontURLAttribute) as? URL else { continue }
            guard let format = EmbeddedFont.Format(fileExtension: url.pathExtension) else { continue }
            guard seen.insert(url.path).inserted else { continue }
            let font = CTFontCreateWithFontDescriptor(descriptor, 12, nil)
            let style = weightAndStyle(font)
            faces.append(EmbeddedFont(family: family, weight: style.weight, italic: style.italic, format: format,
                                      data: try Data(contentsOf: url)))
        }
        return faces.sorted { ($0.weight, $0.italic ? 1 : 0) < ($1.weight, $1.italic ? 1 : 0) }
    }

    /// The `OS/2` weight class (bytes 4–5) and `fsSelection` italic bit (byte 63, bit 0), big-endian. A weight class that is not a
    /// CSS weight (``cssWeight(weightClass:)``) gives way to CoreText's weight trait.
    private static func weightAndStyle(_ font: CTFont) -> (weight: Int, italic: Bool) {
        let traits = CTFontCopyTraits(font) as? [String: Any]
        let trait = (traits?[kCTFontWeightTrait as String] as? Double) ?? 0
        let traitItalic = CTFontGetSymbolicTraits(font).contains(.traitItalic)
        guard let table = CTFontCopyTable(font, CTFontTableTag(kCTFontTableOS2), []) as Data?, table.count >= 64 else {
            return (cssWeight(trait: trait), traitItalic)
        }
        let bytes = [UInt8](table)
        let weightClass = Int(bytes[4]) << 8 | Int(bytes[5])
        return (cssWeight(weightClass: weightClass) ?? cssWeight(trait: trait), bytes[63] & 1 == 1)
    }

    /// An `OS/2` weight class as a CSS weight: itself from 100 to 1000, otherwise `nil` (some files use the old 1–9 scale, which
    /// CSS would read as near-invisible hairlines).
    static func cssWeight(weightClass: Int) -> Int? {
        (100...1000).contains(weightClass) ? weightClass : nil
    }

    /// Apple's nine named weights as CoreText weight traits, ultra light (100) to black (900).
    private static let namedWeights: [(trait: Double, css: Int)] = [
        (-0.8, 100), (-0.6, 200), (-0.4, 300), (0, 400), (0.23, 500), (0.3, 600), (0.4, 700), (0.56, 800), (0.62, 900),
    ]

    /// A CoreText weight trait as the CSS weight of the nearest named weight; the lighter one on a tie.
    static func cssWeight(trait: Double) -> Int {
        var best = (distance: Double.infinity, css: 400)
        for named in namedWeights where abs(named.trait - trait) < best.distance {
            best = (abs(named.trait - trait), named.css)
        }
        return best.css
    }

    /// The embedding for a theme's NetNewsWire bundle: the first installed face of each of its stacks
    /// (``FontEmbedding/firstInstalled(in:lookup:)``), and the names before it that are not installed.
    ///
    /// - Throws: A file error when an installed face's file cannot be read.
    public static func embedding(for theme: Theme) throws -> FontEmbedding {
        try FontEmbedding.firstInstalled(in: NetNewsWireEmitter.faceStacks(theme), lookup: faces(family:))
    }
}
#endif
