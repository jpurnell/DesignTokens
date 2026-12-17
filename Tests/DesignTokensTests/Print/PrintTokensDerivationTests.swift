import Foundation
import Testing
import DesignTokens

@Suite("Print: derivation from a theme, determinism and the override table")
struct PrintTokensDerivationTests {
    @Test("derivation is deterministic: same theme and overrides give equal values and identical bytes")
    func determinism() throws {
        for theme in Theme.all {
            let a = try PrintTokens.make(for: theme)
            let b = try PrintTokens.make(for: theme)
            #expect(a == b, "\(theme.id)")
            #expect(try PrintTokensEmitter.json(a) == PrintTokensEmitter.json(b), "\(theme.id)")
            #expect(PrintTokensEmitter.css(a) == PrintTokensEmitter.css(b))
            #expect(a.themeID == theme.id)
        }
    }

    @Test("every shipped theme derives, and different themes give different inks (the derivation reads the theme)")
    func everyTheme() throws {
        var texts = Set<String>()
        for theme in Theme.all { texts.insert(try PrintTokens.make(for: theme).inks.emphasis.hex) }
        #expect(texts.count > 3, "\(texts)")
    }

    @Test("paper is white, and every derived ink is darker than the paper")
    func paper() throws {
        for theme in Theme.all {
            let inks = try PrintTokens.make(for: theme).inks
            #expect(inks.paper.hex == "#FFFFFF")
            for ink in [inks.text, inks.secondaryText, inks.rule, inks.emphasis] {
                #expect(PrintReference.luminance(ink.hex) < 1, "\(theme.id)")
                #expect(ink.alpha == 1)
            }
        }
    }

    @Test("the type scale is in points, never below the 8 pt floor, and grows with the paper class")
    func typeScale() throws {
        for theme in Theme.all {
            let scale = try PrintTokens.make(for: theme).type
            for style in TypeStyle.allCases {
                for name in PaperClassName.allCases {
                    let s = scale.style(style, for: name)
                    #expect(s.size >= PrintTypeScale.minimumSize, "\(theme.id) \(style.name) \(name): \(s.size)")
                    #expect(s.leading >= s.size, "\(theme.id) \(style.name): leading \(s.leading) under size \(s.size)")
                    #expect((s.leading * 2).rounded() == s.leading * 2)
                }
            }
            #expect(PrintTypeScale.minimumSize == 8)
            #expect(near(scale.body.compact.size, 10, 1e-12) && near(scale.body.standard.size, 10.5, 1e-12) && near(scale.body.large.size, 12, 1e-12))
            #expect(scale.label.standard.size == 8 && scale.caption.compact.size == 8)
            #expect(scale.display.standard.size > scale.title.standard.size)
            #expect(scale.title.standard.size > scale.heading.standard.size)
            #expect(scale.heading.standard.size > scale.body.standard.size)
        }
    }

    @Test("the type's face, weight and capitals come from the theme; the size does not")
    func typeFromTheme() throws {
        let ft = try PrintTokens.make(for: #require(Theme.named("ft")))
        let swiss = try PrintTokens.make(for: .swiss)
        #expect(ft.type.body.standard.family == Theme.ft.structure.type.body.family)
        #expect(swiss.type.body.standard.family == Theme.swiss.structure.type.body.family)
        #expect(swiss.type.label.standard.uppercase == Theme.swiss.structure.type.label.uppercase)
        #expect(ft.type.body.standard.size == swiss.type.body.standard.size)
    }

    @Test("rule weights: hairline 0.5 pt, 1 pt on compact and large; section and page keep the screen's 3 and 8")
    func rules() throws {
        let rules = try PrintTokens.make(for: .swiss).rules
        #expect(near(rules.hairline.compact, 1, 1e-12) && near(rules.hairline.standard, 0.5, 1e-12) && near(rules.hairline.large, 1, 1e-12))
        #expect(rules.section == 3 && rules.page == 8)
        #expect(near(PrintRules.minimumDrawn, 0.5, 1e-12))
        for theme in Theme.all {
            let r = try PrintTokens.make(for: theme).rules
            for name in PaperClassName.allCases { #expect(r.hairline[name] >= PrintRules.minimumDrawn) }
            #expect(r.section > r.hairline.standard && r.page > r.section, "\(theme.id)")
        }
    }

    @Test("grids: 6 columns on compact and 12 elsewhere, 16 pt gutter, margins 36, 54 and 72 pt")
    func grids() throws {
        let grids = try PrintTokens.make(for: .swiss).grids
        #expect(grids.compact.columns == 6 && grids.standard.columns == 12 && grids.large.columns == 12)
        for name in PaperClassName.allCases { #expect(near(grids[name].gutter, Double(Grid.gutter), 1e-12)) }
        #expect(grids.compact.margins.top == 36 && grids.standard.margins.top == 54 && grids.large.margins.top == 72)
        #expect(grids.standard.margins.leading == 54 && grids.standard.margins.trailing == 54 && grids.standard.margins.bottom == 54)
    }

    @Test("the three paper classes are data, with the short-edge ranges that classify a sheet")
    func paperClassData() throws {
        let classes = try PrintTokens.make(for: .swiss).paperClasses
        #expect(classes.map(\.name) == [.compact, .standard, .large])
        #expect(classes[0].minimumShortEdge == 0 && classes[0].maximumShortEdge == 504)
        #expect(classes[1].minimumShortEdge == 504 && classes[1].maximumShortEdge == 720)
        #expect(classes[2].minimumShortEdge == 720 && classes[2].maximumShortEdge == nil)
    }

    // MARK: Overrides

    @Test("no overrides is the derivation itself")
    func noOverrides() throws {
        #expect(try PrintTokens.make(for: .swiss, overrides: .none) == PrintTokens.make(for: .swiss))
        #expect(PrintOverrides.none == PrintOverrides())
    }

    @Test("an override beats the derived value, and what depends on it follows")
    func overridePrecedence() throws {
        var overrides = PrintOverrides()
        overrides.inks.text = ColorValue(RGB(rgb: 0x101820))
        overrides.inks.emphasis = ColorValue(RGB(rgb: 0x00356B))
        overrides.type.sizes["body"] = PerClass(compact: 9.5, standard: 11, large: 13)
        overrides.rules.hairline = PerClass(compact: 0.75, standard: 0.75, large: 0.75)
        overrides.rules.section = 2.5
        overrides.grids["standard"] = PrintGridOverride(columns: 8, gutter: 12, margin: 60)
        overrides.images.targetDPI = 600
        overrides.images.minimumDPI = 200
        overrides.images.aspects = ["cinema": 2.39]

        let derived = try PrintTokens.make(for: .swiss)
        let tokens = try PrintTokens.make(for: .swiss, overrides: overrides)
        #expect(tokens.inks.text.hex == "#101820")
        #expect(tokens.inks.emphasis.hex == "#00356B")
        #expect(tokens.inks.secondaryText == derived.inks.secondaryText, "an ink with no override is still derived")
        #expect(near(tokens.type.body.standard.size, 11, 1e-12) && near(tokens.type.body.compact.size, 9.5, 1e-12) && near(tokens.type.body.large.size, 13, 1e-12))
        #expect(tokens.type.caption == derived.type.caption)
        #expect(near(tokens.rules.hairline.standard, 0.75, 1e-12) && near(tokens.rules.section, 2.5, 1e-12) && near(tokens.rules.page, derived.rules.page, 1e-12))
        #expect(tokens.grids.standard.columns == 8 && tokens.grids.standard.gutter == 12)
        #expect(tokens.grids.standard.margins.leading == 60 && tokens.grids.standard.margins.bottom == 60)
        #expect(tokens.grids.standard.baseline == tokens.type.body.standard.leading, "baseline follows the overridden body")
        #expect(tokens.grids.large.margins == derived.grids.large.margins && tokens.grids.large.columns == derived.grids.large.columns)
        #expect(tokens.images.targetDPI == 600 && tokens.images.minimumDPI == 200)
        let cinema = try #require(tokens.images.aspects["cinema"])
        let photo = try #require(tokens.images.aspects["photo"])
        #expect(near(cinema, 2.39, 1e-12) && near(photo, 1.5, 1e-12), "added, not replaced")
    }

    @Test("an override that fails a pair is refused, naming the pair and the measured ratio")
    func overrideFailsPair() throws {
        var overrides = PrintOverrides()
        overrides.inks.text = ColorValue(RGB(rgb: 0x999999))
        do {
            _ = try PrintTokens.make(for: .swiss, overrides: overrides)
            Issue.record("a 2.8:1 body text was accepted")
        } catch let error as PrintTokenError {
            guard case .contrast(let findings) = error else { Issue.record("wrong case \(error)"); return }
            #expect(findings.contains { $0.name == "text on paper" && $0.measured < 7 })
            #expect(findings.allSatisfy { !$0.name.isEmpty })
        }
    }

    @Test("an override that is structurally wrong is refused with every reason")
    func overrideInvalid() {
        func reasons(_ change: (inout PrintOverrides) -> Void) -> [String] {
            var overrides = PrintOverrides()
            change(&overrides)
            do { _ = try PrintTokens.make(for: .swiss, overrides: overrides); return [] } catch let error as PrintTokenError {
                if case .invalid(let reasons) = error { return reasons }
                return ["contrast"]
            } catch { return ["other"] }
        }
        #expect(!reasons { $0.type.sizes["caption"] = PerClass(compact: 7.9, standard: 8, large: 9) }.isEmpty, "under the 8 pt floor")
        #expect(!reasons { $0.rules.hairline = PerClass(compact: 0.4, standard: 0.5, large: 1) }.isEmpty, "under the 0.5 pt minimum")
        #expect(!reasons { $0.images.minimumDPI = 400 }.isEmpty, "minimum above the 300 target")
        #expect(!reasons { $0.images.maxCropFraction = 1 }.isEmpty)
        #expect(!reasons { $0.images.maxCropFraction = -0.1 }.isEmpty)
        #expect(!reasons { $0.images.aspects = ["bad": 0] }.isEmpty)
        #expect(!reasons { $0.images.aspects = ["bad": .nan] }.isEmpty)
        #expect(!reasons { $0.grids["standard"] = PrintGridOverride(columns: 0) }.isEmpty)
        #expect(!reasons { $0.grids["standard"] = PrintGridOverride(margin: 400) }.isEmpty, "margins leave no content")
        #expect(!reasons { $0.grids["bogus"] = PrintGridOverride(columns: 3) }.isEmpty, "unknown class name")
        #expect(!reasons { $0.type.sizes["bogus"] = PerClass(compact: 9, standard: 9, large: 9) }.isEmpty, "unknown role")
        #expect(!reasons { $0.images.jpegQuality = 1.5 }.isEmpty)
        #expect(reasons { $0.type.sizes["caption"] = PerClass(compact: 8, standard: 8, large: 9) }.isEmpty, "exactly the floor is allowed")
    }

    // MARK: The existing wire format does not change

    @Test("deriving print tokens neither changes a Theme nor adds a key to its wire format")
    func themeUntouched() throws {
        for theme in Theme.all {
            let before = try ThemeCodec.encode(theme)
            _ = try PrintTokens.make(for: theme)
            let after = try ThemeCodec.encode(theme)
            #expect(before == after, "\(theme.id)")
            let object = try #require(JSONSerialization.jsonObject(with: before) as? [String: Any])
            #expect(!object.keys.contains { $0.lowercased().contains("print") }, "\(theme.id): \(object.keys.sorted())")
            let structure = try #require(object["structure"] as? [String: Any])
            #expect(!structure.keys.contains { $0.lowercased().contains("print") })
        }
    }

    @Test("PrintTokens round-trips through Codable")
    func codable() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let data = try JSONEncoder().encode(tokens)
        #expect(try JSONDecoder().decode(PrintTokens.self, from: data) == tokens)
        var overrides = PrintOverrides()
        overrides.inks.text = ColorValue(RGB(rgb: 0x101820))
        overrides.grids["large"] = PrintGridOverride(columns: 10)
        let overrideData = try JSONEncoder().encode(overrides)
        #expect(try JSONDecoder().decode(PrintOverrides.self, from: overrideData) == overrides)
    }
}
