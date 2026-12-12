import Testing
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
@testable import DesignTokens

@Suite("Skins gallery: the page, its script and its own stylesheet")
struct GalleryEmitterTests {
    private static let page = "gallery/index.html"

    private func file(_ path: String, in files: [GeneratedFile]) throws -> String {
        try #require(files.first { $0.path == path }, "\(path) was not emitted").contents
    }

    /// Every value of `attribute="..."` in `html`, in order.
    private func values(of attribute: String, in html: String) -> [String] {
        var found: [String] = []
        var rest = Substring(html)
        let opening = " \(attribute)=\""
        while let start = rest.firstRange(of: opening, in: rest.startIndex..<rest.endIndex) {
            let tail = rest[start.upperBound...]
            guard let end = tail.firstIndex(of: "\"") else { break }
            found.append(String(tail[..<end]))
            rest = tail[end...]
        }
        return found
    }

    // MARK: The file set

    private static let galleryPaths: [String] = ["gallery/index.html", "gallery/gallery.css", "gallery/gallery.js", "gallery/refraction-demo.html", "gallery/states/components.css"]
        + Theme.all.filter { $0.surfaces != nil }.map { "gallery/states/\($0.id).css" }

    @Test("the gallery is the page, its stylesheet, its script and one forced-state file per skin")
    func fileSet() throws {
        let files = try GalleryEmitter.emit()
        #expect(files.map(\.path) == Self.galleryPaths)
    }

    @Test("the page says where its typefaces come from: what the browser can use (Chrome the installed fonts, Safari only the system's), original face first, none bundled")
    func fontNote() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        #expect(html.contains("data-font-note"))
        #expect(html.contains("Typefaces are the ones your browser can use"), "the note says whose fonts these are")
        #expect(html.contains("Chrome uses the fonts installed on your device, Safari only the ones that come with the system"), "and that browsers differ, which is why an installed face can show in one and not the other")
        #expect(html.contains("names its own face first"), "and that each theme names its original face first")
        #expect(html.contains("The gallery itself bundles no font; a site that hosts it may serve some"), "and that nothing is shipped with it, while a host may add some")
        #expect(!html.contains("@font-face"), "which is true: the page declares no font file")
    }

    @Test("--format gallery keeps only the gallery files, and the default set includes them")
    func generatorIntegration() throws {
        let only = try Generator.files(formats: [.gallery]).map(\.path)
        #expect(only == Self.galleryPaths)
        let everything = try Generator.files().map(\.path)
        #expect(Set(only).isSubset(of: Set(everything)))
        #expect(GeneratedFormat(rawValue: "gallery") == .gallery)
        let single = try Generator.files(for: [Theme.swiss], includeDefaults: false).map(\.path)
        #expect(!single.contains { $0.hasPrefix("gallery/") }, "one theme's files do not carry the whole-set viewer")
    }

    @Test("two emits are byte-identical: nothing in the page depends on the date or on chance")
    func deterministic() throws {
        #expect(try GalleryEmitter.emit() == GalleryEmitter.emit())
    }

    // MARK: Links

    @Test("every relative href and src in the page names a file the generator writes")
    func linksResolve() throws {
        let written = Set(try Generator.files().map(\.path))
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let targets = values(of: "href", in: html) + values(of: "src", in: html)
        #expect(!targets.isEmpty)
        for target in targets where !target.hasPrefix("#") {
            #expect(!target.hasPrefix("http") && !target.hasPrefix("/"), "\(target) must be relative so the page works from file:// and any path")
            let resolved = target.hasPrefix("../") ? String(target.dropFirst(3)) : "gallery/" + target
            #expect(written.contains(resolved), "\(target) is not a generated file (looked for \(resolved))")
        }
    }

    @Test("every theme's stylesheet and components.css are linked, once each")
    func linksEveryTheme() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let hrefs = values(of: "href", in: html)
        for theme in Theme.all {
            #expect(hrefs.filter { $0 == "../themes/\(theme.id).css" }.count == 1, "\(theme.id)")
        }
        #expect(hrefs.filter { $0 == "../components.css" }.count == 1)
        #expect(hrefs.filter { $0 == "gallery.css" }.count == 1)
        // the page loads one script; the other sources are the skins' own icons, read from the generated files
        #expect(values(of: "src", in: html).filter { !$0.hasPrefix("../themes/") } == ["gallery.js"])
    }

    // MARK: The switcher

    @Test("the switcher has one entry per theme: the skins first, then the rest in registry order")
    func switcherOrder() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let listed = values(of: "data-theme", in: html)
        let skins = Theme.all.filter { $0.surfaces != nil }.map(\.id)
        let others = Theme.all.filter { $0.surfaces == nil }.map(\.id)
        #expect(!skins.isEmpty)
        #expect(listed == skins + others)
    }

    @Test("the stage starts on the first theme in the switcher and carries data-theme-name; only a matrix desktop sample carries it besides")
    func stage() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let scoped = values(of: "data-theme-name", in: html)
        let first = try #require((Theme.all.filter { $0.surfaces != nil } + Theme.all.filter { $0.surfaces == nil }).first)
        // the stage first, then one desktop sample per skin's matrix (the desktop recipe paints the themed element itself)
        let desktopSamples = Theme.all.filter { $0.surfaces?.recipes[.desktop] != nil }.map(\.id)
        #expect(scoped == [first.id] + desktopSamples)
    }

    @Test("a theme name is escaped where the page writes it")
    func nameEscaped() throws {
        var hostile = Theme.swiss
        hostile.name = "<script>alert(1)</script> & \"q\""
        let html = try file(Self.page, in: try GalleryEmitter.emit(themes: [hostile]))
        #expect(!html.contains("<script>alert"), "the name must not become markup")
        #expect(html.contains("&lt;script&gt;alert(1)&lt;/script&gt; &amp; &quot;q&quot;"))
    }

    @Test("a theme whose id is not a slug is refused, as every other emitter refuses it")
    func badIDRefused() {
        var bad = Theme.swiss
        bad.id = "Not A Slug"
        #expect(throws: ThemeEmitError.self) { _ = try GalleryEmitter.emit(themes: [bad]) }
    }

    // MARK: The scene

    @Test("every dt- class the shared scene uses is one components.css writes")
    func sceneClassesExist() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let components = ComponentsCSSEmitter.emit()
        let used = classes(in: GalleryScenes.sharedScene)
        #expect(used.count >= 10, "the components scene should exercise the components; found \(used.count)")
        for name in used.sorted() {
            #expect(components.contains(".\(name)"), "\(name) is not written by components.css")
        }
        #expect(html.contains(GalleryScenes.sharedScene), "the page carries the shared scene as given")
    }

    // MARK: Skin scenes

    private func classes(in markup: String) -> Set<String> {
        var used = Set<String>()
        for value in values(of: "class", in: markup) {
            for token in value.split(whereSeparator: { $0 == " " }) where token.hasPrefix("dt-") { used.insert(String(token)) }
        }
        return used
    }

    @Test("a skin scene exists for each theme with surfaces and for no other, once each")
    func skinScenePerSkin() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let scenes = values(of: "data-skin-scene", in: html)
        let skins = Theme.all.filter { $0.surfaces != nil }.map(\.id)
        #expect(!skins.isEmpty)
        #expect(scenes == skins)
        for theme in Theme.all where theme.surfaces == nil {
            #expect(try GalleryScenes.skinScene(for: theme) == nil, "\(theme.id) has no surfaces, so no skin scene")
        }
    }

    @Test("every dt- class in a skin's scene is written by that skin's stylesheet or components.css, so a class the emitter stops writing fails here")
    func skinSceneClassesWritten() throws {
        for theme in Theme.all where theme.surfaces != nil {
            let scene = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
            // the held-state classes are written by the gallery-only forced files, which are linked beside the theme
            let css = try ThemeCSSEmitter.emit(theme) + ComponentsCSSEmitter.emit() + ThemeCSSEmitter.emitForcingStates(theme) + ComponentsCSSEmitter.emitForcingStates()
            let used = classes(in: scene)
            #expect(!used.isEmpty, "\(theme.id)")
            for name in used.sorted() {
                #expect(css.contains(".\(name)"), "\(theme.id): \(name) is written by neither \(theme.id).css nor components.css")
            }
        }
    }

    @Test("a skin scene shows exactly the parts the theme defines, and says so where it has none")
    func skinScenePartsFollowTheModel() throws {
        for theme in Theme.all where theme.surfaces != nil {
            let scene = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
            let used = classes(in: scene)
            let hasBar = theme.windowControls?.titleBar != nil && theme.surfaces?.recipes[.titleBar] != nil
            #expect(used.contains("dt-titlebar") == hasBar, "\(theme.id) title bar")
            #expect(used.contains("dt-scrollbar") == (theme.scrollBar != nil), "\(theme.id) scroll bars")
            let css = try ThemeCSSEmitter.emit(theme)
            // menus follow what the stylesheet draws: a theme can have a menu bar and no menu column (System 7) or the reverse (OPENSTEP)
            #expect(used.contains("dt-menubar") == (theme.menus != nil && css.contains(".dt-menubar")), "\(theme.id) menu bar")
            #expect(used.contains("dt-menu") == (theme.menus != nil && (css.contains(".dt-menu {") || css.contains(".dt-menu,"))), "\(theme.id) menu")
            #expect(used.contains("dt-dock__tile") == (theme.dock != nil && theme.surfaces?.recipes[.dockTile]?[.rest] != nil), "\(theme.id) dock")
        }
    }

    @Test("a title bar carries one box per control the theme places, and an inactive window is the same bar marked aria-disabled")
    func titleBarControls() throws {
        for theme in Theme.all {
            guard let controls = theme.windowControls, controls.titleBar != nil, theme.surfaces?.recipes[.titleBar] != nil else { continue }
            let full = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
            // the windows, not the matrix after them (which holds one bar per state)
            let scene = full.firstRange(of: "<table class=\"matrix\"", in: full.startIndex..<full.endIndex).map { String(full[..<$0.lowerBound]) } ?? full
            let css = try ThemeCSSEmitter.emit(theme)
            for control in controls.leading + controls.trailing {
                // a control appears when the stylesheet styles it, and only then
                #expect(scene.contains("dt-titlebar__box--\(control.rawValue)") == css.contains(".dt-titlebar__box--\(control.rawValue)"), "\(theme.id) \(control.rawValue)")
            }
            #expect(scene.components(separatedBy: "class=\"dt-titlebar\">").count - 1 == 1, "\(theme.id): the active bar")
            #expect(scene.components(separatedBy: "class=\"dt-titlebar\" aria-disabled=\"true\"").count - 1 == 1, "\(theme.id): the inactive bar")
        }
    }

    @Test("a menu shows a selected row, a disabled row and a separator, so every state the recipes draw is on screen")
    func menuStates() throws {
        for theme in Theme.all where theme.menus != nil && theme.surfaces != nil {
            let scene = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
            guard classes(in: scene).contains("dt-menu") else { continue }
            #expect(scene.contains("class=\"dt-menu__item\" aria-selected=\"true\""), "\(theme.id)")
            #expect(scene.contains("class=\"dt-menu__item\" aria-disabled=\"true\""), "\(theme.id)")
            #expect(scene.contains("dt-menu__separator") == (try ThemeCSSEmitter.emit(theme)).contains(".dt-menu__separator"), "\(theme.id)")
        }
    }

    @Test("the script shows the scene of the selected theme and hides the others")
    func scriptTogglesScenes() throws {
        let script = try file("gallery/gallery.js", in: try GalleryEmitter.emit())
        #expect(script.contains("data-skin-scene"))
        #expect(script.contains("hidden"))
    }

    @Test("the page and its script load nothing from the network and the script is plain ES2020 with no modules")
    func selfContained() throws {
        let files = try GalleryEmitter.emit()
        for path in ["gallery/index.html", "gallery/gallery.css", "gallery/gallery.js"] {
            let text = try file(path, in: files)
            #expect(!text.contains("http://") && !text.contains("https://"), "\(path) must not reference the network")
        }
        let script = try file("gallery/gallery.js", in: files)
        #expect(!script.contains("import ") && !script.contains("export "), "no modules: the page must open from file://")
        #expect(!(try file(Self.page, in: files)).contains("type=\"module\""))
    }

    @Test("the page's own stylesheet never names a theme: the chrome is neutral and the stage is the only themed part")
    func chromeIsNeutral() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        #expect(!css.contains("data-theme-name"))
        for theme in Theme.all { #expect(!css.contains("[data-theme-name=\"\(theme.id)\"]")) }
    }

    @Test("the table and the cards below it are separated by the theme's own card gap, not by a fixed length")
    func tableAndCardsSpaced() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        #expect(css.contains(".stage .dt-table + .dt-cards"))
        #expect(css.contains("margin-block-start: var(--card-gap"))
        for theme in Theme.all {
            let themed = try ThemeCSSEmitter.emit(theme)
            #expect(themed.contains("--card-gap:"), "\(theme.id) defines --card-gap, which the gallery spacing reads")
        }
    }

    @Test("a scene caption sits on the page's own neutral colours, so it reads over any skin's desktop")
    func captionLegible() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        let rule = try #require(css.split(whereSeparator: \.isNewline).first { $0.contains(".skin-scene__caption") }, "a caption rule")
        #expect(rule.contains("background: Canvas") && rule.contains("color: CanvasText"))
    }

    @Test("the chosen theme is kept in the URL hash: the script reads and writes location.hash")
    func hashState() throws {
        let script = try file("gallery/gallery.js", in: try GalleryEmitter.emit())
        #expect(script.contains("location.hash"))
        #expect(script.contains("data-theme-name"))
    }

    // MARK: The role x state matrix

    private func matrixHTML(_ theme: Theme) throws -> String {
        let scene = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
        let start = try #require(scene.firstRange(of: "<table class=\"matrix\"", in: scene.startIndex..<scene.endIndex), "\(theme.id) has a matrix")
        return String(scene[start.lowerBound...])
    }

    @Test("every (role, state) a skin's recipes define is one live cell, exactly once, and no cell exists for a pair it does not define")
    func matrixCoverage() throws {
        for theme in Theme.all {
            guard let recipes = theme.surfaces?.recipes else { continue }
            let html = try matrixHTML(theme)
            let defined = Set(recipes.flatMap { role, states in states.keys.map { "\(role.rawValue)/\($0.rawValue)" } })
            let cells = values(of: "data-cell", in: html)
            #expect(cells.count == defined.count, "\(theme.id): \(cells.count) cells for \(defined.count) recipes")
            #expect(Set(cells) == defined, "\(theme.id)")
            #expect(Set(cells).count == cells.count, "\(theme.id): a pair appears more than once")
        }
    }

    @Test("a state the theme does not define for a role is shown as a visible gap, never a live cell")
    func matrixGaps() throws {
        for theme in Theme.all {
            guard let recipes = theme.surfaces?.recipes else { continue }
            let html = try matrixHTML(theme)
            let roles = recipes.filter { !$0.value.isEmpty }.keys
            let states = Set(recipes.values.flatMap(\.keys))
            let gaps = Set(values(of: "data-gap", in: html))
            var expected = Set<String>()
            for role in roles { for state in states where recipes[role]?[state] == nil { expected.insert("\(role.rawValue)/\(state.rawValue)") } }
            #expect(gaps == expected, "\(theme.id)")
            #expect(gaps.isDisjoint(with: Set(values(of: "data-cell", in: html))), "\(theme.id)")
        }
    }

    @Test("a cell says whether the emitter writes CSS for its state; only rest, hover, pressed, focus, disabled and invalid are written")
    func matrixWrittenFlag() throws {
        let written: Set<String> = ["rest", "hover", "active", "focus", "disabled", "invalid"]
        for theme in Theme.all {
            guard let recipes = theme.surfaces?.recipes else { continue }
            let html = try matrixHTML(theme)
            for (role, states) in recipes {
                for state in states.keys {
                    let cell = "data-cell=\"\(role.rawValue)/\(state.rawValue)\""
                    let marker = written.contains(state.rawValue) ? "data-written=\"true\"" : "data-written=\"false\""
                    let line = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains(cell) }, "\(theme.id) \(cell)")
                    #expect(line.contains(marker), "\(theme.id) \(role.rawValue)/\(state.rawValue)")
                }
            }
        }
    }

    @Test("held states use the forced classes, and a disabled or invalid cell carries the attribute the stylesheet really tests")
    func matrixStatesHeld() throws {
        let platinum = try matrixHTML(Theme.platinum)
        let rows = platinum.split(whereSeparator: \.isNewline)
        func cell(_ id: String) throws -> String { String(try #require(rows.first { $0.contains("data-cell=\"\(id)\"") }, "\(id)")) }
        // Platinum defines no button hover recipe (the model has a gap there, which the gaps test covers); a skin that does shows it held
        #expect(try cell("menuItem/hover").contains("aria-selected=\"true\""))
        #expect(try cell("button/active").contains("dt-force-active"))
        #expect(try cell("button/focus").contains("dt-force-focus"))
        #expect(try cell("button/disabled").contains("dt-force-disabled") && cell("button/disabled").contains("aria-disabled=\"true\""))
        #expect(try !cell("button/rest").contains("dt-force-"))
    }

    // MARK: Backdrops

    @Test("the backdrop control offers the skin's own desktop, nine flat greys, a gradient, a generated pattern, a colour field and a detailed scene, in that order")
    func backdropOptions() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        let ids = values(of: "data-backdrop", in: html)
        #expect(ids == ["own"] + (0..<9).map { "grey\($0)" } + ["gradient", "pattern", "colour", "detail"])
        let line = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-backdrop=\"own\"") })
        #expect(line.contains("aria-pressed=\"true\""), "the skin's own desktop is the default")
    }

    @Test("every backdrop but the skin's own has one rule on the stage, and nothing else in the stylesheet names a backdrop")
    func backdropRules() throws {
        let files = try GalleryEmitter.emit()
        let css = try file("gallery/gallery.css", in: files)
        let ids = (0..<9).map { "grey\($0)" } + ["gradient", "pattern", "colour", "detail"]
        for id in ids {
            #expect(css.components(separatedBy: ".stage[data-backdrop=\"\(id)\"]").count - 1 == 1, "\(id) has exactly one rule")
        }
        #expect(!css.contains(".stage[data-backdrop=\"own\"]"), "the skin's own desktop is the theme's, so the page adds no rule for it")
        #expect(css.components(separatedBy: "[data-backdrop=").count - 1 == ids.count)
    }

    @Test("the nine greys run from black to white in equal steps, so a fit against them has an even ramp")
    func greyRamp() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        var hexes: [Int] = []
        for index in 0..<9 {
            let line = try #require(css.split(whereSeparator: \.isNewline).first { $0.contains(".stage[data-backdrop=\"grey\(index)\"]") }, "grey\(index)")
            let hash = try #require(line.firstIndex(of: "#"), "grey\(index) has a colour")
            hexes.append(try #require(Int(line[line.index(after: hash)...].prefix(6), radix: 16), "grey\(index) is a hex colour"))
        }
        #expect(hexes.first == 0x000000 && hexes.last == 0xFFFFFF)
        let steps = zip(hexes.dropFirst(), hexes).map { $0 - $1 }
        let largest = try #require(steps.max(), "eight steps")
        let smallest = try #require(steps.min(), "eight steps")
        #expect(steps.count == 8)
        #expect(largest - smallest <= 0x010101, "steps \(steps): equal but for the last, which is one grey level short because 255 does not divide by 8")
        #expect(hexes == hexes.sorted())
    }

    @Test("a backdrop is a gradient or a CSS pattern the page draws: nothing is fetched and no image is bundled")
    func backdropsAreGenerated() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        #expect(!css.contains("url("), "no image and no network")
        for id in ["gradient", "pattern"] {
            let line = try #require(css.split(whereSeparator: \.isNewline).first { $0.contains("[data-backdrop=\"\(id)\"]") })
            #expect(line.contains("-gradient("), "\(id)")
        }
    }

    @Test("the script reads and writes the backdrop in the URL hash and sets it on the stage")
    func backdropScript() throws {
        let script = try file("gallery/gallery.js", in: try GalleryEmitter.emit())
        #expect(script.contains("backdrop="))
        #expect(script.contains("data-backdrop"))
    }

    // MARK: Scale

    @Test("the scale control offers 1x, 1.5x, 2x and 3x, defaults to 1x, and labels 1.5x as the view that shows why scales are whole")
    func scaleOptions() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        #expect(values(of: "data-scale", in: html) == ["1", "1.5", "2", "3"])
        let one = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-scale=\"1\"") })
        #expect(one.contains("aria-pressed=\"true\""))
        let fractional = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-scale=\"1.5\"") })
        #expect(fractional.contains("title=") && fractional.contains("whole"), "1.5x says what it is for")
        #expect(html.contains("data-scale-note"), "a readout says how many device pixels a skin pixel covers")
    }

    @Test("each scale above 1x is one zoom rule on the stage, and 1x adds none")
    func scaleRules() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        for scale in ["1.5", "2", "3"] {
            let rules = css.split(whereSeparator: \.isNewline).filter { $0.contains(".stage[data-scale=\"\(scale)\"]") }
            #expect(rules.count == 1, "\(scale)")
            #expect(rules.first?.contains("zoom: \(scale)") == true, "\(scale)")
        }
        #expect(!css.contains(".stage[data-scale=\"1\"]"))
    }

    @Test("the script sets the scale, keeps it in the hash, reads the device pixel ratio for the readout, and says so where zoom is missing")
    func scaleScript() throws {
        let script = try file("gallery/gallery.js", in: try GalleryEmitter.emit())
        #expect(script.contains("scale="))
        #expect(script.contains("data-scale"))
        #expect(script.contains("devicePixelRatio"))
        #expect(script.contains("zoom"))
    }

    // MARK: Appearance

    @Test("the appearance control offers system, light and dark, defaults to system, and each theme says which appearances it has")
    func appearanceOptions() throws {
        let html = try file(Self.page, in: try GalleryEmitter.emit())
        #expect(values(of: "data-appearance", in: html) == ["system", "light", "dark"])
        let system = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-appearance=\"system\"") })
        #expect(system.contains("aria-pressed=\"true\""))
        for theme in Theme.all {
            let line = try #require(html.split(whereSeparator: \.isNewline).first { $0.contains("data-theme=\"\(theme.id)\"") }, "\(theme.id)")
            #expect(line.contains("data-appearances=\"\(theme.appearances.rawValue)\""), "\(theme.id) declares \(theme.appearances.rawValue)")
        }
    }

    @Test("the contract the appearance control relies on: a theme with both appearances can be pinned to light or dark by data-theme on its own element")
    func pinningContract() throws {
        for theme in Theme.all where theme.appearances == .both {
            let css = try ThemeCSSEmitter.emit(theme)
            let scope = "[data-theme-name=\"\(theme.id)\"]"
            #expect(css.contains("\(scope)[data-theme=\"dark\"]"), "\(theme.id): data-theme=dark on the element pins dark")
            #expect(css.contains("\(scope):not([data-theme=\"light\"])"), "\(theme.id): data-theme=light keeps the media query from applying dark")
        }
        #expect(Theme.all.contains { $0.appearances == .both }, "at least one theme has both, or this checks nothing")
    }

    @Test("the script pins the stage with data-theme, clears it for system, keeps it in the hash, and tells the viewer when a theme has only one appearance")
    func appearanceScript() throws {
        let script = try file("gallery/gallery.js", in: try GalleryEmitter.emit())
        #expect(script.contains("appearance="))
        #expect(script.contains("setAttribute('data-theme'"))
        #expect(script.contains("removeAttribute('data-theme')"))
        #expect(script.contains("data-appearances"))
    }

    @Test("the stage has no transitions or animations, so a picture taken at load is not a half-finished colour change")
    func noMotionOnTheStage() throws {
        let css = try file("gallery/gallery.css", in: try GalleryEmitter.emit())
        let rule = try #require(css.split(whereSeparator: \.isNewline).first { $0.contains(".stage, .stage *") }, "a rule for the stage and everything in it")
        #expect(rule.contains("transition: none !important") && rule.contains("animation: none !important"))
    }
}
