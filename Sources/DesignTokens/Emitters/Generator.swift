#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// A file the generator writes, as a path relative to the output directory and its text.
public struct GeneratedFile: Sendable, Hashable {
    /// The path relative to the output directory: `themes/swiss.css`.
    public var path: String
    /// The file's text.
    public var contents: String

    /// Creates a generated file.
    public init(path: String, contents: String) {
        self.path = path
        self.contents = contents
    }
}

/// A kind of generated file, for `design-tokens emit --format`.
public enum GeneratedFormat: String, Sendable, Hashable, CaseIterable {
    /// `tokens.css` and `themes/<id>.css`.
    case css
    /// `tokens.json` and `themes/<id>.json`.
    case json
    /// The Tumblr paste-in block and the full theme document (Swiss only in the committed set).
    case tumblr
    /// `themes/<id>.ansi.txt`.
    case ansi
    /// `themes/<id>.slides.txt`, `.slides.fonts.xml` and `.slides.colors.<appearance>.xml`.
    case slides
    /// `components.css`, the web component stylesheet (``ComponentsCSSEmitter``).
    case components
    /// `themes/<id>.gtk.css` and, for a theme with a dark appearance, `themes/<id>.gtk-dark.css`, and for a theme that places the window controls `themes/<id>.gtk-settings.ini` (``GTKEmitter``).
    case gtk
    /// `themes/<id>.icons/<name>.svg`, one file per icon of a theme that has an icon set (``IconEmitter``).
    case icons
    /// `gallery/index.html`, `gallery/gallery.css` and `gallery/gallery.js`, the skins gallery (``GalleryEmitter``).
    case gallery
    /// `themes/<id>.glass.swift`, SwiftUI source for a theme that has glass (``GlassEmitter``).
    case swiftui
    /// `themes/<id>.netnewswire/<name>.nnwtheme/`, a NetNewsWire article theme: `Info.plist`, `stylesheet.css`, `template.html` and
    /// `template7.3.html` (``NetNewsWireEmitter``). Swiss only in the committed set; `--theme <id> --format netnewswire` writes any theme's.
    case netnewswire
}

/// Why the generator refused its arguments.
public enum GeneratorError: Error, Sendable, Equatable {
    /// No registered theme has this id.
    case unknownTheme(String)
    /// An argument the generator does not know.
    case unknownArgument(String)
    /// `--format` names no format (the known ones are css, json, tumblr, ansi, slides, components, gtk, icons, gallery, swiftui and netnewswire).
    case unknownFormat(String)
    /// A flag that needs a value has none.
    case missingValue(String)
    /// `--scope` without `--theme`: it would rewrite every theme's CSS, which is never what is wanted.
    case scopeNeedsTheme
    /// `--embed-installed-fonts` without `--format netnewswire`: only a NetNewsWire bundle embeds fonts.
    case embedNeedsNetNewsWire
    /// `--embed-installed-fonts` with an output directory inside the working directory (carried, absolute). Embedded faces are
    /// licensed to the machine's owner, so they are written outside the repository, never into `Generated`.
    case embedInsideWorkingDirectory(String)
    /// `--embed-installed-fonts` where installed fonts cannot be read (no CoreText).
    case embedUnavailable
}

/// The generator behind `design-tokens`: plans the files, writes them, and answers `list`.
///
/// The set is `tokens.css` and `tokens.json` (the default look, unchanged since 0.3.0), `components.css` (0.12.0) and, for each theme in
/// ``Theme/all``, `themes/<id>.css` and `themes/<id>.json`, plus `themes/swiss.tumblr.css` (the Tumblr paste-in block,
/// for the one theme the blog uses; `design-tokens tumblr --theme <id>` can write any other on request, uncommitted).
/// `themes/swiss.tumblr.html` is the complete Tumblr theme document, with placeholders for the blog's own values.
/// Each theme also has the terminal table `themes/<id>.ansi.txt` (``ANSIEmitter``) and the slide files
/// (``SlidesEmitter``): `themes/<id>.slides.txt`, `themes/<id>.slides.fonts.xml` and one
/// `themes/<id>.slides.colors.<appearance>.xml` per appearance (`light`, `dark`; the increased-contrast slots are in the list only).
/// Swiss also has a NetNewsWire theme bundle, `themes/swiss.netnewswire/Swiss.nnwtheme/` (``NetNewsWireEmitter``); `--theme <id> --format
/// netnewswire` writes any other theme's, uncommitted. Every committed file is golden-tested.
public enum Generator {
    /// The theme whose Tumblr paste-in block is part of the committed file set.
    public static let tumblrThemeID = "swiss"

    /// The themes whose NetNewsWire bundle is part of the committed file set.
    public static let netNewsWireThemeIDs: Set<String> = ["swiss", "ft", "economist", "legacy-accessible"]

    /// Every generated file, in a stable order: the two default files, then each theme's files (CSS, JSON, Tumblr block and full theme for
    /// Swiss, terminal, slides).
    ///
    /// - Parameters:
    ///   - themes: The themes to emit.
    ///   - includeDefaults: Whether to include `tokens.css` and `tokens.json`.
    ///   - formats: The kinds of file to keep, or `nil` for all of them.
    ///   - scope: The selector the themes' CSS custom properties are written under, or `nil` for each theme's `[data-theme-name]` attribute.
    ///   - netNewsWire: The ids of the themes that get a NetNewsWire bundle, or `nil` for ``netNewsWireThemeIDs``.
    ///   - embedding: The fonts each NetNewsWire bundle embeds, by theme, or `nil` (the committed form) to embed nothing.
    public static func files(for themes: [Theme] = Theme.all, includeDefaults: Bool = true,
                             formats: Set<GeneratedFormat>? = nil, scope: String? = nil,
                             netNewsWire: Set<String>? = nil,
                             embedding: (@Sendable (Theme) throws -> FontEmbedding)? = nil) throws -> [GeneratedFile] {
        var files: [(GeneratedFormat, GeneratedFile)] = []
        if includeDefaults {
            files.append((.css, GeneratedFile(path: "tokens.css", contents: CSSEmitter.emit())))
            files.append((.json, GeneratedFile(path: "tokens.json", contents: JSONEmitter.emit())))
            files.append((.components, GeneratedFile(path: "components.css", contents: ComponentsCSSEmitter.emit())))
        }
        for theme in themes {
            files.append((.css, GeneratedFile(path: "themes/\(theme.id).css", contents: try ThemeCSSEmitter.emit(theme, scope: scope))))
            files.append((.json, GeneratedFile(path: "themes/\(theme.id).json", contents: try ThemeJSONEmitter.emit(theme))))
            if theme.id == tumblrThemeID {
                files.append((.tumblr, GeneratedFile(path: "themes/\(theme.id).tumblr.css", contents: try TumblrEmitter.emit(theme))))
                files.append((.tumblr, GeneratedFile(path: "themes/\(theme.id).tumblr.html", contents: try TumblrThemeEmitter.emit(theme))))
            }
            files.append((.ansi, GeneratedFile(path: "themes/\(theme.id).ansi.txt", contents: try ANSIEmitter.emit(theme))))
            files.append((.slides, GeneratedFile(path: "themes/\(theme.id).slides.txt", contents: try SlidesEmitter.emitList(theme))))
            files.append((.slides, GeneratedFile(path: "themes/\(theme.id).slides.fonts.xml", contents: try SlidesEmitter.emitFontScheme(theme))))
            for slot in ThemeSlot.slots(for: theme) where !slot.increasedContrast {
                files.append((.slides, GeneratedFile(path: "themes/\(theme.id).slides.colors.\(slot.name).xml",
                                                     contents: try SlidesEmitter.emitColourScheme(theme, slot: slot))))
            }
            let standard = ThemeSlot.slots(for: theme).filter { !$0.increasedContrast }
            if let first = standard.first {
                files.append((.gtk, GeneratedFile(path: "themes/\(theme.id).gtk.css", contents: try GTKEmitter.emit(theme, slot: first))))
            }
            if theme.appearances == .both, let dark = standard.first(where: { $0.appearance == .dark }) {
                files.append((.gtk, GeneratedFile(path: "themes/\(theme.id).gtk-dark.css", contents: try GTKEmitter.emit(theme, slot: dark))))
            }
            if let settings = GTKEmitter.settings(theme) {
                files.append((.gtk, GeneratedFile(path: "themes/\(theme.id).gtk-settings.ini", contents: settings)))
            }
            if GlassEmitter.hasGlass(theme) {
                files.append((.swiftui, GeneratedFile(path: "themes/\(theme.id).glass.swift", contents: try GlassEmitter.emit(theme))))
            }
            for icon in theme.icons?.icons ?? [] {
                files.append((.icons, GeneratedFile(path: "themes/\(theme.id).icons/\(icon.name).svg", contents: IconEmitter.emit(icon))))
            }
            if (netNewsWire ?? netNewsWireThemeIDs).contains(theme.id) {
                for file in try NetNewsWireEmitter.emit(theme, embedding: try embedding?(theme)) {
                    files.append((.netnewswire, GeneratedFile(path: "themes/\(theme.id).netnewswire/\(file.path)", contents: file.contents)))
                }
            }
        }
        if includeDefaults {
            for file in try GalleryEmitter.emit(themes: themes) { files.append((.gallery, file)) }
        }
        return files.filter { formats?.contains($0.0) ?? true }.map(\.1)
    }

    /// Runs the command line: `[emit] [--all | --theme <id> [--scope <selector>]] [--components] [--format <name>[,<name>]]... [directory]`, or `list`.
    ///
    /// `--scope <selector>` (with `--theme`) writes that theme's CSS under the selector instead of its `[data-theme-name]` attribute, e.g. `--scope :root`.
    ///
    /// `--theme <id> --format netnewswire` writes that theme's NetNewsWire bundle even when it is not in ``netNewsWireThemeIDs``; without
    /// `--format netnewswire` a theme gets a bundle only if it is in that set.
    ///
    /// `--embed-installed-fonts` (with `--format netnewswire`) embeds this machine's installed copies of the faces each bundle names
    /// (``InstalledFonts/embedding(for:)``), for the owner's own devices. The directory must be outside the working directory, so
    /// licensed faces never reach the repository.
    ///
    /// `--components` keeps `components.css` (alone, or with the kinds `--format` names); `--all`, the default, includes it.
    ///
    /// With no arguments, or only a directory (the form `design-tokens Generated` has always had), every file is
    /// written. `--theme <id>` writes that theme's files only. `--format` (repeatable, or comma-separated) keeps only those kinds of file
/// (css, json, tumblr, ansi, slides, components, gtk, icons, gallery, swiftui, netnewswire); with no `--theme` the two default files count as css and json. `list` returns the theme ids and writes nothing.
    /// Arguments are checked before anything is written, so a refusal leaves the directory alone.
    ///
    /// - Returns: The paths written (relative to the directory), or the theme ids for `list`.
    /// - Throws: ``GeneratorError`` for an unknown theme, flag or missing value; a file error from writing.
    @discardableResult
    public static func run(arguments: [String], defaultDirectory: String = "Generated") throws -> [String] {
        var arguments = arguments
        if arguments.first == "list" { return Theme.all.map(\.id) }
        if arguments.first == "emit" { arguments.removeFirst() }
        var themeID: String?
        var directory: String?
        var formats: Set<GeneratedFormat>?
        var scope: String?
        var embed = false
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            switch argument {
            case "--all":
                themeID = nil
            case "--theme":
                guard index + 1 < arguments.count else { throw GeneratorError.missingValue("--theme") }
                index += 1
                themeID = arguments[index]
            case "--scope":
                guard index + 1 < arguments.count else { throw GeneratorError.missingValue("--scope") }
                index += 1
                scope = arguments[index]
            case "--embed-installed-fonts":
                embed = true
            case "--components":
                formats = (formats ?? []).union([.components])
            case "--format":
                guard index + 1 < arguments.count else { throw GeneratorError.missingValue("--format") }
                index += 1
                var chosen = formats ?? []
                for name in arguments[index].split(separator: ",").map(String.init) {
                    guard let format = GeneratedFormat(rawValue: name) else { throw GeneratorError.unknownFormat(name) }
                    chosen.insert(format)
                }
                guard !chosen.isEmpty else { throw GeneratorError.unknownFormat(arguments[index]) }
                formats = chosen
            default:
                guard !argument.hasPrefix("--"), directory == nil else { throw GeneratorError.unknownArgument(argument) }
                directory = argument
            }
            index += 1
        }
        if scope != nil, themeID == nil { throw GeneratorError.scopeNeedsTheme }
        let base = URL(fileURLWithPath: directory ?? defaultDirectory, isDirectory: true)
        let embedding = embed ? try embeddingReader(formats: formats, base: base) : nil
        let files: [GeneratedFile]
        if let themeID {
            guard let theme = Theme.named(themeID) else { throw GeneratorError.unknownTheme(themeID) }
            let bundles = formats?.contains(.netnewswire) == true ? [themeID] : netNewsWireThemeIDs
            files = try Self.files(for: [theme], includeDefaults: false, formats: formats, scope: scope, netNewsWire: bundles,
                                   embedding: embedding)
        } else {
            files = try Self.files(formats: formats, embedding: embedding)
        }
        for file in files {
            let url = base.appendingPathComponent(file.path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try file.contents.write(to: url, atomically: true, encoding: .utf8)
        }
        return files.map(\.path)
    }

    /// Whether `output` is `working` or inside it, compared as real locations: each is resolved through symbolic links first,
    /// so a path reached through a link (on macOS `/tmp` is one to `/private/tmp`) is judged by where it leads. An output that
    /// does not exist yet is resolved from its nearest existing parent.
    static func isWithin(_ output: URL, working: URL) -> Bool {
        let inner = realComponents(output), outer = realComponents(working)
        return inner.count >= outer.count && Array(inner.prefix(outer.count)) == outer
    }

    /// A path's components with every symbolic link in its existing part resolved, and the part that does not exist yet
    /// appended as written. Iterative, bounded by the path's depth.
    private static func realComponents(_ url: URL) -> [String] {
        var existing = url.standardizedFileURL
        var missing: [String] = []
        while !FileManager.default.fileExists(atPath: existing.path), existing.pathComponents.count > 1 {
            missing.insert(existing.lastPathComponent, at: 0)
            existing = existing.deletingLastPathComponent()
        }
        return existing.resolvingSymlinksInPath().pathComponents + missing
    }

    /// What `--embed-installed-fonts` reads fonts with, once the request is allowed: NetNewsWire only, and outside the working directory.
    private static func embeddingReader(formats: Set<GeneratedFormat>?, base: URL) throws -> @Sendable (Theme) throws -> FontEmbedding {
        guard formats?.contains(.netnewswire) == true else { throw GeneratorError.embedNeedsNetNewsWire }
        let working = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
        guard !isWithin(base, working: working) else { throw GeneratorError.embedInsideWorkingDirectory(base.path) }
        #if canImport(CoreText)
        return { try InstalledFonts.embedding(for: $0) }
        #else
        throw GeneratorError.embedUnavailable
        #endif
    }
}
