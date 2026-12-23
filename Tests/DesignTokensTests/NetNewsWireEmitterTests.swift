import Foundation
import Testing
@testable import DesignTokens

/// The NetNewsWire theme bundle. Expected values come from the theme's own data (its palette per slot, its type roles, its
/// rules) or from the format's rules (the four file names, the Info.plist keys, the macros), never from the emitter's output.
@Suite("NetNewsWire emitter")
struct NetNewsWireEmitterTests {
    private static let fileNames = ["Info.plist", "stylesheet.css", "template.html", "template7.3.html"]

    private func file(_ name: String, of theme: Theme) throws -> String {
        let files = try NetNewsWireEmitter.emit(theme)
        return try #require(files.first { $0.path == "\(NetNewsWireEmitter.bundleName(theme)).nnwtheme/\(name)" }).contents
    }

    private func plist(_ theme: Theme) throws -> [String: Any] {
        let text = try file("Info.plist", of: theme)
        let object = try PropertyListSerialization.propertyList(from: Data(text.utf8), format: nil)
        return try #require(object as? [String: Any])
    }

    /// The text between an exact opening and the first `closing` after it.
    private func block(_ text: String, opening: String, closing: String = "\n}\n") -> String? {
        guard let start = text.range(of: opening) else { return nil }
        guard let end = text.range(of: closing, range: start.upperBound..<text.endIndex) else { return nil }
        return String(text[start.upperBound..<end.lowerBound])
    }

    private func hex(_ theme: Theme, _ slotName: String, _ role: ColorRole) throws -> String {
        let slot = try #require(ThemeSlot.slots(for: theme).first { $0.name == slotName })
        return ColorValue(slot.rgb(theme.palette[role], in: theme)).hex
    }

    /// The custom properties the stylesheet maps from palette roles.
    private static let colourMap: [(String, ColorRole)] = [
        ("--canvas", .background), ("--text", .ink), ("--muted", .secondaryInk), ("--link", .link),
        ("--accent", .accent), ("--rule", .rule), ("--code-surface", .surface),
    ]

    /// `major * 10000 + minor * 100 + patch`, worked out here from the version string.
    private static func expectedVersion(_ version: String) throws -> Int {
        let parts = version.split(separator: ".").compactMap { Int($0) }
        try #require(parts.count == 3)
        return parts[0] * 10000 + parts[1] * 100 + parts[2]
    }

    // MARK: The bundle

    @Test("the bundle is a folder named after the theme holding exactly the four files NetNewsWire reads")
    func bundleShape() throws {
        let paths = try NetNewsWireEmitter.emit(.swiss).map(\.path)
        #expect(Set(paths) == Set(Self.fileNames.map { "Swiss.nnwtheme/\($0)" }))
        #expect(paths.count == 4)
        let economist = try NetNewsWireEmitter.emit(.economist).map(\.path)
        #expect(Set(economist) == Set(Self.fileNames.map { "Dismal Scientist.nnwtheme/\($0)" }))
    }

    // The owner's names for the reader (2026-12-23): FT is "Pink Sheet", Economist is "Dismal Scientist"; every other
    // theme keeps its own name. Before the first public release the two took reader ids too (the owner's call, 2026-12-23), so
    // nothing in their bundles names a paper; the identifier is the reader id's, fixed from then on.
    @Test("FT is Pink Sheet and Economist is Dismal Scientist in NetNewsWire, identified as com.jpEnterprises.pink-sheet and .dismal-scientist")
    func readerNames() throws {
        #expect(NetNewsWireEmitter.bundleName(.ft) == "Pink Sheet")
        #expect(NetNewsWireEmitter.bundleName(.economist) == "Dismal Scientist")
        #expect(NetNewsWireEmitter.bundleName(.legacyAccessible) == "Legacy Accessible")
        #expect(NetNewsWireEmitter.bundleName(.swiss) == "Swiss")
        #expect(try plist(.ft)["Name"] as? String == "Pink Sheet")
        #expect(try plist(.ft)["ThemeIdentifier"] as? String == "com.jpEnterprises.pink-sheet")
        #expect(try plist(.economist)["Name"] as? String == "Dismal Scientist")
        #expect(try plist(.economist)["ThemeIdentifier"] as? String == "com.jpEnterprises.dismal-scientist")
        #expect(try plist(.legacyAccessible)["ThemeIdentifier"] as? String == "com.jpEnterprises.legacy-accessible")
        #expect(NetNewsWireEmitter.readerIDs == ["ft": "pink-sheet", "economist": "dismal-scientist"])
    }

    @Test("a reader-named bundle's comments and markup name it by its reader id and name, never the theme's own name")
    func readerNamedHeaders() throws {
        for (theme, readerID, readerName, ownName) in [(Theme.ft, "pink-sheet", "Pink Sheet", "Financial Times"),
                                                       (Theme.economist, "dismal-scientist", "Dismal Scientist", "Economist")] {
            for name in ["stylesheet.css", "template.html", "template7.3.html"] {
                let text = try file(name, of: theme)
                let header = try #require(text.split(whereSeparator: \.isNewline).first)
                #expect(header.contains("NetNewsWire theme: \(readerID) (\(readerName))"), "\(theme.id) \(name)")
                // comments only: a font stack names the faces it asks for, which may carry a paper's name
                for comment in text.matches(of: /\/\*[\s\S]*?\*\/|<!--[\s\S]*?-->/) {
                    #expect(!comment.output.contains(ownName), "\(theme.id) \(name)")
                }
                #expect(!text.contains("theme: \(theme.id) "), "\(theme.id) \(name)")
            }
            #expect(try file("template.html", of: theme).contains("data-nnw-theme=\"\(readerID)\""))
        }
    }

    @Test("Info.plist parses and carries each key with its exact value; Version is major*10000 + minor*100 + patch")
    func infoPlist() throws {
        let dict = try plist(.swiss)
        #expect(Set(dict.keys) == ["ThemeIdentifier", "Name", "CreatorHomePage", "CreatorName", "Version",
                                   "CFBundleShortVersionString", "NSHumanReadableCopyright"])
        #expect(dict["ThemeIdentifier"] as? String == "com.jpEnterprises.swiss")
        #expect(dict["Name"] as? String == "Swiss")
        #expect(dict["CreatorHomePage"] as? String == "https://justinpurnell.com")
        #expect(dict["CreatorName"] as? String == "Justin Purnell")
        #expect(dict["Version"] as? Int == (try Self.expectedVersion(DesignTokens.version)))
        #expect(dict["CFBundleShortVersionString"] as? String == DesignTokens.version)
        #expect(dict["NSHumanReadableCopyright"] as? String == "Copyright © 2026 Justin Purnell")
        #expect(try plist(.economist)["ThemeIdentifier"] as? String == "com.jpEnterprises.dismal-scientist")
    }

    @Test("the bundle version is the closed form of the release: 1.3.0 is 10300, 2.10.4 is 21004; a non-release string has none")
    func bundleVersion() {
        #expect(NetNewsWireEmitter.bundleVersion(for: "1.3.0") == 10300)
        #expect(NetNewsWireEmitter.bundleVersion(for: "2.10.4") == 21004)
        #expect(NetNewsWireEmitter.bundleVersion(for: "0.0.1") == 1)
        #expect(NetNewsWireEmitter.bundleVersion(for: "1.3") == nil)
        #expect(NetNewsWireEmitter.bundleVersion(for: "1.x.0") == nil)
        #expect(NetNewsWireEmitter.bundleVersion(for: "0.0.0") == nil)
    }

    @Test("Info.plist is a standard XML plist with Apple's DTD and tab indentation")
    func plistForm() throws {
        let text = try file("Info.plist", of: .swiss)
        #expect(text.hasPrefix("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n<plist version=\"1.0\">\n<dict>\n\t<key>ThemeIdentifier</key>\n"))
        #expect(text.contains("\t<key>Version</key>\n\t<integer>"))
        #expect(text.hasSuffix("</dict>\n</plist>\n"))
    }

    @Test("Name equals the bundle folder's stem for every theme")
    func nameIsFolderStem() throws {
        for theme in Theme.all {
            let files = try NetNewsWireEmitter.emit(theme)
            let folder = try #require(files.first?.path.split(separator: "/").first.map(String.init))
            #expect(folder.hasSuffix(".nnwtheme"), "\(theme.id)")
            #expect(try plist(theme)["Name"] as? String == String(folder.dropLast(".nnwtheme".count)), "\(theme.id)")
            let renamed = ["ft": "Pink Sheet", "economist": "Dismal Scientist"]
            #expect(try plist(theme)["Name"] as? String == (renamed[theme.id] ?? theme.name), "\(theme.id)")
        }
    }

    @Test("no starter placeholder survives in the identifying keys")
    func noPlaceholders() throws {
        for theme in Theme.all {
            let dict = try plist(theme)
            for key in ["ThemeIdentifier", "Name", "CreatorHomePage", "CreatorName"] {
                let value = try #require(dict[key] as? String).lowercased()
                for token in ["starter", "example.com", "your name", "change me", "todo"] {
                    #expect(!value.contains(token), "\(theme.id) \(key) contains \(token)")
                }
            }
        }
    }

    @Test("a name with XML's special characters is escaped, and the plist still reads it back exactly")
    func xmlEscaping() throws {
        var theme = Theme.swiss
        theme.name = "Swiss & <Co> \"Quoted\""
        #expect(try plist(theme)["Name"] as? String == "Swiss & <Co> \"Quoted\"")
    }

    @Test("a creator passed in is written to CreatorName, CreatorHomePage and the copyright, escaped; the identifier does not change")
    func customCreator() throws {
        let creator = NetNewsWireCreator(name: "A & B", homePage: "https://example.org/a?b=1&c=2", copyright: "© <2026> A & B")
        let files = try NetNewsWireEmitter.emit(.swiss, creator: creator)
        let text = try #require(files.first { $0.path == "Swiss.nnwtheme/Info.plist" }).contents
        let object = try PropertyListSerialization.propertyList(from: Data(text.utf8), format: nil)
        let dict = try #require(object as? [String: Any])
        #expect(dict["CreatorName"] as? String == "A & B")
        #expect(dict["CreatorHomePage"] as? String == "https://example.org/a?b=1&c=2")
        #expect(dict["NSHumanReadableCopyright"] as? String == "© <2026> A & B")
        #expect(dict["ThemeIdentifier"] as? String == "com.jpEnterprises.swiss")
    }

    @Test("a theme whose id is not a slug is refused, not escaped")
    func invalidID() {
        var theme = Theme.swiss
        theme.id = "bad id"
        #expect(throws: ThemeEmitError.invalidID("bad id")) { _ = try NetNewsWireEmitter.emit(theme) }
    }

    // MARK: Templates

    @Test("no HTML comment in either template holds a bracketed macro: NetNewsWire substitutes inside comments too")
    func noMacroInComments() throws {
        var hostile = Theme.swiss
        hostile.name = "[[body]] --> [[title]]"
        for theme in Theme.all + [hostile] {
            for name in ["template.html", "template7.3.html"] {
                let html = try file(name, of: theme)
                for comment in html.matches(of: /<!--[\s\S]*?-->/) {
                    #expect(!comment.output.contains("[["), "\(theme.id) \(name): \(comment.output)")
                }
            }
        }
    }

    @Test("template.html has no media macros; template7.3.html places primary_media and enclosures")
    func mediaMacros() throws {
        let old = try file("template.html", of: .swiss)
        let new = try file("template7.3.html", of: .swiss)
        #expect(!old.contains("[[primary_media]]") && !old.contains("[[enclosures]]"))
        #expect(new.contains("[[primary_media]]") && new.contains("[[enclosures]]"))
        let primary = try #require(new.range(of: "[[primary_media]]")).lowerBound
        let body = try #require(new.range(of: "[[body]]")).lowerBound
        let enclosures = try #require(new.range(of: "[[enclosures]]")).lowerBound
        #expect(primary < body && body < enclosures)
    }

    @Test("the body is inside .articleBody with the text size class, and the header carries the article macros")
    func templateStructure() throws {
        for name in ["template.html", "template7.3.html"] {
            let html = try file(name, of: .swiss)
            #expect(html.contains("<div class=\"articleBody [[text_size_class]]\">[[body]]</div>"), "\(name)")
            #expect(html.contains("<main class=\"article\" data-nnw-theme=\"swiss\">"), "\(name)")
            for macro in ["feed_link", "avatar_src", "feed_link_title", "preferred_link", "title", "byline", "dateline_style",
                          "datetime_long", "date_medium", "external_link", "external_link_label"] {
                #expect(html.contains("[[\(macro)]]"), "\(name) lacks \(macro)")
            }
        }
    }

    @Test("templates load nothing from the bundle: no script src, no stylesheet link, no src that is not a macro")
    func templatesLoadNothing() throws {
        for theme in Theme.all {
            for name in ["template.html", "template7.3.html"] {
                let html = try file(name, of: theme)
                #expect(!html.contains("<script"), "\(theme.id) \(name)")
                #expect(!html.contains("<link"), "\(theme.id) \(name)")
                for match in html.matches(of: /(?:src|poster)="([^"]*)"/) {
                    #expect(match.output.1.hasPrefix("[[") && match.output.1.hasSuffix("]]"), "\(theme.id) \(name): \(match.output.0)")
                }
            }
        }
    }

    // MARK: Stylesheet

    @Test("the stylesheet imports nothing and loads no file: no @import, no @font-face, no url() but data:")
    func stylesheetLoadsNothing() throws {
        for theme in Theme.all {
            let css = try file("stylesheet.css", of: theme)
            #expect(!css.contains("@import"), "\(theme.id)")
            #expect(!css.contains("@font-face"), "\(theme.id)")
            for match in css.matches(of: /url\(\s*['"]?([^'")]*)/) {
                #expect(match.output.1.hasPrefix("data:"), "\(theme.id)")
            }
        }
    }

    @Test("text size: [[font-size]] on :root for iOS, and the five macOS classes in both spellings")
    func textSize() throws {
        let css = try file("stylesheet.css", of: .swiss)
        #expect(css.contains(":root {\n  font-size: [[font-size]]px;\n  -webkit-text-size-adjust: none;\n}"))
        for (selector, size) in [(".smallText", 14), (".mediumText", 16), (".largeText", 18),
                                 (".xlargeText,\n.xLargeText", 20), (".xxlargeText,\n.xxLargeText", 22)] {
            #expect(css.contains("\(selector) {\n  font-size: \(size)px;\n}"), "\(selector)")
        }
    }

    @Test("Swiss's light slot sets the colour properties at :root, from the palette roles")
    func lightColours() throws {
        let css = try file("stylesheet.css", of: .swiss)
        let root = try #require(block(css, opening: ":root {\n  color-scheme:"))
        for (name, role) in Self.colourMap {
            #expect(root.contains("\(name): \(try hex(.swiss, "light", role));"), "\(name)")
        }
        #expect(css.contains(":root {\n  color-scheme: light dark;"))
    }

    @Test("a dark block is written exactly when the theme has a dark appearance, with the dark slot's colours")
    func darkBlock() throws {
        #expect(Theme.swiss.appearances == .both)
        let swiss = try file("stylesheet.css", of: .swiss)
        let dark = try #require(block(swiss, opening: "@media (prefers-color-scheme: dark) {\n  :root {", closing: "\n  }\n}"))
        for (name, role) in Self.colourMap {
            #expect(dark.contains("\(name): \(try hex(.swiss, "dark", role));"), "\(name)")
        }
        let lightOnly = Theme.all.filter { $0.appearances == .lightOnly }
        #expect(!lightOnly.isEmpty)
        for theme in lightOnly {
            let css = try file("stylesheet.css", of: theme)
            #expect(!css.contains("prefers-color-scheme: dark"), "\(theme.id)")
            #expect(css.contains(":root {\n  color-scheme: light;"), "\(theme.id)")
        }
        for theme in Theme.all {
            let css = try file("stylesheet.css", of: theme)
            #expect(css.contains("prefers-color-scheme: dark") == (theme.appearances == .both), "\(theme.id)")
        }
    }

    @Test("a fixed-dark theme declares color-scheme: dark and puts its only colours at :root")
    func fixedDark() throws {
        let theme = try #require(Theme.all.first { $0.appearances == .fixedDark })
        let css = try file("stylesheet.css", of: theme)
        let root = try #require(block(css, opening: ":root {\n  color-scheme: dark;"))
        #expect(root.contains("--canvas: \(try hex(theme, "dark", .background));"))
        #expect(root.contains("--text: \(try hex(theme, "dark", .ink));"))
    }

    @Test("increased contrast: only the colours that change, under prefers-contrast, ahead of the dark scheme so dark still wins")
    func increasedContrast() throws {
        for theme in Theme.all {
            let css = try file("stylesheet.css", of: theme)
            let first = try #require(ThemeSlot.slots(for: theme).first)
            let firstName = first.name
            let changed = try Self.colourMap.filter { try hex(theme, firstName, $0.1) != hex(theme, firstName + "-increased", $0.1) }
            let opening = "@media (prefers-contrast: more) {\n  :root {"
            if changed.isEmpty {
                #expect(!css.contains(opening), "\(theme.id)")
                continue
            }
            let contrast = try #require(block(css, opening: opening, closing: "\n  }\n}"), "\(theme.id)")
            for (name, role) in Self.colourMap {
                let expected = "\(name): \(try hex(theme, firstName + "-increased", role));"
                #expect(contrast.contains(expected) == changed.contains { $0.0 == name }, "\(theme.id) \(name)")
            }
            if let darkScheme = css.range(of: "@media (prefers-color-scheme: dark)") {
                #expect(try #require(css.range(of: opening)).lowerBound < darkScheme.lowerBound, "\(theme.id)")
            }
        }
    }

    @Test("fonts: body text from the body role, the title from the title role, headings from the heading role, code from the monospace role")
    func fonts() throws {
        let css = try file("stylesheet.css", of: .economist)
        #expect(css.contains("--body-font: \"Economist Serif\", \"Economist Serif VF\", \"Equity A\", \"Equity B\", \(FontStack.serifNewYork);"))
        // Economist's title and headings are its UI headline face, Economist Serif, with Equity and the system serif behind it
        let headline = "\"Economist Serif\", \"Economist Serif VF\", \"Equity A\", \"Equity B\", \(FontStack.serifNewYork)"
        #expect(css.contains("--title-font: \(headline);"))
        #expect(css.contains("--heading-font: \(headline);"))
        #expect(css.contains("--code-font: \(FontStack.mono);"))
        let system7 = try file("stylesheet.css", of: .system7)
        #expect(system7.contains("--body-font: \"Chicago\", \"Geneva\", \(FontStack.sans);"))
        #expect(system7.contains("--code-font: \"Monaco\", \"Menlo\", \(FontStack.mono);"))
    }

    @Test("the title takes the title role's size relative to body text, its weight and its tracking")
    func titleType() throws {
        let css = try file("stylesheet.css", of: .swiss)
        let type = Theme.swiss.structure.type
        let h1 = try #require(block(css, opening: "\nh1 {\n"))
        // Swiss: title 34 over body 16 is 2.125em; weight 800; tracking -0.03em
        #expect(abs(type.uiTitle.size / type.body.size - 2.125) < 1e-12)
        #expect(h1.contains("  font-size: 2.125em;"))
        #expect(h1.contains("  font-weight: \(type.uiTitle.weight);"))
        #expect(h1.contains("  letter-spacing: -0.03em;"))
        #expect(h1.contains("  font-family: var(--title-font);"))
    }

    @Test("the title rule: Economist's red 1px rule above the title, Swiss's 3px ink rule above it, none for FT")
    func titleRule() throws {
        let economist = try file("stylesheet.css", of: .economist)
        let economistRule = Theme.economist.structure.rules.title
        #expect(economistRule.position == .aboveTitle && economistRule.colour == .negative && economistRule.weight == 1)
        let h1 = try #require(block(economist, opening: "\nh1 {\n"))
        #expect(h1.contains("  border-top: 1px solid var(--title-rule);"))
        #expect(economist.contains("--title-rule: \(try hex(.economist, "light", .negative));"))
        let economistDark = try #require(block(economist, opening: "@media (prefers-color-scheme: dark) {\n  :root {", closing: "\n  }\n}"))
        #expect(economistDark.contains("--title-rule: \(try hex(.economist, "dark", .negative));"))

        let swiss = try file("stylesheet.css", of: .swiss)
        #expect(try #require(block(swiss, opening: "\nh1 {\n")).contains("  border-top: 3px solid var(--title-rule);"))
        #expect(swiss.contains("--title-rule: \(try hex(.swiss, "light", .ink));"))

        #expect(Theme.ft.structure.rules.title.position == .none)
        let ft = try file("stylesheet.css", of: .ft)
        #expect(!ft.contains("--title-rule"))
        #expect(!(try #require(block(ft, opening: "\nh1 {\n"))).contains("border-top"))
    }

    @Test("code and pre take the control radius; content cannot overflow sideways")
    func radiusAndOverflow() throws {
        let css = try file("stylesheet.css", of: .swiss)
        let radius = Theme.swiss.structure.layout.controlRadius
        #expect(radius == 4)
        #expect(try #require(block(css, opening: "\npre {\n")).contains("  border-radius: 4px;"))
        #expect(try #require(block(css, opening: "\npre {\n")).contains("  overflow-x: auto;"))
        #expect(css.contains("overflow-wrap: break-word;"))
        #expect(css.contains("img,\nvideo,\naudio,\niframe {\n  height: auto;\n  max-width: 100%;\n}"))
        #expect(try #require(block(css, opening: "\ntable {\n")).contains("  overflow-x: auto;"))
    }

    // NetNewsWire's main.js wraps an iframe with no pixel height in <div class="iframeWrap"> and leaves its size to the
    // theme; a theme without these rules shows it at the browser's default 300 x 150. That is how a YouTube attachment
    // in [[primary_media]] arrives. Expected values are NetNewsWire's own Default theme (stylesheet.css at ba812ad).
    @Test("a size-less iframe fills the column at 16:9, video embeds fill it too, and body-relative heights are capped")
    func embeds() throws {
        let css = try file("stylesheet.css", of: .swiss)
        let wrap = try #require(block(css, opening: "\n.iframeWrap {\n"))
        #expect(wrap.contains("  position: relative;"))
        #expect(wrap.contains("  display: block;"))
        #expect(wrap.contains("  padding-top: 56.25%;"))
        let wrapped = try #require(block(css, opening: "\n.iframeWrap iframe {\n"))
        for line in ["  position: absolute;", "  top: 0;", "  left: 0;", "  height: 100% !important;", "  width: 100% !important;"] {
            #expect(wrapped.contains(line), "\(line)")
        }
        let video = try #require(block(css, opening: "\niframe:is([src*=\"youtube.com/embed/\"], [src*=\"youtube-nocookie.com/embed/\"], [src*=\"player.vimeo.com/video/\"]) {\n"))
        #expect(video.contains("  width: 100%;"))
        #expect(try #require(block(css, opening: "\niframe.nnw-constrained {\n")).contains("  max-height: 50vw;"))
    }

    // WebKit gives an iframe a 2px inset border outside its content box, so one at width: 100% ends 4px past the
    // column's right edge, with a light frame round the player (seen on an iPhone in a 512 Pixels article).
    @Test("iframes have no border, so a full-width player ends at the column's edge")
    func iframesHaveNoBorder() throws {
        for theme in [Theme.swiss, .ft, .economist, .legacyAccessible] {
            let css = try file("stylesheet.css", of: theme)
            let rule = try #require(block(css, opening: "\n\niframe {\n"), "\(theme.id)")
            #expect(rule.contains("  border: 0;"), "\(theme.id)")
        }
    }

    @Test("footnote popovers take the canvas, rule and text")
    func footnotes() throws {
        let css = try file("stylesheet.css", of: .swiss)
        let popover = try #require(block(css, opening: ".newsfoot-footnote-popover,\n.newsfoot-footnote-popover-arrow {\n"))
        #expect(popover.contains("background: var(--canvas);"))
        #expect(popover.contains("border: 1px solid var(--rule);"))
        #expect(popover.contains("color: var(--text);"))
    }

    @Test("every generated file is deterministic and its header names the theme, the release and the content hash")
    func headers() throws {
        let hash = try ThemeCodec.fingerprint(of: .swiss)
        #expect(try NetNewsWireEmitter.emit(.swiss) == (try NetNewsWireEmitter.emit(.swiss)))
        for name in ["stylesheet.css", "template.html", "template7.3.html"] {
            let text = try file(name, of: .swiss)
            let header = try #require(text.split(whereSeparator: \.isNewline).first)
            #expect(header.contains("swiss (Swiss)"), "\(name)")
            #expect(header.contains("DesignTokens \(DesignTokens.version)"), "\(name)")
            #expect(header.contains("fnv1a64:\(hash)"), "\(name)")
        }
    }

    // MARK: Generator

    @Test("the committed set has Swiss, FT, Economist and Legacy Accessible, each under themes/<id>.netnewswire/")
    func generatorFiles() throws {
        let paths = try Generator.files(formats: [.netnewswire]).map(\.path)
        let bundles = ["swiss": "Swiss", "ft": "Pink Sheet", "economist": "Dismal Scientist", "legacy-accessible": "Legacy Accessible"]
        let expected = bundles.flatMap { id, name in Self.fileNames.map { "themes/\(id).netnewswire/\(name).nnwtheme/\($0)" } }
        #expect(Set(paths) == Set(expected))
        #expect(paths.count == 16)
        #expect(Generator.netNewsWireThemeIDs == ["swiss", "ft", "economist", "legacy-accessible"])
    }

    @Test("--theme house --format netnewswire writes House's bundle, which the committed set does not hold")
    func commandLineAnyTheme() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("nnw-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try Generator.run(arguments: ["emit", "--theme", "house", "--format", "netnewswire", directory.path])
        #expect(Set(written) == Set(Self.fileNames.map { "themes/house.netnewswire/House.nnwtheme/\($0)" }))
        #expect(written.count == 4)
        let stylesheet = try String(contentsOf: directory.appendingPathComponent("themes/house.netnewswire/House.nnwtheme/stylesheet.css"),
                                    encoding: .utf8)
        #expect(stylesheet == (try file("stylesheet.css", of: .house)))
        // a theme's files without --format stay the committed kinds
        let plain = try Generator.run(arguments: ["emit", "--theme", "house", directory.path])
        #expect(!plain.contains { $0.contains(".netnewswire/") })
    }
}
