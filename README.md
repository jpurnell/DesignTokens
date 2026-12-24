# DesignTokens

The design system's values, held once as typed Swift and generated for every surface that cannot import Swift.

**Status:** 1.5.1 (2026-12-24, as was 1.5.0; 1.4.1 and 1.4.0 were 2026-12-23, 1.3.0 was 2026-12-20, 1.0.0 was 2026-12-11). The public API, the names and structure of the emitted CSS and JSON, and the `design-tokens` flags follow Semantic Versioning; colour, length and font values do not, and [`STABILITY.md`](STABILITY.md) says exactly what is promised. What each release did is in [`CHANGELOG.md`](CHANGELOG.md).

## What it holds

- **Colour roles** (`ColorToken`): the nine SwiftGUIKit roles plus `onAccent` and `link`, each with a light and a dark value.
  A dark value that has not been measured on the snapshot release is `nil` and listed in
  `ColorToken.unmeasuredDark`; it is not guessed. Today that list is empty.
  Increased-contrast values (`increasedContrastLight`, `increasedContrastDark`) are measured on macOS 27.2
  from a real app with Increase Contrast on, for `accent`, `success` and `destructive`. Everything else is
  `nil` (listed in `ColorToken.unmeasuredIncreasedContrast`), not guessed: `label`, `secondaryLabel` and
  `separator` carry alpha, which a hex readout loses; `background`, `secondaryBackground` and `onAccent` are
  this package's own values; `warning` has no system colour; and the measured system `link` has *less*
  contrast than this package's link, so it is deliberately not adopted.
- **Palette** (`Palette`): eight series colours in a fixed order, validated for adjacency and colour-vision separation (it fails the dataviz lightness band for yellow in light and for orange, green, yellow and cyan in dark, and orange, green, yellow and cyan are under 3:1 on the light surface, so those four slots need direct labels in the light and standard dark appearances: `SwissLedger.directLabelSlots`, derived from the Swiss ledger. With Increase Contrast on in dark all eight series are above the dark band, so there every slot needs one: `SwissLedger.slotsNeedingDirectLabels(in:)`), in light (`series`) and dark
  (`seriesDark`, measured) and with Increase Contrast on (`seriesIncreasedContrast`,
  `seriesIncreasedContrastDark`, measured); the sequential ramp, and `sequentialDark` (the same ramp reversed, derived, not
  measured); the diverging ramp (`Palette` has no dark ramp; Swiss's theme authors one, see "Chart alignment"); and Princeton
  orange as a custom accent.
- **Metrics** (`Rule`, `Grid`, `Radius`): rule weights 1, 3 and 8 pt; a 12-column grid with a 16 pt gutter
  and a 4 pt base; container radius 0, control radius 4 pt.

- **Typography** (`FontStack`, `TypeStyle`): SF with a Helvetica fallback as the default; New York and
  Garamond stacks as a switch; six type roles from label to display.

- **Theme model** (0.4.0, additive): `Theme` = `Structure` + `ThemePalette`; `Adaptive` colours (light, dark and
  an increased-contrast value for each); `ColorValue` with alpha; `Theme.swiss`, built from the constants
  above; `AppPalette` composed onto a theme; `ThemeCodec`, a canonical, byte-stable JSON form; numeric
  `TypeStyle` accessors. `Generated/tokens.css` and `tokens.json` are unchanged.

- **Validator and themes** (0.5.0, additive): `ThemeValidator`, a Swift port of the dataviz skill's
  `validate_palette.js` (OKLCH lightness band, chroma floor, colour-vision and normal-vision separation, mark
  and text contrast, ramps, structure), cross-checked under Node against the script itself, which is **not** in this repository (no licence of its own): the
  cross-check (`JavaScriptCrossCheckTests`) and a test that reads the thresholds out of the script's text run only where the script is present
  and its SHA-256 matches the pin (`DATAVIZ_VALIDATOR`, or the dataviz skill directories; see `Tests/DesignTokensTests/Vendored/README.md`),
  and are skipped with a visible reason otherwise (also when Node is absent). A recorded-run test (numbers taken from the script) runs everywhere. `Theme.conformance`:
  `strict`, or a `ledger` / `legacy` ledger of the exact findings (measured values at the validator's displayed rounding):
  a finding that appears, disappears or changes value fails a test; a ledger is not a suppression. A colour change that
  moves no finding is not caught by the ledger: it is caught by the committed `Generated/themes/` files (0.6.0), which a
  test compares with a fresh emit.
  `AppPalette` `entityOrder`: every failing pair must be listed in `labelRequired` and becomes a mandatory direct
  label (`ThemeValidator.requiresDirectLabels`). `Theme.all`: Swiss, House, Princeton, FT and Economist (with
  authored dark variants, our interpretation of those houses), and the four legacy a UI package themes (the
  Default as a labelled snapshot of the system colours), each a `Theme` value that round-trips through
  `ThemeCodec`.
  Swiss's `positive` and `negative` (gain and loss, as text and marks) are the darker text-safe pair, at least 4.5:1 on the Swiss
  background and card surface in every appearance, and deliberately **not** system colours (owner decision 2026-11-09): they name no
  system colour, so `ChartStyle` never defers them to Apple's green and red. `ColorToken.success` and `.destructive`, and so
  `tokens.css`, stay the system colours. Princeton follows Swiss fully (owner decision 2026-11-09, `fix/princeton-follows-swiss`): it has the same text-safe pair, and keeps only its own accent, series and ramps.

- **Emitters and SwiftUI adapter** (0.6.0, additive): `ThemeCSSEmitter` and `ThemeJSONEmitter` write one scoped CSS file
  (`[data-theme-name="<id>"]`: light, `prefers-contrast: more`, dark, and the contrast-dark blocks) and one canonical JSON
  file per theme into `Generated/themes/`; `tokens.css` and `tokens.json` are byte-identical to 0.5.0. A second library,
  `DesignTokensSwiftUI` (`import DesignTokensSwiftUI`), turns a `Theme` into a `ChartStyle`: SwiftUI colours, fonts,
  rule weights (including the title rule), flags, layout, marks and number formats for the current appearance and
  Increase Contrast, with `EnvironmentValues.theme`, `ChartStyleReader` and `.chartTheme(_:)`. See "SwiftUI" below.

- **Review fixes** (0.6.0): `Theme` decoding is strict (an unknown or misspelt key, a dangling colour or ramp reference, a
  negative rule weight, a ramp whose dark and light steps differ in number, a strict theme with ledger entries and dark values that
  contradict the declared appearances are all errors, for a plain `JSONDecoder` as much as for `ThemeCodec`), and `ThemeCodec.encode`
  refuses what decode would refuse. `Theme.composed(with:)` always returns a valid theme: an app palette without dark values makes
  the result light only (what `Theme.princeton` was until it gained dark values). Hex parsing takes ASCII hex digits only. `ThemeValidator.measure(hexes:)`
  throws on a bad hex. Theme JSON written by 0.4.0 (no `conformance`, `extras`, `colourOverrides` or `rampOverrides`) no longer
  decodes; nothing emitted theme JSON before 0.6.0.

- **Chart alignment** (0.6.0; owner decisions 2026-11-09):
  Swiss expresses the approved "Swiss and Apple" chart. Marks are neutral by default and the accent is reserved for emphasis:
  `palette.muted` is the history grey (#B9BBBD / #4E5053; Increase Contrast #8E9196 / #6F7176; 1.84:1 and 2.34:1, ledgered, printed
  values are the relief), `MarkSpec.defaultFill` / `defaultEmphasis` / `emphasisFill`, the title rule above the title (`gapAfter`), a 1.5 pt ink
  baseline, bars 0.7 of the slot, a muted solid hairline target line with an ink label, `LabelSpec.valueHalo`, minimal decimals
  (`NumberFormatSpec.maxDecimals`), margins 6/8/12/8, and an opt-in card border (`Theme.withCardBorder(_:padding:)`, off by default). Swiss's
  sequential and diverging ramps are **grey to orange**, the family of the bars (owner decision 2026-11-09, "Heatmaps and scatter
  grey-to-orange"), each with an authored dark variant; the blue sequential and blue-orange diverging ramps are the named alternates
  `extraRamps["sequentialBlue"]` and `["divergingBlueOrange"]`. Scatter points take the same fills as bars (neutral, the emphasised point in
  the accent) and a colour-encoded third variable uses `sequential`. `Palette.sequential`, `Palette.diverging` and `tokens.css` are unchanged. Every new field defaults to the old behaviour, so House, FT, Economist and the
  legacy themes behave as before; Princeton, a Swiss variant, inherits the new structure. `ChartStyle` exposes all of it
  (`markFill(emphasised:)`, `emphasisColour`, `titleRuleGap`, `referenceColor`, `valueHalo`, `fractionDigits(_:)` and the rest).

Not here: increased-contrast values for the roles listed above as unmeasured (`ColorToken.unmeasuredIncreasedContrast`).

## Print (1.2.0)

Paper is a design target. `PrintTokens.make(for:overrides:)` derives a theme's values for print: inks that hold their contrast on white paper and in grayscale, a type scale in points, a page grid, rule weights, bleed and the numbers an image needs (aspect ratios, sizes in grid columns, a 35% crop cap, 300 and 150 dpi). It adds nothing to `Theme`, so no theme file and no generated file changes.

```swift
let tokens = try PrintTokens.make(for: .swiss)
let grid = tokens.grid(for: .a4)                       // 12 columns, 54 pt margins, 16 pt gutter
tokens.pairs(in: .grayscale)                           // every ink pair, with the ratio it must hold
let json = try PrintTokensEmitter.json(tokens)         // for a reader that is not Swift
```

Three paper classes (compact under 7 in, standard, large from 10 in) choose the sizes. Nothing is set under 8 pt or ruled under 0.5 pt. Colour is sRGB: there is no CMYK conversion or PDF/X. The print kit holds the mechanism (paper, pagination, page templates); this package holds the values and the guarantees. See the "Print tokens" article in the documentation and `STABILITY.md` for what 1.x keeps.

## Platforms

The core library (`DesignTokens`) is Foundation-only (`FoundationEssentials` where that module exists, so it also builds for WebAssembly: `scripts/check-wasm.sh` emits four themes under Node's WASI and compares them byte for byte with `Generated/`; 4.24 MB gzipped stripped, with a 5 MB budget the script enforces; not yet run in a browser from this repository) and builds on Linux (`scripts/check-linux.sh`; the tests hash with swift-crypto there, CryptoKit elsewhere). Last run for the 1.0.0 candidate (2026-12-11) on Ubuntu x86_64 with Swift 6.4.3: the build passes and all 910 tests pass; 0.25.0 to 0.29.1 did not compile there. Nothing builds Linux automatically (it is run by hand before a release), so `CoreFoundationEssentialsTests` reads the core on every platform for calls that `FoundationEssentials` lacks. Foundation-only is a guard against
SwiftUI imports in the core, not a commitment to a Linux GUI (there is none; a future GUI path that consumes the
`Theme` is possible but out of scope). It builds and is tested on macOS. It holds data, not `Color` values: on Apple
platforms a resolver should use the system's own colours (the HIG says not to hard-code them), and the
values here are a labelled snapshot (`Snapshot.systemRelease`) for web, SVG, slides and spreadsheets.

**Apple platforms.** The floors are macOS 10.15, iOS 13, tvOS 13 and watchOS 6. `DesignTokens` and `DesignTokensSwiftUI` build for macOS, iOS, tvOS, visionOS and watchOS (checked with `scripts/check-platforms.sh`, which builds both libraries for each; it exits 2 if a platform's SDK is not installed, so a skip is never read as a pass). All five were built for the 1.0.0 candidate, none run on a device or simulator; tvOS and watchOS had not compiled since 0.27.0 (`onHover`), because nothing ran the check between releases. Platform facts the libraries respect: watchOS has no `Menu` or hardware keyboard, so the segmented control's menu is a `Picker`, the table's sort menu is a button stack, and the table has no key handling there; `Adaptive.dynamicColor` resolves the dark slot on watchOS; tvOS and watchOS have no pasteboard, so `SwissTableCopy.isSupported` is false there and a table offers no Copy command; and tvOS has no large-title text style, so `.largeTitle` resolves to its largest, `title1`. `scripts/check-gtk.sh` loads every generated GTK stylesheet into a real GTK 3 and GTK 4 window on a Linux host over ssh (headless, through Broadway) and fails on any CSS parse error. The one place the package starts a child process (`posix_spawn`, for the headless-Chrome blog check) is its own target, `DesignTokensChrome`, empty outside macOS and Linux, so the libraries above carry no call that tvOS or watchOS mark unavailable. `ChromeBlogFetcher` moved there from `DesignTokens`; nothing outside this repository used it.

## Generating the files

```
swift run design-tokens emit --all Generated      # or just: swift run design-tokens Generated
swift run design-tokens emit --theme ft Generated # one theme's pair only
swift run design-tokens emit --format ansi,slides Generated  # only those kinds (css, json, tumblr, ansi, slides, components, gtk, icons, gallery, swiftui, netnewswire)
swift run design-tokens emit --theme house --format netnewswire Generated  # any theme's NetNewsWire bundle (uncommitted)
swift run design-tokens emit --components Generated          # only components.css
swift run design-tokens list                      # the registered theme ids
```

writes `Generated/tokens.css` and `Generated/tokens.json` (the default look), `Generated/components.css` (0.12.0) and, for every theme in `Theme.all`,
`Generated/themes/<id>.css` and `<id>.json`, plus Swiss's Tumblr block `themes/swiss.tumblr.css` and the NetNewsWire theme bundles `themes/<id>.netnewswire/<Name>.nnwtheme/` for Swiss, FT, Economist and Legacy Accessible (see below). All are committed, and a test fails if any differs from a fresh emit or if
`Generated/` holds a file that is not generated, so regenerate and commit after changing a value.

### NetNewsWire themes

`NetNewsWireEmitter` writes a theme as a NetNewsWire article theme: a folder `<Name>.nnwtheme/` holding `Info.plist`, `stylesheet.css`,
`template.html` and `template7.3.html` (7.3 and later, which also places the article's primary media and enclosures). Double-click the
folder, or drag it onto NetNewsWire, to install it. The committed set has Swiss, FT as "Pink Sheet", Economist as "Dismal Scientist", and Legacy Accessible, under
`Generated/themes/<id>.netnewswire/`. The two papers carry reader names (`NetNewsWireEmitter.readerNames`) so a reader's theme list names
neither; their identifiers are still the ids'. Fonts are named, not embedded: a face shows where it is installed and falls back where it
is not. A face installed under another name is named both ways (`NetNewsWireEmitter.alsoInstalledAs`): Pink Sheet asks for "Financier
Display", then "Financier Display VF". `swift run design-tokens emit --theme <id> --format netnewswire <directory>` writes any other theme's.

For your own devices, `--embed-installed-fonts` (with `--format netnewswire`) writes each named face this Mac has installed into the
stylesheet as an `@font-face` with a base64 `data:` source, since NetNewsWire loads nothing from a theme folder. Then an iPhone or iPad without
the fonts still shows them. The faces are licensed, so the generator refuses any directory inside the working directory (`Generated` included).
The stylesheet's header lists what it embedded, says which faces were not installed, and notes that the bundle is not for distribution:

```bash
swift run design-tokens emit --theme ft --format netnewswire --embed-installed-fonts ~/NetNewsWire-local
```

- The identifier is `com.jpEnterprises.<id>`, from the id alone, so renaming a theme does not make NetNewsWire see a new one. `Version`
  is the release as one integer (`major * 10000 + minor * 100 + patch`: 1.3.0 is 10300), so it rises with every release.
- Colour: background, ink, secondary ink, link, accent (the blockquote bar), rule and surface (code), from the theme's first appearance,
  with its dark appearance under `prefers-color-scheme: dark` where it has one (a light-only theme gets no invented dark colours) and its
  increased-contrast values under `prefers-contrast: more`.
- Type: body text from the body role, the article title from the title role, headings from the heading role, feed name, byline and
  captions from the label role, code from the monospace role. Sizes are relative to body text, so the reader's text-size setting scales
  them. The theme's face comes first, then its fallbacks; no font is bundled.
- Rules: the theme's title rule, above or below the title in its own weight and colour (Economist's red 1 px rule above, Swiss's 3 px ink
  rule above); hairlines between header, body and footer.
- Creator: `NetNewsWireCreator.standard` names the owner as creator, with a 2026 copyright; pass another to
  `NetNewsWireEmitter.emit(_:creator:)` for a bundle under another creator.
- Not written: surfaces, patterns, window chrome and icons. An article reader has type, colour and rules.

### The skins gallery

Open `Generated/gallery/index.html` in a browser (it works from `file://`; nothing is fetched from the network). It links every theme and shows one components scene under the theme you pick; the choice is kept in the URL hash (`index.html#theme=platinum`). It also shows each skin's window, menu, scroll bar and dock scenes, and a state control (Rest, Hover, Pressed, Focus, Disabled) that holds every control in that state (`#theme=platinum&state=active`). It also has the role-by-state matrix, per-skin provenance (what each skin was built from and what was not measured) and backdrops (`&backdrop=grey4`). Scale (1x to 3x, with a labelled 1.5x) and appearance (System, Light, Dark) are in the header too (`&scale=2&appearance=dark`). `scripts/gallery-shot.sh` screenshots every theme in headless Chrome and compares them with the pictures you last accepted (`--accept`), to catch an unstyled scene the string tests cannot. Still to come: the manual cross-browser matrix. It shows what the emitters write, so it proves the stylesheets apply, not that a skin matches its operating system. `swift run design-tokens emit --format gallery Generated` writes only these files.

Each theme also gets a terminal table and slide files (below). A theme's CSS is scoped to `[data-theme-name="<id>"]`, so several themes can coexist on a page. A light-only theme has no
dark blocks; the dark selectors honour `data-theme` and `data-bs-theme` on the element or any ancestor.

## SwiftUI

```swift
import DesignTokensSwiftUI

ContentView().chartTheme(.swiss)                 // sets \.theme and \.chartStyle

ChartStyleReader { style in                      // always current for its own environment
    Text("Revenue").chartText(.title, in: style).foregroundStyle(style.ink)
}
```

`ChartStyle(theme:colorScheme:contrast:)` resolves a theme for the live appearance. A colour that stands for an Apple
system colour defers to it (HIG) when the theme declares both appearances; every other colour is the theme's stored
value. The default theme in the environment is `Theme.legacyDefault`, not Swiss: no default look changes before the
owner has seen the contact sheets. macOS 14, iOS 17, visionOS 1.

The CSS has `@media (prefers-contrast: more)` blocks (light, then `and (prefers-color-scheme: dark)`, then the
explicit dark selectors), ordered so the dark scheme wins over the light contrast block and the dark contrast
block wins over the standard dark values.

## An app's own palette (0.8.0, text roles in 0.9.0)

An app keeps its accent and series on Swiss's structure by declaring them in one file that conforms to `AppPaletteSource`, and tests them
with `#expect(WinePalette.validate().isConformant)`. The palette carries its own ledger of exact findings, exactly as the built-in themes do;
nothing is suppressed. `maxSeriesPerChart`, `labelTogether` and `chartViolations(plotting:labelled:)` state the app's chart rules as code, and
`palette.theme()` feeds the CSS, JSON and ANSI emitters.

**An app's whole look as a theme (1.5.0).** When the palette is the app's whole look rather than colours on Swiss, it can be a `Theme` of its
own: a theme now carries the same series rules (`ThemePalette.seriesOrder`, `maxSeriesPerChart`, `labelTogether`, `chartViolations`), colours
may carry Display P3 values beside their measured sRGB, and `Structure.system` is the platform's own look (Dynamic Type styles, Swift Charts'
defaults). The six wine themes (`wine-red` … `wine-system`, `WineThemes`) are a host application's looks carried
in this way, unchanged and with its ledger.


0.9.0 adds text: `textRoles` (status and secondary text, measured as text at 4.5:1 and never as chart marks), `textSurfaces` (the backgrounds your
text is drawn on, so the guarantee holds on yours and not only on Swiss's), `AppTextRole` and `AppPaletteSource.text(_:)` (one typed source the
views read, cross-checked by `validate()`), and `RGB.contrastRatio(with:)` / `meetsAA(on:)` so an app writes no WCAG of its own. The SwiftUI
`\.theme` default is now Swiss..

## Web components and the Console theme (0.12.0, 0.13.0, 0.14.0)

**0.13.0 adds** (all `dt-` classes, theme properties only): a page shell with a sticky navigation column (`dt-shell`, `dt-shell__nav`, `dt-shell__main`, `dt-nav`, `dt-nav__heading`, `dt-nav__item[aria-current]`; one column and a wrapped nav row under 600 px); `dt-prose` for unclassed rendered Markdown (`h1` to `h6`, lists, `blockquote`, `code`, `pre`, `table` with a hairline header and tabular numerals, `hr`, `a`, `mark`, `img`); `mark` and `dt-mark` (a tint derived from `accent` with `color-mix()`, because the palette has no highlight role); list items with a trailing count (`dt-item--meta`, `dt-item__main`, `dt-item__meta`) and `dt-list--columns` (CSS columns that read down each column, one rule between rows, one column under 600 px; reworked in 0.14.0, which also adds `dt-nav__count`, a trailing count in a nav item, and spaces consecutive `dt-nav` groups); `dt-banner` holding paragraphs and links; `[hidden]` always wins over a component's `display`; and corrected hover, active, focus, invalid, disabled, forced-colours and increased-contrast states (see `CHANGELOG.md`). For the a host application adoption: `dt-meter` (a `role="meter"` track, fill and figure, five tones), `dt-header` (title and links at the start, session at the end, on the 12-column grid), wrapping `dt-chip` (with `dt-chip--nowrap`) and `dt-checkline`, a non-wrapping `dt-stat__figure` (figure and unit: `13<span class="dt-stat__unit">d</span>`), `dt-input--auto` and `dt-select--auto`, `dt-form` and `dt-form--inline`, `dt-disclosure` (a `<details>` with a count and an optional scrolling body), `dt-plate` (a light surface for a QR code in any theme), `dt-banner__head` and `dt-banner__actions`, and `dt-long` and `dt-long--truncate`. Every registered theme is a public static property (`Theme.swiss`, `.house`, `.princeton`, `.ft`, `.economist`, `.legacyDefault`, `.legacyDark`, `.legacyFinancial`, `.legacyAccessible`, `.console`), as well as `Theme.all` and `Theme.named(_:)`.

`Generated/components.css` is one stylesheet for any web page, written only in terms of a theme's custom properties (`var(--ink)`, `--rule`, `--radius-container`, `--card-border`, the `--type-*` roles, the `--list-*` tokens). Link a theme (`themes/swiss.css`, `themes/console.css`) and `components.css`, set `data-theme-name` on `<html>` (and `data-theme="light|dark"` to pin an appearance), and use the `dt-` classes (`dt-section`, `dt-kv`, `dt-table`, `dt-chip`, `dt-banner`, `dt-segmented`, `dt-button`, `dt-input`, `dt-card`, `dt-grid`...; the list is in `ComponentsCSSEmitter`'s documentation). A `dt-cards` grid of `dt-card`s is an equal-height grid of entity summaries in every theme (three across a 1200 px page, one on a phone), with `dt-stats` setting each card's two or three facts as a small capital label over a large figure; the theme's `cardChrome` decides the card's dress: flat with the section rule across the top under Swiss (`ruled`), a hairline-bordered surface under Console (`bordered`), with the same markup. A `dt-list` of `dt-item`s is plain rows in every theme, and a `dt-table` stacks into cards below 600 px. The registered themes are now `swiss`, `house`, `princeton`, `ft`, `economist`, the four legacy themes and `console` (fixed-dark navy, monospaced, cards: the former a host application page).

## Skins: themes for a whole OS (0.15.0)

A skin is a `Theme` that also carries `surfaces: SurfaceSet?`: per-component, per-state recipes (layers of fill, gradient, pattern and shadow; per-side edges drawn outside in; corner radius; ink; a scale policy that keeps pixel art on whole scales) that `ThemeCSSEmitter` writes as scoped rules for the `dt-` components and `GTKEmitter` writes as GTK CSS. Three are shipped and registered: `Theme.system7` (1-bit), `Theme.platinum` (Mac OS 8, the live 24-bit values) and `Theme.openstep` (OPENSTEP 4.2). Each has buttons, fields, window frame and title bar (active and inactive), scroll bars (rest, pressed, inactive), menus (bar, dropdown, lit row, separator, submenu arrow, disabled rows), a dock where the OS has one, and original icon artwork; fonts name the original face first and fall back honestly, and none is bundled. Values are read from emulated or captured systems and recorded, with what was not measured, in `docs/SkinMeasurements.md`. Water (Mac OS X 10.0's look in its 10.3 refinement) and Liquid Glass are skins too: `Theme.water` and `Theme.liquidGlass`. The floor for these files is Chrome 111, Edge 111, Safari 16.2 and Firefox 113.

## Browser support

The CSS the package emits is written for current browsers and **no fallbacks are provided**: a browser older than the floor is not supported, and gets whatever its parser makes of rules it does not know.

**The floor for a page that links `tokens.css` or a theme file and `components.css`: Chrome 111, Edge 111, Safari 16.2, Firefox 113.** `color-mix()` (in `components.css`, and in `themes/openstep.css` for the dock tile's translucent shade) sets the floor in every engine; container queries come one release behind it. The theme files alone have the same floor. The Tumblr block (`themes/swiss.tumblr.css`) is separate and needs Chrome 105, Edge 105, Safari 15.4, Firefox 121, because it uses `:has()`.

Sources: the first unprefixed, unflagged version of each feature in `@mdn/browser-compat-data` 8.1.8 (the data behind MDN's compatibility tables), read from the npm registry on 2026-11-10; MDN's pages for `color-mix()` and `@container` (both Baseline "widely available", May 2023 and February 2023) as a cross-check. Edge is Chromium-based from 79. Verified in a browser: Chrome only, headless (see `CHANGELOG.md`, 0.12.0); Safari and Firefox are not tested here, so those columns are the compatibility data's, not an observation.

| Feature (note) | Chrome / Edge | Safari | Firefox | Used in |
|---|---|---|---|---|
| color-mix() (ThemeCSSEmitter writes it for a translucent surface colour; OPENSTEP's dock tile shade is one, so its theme file uses it) | 111 / 111 | 16.2 | 113 | themes, components |
| @container size queries, container-type | 105 / 105 | 16 | 110 | components |
| :focus-visible (the skins draw a keyboard focus ring in their theme files) | 86 / 86 | 15.4 | 85 | themes, components, tumblr |
| @media (prefers-contrast) | 96 / 96 | 14.1 | 101 | themes, components, tumblr |
| @media (forced-colors) (added 0.13.0; the system colours Highlight and HighlightText it uses are in every browser since 1.0) | 89 / 79 | 16 | 89 | components |
| @media (hover: hover) (added 0.13.0) | 38 / 12 | 9 | 64 | components |
| text-decoration-thickness | 89 / 89 | 12.1 | 70 | components, tumblr |
| @media (prefers-reduced-motion) (in themes since the default button's pulse (unreleased), which is written only for a reader who has not asked for reduced motion) | 74 / 79 | 10.1 | 63 | themes, components, tumblr |
| @keyframes and animation (the pulse of a default button (unreleased); the stylesheet's only motion) | 43 / 12 | 9 | 16 | themes |
| @media (prefers-color-scheme) | 76 / 79 | 12.1 | 67 | themes, tumblr |
| color-scheme property | 81 / 81 | 13 | 96 | themes, components, tumblr |
| Multi-column layout (column-width, column-gap, break-inside) (added 0.14.0) | 50 / 12 | 10 | 65 | components |
| image-rendering: pixelated (added 0.13.0; themes with pattern surfaces, unreleased) | 41 / 79 | 10 | 93 | themes, components |
| clamp() | 79 / 79 | 13.1 | 75 | themes, tumblr |
| min() and max() (in themes since the concentric corner radius of a nested glass surface (unreleased)) | 79 / 79 | 11.1 | 75 | themes, components, tumblr |
| @supports (a glass theme's solid fallback for a browser with no backdrop filter (unreleased)) | 28 / 12 | 9 | 22 | themes |
| backdrop-filter (a glass theme's blur and saturation, with the -webkit- prefix for Safari 16.2 (unreleased); prefers-reduced-transparency, which swaps it for a solid, is read by Chrome 118 and Safari 17.2 and ignored before them) | 76 / 79 | 9 | 103 | themes |
| Custom properties and var() | 49 / 15 | 9.1 | 31 | themes, components, tumblr |
| calc() (in themes since a fixed control height and a default-button ring (unreleased)) | 26 / 12 | 7 | 16 | themes, components, tumblr |
| Grid with minmax() and repeat(auto-fit) (Firefox 76 is when repeat(auto-fit) takes more than one column in a repeated track) | 57 / 16 | 10.1 | 76 | components |
| gap in flex layouts (in themes that draw a title bar (unreleased)) | 84 / 84 | 14.1 | 63 | themes, components, tumblr |
| Logical sizes (inline-size, block-size, min-inline-size, min-block-size) (in themes with a default-button ring (unreleased)) | 57 / 79 | 12.1 | 41 | themes, components |
| padding-inline, padding-block | 87 / 87 | 14.1 | 66 | components |
| border-inline-start, padding-inline-start and -end | 69 / 79 | 12.1 | 41 | components |
| position: sticky (added 0.13.0) | 56 / 16 | 13 | 32 | components |
| inset-inline-start, inset-block-start (added 0.13.0; OPENSTEP's dock label uses them in its theme file) | 87 / 87 | 14.1 | 63 | themes, components |
| clip-path: inset() | 55 / 79 | 10.1 | 54 | components |
| accent-color (Safari 15.4 to 26.1 implements it without keeping a minimum contrast for the control (MDN lists that as partial); full from 26.2) | 93 / 93 | 15.4 | 92 | components |
| appearance | 84 / 84 | 15.4 | 80 | components |
| overflow-wrap: anywhere | 80 / 80 | 15.4 | 65 | components |
| font-variant-numeric | 52 / 79 | 9.1 | 34 | components, tumblr |
| attr() in content | 2 / 12 | 3.1 | 1 | components |
| #RRGGBBAA hexadecimal colours | 62 / 79 | 10 | 49 | themes |
| :has() | 105 / 105 | 15.4 | 121 | tumblr |
| aspect-ratio | 88 / 88 | 15 | 89 | tumblr |
| env() safe-area insets | 69 / 79 | 11.1 | 65 | tumblr |

Older features the CSS also uses (attribute and structural selectors, `box-shadow`, `transition`, `justify-self`, `text-align: start`) are below every floor above. `ThemeCSSEmitter` writes `color-mix()` for a translucent surface colour; OPENSTEP's dock shade is the one registered theme that has one.

### Breakpoints

All from the emitted CSS, and a test fails if this section disagrees with it.

- **600 px** (`@media (max-width: 600px)`, a viewport width, in `components.css`): the table stacks to labelled blocks (each cell carries `data-label`), `dt-col-*` grid helpers go to one column, the page shell becomes one column with a wrapped navigation row, and `dt-list--columns` becomes one column. It is the width at which `SwissTable` stacks. **It cannot be a custom property** (`var()` is not substituted inside a media query), so an app that writes its own responsive rules should use the same value, `@media (max-width: 600px)`; in Swift it is `BrowserSupport.Breakpoints.narrowMediaQuery`, and a test holds it to the emitted CSS.
- **30 rem** (`@container (max-width: 30rem)`, the width of the key and value list's container): a key and value row puts the label above the value.
- **88 base units = 352 px** (`--card-min`, at the 4 px base unit): the narrowest a card is in the `dt-cards` auto-fit grid, so three cards fit a 1200 px page with its padding and a phone gets one column. It is the same in every theme; the theme changes only the card's chrome.
- Tumblr block only: **960 px** and **720 px** (`@media (max-width: ...)`).

## Swiss components for SwiftUI (0.10.0, 0.11.0)

`DesignTokensSwiftUI` has the pieces an app would otherwise write itself: UI type roles (`.uiText(.label)`, `.uiFigure()`), `SwissCard`,
`OutlinedChip`, `SwissSection`, `KeyValueRow`, `SwissSegmentedControl`, `StatusBanner`, `SwissTable`, and Toggle, LabeledContent, Form and text
field styles. All read the theme, the colour scheme, the contrast setting and Dynamic Type, and none holds a literal colour or radius.
`AppPalette(background:surface:)` lets an app declare its own window, which charts then sit on and ink is measured against.
`swift run swiss-gallery <folder>` renders every component, light and dark. The components' public API is documented in the DocC catalogue.

0.11.0 closes what the dashboard still hand-rolled after porting onto 0.10.0: `UIRole.section` and `.cardTitle` with a measured size ordering (a Mac section heading is 17 pt, a phone's 20),
`SwissCard` borderless in a `SwissEqualGrid` with the footer pinned to the row's bottom, `SwissFlowLayout`, a `SwissTable` with selection, copy, tree rows, `sortBy` and a stacked
layout for phone widths and accessibility sizes (and cells that draw nothing no longer shift the columns), `Adaptive.dynamicColor`, square `OutlinedChip`s, `.caution` and `.warning` statuses, and a
`SwissSegmentedControl` that becomes a menu rather than break words. `swift run swiss-gallery <folder>` draws the new scenes; `GalleryRenderTests` draws them on an iOS Simulator.

## Terminal and slides (0.7.0)

`themes/<id>.ansi.txt` is a terminal role table, one block per colour slot (`light`, `light-increased`, `dark`, `dark-increased`; a
light-only theme has the first two, a fixed-dark theme the last two). Each row is `role kind hex truecolor c256 c16 glyph ascii note`,
where the three colour columns are SGR parameter lists (`38;2;255;141;40`, `38;5;208`, `33`; `48;...` for the `background` and
`surface` rows). The 256-colour column is the nearest xterm entry from indices 16 to 255 (cube, then greys; never the user's own
0 to 15), the 16-colour column the nearest of xterm's default sixteen, both by squared RGB distance with ties to the lowest index.
Status is never colour alone: `positive` is `▲` (ASCII `+`), `negative` `▼` (`-`), `warning` `!`; an absent value is `.`. It is a role
table, not a terminal theme: it does not set the terminal's background.

`themes/<id>.slides.txt` is the colour and font list for Keynote and PowerPoint templates (hex per slot, series, then the fifteen type
roles with font chain SF Pro Text, SF Pro, Helvetica Neue, Helvetica, Arial). `themes/<id>.slides.colors.<appearance>.xml` (light, dark) and
`themes/<id>.slides.fonts.xml` are DrawingML `<a:clrScheme>` and `<a:fontScheme>` documents, the roots of PowerPoint's Theme Colors and
Theme Fonts files; the mapping (dk1 to lt2, accent1 to 6, hlink) is in the `SlidesEmitter` documentation. They have been checked for
well-formedness and mapping, not opened in Keynote or PowerPoint, and no `.thmx` / `.potx` package or Keynote theme is produced.

## The Tumblr full theme (0.7.0)

The block alone gives a blank page: Tumblr's *Edit HTML* needs a whole document. `Generated/themes/swiss.tumblr.html` is one: the
markup the block's selectors expect, every Tumblr tag block the blog uses, and the generated block (with its stamp) in the single
`<style>`. Replace the editor's contents with it. The blog's own values are not in the package: the wordmark (default Tumblr's `{Title}`),
a parent-site link, a `rel="me"` link and a Google Tag Manager id (default none) are options of `design-tokens tumblr --full`, validated.
`check-blog` reads the stamp from this document too. It has not been opened in Tumblr's editor by this tooling.

## The Tumblr block

```
swift run design-tokens tumblr --theme swiss      # writes Generated/themes/swiss.tumblr.css (also written by `emit`)
swift run design-tokens tumblr --full --wordmark NAME --gtm GTM-XXXX --parent-url URL --parent-label TEXT --rel-me URL   # also the full theme document, tumblr.html
swift run design-tokens check-blog                # is the blog's pasted block the current one? (the theme, template and hash decide; the package version alone does not)
```

The blog gets a generated block that the owner pastes by hand into the Tumblr theme's `<style>` element (not a linked
stylesheet). It is CSS only: the theme's colour for light, dark and `prefers-contrast: more`, rule weights, grid, type
roles and fonts as custom properties, then fixed selectors for the blog's classes and Tumblr's own, with no colour
literal. The Tumblr tags, the analytics snippet and the `<link>` elements stay in the theme HTML, which the block
assumes keeps its class names (listed in the block's header). The block's first lines carry a stamp (theme id,
DesignTokens version, template revision, hash of the theme's canonical JSON), also in `--theme-stamp`.

`check-blog` loads the live page in headless Chrome (a plain `curl` gets 403 and a bot challenge, so it needs a local
Google Chrome), reads the stamp from the `<style>` elements and compares it with the current theme. Exit codes: 0
current, 1 stale, 2 unstamped, 3 garbled stamp, 4 page could not be read. `--html-file` checks a saved page instead.
As of 2026-11-09 the live blog already uses the Swiss draft but has no stamp, so it reports unstamped. Nothing has been
rendered in Tumblr or pasted by this tooling.

## Requirements

Swift 6.2 or later.
