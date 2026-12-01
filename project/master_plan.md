# DesignTokens Master Plan

**Purpose:** Source of truth for project vision, architecture, and goals.

---

## Project Overview

### Mission
Hold the design system's values (colour roles, type scale, spacing, rule weights, grid, radius, the chart
palette) once, as typed Swift, and generate them for every surface that cannot import Swift. A test fails
when a generated file differs from the checked-in copy.

### Target Users
- The owner's apps and libraries: SwiftGUIKit, BusinessMath-UI, BusinessMathCharts, WineTaster, Spinner.
- The Ignite site, which imports the package at build time.
- Tools that cannot import Swift (slide and spreadsheet generators, the Tumblr paste block), via JSON and CSS.

### Key Differentiators
- Swift is the source, so the compiler checks every value, and Foundation-only (a guard against SwiftUI imports in the core, not a
  commitment to a Linux GUI) means it builds on macOS, iOS, tvOS and visionOS (checked by `scripts/check-platforms.sh`; watchOS not yet verified), and is expected to build on Linux, untested.
- The palette is validated for adjacency and colour-vision separation, not chosen by taste. It fails the dataviz lightness band for these slots (yellow in light; orange, green, yellow, cyan in dark) and 3:1 contrast for orange, green, yellow, cyan on light: Apple's system colours are kept by decision, the exact numbers are a ledger (`project/docs/technical/SwissConformanceLedger.md`), and those four slots need direct labels (`SwissLedger.directLabelSlots`, derived from the ledger). With Increase Contrast on in dark all eight series are above the dark band, so there every slot needs one (`SwissLedger.slotsNeedingDirectLabels(in:)`).
- It holds data, not `Color` values: Apple resolvers map the data to the system's own colours.

---

## Architecture

### Technology Stack
- **Language:** Swift 6.2+, strict concurrency
- **Build System:** Swift Package Manager
- **Testing:** Swift Testing
- **Dependencies:** none (Foundation only)

### Module Structure

```
Sources/DesignTokens/        library: typed tokens, palette, themes, validator, emitters (Foundation only)
Sources/DesignTokensSwiftUI/ library (0.6.0): Theme -> ChartStyle, fonts, environment; empty where SwiftUI is absent
Sources/DesignTokensChrome/  target (unreleased; macOS and Linux only): the one place a child process is started, for the Chrome blog fetch
Sources/design-tokens/       executable: writes the generated files (emit, list)
Tests/DesignTokensTests/     value tests, palette validation, golden-file tests
Tests/DesignTokensSwiftUITests/ macOS: colour resolution (@MainActor), structure, fonts
```

### Key Types

| Type | Purpose |
|------|---------|
| `ColorRole` | The role list, each with light, dark and increased-contrast values |
| `Palette` | The eight series colours (validated for adjacency and colour-vision separation; see the ledger), plus sequential and diverging ramps |
| `TypeRole` | The type scale: UI register and display register |
| `Rule`, `Grid`, `Radius`, `Space` | Rule weights (1, 3, 8), 12 columns with a 16 pt gutter, radii, 4 pt base |
| `Theme`, `Structure`, `ThemePalette`, `Adaptive`, `ColorValue`, `AppPalette`, `ThemeCodec` (0.4.0) | A theme is structure + palette; `Theme.swiss` is built from the constants above; canonical JSON codec |
| `ThemeValidator`, `Finding`, `Conformance`, `ValidationThresholds`, `Theme.all` (0.5.0) | The dataviz method as Swift; a theme's measured findings against its ledger; the registered themes (ten from 0.12.0, with `console`) |
| `ThemeCSSEmitter`, `ThemeJSONEmitter`, `Generator` (0.6.0) | One scoped CSS file and one canonical JSON file per theme in `Generated/themes/`; the CLI behind `design-tokens` |
| `ChartStyle`, `ChartText`, `FontPlan`, `ChartStyleReader` (0.6.0, `DesignTokensSwiftUI`) | A theme resolved for an appearance and contrast into SwiftUI colours, fonts, weights and flags; `\.theme` / `\.chartStyle` environment |
| `TumblrThemeEmitter`, `TumblrThemeParameters`, `TumblrDocument` (0.7.0) | The complete Tumblr theme document around the block; per-blog values are validated parameters, none in the package |
| `ThemeSlot`, `TerminalColour`, `ANSIEmitter`, `SlidesEmitter` (0.7.0) | The terminal role table (truecolor, 256 and 16-colour fallbacks) and the slide colour and font list with PowerPoint colour and font scheme XML (one colour scheme per appearance) |
| `AppPaletteSource`, `AppPaletteConformance`, `LabelRequirement`, `ChartRuleViolation`, `AppPalette.validate(on:)` (0.8.0) | Adopting an app palette: a marker protocol for the declared one-file palette, validation on Swiss with the palette's own ledger, chart rules as code |
| `AppPalette.textRoles`, `TextSurfaces`, `AppTextRole`, `NoTextRoles`, `AppPaletteSource.TextRoles` / `text(_:)`, `RGB.contrastRatio(with:)` / `meetsAA(on:)` (0.9.0) | App text roles validated as text on the app's own surfaces; a typed role enum cross-checked by `validate()`; public WCAG contrast |
| `UIRole`, `UITextSpec`, `SwissMetrics`, `SwissGrid`, `SwissCard`, `OutlinedChip`, `SwissSection`, `KeyValueRow`, `SwissSegmentedControl`, `StatusBanner`, `SwissTable`, `SwissToggleStyle`, `SwissFormStyle`, `SwissTextField`, `AppPalette.background` / `surface` (0.10.0) | The Swiss building blocks in `DesignTokensSwiftUI`, token-driven, with a gallery executable; an app palette that declares its own window and surfaces |
| `SwissEqualGrid`, `SwissFlowLayout`, `SwissTableColumn(sortBy:)`, `SwissTableSorting`, `SwissTableTree`, `SwissTableCopy`, `SwissSegmentedPresentation`, `SwissCardChrome`, `ChipShape`, `Adaptive.dynamicColor`, `UIRole.section` / `.cardTitle`, `UITextSpec.pointSize` (0.11.0) | The dashboard's gaps on 0.10.0: type hierarchy, equal-height borderless cards, a selectable, copyable, tree-capable table that stacks on phones, square chips, caution and warning, dynamic colour, the segmented fallback, a wrap layout |
| `BrowserSupport.Breakpoints.narrowMediaQuery` (0.13.0) | The one media query every narrow rule uses, as text, for apps writing their own (a custom property cannot hold it) |
| `CardChrome`, `LayoutSpec.cardChrome`, `Theme.console`, `ComponentsCSSEmitter`, `GeneratedFormat.components` (0.12.0) | The card chrome as a theme property (ruled or bordered) emitted as `--card-*` properties; the Console theme (fixed-dark navy, monospaced, cards, a measured ledger); `components.css`, the `dt-` web components keyed only to theme properties |
| `SurfaceSet`, `SurfaceRecipe`, `SurfaceRole`, `ComponentState`, `Edges`, `PatternSpec`, `GradientSpec`, `ShadowLayer`, `ScalePolicy`, `WindowControls`, `ScrollBarMetrics`, `MenuMetrics`, `DockMetrics`, `IconSet`, `PulseSpec`, `ControlShape`, `Fidelity`, `FidelityEntry`, `GlassEmitter`, `Theme.system7`, `.platinum`, `.openstep`, `.water`, `.liquidGlass`, `GTKEmitter` (unreleased) | Skins: a theme's per-component, per-state surface recipes (all optional on `Theme`, absent writes no key), emitted as scoped web rules and GTK CSS; title bar, scroll bar, menu, dock and icon models; three registered OS skins measured against emulated systems (`SkinMeasurements.md`) |
| `swiss-gallery`, `SwissGalleryScenes` | The gallery executable (macOS) and the scenes it draws, shared with the iOS Simulator render test; `DesignTokensSwiftUI` and its tests build on iOS, visionOS and macOS |
| `TumblrEmitter`, `BlogStamp`, `BlogChecker`, `BlogFetching`, `TumblrCommand` (0.6.0); `ChromeBlogFetcher` (moved to `DesignTokensChrome`, unreleased) | The Tumblr paste-in block with its stamp; the staleness check of the live blog behind a fetcher protocol |

### Data Flow

```
Tokens (Swift) -> Emitter -> tokens.css / tokens.json  (committed, golden-tested, unchanged since 0.3.0)
Theme (Swift) -> ThemeCSSEmitter / ThemeJSONEmitter -> themes/<id>.css, themes/<id>.json  (0.6.0)
Theme (Swift) -> DesignTokensSwiftUI ChartStyle -> Color, Font, numbers  (0.6.0; system colours deferred to)
Theme (Swift) -> Tumblr block (0.6.0)
Theme (Swift) -> ThemeSlot -> ANSIEmitter / SlidesEmitter -> themes/<id>.ansi.txt, .slides.txt, .slides.fonts.xml, .slides.colors.<appearance>.xml  (0.7.0)
Theme (Swift) -> TumblrThemeEmitter -> themes/<id>.tumblr.html  (0.7.0; the block inside a complete Tumblr document)
Theme (Swift) -> SVG emitter  (not yet)
```

---

## Core Architectural Decisions

1. Own repository, so chart libraries and the site do not depend on a terminal kit.
2. Swift is the source; generated files are committed with a header and a regeneration test.
3. Apple platforms keep deferring to the system; the package's values are a labelled snapshot for places the
   system cannot reach, with the OS release recorded.
4. Hyrule's game palette and any app's artwork are out of scope.

---

## Current Status

- **Skins gallery (2026-11-28, tagged 0.18.0):** `Generated/gallery/index.html`, a static page (works from `file://`) showing every theme and component, the three skins' windows, menus, scroll bars and dock, a role-by-state matrix with visible gaps, per-skin provenance anchored to `SkinMeasurements.md`, backdrops, 1x to 3x scale and light/dark; states are held by gallery-only forced copies of the real rules (`dt-force-*`), so shipped CSS is unchanged. `scripts/gallery-shot.sh` compares headless-Chrome pictures between runs. Checked in Safari Technology Preview 27.0 and Firefox 161 (proposal `project/plans/proposals/2026-11-25_SkinsGallery.md`, last sections); Safari below 27, iOS Safari, Firefox below 126 and a real pointer press are not covered. The SwiftUI gallery app is not built. Aqua and Liquid Glass are released to start.
- **Supplied-theme safety (2026-11-27, tagged 0.16.1):** a theme can now arrive from outside (DesignTokensWeb takes custom JSON), so the emitters no longer trust its strings. An `id` must be a slug or the emitter throws `ThemeEmitError.invalidID`; names, font names, palette keys and series names are neutralised or CSS-escaped for the place each is written; `ThemeValidator` reports an unsafe id (fail) and a rewritten name (warn). Tests assert the structure of the output, and were mutation-checked. Not done: the pattern SVG is built from numbers and hex colours, so it is not a sink; JSON output relies on the encoder; `Theme`'s decoder still accepts any id (the emitters and the validator refuse it, the decoder does not). See CHANGELOG [Unreleased].
- **WebAssembly (2026-11-26, tagged 0.16.0):** the core links `FoundationEssentials` only where it exists, builds for `wasm32-unknown-wasip1` and emits CSS byte-identical to `Generated/` (checked by `scripts/check-wasm.sh`); 4.13 MB gzipped stripped. Ran in Chrome 157, Safari 27.2 and iPhone Safari in a throwaway spike (iPhone: slow, 2.7 s for Platinum, not memory-bound). The package that serves it to a page is `DesignTokensWeb`, a separate repository, proposal only.

### What's Working
- [x] Design accepted (project/plans/proposals/2026-11-07_DesignSystemSingleSource.md)
- [x] Phase 1: tokens, palette, CSS and JSON emitters, golden tests (tags 0.1.0 to 0.3.0)
- [x] Phase 1b: theme model (0.4.0), validator and nine themes (0.5.0), both tagged 2026-11-09 on `main`; emitters and `DesignTokensSwiftUI` plus the review fixes in 0.6.0 (untagged)
- [x] Chart alignment (0.6.0; branch `feature/chart-alignment-spec`): Swiss expresses the approved "Swiss and Apple" chart (neutral marks, accent for emphasis, rule above the title, hairline target line, halo, blue sequential and dark diverging ramps, opt-in card border); `ChartStyle` exposes it; every new field defaults to the old behaviour. Proposal `project/plans/proposals/2026-11-09_ChartAlignmentToApprovedDesign.md` ("Decisions 2026-11-09")
- [x] Review of 0.4.0 and 0.5.0 (independent, adversarial): findings fixed in 0.6.0, see CHANGELOG "Fixed"; the Node cross-check runs against the real `validate_palette.js`, located by `DATAVIZ_VALIDATOR` or the skill directories and verified against a SHA-256 pin; the script is not vendored (licence unclear; it was briefly, on unpushed branches only), so the cross-check runs only where it is present and skips visibly elsewhere (`fix/no-vendored-script`)

### What's Next
- [x] 0.6.0 tagged
- [x] Tag 0.7.0 (shipped 2026-11-10); then paste `themes/swiss.tumblr.html` into the blog
- [ ] BusinessMath-UI conversion on its own branch (proposal 6.1), now including the chart alignment's renderer and view work (`Emphasis`, `ReferenceLine`, grouped-bar direct labels, heatmap values and key, the 8 pt rule gap overlay), then Visual checkpoint 1
- [x] **Owner decision 2026-11-09, done:** Swiss `positive` / `negative` are the darker text-safe pair (light #268053 / #DB2C2C, at least 4.5:1 as text on the background and card surface), deliberately not system colours; `success` / `destructive` and `tokens.css` / `tokens.json` are unchanged. Princeton keeps the system pair. Branch `fix/swiss-text-safe-gain-loss`
- [x] 0.12.0 (tagged 0.12.0 on `main`; was branch `feature/console-theme-components-0.12.0`): `CardChrome`, the `console` theme and `components.css`; the proposal's first two steps
- [ ] Phase 2: Ignite site adopts it (and `components.css`, now a shared product)
- [ ] Phase 3: EditorialTheme.swiss, SVGTheme and ChartThemeProviding read from it
- [ ] Princeton dark variant (see Roadmap)

---

## Quality Standards

- All code follows `coding_rules.md`; TDD; DocC on every public API; gate 0 errors, 0 warnings before every commit.

---

## Roadmap

### Phase 1: the package
- [x] Colour roles with light, dark, increased contrast (0.3.0: increased contrast measured for accent, success, destructive and the eight series; link, label, secondaryLabel, separator, surfaces absent, see CHANGELOG)
- [x] Palette with adjacency and colour-vision checks run as tests (the lightness band and 3:1 contrast are NOT met by the system colours: ledgered in 0.4.0, `ThemeValidator` in 0.5.0)
- [x] Type, space, rules, grid, radius
- [x] CSS and JSON emitters, golden files

### Phase 1b: the theme model (proposal `project/plans/proposals/2026-11-09_ThemeModel.md`, approved 2026-11-09)
- [x] 0.4.0 model: `Theme`, `Adaptive`, `ColorValue`, `Theme.swiss`, canonical JSON codec, numeric `TypeStyle`, Swiss conformance ledger (tagged 0.4.0 on `main`, 2026-11-09)
- [x] 0.5.0 validator and registry (tagged 0.5.0 on `main`, 2026-11-09): `ThemeValidator` cross-checked against `validate_palette.js`, `Theme.conformance` ledgers, House, FT and Economist with authored dark variants, Princeton on Swiss, the four legacy themes with a snapshotted Default marked legacy, `Theme.all`; Princeton is light only (the proposal's "dark values stay out until measured" kept)
- [ ] **Princeton dark variant (open, noted 2026-11-09).** `Theme.princeton` is light only: it shows on Swiss's light surfaces in a dark context. Dark reference values exist in BusinessMath-UI's source comments (#DF7105 and the rest) but have not been measured or authored. Author them (like FT and Economist), validate, add a ledger entry, and drop `appearances = .lightOnly`. Owner asked to keep moving, so this waits.
- [x] 0.6.0 review fixes (shipped in 0.6.0): strict `Theme` decoding and symmetric encoding, `composed(with:)` always valid (a light-only palette gives a light-only result; Princeton is built this way), `SwissLedger` slots derived from the ledger, vendored hash-pinned validator script, thresholds pinned at their edges, hex parsing strict, `measure(hexes:)` throws, stored `Theme.swiss`/`all`. ~~"ledger fails on any change"~~ reworded to what is pinned: findings at the validator's rounding; the golden `Generated/themes/` files pin every value (five single-value mutations that were green on 0.5.0 now fail)
- [x] 0.6.0 DesignTokens half (tagged 0.6.0 on `main`, 2026-11-09): per-theme scoped CSS and canonical JSON (`Generated/themes/`, 18 files), generator CLI, `DesignTokensSwiftUI` (`ChartStyle`, environment, fonts), additive fields BusinessMath-UI needs. `tokens.css` and `tokens.json` byte-identical.
- [x] Tumblr paste-in block emitter and `check-blog` (branch `feature/tumblr-emitter` from tag 0.5.0, merged into the 0.6.0 line on `merge/tumblr-into-0.6.0`, shipped in 0.6.0): shipped ahead of the proposal's 0.7.0 row, which listed them with the SVG emitter. Version and stamp now come from `DesignTokens.version` (one source). Still Swiss-only: `Generated/themes/swiss.tumblr.css`. Not shipped from that row: the computed-value drift check (it needs a Tumblr preview, never the live blog), SVG, the site re-pin. Nothing pasted or rendered yet; the live blog is unstamped
- [x] Chart alignment, DesignTokens side (branch `feature/chart-alignment-spec`, shipped in 0.6.0): structure fields, Swiss values, neutral `muted` grey and its ledger rows, blue sequential and dark diverging ramps, `ChartStyle` accessors. The renderer and view half is BusinessMath-UI's and is not started.
- [ ] **0.6.0 BusinessMath-UI half (open):** the conversion on its own branch, in the phases of proposal section 6.1, then Visual checkpoint 1. Not started; nothing in BusinessMath-UI was changed.
- [x] 0.7.0 (tagged 0.7.0 on `main`, 2026-11-10): terminal (ANSI) and slides emitters, the Tumblr full theme `themes/swiss.tumblr.html`, `emit --format`. Terminal and slides (proposal `project/plans/proposals/2026-11-09_TerminalAndSlidesEmitters.md`): `ANSIEmitter`, `SlidesEmitter`, `ThemeSlot`, `TerminalColour`; one colour scheme per appearance, glyphs up/down triangle; 40 + 1 generated files, 62 new tests). Not opened in Keynote, PowerPoint or Tumblr; no `.thmx`/`.potx`, no Keynote theme, no SVG emitter. Name clash with SwiftCLIKit/SwiftGUIKit (`Theme`, `ColorRole`, `TypeRole`): recommended fix is to rename the SwiftCLIKit side, see the proposal; not applied
- [x] 0.8.0 candidate (shipped 2026-11-10 as 0.8.0): app-palette adoption API, conformance report, `AppPaletteSource` marker for the drift checker, docs page. Proposal `project/plans/proposals/2026-11-10_AppPaletteAdoption.md`. No app adopted yet (WineTaster, FleetWatch, KEXPPower, narbis, HockeySimApp are other sessions')
- [x] 0.9.0 candidate (tagged 0.9.0 on `main`, 2026-11-10): text roles, host surfaces, typed role lookup, public contrast, Swiss as the `\.theme` default, from the dashboard's adoption report. Proposal `project/plans/proposals/2026-11-10_TextRolesAndPaletteSurfaces.md`. Declined with reasons: a `neverPlotted` series flag, renaming `RGB`. The dashboard itself has not been moved to it.
- [x] 0.10.0 candidate (tagged 0.10.0 on `main`, 2026-11-10): Swiss SwiftUI components (type roles, card, chip, section, key/value, segmented, banner, table, form styles), `AppPalette.background`/`surface`, the `swiss-gallery` executable, from the dashboard's checklist of upstream gaps. Proposal `project/plans/proposals/2026-11-10_SwissComponents.md`. Declined: a custom `PickerStyle` and a native-`Table` header restyle (SwiftUI offers neither); SwissTier stays in SwiftCLIKit and SwiftGUIKit adopts later (not modified).
- [x] 0.11.0 candidate (tagged 0.11.0 on `main`, 2026-11-10): the seven gaps the dashboard hit when it ported onto 0.10.0 (all built; none declined): type hierarchy (`section`, `cardTitle`, measured ordering), borderless equal-height card and `SwissEqualGrid`, `SwissTable` (empty cells, selection, copy, tree rows, sort path, stacked narrow layout), `Adaptive.dynamicColor`, square chips and caution vs warning, segmented menu fallback, `SwissFlowLayout`. Proposal `project/plans/proposals/2026-11-10_UIGaps0110.md`. Where it differs from what was asked: no new core `TypeStyle` (sizes come from Dynamic Type; the web scale already has heading 28), and `warning` changed meaning to the stronger orange while the existing yellow became `caution`.
- [x] Platform isolation (tagged 0.15.0 on `main` with the skins, 2026-11-24): the child-process code moved to `DesignTokensChrome`; `DesignTokens` and `DesignTokensSwiftUI` build for tvOS (four fixes) as well as macOS, iOS and visionOS; `scripts/check-platforms.sh`. Open: watchOS (SDK downloading). First step of `project/plans/proposals/2026-11-17_BrandStandardsGuide.md` (step 0), which is **not yet approved**.
- [x] 0.14.0 (tagged 0.14.0 on `main`, 2026-11-11; was branch `feature/components-0.14.0`; source-breaking so a minor bump): the four Vault 0.13.0 gaps: `dt-list--columns` reads down (CSS columns) with one rule between rows, spaced `dt-nav` groups, `dt-nav__count`; multi-column layout added to `BrowserSupport` (floor unchanged); the FleetWatch Console `dt-actions` wrap checked and judged page content, not changed. 471 core, 133 SwiftUI; Tumblr hash unchanged.
- [x] 0.13.0 (tagged 0.13.0 on `main`; was branch `feature/components-0.13.0`): states of the 0.12.0 components driven in headless Chrome over the DevTools protocol (hover, active, focus, invalid, disabled, forced colours, increased contrast, reduced motion) and the defects found fixed; the Vault gaps built as generic `dt-` components (page shell and nav, `dt-prose`, `mark`, `dt-item--meta`, `dt-list--columns`, banner with paragraphs and links, `[hidden]`); `BrowserSupport.Breakpoints.narrowMediaQuery`; `Theme.swiss` and the other themes confirmed public. The FleetWatch adoption's twelve gaps are built too (`dt-meter`, `dt-header`, wrapping chip and checkline, nowrap figure, auto-width controls, `dt-form`, `dt-disclosure`, `dt-plate`, `dt-banner__actions`, `dt-long`, `[hidden]` on cards). Still open: stale indicators, a toolbar beyond the header. Safari and Firefox unverified. ~~The Vault report said `Theme.swiss` was not public~~: it was already public (a `public extension`); a test without `@testable` now holds it.
- [x] 0.12.0 candidate (tagged 0.12.0 on `main`; was branch `feature/console-theme-components-0.12.0`): `CardChrome` (`ruled` | `bordered`) on `LayoutSpec`; the `console` theme with a measured ledger; `components.css` and `emit --components`; verified by screenshots (Swiss light and dark, Console, 1200 and 390 px) and a design-token-drift run on a fixture. Proposal `project/plans/proposals/2026-11-10_WebComponentsAndThemeSwitch.md`. ~~Open: `listStyle` as a theme property or one layout~~ decided: a theme property, then corrected before release: `listStyle` (rows or cards, Swiss rows) was the wrong model, since the approved Swiss design for entity summaries is an equal-height grid of borderless ruled cards; it became `CardChrome` (`ruled` | `bordered`), and rows are for plain lists in every theme. ~~Open: name `console`, `classic` or `fleetwatch`~~ decided: `console`. Still open: FleetWatch's `Page/` migrates onto these after its SwiftHTTPService redeploy; the appearance toggle is FleetWatch-side.
- [x] **Skins** (proposal `project/plans/proposals/2026-11-17_SkinsSpike.md`; tagged 0.15.0 on `main`, 2026-11-24, from `feature/skins-model`): the surface-recipe model and `Theme.surfaces`; System 7, Platinum and OPENSTEP registered; title bars (active, inactive), window frames, scroll bars (rest, pressed, inactive), menus (bar, dropdown, lit, separator, arrow, disabled), the OPENSTEP dock with label strips, original icon art; GTK emitter; browser floor raised to Chrome 111. Platinum was re-baselined to the live 24-bit Mac OS 8.0 and checked pixel for pixel against live captures (button, title bar, scroll track, menu); its window frame is a flat bevel ring, not the dither the 256-colour screenshots suggested. **Not measured, still open:** OPENSTEP pressed states (its emulator ignores synthetic input), System 7 and OPENSTEP inactive title bar and scroll bar, Platinum check marks, submenu arrows and key glyphs, the disabled button, and a 1-bit System 7 re-measure (the live session is 8-bit). Measurements and gaps: `project/docs/technical/SkinMeasurements.md`.
- [x] **Water skin** (the Aqua proposal, `project/plans/proposals/2026-11-20_AquaSkin.md`; **built, unreleased**, 2026-11-28 to 29, as `Theme.water`, "Water (Mac OS X 10.0)", light only, free scale): window, title bar and round lights, buttons and the default button's gel with a pulse, fields, selection, menus, scroll bar, dock with magnification, ten original icons. Model additions: `PatternSpec.smooth`, `SurfaceLayer.inset`, `ControlShape`, gradients that turn with a recipe, `PulseSpec`, `SurfaceRole.dockShelf`, `DockMetrics.magnification`. Read from a live Mac OS X 10.3 on Infinite Mac (by keyboard: the emulator ignores a driven pointer); every number not read is labelled *chosen* in the gallery's provenance panel and in `SkinMeasurements.md`. Not measured: the open menu, a sheet, the pulse, the pressed thumb, the horizontal scroll bar. Nothing later than Tiger, per the owner. The proposal's open questions were answered by the owner's instructions in session.
- [x] **Liquid Glass skin** (proposal `project/plans/proposals/2026-11-20_LiquidGlassSkin.md`; **built, unreleased**, 2026-11-29, as `Theme.liquidGlass`, `liquid-glass`, light and dark, free scale): measured on the real macOS 27.2.1 glass (Phase 0: nine greys, nine colours, a detailed backdrop), the model additions it needed (`Fidelity`, `FidelityEntry` and `Theme.fidelityLedger`, `backdropSaturation`, `opaqueFallback`, `CornerRadius.concentric`), reduced-transparency, `@supports` and contrast fallbacks written as media queries and as attributes a page can set, gallery colour and detail backdrops with two switches and the ledger under the scene, the labelled Chromium refraction demo, and a SwiftUI `GlassEmitter` (`--format swiftui`). **Honest limits, all in the theme's ledger:** refraction is not reproduced on the web; dark regular glass is a straight line through a curve (wrong by up to 23 levels); the colour lift, the edge line, the specular rim, the tinted default button and the clear glass's blur are approximated or assumed. **Not done:** Safari Technology Preview could not be tested (its driver would not start a session) and Firefox 161 headless drew no backdrop filter (inconclusive); the menu bar, Dock and window chrome were not measured; the SwiftUI gallery app is not built. The owner's decisions of 2026-11-25 were followed except decision 2 (the dark fit): the nine-grey fit says no tint fits dark regular glass, so it ships the best line labelled approximated.
- [ ] GTK and SwiftUI for scroll bars, menus, dock and icons (web only so far).
- [ ] SVG emitter, then the rest of the proposal's release table (renumbered: 0.9.0 above is not the one the old table meant)

### Phase 2: the site
### Phase 3: the chart libraries
### Phase 4: SwiftGUIKit Swiss tier and terminal resolver (see SwiftCLIKit proposals)
### Phase 5: the drift checker

---

**Last Updated:** 2026-11-30 (0.23.0 tagged: version bumped, Generated/ regenerated, CHANGELOG [0.23.0] cut, README status; the gallery app sets titles and dock labels in the theme's own face (`ThemeFont`) and draws outer shadows with spread, offset and blur, so the focus rings now show (proposal addendum updated); earlier the same day: 0.22.0 tagged: version bumped, Generated/ regenerated, CHANGELOG [0.22.0] cut, README status; the gallery app's pulse animates and the dock draws and magnifies from its metrics, limits recorded in the proposal addendum (no shadow spread; only the hovered tile magnifies; OPENSTEP's dock has no magnification in its theme and none was invented); earlier the same day 0.21.0 tagged: version bumped, Generated/ regenerated, CHANGELOG [0.21.0] cut, README status; the gallery app's `RecipeSurface` draws every theme's recipes, and the owner's look at the running app fixed Platinum's corners, the per-stripe drop shadow (Aqua scroll thumb, Platinum window) and OPENSTEP's corner stacking; the proposal's addendum records what is not drawn: pulse animation, shadow spread, dock magnification; 2026-11-29: 0.20.0 tagged: version bumped, Generated/ regenerated, CHANGELOG [0.20.0] cut, README status; SwiftUI skins gallery app released: `SkinsGalleryKit`, `skins-gallery`, `GlassSpec`, proposal 2026-11-29_SkinsGalleryApp; 0.19.0 tagged: Water and Liquid Glass released, version bumped, Generated/ regenerated, CHANGELOG [0.19.0] cut, README status; earlier the same day: Liquid Glass built across six slices, unreleased: Phase 0 re-measure of the real glass, the fidelity model, concentric radii, `Theme.liquidGlass`, the reduced-transparency and contrast forms, the refraction demo, the SwiftUI `GlassEmitter`; Water skin built across nine slices, unreleased: `Theme.water`, the model additions it needed, 10.3 readings in `SkinMeasurements.md`, ten original icons, the gallery's Water scenes, provenance, still pulse cells and Icons scene; Liquid Glass not started; earlier: 2026-11-28 (0.18.0 tagged: the skins gallery released (forced states, matrix, provenance, backdrops, scale, appearance, screenshot script), cross-browser matrix recorded for Safari Technology Preview 27.0 and Firefox 161, CHANGELOG [0.18.0] cut, README status; Aqua and Liquid Glass unblocked by the owner; earlier: 0.17.0 tagged locally: legacy themes lose the card drop shadow, gallery slices released; CHANGELOG [0.17.0] cut, README status; earlier: skins gallery slice 2 built: `GalleryEmitter`, `GeneratedFormat.gallery`, `Generated/gallery/`, reconciled into CHANGELOG [Unreleased] and the proposal's Progress; earlier: 0.16.2 tagged: `replacingAll` byte-level, a speed fix and a `\r\n` fix, reconciled into CHANGELOG and README; earlier: 0.16.1 tagged: version bumped, Generated/ regenerated (stamps only), CHANGELOG [0.16.1] cut; emitter escaping merged from `fix/emitter-escaping`: identity strings refused or neutralised at the source, validator findings; reconciled into CHANGELOG [Unreleased] and Current Status; earlier: 2026-11-26 (0.16.0 tagged: version bumped, Generated/ regenerated (stamps only), CHANGELOG [0.16.0] cut; core ported to `FoundationEssentials`, merged to `main`: WebAssembly build is 4.13 MB gzipped, was 19.5 MB; `scripts/check-wasm.sh`; reconciled into CHANGELOG [Unreleased], README Platforms; the skins gallery proposal holds the spike results and `DesignTokensWeb` is proposed in its own repository; earlier: 2026-11-24 (0.15.0 tagged: version bumped, Generated/ regenerated, CHANGELOG [0.15.0] cut; skins merged to `main` from `feature/skins-model`, unreleased: the surface-recipe model, System 7, Platinum (live 24-bit) and OPENSTEP, GTK emitter, browser floor Chrome 111, swift-crypto 5.1.2; reconciled into the type table, Current Status, Roadmap, CHANGELOG [Unreleased], README and SkinMeasurements.md; the 0.12.0 to 0.14.0 rows now say tagged, they said untagged; Aqua and Liquid Glass proposals added, not started; earlier: 2026-11-17 (platform isolation on `feature/platform-isolation`, unreleased: the `posix_spawn` code moved to `DesignTokensChrome` so the libraries build for tvOS, plus four tvOS fixes in `DesignTokensSwiftUI`; reconciled into Module Structure, the type table, Current Status, CHANGELOG [Unreleased] and README Platforms; watchOS not yet verified; earlier: 2026-11-11, 0.14.0 on its branch: Vault list/nav gaps reconciled into Current Status, CHANGELOG, README, DocC; earlier: 0.13.0 on its branch, FleetWatch gaps folded in: Chrome-driven state verification and fixes, the Vault gaps, the 600 px documentation, reconciled into Current Status, the type table, CHANGELOG, README, DocC and the proposal; version 0.13.0, Generated/ regenerated, Tumblr content hash unchanged; earlier: 0.12.0 on its branch: `CardChrome`, the `console` theme and `components.css` reconciled into the type table, Current Status, Roadmap, CHANGELOG, README and the proposal; version 0.12.0, Generated/ regenerated; earlier: 0.11.2: the Tumblr stamp's hash is of the block's content, not the whole theme model; 0.11.1: `check-blog` treats a version-only difference as current; the roadmap rows that still said "branch" or "untagged" for 0.4.0 to 0.11.0 now say tagged on `main`; before that, 0.11.0: the UI gaps reconciled into the type table, Roadmap, CHANGELOG, README and SwissComponents.md; version 0.11.0, Generated/ regenerated; earlier: 0.10.0 on its branch: Swiss components, app-palette surfaces and the gallery reconciled into the type table, Roadmap, CHANGELOG, README and docs; version 0.10.0, Generated/ regenerated; earlier: 0.9.0 on its branch: text roles, host surfaces, typed roles, public contrast, Swiss environment default reconciled into the type table, Roadmap, CHANGELOG and README; version 0.9.0, Generated/ regenerated; earlier: 0.8.0 released: app-palette adoption reconciled into the type table, Roadmap, CHANGELOG and README; version bumped to 0.8.0, Generated/ regenerated; Tumblr full theme, --format, name-clash recommendation added; earlier: terminal and slides emitters added on a branch from 0.6.0: Data Flow, type table, Current Status, CHANGELOG [Unreleased], README; the 0.6.0 reconciliation stands)
