#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// Why ``NetNewsWireEmitter`` could not write a bundle.
public enum NetNewsWireEmitError: Error, Sendable, Equatable, CustomStringConvertible {
    /// The release string is not `major.minor.patch` above `0.0.0`, so it has no bundle version. Carries the string as given.
    case unversionedRelease(String)

    /// A sentence saying what was wrong.
    public var description: String {
        switch self {
        case .unversionedRelease(let version):
            "release \(String(reflecting: version)) is not major.minor.patch above 0.0.0, so the NetNewsWire bundle has no Version"
        }
    }
}

/// Who a NetNewsWire bundle names as its creator: `CreatorName`, `CreatorHomePage` and `NSHumanReadableCopyright` in `Info.plist`.
///
/// The package names no person: the committed default names the creator by web address (``NetNewsWireCreator/standard``). A bundle
/// made for distribution under a person's name passes its own value to ``NetNewsWireEmitter/emit(_:creator:embedding:)``.
public struct NetNewsWireCreator: Sendable, Hashable {
    /// `CreatorName`.
    public let name: String
    /// `CreatorHomePage`, an `https://` address.
    public let homePage: String
    /// `NSHumanReadableCopyright`.
    public let copyright: String

    /// Creates a creator. The values are written as XML-escaped text; nothing is checked.
    public init(name: String, homePage: String, copyright: String) {
        self.name = name
        self.homePage = homePage
        self.copyright = copyright
    }

    /// The committed bundles' creator: the owner by name, their home page, and a 2026 copyright.
    public static let standard = NetNewsWireCreator(name: "Justin Purnell", homePage: "https://justinpurnell.com",
                                                    copyright: "Copyright © 2026 Justin Purnell")
}

/// Emits one ``Theme`` as a NetNewsWire article theme: a folder `<name>.nnwtheme/` holding `Info.plist`, `stylesheet.css`,
/// `template.html` (NetNewsWire before 7.3) and `template7.3.html` (7.3 and later, which also places the article's primary media and
/// enclosures).
///
/// An article reader has type, colour and rules, and nothing else, so that is what the stylesheet carries. Surfaces, patterns, window
/// chrome and icons are not written. The mapping:
///
/// - Colour: `--canvas` = background, `--text` = ink, `--muted` = secondaryInk, `--link` = link, `--accent` = accent (the blockquote
///   bar), `--rule` = rule, `--code-surface` = surface, and `--title-rule` = the title rule's colour role. The theme's first standard
///   slot is at `:root`; a theme with both appearances writes its dark slot under `prefers-color-scheme: dark`; a light-only theme writes
///   no dark block. Increased contrast is written under `prefers-contrast: more`, only for the colours it changes.
/// - Type: body text from the body role, the article title from the title role (``TypeRoles/uiTitle``), headings from the heading role,
///   the feed name, byline and captions from the label role, code from ``Structure/monospace`` (the system monospace stack when the
///   theme has none). Sizes are the role's size over the body size, in `em`, so the reader's text-size setting scales them all. The
///   display role is not used: it is a poster size. Each face is the theme's own, then its honest fallbacks; nothing is bundled.
/// - Rules: the title rule (``RuleSpec/title``) above or below the title, in its weight and colour; hairlines (``RuleSpec/hairline``)
///   between the header, the body and the footer.
/// - Corners: the control radius on code and preformatted blocks.
///
/// The `ThemeIdentifier` is `com.jpEnterprises.<id>` (the reader id, ``readerIDs``, where the theme has one), from the id alone, so it
/// never changes when the name does. `Version` is the
/// package release as one integer (``bundleVersion(for:)``), so it rises with every release.
public enum NetNewsWireEmitter {
    /// The reverse-DNS prefix of every bundle's `ThemeIdentifier`.
    public static let identifierPrefix = "com.jpEnterprises."

    /// The file names in a bundle, in the order ``emit(_:creator:embedding:)`` returns them.
    public static let fileNames = ["Info.plist", "stylesheet.css", "template.html", "template7.3.html"]

    /// The names a theme takes in NetNewsWire when it is not its own, by theme id. FT is "Pink Sheet" and Economist is
    /// "Dismal Scientist" (the owner's choice, 2026-12-23), so a reader's theme list names neither paper. The identifier is
    /// still the id's, so renaming here never orphans an installed theme.
    public static let readerNames: [String: String] = ["ft": "Pink Sheet", "economist": "Dismal Scientist"]

    /// The ids a theme takes in NetNewsWire when it is not its own, by theme id: the identifier's last part, the `data-nnw-theme`
    /// attribute and the files' header comments. The two reader-named themes took reader ids before their first public release (the
    /// owner's call, 2026-12-23), so nothing in their bundles names a paper. An identifier is permanent once a theme is published.
    public static let readerIDs: [String: String] = ["ft": "pink-sheet", "economist": "dismal-scientist"]

    /// The id a bundle goes by: its ``readerIDs`` entry, or the theme's id.
    public static func readerID(_ theme: Theme) -> String { readerIDs[theme.id] ?? theme.id }

    /// The name a bundle's comments carry: its ``readerNames`` entry, or the theme's name.
    private static func readerName(_ theme: Theme) -> String { readerNames[theme.id] ?? theme.name }

    /// Other names a named face is installed under, written straight after it in every stack. Financier Display is installed on the
    /// owner's Mac as "Financier Display VF" (2026-12-23), so Pink Sheet names both before the serif fallback; economist.com names its
    /// headline face "Economist Serif VF".
    public static let alsoInstalledAs: [String: [String]] = [
        "Financier Display": ["Financier Display VF"],
        "Economist Serif": ["Economist Serif VF"],
    ]

    /// The named faces a theme's stylesheet asks for, with their ``alsoInstalledAs`` names, each once, in the order the stacks name
    /// them: body, title, heading, label, code. The system stacks are not included.
    public static func namedFaces(_ theme: Theme) -> [String] {
        var faces: [String] = []
        for stack in faceStacks(theme) {
            for name in stack where !faces.contains(name) { faces.append(name) }
        }
        return faces
    }

    /// The named faces of each stack the stylesheet writes (body, title, heading, label, code), in order, with their
    /// ``alsoInstalledAs`` names; a stack of system faces only is left out.
    public static func faceStacks(_ theme: Theme) -> [[String]] {
        let type = theme.structure.type
        let refs = [type.body.family, type.uiTitle.family, type.heading.family, type.label.family] + [theme.structure.monospace?.family].compactMap { $0 }
        return refs.map(names(in:)).filter { !$0.isEmpty }
    }

    /// The named faces of one reference, outermost first, each followed by its ``alsoInstalledAs`` names.
    private static func names(in ref: FontFamilyRef) -> [String] {
        var out: [String] = []
        var current = ref
        while case .named(let name, let fallback) = current {
            out += [name] + (alsoInstalledAs[name] ?? [])
            current = fallback
        }
        return out
    }

    /// A reference as a CSS font stack: its named faces (with ``alsoInstalledAs``), quoted, then the system stack it ends in.
    private static func fontStack(_ ref: FontFamilyRef) -> String {
        var current = ref
        while case .named(_, let fallback) = current { current = fallback }
        let named = names(in: ref).map { "\"\(ThemeIdentity.cssString($0))\"" }
        return (named + [ThemeCSSEmitter.family(current)]).joined(separator: ", ")
    }

    /// The bundle's name: the theme's reader name (``readerNames``) or its own, with control characters, `/` and `:` (which a file
    /// name cannot hold) replaced, or the id when nothing is left. It is both the folder stem and the plist's `Name`, which NetNewsWire
    /// requires to be the same.
    public static func bundleName(_ theme: Theme) -> String {
        let name = ThemeIdentity.displayText(readerNames[theme.id] ?? theme.name)
            .replacingAll("/", with: "-").replacingAll(":", with: "-").trimmedSpaces()
        return name.isEmpty ? theme.id : name
    }

    /// A release string as the bundle's integer version: `major * 10000 + minor * 100 + patch`, so `1.3.0` is `10300`.
    ///
    /// - Returns: The version, or `nil` when the string is not three numbers separated by dots, a minor or patch is 100 or more (it
    ///   would collide with the next place), or the result is below 1.
    public static func bundleVersion(for release: String) -> Int? {
        let parts = release.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        let numbers = parts.compactMap { Int($0) }
        guard numbers.count == 3, numbers.allSatisfy({ $0 >= 0 }), numbers[1] < 100, numbers[2] < 100 else { return nil }
        let version = numbers[0] * 10000 + numbers[1] * 100 + numbers[2]
        return version >= 1 ? version : nil
    }

    /// The bundle's four files, each path relative to the folder that holds the bundle: `Swiss.nnwtheme/Info.plist`.
    ///
    /// - Parameters:
    ///   - theme: The theme to write.
    ///   - creator: Who the bundle names as its creator; ``NetNewsWireCreator/standard`` by default.
    ///   - embedding: Fonts to embed as `@font-face` rules, for one machine's own bundle; `nil`, the default and the committed form,
    ///     embeds nothing.
    /// - Throws: ``ThemeEmitError/invalidID(_:)`` for an id that is not a slug, ``NetNewsWireEmitError/unversionedRelease(_:)`` if
    ///   ``DesignTokens/version`` has no bundle version, or an encoding error from the content hash.
    public static func emit(_ theme: Theme, creator: NetNewsWireCreator = .standard,
                            embedding: FontEmbedding? = nil) throws -> [GeneratedFile] {
        try ThemeIdentity.requireValidID(of: theme)
        let folder = bundleName(theme) + ".nnwtheme/"
        return [
            GeneratedFile(path: folder + "Info.plist", contents: try infoPlist(theme, creator: creator)),
            GeneratedFile(path: folder + "stylesheet.css", contents: try stylesheet(theme, embedding: embedding)),
            GeneratedFile(path: folder + "template.html", contents: try template(theme, media: false)),
            GeneratedFile(path: folder + "template7.3.html", contents: try template(theme, media: true)),
        ]
    }

    // MARK: Info.plist

    private static func infoPlist(_ theme: Theme, creator: NetNewsWireCreator) throws -> String {
        guard let version = bundleVersion(for: DesignTokens.version) else {
            throw NetNewsWireEmitError.unversionedRelease(DesignTokens.version)
        }
        let strings: [(String, String)] = [
            ("ThemeIdentifier", identifierPrefix + readerID(theme)),
            ("Name", bundleName(theme)),
            ("CreatorHomePage", creator.homePage),
            ("CreatorName", creator.name),
        ]
        var lines = [
            "<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
            "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">",
            "<plist version=\"1.0\">",
            "<dict>",
        ]
        for (key, value) in strings { lines += ["\t<key>\(key)</key>", "\t<string>\(xml(value))</string>"] }
        lines += [
            "\t<key>Version</key>", "\t<integer>\(version)</integer>",
            "\t<key>CFBundleShortVersionString</key>", "\t<string>\(xml(DesignTokens.version))</string>",
            "\t<key>NSHumanReadableCopyright</key>", "\t<string>\(xml(creator.copyright))</string>",
            "</dict>",
            "</plist>",
        ]
        return lines.joined(separator: "\n") + "\n"
    }

    private static func xml(_ text: String) -> String {
        ThemeIdentity.displayText(text).replacingAll("&", with: "&amp;").replacingAll("<", with: "&lt;")
            .replacingAll(">", with: "&gt;").replacingAll("\"", with: "&quot;")
    }

    // MARK: Templates

    private static func template(_ theme: Theme, media: Bool) throws -> String {
        let hash = try ThemeCodec.fingerprint(of: theme)
        // NetNewsWire substitutes [[macro]] inside comments too, so no bracket from the name reaches the comment
        let name = ThemeIdentity.markupCommentText(readerName(theme)).replacingAll("[", with: "(").replacingAll("]", with: ")")
        var lines = [
            "<!-- Generated by design-tokens. Do not edit. NetNewsWire theme: \(readerID(theme)) (\(name)) | DesignTokens \(DesignTokens.version) | hash fnv1a64:\(hash) -->",
            "<main class=\"article\" data-nnw-theme=\"\(readerID(theme))\">",
            "  <header class=\"article-header\">",
            "    <a class=\"feed\" href=\"[[feed_link]]\"><img class=\"feed-icon\" src=\"[[avatar_src]]\" alt=\"\"><span>[[feed_link_title]]</span></a>",
            "    <h1><a href=\"[[preferred_link]]\">[[title]]</a></h1>",
            "    <div class=\"byline\">[[byline]]</div>",
            "    <time class=\"dateline [[dateline_style]]\" datetime=\"[[datetime_long]]\">[[date_medium]]</time>",
            "  </header>",
        ]
        if media { lines.append("  <div class=\"article-media [[text_size_class]]\">[[primary_media]]</div>") }
        lines.append("  <div class=\"articleBody [[text_size_class]]\">[[body]]</div>")
        if media { lines.append("  <div class=\"article-media [[text_size_class]]\">[[enclosures]]</div>") }
        lines += [
            "  <footer class=\"article-footer\"><a href=\"[[external_link]]\">[[external_link_label]]</a></footer>",
            "</main>",
        ]
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: Stylesheet

    private static let colourMap: [(String, ColorRole)] = [
        ("canvas", .background), ("text", .ink), ("muted", .secondaryInk), ("link", .link),
        ("accent", .accent), ("rule", .rule), ("code-surface", .surface),
    ]

    private static func colours(_ theme: Theme, slot: ThemeSlot) -> [(String, String)] {
        var out = colourMap.map { ("--\($0.0)", ColorValue(slot.rgb(theme.palette[$0.1], in: theme)).hex) }
        let title = theme.structure.rules.title
        if title.weight > 0, title.position != .none {
            out.append(("--title-rule", ColorValue(slot.rgb(theme.palette[title.colour], in: theme)).hex))
        }
        return out
    }

    private static func colourScheme(_ support: AppearanceSupport) -> String {
        switch support {
        case .both: "light dark"
        case .lightOnly: "light"
        case .fixedDark: "dark"
        }
    }

    private static func px(_ value: Double) -> String { "\(CSSNumber.string(value))px" }

    /// A role's size relative to body text, in `em`; `1em` if the body size is not positive.
    private static func relative(_ size: Double, to body: Double) -> String {
        guard body > 0 else { return "1em" }
        return "\(CSSNumber.string((size / body * 1000).rounded() / 1000))em"
    }

    private static func tracking(_ value: Double) -> String { value == 0 ? "normal" : "\(CSSNumber.string(value))em" }

    /// The declarations that set a text role's face, weight, tracking, case and style (not its size or line height).
    private static func face(_ spec: TextSpec, family: String) -> [String] {
        [
            "  font-family: var(\(family));",
            "  font-style: \(spec.italic ? "italic" : "normal");",
            "  font-weight: \(spec.weight);",
            "  letter-spacing: \(tracking(spec.tracking));",
            "  text-transform: \(spec.uppercase ? "uppercase" : "none");",
        ]
    }

    /// The note on what was embedded, then one `@font-face` per embedded file.
    private static func fontFaces(_ embedding: FontEmbedding) -> [String] {
        let found = embedding.fonts.map { "\($0.family) \($0.weight) \($0.italic ? "italic" : "normal")" }
        var note = "Embedded from the machine that built it: \(found.isEmpty ? "nothing" : found.joined(separator: ", "))."
        if !embedding.missing.isEmpty { note += " Not installed there: \(embedding.missing.joined(separator: ", "))." }
        note += " The faces are licensed to that machine's owner: this bundle is not for distribution."
        // NetNewsWire substitutes [[macro]] inside comments too, so no bracket from a family name reaches the comment
        let text = ThemeIdentity.cssCommentText(note).replacingAll("[", with: "(").replacingAll("]", with: ")")
        var lines = ["/* \(text) */"]
        for font in embedding.fonts {
            lines += [
                "",
                "@font-face {",
                "  font-family: \"\(ThemeIdentity.cssString(font.family))\";",
                "  font-style: \(font.italic ? "italic" : "normal");",
                "  font-weight: \(font.weight);",
                "  src: url(\"data:\(font.format.mediaType);base64,\(font.data.base64EncodedString())\") format(\"\(font.format.rawValue)\");",
                "}",
            ]
        }
        return lines
    }

    private static func stylesheet(_ theme: Theme, embedding: FontEmbedding?) throws -> String {
        let hash = try ThemeCodec.fingerprint(of: theme)
        let name = ThemeIdentity.cssCommentText(readerName(theme)).replacingAll("[", with: "(").replacingAll("]", with: ")")
        let structure = theme.structure
        let type = structure.type
        let rules = structure.rules
        let slots = ThemeSlot.slots(for: theme)
        let standard = slots.filter { !$0.increasedContrast }
        guard let first = standard.first else { return "" }

        var lines = [
            "/* Generated by design-tokens. Do not edit. NetNewsWire theme: \(readerID(theme)) (\(name)) | DesignTokens \(DesignTokens.version) | hash fnv1a64:\(hash) */",
            "/* An article reader has type, colour and rules: surfaces, patterns, window chrome and icons are not written. Fonts are the theme's own faces, then fallbacks; none is bundled. */",
        ]
        if let embedding { lines += fontFaces(embedding) }
        lines += [
            "",
            ":root {",
            "  color-scheme: \(colourScheme(theme.appearances));",
        ]
        let firstColours = colours(theme, slot: first)
        lines += firstColours.map { "  \($0.0): \($0.1);" }
        lines += [
            "  --measure: 42rem;",
            "  --body-font: \(fontStack(type.body.family));",
            "  --title-font: \(fontStack(type.uiTitle.family));",
            "  --heading-font: \(fontStack(type.heading.family));",
            "  --label-font: \(fontStack(type.label.family));",
            "  --code-font: \(structure.monospace.map { fontStack($0.family) } ?? FontStack.mono);",
            "}",
        ]

        // Increased contrast before the dark scheme, so that in dark mode the dark block (later, same specificity) wins.
        func contrastBlock(_ standardSlot: ThemeSlot, media: String) -> [String] {
            guard let increased = slots.first(where: { $0.increasedContrast && $0.appearance == standardSlot.appearance }) else { return [] }
            let base = colours(theme, slot: standardSlot)
            let changed = zip(base, colours(theme, slot: increased)).filter { $0.0.1 != $0.1.1 }.map(\.1)
            guard !changed.isEmpty else { return [] }
            return ["", "@media \(media) {", "  :root {"] + changed.map { "    \($0.0): \($0.1);" } + ["  }", "}"]
        }
        lines += contrastBlock(first, media: "(prefers-contrast: more)")
        if theme.appearances == .both, let dark = standard.first(where: { $0.appearance == .dark }) {
            lines += ["", "@media (prefers-color-scheme: dark) {", "  :root {"]
            lines += colours(theme, slot: dark).map { "    \($0.0): \($0.1);" }
            lines += ["  }", "}"]
            lines += contrastBlock(dark, media: "(prefers-contrast: more) and (prefers-color-scheme: dark)")
        }

        let hairline = px(rules.hairline)
        let body = type.body.size
        lines += [
            "",
            "/* iOS replaces the macro with the reader's text size; macOS leaves it, so the declaration is dropped and a class below sets the size. */",
            ":root {",
            "  font-size: [[font-size]]px;",
            "  -webkit-text-size-adjust: none;",
            "}",
            "",
            ".smallText {", "  font-size: 14px;", "}",
            "",
            ".mediumText {", "  font-size: 16px;", "}",
            "",
            ".largeText {", "  font-size: 18px;", "}",
            "",
            ".xlargeText,", ".xLargeText {", "  font-size: 20px;", "}",
            "",
            ".xxlargeText,", ".xxLargeText {", "  font-size: 22px;", "}",
            "",
            "html {",
            "  background: var(--canvas);",
            "  color: var(--text);",
            "  font-family: var(--body-font);",
            "  font-weight: \(type.body.weight);",
            "  line-height: \(CSSNumber.string(type.body.lineHeight));",
            "  overflow-wrap: break-word;",
            "  text-rendering: optimizeLegibility;",
            "}",
            "",
            "body {",
            "  margin: 0;",
            "  padding: clamp(1.25rem, 4vw, 3.5rem);",
            "}",
            "",
            ".article {",
            "  margin: 0 auto;",
            "  max-width: var(--measure);",
            "}",
            "",
            ".article-header {",
            "  border-bottom: \(hairline) solid var(--rule);",
            "  margin-bottom: 2rem;",
            "  padding-bottom: 1.4rem;",
            "}",
            "",
            ".feed {",
            "  align-items: center;",
            "  color: var(--muted);",
            "  display: inline-flex;",
        ]
        lines += face(type.label, family: "--label-font")
        lines += [
            "  font-size: \(relative(type.label.size, to: body));",
            "  gap: 0.55rem;",
            "  text-decoration: none;",
            "}",
            "",
            ".feed-icon {",
            "  border-radius: \(px(structure.layout.controlRadius));",
            "  height: 1.6rem;",
            "  width: 1.6rem;",
            "}",
            "",
            "h1 {",
        ]
        let title = rules.title
        let titleGap = px(title.gapAfter ?? structure.layout.gaps.title)
        if title.weight > 0 {
            switch title.position {
            case .aboveTitle: lines += ["  border-top: \(px(title.weight)) solid var(--title-rule);", "  padding-top: \(titleGap);"]
            case .belowTitle: lines += ["  border-bottom: \(px(title.weight)) solid var(--title-rule);", "  padding-bottom: \(titleGap);"]
            case .none: break
            }
        }
        lines += face(type.uiTitle, family: "--title-font")
        lines += [
            "  font-size: \(relative(type.uiTitle.size, to: body));",
            "  line-height: \(CSSNumber.string(type.uiTitle.lineHeight));",
            "  margin: 1rem 0 0.75rem;",
            "  text-wrap: balance;",
            "}",
            "",
            "h1 a {",
            "  color: inherit;",
            "  text-decoration: none;",
            "}",
            "",
            "h2,",
            "h3,",
            "h4,",
            "h5,",
            "h6 {",
        ]
        lines += face(type.heading, family: "--heading-font")
        lines += [
            "  line-height: \(CSSNumber.string(type.heading.lineHeight));",
            "  margin-top: 1.8em;",
            "  text-wrap: balance;",
            "}",
            "",
            "h2 {",
            "  font-size: \(relative(type.heading.size, to: body));",
            "}",
            "",
            "h3 {",
            "  font-size: \(relative((type.heading.size + body) / 2, to: body));",
            "}",
            "",
            "h4,",
            "h5,",
            "h6 {",
            "  font-size: 1em;",
            "}",
            "",
            ".byline,",
            ".dateline {",
            "  color: var(--muted);",
            "  display: inline;",
            "  font-family: var(--label-font);",
            "  font-size: 0.9em;",
            "}",
            "",
            ".dateline::before {",
            "  content: \" · \";",
            "}",
            "",
            "a {",
            "  color: var(--link);",
            "  text-decoration-thickness: 0.08em;",
            "  text-underline-offset: 0.14em;",
            "}",
            "",
            "a:hover {",
            "  text-decoration-thickness: 0.13em;",
            "}",
            "",
            "p,",
            "ul,",
            "ol,",
            "blockquote,",
            "pre,",
            "table,",
            "figure {",
            "  margin-block: 1.25em;",
            "}",
            "",
            "blockquote {",
            "  border-left: \(px(max(rules.hairline, 3))) solid var(--accent);",
            "  color: var(--muted);",
            "  margin-inline: 0;",
            "  padding-left: 1.25rem;",
            "}",
            "",
            "pre,",
            "code {",
            "  font-family: var(--code-font);",
            "  font-size: 0.88em;",
            "}",
            "",
            "code {",
            "  background: var(--code-surface);",
            "  border-radius: \(px(structure.layout.controlRadius));",
            "  padding: 0.12em 0.3em;",
            "}",
            "",
            "pre {",
            "  background: var(--code-surface);",
            "  border-radius: \(px(structure.layout.controlRadius));",
            "  overflow-x: auto;",
            "  padding: 1rem;",
            "}",
            "",
            "pre code {",
            "  background: transparent;",
            "  padding: 0;",
            "}",
            "",
            "img,",
            "video,",
            "audio,",
            "iframe {",
            "  height: auto;",
            "  max-width: 100%;",
            "}",
            "",
            // WebKit draws a 2px inset border outside an iframe's content box: at width: 100% it ends 4px past the column.
            "iframe {",
            "  border: 0;",
            "}",
            "",
            // NetNewsWire's main.js wraps an iframe with no pixel height in .iframeWrap and leaves its size to the theme;
            // without these rules it shows at the browser's 300 x 150. Values are NetNewsWire's Default theme's.
            ".iframeWrap {",
            "  position: relative;",
            "  display: block;",
            "  padding-top: 56.25%;",
            "}",
            "",
            ".iframeWrap iframe {",
            "  position: absolute;",
            "  top: 0;",
            "  left: 0;",
            "  height: 100% !important;",
            "  width: 100% !important;",
            "}",
            "",
            "iframe:is([src*=\"youtube.com/embed/\"], [src*=\"youtube-nocookie.com/embed/\"], [src*=\"player.vimeo.com/video/\"]) {",
            "  width: 100%;",
            "}",
            "",
            "iframe.nnw-constrained {",
            "  max-height: 50vw;",
            "}",
            "",
            "figure {",
            "  margin-inline: 0;",
            "}",
            "",
            "figcaption,",
            ".nnw-enclosure-caption,",
            ".nnw-primary-image-caption {",
            "  color: var(--muted);",
            "  font-family: var(--label-font);",
            "  font-size: 0.82em;",
            "  margin-top: 0.45rem;",
            "}",
            "",
            ".nnw-overflow {",
            "  overflow-x: auto;",
            "}",
            "",
            "table {",
            "  border-collapse: collapse;",
            "  display: block;",
            "  font-size: 0.9em;",
            "  max-width: 100%;",
            "  overflow-x: auto;",
            "}",
            "",
            "th,",
            "td {",
            "  border-bottom: \(hairline) solid var(--rule);",
            "  padding: 0.6rem 0.75rem;",
            "  text-align: left;",
            "  vertical-align: top;",
            "}",
            "",
            ".article-footer {",
            "  border-top: \(hairline) solid var(--rule);",
            "  font-family: var(--label-font);",
            "  font-size: 0.85em;",
            "  margin-top: 3rem;",
            "  padding-top: 1.25rem;",
            "}",
            "",
            ".newsfoot-footnote-popover,",
            ".newsfoot-footnote-popover-arrow {",
            "  background: var(--canvas);",
            "  border: 1px solid var(--rule);",
            "  color: var(--text);",
            "}",
            "",
            "@media (max-width: 34rem) {",
            "  body {",
            "    padding: 1.1rem;",
            "  }",
            "}",
        ]
        if let dropCap = structure.dropCap {
            lines += [
                "",
                "/* The theme's drop cap: the first paragraph's first letter, directly in the body or inside one wrapper, sinks \(dropCap.lines) lines. */",
                ".articleBody > p:first-of-type::first-letter,",
                ".articleBody > div:first-child > p:first-of-type::first-letter {",
                "  -webkit-initial-letter: \(dropCap.lines);",
                "  initial-letter: \(dropCap.lines);",
                "  color: var(--text);",
                "  font-weight: \(type.body.weight);",
                "  margin-right: 0.08em;",
                "}",
            ]
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
