# Stability: what 1.0.0 promises

From 1.0.0 this package follows [Semantic Versioning](https://semver.org) for the **contract** described here.

- A removal, a rename, a signature change or a behaviour change that makes code that compiled stop compiling, or stop meaning
  the same thing, is a **major** release.
- A new capability that cannot do either is a **minor** release.
- A fix is a **patch**.
- Anything outside the contract (a tool, an internal target) can change without notice.

1.0.0 has the same API as 0.29.2: `swift package diagnose-api-breaking-changes 0.29.2` reports no breaking change in either
library. The promise is new; the code is nearly the same (two behaviour changes are in the changelog).

## Two tiers

| Tier | Meaning | A break is |
|---|---|---|
| **Stable** | Frozen at 1.0.0 and checked by machine (see "How it is checked"). | a major release |
| **Internal** | Not a product, or not public. | no promise |

There is no middle tier. Everything public in a product is Stable; anything not meant to be is not public.

## Swift API

SwiftPM lets a consumer depend on products, so the products decide who can see what.

| Product | Tier | Notes |
|---|---|---|
| `DesignTokens` | **Stable** | The core every consumer imports. Foundation-only (`FoundationEssentials` where it exists) and no package dependencies. |
| `DesignTokensSwiftUI` | **Stable** | Apple platforms; an empty target elsewhere. |
| `design-tokens` (executable) | **Stable: flags and exit codes only** | `emit`, `list`, `--all`, `--theme <id>`, `--scope <selector>`, `--components`, `--format <name>[,<name>]`, `--embed-installed-fonts` (1.4.0), a trailing output directory. What it prints to the terminal is not part of the contract. |
| `DesignTokensChrome`, `SwissGalleryScenes`, `SkinsGalleryKit`, `swiss-gallery`, `skins-gallery` | **Internal** | Not products, or tools rather than API. |

### Emitters for surfaces other than the web

`GTKEmitter`, `GlassEmitter`, `SlidesEmitter`, `ANSIEmitter`, `IconEmitter`, `GalleryEmitter`, `TumblrEmitter`,
`TumblrThemeEmitter`, `BlogChecker` and `BlogStamp` are Stable like the rest: their signatures, and the kinds of file they
write. What they write follows the theme's values, and their coverage grows (GTK does not yet style scroll bars, menus, the dock
or icons); a new selector or a new file is a minor release, and a changed value is not a break.

### Enums

Adding a case to a public enum breaks a consumer's exhaustive `switch`. So every public enum with cases is one of two kinds:

- **Closed.** Gains no case without a major release. A consumer may switch on it exhaustively.
- **Open.** May gain a case in a minor release. A consumer must write `@unknown default` when switching on it.

**Closed:** `Appearance`, `Side`, `Severity`, `AxisLabelPlacement`, `EdgeStacking`, `ScrollArrowPlacement`, `ControlShape`.

**Open** (every other public enum with cases): `AppearanceSupport`, `BarFill`, `BlogStatus`, `CVDKindName`, `CVDState`,
`CardChrome`, `ChartRuleViolation`, `Check`, `ChipShape`, `ChipTone`, `ColorRole`, `ColorToken`, `ComponentState`,
`ContrastKind`, `CornerRadius`, `EmphasisDefault`, `Fidelity`, `FontFamilyRef`, `FontPlan`, `Format`, `GeneratedFormat`,
`GeneratorError`, `GlassEmitError`, `GridlineStyle`, `IconError`, `ImageBleedMode`, `ImageDPIStatus`, `ImageFitDecision`,
`ImageHeightBasis`, `Kind`, `LineEnd`, `MarkFill`, `MinimumDPIAction`, `Mode`, `NetNewsWireEmitError`, `NumberKind`, `PairSelection`,
`PaperClassName`, `PlatformTextStyle`, `PrintInkMode`, `PrintTokenError`, `Reason`, `Resolved`, `Rule`, `ScalePolicy`,
`Scope`, `SeriesLabeling`, `StatusKind`, `StatusTreatment`, `Style`, `SurfaceError`, `SurfaceLayer`, `SurfaceLayerPaint`,
`SurfaceRole`, `SwissCardChrome`, `SwissSegmentedPresentation`, `SwissTableNarrow`, `SystemColorName`, `SystemFontDesign`,
`ThemeEmitError`, `ThemeError`, `WideGamutError`, `ThemedButtonRole`, `TitleRulePosition`, `Tone`, `TumblrThemeError`, `TypeRole`, `TypeStyle`,
`UIInk`, `UIRole`, `ValidationAppearance`, `ValidationInputError`, `ValueLabels`, `Weight`, `WindowControl`.

**Namespaces** (an `enum` with no cases, used to group functions; there is nothing to switch on): `ANSIEmitter`,
`BlogChecker`, `Breakpoints`, `BrowserSupport`, `CSSEmitter`, `ComponentsCSSEmitter`, `DesignTokens`, `DesignTokensSwiftUI`,
`Fingerprint`, `FontStack`, `GTKEmitter`, `GalleryBackdrop`, `GalleryEmitter`, `Generator`, `GlassEmitter`, `Grid`,
`IconEmitter`, `InstalledFonts`, `JSONEmitter`, `KeyValueGeometry`, `NetNewsWireEmitter`, `NoTextRoles`, `Palette`, `PrintTokenValidator`, `PrintTokensEmitter`,
`PrintUnits`, `Radius`, `SlidesEmitter`, `Snapshot`, `SurfaceCSS`, `SwissEqualGridArrangement`, `SwissFlowArrangement`,
`SwissLedger`, `SwissTableCopy`, `SwissTableGeometry`, `SwissTableSelectionRule`, `SwissTableSorting`, `SwissTableTree`,
`TerminalColour`, `ThemeCSSEmitter`, `ThemeCodec`, `ThemeFont`, `ThemeIdentity`, `ThemeJSONEmitter`, `ThemeValidator`,
`TumblrCommand`, `TumblrEmitter`, `TumblrThemeEmitter`, `ValidationThresholds`, `WineThemes`.

`scripts/check-api.sh` fails if a public enum is in none of these three lists, so a new enum cannot arrive without a
decision.

### Initialisers

A stored property added to a public struct arrives as a **defaulted parameter appended to its existing public initialiser**,
and the previous labels keep compiling. A new property that cannot have a default is a major release.

### Deprecation

Anything to be removed in a major release is marked `@available(*, deprecated, message:)` in a minor release and listed in
the changelog first: at least one minor release of warning before the removal.

## Emitted files

A web page, a stylesheet or a JSON consumer writes against names the compiler cannot see, so the **names and structure** of
what the emitters write are part of the contract.

**Stable:**

| Artifact | What is frozen |
|---|---|
| `tokens.css`, `themes/<id>.css` | The custom properties every theme declares (`--label`, `--label-rgb`, `--accent`, `--series-1` and the rest), the `:root` and dark-selector structure (`data-theme`, `data-bs-theme`, `prefers-color-scheme`), and the order of the blocks (the dark scheme wins over the light contrast block). |
| `components.css` | The `dt-` class names and the markup each expects. |
| `tokens.json`, `themes/<id>.json` | The top two levels of key names (`palette.accent`, `structure.type`, `surfaces.recipes`, and so on). |
| Theme JSON as **input** | A theme JSON written by any 1.x decodes in every later 1.x. |
| Every kind of file `Generator` writes | `themes/<id>.css`, `.json`, `.gtk.css`, `.gtk-dark.css`, `.gtk-settings.ini`, `.glass.swift`, `.slides.*`, `.ansi.txt`, `.icons/*.svg`, the Tumblr files and the gallery files, as listed in `Tests/DesignTokensTests/Contract/Golden/file-kinds.txt`. Dropping a kind is a major release; adding one is a minor release. |
| Theme ids | The 16 registered ids. Removing or renaming one is a major release; adding one is a minor release. |

**Not in the contract:** which extra custom properties a skin declares beyond the shared set (a window frame, a title bar, a
scroll bar, a menu, the dock). They are part of that skin's look. Only what every theme declares is promised.

### Values are not frozen

Every colour, length, radius, shadow, font stack and the look of a skin may change in a minor release. A design system exists
to change them, and an app that hard-codes `#FF8D28` is wrong. The version in the header comment of every generated file
changes on every release.

### Theme ids are checked on the way in and on the way out

An `id` is a slug: 1 to 64 lower-case ASCII letters, digits, `-`, `_` or `+`, starting with a letter or digit, with no `--`. It
ends up in a selector, a stamp, a comment and a file name, and a theme can arrive from outside. So `ThemeCodec.decode` (and
`JSONDecoder` on a `Theme`) refuses any other id with a `DecodingError`, and the emitters and the validator refuse it too
(`ThemeEmitError.invalidID`), and escape the strings a theme supplies. A theme built in code is not checked until it is emitted.
Loosening either refusal would be a major release.

## A `Theme` is one reference (1.3.0)

`Theme` holds its fields in one immutable, shared box, so a copy is a retain (a `Theme` is 8 bytes, not 3.5 KB) and a view that holds one in its
frame no longer stacks it per copy. It is still a value: a copy is independent, `==` and `hash(into:)` compare every field, and the wire
format, the initialiser's labels and defaults, and every property are unchanged. The layout is not API: what a `Theme` weighs may change in a
minor release, and nothing may depend on its size or on identity.

## Print tokens (1.2.0)

`PrintTokens` and what it holds (`PrintInks`, `PrintTypeScale`, `PrintRules`, `PrintPageGridTokens`, `PrintBleedTokens`, `ImageTokens`,
`PaperClassName`, `PerClass`, `PrintPaperSize`, `PrintOverrides`, `PrintTokenValidator`, `PrintTokensEmitter`, `PrintUnits`) are
Stable like the rest, with one addition to what "a break" means: a **guarantee** is part of the contract, a **value** is not.

**Guarantees, kept through 1.x** (weakening one is a major release; strengthening one is a minor release with a changelog line):

- Every pair in `PrintTokens.pairs` holds in colour and in grayscale for every registered theme: body text 7:1 on the paper, secondary
  text and any text on a fill 4.5:1, a rule or a chart mark 3:1, neighbouring series 1.5:1 apart, a fill's total ink at most 240%.
  `PrintTokens.make(for:overrides:)` refuses an override that breaks one, naming the pair.
- No type is set under 8 pt; no rule is drawn under 0.5 pt; paper is white unless overridden.
- The three paper classes and their short-edge boundaries (504 pt and 720 pt), the aspect names and ratios (`square`, `standard`,
  `photo`, `wide`, `banner`, `portrait`, `portraitPhoto`, `paper`, `paperLandscape`, `letter`), the size names and their spans in
  twelfths (`thumbnail`, `inline`, `half`, `twoThirds`, `full`, `fullBleed`, `hero`), the position names and the fit modes
  (`fill`, `fit`; never a stretch).
- Deriving print tokens never changes a `Theme`, its wire format or any file `Generator` writes: print tokens are derived, not stored.

**Emitted names, frozen:** the top-level keys of `PrintTokensEmitter.json` (`themeID`, `inks`, `grayscaleInks`, `type`, `rules`,
`grids`, `bleed`, `images`, `paperClasses`), the `--print-*` custom properties and the `@page`, `@page compact` and `@page large`
rules of `PrintTokensEmitter.css`, and the pair names (`"text on paper"` and the rest). The emitters are not run by `Generator`, so
there is no new file kind in `Generated/`.

**Values, not frozen:** the derived colours, the authored sizes (body is 10, 10.5 and 12 pt today), margins, the gutter, the default
resolution policy (300 and 150 dpi, the 35% crop cap, `draw` below the minimum), the hairline weights, the bleed and crop-mark
lengths, and how the series are spread across luminance. A change to one is a minor release with a changelog line and may not
weaken a guarantee above.

**Not in 1.x:** CMYK conversion, spot colours and PDF/X. Colour is sRGB; the total-ink screen guards against a flooded fill and
does not predict a printer.

## Visible changes to a default

A change to how an existing control looks, in an existing theme, with no change to any signature, is outside what a compiler
can check. In a minor release it is allowed only if **all** of these hold:

1. A parameter or call restores the previous look exactly.
2. The changelog has a "Changed (visible)" entry that names the control, the themes affected and the opt-out.
3. The gallery's baseline pictures are updated in the same commit.
4. A skin with measured recipes is unaffected, unless the change corrects a measurement.

Otherwise the change is a major release. A change to colour values, or to the `Snapshot.systemRelease` label after
re-measuring, is a minor release with a changelog line.

## Platforms and builds

These are not API, and each has broken once before, so each is part of the contract:

- The core links `FoundationEssentials` only where it exists, builds for WebAssembly (`scripts/check-wasm.sh`) and for Linux
  (`scripts/check-linux.sh`), and has no package dependencies.
- The declared platform floors (macOS 10.15, iOS 13, tvOS 13, watchOS 6) are pinned by a test. Raising one is a major release.
  Both libraries build for macOS, iOS, tvOS, visionOS and watchOS (`scripts/check-platforms.sh`).
- The generated GTK stylesheets load without a parse error under a real GTK 3 and GTK 4 (`scripts/check-gtk.sh`).
- The WebAssembly build stays under a size budget (`scripts/check-wasm.sh`, 5 MB gzipped; 1.0.0 is about 4.2 MB).
- The minimum toolchain (`swift-tools-version: 6.2`) and a build on Xcode 26.6 (`.github/workflows/older-toolchain.yml`).
  Raising the minimum is a major release.
- The browser floor for the CSS: Chrome 111, Edge 111, Safari 16.2, Firefox 113.
- The generators are deterministic: the same input gives the same bytes, with no clock and no locale.

## How it is checked

- `ThemeIDDecodingTests` holds the decoder to the id rule.
- `scripts/check-platforms.sh`, `check-linux.sh`, `check-gtk.sh` and `check-wasm.sh` are run before each release.
- `scripts/check-api.sh` runs `swift package diagnose-api-breaking-changes` for both libraries against the latest tag, and
  fails a pull request that breaks either without a major version bump. It also checks the enum lists above.
- `ContractNamesTests` compares the emitted custom properties, `dt-` classes, JSON key paths and theme ids with the lists in
  `Tests/DesignTokensTests/Contract/Golden/`, as does the list of file kinds the generator writes. A name removed, or added
  without editing the list, fails the test.
- `JSONRoundTripTests` decodes every theme's JSON and a Swiss file frozen at 1.0.0.
- `StableSurfaceTests`, in both test targets, uses the public API without `@testable`.
- `PrintContrastTests` walks every print token pair for every theme in both ink modes with its own reference arithmetic;
  `PrintTokensDerivationTests` holds the override precedence and that a `Theme` is untouched by deriving from it.
- `VersionConsistencyTests` fails when `DesignTokens.version` and the newest `CHANGELOG.md` heading differ.
