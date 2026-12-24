# Changelog

## [Unreleased]

## [1.5.1] - 2026-12-24

### Fixed
- The wine themes' warning red (`warning` and `negative`, the same in all six) carries the Display P3 light value the host application drew it in, its AccentColor asset's (0.498, 0, 0.090), so an application drawing it from the theme draws what it drew before. 1.5.0 carried it as sRGB only, the asset's value clamped. Dark keeps no P3 value: the asset's dark is a plain sRGB #F54458. The six `wine-*.json` files gain the value; every other generated file changes only its version stamp. `WineThemesTests` checks it against the asset's components.
- `--embed-installed-fonts` refused an output directory inside the working directory only when both were spelled alike. It compared standardized paths without resolving symbolic links, and `standardizedFileURL` writes `/private/tmp` as `/tmp`, so a path through a link was let through: in a checkout under `/tmp` the guard's own test wrote its probe (the machine's installed fonts) into the checkout. `Generator.isWithin(_:working:)` now compares real locations, resolving each path through its links (one not yet created from its nearest existing parent), and the error carries the path as given. Tested with a real link, both ways round, and a sibling whose name starts with the working directory's.
- `DisplayP3`'s sRGB↔P3 gamma conversion failed to build on Linux: `pow` was ambiguous, because `FoundationEssentials` there exposes only `Decimal`'s `pow(Decimal, Int)`, not libm's `pow(Double, Double)`, and the file never imported `Glibc`. Fixed by importing `Glibc` when available, and by writing the exponent as `1.0 / 2.4` instead of `1 / 2.4` so the literal cannot itself be inferred as anything but `Double`. Verified building on Starscream (Linux x86_64, Swift 6.4.3), not just macOS.

## [1.5.0] - 2026-12-24

### Added
- **The six wine themes:** `Theme.wineRed`, `.wineChampagne`, `.wineSauterne`, `.wineRose`, `.wineMonochrome` and `.wineSystem`, ids `wine-red` … `wine-system`, names "Red Wine", "Champagne", "Sauterne", "Rosé", "Monochrome" and "System", registered after Liquid Glass (22 themes). They are a host application's six looks, brought in unchanged: every colour is the one the application declared, every wide-gamut value is its asset catalog's, and each theme's ledger is the application's 41 accepted findings for the seven wine types, exactly, with nothing added. `WineThemes` documents the mapping (attention is `warning` and `negative`, significant is `positive`, the gauge's ends are `extras["scale"]` and `extras["gaugeStart"]`, the heat map is `sequential`) and names the extras' keys. Chosen here and not the application's: `rule` (iOS's separator), `muted` (iOS's system grey) and `diverging` (Swiss's). Every emitter writes them; `Generated/themes/` gains 54 files. `WineThemesTests` checks every value against the application's, copied from its source at a pinned commit.
- **`Structure.system`: the platform's own look.** Every text role defers to a Dynamic Type style (titles `headline`, axis and series labels `caption` and `caption2`, UI text `body`, `headline` and `title`), with the iOS Large sizes as the fallback numbers; platform-automatic gridlines, flat square bars, no title rule, a legend, the value axis trailing. Its mark sizes are Swift Charts' defaults as assumed, not measured: the pixel probe belongs to the release that first draws a chart from it.
- **A theme's own series rules:** `ThemePalette.seriesOrder`, `maxSeriesPerChart` and `labelTogether`, optional and written only when set, so no existing theme file changes. In entity order, `ThemeValidator.validate(_:)` measures every pair and requires each failing one in `labelRequired` (an unlisted pair fails, a stale one warns), as it already did for an app palette; a limit under one or a labelled pair naming an unknown series is a structure failure. `ThemePalette.chartViolations(plotting:labelled:)` applies them, as `AppPalette`'s does. `Theme.composed(with:)` carries an app palette's entity order, limit and pairs onto the theme. `Contract/Golden/json-keys.txt` gains the three keys and `theme-ids.txt` the six ids (reviewed additions).
- **Display P3 colours.** `Adaptive.withDisplayP3(light:dark:)` attaches a `DisplayP3` value to a colour's standard light and dark appearances, for colours outside sRGB (a host application's wine reds). Every check still measures the sRGB value, and the method refuses a P3 value whose sRGB conversion, clamped and rounded, is not the stored value (`WideGamutError.mismatch`), or a dark P3 value on a colour with no dark value (`.darkWithoutDark`). A theme file is held to the same rule when it is decoded. `Adaptive.displayP3(in:increasedContrast:)` gives the value to draw; with Increase Contrast on it is always `nil`, because those values are authored to be measured. A colour without P3 encodes exactly as before, so no existing theme file changes.
- DesignTokensSwiftUI draws the P3 value where a colour has one, through `ChartStyle`, `Adaptive.dynamicColor`, and the AppKit and UIKit dynamic colours. Theme CSS keeps the sRGB value for now.

### Fixed
- `STABILITY.md` classifies the four public enums 1.4.0 added (`Format` and `NetNewsWireEmitError` open, `InstalledFonts` and `NetNewsWireEmitter` namespaces), and this release's `WideGamutError` (open) and `WineThemes` (a namespace). The API-stability workflow had failed on 1.4.0 and 1.4.1 for want of them.

## [1.4.1] - 2026-12-23

### Fixed
- NetNewsWire stylesheet: iframes have no border. WebKit draws a 2px inset border outside an iframe's content box, so a YouTube or Vimeo player at `width: 100%` ended 4px past the column's right edge with a light frame round it (seen on the owner's iPhone). A separate `iframe { border: 0; }` rule follows the media rule. Every committed NetNewsWire bundle changes, and their `Version` is 10401.

## [1.4.0] - 2026-12-23

### Added
- **NetNewsWire themes: `NetNewsWireEmitter`.** A `Theme` becomes a NetNewsWire article theme bundle, `<Name>.nnwtheme/` with `Info.plist`, `stylesheet.css`, `template.html` and `template7.3.html`. `ThemeIdentifier` is `com.jpEnterprises.<id>`; `Version` is `major * 10000 + minor * 100 + patch` of the release (`NetNewsWireEmitter.bundleVersion(for:)`), so it rises every release; `Name` is the folder stem. Colours come from the palette per slot (dark block only for a theme with a dark appearance, increased contrast under `prefers-contrast: more`), type from the body, title, heading, label and monospace roles, and the title rule from `RuleSpec.title`. Surfaces, patterns and window chrome are not written. Templates follow the format's checker rules: no bracketed macro inside a comment, nothing loaded from the bundle, media macros only in `template7.3.html`.
- `GeneratedFormat.netnewswire` and `Generator.netNewsWireThemeIDs` (`["swiss"]` at first; see below): the committed set gains `Generated/themes/swiss.netnewswire/Swiss.nnwtheme/` (four files); `design-tokens emit --theme <id> --format netnewswire` writes any theme's bundle. `Generator.files` takes an optional `netNewsWire:` set of ids.
- NetNewsWire: the committed set adds FT, Economist and Legacy Accessible (`Generator.netNewsWireThemeIDs`). `NetNewsWireEmitter.readerNames` gives FT the reader name "Pink Sheet" and Economist "Dismal Scientist" (the owner's choice, 2026-12-23). The folder and `Name` follow it, and the identifier stays `com.jpEnterprises.<id>`.
- NetNewsWire stylesheet: embeds fill the column. NetNewsWire wraps an iframe with no pixel height in `.iframeWrap` and leaves its size to the theme. That includes the YouTube player NetNewsWire 7.3 builds from a feed's video attachment. Without a rule the frame showed at the browser's 300 × 150. The wrapper is now a full-width 16:9 box, YouTube and Vimeo embeds take the full width, and `iframe.nnw-constrained` is capped at `50vw`. The values are those of NetNewsWire's Default theme.
- `NetNewsWireCreator` (`CreatorName`, `CreatorHomePage`, copyright), passed to `NetNewsWireEmitter.emit(_:creator:)`. The committed default, `.standard`, names the owner as creator, with a 2026 copyright. The owner approved that disclosure on 2026-12-23, so `.quality-gate.yml` carries three reviewed `disclosure.allow` entries: the emitter, its tests, and the generated Info.plist. Those are the only files that hold the name.
- NetNewsWire fonts: `NetNewsWireEmitter.alsoInstalledAs` names a face under its other installed names too, so Pink Sheet's stacks read "Financier Display", "Financier Display VF", then the serif. On the owner's Mac Financier is installed only as "Financier Display VF". `NetNewsWireEmitter.namedFaces(_:)` lists the faces a bundle asks for.
- `design-tokens emit --format netnewswire --embed-installed-fonts <directory>`: embeds this machine's installed copies of those faces as `@font-face` rules with base64 `data:` sources (`EmbeddedFont`, `FontEmbedding`, `NetNewsWireEmitter.emit(_:creator:embedding:)`), for the owner's own iPhone and iPad. On macOS, `InstalledFonts` reads them through CoreText. A face's weight comes from its `OS/2` weight class, or from CoreText's weight trait when the class is not a CSS weight (the Financier file says 1). Font collections are skipped. Each stack embeds only its first installed face (`FontEmbedding.firstInstalled(in:lookup:)`, `NetNewsWireEmitter.faceStacks(_:)`): a browser never reaches the faces after it. That keeps Dismal Scientist at 0.8 MB, not 1.56 MB with Equity B too. The generator refuses an output directory inside the working directory (`GeneratorError.embedInsideWorkingDirectory`), so licensed faces never reach `Generated`. It also refuses a run without `--format netnewswire` (`.embedNeedsNetNewsWire`), and anywhere CoreText is missing (`.embedUnavailable`). The committed bundles embed nothing.
- `NetNewsWireEmitError.unversionedRelease` for a release string that has no bundle version.
- `Contract/Golden/file-kinds.txt` lists the four new file kinds.
- NetNewsWire reader ids: `NetNewsWireEmitter.readerIDs` gives Pink Sheet and Dismal Scientist the identifiers `com.jpEnterprises.pink-sheet` and `com.jpEnterprises.dismal-scientist`. These are set before their first public release, so no comment, attribute or identifier in those bundles names a paper. The font stacks still name the faces they ask for.
- **Drop caps: `Structure.dropCap` (`DropCap`, `lines` 2 to 6).** An optional part of a theme's structure: an article's first letter sunk that many lines, in the body face, weight and ink. A theme without one encodes as it always did. `Theme.consistencyProblems` refuses a depth outside 2 to 6. Economist has a two-line drop cap, as economist.com does. The NetNewsWire stylesheet draws it with `initial-letter` on the first paragraph, directly in the body or inside one wrapper. `Contract/Golden/json-keys.txt` gains `structure.dropCap` (a reviewed addition).

### Changed
- **Economist's UI headlines and text are a serif.** `body`, `heading`, `uiTitle` and `display` are now `Economist Serif`, the face economist.com sets its headlines in, then Equity A and Equity B (stand-ins installed on the owner's Mac with a real Bold), then the system serif. Label, caption and all nine chart roles (the chart headline included) keep `Econ Sans Cnd`, as the site's dateline does; the site sets article text in the serif. Set as a page's bold headings, the condensed face read thick, and on the owner's Mac it is installed in Regular only, so every bold was synthesized. Every Economist output follows: CSS, JSON, GTK, slides (the major font is Economist Serif), the terminal table and the NetNewsWire bundle. The theme's hash changes. `NetNewsWireEmitter.alsoInstalledAs` adds "Economist Serif VF", the name the site uses.

## [1.3.0] - 2026-12-20

### Changed
- **A `Theme` is one reference, not 3.5 KB.** `Theme` keeps its thirteen fields in one immutable, shared box (`ThemeStorage`), so a copy is a retain: `MemoryLayout<Theme>.size` went from 3,520 to 8 bytes. A view that holds a `Theme` in its frame (every SwiftUI app that keeps one in an environment value or a model) no longer stacks 3.5 KB per copy: in the IJS Dashboard's iPad build, `AppTheme` went from 10.6 KB to 120 bytes and `AppThemeChoice` to 40 bytes, which was the risk behind the Debug-build stack overflows. It is still a value: a copy is independent, `==` and `hash(into:)` compare every field (equal themes hash equal), and the wire format, the initialiser's labels and defaults and every property are unchanged, so no source change and no generated file changes. `Structure` (1,921 bytes) and `ThemePalette` (1,128 bytes) are not boxed: nothing holds them in a frame, and the measurements did not call for it.
- **Cost.** Setting one property on a `Theme` now rebuilds the box (about 5.9 microseconds against 5.2 for a copy-and-set before, release build, 16 themes); reading, equality, encoding and decoding are unchanged within noise (encode 50 x 16: 637 ms against 648 ms). Decoding a theme costs about 21 ms per theme, before and after; that is the validation walk and is not part of this change.
- `STABILITY.md` says the layout is not API: what a `Theme` weighs may change in a minor release.

### Added
- `BoxedThemeTests`: a `Theme` is at most 16 bytes; copies are independent, including through nested properties; equality and hashing agree by value across a JSON round trip for all 16 themes; each of the 13 fields takes part in `==`; a separately built theme equals its source; a `Theme` crosses an actor boundary.

## [1.2.0] - 2026-12-17

### Added
- **Print as a design target: `PrintTokens`.** Derived from a `Theme` by `PrintTokens.make(for:overrides:)` with a validated `PrintOverrides` table (override beats derived; what depends on it follows; a pair that fails is refused by name). It adds no field to `Theme` or `Structure` and no generated file, so no theme's wire format and no golden changes. Foundation-only, builds on Linux.
  - **Inks** (`PrintInks`, `PrintInkMode`): white paper and paper-safe text, secondary text, rule, fill, accent, status, series and caption-scrim colours, each moved in linear light until its pair holds: body text 7:1 on paper, secondary text and any text on a fill 4.5:1, rules and marks 3:1, neighbouring series 1.5:1 apart, a fill under 240% total ink. `PrintTokens.pairs(in:)` lists every pair (`ContrastPair`) and holds in both colour and grayscale (Rec. 709 luminance) for all 16 themes. `PrintTokenValidator` reports a failing pair by name; `make` throws `PrintTokenError`.
  - **Type, rules, grid, bleed**: a type scale in points per paper class (never under 8 pt; the theme's face, weight and capitals), rule weights (hairline 0.5 pt, 1 pt on compact and large, never under 0.5 pt), a page grid (6 or 12 columns, 36/54/72 pt margins, 16 pt gutter, baseline from the body leading) with column-span arithmetic, and bleed and crop-mark geometry (3 mm, 5 mm marks).
  - **Paper classes** (`PaperClassName`, `PerClass`, `PrintPaperSize`, `PrintUnits`): compact, standard and large by short edge (504 and 720 pt), as data, with pt and mm conversions.
  - **Images** (`ImageTokens`): aspect ratios (1:1, 4:3, 3:2, 16:9, 2:1, 3:4, 2:3, A series, letter), sizes in grid columns, positions, fit modes with a 35% crop cap and a focal point, the resolution policy (300 dpi target, 150 minimum, `MinimumDPIAction`) with effective-DPI and crop arithmetic, and caption and credit placement.
  - **Emitters**: `PrintTokensEmitter.json` and `.css` (`--print-*` properties and `@page` margins). `Generator` does not run them.
  - `STABILITY.md` states what 1.x keeps for the new surface: guarantees (contrast, floors, names) are the contract; values (sizes, margins, colours) are not.
  - Tests: `Tests/DesignTokensTests/Print/` walks every pair for every theme in both ink modes with its own WCAG arithmetic, and checks derivation determinism, override precedence, aspect, column and DPI arithmetic per paper class, bleed boxes and the emitters.

## [1.1.0] - 2026-12-12

### Changed (visible)
- **FT and Economist now carry their faces on the page, not only on charts.** Both set a face for their chart roles and left the six UI roles (`label`, `caption`, `body`, `heading`, `uiTitle`, `display`) on the plain system sans, so a visitor who had `Econ Sans Cnd` installed still saw the system sans on every control and heading, and FT read like Swiss in other colours. Now **Economist**'s six UI roles are `Econ Sans Cnd` with the system sans behind it (as its nine chart roles already are), and **FT**'s `heading`, `uiTitle` and `display` are `Financier Display` with the system serif behind it (the family its chart title already uses) while `label`, `caption` and `body` are `Metric` with the system sans behind it (the family its chart text uses). The two FT names are general knowledge of the FT's published type, not measured here; the faces are named and not shipped, so where they are not installed the page shows the same serif and sans the charts show. **What changes:** `themes/ft.css`, `themes/economist.css` (the six `--type-*-family` custom properties, which `components.css` reads), their JSON, GTK and slide-font files, and every SwiftUI control under `Theme.ft` and `Theme.economist` (they read `Theme.structure.type`). **To keep the old look:** override the six `--type-*-family` custom properties on the scope, or in Swift set the six UI roles' `family` to `.sans` on a copy of the theme. No other theme changes; no signature changes.

### Added
- **A note on the gallery page** (`data-font-note`) that typefaces are the ones the browser can use: Chrome uses the fonts installed on the device and Safari only the ones that come with the system (measured on macOS 27.2 with Safari Technology Preview 27.0: `Econ Sans Cnd`, Chicago, Charcoal and every other installed font are invisible to Safari, while Geneva, Lucida Grande and Helvetica are used), that each theme names its own face first and the system face behind it, and that the gallery itself bundles no font (a site that hosts it may serve some). So the Economist face shows in Chrome and not in Safari, by the browser's rule and not by the stylesheet's.
- **A test that would have caught the gap** (`UITypefaceTests`): a theme that names a face for its charts may not leave every UI role on the plain system sans.

## [1.0.0] - 2026-12-11

**1.0.0 is a promise, not a feature.** The public API is the same as 0.29.2's (`swift package diagnose-api-breaking-changes 0.29.2` reports no change in either library), and from here the package follows Semantic Versioning for the contract in `STABILITY.md`: Stable and Internal tiers, closed and open enums, the names and structure of the emitted files, one rule for adding to a public struct and one for changing how a control looks.

**Migration.** From 0.29.2: none; change `from:` to `"1.0.0"`. Two behaviour changes are listed below (a theme's id is checked when decoded; the SwiftUI library builds for tvOS and watchOS again). From an older pin: the diff tool reports 33 changes between 0.15.0 and 1.0.0 (23 enum cases added, 8 initialisers whose old argument list is gone because a field was added, 2 signatures that gained a defaulted argument), and six packages pinned from 0.11.0 to 0.29.2 (VaultMCP, project-showcase, SwiftCLIKit, SwiftShellKit, quality-gate-dashboard, DesignTokensWeb) built against it with no source change; a `switch` over an open enum needs `@unknown default`.

### Added
- **`STABILITY.md`: what 1.0.0 will promise** (Stable and Internal tiers, with nothing in between; the closed and open enums; names and structure of the emitted files; the rule for adding a property to a public struct; when a visible default may change), and a DocC article that points to it.
- **Contract tests** (`Tests/DesignTokensTests/Contract/`, and `StableSurfaceSwiftUITests` in the SwiftUI target): the emitted custom properties, `dt-` classes, JSON key paths and theme ids compared with checked-in lists (a removal or an unreviewed addition fails); every theme's JSON round-trips and a Swiss file frozen at 1.0.0 decodes; the public API used without `@testable`; `DesignTokens.version` equals the newest `CHANGELOG.md` heading. Regenerate the lists after a reviewed change with `DT_UPDATE_GOLDEN=1 swift test --filter ContractNamesTests`.
- **`scripts/check-api.sh` and the `API stability` workflow**: `swift package diagnose-api-breaking-changes` for both libraries against the newest tag, and a check that every public enum is classified in `STABILITY.md`.
- **`scripts/check-gtk.sh`**: loads every generated GTK stylesheet into a real GTK 3 and a real GTK 4 window on a Linux host (`scripts/check-gtk.sh [host]`), headless through Broadway, and fails on any CSS parse error or failed render. All 23 stylesheets load with none.
- **Contract test for the kinds of file the generator writes** (`Golden/file-kinds.txt`) and for the non-web emitters' public calls.

### Fixed
- **`DesignTokensSwiftUI` builds for tvOS and watchOS again.** `ThemedButtonStyle` (0.27.0) called `onHover(perform:)`, which tvOS and watchOS do not have, so neither platform has compiled since; the README said it did, because `scripts/check-platforms.sh` is run by hand and was not. Those two platforms have no pointer, so nothing there is ever hovered. All five Apple platforms now build both libraries.

### Changed
- **A theme's `id` must be a slug when it is decoded.** `ThemeCodec.decode`, and a plain `JSONDecoder` on a `Theme`, now throw `DecodingError.dataCorrupted` for an id that is not 1 to 64 lower-case ASCII letters, digits, `-`, `_` or `+`, starting with a letter or digit, with no `--`; they used to accept any id, and only the emitters and the validator refused it. A theme that comes from outside (DesignTokensWeb takes custom JSON) now fails at the door instead of at the emitter. A theme built in code is still checked when it is emitted, and encoding is unchanged. Every registered id and composed ids such as `swiss+princeton` decode as before.
- **`scripts/check-wasm.sh` budget lowered from 6 MB to 5 MB gzipped** (the core measures 4.24 MB).
- **Docs reconciled before 1.0.0.** The README's status is two sentences and a link (the release-by-release run-on duplicated this file); its stale lines are fixed ("Aqua and Liquid Glass are proposed, not started" said so after both shipped in 0.19.0, and "dark values for Princeton" are not missing since 0.26.0); and the paths into the private planning companion are gone from the README, the doc comments, a test comment and `docs/SkinMeasurements.md`. Entries below this one that name those paths are history and are left as written. No code change.
- **The planning documents moved out of this repository** into a private companion, `DesignTokens-project`; references in the README and comments now name it, `CLAUDE.md` records the pairing, `project` is git-ignored, and `disclosure.enforcement` is `enforce`. No code change.

## [0.29.2] - 2026-12-08

### Fixed
- **The core did not compile on Linux, 0.25.0 to 0.29.1.** `ThemeIdentity.requireValidScope` (the `--scope` check added in 0.25.0) trimmed the scope with `trimmingCharacters(in: .whitespaces)`. The core imports `FoundationEssentials` alone where that module exists, and it has no such method: "value of type 'String' has no member 'trimmingCharacters'" (found in a consumer's Linux build; Apple platforms import full Foundation, so it compiled there and no local run showed it). The scope is now trimmed with the core's own `trimmedSpaces()`, which removes the same characters from both ends: the tab, the Unicode space separators (category Zs, so the no-break and ideographic spaces too) and the zero-width space, and no line break. `ScopeTrimmingTests` holds Foundation's method and the helper to one table of 24 scopes; the table passed against the old code before the call was replaced. No output changes: `Generated/` differs only in version stamps.
- **`GalleryShotScriptTests` did not compile on Linux** for the same reason (`NSTemporaryDirectory()` is not in `FoundationEssentials`); it asks `FileManager.default.temporaryDirectory`.

### Added
- **A test that fails on a Mac when the core calls something only full Foundation has** (`CoreFoundationEssentialsTests`): it reads every file under `Sources/DesignTokens` for sixteen such names (`trimmingCharacters`, `CharacterSet`, `replacingOccurrences`, `String(format:` and so on) and checks that each file importing Foundation prefers `FoundationEssentials`. It is a list of names, not a compiler: a Linux build is still the proof.

### Verified
- Ubuntu x86_64, Swift 6.4.3: `swift build` passes (it failed at 0.29.1 with the error above), and `swift test -Xlinker --allow-shlib-undefined` runs 902 tests, of which 901 pass. The one that fails, in `SkinProvenanceTests`, reads `docs/SkinMeasurements.md`, and the copy that was tested left `project/` out. In one run of five a second test failed, in `GalleryShotScriptTests`: "Text file busy" when the script it had just written was executed while another test was starting a child process. That is a race between tests on Linux, not in the library, and it is not fixed here. The SwiftUI and gallery test targets are empty there by construction. macOS: 1,095 tests pass.

## [0.29.1] - 2026-12-07

### Fixed
- **`ThemeWater.swift` did not compile on Xcode 26.** Four expressions (the checkbox, checked checkbox, popup button and slider thumb's gel stops, each a chain of `map` and `+`) made Xcode 26.6's type checker give up: "the compiler is unable to type-check this expression in reasonable time" (found in a consumer's CI, 0.25.1 to 0.29.0; Xcode 27 accepts them). They are built by two small typed functions, `rowCentres` and `stops`, with the same arithmetic; `Generated/` and every test are unchanged. 0.25.1 fixed a different error behind which this one was hiding.

### Added
- **A CI job that builds `DesignTokens` and `DesignTokensSwiftUI` on Xcode 26.6** (`.github/workflows/older-toolchain.yml`), so a toolchain-dependent failure is seen here before a consumer's CI sees it.

## [0.29.0] - 2026-12-05

### Added
- **Ruled controls: a theme with no skin draws its buttons, chips and banners from its own rules.** Swiss, Princeton, Princeton 2000, House, FT, Economist and Console (every theme with no `surfaces`) now draw, from the theme's structure and palette and nothing stored (`RuledControlSpec`, internal): square corners (the container radius), a **primary** button with a heavy outline (twice the hairline) in ink that keeps its ink on hover and gains a heavier underline in the accent, fills with ink with the words in the page colour when pressed, and gains a second ring in ink on keyboard focus; a **secondary** button the same in a hairline; a **tertiary** button, words with a hairline underline and no outline (heavier on hover; pressed inverts like the others). A disabled button is its rest shape at 0.4 opacity. The box is the same in every state (the outline is drawn inside it, the focus ring outside), so nothing moves. `ThemedButtonRole` (`.primary`, `.secondary`, `.tertiary`) and `.themed(role:)`, `.themed(theme:dark:role:)`; `isDefault: true` is `.primary` and `isDefault: false` is `.secondary`, so call sites do not change. In a skinned theme `.primary` is the default-button recipe and the other two the button recipe.
- **`StatusTreatment`** (`.ruled`, `.classic`) on `StatusBanner(_:text:treatment:)` and `OutlinedChip(_:tone:glyph:shape:treatment:)`. Ruled, the default: a banner has a rule (the section rule's weight) across its top in the status's fill, then its words in ink on the surface, so the words never depend on the status colour for contrast; a chip is its words with a rule (twice the hairline) under them in the tone's colour. `.classic` is the solid fill and the outlined box of 0.28.0 and earlier. A skinned theme draws its recipe either way.

### Changed
- **A visible change in themes with no skin.** `ThemedButtonStyle` no longer draws a rounded flat fill there, and `StatusBanner` and `OutlinedChip` default to the ruled look. An app that wants the old banner or chip passes `treatment: .classic`. Skinned themes (System 7, Platinum, OPENSTEP, Water, Liquid Glass) are unchanged. `ThemedButtonStyle.flatAppearance(in:dark:isDefault:)` and `FlatAppearance` are removed (they described the flat fallback; the spec replaces them). The web stylesheets, the GTK emitter and the theme JSON are unchanged: `Generated/` changes only in version stamps.
- **Measured, not adjusted.** Light mode only. The accent is under 3:1 on the page in Swiss (2.2), Princeton (2.9) and Princeton 2000 (2.7), so it never draws an outline or words: on hover the outline and words stay ink and the underline turns accent and heavier (the first design drew the outline in the accent; the measurement changed it, with the owner's approval). The caution and warning colours as a rule are under 3:1 on the surface in FT and Economist (1.9, 1.7); the words and the glyph say the status. Both are recorded exactly in `RuledControlTests`, with no colour changed. Proposal `project/plans/proposals/2026-12-05_RuledControls.md`.

## [0.28.0] - 2026-12-05

### Added
- **`SurfaceRole.banner` and `.chip`, and skinned `StatusBanner` and `OutlinedChip`.** System 7, Platinum, OPENSTEP, Water and Liquid Glass each define a `banner` and a `chip` recipe (rest only). No system drew either, so every one is `Fidelity.assumed`: a banner is the skin's panel chrome (Water a 6 pt corner, Liquid Glass a 14 pt glass strip); a chip is deliberately not the button's chrome so it does not look pressable (System 7 and Platinum a flat outlined box, OPENSTEP sunken like a field, Water a flat capsule, Liquid Glass clear glass as a capsule). In such a theme `StatusBanner` draws the recipe with the words in its ink and a bar down the leading edge in the status's fill, and `OutlinedChip` draws the recipe with the tone on the glyph; the glyph and the words say the status, so the monochrome skins lose nothing. A theme with no `surfaces` (Swiss, House, Princeton, Princeton 2000, FT, Economist, Console, the legacy themes) draws both exactly as before. The web stylesheets and the GTK emitter have no selector for the two roles yet (`.dt-banner` and `.dt-chip` carry status-colour modifiers a skin recipe would fight), so `Generated/` changes only in the theme JSON.
- `RecipeSurface.defaultSize(for:)` and `sampleTitle(for:)` know the two roles.

### Changed
- The recipe drawing's sizing view is shared (`RecipeBackground`, internal) by `ThemedButtonStyle`, `StatusBanner` and `OutlinedChip`.

## [0.27.0] - 2026-12-05

### Added
- **`ThemedButtonStyle`: a push button in the theme's own ornament, from `DesignTokensSwiftUI`.** `Button("Done") {}.buttonStyle(.themed)` and `.themed(isDefault: true)` read the theme from `@Environment(\.theme)` and light or dark from `colorScheme`; `.themed(theme:dark:isDefault:)` fixes both (galleries, tests). A theme that defines `button` / `buttonDefault` recipes (System 7, Platinum, OPENSTEP, Water, Liquid Glass) draws the recipe for the button's state: disabled, then pressed, then keyboard focus, then pointer hover, then rest, each falling to the next state the theme defines (Liquid Glass has only rest and disabled). A default button's box is the ordinary one grown by the theme's ring (`SurfaceSet.defaultRingExtra`) on every side; a recipe with a pulse pulses unless Reduce Motion is on. A theme with no recipe draws a flat button from its palette (accent and `onAccent` for a default button, `surface` and `ink` for an ordinary one, a `rule` outline, the control radius), dimmed when disabled. The label stays the app's own view in the recipe's ink and the theme's label face, so words and glyphs carry status, never the ornament. The pure rules are public and tested on their own: `states(isEnabled:isPressed:isFocused:isHovered:)`, `recipe(in:isDefault:states:)`, `ringExtra(in:isDefault:)`, `flatAppearance(in:dark:isDefault:)`.
- **`RecipeSurface`, `PulsingSurface`, `RecipeBackdrop`, `SkinColours` and `ThemeFont` are library API.** They moved from `SkinsGalleryKit` (not a product) into `DesignTokensSwiftUI`, with the same names and drawing (the gallery's render tests pass unchanged), and now build for iOS, tvOS, watchOS and visionOS as well as macOS (the AppKit gate is gone; `ThemeFont.isInstalled` asks `UIFont` where there is no `NSFont`). `RecipeBackdrop` carries a SwiftUI view instead of the gallery's `GlassBackdropKind`; the gallery adds `RecipeBackdrop(kind:stage:origin:)` back as an extension.

### Changed
- `SkinsGalleryKit` depends on `DesignTokensSwiftUI`. Not a product, so nothing for consumers.
- Banner and chip surface roles, and themed panel, field, popup, checkbox and selection, are not in this release (proposal `project/plans/proposals/2026-12-05_ThemedControls.md`, banner and chip planned for 0.28.0).

## [0.26.0] - 2026-12-05

### Added
- **`Theme.princeton` has a dark appearance.** `princetonPalette` (the a UI package mirror) gains dark values, so `Swiss.composed(with:)` keeps the theme `both` instead of stripping it to light only: the accent and orange series are `#DF6E00` (OKLCH lightness 0.66, 5.7:1 on Swiss's dark page, inside the dark band), and the other seven series are the `princeton2000` dark series (lightness 0.63 at the light hue). Page, surface, rule, text, `positive`, `negative`, `muted` and the ramps are Swiss's dark ones. The ledger gains four dark rows (crimson / teal 6.6 and teal / violet 6.7 under colour-vision simulation, and Swiss's dark muted 2.34 and 2.20). The dark values were chosen here, not read from a UI package, whose old reference values were never measured.

### Changed
- `Theme.princeton` was the package's example of a light-only composition; tests that needed one now use a small light-only `AppPalette` fixture or `Theme.water`. A consumer that read `Theme.princeton.appearances == .lightOnly` now gets `.both`, and `themes/princeton.css` gains the dark blocks.

## [0.25.1] - 2026-12-05

### Fixed
- **The package builds on toolchains older than Xcode 27.** `Package.swift` declared no `platforms:`, so a consumer's build compiled `DesignTokens` at the toolchain's default (macOS 10.13 under Xcode 26.6), where `JSONEncoder.OutputFormatting.withoutEscapingSlashes` does not exist (`ThemeCodec.swift`; 0.16.0 to 0.25.0). Floors are now macOS 10.15, iOS 13, tvOS 13 and watchOS 6. Xcode 27 raises the default to macOS 12, which hid it. Checked by type-checking the core with `swiftc -target` at each floor. Test: `PlatformFloorTests`.

## [0.25.0] - 2026-12-03

### Added
- **`princeton2000` gains a `brand` extra: the logo's orange, `#EE7F2D` in both appearances.** The reunions site sets its links, navigation and name in that orange in dark mode as well as light, while the theme's dark `accent` is the brighter `#FF9F4D` (the site's Bootstrap theme), so a site that must look as it does needs a colour that does not follow `accent`. Emitted as `--extra-brand`. Tests: `Princeton2000ThemeTests.brand`.
- **`ThemeCSSEmitter.emit(_:scope:)` and `design-tokens emit --theme <id> --scope <selector>`.** A theme's CSS is still scoped to `[data-theme-name="<id>"]` by default; a site that cannot put an attribute on its own `<html>` (Ignite exposes none) asks for `:root` and gets the same declarations, dark and contrast blocks and surface rules under it. The scope must be one plain selector (no brace, comma, semicolon, comment or line break), or `ThemeEmitError.invalidScope` is thrown; `--scope` needs `--theme` (`GeneratorError.scopeNeedsTheme`). Needed by the reunions site, whose `tokens.css` is the `princeton2000` theme under `:root`.
- `marks.annotationBackingOpacity` (default 0.75, `ChartStyle.annotationBackingOpacity`, CSS
  `mark-annotation-backing-opacity`): how solid the backing behind an annotation over a plot is. Themes written
  before it take the default.

## [0.24.0] - 2026-12-03

### Added
- **A new theme, `princeton2000` ("Princeton 2000").** The Class of 2000's look for the reunions site and for its charts and other digital work. It recreates the live site as it is, light and dark: the neutrals read from its Ignite theme blocks (ink `#212529`, page white, surface `#F8F9FA`, rule `#DEE2E6`; dark `#DEE2E6`, `#212529`, `#2B3035`, `#495057`), the brand orange `#EE7F2D` (`#FF9F4D` in dark; lighter than Princeton's own `#E77500` because the logo needs it), the site's hover orange and near-black as extras, and its type (Libre Franklin and TAY Lennon, each behind the system sans). Departures, for accessibility: `link` is a darker orange (`#B1530E`, 5.11:1 on white; the site's orange links are 2.72:1), and `onAccent` is `#212529`. Eight series with authored dark values and grey-to-orange ramps with dark versions for the site's lighter dark page. The ledger holds the validator's 18 exact findings. Registered after `princeton`; `Generated/` has its files. Design: `project/plans/proposals/2026-12-03_ReunionsSite.md`.

### Changed
- **Water's open menu is now read from Mac OS X 10.3, not chosen.** From the owner's 2x screenshots of the 10.3 Finder menu: the box is an opaque four-row blue-grey pinstripe (`#EAEDEF #E9ECEF #E5E8EB #E6E9EB`), not a translucent white one; it has a single `#838383` line along its top and no outline on the other three sides (it had a `#ACACAC` ring); a separator row is 12 px (it was 9) with a `#CDD0D2` line at pixel 5 and a `#EEF0F2` line under it (it was one `#C8C8C8` line); and its shadow is black at a 0.74 peak, 8 px down with a 14 px blur (it was 0.35, 4 px, 10 px), a fit to the three sides that show, labelled as a fit. The 19 px rows, 4 px of padding and 22 px bar were confirmed. The horizontal scroll bar was read too and agrees with the recipe (the outline and groove values exactly, the thumb bands within about nine levels), so it is unchanged. `SkinMeasurements.md` has the readings and what was not reconciled (the menu's text inset, 18 in the model against about 21 in this menu; its width, which follows its widest row); the gallery's provenance panel moves the open menu from chosen to measured and keeps the shadow, width and inset as chosen. Tests pin the new numbers (`WaterMenuTests`). Not read: a sheet, the pressed thumb, the Preferences window's controls, the window's drop shadow.
- **Gallery app: buttons show a real title.** The inspector drew the role's name ("button") on every box big enough; a push button now reads "Cancel" and the default button "Done" (the title read on 10.3's Customize Toolbar sheet), a field shows none, and the other large boxes keep their role name. `RecipeSurface.sampleTitle(for:)`, tested. The 10.3 title is plain `#000000`, centred, with no emboss or highlight line under it.
- **Water's default button is the 10.3 gel, read from a live Log Out dialog, and its pulse is measured.** From a 3.2 s screen recording (owner, 2026-12-02): the resting gel is the darkest frame and the pulse's peak the palest, twelve stops each with the hard step at 45% (it was 50%) and a `#24248E` top line, `#115EC8` sides (one row read) and a `#555557` foot (it was the 10.0 gel with a `#0039B3` ring and a white gloss laid over its top half, which is gone because the highlight is in the readings). The pulse is one full cycle per guest second, half a second each way (it was a chosen second each way): its minima were 0.364 s apart in the video and the dialog's own countdown ticked at the same rate. The two soft shadow rows under the foot are not drawn. `SkinMeasurements.md` has the readings; the provenance panel moves the gel and the pulse's ends from chosen to measured. Tests: `WaterControlTests`, `WaterPulseTests`, `RecipeSurfaceTests` (a stop moved to 50% is seen to fail).
- **Water draws the checkbox, the popup button and the slider.** Five new surface roles (`checkbox`, `checkboxChecked`, `popupButton`, `sliderTrack`, `sliderThumb`), each with a Water recipe read from the General preferences of a live 10.3 (owner's 2x screenshot): a 14 px checkbox with a step at row 6 (the checked one is the default button's blue gel, the unchecked one the grey button's), a 21 px popup with a flat blue stepper cell at its right, a five-row groove and a 16 by 19 blue thumb. The gallery app draws them with their measured sizes; the web gallery and GTK have no component for them yet, so they emit no CSS rule. A checked box is a role, not a state (as the default button is), because a state says how a control is used, not what it holds. Not drawn: the tick, the thumb's pointed foot, the soft shadow rows under a foot. Chosen, not read: the corner radii and a few side outlines (see the provenance panel). Other themes leave the roles out. Tests: `WaterPreferencesControlsTests`, and pixel and size tests in `RecipeSurfaceTests` (a moved step and a moved stepper cell are seen to fail).
- **Water draws the sheet.** A new surface role, `sheet`, with a Water recipe read from the owner's screenshot of the 10.3 Customize Toolbar sheet: a grey four-row pinstripe (`#ECECEC` x2, `#F0F0F0` x2), a three-row top edge (`#E7E7E7 #CACACA #989898`), no outline at the sides, and a side shadow fitted to seven values read over white (black, 0.55 peak, 6 px blur, no offset; a fit, labelled as one). Not modelled: the button bar along the foot (a `#818182` line and a bluer stripe), the shadow above and below, the width and the corners. Other themes leave the role out; the web gallery and GTK emit nothing for it. Provenance and `SkinMeasurements.md` updated.

## [0.23.0] - 2026-11-30

### Added
- **Gallery app: an outer shadow is drawn with its spread, offset and blur, and every outer shadow in the stack.** `RecipeSurface` drew only the first outer shadow and ignored its spread, so the focus rings of System 7, Platinum, OPENSTEP and Water (a zero-blur shadow spread 2 pt, or Water's 3 pt glow spread 1) and Platinum's spread -1 window edges were not shown. Each outer shadow is now the outline grown by the spread, moved, blurred and cut away under the surface (so a translucent surface shows nothing through it), listed first on top as in CSS. Tests: a 2 pt spread is a solid 2 pt ring and clear at 3 pt, a -1 pt spread shifted 2 pt right shows exactly one column past the right edge and none past the left (both seen to fail with the spread ignored).

### Fixed
- **Gallery app: titles are set in the theme's own face.** A surface's title and a dock label were drawn in the system font at 12 pt whatever the theme. `ThemeFont` now resolves the theme's `structure.type.label` chain the way the web stylesheet's font stack does: the first named face that is installed (Lucida Grande for Water, Charcoal for Platinum, Chicago for System 7, Helvetica for OPENSTEP), then the next, then the system's, at the role's own size and weight. Nothing is bundled. Tests: the chain resolution with the installed check injected, the system families, that Water names Lucida Grande first, and that a Water title's ink is as wide as the same words in Lucida Grande and not as wide as in the system font (seen to fail with the system font put back).

## [0.22.0] - 2026-11-30

### Added
- **The gallery app animates the pulse and magnifies the dock.** `PulsingSurface` fades a pulsing recipe (Water's default button) between its gel and the peak gel and back (`RecipeSurface.pulsePhase(at:period:)`, a cosine ease over twice the recipe's period; `RecipeSurface` takes a `pulsePhase` and draws the crossfade), and shows it still for a reader who has asked for reduced motion. `DockView` draws a theme's dock from its `DockMetrics`: the shelf, a tile for each icon (`IconView` draws the icon's SVG), and the hovered tile grown by the theme's magnification from its foot, the same numbers the web stylesheet uses (shelf padding a sixth of a tile, a gap of a twelfth, 0.15 s ease-out), with a label strip for OPENSTEP. Theme pages show the dock above the roles. Tests: the pulse curve, the peak colour (Water's #B1E1FF gel band at 85%) and the crossfade half way, a recipe with no pulse unchanged, the dock's closed-form size (six 48 pt tiles are 324 by 64 with 24 pt of headroom), a hovered tile rising above the shelf (seen to fail with the scale removed), and every icon of Water and OPENSTEP drawing. Not drawn: a shadow's spread; the dock magnifies only the hovered tile, as the web does, not its neighbours.

## [0.21.0] - 2026-11-30

### Added
- **The gallery app draws every theme's surfaces.** New `RecipeSurface` turns a `SurfaceRecipe` into SwiftUI: flat fills, linear and radial gradients (the CSS angle convention), repeating pixel patterns (Water's pinstripe), outer and inset shadows (the glass rim), the gloss inset, per-side edge stripes outside in (an outline that follows a capsule's curve when the stripes match all round), corners (uniform, capsule, concentric), and, for glass, the backdrop blurred and lifted with the tint over it (the opaque fallback when no backdrop is given). Each theme's page in the app now shows every role in every state over a backdrop you pick, light or dark, above its palette. Not drawn: a pulse's animation and a shadow's spread. Tests (`RecipeSurfaceTests`) read pixels against Water's measured numbers (the #6D6D6D outline, the hard step at 55%, the pinstripe rows, the field's inner lines, the gloss compared with the same recipe without it) and the glass arithmetic (0.33*218 + 0.67*128 = 158); a break of the gradient direction and of the stripe offsets were each caught.

### Fixed
- **Gallery app layout:** the window opens at 1180 x 780, the sidebar is no longer clipped (the minimum size moved from the split view to its detail pane), and the System and Ours scenes stack when the pane is too narrow for both (they ran off the right edge).
- **Gallery app renderer (from the owner's look at the running app):** Edges whose sides differ (Platinum's bevels, its windows and its rounded buttons) are now mitred: each side owns the wedge between the diagonals from the outer corners through the inner ones, and the stripes follow a rounded corner, where before the last rectangle drawn overpainted the corner. A recipe's outer drop shadow was applied to every stripe and to the label separately, which drew black lines inside Platinum's window, doubled its label and put black caps on Aqua's scroll thumb; the surface is now flattened first, so the shadow falls outside it only. OPENSTEP's `bottomTrailingFirst` stacking is now honoured (its dark bottom and trailing stripes own the corners they meet). Tests: the mitre diagonal, a rounded bevel, the stacking, and that a drop shadow changes no pixel inside the surface (each seen to fail without its fix).

## [0.20.0] - 2026-11-29

### Added
- **The SwiftUI skins gallery app** (`swift run skins-gallery`, macOS 14+; new targets `SkinsGalleryKit` and `skins-gallery`). *Glass compare* draws a panel, a capsule button and a field twice over a backdrop: the real system material (`glassEffect` on macOS 26+, a thin material before) beside the model's recipe drawn in SwiftUI (blurred and lifted backdrop, tint, edge line), in light or dark, with the fidelity ledger below. Backdrops: nine greys, a colour field, a detailed checker-and-stripes one, and **a picture you choose** (read from where it is, kept in memory only, never copied or remembered). A theme inspector shows any registered theme's palette and ledger. Core additions, pure and tested on any platform: `GlassSpec` (a glass role resolved to tint, blur, lift, edge, corner and solid fallback for one appearance) and `GalleryBackdrop.greys` (shared with the web gallery, with a test that the page draws exactly those). "Ours" has no lens, like the web version; the app says so. Proposal: `project/plans/proposals/2026-11-29_SkinsGalleryApp.md`.

## [0.19.0] - 2026-11-29

Two new skins: **Water** (the Mac OS X 10.0 look in the 10.3 refinement, light only, free scale) and **Liquid Glass** (macOS 27, light and dark), plus the model additions they need. Every addition is optional and absent from the JSON when unused, so the existing themes' generated files are byte-identical. Nothing in the real macOS menu bar, Dock or window chrome was measured; what is chosen, approximated or untested is labelled in `docs/SkinMeasurements.md` and in each theme's provenance and fidelity ledger.

### Added
- **Liquid Glass, slice 5: the SwiftUI `GlassEmitter`** (`--format swiftui`, `themes/liquid-glass.glass.swift`). On macOS 26 and later the emitted code asks the system for the real glass (`glassEffect(.regular` or `.clear`), so the model's blur and tint are not used there (the file says so); the model supplies each surface's shape (capsules, rounded rectangles, a field's concentric corner), the solid fallback for reduced transparency in both appearances, and the look on an older system (a thin material and a half-point line). The availability check is in the emitted code, not the package. The fidelity ledger is carried into the file as comments. The source type-checks against the macOS 27 SDK (checked by hand with `swiftc -typecheck`, not in this package). New `GeneratedFormat.swiftui`, `GlassEmitter`, `GlassEmitError`.
- **Liquid Glass, slice 4: the refraction demo** (`gallery/refraction-demo.html`, linked from the gallery): the theme's glass beside the same glass with an SVG displacement lens as its backdrop filter, over the detailed backdrop, labelled an experiment for Chromium and outside the theme's stylesheet; it reports what the spike found (Chrome bends the stripes near the rim; Firefox 161 headless drew no backdrop filter at all, inconclusive; Safari Technology Preview could not be tested because its driver would not start a session).
- **Liquid Glass, slice 3: `Theme.liquidGlass`** (`liquid-glass`, "Liquid Glass (macOS 27)", light and dark, free scale). Regular and clear glass from the Phase 0 fits (a tint that carries its own alpha per appearance, a 9 pt blur, a saturation lift), a half-point edge line and rim (assumed), a tinted default button (assumed), a concentric field, panels, window, menu and menu bar, each with a solid `opaqueFallback`; a fidelity ledger that lists what is not reproduced (refraction, the typeface off Apple platforms), approximated (dark regular glass: a straight line through a curve, wrong by up to 23 levels; the colour lift) and assumed. The stylesheet writes `@supports not (backdrop-filter)`, `prefers-reduced-transparency` and `prefers-contrast: more` blocks, each also as an attribute form (`data-reduced-transparency`, `data-contrast="more"`) that a page can set. Browser support table: `backdrop-filter`, `@supports` and `min()`/`max()` now appear in the theme files (`@supports` is off the not-used list); `prefers-reduced-transparency` is progressive enhancement (Chrome 118, Safari 17.2) and does not move the floor. The GTK emitter works a concentric corner out from the panel's radius. The gallery gains a colour-field backdrop and a detailed one (a 4 px checker and diagonal stripes, both drawn in CSS), two switches (reduce transparency, more contrast) and the fidelity ledger under a glass scene.
- **Liquid Glass, slices 1 and 2: the model glass needs.** `Fidelity` (measured, approximated, assumed, not reproduced) and `FidelityEntry`; on `SurfaceRecipe`, optional `backdropSaturation` (written with the blur as one `backdrop-filter`), `opaqueFallback` (required when a recipe blurs or lifts its backdrop) and `fidelity`; on `Theme`, an optional `fidelityLedger` (a recipe that is not measured needs a line of its status); `SurfaceError.blur`, `.saturation` and `.concentric`; `CornerRadius.concentric(inset:)`, written as `max(0px, calc(var(--dt-parent-radius, 0px) - Npx))`, with each uniform radius setting `--dt-parent-radius` in a theme that nests. Every new field is absent from the JSON when unused, so no existing theme's output changes (`Generated/` is byte-identical). A whole-scale skin keeps whole-pixel edges and a free-scale skin may draw a half pixel, now pinned by a test. Phase 0 re-measured the real macOS 27.2 glass (`SkinMeasurements.md`).
- **Water, slice 8: ten original icons** (`themes/water.icons/*.svg`: application, calendar, clock, console, disk, document, folder, mail, preferences, trash), a glossy gel body with a highlight and a soft shadow on a 56-unit grid, made for this package and not traced from any system's artwork. The gallery now shows every skin's icons in an Icons scene (OPENSTEP's as well) and puts icons on the dock's tiles; Water's dock tile is bare (`background: none`), the icon being the tile.
- **Water, slice 7: the dock.** New role `SurfaceRole.dockShelf` (the bar a dock's tiles stand on) and optional `DockMetrics.magnification` (absent from JSON when unused; no other theme's output changes). The stylesheet draws a `dt-dock` shelf, and scales a hovered tile from its foot with a transition only under `prefers-reduced-motion: no-preference`. Water's shelf is the 10.3 slab; the tile, the magnification and the padding are labelled chosen. The gallery's dock sits on the shelf.
- **Water, slice 6: `PulseSpec`, and the default button's pulse.** A recipe may name one gradient layer and an alternate with the same stops; the stylesheet crossfades the two (the alternate on `::after`, its opacity animated) under `prefers-reduced-motion: no-preference` only, and not on a pressed, focused, hovered or disabled control. Optional in JSON, absent when unused, so no other theme's output changes. New errors `SurfaceError.pulsePeriod`, `.pulseLayer` and `.pulseStops`. The gallery shows the pulse's two ends as still cells and keeps its stage motionless. Water's default button breathes between its blue gel and a paler one (chosen, not measured). Browser support table: the themes file now uses `prefers-reduced-motion` and `@keyframes`, neither of which raises the floor.
- **Water, slice 5: the scroll bar,** and **gradients now turn with a recipe** (`SurfaceRecipe.transposed` reflects a linear gradient's angle, `270 - a`, along with edges and tiles; no existing theme draws a gradient in a turned recipe, so their output is unchanged). A 14 pt bar with both arrows at the foot, the 10.3 track groove, the blue capsule thumb (grey in an inactive window), and original triangle arrows. The pressed thumb and the arrow glyphs are labelled chosen.
- **Water, slice 4: menus.** The menu bar (10.3's gradient and #ACACAC foot line), a lit title or row in the sidebar's selection blue, dimmed labels, the open menu (translucent white box, outline, shadow), a separator, and `MenuMetrics` (22 px bar, 19 px rows). The open menu's look and the sizes are labelled chosen. Only `water`'s generated files change.
- **Water, slice 3: buttons, the default button, fields and selection.** The grey push button (two bands stepping at 55% of the height, #6D6D6D outline, capsule), its held (blue), disabled and focused (#849CB5 glow) states, all read from a live Mac OS X 10.3; the default button in the 10.0 blue gel with a gloss inset; the text field with its inner lines; the list selection blue. Resting default blue, gloss and stop positions are labelled chosen. Only `water`'s generated files change.
- **Water, slice 2: the window layer, registered as `water`** ("Water (Mac OS X 10.0)", light only, `ScalePolicy.free`; the registered name is not the era's own). The pinstripe (four rows, `#F1F1F1 #FFFFFF #F1F1F1 #EAEAEA`, smooth), the window's 1 px `#7E7E7E` outline and shadow, the title bar's foot line, three round lights (14 px, six apart) with their five-stop fills and rims read from a live Mac OS X 10.3, an inactive window's lights as one grey disc, the palette and Lucida Grande with honest fallbacks. Buttons, fields, selection, menus, scroll bars and the dock follow in their own slices. Conformance is strict (the chart colours were chosen to pass, not ledgered). The gallery gains the Water button, scene, provenance and matrix; its 1.5x note no longer tells a free-scale skin's reader that skins are drawn for whole scales (the theme button carries `data-scale-policy="free"`). The existing themes' generated files are byte-identical; only the gallery index lists the new button. Tests: `WaterThemeTests` (expected colours are the numbers in `SkinMeasurements.md`, not the theme's output); the registry-pinned tests list Water.
- **Water, slice 1: the model additions** the Mac OS X 10.0 look needs, none of which changes any existing theme (`Generated/` is byte-identical, and every registered theme emits no pseudo-element). `PatternSpec.smooth` (a tile sampled with the default filter instead of `image-rendering: pixelated`, for a skin that scales freely; written to JSON only when true). `SurfaceLayer.inset(by:height:radius:paint:)`, a paint laid on a rectangle inside the box (the gel's gloss: the top half, one pixel in from the sides, with its own radius); a recipe has at most one, and the stylesheet draws it as the component's `::before` behind its content (the component takes `position: relative` and `isolation: isolate`), hides it in a state that has none, and the gallery's forced-state copies keep it. `ControlShape` (`square` or `circle`) on `TitleBarMetrics`, with a consistency rule that round controls use a capsule recipe. Tests: `WaterModelTests` (26, each compared with the same recipe without the feature; four deliberate breaks of the implementation were each caught).

## [0.18.0] - 2026-11-28

The **skins gallery**: a generated static page (`Generated/gallery/index.html`, works from `file://`) that shows every theme, every component and, for the three skins, their windows, menus, scroll bars and dock, in every state, on varied backdrops, at 1x to 3x and in light and dark. Recorded in Safari Technology Preview 27.0 and Firefox 161 as well as headless Chrome (`project/plans/proposals/2026-11-25_SkinsGallery.md`, last section); the other browser columns are not covered.

### Added
- **`scripts/gallery-shot.sh`**: renders the gallery in headless Chrome, one picture per theme and appearance (a theme with both is shot light and dark, pinned by `data-theme`; light-only and dark-only themes once), and compares them with the last pictures you accepted on this machine. It exits 1 and names each changed picture with the percent of pixels that differ (needs Python and Pillow for the percent; without them it still reports changed); `--accept` takes the new pictures as the baseline; `--scale 2` shoots at another scale; `GALLERY_SHOT_TOLERANCE` allows a small difference. Pictures live under `.build/gallery-shots` and are never committed. It exists to catch what the string tests cannot: a scene that is in the markup and unstyled on screen. Tested with a stand-in browser (`GalleryShotScriptTests`: baseline, same, changed, accept, missing browser, scale). Run for real, 17 pictures were identical across reruns, and a deliberate break of the window CSS changed exactly the two skins that have windows (about 25% of their pixels).
- Along the way: headless Chrome writes the picture and then often crashes in its own teardown (a non-zero exit after ten seconds), so the script trusts the picture and stops the browser once it reports it written. And the gallery's stage now has no CSS transitions or animations: a picture taken at load caught the buttons half-way through a colour change (two runs of the same page differed by up to 4%), and the state and appearance buttons now switch instantly.

- **Scale and appearance controls in the gallery.** *Scale*: 1x, 1.5x, 2x, 3x on the stage with CSS `zoom`, and a readout of how many device pixels one skin pixel covers (the zoom times `devicePixelRatio`), saying whether that is a whole number; 1.5x is labelled as the view that shows why the skins are drawn for whole scales. A browser without CSS `zoom` (Firefox before 126) is told so instead of silently doing nothing. *Appearance*: System, Light, Dark, which pin the stage with `data-theme="light"` or `"dark"`, **the attribute every theme's stylesheet already honours** (`[data-theme-name="x"][data-theme="dark"]` and the `:not([data-theme="light"])` guard on the media query), so no stylesheet rewriting is needed; a test holds every theme with both appearances to that contract. A theme with one appearance says so when Light or Dark is picked. Both join the URL hash (`&scale=2&appearance=dark`). The page's own chrome keeps following the OS; only the stage is pinned.

- **Backdrops in the gallery**: a control behind the stage with the skin's own desktop (the default, from the theme), nine flat greys from `#000000` to `#FFFFFF` in steps of 32 (the last of 31), a colour gradient and a generated pattern (layered radial and conic gradients), all drawn by the page's CSS: no image is bundled and nothing is fetched. The choice joins the URL hash (`#theme=platinum&backdrop=grey4`). The own desktop adds no rule, so it is exactly the theme's; the others replace the stage's background. This is the place to judge a translucent skin against varied content; Aqua and Liquid Glass are not built yet. Scale and appearance controls are still to come.

- **Per-skin provenance in the gallery** (`SkinProvenance`): under each skin's scenes, a list of what it was built from (the capture set or live system and its date), what was measured, what is assumed or only chosen, what is general knowledge (the typefaces) and what is not measured, so the page says how well each skin's claim is grounded. **Every statement is anchored to a phrase in `docs/SkinMeasurements.md`, and a test fails if the document no longer contains it**, so the page cannot keep saying what the document dropped (it caught a wrong phrase of mine on first run). OPENSTEP says 4.2 standing in for 4.0 with no live oracle; Platinum says Mac OS 8.0 re-baselined to a live system; System 7 says 1-bit, with an 8-bit oracle.

- **The gallery's role-by-state matrix** (`GalleryScenes.matrix`): under each skin's scenes, a table of every surface role the theme defines against every state it defines for any role. Each pair the recipes define is one live cell (`data-cell="role/state"`) holding a real element with the class the stylesheet writes for the role, held in the state by the forced classes (or by the attribute the stylesheet really tests: `aria-disabled`, `aria-invalid`, and `aria-selected` for a menu row's highlight). A pair the theme does not define is a visible dash (`data-gap`), so a missing recipe shows (Platinum has no button hover, for one). A state the model has but the emitter writes no CSS for (`activeHover`, `focusHover`, `loading`, `open`, `closed`) is a live cell that says so (`data-written="false"`), not a picture. A role with no web element (`selection`, `menuArrow`) says "no web element". Tests: every (role, state) in the recipes appears exactly once, and no cell exists for a pair the theme does not define.

- **Forced states for the gallery** (`ThemeCSSEmitter.emitForcingStates(_:)`, `Generated/gallery/states/<id>.css` for the three skins): copies of a skin's state rules with `.dt-force-hover`, `.dt-force-active`, `.dt-force-focus` and `.dt-force-disabled` in place of the pseudo-classes, so a pressed or disabled control can be held on screen beside a resting one. A class and a pseudo-class have equal specificity, so a forced rule wins where the real state would; the gallery links the file after the theme's own. The production `ThemeCSSEmitter.emit` is unchanged (no `dt-force-` in any shipped stylesheet). The gallery gains a state control (Rest, Hover, Pressed, Focus, Disabled) that holds every control in the stage in that state, kept in the URL hash (`#theme=platinum&state=active`). Tested: each forced rule is an original rule with the pseudo swapped back, scoped to its theme. `components.css`'s own states are forced too (`ComponentsCSSEmitter.emitForcingStates()`, `Generated/gallery/states/components.css`, linked right after `components.css`), flattened out of its `@media (hover: hover)` block, so the state control works under every theme. Both go through one scanner, `ForcedStates`.

## [0.17.0] - 2026-11-27

The skins gallery's first slices, and the four legacy themes lose their card drop shadow. `Generated/` differs from 0.16.2 in the `0.17.0` stamp, the new `gallery/` files, and the legacy themes (below). Minor bump because the legacy look changed.

### Changed
- **The four legacy themes (`legacy-default`, `legacy-dark`, `legacy-financial`, `legacy-accessible`) have flat cards**: `structure.layout.shadow` is `nil`, so `--shadow` is `none` in their CSS and the `layout.shadow` object is gone from their JSON. It was a soft `0 2px 4px` drop shadow at 10% black copied from the a UI package look; the owner found it an unwanted embossing around cards in the gallery. **Source-visible**: `ChartStyle.shadow` is now `nil` for these themes, so SwiftUI chart cards drawn from them lose the shadow too, and `Theme.legacyDefault` is the environment default. The `shadow` colour stays in each theme's `extras` for a consumer that draws its own. Consumers pinned to an earlier tag are unaffected. Every other theme is unchanged.


### Added
- **The skins gallery, first slice** (`GalleryEmitter`, `GeneratedFormat.gallery`): `Generated/gallery/index.html`, `gallery.css` and `gallery.js`, written by `design-tokens Generated` and golden-tested. One static page that links every theme's stylesheet and `components.css`, a theme switcher (the skins first, then the rest), the choice kept in the URL hash (`#theme=platinum`), and one components scene under the selected theme. The page's chrome is neutral (never themed), every link is relative, the script is plain ES2020 with no modules, and nothing loads from the network, so it opens from `file://` and from any static path. Purely additive: no existing `Generated/` file changed. Not yet in the page: the role-by-state matrix, forced states, composed skin scenes (window, menu, dock), backdrops, scale and appearance controls (later slices of `project/plans/proposals/2026-11-25_SkinsGallery.md`). A SwiftUI gallery is a later companion once SwiftUI emits skins.
- **The gallery's skin scenes** (`GalleryScenes`): for each theme with surfaces, a scene generated from the model: an active and an inactive window (title bar, scroll bars), a menu bar and an open menu (selected, disabled and separator rows), and a dock, each shown only where the theme defines it and its own stylesheet styles the class (System 7 shows a menu bar; OPENSTEP a menu, scroll bars, title bars and a dock; Platinum windows and menus). A test checks every `dt-` class in a skin's scene against that skin's stylesheet. The theme switcher shows the selected skin's scene.

## [0.16.2] - 2026-11-27

A speed fix and one bug fix in the text helper the WebAssembly port introduced. `Generated/` differs from 0.16.1 only in the `0.16.2` it records.

### Changed
- **`replacingAll` scans UTF-8 bytes** instead of restarting a Character-by-Character `starts(with:)` at every index. That scan was 57% of the time to emit Platinum in WebAssembly (87 ms to about 19 ms in a scratch build, a 4.6 times speed-up; 6.8 s on an iPhone before this change). Output is unchanged for every built-in theme, and the wasm output is still byte-identical (`scripts/check-wasm.sh`).

### Fixed
- `replacingAll` matched by Character, so a target of `"\n"` was not found inside `"\r\n"` (one Character in Swift) where Foundation's `replacingOccurrences` finds it. Found by a new test case against Foundation's answer (it failed before the byte-level scan); no built-in theme contains a `\r\n`, so no emitted output changed.

## [0.16.1] - 2026-11-27

Emitters no longer trust a theme's identity strings, so a theme supplied at runtime (DesignTokensWeb accepts custom JSON) cannot break out of a selector, comment or custom-property name. `Generated/` differs from 0.16.0 only in the `0.16.1` it records: every built-in id and name passes unchanged. Source-visible: an id that is not a slug now throws, so a patch bump rather than a silent one.

### Changed
- **An emitter now refuses a theme whose `id` is not a slug**, and neutralises the strings a theme supplies for the place each is written. Source-visible: `ThemeCSSEmitter`, `TumblrEmitter`, `TumblrThemeEmitter`, `ANSIEmitter`, `SlidesEmitter.emitList` and `GTKEmitter.emit` throw `ThemeEmitError.invalidID` for an id that is not 1 to 64 of `a-z 0-9 - _ +`, starting with a letter or digit, with no `--`. Every built-in id and composed ids such as `swiss+princeton` pass; a custom theme or an `AppPalette` whose id has a space, an upper-case letter or a quote now throws where it used to write the id into a selector, a stamp and a comment as it was. This matters because a theme can arrive from outside (DesignTokensWeb takes custom JSON). `Generated/` is byte-identical.
- **Strings a theme supplies are escaped where they are written.** A theme name: control characters, line and paragraph separators and bidirectional controls become spaces everywhere; `*/` and `</` are spaced out in CSS comments; `--` runs and `</` in HTML and XML comments; braces in the Tumblr page (its template engine reads `{Tag}` inside a comment). A named font, in a CSS string (`ThemeCSSEmitter`, `TumblrEmitter`): quote, backslash, braces, angle brackets and controls are CSS-escaped. An extras key, an extra-ramp name and a colour reference to one, in a custom-property name: anything but letters, digits, `-` and `_` is CSS-escaped, the same way where declared and where read. A series name, extras key and font name in the ANSI table, slides list and font scheme: controls become spaces. `GTKEmitter.settings` cannot throw, so it writes id and name as display text. Found by tests that assert the structure of the output (a hostile name leaves a stylesheet with the same rules and declarations as a harmless one), not a particular escape; the first run failed 99 expectations across the sinks.

### Added
- `ThemeIdentity.isValidID(_:)` and `ThemeEmitError`.
- **`ThemeValidator` reports the identity**: an id that is not a slug is a `fail` (`structure`, subject `id`); a name with characters the emitters write as spaces is a `warn` (`structure`, subject `name`). Built-in themes have none, so no ledger changes.

## [0.16.0] - 2026-11-26

The core builds for WebAssembly. No change to any emitted output except the version stamp: `Generated/` differs from 0.15.0 only in the `0.16.0` it records. Minor bump because the package structure changed (the DocC catalogue is no longer declared as a resource) and a build script was added.

### Changed
- **The core links `FoundationEssentials` only, where that module exists** (Linux and WebAssembly; Apple platforms still import `Foundation`, whose SDK does not expose it separately). Full Foundation links the ICU data tables, about 18 MB gzipped, so a WebAssembly build of the core was 19.5 MB gzipped; it is now 4.13 MB gzipped (3.34 MB brotli) with the debug and name sections stripped. Three `NSString`-bridged `String` calls (`replacingOccurrences`, `trimmingCharacters`, `range(of:options:range:)`) and `CharacterSet.controlCharacters` are replaced by standard-library helpers in `TextHelpers.swift`, tested against Foundation's own answers; `pow`, `cbrt` and `atan2` import the C library (`Darwin`, `Glibc` or `WASILibc`) explicitly. Output is unchanged: `Generated/` is byte-identical and the 749 tests pass.
- **The `DesignTokens` target no longer declares its DocC catalogue as a resource.** `.copy("DesignTokens.docc")` made SwiftPM generate a resource accessor that imports full Foundation, which alone linked ICU into any build of the core. The comment saying this toolchain does not classify `.docc` catalogues no longer holds on 6.4: with no declaration the catalogue is found and DocC builds.

### Added
- **`scripts/check-wasm.sh`** builds the core for `wasm32-unknown-wasip1` (swift.org 6.4.3 with its WebAssembly SDK), runs the emitter under Node's WASI for platinum, system7, openstep and swiss and compares the CSS byte for byte with `Generated/themes/`, and fails if the stripped binary exceeds 6 MB gzipped (which means something started needing full Foundation again). Exits 2 if a tool is missing, so a skip is never read as a pass.

## [0.15.0] - 2026-11-24

Skins, platform isolation and the swift-crypto minimum. Source-breaking for `ChromeBlogFetcher` (now in `DesignTokensChrome`), so a minor bump. A package that depends on DesignTokens must allow swift-crypto 5.1.2 or later (the tests use it on Linux).

### Changed
- **Browser floor for the theme files is now Chrome 111, Edge 111, Safari 16.2, Firefox 113** (it was Chrome 96 for the theme files alone; a page linking `components.css` already needed 111). OPENSTEP's dock tile shade is black at 40%, which the emitter writes as `color-mix()`; the BrowserSupport table lists `color-mix()` for themes and components, and the README says so.
- **Platinum is re-baselined to the live 24-bit Mac OS 8.0** (Infinite Mac, 2026-11-19): the first rounds read a 256-colour screenshot, so every Platinum colour had been the nearest 8-bit one. Mapped use by use against the live pixels (same tiles, cell for cell): window and button face `#DDDDDD` to `#E7E7E7`, title bar `#CCCCCC` to `#DADADA`, bevel shade `#AAAAAA` to `#C0C0C0`, the dark shade `#777777` to `#969696` (a new `gray96`, since `muted` is also the secondary text colour), `gray88` `#888888` to `#A5A5A5`, `gray99` to `#B3B3B3`, `grayBB` to `#CDCDCD`, `grayEE` to `#F3F3F3`, `gray22` to `#3F3F3F`, the thumb's `#9999FF`, `#CCCCFF`, `#6666CC` to `#B3B3FF`, `#DADAFF`, `#8787DA` (new `lavenderShade`), the accent and link to `#5454B3`, and the desktop to `#B3B3DA`. The pressed button uses its measured `#666666`, `#777777` and `#878787`. The recipes' structure is unchanged; a rendered button, title bar and scroll track now match the live pixel profiles exactly. The ledger's sequential-ramp finding is 1.24 (was 1.13) against the new body colour. The sequential chart ramp and the series colour are unchanged.
- **swift-crypto requirement is now `from: "5.1.2"`** (was `3.0.0`), the stack-wide minimum. It is used only by the tests, on Linux, but a package that depends on DesignTokens must itself allow swift-crypto 5.1.2 or later. Run `swift package reset` before resolving in a checkout that has a 3.x build.

### Added (skins: surface recipes, wired into themes)
- **Platinum window frame and inactive scroll bar**, measured on a live Mac OS 8.0 (2026-11-20): the frame is a flat five-pixel ring, not a dither (active: black, white, two `#DADADA`, `#B3B3B3` with the light reversed on the bottom and trailing sides and a 1 px black shadow; inactive: `#777777` then four `#E7E7E7` with a `#777777` shadow); an inactive scroll track is outlined `#777777`. Two proposals written, not started: `2026-11-20_AquaSkin.md` and `2026-11-20_LiquidGlassSkin.md`.
- **Platinum's dropdown menu**, held open on a live Mac OS 8.0 (Infinite Mac, 2026-11-19), rendered and compared pixel for pixel: 150 px between black outlines (white inside the top and leading, `#B3B3B3` inside the bottom and trailing, a 1 px `#3F3F3F` shadow), 16 px rows with text 19 px in and 13 px short of the edge, a lit row of `#5454B3` with a `#8787DA` top row and leading column and a `#0000A5` trailing column, disabled rows `#A5A5A5`, and a 6 px separator (a `#A5A5A5` line over a white one, across the edge columns). A lit menu-bar title gets a `#8787DA` row above and a `#0000A5` row below. New: `SurfaceRole.menuBarItem` (a bar title drawn differently from a row; falls back to `menuItem`) and `.menuSeparator`; `MenuMetrics.menuInset`, `.itemInset` and `.separatorHeight` (all optional, absent from the JSON of themes that do not use them); new extras `indigo` (`#0000A5`). Platinum's row height is now 16 (it was 20, a guess).
- **Platinum's pressed scroll bar parts**, held down on a live Mac OS 8.0 (Infinite Mac, 2026-11-19): an arrow collapses to a `#777777` line down its top and leading edges over a `#969696` fill with `#B3B3B3` at the bottom and trailing (black outline and triangle kept), and the thumb and its grip take every tone one step darker down the lavender ramp (`#DADAFF > #B3B3FF > #8787DA > #5454B3`, and `#000077` for the grip's dark rows; new extra `navy`). Drawn by `:active` on `.dt-scrollbar__thumb` (and its grip) and the two arrows, turned for a vertical bar, before the inactive rules so an inactive bar still wins. System 7 and OPENSTEP write none (not measured).
- **Platinum's inactive window**, measured on a live Mac OS 8.0 (Infinite Mac, 2026-11-19): the title bar is flat `#E7E7E7` between `#777777` lines (no white edge, stripes or boxes) with `#878787` title text, and the frame's black becomes `#777777`. It is the `disabled` state of `titleBar` and `window` (`.dt-titlebar[aria-disabled="true"]`); the stripes and boxes follow the bar through `.dt-titlebar[aria-disabled="true"] .dt-titlebar__*` and are painted out in the bar's own colour.
- Live measurement (Infinite Mac, 2026-11-19): **pressed buttons** on System 7.0 (black fill, white label, the outline and stepped corner kept; the default button keeps its 3 px ring and white gap) match what was assumed and are now measured; on Mac OS 8.0 a pressed button is a black outline, `#666666` and `#777777` inside the top and left, `#999999` and `#AAAAAA` inside the bottom and right, a `#888888` fill and white text (the default button's ring unchanged), replacing the assumed inverted bevel; a **highlighted menu title** is the lavender `#5454B3` with white text (new palette extra `highlight`), not black, which was only the "Black & White" highlight setting of the earlier capture. OPENSTEP's pressed state is still assumed (its emulator takes no synthetic input).
- Skin states, a sweep of System 7, Platinum and OPENSTEP: **disabled** (Platinum button flat `#DDDDDD` with a `#888888` outline and text; System 7 keeps the black outline and a `#808080` label, new palette extra `dim`; menu titles and rows dimmed on all three; fields dimmed) and Platinum's **inactive scroll bar** (flat `#EEEEEE` in its black outline, bevel-less arrows with `#888888` triangles and a `#555555` side toward the track; selected by `aria-disabled="true"` on `.dt-scrollbar`, turned for a vertical bar) are measured from the Open dialogs of the Mac OS 8.0 and System 7.0 captures, and the Platinum bar is pixel-exact in Chrome; **focus** rings (two pixels outside the control: black on System 7 and OPENSTEP, the accent on Platinum) are chosen, since none of the three drew one. New `PlatinumTheme` extra `gray55`.
- Skin rules now cover `aria-disabled="true"` as well as `:disabled`, and take over from `components.css` where it would draw on top of a recipe: a skin's disabled control is no longer dimmed to half opacity as well, a skin's focus ring replaces the components outline, and a skin's buttons lose the hover and pressed outline the original platforms never drew.
- OPENSTEP dock labels and icons: the label strip (`dockLabel`, `DockMetrics.labelHeight`/`labelInset`, `.dt-dock__label`: a black strip 11 px tall, 1 px below the tile's top, its first row black at 76%, white 9 px text; matches the capture except for one row where a labelled tile in the capture has no white highlight) and `Theme.icons` (`IconSet`, `Icon`, `IconEmitter`, new `icons` format): thirteen **original** vector drawings in the look of the 4.2 dock (application, calendar, clock, console, disk, document, edit, folder, home, library, mail, preferences, recycler) on a 56-unit grid, shaded with gradients, black outlines and white and dark bevel edges, and showing the subjects the dock does (a cottage with a tree, a monitor, the green recycling arrows, a stack of letters, a shelf of books, a pencil on a page, an LCD above a calendar page); written to `themes/openstep.icons/<name>.svg`. They are not traced from NeXT's artwork and no pixel is read from a capture, and being vectors they are as sharp at 2x and 3x as at 1x.
- OPENSTEP finishing: the submenu arrow (`menuArrow`, a 7 x 7 tile with a `hover` variant for the lit row; `.dt-menu__arrow`, pixel-exact against the capture), disabled states (`#555555` text on the same bevel, for buttons and for menu rows as `[aria-disabled="true"]`), and the dock tile (`Theme.dock`/`DockMetrics`, role `dockTile`, `.dt-dock__tile`: 64 px, a fitted `#ACACB9` to `#555565` diagonal gradient, a two-row white highlight and a black line with a dark shade at the bottom and right; the shade is black at 40%, and the labels above tiles are not drawn). `MenuMetrics.arrowInset` is new, default 0.
- Menus for System 7, Platinum and OPENSTEP (web): `Theme.menus` (`MenuMetrics`: bar height and inset, row and title height, padding, menu width; absent writes no key); surface roles `menuBar`, `menu`, `menuTitle`, `menuItem` (the `hover` state is the highlighted one, `aria-selected="true"`); web contract `.dt-menubar` with `.dt-menubar__item` titles, and `.dt-menu` with `.dt-menu__title` and `.dt-menu__item` rows. Measured from the System 7.0, Mac OS 8.0 and OPENSTEP 4.2 desktop captures and checked in headless Chrome at 1x (every edge, fill and row height matches; only text differs). The desktop fill was already a role for all three skins. GTK leaves menus to GTK. Not measured: open Platinum/System 7 menus, disabled rows, OPENSTEP submenu arrows and the dock.
- Scroll bars for Platinum and OPENSTEP (web): `Theme.scrollBar` (`ScrollBarMetrics`: thickness, arrow length, `ScrollArrowPlacement` bothEnds or together, inset, gap); surface roles `scrollBar`, `scrollTrack`, `scrollThumb`, `scrollGrip`, `scrollArrowStart`, `scrollArrowEnd`, authored for a horizontal bar and turned about the diagonal (`Edges`, `PatternSpec`, `SurfaceRecipe` `transposed`) for `data-orientation="vertical"`. Markup: `.dt-scrollbar` > `__arrow--start`, `__track` > `__thumb` > `__grip`, `__arrow--end`. Platinum read off the live Mac OS 8.0 Appearance bar, OPENSTEP off the 4.2 file viewer scroller; rendered in Chrome at 1x they match the captures except the Platinum grip (one column off, centring) and thumb corner pixels, OPENSTEP's knob (about two rows off) and the capture's bottom line. A vertical Platinum bar and every pressed/disabled state are assumed, not measured.
- Skin monospace role: `Structure.monospace` (optional `TextSpec`; absent writes no key). System 7 and Platinum name Monaco 9, then Menlo; OPENSTEP names Ohlfs 12, then Courier; each ends on the system monospace. The web CSS writes `--font-mono` from it plus `--type-mono-size`, `--type-mono-line` and `--type-mono-weight`; GTK gets a `.monospace` rule. Faces and sizes are general knowledge, not measured from captures. Nothing is bundled.
- Skin type: System 7, Platinum and OPENSTEP interface roles are now sentence case with no letter-spacing (they had inherited the modern label style's capitals and 0.08em tracking). Faces are named first and fall back to the machine's own: Chicago, Geneva (System 7); Charcoal, Geneva (Platinum); Helvetica (OPENSTEP); then the system sans. Nothing is bundled. Geneva and Helvetica ship with macOS; Chicago and Charcoal are used where installed.
- **`Theme.openstep`** (`openstep`, "OPENSTEP 4.2"), registered: flat `#AAAAAA`, a one-pixel white highlight and a `#000000 #555555` shadow, square corners, 27 px controls, a white sunken field, a `#555577` desktop, a black title bar with the miniaturize button at the left and the close button at the right (`windowControls` leading `minimize`, trailing `close`; GTK layout `minimize:close`), each button pixel for pixel from the Font Panel. Button and title bar match the captures in headless Chrome apart from label text. Default buttons have no ring (they carry a return arrow). **Chosen, not measured:** pressed (inverted), disabled, focus, the typeface (Helvetica). The ledger records the slate series' low chroma and the `#555555`-on-`#AAAAAA` secondary ink (3.21:1). Not yet authentic: the field's height (21 px measured, drawn at the 27 px control height). `Edges.stacking` / `EdgeStacking` (`topLeadingFirst`, default; `bottomTrailingFirst`) says which pair of sides owns a corner pixel; OPENSTEP's dark edges own the top-right and bottom-left corners. Title bar boxes take their tile's size, and the title is bold.
- Platinum's title bar: new surface roles `titleBar`, `titleStripes` and `windowBox`, `WindowControls.titleBar` (`TitleBarMetrics`: height, insets, box size, gap, stripe height) and web layout rules (`.dt-titlebar`, `__box--close|minimize|zoom`, `__stripes`, `__title`) whose `order` follows the theme's `windowControls`, so one markup serves every skin. Measured from the Mac OS 8.0 Appearance window: the frame, the `#CCCCCC` bar, the `#FFFFFF`/`#777777` stripes and the 13 x 13 close box, pixel for pixel in the box tile; headless Chrome matches the capture apart from the title text, the right box's glyph, a one-pixel stripe-end offset and a few frame-corner pixels. The windowshade (minimize) box has its own role, `windowBoxMinimize`: the bevel crossed by two `#222222` lines (rows 5 and 7), zero pixel differences against the capture's right box. The zoom box has `windowBoxZoom`: the bevel crossed by one line (row 5), also exact against the capture's About window, which shows the two right-hand boxes 3 px apart (`TitleBarMetrics.boxGap`; the second control on a side is pulled in by the difference from `gap`). Close, zoom and windowshade all match the capture with 0 differing pixels. System 7's title bar is not drawn yet. `gap` now counts as a themes feature in `BrowserSupport`.
- `Theme.windowControls: WindowControls?` (optional in JSON, absent writes no key): where a platform puts the title bar's close, minimize and zoom controls, leading and trailing, outermost first. System 7: close at the leading edge, zoom at the trailing edge. Platinum: close leading; zoom then windowshade trailing (read off the Mac OS 8.0 captures, whose Appearance window shows the close box at the left and the windowshade box at the right). The GTK generator writes `themes/<id>.gtk-settings.ini` with `gtk-decoration-layout` (`close:maximize`, `close:maximize,minimize`) for such themes. Only the placement is modelled; the title bar's own look (stripes, box drawings) is not drawn yet, and libadwaita applications need the same value in GNOME's `button-layout` key.
- The Platinum theme (`Theme.platinum`, Mac OS 8): the measured two-pixel bevel, the three-pixel default-button frame, 20 px controls, lavender accent and selection, Charcoal/Geneva type, light only; pressed and disabled are chosen, not measured. The generated CSS reproduces the capture's button column and row pixel for pixel. `SurfaceSet.defaultRingExtra`: a default button's ring sits outside the button, so the web and GTK emitters now grow its box by the ring (this also corrects System 7, whose ring had been drawn inside the box). GTK stacks `box-shadow` the other way round, so the GTK emitter lists a recipe's stripes deepest first.
- `GTKEmitter` and the `gtk` format: `themes/<id>.gtk.css` (and `<id>.gtk-dark.css` for a theme with a dark appearance), a stylesheet for GTK 3 and 4 and libadwaita. It writes the libadwaita and plain-GTK named colours from the palette, the window, selection and title-bar rules, and, for a theme with surfaces, `button`, `button.default`, `entry` and `.card` rules from the recipes (state by state; a fixed control height becomes `min-height`). Colours are literal and pattern images and blurs are left out, because GTK reads none of them. Checked against GTK 4.22 and 3.24 on Ubuntu 26.04 with `scripts/gtk-render.py` (loads a stylesheet into a real window, prints CSS parse errors, writes a PNG): no parse errors for System 7.
- `LayoutSpec.controlHeight` (optional, default none = the 44 px touch floor) and System 7 type roles. A theme that sets a height writes `--control-height` and `--control-pad-y` ((height - body line) / 2); `components.css` reads both with the old values as fallbacks, so every other theme is unchanged. System 7 sets 20 px (measured; under WCAG 2.2's 24 px minimum target, recorded in the theme's comment because the ledger covers colour only) and Chicago/Geneva 12 px UI text.
- `scripts/check-linux.sh [host]`: copies the tree to a Linux host over ssh and runs `swift build` and `swift test` there in a login shell; an unreachable host exits 2, never 0.
- `Theme.surfaces: SurfaceSet?` (optional in JSON; absent means `nil` and writes no key, so every existing theme's JSON is byte-identical). A surface that names a colour the theme lacks, or has an invalid width, pattern or fractional edge on a pixel-snapped skin, is refused when the theme is encoded or decoded. `SurfaceSet` is written as objects keyed by role then state (a dictionary with enum keys would encode as an order-unstable array and break the canonical form).
- `ThemeCSSEmitter` writes a theme's recipes as scoped rules (`[data-theme-name="x"] .dt-button`, `:not(:disabled):hover`, `:not(:disabled):active`, `:focus-visible`, `:disabled`, `[aria-invalid="true"]`), removes the component's own border, and draws pattern tiles in literal light-appearance colours (an image cannot read custom properties). New role `SurfaceRole.desktop` styles the themed element itself.
- **`Theme.system7`** (`system7`, "System 7 (1-bit)"), registered: black on white, light only, 1 px outlines, a 2 x 2 checkerboard desktop, inverted pressed state, `ScalePolicy.integer`. Checked in headless Chrome at 1x: the checkerboard alternates every pixel, the window and button outlines are one pixel, the default button is outline, one white pixel, outline. Measured from screenshots: the colours, the outline, the checkerboard. **Chosen, not measured:** button radius 4, the default ring, the pressed state, the Chicago typeface. Its ledger records three findings of a one-series black palette. The earlier "Surface recipes" entries below are part of the same work.
- `BrowserSupport`: `image-rendering: pixelated` now also appears in theme files.

### Added (surface recipes)
- `SurfaceRecipe`, `SurfaceLayer`, `Edges`/`EdgeStep`, `PatternSpec`, `GradientSpec`/`GradientStop`, `ShadowLayer`, `CornerRadius`, `SurfaceRole`, `ComponentState`, `SurfaceSet`: a toolkit-neutral description of how one control looks, built to express System 7, Mac OS 8 Platinum, OPENSTEP, Aqua and a Liquid Glass approximation (`project/plans/proposals/2026-11-17_SkinsSpike.md`). Edges are ordered per-side pixel stripes, so a Platinum bevel (`000000, DDDDDD, FFFFFF` top and leading; `000000, 777777, AAAAAA` bottom and trailing) and an OPENSTEP bevel (`FFFFFF`; `000000, 555555`) are expressible; gradients allow equal stop positions (Aqua's hard step); patterns are literal pixel cells (System 7's checkerboard).
- `SurfaceCSS.declarations(for:resolve:)`: the CSS for a recipe (edge stripes as `inset` box-shadows). Tested by painting the emitted shadow list the way CSS defines it and comparing with the rows measured from period screenshots (`docs/SkinMeasurements.md`); breaking the bottom-edge direction fails three tests.
- `ScalePolicy` (`free`, `integer`) on every recipe: a pixel skin asks for whole scales (1x, 2x, 3x) and nearest-neighbour sampling instead of blurring at 1.25x or 1.5x; `effectiveScale(for:)` snaps a request, never below 1, and treats a non-finite scale as 1. Units are logical (CSS) pixels, not device pixels.
- Nothing emits these yet: no `Theme` field carries a `SurfaceSet`, so every generated file is unchanged.

Branch `feature/platform-isolation` from `main` (`7cc3266`). `DesignTokens.version` is unchanged, so nothing in `Generated/` changes.

### Fixed
- **`DesignTokensChrome` did not build on Linux.** glibc declares `posix_spawn_file_actions_t` as a struct to initialise in place, where Darwin's is a pointer; the code assumed the Darwin shape. Found by the first Linux build ever run (Ubuntu 26.04, Swift 6.4.2, `scripts/check-linux.sh`). `swift build` now passes there. The test target hit the same type in its process helper, and three test files imported `CryptoKit`, which Linux lacks: they now fall back to `swift-crypto` (a Linux-only test dependency, `#if canImport(CryptoKit)`). On Ubuntu 26.04 the test runner also needs `-Xlinker --allow-shlib-undefined` (libXCTest links libFoundationXML, which wants versioned libxml2 symbols that libxml2 2.15 does not export; `scripts/check-linux.sh` passes it). All 487 + 8 tests pass on Linux, the Slides XML tests included.
- **`DesignTokens` did not build for tvOS** (and, as measured afterwards, not for watchOS). `Emitters/BoundedProcess.swift` called `posix_spawn_file_actions_*`, which tvOS marks unavailable. Measured: `xcodebuild -scheme DesignTokensSwiftUI -destination 'generic/platform=tvOS Simulator'` failed with four `posix_spawn` errors in the core. The code moved to its own target (below).
- **`DesignTokensSwiftUI` did not build for tvOS.** Four more sites, none of which showed until the core built: `scrollContentBackground` (no such modifier on tvOS; `swissTableStyle()` returns the view unchanged there), `UIPasteboard` (none on tvOS), and `UIFont.TextStyle.largeTitle` (tvOS has none; `.largeTitle` maps to `title1`).

### Changed
- **New target `DesignTokensChrome`** holds `BoundedProcess` and `ChromeBlogFetcher` (with `ChromeFetchError`), the package's only child-process code. Its sources are wrapped in `#if os(macOS) || os(Linux)`, so the target is empty where `posix_spawn` is unavailable. It is not a product; the `design-tokens` executable depends on it. `BlogFetching`, `BlogChecker` and `TumblrCommand` stay in `DesignTokens` and take the fetcher as a parameter, so the core still reads the blog only through the protocol.
- **Source-breaking, no known caller:** `ChromeBlogFetcher` and `ChromeFetchError` are no longer in module `DesignTokens`; a caller adds `import DesignTokensChrome`. A search of every Swift package and the two sites under `Development/Swift` found none outside this repository.

### Added
- `SwissTableCopy.isSupported`: false on tvOS and watchOS, which have no pasteboard; the table's Copy command is not offered there and `write(_:)` does nothing.
- `scripts/check-platforms.sh`: builds `DesignTokens` and `DesignTokensSwiftUI` for macOS, iOS, tvOS, visionOS and watchOS; a missing SDK is SKIPPED with exit 2, never a pass.

### Not verified
- **watchOS: built, not run, and the Swiss table and menu control are degraded there.** With the runtime installed, `DesignTokensSwiftUI` failed on 17 sites: `Menu` (the segmented control's menu becomes a `Picker`; the table's sort menu becomes a stack of buttons), `onKeyPress` (the table's arrow-key and command-C behaviour is absent: no keyboard), and `UIColor(dynamicProvider:)` (`Adaptive.dynamicColor` resolves the dark slot, the one a watch draws). `DesignTokens` itself was clean after the `posix_spawn` move.
- tvOS was built, not run: no test ran on a tvOS simulator, and the tvOS appearance of the Swiss components was not looked at.

### Tests
463 core (471 before, minus 8 that moved), 8 in the new `DesignTokensChromeTests` (the 5 `BoundedProcessTests` and 3 Chrome-fetcher tests, unchanged), 134 SwiftUI (133 plus `copyIsSupportedWhereAPasteboardExists`). Red first: the tvOS build failed on `scripts/check-platforms.sh tvOS`; it passes for macOS, iOS, tvOS and visionOS.

## [0.14.0] - 2026-11-11

Branch `feature/components-0.14.0` from 0.13.0 (`cd0bc3e`). `DesignTokens.version` is 0.14.0; every file in `Generated/` differs from 0.13.0 in that header version, and `components.css` in the rules below. Evidence: the four gaps the Vault adoption of 0.13.0 reported (`Tools/a vault service/project/summaries/2026-11-11_web_ui_design_tokens.md`), each reproduced and checked in headless Chrome.

**Version choice: 0.14.0, not 0.13.1.** Two changes are source-breaking for markup (below): the `dt-list--columns` layout model changes from a grid to CSS columns, and `.dt-nav__item` changes from `display: block` to `display: flex`. The package is `0.x`, where the convention in this CHANGELOG is that a breaking change moves the minor version; a patch release would hide it.

### Fixed
- **`dt-list--columns` showed a doubled rule between rows.** Each item carried a top and a bottom hairline, so adjacent rows drew two. The list now carries the top rule and each item only a bottom rule: one rule between rows, one above the first row and one below the last of each column.
- **`dt-list--columns` flowed across rows** (left to right), so a count-sorted list read across, not down. It is now CSS multi-column layout (`column-width` of 80 base units, `column-gap` of twice the gutter) and `break-inside: avoid` on the item: the browser balances the columns and the order reads down each. CSS columns were chosen over `grid-auto-flow: column` because the grid needs the row count (a number the stylesheet cannot know, or a custom property the stylesheet may not declare), whereas columns balance by themselves. One column under 600 px (`column-width: auto`).
- **No gap between consecutive `dt-nav` groups.** `.dt-nav + .dt-nav`, `.dt-nav + .dt-nav__heading` and `.dt-nav__item + .dt-nav__heading` get a top margin of 6 base units (24 px), so the group can be a sibling `dt-nav` or a second heading inside one.

### Added
- **`dt-nav__count`**: a trailing count inside a `dt-nav__item`, pushed to the end (`margin-inline-start: auto`), tabular figures, `--secondary-ink`, and set in the caption role, so it differs in size and weight as well as colour. The current item's weight does not bold it; under increased contrast it is ink. In the collapsed (under 600 px) navigation row it follows the name with a gap. `.dt-nav__item` is now a flex row with `gap` and `justify-content: space-between` to carry it.
- `BrowserSupport` gains "Multi-column layout (column-width, column-gap, break-inside)": Chrome 50, Edge 12, Safari 10, Firefox 65 (`break-inside` is the latest; `column-width` is Chrome 50, Edge 12, Safari 9, Firefox 50; numbers from `@mdn/browser-compat-data` 8.1.8, read for this release). **The page floor is unchanged** (Chrome 111, Edge 111, Safari 16.2, Firefox 113).

### Checked and not changed: two `dt-actions` buttons wrapping in Console (a host application)
Reproduced in Chrome at 1200 px with the theme's own 3-column card grid: a card is 373 px wide, 331 px inside its padding; the Console buttons ('Snooze machine', 'Request report') are 172 px each in the monospace stack, 16 px gap, 360 px needed, so the second wraps. In Swiss the same buttons are 161 and 150 px and fit in one row. This is the content and the theme's font, not a component defect: `dt-actions` is a wrapping row by design (it wraps instead of overflowing, with the row gap, and the wrapped layout is clean and has no horizontal overflow). Reducing the button padding or the font to make this one pair fit would change every button in every theme. The page can use shorter labels, make the cards wider (a larger `--card-min` or fewer columns), or accept the wrap. a host application was not touched.

### Not verified
Safari and Firefox (the compatibility data is the source; CSS columns and `break-inside: avoid` on flex items are long-standing, but no run). Increased contrast, forced colours and keyboard focus on `dt-nav__item` with a count were not driven in a browser for this release; the rules are tested as text. The Swiss dark 390 px screenshot was produced and not looked at. A very long item name in a column list was not tried.

### Tests
471 core (was 463: +9 in `ComponentsListNavTests`, -1 replaced grid test in `ComponentsGapsTests`) and 133 SwiftUI (unchanged). Red first: 9 tests, 21 issues, before the CSS changed. The Tumblr stamp content hash is unchanged (`fnv1a64:2ed110c5ede4c434`); only the version in its stamp lines moved.

### Source-breaking
- `dt-list--columns` is no longer a grid: `grid-template-columns` and `grid-auto-flow` on it, or a child's `grid-column`, no longer apply; items must not rely on being grid items (rows are now balanced down columns).
- `.dt-nav__item` is `display: flex`, not `block`: an item whose children were inline (a name and an inline element) now lays them out as flex items; wrap the name in one element when that matters.
- A local margin between nav groups (for example Vault's `.dt-nav + .dt-nav__heading`) is now redundant and doubles the gap.

## [0.13.0] - 2026-11-11

Branch `feature/components-0.13.0` from 0.12.0 (`1bfbdac`). `DesignTokens.version` is 0.13.0; every file in `Generated/` differs from 0.12.0 in that header version, and `components.css` in the rules below. Proposals: `project/plans/proposals/2026-11-10_WebComponentsAndThemeSwitch.md`, `2026-11-10_SwissComponents.md`. Evidence: the Vault adoption's gaps, and a pass that drove the 0.12.0 components in headless Chrome over the DevTools protocol (`prefers-contrast`, `forced-colors`, `prefers-reduced-motion`, `prefers-color-scheme` through `Emulation.setEmulatedMedia`; `:hover`, `:focus-visible`, `:active` through `CSS.forcePseudoState`; Tab through `Input.dispatchKeyEvent`), which until then had only static screenshots of the default state.

### Fixed (defects found by driving 0.12.0 in a browser)
- **Hover and press showed nothing** on buttons, segmented options, links, form controls and sortable headers. Hover is now `@media (hover: hover)` only (a touch screen keeps no hover state) and is an inner outline in the current colour (a button, a segmented option), a darker border (a field), a thicker underline (a link), an underline (a sortable header, a nav item). It never changes a fill under text, so the words keep their contrast, and being an outline it survives forced colours. `:active` is a heavier inner outline. A disabled button gets neither.
- **The focus ring was cut off** inside the segmented control and on a sortable table header (`overflow: hidden` on the parent clipped a ring drawn outside the control); the ring is drawn inside the control there. Real Tab-key focus, measured: a 2 px solid ink ring in light and dark.
- **An invalid control looked normal.** `aria-invalid="true"` on `dt-input`, `dt-select` and `dt-textarea` is a heavier border in `--negative` (a shape as well as a colour, so it survives forced colours). A disabled control is dimmed with `not-allowed`.
- **Forced colours** (`forced-colors: active`): the selected segmented option and the selected table row were indistinguishable from the others (the ink fill and the tint are overridden, and a `box-shadow` is removed). A selected option now has a check glyph and a heavier underline, a selected row a `Highlight` outline, and the primary button a heavier border. (A `Highlight` fill on the option was tried first: Chrome drew a text backplate over it and hid the label, so it is not used; `forced-color-adjust` is not used either, since Safari does not implement it.)
- **Increased contrast**: the primary button's `on-accent` text on the darker increased-contrast accent measured 4.12:1 in light (under 4.5). Under `prefers-contrast: more` the primary button is the ink on the page colour (17.96 light, 16.85 dark). The cause is in the theme (Swiss keeps `on-accent` while darkening `accent`), recorded here and not changed.
- Motion: confirmed, not changed. Transitions are colour-only, inside `prefers-reduced-motion: no-preference`; measured `0s` under `reduce`. A test now holds every `transition` to that query and forbids animation.

### Added
- **Page shell**: `dt-shell` (grid: a navigation column of 56 base units and a main column; under 600 px one column and a wrapped navigation row), `dt-shell__nav` (sticky), `dt-shell__main`, `dt-nav`, `dt-nav__heading` (the label role), `dt-nav__item` (`aria-current` is a heavier edge and weight, not colour alone).
- **Prose**: `dt-prose` styles unclassed rendered Markdown: `h1` to `h6`, `p`, `ul`/`ol`/`li`, `blockquote`, `code` (the theme's `--font-mono`), `pre` (scrolls horizontally), `table` (hairline header, tabular numerals), `hr`, `a`, `mark`, `img` (`max-inline-size: 100%`).
- **Mark**: `mark` and `dt-mark`. The palette has no highlight role, so the tint is derived from `accent` with `color-mix()` (32% over the background; 45% with an ink outline under increased contrast; a `Highlight` outline and underline under forced colours). Measured text contrast: 13.87 light, 9.01 dark, 9.58 and 6.08 under increased contrast, 7.13 Console.
- **Items**: `dt-item--meta` with `dt-item__main` and `dt-item__meta` (a trailing count or meta, one line, tabular numerals); `dt-list--columns` (auto-fit columns of 80 base units, one column under 600 px).
- **Banner** holds text, paragraphs and links: the glyph is absolutely positioned in the start padding instead of the banner being a flex line (which made each text node and inline element its own flex item).
- **`[hidden]`** is `display: none !important`.
- `BrowserSupport.Breakpoints.narrowMediaQuery` (`(max-width: 600px)`), and the documentation that the breakpoint cannot be a custom property; a test holds it to the emitted CSS. The browser table gains `@media (forced-colors)` (Safari 16), `@media (hover: hover)`, `position: sticky`, `inset-inline-start`/`inset-block-start`, and `text-decoration-thickness` (now also listed for `tumblr`, which already used it). The page floor is unchanged: Chrome 111, Edge 111, Safari 16.2, Firefox 113. Numbers from `@mdn/browser-compat-data` 8.1.8.
- `Theme.swiss` and the other nine registered themes were already `public` (they are declared in `public extension Theme`, so their members are public by default); a test file that imports `DesignTokens` without `@testable` now holds that, since the Vault adoption reported it as unavailable.

### Added for the a host application adoption (`project/summaries/2026-11-11_design-tokens-web.md` in that repository; each was a local rule in its `hostapp.css`)
- **Meter**: `dt-meter` (a row), `dt-meter__track` (put `role="meter"`, `aria-valuenow`, `aria-valuemin`, `aria-valuemax` and `aria-label` on it), `dt-meter__fill` (width as an inline `inline-size` percentage; a stylesheet may not declare a property of its own, so the value is not a custom property), `dt-meter__figure` (the percentage, tabular). Tones `dt-meter--success`, `--caution`, `--warning`, `--destructive`, `--neutral` (the chip and banner vocabulary; a host application's `ok` is `success`), each with the tone's glyph before the figure so the status is not colour alone. Under forced colours the fill is `Highlight` and the track has an edge (a first version lost to the tone rules on specificity and the fill vanished, seen in Chrome); under increased contrast the track edge is ink.
- **Page header**: `dt-header` on the theme's 12-column grid, `dt-header__title` (columns 1 to 8: the title and `dt-header__nav`, a wrapping row of links), `dt-header__aside` (columns 9 to 12, right aligned) with `dt-header__session`; one column, start aligned, under 600 px.
- **Chip wraps by default** (`white-space: normal`, `overflow-wrap: anywhere`, `max-inline-size: 100%`); `dt-chip--nowrap` keeps a short label on one line. The glyph is baseline-aligned with the first line.
- **`dt-checkline` wraps** a long label (the box is `flex: none` and top aligned).
- **`dt-stat__figure` is `nowrap`**; the figure and unit pattern is `13<span class="dt-stat__unit">d</span> 15<span class="dt-stat__unit">h</span>`.
- **Auto width**: `dt-input--auto`, `dt-select--auto`, `dt-textarea--auto`. **Forms**: `dt-form` (a stack), `dt-form--inline` (a wrapping row, bottom aligned).
- **Disclosure**: `dt-disclosure` on a `<details>`, `dt-disclosure__summary`, `dt-disclosure__count`, `dt-disclosure__body`, `dt-disclosure--scroll` (the body is at most 40 base units tall and scrolls; give it `tabindex="0"` so a keyboard can scroll it, and it shows a focus ring). The native marker is kept (styling it needs a vendor-prefixed pseudo-element for Safari).
- **Plate**: `dt-plate` (`color-scheme: light; background: Canvas`, ink as `CanvasText`, a hairline edge; for a QR code in a dark theme) and `dt-plate--pixelated`. Adds `image-rendering: pixelated` (Chrome 41, Edge 79, Safari 10, Firefox 93) to the browser table and lists `color-scheme` for `components`; the floor is unchanged.
- **Banner body**: `dt-banner__head` (text and chips on a wrapping line) and `dt-banner__actions` (a wrapping row of controls).
- **Long values**: `dt-long` (wrap anywhere) and `dt-long--truncate` (an ellipsis; put the full text in a `title`; use it on a block or a flex item, not a table cell).
- `[hidden]` verified on `dt-card` (the card sets `display: flex`): a hidden card in a `dt-cards` grid is `display: none` in Chrome, light, dark, Console, 1200 and 390 px, and a test requires `[hidden]` to be the only `!important` in the file.

### Not done
Stale indicators (a status word with an age), the dense chip list beyond the wrapping chip and the disclosure, and a toolbar beyond the header's session row. The stylesheet is blocks of one component each, so each can be added beside its siblings.

### Not verified
The new pieces' states were driven the same way (hover and keyboard focus on the disclosure summary, its scrolling body and the banner actions; forced colours; increased contrast; light, dark, Console, 1200 and 390 px; no horizontal overflow measured at either width); reduced motion needs nothing there, since none adds a transition. Safari and Firefox (the compatibility data is the source, as in 0.12.0). `forced-colors` and `prefers-contrast` were emulated with Chrome's `Emulation.setEmulatedMedia`, not set in an operating system; Chrome's forced-colours palette in headless mode is the emulation's. Windows High Contrast themes other than the emulated one were not seen. `Emulation` screenshots with `captureBeyondViewport` did not apply forced colours, so those were taken at viewport size.

### Tests
463 core (was 431) and 133 SwiftUI (unchanged). New: `ComponentsInteractionTests` (hover only under `hover: hover` and contrast-neutral, active, disabled inert, focus rings inside clipping parents, invalid and disabled, forced-colour rules, increased-contrast primary, every transition inside `no-preference`), `ComponentsGapsTests` (shell, nav, prose, mark, item meta, columns, banner, `[hidden]`, one breakpoint value, the documented query string), `PublicSurfaceTests` (every theme public, without `@testable`), `ComponentsFleetGapsTests` (12 tests: meter, header, chip, checkline, figure, forms, disclosure, hidden card, plate, banner body, long values). The Tumblr stamp content hash is unchanged (`fnv1a64:2ed110c5ede4c434`); only the version in its stamp lines moved.

### Source-breaking
- None in the API. `.dt-banner` is no longer `display: flex`; markup that relied on a banner's children being flex items (for example a trailing action pushed to the end) will lay out differently.

## [0.12.0] - 2026-11-10

Branch `feature/console-theme-components-0.12.0` from 0.11.2. Proposal: `project/plans/proposals/2026-11-10_WebComponentsAndThemeSwitch.md`. `DesignTokens.version` is 0.12.0; every file in `Generated/` differs from 0.11.2 in that header version, and the new files are listed below.

### Added
- **`CardChrome` (`ruled` | `bordered`) on `LayoutSpec`**, a property of the theme. A collection of entity summaries is an equal-height grid of cards in every theme, and this is what the theme changes: `ruled` (Swiss) is flat, no border, no fill, the section rule in ink across the top (the `SwissCard` with `.borderless` and `SwissEqualGrid` of the SwiftUI set); `bordered` (Console) is a hairline-bordered surface with the container radius. Emitted to CSS as `--card-chrome` and the properties derived from it (`--card-surface`, `--card-top-rule`, `--card-top-color`, `--card-min`, `--card-gap`), written to the theme JSON, and decoded as `ruled` when the key is absent so older JSON still loads. Swiss and every earlier theme are `ruled`. (An earlier draft of this release had a `listStyle` of `rows` or `cards`, with Swiss as rows; that rendered a machine's facts one per line across the full width, which is not the approved Swiss design, so it was replaced before release. Plain lists are rows in every theme and read no theme property.)
- **The `console` theme ("Console")**, registered last in `Theme.all`: the look of the a host application web page as a theme of its own. Fixed dark, navy (`#1A1A2E` page, `#16213E` card, `#0F3460` rule, `#0A0A1A` inset), cards, 1 px card border, radii 8 and 4 (3 for bars), the stack `SF Mono, Menlo, Consolas, monospace` on every text role (expressed with the existing `FontFamilyRef.named`, no model change). The palette is the page's own values, not mapped onto Swiss; where the page has no value (the series beyond its four hues, the `alert` orange, both ramps) the choice is documented in `ThemeConsole.swift`. Its ledger is the validator's measurement, not hand-written: all eight series sit above the dark lightness band (they are the Tailwind 400 shades), and green and orange are 7.1 apart under colour-vision simulation against a floor of 8. The status roles, the link, the accent and both ramps pass. The palette is navy, not the green-on-black the name may suggest.
- **`components.css`** (`ComponentsCSSEmitter`; `design-tokens emit --components`, also in `emit --all`; `Generated/components.css`): the portfolio-wide web counterpart of the SwiftUI Swiss components. Classes are prefixed `dt-`; the file reads only theme custom properties, names no theme and writes no colour, font or radius. One markup, two looks: a `dt-cards` grid of `dt-card`s is equal-height cards (three across a 1200 px page, one on a phone), flat with a top rule under Swiss and bordered surfaces under Console; inside a card `dt-stats` sets two or three facts as a small capital label over a large tabular figure, the number as the hero. Components: page and type roles, section and rules, key and value, table (selectable rows, sort glyph, stacks to labelled cards below 600 px), plain list (rows in every theme), card grid and stats, chip and banner (five tones, a glyph per tone), segmented control, buttons, form controls, 12-column grid. `prefers-contrast: more`, `:focus-visible` and `prefers-reduced-motion` are handled. Departures from the SwiftUI set are in `ComponentsCSSEmitter`'s documentation (a banner is a tinted surface, since CSS cannot measure which text colour reads better).
- `GeneratedFormat.components`; `--components` on the CLI.

- **`BrowserSupport`**: every modern CSS feature the emitted CSS uses, with the first Chrome, Edge, Safari and Firefox version that ships it and where it is used (`themes`, `components`, `tumblr`), and the breakpoints (`BrowserSupport.Breakpoints`). **The floor for a page that links a theme and `components.css` is Chrome 111, Edge 111, Safari 16.2, Firefox 113** (set by `color-mix()`; container queries are one release behind); the theme files alone need Chrome 96, Safari 14.1, Firefox 101; the Tumblr block needs Firefox 121 (`:has()`). **No fallbacks are provided.** Numbers are from `@mdn/browser-compat-data` 8.1.8 (read 2026-11-10), cross-checked against MDN's Baseline dates for `color-mix()` and `@container`; none are from memory. The table is in the README ("Browser support"), the generated header of `components.css`, and the DocC overview. Breakpoints: 600 px (table stack, grid collapse), 30 rem (key and value container query), 88 base units = 352 px (card minimum width), and the Tumblr block's 960 and 720 px.
- `dt-actions` and `dt-checkline`: a row of buttons and a check that wraps instead of overflowing.

### Fixed (during review of the branch)
- In the stacked table the selected row drew a lighter inner box inside its block (the cell tint on top of the row tint); the cells are transparent there now.

### Tests
431 core (was 400) and 133 SwiftUI (unchanged); quality gate 0 errors, 0 warnings. New tests hold each feature in the table to the CSS it is listed for (and to none other), forbid features not in the table, pin the floor, and fail if the README table, the `components.css` header or the breakpoint values disagree with the emitted CSS. The Tumblr stamp's content hash is unchanged (`fnv1a64:2ed110c5ede4c434`); only the version in its stamp lines moved. Drift check (`design-token-drift`) on a fixture page using `components.css` and both themes: 3 CSS/HTML files read, 58 tokens loaded, 0 findings; the same run fails on a planted off-token hex.

### Source-breaking
- `LayoutSpec` gains `cardChrome` (defaulted in the initialiser). `Theme.all` has ten themes; code that assumed nine will notice.

## [0.11.2] - 2026-11-10

### Changed
- **The Tumblr stamp's hash is of what the block says, not of the whole theme model.** It was the fingerprint of the theme's canonical JSON, which grew in 0.9.0 to 0.11.0 with fields the block never reads (text roles, surfaces, extras such as the `alert` orange). A blog pasted from 0.8.0 therefore read as stale against 0.11.1, with a different hash and a byte-identical block (the diff of the two generated documents was the three stamp lines). The hash now covers the block's content: the colour variables with their dark and increased-contrast values, the structure variables, the colour scheme, the contract comments and the template CSS, with the stamp lines left out (they contain the hash). It moves when, and only when, the pasted CSS would differ. The one-time cost: a blog pasted before this release carries the old-style hash and reads as stale once, and is current after the next paste. New test: an unused palette extra changes the model's fingerprint and leaves the stamp's hash alone; a different accent moves it.

## [0.11.1] - 2026-11-10

### Changed
- **`check-blog` no longer reports a blog as stale because only the package version moved.** The version in the stamp changes with every release of the package, whether or not the theme did, so a blog pasted from 0.6.0 read as stale against 0.8.0 and again against 0.11.0 while its theme, template revision and hash were identical. A stamp that differs from the current one only in the version is now `BlogStatus.currentContent` (exit 0, "blog is current: the theme, template and hash are unchanged ... a re-paste would change nothing"). A different theme id, template revision or hash is still stale (exit 1). 27 tests in the suite; two new ones (the status and the command).
- `README.md`'s status line and `project/master_plan.md`'s roadmap rows said "branch" and "untagged" for 0.4.0 to 0.11.0, which were all tagged on `main`; reconciled.

## [0.11.0] - 2026-11-10

Branch `feature/ui-gaps-0.11.0` from 0.10.0 (`f8a2f7a`). `DesignTokens.version` is 0.11.0; `Generated/` differs from 0.10.0 in that version and in Swiss's new `alert` colour (`themes/swiss.*`, and `princeton.*`, which follows Swiss). Proposal: `project/plans/proposals/2026-11-10_UIGaps0110.md`; API: `project/docs/technical/SwissComponents.md`. Evidence: the dashboard's port onto 0.10.0 (`08a87a2`), the gaps in its `CURRENT_design-tokens.md`.

### Per gap
1. **Type hierarchy: built.** `UIRole.section` and `UIRole.cardTitle`; the Dynamic Type style is chosen per platform (a Mac's section heading is `title2`, 17 pt, a phone's `title3`, 20 pt). `UITextSpec.pointSize` measures the platform font (`NSFont`, `UIFont`) and a test holds `display > title > section > cardTitle >= heading >= body > caption >= label` under `swift test` and on an iOS Simulator. No new core `TypeStyle`: see the proposal (the web scale already has `heading` 28 as its section heading).
2. **Card and grid: built.** `.swissCardChrome(.borderless)` (the 3 pt top rule stays); `SwissEqualGrid` / `SwissEqualGridLayout` / `SwissEqualGridArrangement` (equal-width columns, rows as tall as the tallest card, a lone last card keeps its width); inside the grid a `SwissCard` is offered the row's height and pins its footer to the bottom; `SwissCardFooter` wraps and takes views.
3. **Table: built.** Cells that draw nothing hold their column (measured red against 0.10.0 with a frame probe); single and multiple selection (tap, command or shift, arrow keys, VoiceOver `isSelected`); command-C, Edit > Copy (macOS) and a context menu copy the selected rows as tab-separated text; disclosure rows (`children:`, `expanded:`, left and right arrows, VoiceOver expand and collapse); `SwissTableColumn(sortBy:)` with a stable table-side sort at every tree level; rows stack below `SwissMetrics.tableStackedBelow` (600 pt) and at an accessibility text size, with the sort in a menu; `narrow: .scroll` keeps 0.10.0's behaviour; `isEmpty:` lets a stacked row omit a blank cell's label.
4. **Colour: built.** `Adaptive.dynamicColor` and `AppPaletteSource.color(_:)`: a `Color` that resolves light, dark and Increase Contrast when drawn.
5. **Chips and status: built.** `OutlinedChip(shape:)` is square by default (the theme's container radius); `StatusKind` and `ChipTone` gain `.caution` (the existing yellow-brown `warning` role) and `.warning` is now a stronger orange, `Theme.swiss.palette.extras["alert"]` (`ThemePalette.alertName`, `Theme.textSafeAlert`); `ChipTone.status(_:)`; outline contrast tested at 3:1 on both surfaces in four appearances.
6. **Segmented control: built.** The selected segment sits inside the border by `SwissMetrics.segmentInset` (one base unit, 4 pt) on every side, its radius concentric with the border (`segmentRadius`, 0 in Swiss), and the whole segment stays the tap target. One line per segment; a menu when the segments do not fit or at an accessibility size (`SwissSegmentedPresentation`), the menu dropping its title before a word would break; 44 pt targets.
7. **Flow: built.** `SwissFlowLayout`, `SwissFlow`, `SwissFlowArrangement`.

### Added: gallery
`swiss-gallery` scenes moved to a non-product target `SwissGalleryScenes`, extended (type hierarchy at Mac and compact widths, borderless equal-height card rows with a wrapped footer and a lone last card, a table with selection, tree rows and empty cells at three widths, chips, segmented at an accessibility size, flow, dynamic colour), and `GalleryRenderTests` draws the same scenes at iPhone (390 pt) and iPad (1024 pt) widths on an iOS Simulator (`TEST_RUNNER_SWISS_GALLERY_OUT=<folder> xcodebuild test ...`).

### Source-breaking
* `StatusKind.warning` and `ChipTone.warning` are now the orange; the yellow is `.caution`. `StatusKind.role` is replaced by `StatusKind.adaptive(in:)`.
* `OutlinedChip` is square by default; `shape: .control` restores 0.10.0's 4 pt.
* `SwissCard` titles use `cardTitle`: smaller on a Mac (22 to 15 pt), 28 to 17 on a phone. Section headings use `section` (`.heading` is unchanged at 13 / 17 pt).
* `SwissTable`: below 600 pt it stacks instead of filling twelve columns (`narrow: .scroll` and `minimumWidth:` restore scrolling); when a column has `sortBy` or `compare` the table sorts its own rows.
* `SwissSegmentedControl.init` gained `presentation:` before `selection:`; calls that name their arguments compile.
* `SwissCardFooter` is generic over its names (`SwissCardFooter(_:names:)` with a string is unchanged).

### Tests
397 core (unchanged) and 130 SwiftUI (was 75 at 0.10.0). On an iOS Simulator (iPhone 18 Pro): the role ordering and the phone numbers, dynamic colour including the high-contrast traits, and the gallery render. Quality gate 0 errors, 0 warnings on every commit.

### Not verified
No device and no Linux toolchain. Nothing was run on visionOS (it builds). `ImageRenderer` draws a `Menu` blank, so the simulator renders show the sort menu and the segmented menu as empty space (the Mac renders show them). Increase Contrast on a Mac reaches a dynamic colour only as the system setting (macOS 27 reports the high-contrast appearance by its plain name), so that path is a pure function tested with the flag, not an end-to-end render. Edit > Copy is macOS only (`copyable` is iOS 27 here). The selection fill and accent bar, copy and the arrow keys are not driven by synthetic events; their rules are tested pure.

## [0.10.0] - 2026-11-10

Branch `feature/swiss-components-0.10.0` from 0.9.0. `DesignTokens.version` is 0.10.0, so every generated header and the Tumblr stamp say so; the generated files differ from 0.9.0 only in that version (and the stamp's fingerprint). Proposal: `project/plans/proposals/2026-11-10_SwissComponents.md`; API and mapping: `project/docs/technical/SwissComponents.md`.

### Added: the Swiss building blocks the dashboard had to hand-roll, in `DesignTokensSwiftUI`
- **UI-register type roles**: `UIRole` (`label`, `caption`, `body`, `heading`, `title`, `display`), `UITextSpec(role, theme:)`, `.uiText(_:ink:)`, `.uiFigure()`. Text style by role (a stated mapping onto Dynamic Type), weight, design, capitals and positive tracking from the theme; the label is capitals, 0.08 em, semibold, secondary ink. `UIInk` chooses another colour (SwiftUI's innermost foreground wins, so a later `.foregroundStyle` would not).
- **Metrics**: `SwissMetrics(theme:)`, `SwissGrid` (12 columns; label 1-3, reading 4-10), `SwissRule`, `.swissContainer()`, `.swissTouchTarget()`.
- **Components**: `SwissCard` and `SwissCardFooter`, `OutlinedChip` and `ChipTone`, `SwissSection`, `KeyValueRow`, `KeyValueList` and `.labeledContentStyle(.swiss)`, `SwissSegmentedControl`, `StatusBanner` with `StatusKind`, `StatusBannerStyle` and `ReadableText` (text chosen by measured contrast in each appearance).
- **Tables**: `SwissTable`, `SwissTableColumn`, `SwissTableSort`, `SwissTableGeometry` (on the grid, sortable header, no system chrome); `.swissTableStyle()` for a native `Table`.
- **Form controls**: `SwissToggleStyle`, `SwissFormStyle`, `SwissTextField`.
- **`AppPalette.background` and `AppPalette.surface`** (core): composed into the theme, so charts sit on the app's window and `validate()` measures Swiss's ink, secondary ink and link (and the text roles, when `textSurfaces` is nil) against them. A surface with no dark value makes the composition light only. Replaces the dashboard's hand-cloned `DashboardChartTheme`.
- **`swiss-gallery`**: an executable that renders every component, light and dark, to PNGs and an `index.html` (`swift run swiss-gallery <folder>`); empty off macOS.
- `.gitignore`: `.build/`, `.swiftpm/`, `Package.resolved`.

### Per gap
1. Type roles: built. 2. Components: built. 3. Tables: built differently (a native `Table`'s header text is a string and its chrome is AppKit's, so `SwissTable`; a small native modifier for what can be set). 4. Form controls: `Toggle`, `LabeledContent` and `Form` built; `TextField` built as a view (`TextFieldStyle` has no public requirements); `Picker` declined (`PickerStyle` is sealed). 5. App palette surfaces: built. 6. Ownership: the components are here; SwiftCLIKit and SwiftGUIKit keep their renderers and adopt later (`SwissComponents.md`), neither modified.

### Source-breaking
`AppPalette.init` gained `background:` and `surface:` between `series:` and `sequential:`. Calls that name their arguments compile unchanged. Nothing else.

### Drift-checker marker contract
Unchanged: a type conforming to `AppPaletteSource` and exactly one `AppPalette(id: "<literal>"` call per file; the new fields are labelled arguments of that call.

### Tests
397 core (was 387: 8 palette surface, 2 dashboard window) and 75 SwiftUI (was 45: type roles, metrics and grid, banner contrast in every appearance, chip tones, key/value geometry, table geometry and sort, source discipline, dashboard re-expression). Quality gate 0 errors, 0 warnings on every commit.

### Verified builds
macOS `swift build` and `swift test`; `xcodebuild -scheme DesignTokensSwiftUI` for the iOS Simulator and visionOS Simulator (SDK 27.2). The SwiftUI tests run on macOS only; nothing was run in an iOS or visionOS simulator. The core stays Foundation-only (a test asserts no UI import); no Linux toolchain was available to build it there.

## [0.9.0] - 2026-11-10

Branch `feature/text-roles-0.9.0` from 0.8.0. `DesignTokens.version` is 0.9.0, so every generated header and the Tumblr stamp say so; the generated files differ from 0.8.0 only in that version (and the stamp's fingerprint). Proposal: `project/plans/proposals/2026-11-10_TextRolesAndPaletteSurfaces.md`. Driven by the first real adoption of 0.8.0, the quality-gate dashboard (its report, section 8, lists the six findings; each is decided in the proposal, two are declined in part).

### Added
- **Text roles**: `AppPalette.textRoles: [NamedAdaptive]` (light, dark and increased-contrast slots). Each is measured as text (`textContrast`, 4.5:1, severity fail) and as nothing else: no lightness band, separation, mark contrast or `labelRequired`. A role named `ink`, `secondaryInk`, `link`, `positive`, `negative` or `warning` overrides that role of the composed theme; any other name becomes an extra of it (so CSS, JSON and ANSI carry it).
- **Host surfaces**: `TextSurfaces` (`light`, `dark`, `lightIncreased`, `darkIncreased`, packed-hex initialiser) and `AppPalette.textSurfaces`: the backgrounds the text is drawn on. Every role is measured against every one; `nil` means the theme's own `background` and `surface`. Swiss's text-safe pair measures 4.03 (negative) on `#ECECEC` and 3.73 (dark negative) on `#323232`, which is why.
- **Typed roles**: `AppTextRole` (a `String`-raw `CaseIterable` enum), `AppPaletteSource.TextRoles` (defaulted to `NoTextRoles`) and `AppPaletteSource.text(_:)`. `validate()` fails (`structure`) when an enum case has no declared colour or a declared colour has no case.
- **Public contrast**: `RGB.relativeLuminance`, `RGB.contrastRatio(with:)`, `RGB.meetsAA(on:largeText:)`, `ValidationThresholds.largeTextContrast`. The validator uses the same function.
- `AppPalette(id:)` needs nothing else: `accent`, `series` and `seriesOrder` are now defaulted.
- `AppPalette.text(named:)`. Structure findings for a duplicate text role name and an empty declared surface list.

### Changed (source-breaking)
- **`EnvironmentValues.theme` and `chartStyle` default to `Theme.swiss`**, not `Theme.legacyDefault`. A view that reads them with no theme injected changes look; inject `.chartTheme(.legacyDefault)` to keep the old one. Swiss is the validated house style that every app palette is composed onto.
- `AppPalette.init` gained `textRoles:` and `textSurfaces:` between `diverging:` and `seriesOrder:`. Calls that name their arguments in the old order still compile; the order of the labelled arguments matters.
- `AppPalette`'s JSON gains `textRoles` and `textSurfaces`; 0.8.0 JSON still decodes. A text role with no dark value makes the composition light only, as an accent or series without one does.

### Declined, with the evidence
- **No `neverPlotted` flag on series.** Text roles are not series, so a set that is only printed is declared as text roles and has no series checks by construction. The dashboard's 22 chart-only ledger rows and 7 `labelRequired` pairs do not exist on the new declaration (asserted in a test, with the old form kept as the "before").
- **`RGB` is not renamed.** An app's own `RGB` shadows the package's with no ambiguity; `DesignTokens.RGB` does not work as a qualifier (the module's `DesignTokens` enum shadows the module name, and a nested `typealias RGB = RGB` is self-referential). With a public contrast function an app has no reason to declare its own. Documented in `HowAnAppAdoptsTheTokens.md`.

### Drift-checker marker contract
Unchanged: a type or extension listing `AppPaletteSource` and exactly one `AppPalette(id: "<literal>"` call per file. The new fields are labelled arguments of that call and `typealias TextRoles` is a member of the conforming type. `AppPaletteSource` now has an associated type, so `any AppPaletteSource` is no longer valid as an existential (nothing in the package uses one).

### Tests
387 core (was 364: 23 new in four files) and 45 SwiftUI (was 42: the environment defaults). The dashboard-shaped worked example (`DashboardShapedExampleTests.swift`) re-expresses the dashboard's seven roles, its backgrounds and its 22-row ledger. Not verified: the dashboard itself on 0.9.0 (that repo was read, not touched), any other app, the SwiftUI default change in a running app.

## [0.8.0] - 2026-11-10

Branch `feature/app-palette-0.8.0` from 0.7.0. `DesignTokens.version` is 0.8.0, so every generated header and the Tumblr stamp say so; the generated files differ from 0.7.0 only in that version (and the stamp's fingerprint). Proposal: `project/plans/proposals/2026-11-10_AppPaletteAdoption.md`.

### Added: adopting an app palette is a declared, validated, one-file act
- **`AppPaletteSource`**: protocol (`static var palette: AppPalette`), the marker the drift checker looks for in a declared palette file. The checker contract (what qualifies, what is exempt, why a comment is not the marker) is in the proposal, section 2.
- **`AppPalette.validate(on:) -> AppPaletteConformance`** (also `AppPaletteSource.validate(on:)`): measures the app's accent, series and supplied ramps on Swiss (or any theme) in light, dark and each increased-contrast appearance it has values for, and compares the findings with the palette's own ledger. `isConformant`, `findings`, `deviations`, `labelRequirements`, a printable `report`, and `ledgerSource` (the measured findings as Swift source to review and paste).
- **`AppPalette` fields** (all defaulted; 0.7.0 JSON still decodes): `conformance` (a ledger, `.strict` by default), `maxSeriesPerChart` (a per-chart limit, not a palette size), `labelTogether` (the app's own must-label pairs, never stale), `onAccent` (a dark accent needs its own text colour: Swiss's `onAccent` measures 1.71:1 on `#7F0017`).
- **`AppPalette.chartViolations(plotting:labelled:)`**: too many series, unknown series, a labelled-together pair plotted unlabelled.
- **`AppPalette.theme(on:)`**: the composition, for the existing CSS, JSON and ANSI emitters (no new emitter, no new generated file).
- **Public packed-hex builders**: `Adaptive(light:dark:...)`, `NamedAdaptive(_:light:dark:...)`, `Ramp(packedLight:packedDark:)`.
- Docs: `project/docs/technical/HowAnAppAdoptsTheTokens.md`; README section.

### Changed
- `ThemeValidator.validate(_:on:)` now measures only what the palette supplies: a palette with no series no longer inherits Swiss's series findings, no accent no longer measures Swiss's accent, and a supplied `sequential` / `diverging` ramp is measured. Palettes that supply series and accent (Princeton) are unchanged. Structure findings for `maxSeriesPerChart < 1`, a duplicate series name and an unknown `labelTogether` member.
- `ThemeValidator.deviations(found:against:)` is the ledger comparison `deviations(of:)` already made, exposed for findings that do not come from a whole theme.

### Tests
17 new (364 core, 42 SwiftUI): the closed-form WCAG ratios of the stated hex values, exact-ledger and one-off/missing/extra deviations, a non-vacuous empty palette (appearances measured), the codec's legacy shape, emitters, a a host application-shaped worked example with a reviewed ledger. Not verified: any app's real palette (no app was touched).

## [0.7.0] - 2026-11-10

Branch `feature/terminal-slides-emitters` from 0.6.0. `DesignTokens.version` is 0.7.0, so every generated header and the Tumblr stamp (`swiss 0.7.0 t1 fnv1a64:106484b8f118e4c0`) say so. `tokens.css`, `tokens.json` and the per-theme CSS and JSON differ only in the header version.

### Added: Tumblr full theme (`TumblrThemeEmitter`, `themes/swiss.tumblr.html`)
The block alone is not a theme: Tumblr needs a whole document. `TumblrThemeEmitter.emit(_:parameters:)` writes the complete HTML (the
owner's working markup, with the generated block unchanged in its one `<style>` element). The wordmark, its link, a parent-site link, a
`rel="me"` link and the Google Tag Manager id are `TumblrThemeParameters`, validated, with placeholders by default (the wordmark is Tumblr's `{Title}`, no
analytics): none of the owner's values is in the package. `design-tokens tumblr --full [--wordmark ... --gtm ...]` writes it with the block.
`check-blog` still finds the stamp in it. Left out of the owner's markup: the ad-snippet comment, the commented-out `<h1>` and the unclosed
`{block:Following}` tail with its extra `</div>`. Not opened in Tumblr's editor or rendered. See the proposal's "Tumblr full theme".

### Added: `design-tokens emit --format`
`--format css|json|tumblr|ansi|slides` (repeatable or comma-separated) keeps only those kinds of file; an unknown name is refused before anything is written.

### Added: terminal (ANSI) and slides emitters
Proposal: `project/plans/proposals/2026-11-09_TerminalAndSlidesEmitters.md`. Pure functions from `Theme` to text, deterministic,
committed under `Generated/themes/`, golden-tested by the existing "every generated file equals a fresh emit, nothing else is in
`Generated`" test, and part of `Generator.files`, so `design-tokens emit` writes them. Every file carries the generated header
(theme id, `DesignTokens.version`, system snapshot, content hash). Additive: `tokens.*`, the CSS, JSON and Tumblr files are unchanged.
- **`ThemeSlot`**: the colour states a text emitter writes: `light`, `light-increased`, `dark`, `dark-increased` for a theme that
  declares both appearances, the light pair for light-only, the dark pair for fixed-dark (whose single stored slot it reads).
  A colour with alpha is composited over the slot's background.
- **`TerminalColour`**: nearest xterm 256-colour index (16 to 255: the 6x6x6 cube, then the 24 greys; never the user's own 0 to 15) and nearest of
  xterm's default sixteen, by squared RGB distance with ties to the lowest index. SGR codes 30-37 / 90-97 (40-47 / 100-107).
- **`ANSIEmitter`** -> `themes/<id>.ansi.txt`: a role table per slot with `role kind hex truecolor c256 c16 glyph ascii note`. Truecolor,
  256 and 16-colour are SGR parameter lists. Status is never colour alone: `positive` is `▲` (ASCII `+`), `negative` `▼` (`-`),
  `warning` `!`; an absent glyph, ASCII or note is `.`. There is no check or cross: the model has no `success` or `destructive` role. It is a role table, not a terminal theme: the terminal's own background is not set.
- **`SlidesEmitter`** -> `themes/<id>.slides.txt` (hex per slot, series, extras, then the fifteen type roles with font chain, size, weight,
  tracking, case, italic and line height), `themes/<id>.slides.colors.<appearance>.xml` (one per appearance, `light` and `dark`; a DrawingML `<a:clrScheme>`, the root of a PowerPoint
  Theme Colors file; no increased-contrast files, those slots are in the list and the ANSI table) and `themes/<id>.slides.fonts.xml` (an `<a:fontScheme>`, the root of a Theme Fonts file). Font chains drop the
  CSS-only names: SF Pro Text, SF Pro, Helvetica Neue, Helvetica, Arial for sans. Mapping documented in the type's DocC.
- **Generated files:** 40 added (per theme: ansi, slides list, slides fonts, and one colour scheme per appearance: 13 in all), plus `themes/swiss.tumblr.html`: `Generator.files` returns 62 files, was 21.
- Tests: 62 new (347 core, 42 SwiftUI). Expected values are hand-computed or enumerated (the xterm table built from its published
  construction; every one of its 240 entries maps to itself; a tie case; Swiss orange is 208 and SGR 33 by hand), not read back from the emitter.
- **Not built:** a `.thmx` / `.potx` package, a Keynote theme file, a slide-master colour map, an SVG emitter, ramps in the terminal table, a
  SVG emitter. Not verified: the XML and text have not been opened in Keynote or PowerPoint (checked for well-formedness and for the documented mapping only);
  the 256 and 16-colour approximations are not contrast-measured; Foundation-only and expected to build on Linux, untested (the XML tests use `FoundationXML` where it exists).

## [0.6.0] - 2026-11-09

### Princeton follows Swiss's ramps
Princeton's palette no longer defines sequential or diverging ramps, so it inherits Swiss's grey-to-orange ones (owner decision 2026-11-09); its blue-orange ramp is retired. Its ledger gains Swiss's inherited sequential light-end row (1.37 against 2.0).

### Reference script no longer vendored
Reverses the "vendored" half of the entry below: the repository is public and `validate_palette.js` has no licence of its own
(only an embedded Color.js MIT notice), so we cannot confirm we may redistribute it. Nothing was ever pushed with it (it was only on unpushed local branches).
- **Removed** `Tests/DesignTokensTests/Vendored/validate_palette.js`. `Vendored/README.md` is now a note: where the script comes from, the pin, `DATAVIZ_VALIDATOR`, why it is not vendored. (The directory stays, excluded from the test target, to hold that note.)
- **`ReferenceScript`** (test support) locates the script: `DATAVIZ_VALIDATOR` (authoritative when set), else `~/.claude/skills/dataviz/scripts/` and Claude Code's bundled-skills directory (bounded, sorted, first whose SHA-256 matches the pin). Absent or mismatching: never run.
- **The cross-check now runs only where the reference script is present and matches the pin.** Elsewhere `JavaScriptCrossCheckTests` and the thresholds-from-script tests are skipped with the reason (not found and where searched, or a hash mismatch with both hashes). The recorded-run test (`ValidationThresholdTests`, hard-coded numbers) still runs everywhere.
- **`ReferenceScriptTests`** (never skipped) asserts the locating and skip-reason logic: missing path reports absent, wrong hash reports mismatch, the variable is authoritative, the bundled search is sorted. `VendoredScriptTests` became `ReferenceScriptThresholdTests`; its hash-pin and "reads that file" tests were replaced by the above.

### Heatmaps and scatter grey to orange (owner decision 2026-11-09), unreleased
Same branch, `fix/princeton-follows-swiss`. This replaces the blue ramps the entry below says Swiss got a few hours earlier.
- **Swiss `palette.sequential`:** light #D6D8DB #F0B58B #FF8D28, dark #4E5053 #A6714A #FF9230 (neutral grey to the system orange; three steps so each OKLCH
  lightness gap is at least 0.06). **`palette.diverging`:** light #6A6D72 #A6A8AA #E8E8E8 #F7BD95 #FF8D28, dark #4E5053 #66686A #7E8082 #C78859 #FF9230
  (dark neutral at the negative pole, light neutral midpoint, orange at the positive pole). Dark variants exist for both.
- **Named alternates** in `palette.extraRamps`: `sequentialBlue` and `divergingBlueOrange` (the previous defaults, with dark versions).
  `ThemeValidator` validates an `extraRamps` key beginning `diverging` as a two-pole ramp. `Palette.sequential`, `Palette.diverging`, `tokens.css` and `tokens.json`
  are byte-identical.
- **Ledger:** Swiss gains one row, `rampLightEnd` light `sequential` 1.37 (2.0), failing: 29 findings, 15 failing (was 28 and 14). Princeton defines its own
  orange sequential and blue-orange diverging ramps and keeps them (its ledger is unchanged at 10); it inherits the two alternates, light only.
- **Scatter:** no field was needed. Points take `markFill` like bars (neutral, the emphasised point in the accent) and a third variable uses `sequential`.
- Regenerated: `themes/swiss.*`, `themes/princeton.*` (the inherited alternates) and nothing else. Tests: 285 core, 42 SwiftUI.

### Princeton follows Swiss fully; Swiss bars square; the halo rule (owner decisions 2026-11-09), unreleased
Branch `fix/princeton-follows-swiss` from 5ae1cbc.
- **Princeton:** the override that kept the system green and red is removed, so `Theme.princeton` inherits Swiss's text-safe `positive` and
  `negative` (light #268053 / #DB2C2C, Increase Contrast #0E6B3A / #B81D1D; no dark values, no system colour). It keeps only its own accent, series and
  ramps. Its ledger loses the four `positive` / `negative` text rows (14 to 10 findings, none failing); its accent and series rows (orange 2.9, sky 2.15,
  teal 2.09, periwinkle 2.27 on the background, sky 2.25, teal 2.18, periwinkle 2.37 on the surface, accent 2.9) are unchanged, and so are its colours.
  `Theme.systemPositive` and `Theme.systemNegative` are removed (unreleased API; nothing else used them). Regenerated: `themes/princeton.css` and
  `princeton.json`, and nothing else.
- **Swiss `marks.barCornerRadius`** was `Double(Radius.container)`, which is 0, so the value did not change: it is now the literal 0 with a comment, and a
  test pins it for Swiss and Princeton. The theme is the single source for square bars. Swiss's generated files are byte-identical.
- **Halo colour** (`DesignTokensSwiftUI`): `ChartStyle.valueHaloColor` is the theme's own background, which is right only where the chart paints that background.
  New `paintsOwnSurface` (true for a light-only or fixed-dark theme in a dark context), `valueHaloValue(over:)` and `valueHaloColor(over:)` (the surface the
  caller actually paints behind the text); the rule is documented on `valueHaloColor`. The white shadow on Princeton's standard SVG charts is
  a UI package's: its standard SVG writes no background, and `StandardSVG.haloText` strokes `paperHex` (Princeton's light background) over whatever
  surface the page has. Not fixed here.
- Tests: 277 core and 42 SwiftUI (was 276 and 41).

### 0.6.0 grew: the chart alignment (owner decisions 2026-11-09), unreleased
0.6.0 is untagged, so this is added to it rather than renumbered; the section below it is no longer the whole of what 0.6.0 contains.
Written on branch `feature/chart-alignment-spec` from the 0.6.0 candidate (8e29e5c). Source:
`project/plans/proposals/2026-11-09_ChartAlignmentToApprovedDesign.md` ("Decisions 2026-11-09"). Marks are neutral by default; the accent is
reserved for emphasis.

**Added (every field defaults to today's behaviour, `decodeIfPresent`)**
- `MarkSpec.defaultFill` (`MarkFill`: `.series` | `.muted`), `defaultEmphasis` (`EmphasisDefault`: `.none` | `.latest`), `emphasisFill` (`ColorRole`).
- `TitleRule.gapAfter` (`Double?`, nil is `gaps.title`); `RuleSpec.baselineColour` (default `.rule`), `referenceColour` and
  `referenceLabelColour` (default `.secondaryInk`); `Gaps.referenceLabel` (3); `LayoutSpec.cardBorder` and `cardPadding` (0); `LabelSpec.valueHalo` (0);
  `NumberFormatSpec.maxDecimals` (`Int?`; with `decimals` nil it makes a minimal format: 41.2, 80, never 41.20).
- `Structure.withCardBorder(_:padding:)` and `Theme.withCardBorder(_:padding:)` (a variant with id `<id>+card`); `MarkSpec.defaultEmphasisIndex(count:isVertical:)`;
  `NumberFormatSpec.fractionDigits`.
- The validator checks `muted` for 3:1 mark contrast where `marks.defaultFill == .muted`.
- `DesignTokensSwiftUI` `ChartStyle`: `markFill(emphasised:emphasisNamed:series:)`, `markFillValue(...)`, `emphasisColour`, `emphasisValue`, `defaultMarkFill`,
  `defaultEmphasis`, `defaultEmphasisIndex(count:isVertical:)`, `neutralLadder(_:)`, `neutralLadderValue(_:)`, `titleRuleGap`, `TitleRule.gap`
  (`Rule.gap`), `baselineColor`, `referenceColor`, `referenceLabelColor`, `referenceLabelGap`, `valueHalo`, `hasValueHalo`, `valueHaloColor`,
  `cardBorderWeight`, `hasCardBorder`, `cardBorderColor`, `cardPadding`, `fractionDigits(_:)`.
- CSS variables for the new fields (`--rule-baseline-color`, `--rule-reference-color`, `--rule-reference-label-color`, `--rule-title-gap-after`
  when set, `--gap-reference-label`, `--card-border`, `--card-padding`, `--label-value-halo`, `--mark-default-fill`, `--mark-default-emphasis`, `--mark-emphasis-fill`).

**Changed: Swiss**
- Title rule above the title (gap 8, inferred and not confirmed by overlay); baseline 1.5 pt ink; bars 0.7 of the slot; margins 6/8/12/8; value halo 3;
  reference-label gap 5; the target line is a muted solid hairline with an ink label; `numbers.plain` minimal up to two decimals; neutral marks with the
  latest column emphasised. The card border is an option and is off (decision 8).
- `palette.muted` is the approved grey (#B9BBBD / #4E5053; Increase Contrast #8E9196 / #6F7176), no system colour.
- (Superseded the same day by grey to orange, see above.) Magnitude ramp: one-hue blue (light #6AB0FF #2E92F5 #0A74D6 #0757A6 #053C73; authored dark #064E8B #0167B8 #1382E1 #449FFA #7FBCFE) replaces the
  orange ramp. Diverging ramp: light unchanged, authored dark #0091FF #246BB1 #414344 #AB6224 #FF9230. Both pass the ramp checks in light and dark.
  `Palette.sequential`, `Palette.diverging` and `Generated/tokens.css` / `tokens.json` are byte-identical (hash pins pass).
- Ledger: four `muted` mark-contrast rows added (1.84 and 1.93 light, 2.34 and 2.20 dark) and the orange dark sequential row (1.99) removed: 25 findings
  become 28, 15 failing become 14.
- Princeton is composed on Swiss and **inherits the new structure** and the `muted` grey (its ledger gains the two light `muted` rows, 12 to 14); it keeps
  its own accent and orange ramps. (It first kept the system green and red; it now follows Swiss fully, see above.)

**Generated files (regenerated deliberately)**
- House, FT, Economist and the four legacy themes: `themes/<id>.json` gains the new defaulted keys and nothing else (a test pins that the JSON less those keys
  has the pre-change fingerprint); `themes/<id>.css` gains the new variables at their defaults; both fingerprints, and so the hash in each CSS header, change.
  Their behaviour is unchanged.
- Swiss and Princeton: values changed as above. `themes/swiss.tumblr.css`: the stamp only (`fnv1a64:6677d068491bb103` became `ef99641db9228157`); the Tumblr
  template is unchanged and does not use the chart structure, so a pasted block reports stale from `check-blog` until re-pasted.
- Tests: 244 core and 28 SwiftUI before; 276 core and 41 SwiftUI after. Red-first: `ChartAlignmentStructureTests`, `SwissPaletteAlignmentTests`,
  `ChartAlignmentHelpersTests`, `ChartStyleAlignmentTests`.

Written on branch `feature/tumblr-emitter` (from tag 0.5.0) and merged into the 0.6.0 line on `merge/tumblr-into-0.6.0`. Kept
under Unreleased, not under 0.6.0: the release it ships in is the owner's call. Additive; `Generated/tokens.css`, `tokens.json`
and the other `Generated/themes/` files are unchanged by the merge.

### Changed: Swiss `positive` and `negative` are text-safe (owner decision 2026-11-09)
- `Theme.swiss.palette.positive` and `.negative` (gain and loss, printed as text and used as marks) are no longer
  `ColorToken.success` and `.destructive`. They are deliberately **not system colours**: they name no `SystemColorName`, so
  `ChartStyle` never defers them to Apple's green and red. Light #268053 and #DB2C2C (4.68 and 4.56 on the background, 4.89
  and 4.76 on the card surface; were 2.13 and 3.42); dark #30D158 and #FF4245 (the system dark values, 9.35 and 5.51);
  Increase Contrast light #0E6B3A and #B81D1D (6.32 and 6.23; the 0.3.0 values #008932 and #E9152D measure 4.35 and 4.36, under
  4.5), dark #4AD968 and #FF6165. Colour-vision separation of the pair is 9.7 deutan and 9.7 protan in light (the same hue as
  a UI package's #1F9D55 would have been 5.6 deutan, under the method's floor of 6). Each role is still nearest its own series
  colour (green, red) in normal vision.
- `ColorToken`, `Generated/tokens.css` and `Generated/tokens.json` are byte-identical (FNV-1a 64 `e369026e87dc1c4e` and
  `1212e00e2d6ae09c`, pinned by a test). The series, accent and every other Swiss role are unchanged.
- Swiss's ledger drops its six `positive` / `negative` rows (31 findings become 25; the 15 failing are unchanged), and
  `SwissConformanceLedger.md` and `ThemeConformance.md` say so. Nothing is suppressed: the rows went because the measurements pass.
- Princeton is composed on Swiss and **keeps the system green and red** (`Theme.systemPositive` / `systemNegative`, set in
  `Theme.princeton`), so its generated files and ledger do not change. Following Swiss instead is a two-line removal; say so if wanted.
- Regenerated deliberately: `Generated/themes/swiss.css` (the `--positive` and `--negative` values in light and in the
  `prefers-contrast: more` block), `swiss.json` (those values, and the shorter ledger) and `swiss.tumblr.css` (stamp only; the block
  uses no gain or loss colour): `swiss 0.6.0 t1 fnv1a64:e0b8ece8b01ecf01` became `swiss 0.6.0 t1 fnv1a64:6677d068491bb103`. No other
  generated file moved. A blog that pasted the old block reports stale from `check-blog` until the new one is pasted.
- Tests: `SwissTextSafeStatusTests` (14), one `ChartStyle` deferral test; two existing tests were corrected to say the new truth
  (`Adaptive` agrees with `ColorToken` for nine of eleven roles; Princeton equals Swiss composed, with the system pair).

### Changed by the merge into 0.6.0
- `TumblrEmitter.packageVersion` is no longer a literal (`"0.5.0"`): it reads `DesignTokens.version`, so the stamp has one
  source of truth. The stamp is therefore `swiss 0.6.0 t1 fnv1a64:...`.
- `Generated/themes/swiss.tumblr.css` regenerated deliberately: stamp `swiss 0.5.0 t1 fnv1a64:0b29fca8ff936a4b` became
  `swiss 0.6.0 t1 fnv1a64:e0b8ece8b01ecf01` (the version moved, and Swiss's canonical JSON, hence its fingerprint, gained the four
  0.6.0 fields). Only those two lines of the file changed; no colour value moved.
- `Generator.files()` now includes `themes/swiss.tumblr.css`, so `design-tokens emit` regenerates it and the generated-files test
  (which fails on any unexpected file in `Generated/`) knows it. The Tumblr block remains Swiss-only in the committed set;
  `design-tokens tumblr --theme <id>` can emit any registered theme's block on request (not committed, not golden-tested).
- Tests adapted: stamp-shaped fixtures say 0.6.0, and a test asserts the stamp version equals `DesignTokens.version`.

### Added
- `TumblrEmitter.emit(_:)`: the Tumblr paste-in block for a `Theme`, committed as `Generated/themes/swiss.tumblr.css`
  (golden-tested). CSS only, between sentinel comments: colour variables from each `Adaptive` for light,
  `prefers-contrast: more`, dark and dark with `prefers-contrast: more` (in cascade order; a light-only theme has no dark
  block), rule weights, gutter, columns, type roles and font stacks, then a fixed Tumblr template (`TumblrTemplate`)
  ported from the owner's draft that reads only those variables and has no colour literal. No Tumblr tags, no markup.
- `BlogStamp` (`swiss 0.5.0 t1 fnv1a64:...`: theme id, DesignTokens version, template revision, FNV-1a hash of the canonical
  theme JSON), written to the header comment and to `--theme-stamp`. `TumblrEmitter.packageVersion` and
  `templateRevision` feed it.
- `design-tokens tumblr [--theme ID] [--out DIR]` writes the block; `design-tokens check-blog [--theme ID] [--url URL]
  [--html-file PATH]` prints `blog is current`, `blog is stale: re-paste` (both stamps), `blog is unstamped`, a garbled-stamp
  message or `blog could not be checked`, and exits 0, 1, 2, 3 or 4 (usage errors 64).
- `BlogChecker` (pure comparison, reads only `<style>` elements, requires the property and the comment to agree),
  `BlogFetching` (protocol) and `ChromeBlogFetcher` (headless Chrome; needs a local Google Chrome; accepts Chrome's exit
  status 2 after a complete dump, which is what it returns on this machine).
- Tests: `TumblrEmitterTests`, `BlogCheckTests` (comparison covered for current, stale, unstamped and garbled stamps, plus the
  challenge page and fetch failures, against a fake fetcher; no network).

### Not verified
- Nothing has been rendered in Tumblr and nothing has been pasted; `check-blog` has never seen a stamped page except
  fixtures. Linux is untested. The block's look against the draft is reasoned from the CSS, not compared on screen.


### Earlier 0.6.0 entries (emitters, SwiftUI target, review fixes)

Mostly additive. `Generated/tokens.css` and `tokens.json` are byte-identical to 0.5.0 (SHA-256 `7f64d385...0342` and
`9c770feb...0056`, pinned by test). **Not strictly source-compatible with 0.5.0**, because of the review fixes: `ThemeValidator.measure(hexes:...)`
and `measureRamp(hexes:...)` now `throws`; `Theme.composed(with:)` can change `appearances` (see Changed);
`Theme`'s `Decodable` and `Encodable` refuse inputs 0.5.0 accepted; `Theme.swiss` and `Theme.all` are stored `static let`s (a
use site does not change). Theme JSON written by 0.5.0's `ThemeCodec` still decodes (the four fields added to `MarkSpec` and
`LayoutSpec` take their current a UI package values when absent); JSON written by 0.4.0 does not (see Changed).

### Fixed (review of 0.4.0 and 0.5.0; each has a test that failed first)
- **Hex parsing:** `RGB(hex:)` and `ColorValue(hex:)` accepted a sign (`"#+12345"`, `"#-00000"`, `"#112233+F"`) because
  `UInt32(_, radix: 16)` does. Every character must now be an ASCII hex digit.
- **`Theme.composed(with:)` returned invalid themes** (`Theme.swiss.composed(with: .princetonPalette)` had nine appearance issues) and
  `ThemeCodec.encode` wrote what `decode` refused. Composition now always yields a valid theme: an app palette (accent or any
  series) without a dark value on a `both` receiver gives a `lightOnly` result with every dark value stripped; a `lightOnly` or
  `fixedDark` receiver drops dark values the palette brings. `Theme.princeton` is now built by exactly this path.
  `ThemeCodec.encode` (and any `JSONEncoder`) throws `ThemeError.invalid` or `EncodingError.invalidValue` for any theme `decode` would refuse.
- **Decoding was lenient.** `Theme`'s own `Decodable` now refuses (so a plain `JSONDecoder` is as strict as `ThemeCodec.decode`): an unknown
  key anywhere in the tree (a misspelt `conformence` was a silent default), a colour override, ramp override or shadow colour that names no
  role/extra/ramp, an opacity outside 0 to 1, a negative or NaN rule weight, a ramp whose dark and light steps differ in number, a
  `strict` theme carrying ledger entries, and dark values that contradict `appearances` (`ThemeError.invalid`). Defaults remain only for
  fields added after 0.5.0 (`annotationRadius`, `areaOpacity`, `fillOpacity`, `detailLineWidth`) and for the genuinely optional ones.
- **`SwissLedger.directLabelSlots`** said it held the slots that fail "in some appearance", but the ledger also has `darkIncreased` band
  rows for all eight series, and its test compared the list with itself. It is now derived from `swissConformance` and documented as the
  light and standard-dark list; `SwissLedger.slotsNeedingDirectLabels(in:)` answers for any appearance (all eight for `.darkIncreased`).
- **Cross-check script** (the vendoring below was reversed the same day, see "Reference script no longer vendored"): `JavaScriptValidator.scriptPath()` searched a Claude session's temp directory. `validate_palette.js` is now
  vendored under `Tests/DesignTokensTests/Vendored/` (README: provenance, licence note) with a SHA-256 pin, and the cross-check runs against it
  only. `VendoredScriptTests` pins the hash and reads the method's thresholds out of the script's text (no Node needed).
- **Weak tests:** thresholds are pinned at their edges (`ValidationThresholdTests`: both lightness bands, `rampMinStep`, and the
  Swift-only `achromaticChroma`, the deviation from the JavaScript documented); the `entityOrder` stale/unknown assertion had an operator
  precedence bug (`a && b || c`); the legacy Default's shadow was compared with its own source; the canonical-format test claimed stability
  under reordering and tested none (it now decodes reversed-key JSON and re-encodes it byte-identically); the legacy test claimed values
  "equal the a UI package sources" and checked three series arrays (retitled; the rest is pinned by the `Generated/themes/` files).
- **`ThemeValidator.measure(hexes:...)` and `measureRamp(hexes:...)`** measured a bad hex as black. They throw `ValidationInputError.invalidHex`.
- **Registry:** `Theme.swiss`, `Theme.all` and `Theme.named(_:)` are built once instead of on every access.
- **Wording:** a ledger pins each finding's value at the validator's rounding; it does not pin colours that move no finding. The ledger
  claim "fails on any change" in 0.5.0's README and notes was overstated: on 0.5.0 five single-value mutations (FT dark ink, FT light muted,
  legacy Financial `info`, FT `marks.lineWidth`, House `surface`) left every test green. On 0.6.0 all five fail
  `ThemeEmitterTests.generatedFilesMatchCommitted`, because the committed `Generated/themes/` files pin every value; that is a golden-file
  guarantee (regenerating deliberately makes it pass), not a ledger one.
- **Docs:** the FT and Economist notes said `warning` is a series colour without saying it is so in light only (FT dark `warning` #FF9A52 vs
  the dark orange series #B65E02; Economist dark `warning` #F0C04A vs the dark yellow series #865D00).

### Changed
- **Breaking, decoding:** `conformance`, `palette.extras`, `colourOverrides` and `rampOverrides` are required in theme JSON again (they were
  added in 0.5.0 with a default so 0.4.0 JSON stayed readable). JSON written by 0.4.0's codec no longer decodes. Nothing emitted theme JSON before 0.6.0.
- `Theme.composed(with:)` may change `appearances` (to `lightOnly`) and strips dark values; see Fixed.
- `ThemeValidator.validate(_:on:)` for an `AppPalette` measures the composed theme in the appearances it now declares: a palette without
  dark values on a `both` theme is measured in light only instead of reporting missing-dark findings.

### Owner decision 2026-11-09 (raised by the 0.6.0 review, decided the same day; shipped in the next section)
- Swiss `positive` and `negative` were the system green and red, 2.13:1 and 3.42:1 as text on the background. The owner decided they must be the
  darker text-safe values. See "Changed: Swiss positive and negative are text-safe" under Unreleased.

### Added
- `ThemeCSSEmitter.emit(_:)`: one stylesheet per theme, every selector scoped to `[data-theme-name="<id>"]` (no
  `:root`), with the light block and structure (rules, layout, marks, type), `prefers-contrast: more`, dark
  (`prefers-color-scheme` unless pinned light, and the explicit `data-theme` / `data-bs-theme` dark selectors, on the
  element or any ancestor) and the two increased-contrast dark blocks, in cascade order. Dark blocks exist only for a
  theme that declares both appearances; a light-only theme says `color-scheme: light`, a fixed-dark one `dark`.
  Increased-contrast blocks carry only colours with a measured increased value. Header: id, version, snapshot, FNV-1a hash.
- `ThemeJSONEmitter.emit(_:)`: the canonical `ThemeCodec` bytes.
- `Generator` and the `design-tokens` CLI: `design-tokens [emit] [--all | --theme <id>] [dir]`, `design-tokens list`
  (the old `design-tokens Generated` still works). Arguments are checked before anything is written.
- `Generated/themes/<id>.css` and `<id>.json` for all nine themes (18 files), golden-tested, with a test that nothing
  else is in `Generated/`.
- `DesignTokensSwiftUI`, a second library target (guarded by `canImport(SwiftUI)`; the core stays Foundation-only):
  `ChartStyle` (colours, series, ramps, per-chart overrides, rules incl. the title rule, type roles, value-label and
  series-label flags, layout, marks, shadow, tag, number-format specs), `FontPlan` / `ChartText`,
  `EnvironmentValues.theme` (default `Theme.legacyDefault`: no default look changes before the visual checkpoint) and
  `.chartStyle`, `ChartStyleReader`, `View.chartTheme(_:)`, `View.chartText(_:in:)`, `Color(theme:role:appearance:)`.
- Model: `MarkSpec.areaOpacity` (0.22), `.fillOpacity` (0.35), `.detailLineWidth` (1.5); `LayoutSpec.annotationRadius`
  (8 for the legacy themes, 0 otherwise); `TypeRole` and `TypeRoles[role]`; `NumberKind` and `NumberFormats[kind]`;
  `ColorValue.interpolated(to:fraction:)`; `Ramp.sample(_:dark:)`; `DesignTokens.version`.
- Tests: `ThemeEmitterTests`, `ThemeAdditionsTests` (compile-red first), `ChartStyleColourTests`,
  `ChartStyleStructureTests` (macOS; `@MainActor` where they resolve colours).

### Changed
- Theme JSON now carries the four new fields, so every `Generated/themes/*.json` and each theme's fingerprint differs
  from what 0.5.0 would have produced. Nothing in 0.5.0 emitted theme JSON.

### Not included
- SVG, Tumblr, ANSI and slides emitters (0.7.0, 0.8.0). Value-label, series-labelling, axis and number-format settings
  are in the theme JSON but not in the CSS.
- Linux was not built (the SwiftUI target is empty there by construction). The SwiftUI target was built, not run, for
  iOS, iOS Simulator, visionOS, visionOS Simulator, tvOS and watchOS (`xcodebuild`); its tests ran on macOS only.
- Increase Contrast under system-colour deferral is untested: `EnvironmentValues.colorSchemeContrast` is read-only.
- Fixed point sizes: no Dynamic Type scaling in `ChartText` yet.

## [0.5.0] - 2026-11-09

Mostly additive. `Generated/tokens.css` and `tokens.json` are byte-identical to 0.3.0 (asserted by test). **Not strictly source-compatible
with 0.4.0**: the new enum cases `AppearanceSupport.fixedDark` and `SystemColorName.pink` / `.mint` / `.gray` break an exhaustive `switch`
over those enums; `Theme.composed(with:)` now resets `conformance` to `strict`; and `Theme` JSON now carries `conformance` and
`ThemePalette` JSON carries `extras`, `colourOverrides` and `rampOverrides` (they decoded to empty or `strict` when absent in 0.5.0, which
0.6.0 no longer allows).

### Added
- `ThemeValidator`: `validate(_:)`, `validate(_:on:)` for an `AppPalette`, `requiresDirectLabels(_:on:)`,
  `deviations(of:)`, `measure(series:on:dark:pairs:)`, `measure(hexes:...)`, `measureRamp(hexes:...)`, `resolved(_:over:)`.
  `Finding`, `Severity`, `Check`, `ValidationAppearance`, `ValidationThresholds` (every threshold in one place),
  `SeriesMeasurement`, `RampMeasurement`, `PairSelection`, `CVDState`. Checks: OKLCH lightness band, chroma floor,
  colour-vision separation (Machado 2009, severity 1.0), normal-vision floor, mark contrast on the background and the
  card surface, text contrast, ramps (one-hue ordinal; each arm of a diverging ramp), series count, structure.
  Light, dark, and each increased-contrast appearance where the theme holds increased values.
- `Conformance` (`strict`, `ledger`, `legacy`) and `Theme.conformance`; `Finding` is the ledger entry.
- `SeriesOrder.entityOrder`: checked on every pair; a pair that needs a secondary encoding must be in `labelRequired`
  (an unlisted one is a failing `labelRequired` finding; a stale or unknown entry is reported); listed pairs are not
  suppressed.
- `Theme.house`, `.ft`, `.economist`, `.princeton` (`Theme.princetonPalette` composed on Swiss, light only),
  `.legacyDefault`, `.legacyDark`, `.legacyFinancial`, `.legacyAccessible`, `Theme.all` (stable order) and
  `Theme.named(_:)`.
- Fields added so the legacy and editorial values fit the model: `AppearanceSupport.fixedDark`, `ThemePalette.extras`,
  `.colourOverrides`, `.rampOverrides`, `ColourReference`, `LayoutSpec.shadow` (`ShadowSpec`), `TextSpec.platformStyle`
  (`PlatformTextStyle`), `SystemColorName.pink` / `.mint` / `.gray`.
- Tests: `ThemeValidatorTests`, `ConformanceTests`, `ThemeRegistryTests`, `JavaScriptCrossCheckTests`.
- `project/docs/technical/ThemeConformance.md`; `SwissConformanceLedger.md` extended with the rows first measured in 0.5.0.

### Changed
- `Theme.composed(with:)` returns a theme whose `conformance` is `strict`: the receiver's ledger describes its own colours.
- `Theme.swiss` carries its ledger (31 findings), including rows the 0.4.0 tests did not measure.

### Not included
- Emitters for themes (0.6.0). Nothing was rendered. Linux was not built.

## [0.4.0] - 2026-11-09

Additive. `Generated/tokens.css` and `tokens.json` are byte-identical to 0.3.0 (asserted by test).

### Added
- `ColorValue` (RGB plus alpha, stored as `#RRGGBB` or `#RRGGBBAA`), `SystemColorName`, `Adaptive` (light,
  dark, increased-contrast light and dark, same fallback rule as `ColorToken`), `NamedAdaptive`, `Ramp`,
  `AppearanceSupport`.
- `ColorRole`, `ThemePalette`, `Structure` and its parts (`RuleSpec`, `TitleRule`, `LineSpec`, `TypeRoles`,
  `TextSpec`, `FontFamilyRef`, `LabelSpec`, `LayoutSpec`, `MarkSpec`, `NumberFormats`), `Theme`, `AppPalette`,
  `SeriesOrder`, `SeriesPair`, `Theme.composed(with:)`, `Theme.appearanceIssues`.
- `Theme.swiss`, built from `ColorToken`, `Palette`, `Rule`, `Grid`, `Radius` and `TypeStyle`.
- `ThemeCodec`: canonical JSON (sorted keys, fixed fields, `String`-keyed dictionaries only, trailing newline),
  `Fingerprint.fnv1a64`.
- `TypeStyle.points`, `.lineHeight`, `.trackingEm`, `.fluid` (`FluidSize`). The CSS strings are now written
  from the numbers.
- `SwissLedger` and tests that pin the exact Swiss measurements.

### Changed (wording only)
- "Validated" now reads "validated for adjacency and colour-vision separation; fails the dataviz lightness
  band for these slots": yellow in light (OKLCH L 0.865, band 0.43 to 0.77); orange 0.762, green 0.756, yellow
  0.885, cyan 0.808 in dark (band 0.48 to 0.67). Orange, green, yellow and cyan are also under 3:1 on the
  light surface (2.21, 2.13, 1.45, 2.07). Those slots need direct labels. Apple's system colours are kept.

## [0.3.0] - 2026-11-09

### Added
- `ColorToken.increasedContrastLight` / `.increasedContrastDark`, measured on macOS 27.2 from a real app
  with Increase Contrast on: accent #C55300 / #FFA056, success #008932 / #4AD968, destructive #E9152D /
  #FF6165. `ColorToken.value(in:increasedContrast:)` and `ColorToken.unmeasuredIncreasedContrast`.
- `Palette.seriesIncreasedContrast` and `.seriesIncreasedContrastDark`, the eight series measured the same
  way: light #C55300 #564ADE #008932 #B02FC2 #A16A00 #1E6EF4 #E9152D #007EAE; dark #FFA056 #A7AAFF #4AD968
  #EA8DFF #FEDF43 #5CB8FF #FF6165 #6DD9FF.
- CSS: `@media (prefers-contrast: more)` blocks for light, for dark nested with
  `prefers-color-scheme: dark`, and for the explicit dark selectors. JSON: `increasedContrastLight` and
  `increasedContrastDark` per colour where measured, and `palette.seriesIncreasedContrast[Dark]`.
- Tests: values equal the measurements; each increased-contrast series and status colour has at least the
  standard colour's contrast against the standard background; adjacent OKLab distance of at least 15.

### Not included
- `link`: measured (system link #0068DA light, #419CFF dark) but not adopted. This package's link has more
  contrast against the background (5.9 against 5.0 light, 7.7 against 6.7 dark), so the measured value
  would lower contrast. A test records this.
- `label`, `secondaryLabel`, `separator`: they carry alpha, which a hex readout loses.
- `background`, `secondaryBackground`, `onAccent`: this package's own values, not system colours (the system
  window background measured #FFFFFF / #202020, which is not this package's #FAFAFA / #101112).
- `warning`: no system colour.

## [0.2.0] - 2026-11-09

### Added
- `ColorToken.success.dark` (#30D158) and `.destructive.dark` (#FF4245), measured on macOS 27.2.
  `ColorToken.unmeasuredDark` is now empty.
- `Palette.seriesDark`: the eight system colours in the dark appearance, measured. Emitted as `--series-N`
  in the dark CSS block and as `palette.seriesDark` in the JSON.
- `Palette.sequentialDark`: the sequential ramp reversed (derived), emitted as `palette.sequentialDark`.

### Not included
- Increased-contrast values: they could not be measured from a command-line process (measured in 0.3.0
  from a real app).
- A dark diverging ramp: its tints would be invented.

## [0.1.0] - 2026-11-08

### Added
- `RGB`, `ColorToken`, `Palette`, `Rule`, `Grid`, `Radius`, `Snapshot`.
- `CSSEmitter` and `JSONEmitter`, and the `design-tokens` executable that writes `Generated/tokens.css`
  and `Generated/tokens.json`.
- Golden-file test: the committed generated files must equal a fresh emit.
- `ColorToken.onAccent`: ink in both appearances, for text and marks drawn on the accent (at least 4.5 to 1).
- `FontStack` (sans, mono, two serif options) and `TypeStyle` (label, caption, body, heading, title, display),
  emitted as `--font-*` and `--type-*` custom properties and in the JSON.
- CSS: the explicit dark selectors (`[data-theme="dark"]`, `[data-bs-theme="dark"]`) match any element, not only the root.
- CSS: every colour also emitted as an `-rgb` triple (Bootstrap builds link colours from them); the dark
  selectors honour Bootstrap's `data-bs-theme` as well as `data-theme`.
- Palette tests: fixed order (validated for adjacency and colour-vision separation; fails the lightness band for the slots listed under 0.4.0), adjacent OKLab distance of at least 15, contrast of label on background.

[Unreleased]: https://github.com/jpurnell/DesignTokens/compare/1.5.1...HEAD
[1.5.1]: https://github.com/jpurnell/DesignTokens/compare/1.5.0...1.5.1
[1.5.0]: https://github.com/jpurnell/DesignTokens/compare/1.4.1...1.5.0
[1.4.1]: https://github.com/jpurnell/DesignTokens/compare/1.4.0...1.4.1
[1.4.0]: https://github.com/jpurnell/DesignTokens/compare/1.3.0...1.4.0
[1.3.0]: https://github.com/jpurnell/DesignTokens/compare/1.2.0...1.3.0
[1.2.0]: https://github.com/jpurnell/DesignTokens/compare/1.1.0...1.2.0
[1.1.0]: https://github.com/jpurnell/DesignTokens/compare/1.0.0...1.1.0
[1.0.0]: https://github.com/jpurnell/DesignTokens/compare/0.29.2...1.0.0
[0.29.2]: https://github.com/jpurnell/DesignTokens/compare/0.29.1...0.29.2
[0.29.1]: https://github.com/jpurnell/DesignTokens/compare/0.29.0...0.29.1
[0.29.0]: https://github.com/jpurnell/DesignTokens/compare/0.28.0...0.29.0
[0.28.0]: https://github.com/jpurnell/DesignTokens/compare/0.27.0...0.28.0
[0.27.0]: https://github.com/jpurnell/DesignTokens/compare/0.26.0...0.27.0
[0.26.0]: https://github.com/jpurnell/DesignTokens/compare/0.25.1...0.26.0
[0.25.1]: https://github.com/jpurnell/DesignTokens/compare/0.25.0...0.25.1
[0.25.0]: https://github.com/jpurnell/DesignTokens/compare/0.24.0...0.25.0
[0.24.0]: https://github.com/jpurnell/DesignTokens/compare/0.23.0...0.24.0
[0.23.0]: https://github.com/jpurnell/DesignTokens/compare/0.22.0...0.23.0
[0.22.0]: https://github.com/jpurnell/DesignTokens/compare/0.21.0...0.22.0
[0.21.0]: https://github.com/jpurnell/DesignTokens/compare/0.20.0...0.21.0
[0.20.0]: https://github.com/jpurnell/DesignTokens/compare/0.19.0...0.20.0
[0.19.0]: https://github.com/jpurnell/DesignTokens/compare/0.18.0...0.19.0
[0.18.0]: https://github.com/jpurnell/DesignTokens/compare/0.17.0...0.18.0
[0.17.0]: https://github.com/jpurnell/DesignTokens/compare/0.16.2...0.17.0
[0.16.2]: https://github.com/jpurnell/DesignTokens/compare/0.16.1...0.16.2
[0.16.1]: https://github.com/jpurnell/DesignTokens/compare/0.16.0...0.16.1
[0.16.0]: https://github.com/jpurnell/DesignTokens/compare/0.15.0...0.16.0
[0.15.0]: https://github.com/jpurnell/DesignTokens/compare/0.14.0...0.15.0
[0.14.0]: https://github.com/jpurnell/DesignTokens/compare/0.13.0...0.14.0
[0.13.0]: https://github.com/jpurnell/DesignTokens/compare/0.12.0...0.13.0
[0.12.0]: https://github.com/jpurnell/DesignTokens/compare/0.11.2...0.12.0
[0.11.2]: https://github.com/jpurnell/DesignTokens/compare/0.11.1...0.11.2
[0.11.1]: https://github.com/jpurnell/DesignTokens/compare/0.11.0...0.11.1
[0.11.0]: https://github.com/jpurnell/DesignTokens/compare/0.10.0...0.11.0
[0.10.0]: https://github.com/jpurnell/DesignTokens/compare/0.9.0...0.10.0
[0.9.0]: https://github.com/jpurnell/DesignTokens/compare/0.8.0...0.9.0
[0.8.0]: https://github.com/jpurnell/DesignTokens/compare/0.7.0...0.8.0
[0.7.0]: https://github.com/jpurnell/DesignTokens/compare/0.6.0...0.7.0
[0.6.0]: https://github.com/jpurnell/DesignTokens/compare/0.5.0...0.6.0
[0.5.0]: https://github.com/jpurnell/DesignTokens/compare/0.4.0...0.5.0
[0.4.0]: https://github.com/jpurnell/DesignTokens/compare/0.3.0...0.4.0
[0.3.0]: https://github.com/jpurnell/DesignTokens/compare/0.2.0...0.3.0
[0.2.0]: https://github.com/jpurnell/DesignTokens/compare/0.1.0...0.2.0
[0.1.0]: https://github.com/jpurnell/DesignTokens/releases/tag/0.1.0
