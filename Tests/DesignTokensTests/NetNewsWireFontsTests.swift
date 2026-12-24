import Foundation
import Testing
@testable import DesignTokens

/// A NetNewsWire bundle's faces: the names an installed face also goes by, and fonts embedded for one machine's own bundle.
/// Expected stacks are built here from ``FontStack`` and the theme's named faces; the base64 of four known bytes is worked by hand.
@Suite("NetNewsWire fonts")
struct NetNewsWireFontsTests {
    private func stylesheet(_ theme: Theme, embedding: FontEmbedding? = nil) throws -> String {
        let files = try NetNewsWireEmitter.emit(theme, embedding: embedding)
        let path = "\(NetNewsWireEmitter.bundleName(theme)).nnwtheme/stylesheet.css"
        return try #require(files.first { $0.path == path }).contents
    }

    @Test("Pink Sheet names Financier Display, then Financier Display VF, then the serif; Metric is unchanged")
    func financierAlias() throws {
        let css = try stylesheet(.ft)
        let serif = "\"Financier Display\", \"Financier Display VF\", \(FontStack.serifNewYork)"
        #expect(css.contains("  --title-font: \(serif);"))
        #expect(css.contains("  --heading-font: \(serif);"))
        #expect(css.contains("  --body-font: \"Metric\", \(FontStack.sans);"))
        #expect(NetNewsWireEmitter.alsoInstalledAs == ["Financier Display": ["Financier Display VF"], "Economist Serif": ["Economist Serif VF"]])
    }

    @Test("Dismal Scientist's title and headings are Economist Serif (and its VF name), Equity A, Equity B, then the serif, and so is body text; labels stay Econ Sans Cnd")
    func economistHeadlines() throws {
        let css = try stylesheet(.economist)
        let headline = "\"Economist Serif\", \"Economist Serif VF\", \"Equity A\", \"Equity B\", \(FontStack.serifNewYork)"
        let condensed = "\"Econ Sans Cnd\", \(FontStack.sans)"
        #expect(css.contains("  --title-font: \(headline);"))
        #expect(css.contains("  --heading-font: \(headline);"))
        #expect(css.contains("  --body-font: \(headline);"))
        #expect(css.contains("  --label-font: \(condensed);"))
    }

    @Test("the faces a bundle names, each once, in the order the stacks name them")
    func namedFaces() {
        #expect(NetNewsWireEmitter.namedFaces(.ft) == ["Metric", "Financier Display", "Financier Display VF"])
        #expect(NetNewsWireEmitter.namedFaces(.economist) == ["Economist Serif", "Economist Serif VF", "Equity A", "Equity B", "Econ Sans Cnd"])
    }

    @Test("with no embedding the stylesheet is the committed one, and declares no @font-face")
    func noEmbeddingIsCommitted() throws {
        for theme in [Theme.ft, .economist, .swiss] {
            let committed = try stylesheet(theme)
            let unembedded = try #require(try NetNewsWireEmitter.emit(theme).first { $0.path.hasSuffix("stylesheet.css") }).contents
            #expect(committed == unembedded, "\(theme.id)")
            #expect(!committed.contains("@font-face"), "\(theme.id)")
        }
    }

    @Test("an embedded face is an @font-face with its family, style, weight and a base64 data: source")
    func embeddedFace() throws {
        let face = EmbeddedFont(family: "Financier Display VF", weight: 300, italic: false, format: .truetype, data: Data([0, 1, 2, 3]))
        let css = try stylesheet(.ft, embedding: FontEmbedding(fonts: [face], missing: ["Metric"]))
        #expect(css.contains("""
            @font-face {
              font-family: "Financier Display VF";
              font-style: normal;
              font-weight: 300;
              src: url("data:font/ttf;base64,AAECAw==") format("truetype");
            }
            """))
        #expect(css.contains("Embedded from the machine that built it: Financier Display VF 300 normal."))
        #expect(css.contains("Not installed there: Metric."))
        #expect(css.contains("not for distribution"))
        // everything after the font block is the committed stylesheet's body
        let committed = try stylesheet(.ft)
        let committedBody = try #require(committed.range(of: ":root {")).lowerBound
        #expect(css.hasSuffix(String(committed[committedBody...])))
    }

    @Test("an italic OpenType face", arguments: [(EmbeddedFont.Format.opentype, "font/otf", "opentype"),
                                                (.woff2, "font/woff2", "woff2"), (.woff, "font/woff", "woff")])
    func formats(format: EmbeddedFont.Format, mime: String, name: String) throws {
        let face = EmbeddedFont(family: "Econ Sans Cnd", weight: 400, italic: true, format: format, data: Data([0xFF]))
        let css = try stylesheet(.economist, embedding: FontEmbedding(fonts: [face], missing: []))
        #expect(css.contains("  font-style: italic;\n  font-weight: 400;\n  src: url(\"data:\(mime);base64,/w==\") format(\"\(name)\");"))
        #expect(!css.contains("Not installed there"))
    }

    @Test("each stack embeds its first installed face only; a face no stack reaches is neither embedded nor missing")
    func firstInstalledPerStack() throws {
        let installed: Set<String> = ["Econ Sans Cnd", "Equity A", "Equity B"]
        let lookup: (String) throws -> [EmbeddedFont] = { family in
            installed.contains(family) ? [EmbeddedFont(family: family, weight: 400, italic: false, format: .truetype, data: Data([1]))] : []
        }
        let stacks = [["Econ Sans Cnd"], ["Economist Serif", "Economist Serif VF", "Equity A", "Equity B"], ["Econ Sans Cnd"]]
        let embedding = try FontEmbedding.firstInstalled(in: stacks, lookup: lookup)
        #expect(embedding.fonts.map(\.family) == ["Econ Sans Cnd", "Equity A"])
        #expect(embedding.missing == ["Economist Serif", "Economist Serif VF"])
        // a stack with nothing installed lists every face as missing
        let none = try FontEmbedding.firstInstalled(in: [["Metric"]], lookup: lookup)
        #expect(none.fonts.isEmpty)
        #expect(none.missing == ["Metric"])
    }

    @Test("a bundle's stacks: body, title, heading, label, code, each its named faces in order")
    func faceStacks() {
        let serif = ["Economist Serif", "Economist Serif VF", "Equity A", "Equity B"]
        #expect(NetNewsWireEmitter.faceStacks(.economist) == [serif, serif, serif, ["Econ Sans Cnd"]])
    }

    @Test("--embed-installed-fonts needs --format netnewswire")
    func embedNeedsNetNewsWire() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("nnw-\(UUID().uuidString)")
        #expect(throws: GeneratorError.embedNeedsNetNewsWire) {
            try Generator.run(arguments: ["emit", "--theme", "ft", "--embed-installed-fonts", directory.path])
        }
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test("--embed-installed-fonts refuses a directory inside the working directory, the default Generated included")
    func embedStaysOutOfTheRepository() {
        let inside = FileManager.default.currentDirectoryPath + "/nnw-embed-probe"
        #expect(throws: GeneratorError.embedInsideWorkingDirectory(inside)) {
            try Generator.run(arguments: ["emit", "--theme", "ft", "--format", "netnewswire", "--embed-installed-fonts", inside])
        }
        #expect(!FileManager.default.fileExists(atPath: inside))
        #expect(throws: GeneratorError.embedInsideWorkingDirectory(FileManager.default.currentDirectoryPath + "/Generated")) {
            try Generator.run(arguments: ["emit", "--theme", "ft", "--format", "netnewswire", "--embed-installed-fonts"])
        }
    }

    /// The guard compares real locations. A directory reached through a symbolic link to the working directory is inside it
    /// (on macOS `/tmp` is a link to `/private/tmp`, and a checkout there wrote its probe through the link before 1.5.1).
    @Test("--embed-installed-fonts: a path through a symbolic link into the working directory counts as inside it")
    func embedGuardResolvesLinks() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("embed-guard-\(UUID().uuidString)", isDirectory: true)
        let working = root.appendingPathComponent("repo", isDirectory: true)
        let outside = root.appendingPathComponent("elsewhere", isDirectory: true)
        let link = root.appendingPathComponent("link", isDirectory: true)
        try FileManager.default.createDirectory(at: working, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: working)
        defer { try? FileManager.default.removeItem(at: root) }
        // Not yet existing, reached through the link: inside.
        #expect(Generator.isWithin(link.appendingPathComponent("Generated"), working: working))
        // The link itself names the working directory.
        #expect(Generator.isWithin(link, working: working))
        // The working directory named through the link, the output named directly: inside.
        #expect(Generator.isWithin(working.appendingPathComponent("probe"), working: link))
        // A sibling whose name starts with the working directory's is not inside it.
        #expect(!Generator.isWithin(root.appendingPathComponent("repo-other"), working: working))
        #expect(!Generator.isWithin(outside.appendingPathComponent("Generated"), working: working))
    }

    #if canImport(CoreText)
    @Test("an installed family is read as its files: Courier New in four faces, TrueType")
    func installedCourierNew() throws {
        let faces = try InstalledFonts.faces(family: "Courier New")
        #expect(Set(faces.map { "\($0.weight) \($0.italic)" }) == ["400 false", "700 false", "400 true", "700 true"])
        for face in faces {
            #expect(face.family == "Courier New")
            #expect(face.format == .truetype)
            // a TrueType file opens with the sfnt version 0x00010000
            #expect(Array(face.data.prefix(4)) == [0, 1, 0, 0])
        }
    }

    @Test("a CoreText weight trait as a CSS weight: the nearest of Apple's nine named weights",
          arguments: [(-0.8, 100), (-0.6, 200), (-0.4, 300), (0.0, 400), (0.23, 500), (0.3, 600), (0.4, 700), (0.56, 800),
                      (0.62, 900), (-1.0, 100), (1.0, 900), (-0.23, 300), (0.1, 400)])
    func traitWeight(trait: Double, css: Int) {
        #expect(InstalledFonts.cssWeight(trait: trait) == css)
    }

    @Test("an OS/2 weight class outside 100–1000 (the old 1–9 scale, or 0) is not a CSS weight")
    func weightClass() {
        #expect(InstalledFonts.cssWeight(weightClass: 300) == 300)
        #expect(InstalledFonts.cssWeight(weightClass: 1000) == 1000)
        #expect(InstalledFonts.cssWeight(weightClass: 1) == nil)
        #expect(InstalledFonts.cssWeight(weightClass: 99) == nil)
        #expect(InstalledFonts.cssWeight(weightClass: 0) == nil)
    }

    @Test("a family that is not installed has no faces")
    func notInstalled() throws {
        #expect(try InstalledFonts.faces(family: "No Such Face 6c1f").isEmpty)
    }

    @Test("an embedded run outside the working directory writes the bundle and names what it found and what it did not")
    func embeddedRun() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("nnw-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try Generator.run(arguments: ["emit", "--theme", "ft", "--format", "netnewswire", "--embed-installed-fonts",
                                                    directory.path])
        #expect(written.count == 4)
        let css = try String(contentsOf: directory.appendingPathComponent("themes/ft.netnewswire/Pink Sheet.nnwtheme/stylesheet.css"),
                             encoding: .utf8)
        let expected = try InstalledFonts.embedding(for: .ft)
        let found = Set(expected.fonts.map(\.family))
        let missing = expected.missing
        #expect(css.contains("not for distribution"))
        for family in found { #expect(css.contains("font-family: \"\(family)\";")) }
        if !missing.isEmpty { #expect(css.contains("Not installed there: \(missing.joined(separator: ", ")).")) }
    }
    #endif
}
