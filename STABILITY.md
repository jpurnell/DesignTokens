# Stability: what 1.0.0 promises

From 1.0.0 this package follows [Semantic Versioning](https://semver.org) for the **contract** described here.

- A removal, a rename, a signature change or a behaviour change that makes code that compiled stop compiling, or stop meaning
  the same thing, is a **major** release.
- A new capability that cannot do either is a **minor** release.
- A fix is a **patch**.
- Anything outside the contract can change in a minor release; the changelog says so under a "Provisional" heading.

1.0.0 itself is 0.29.2 with a new version number: `swift package diagnose-api-breaking-changes 0.29.2` reports no breaking
change in either library. The promise is new; the code is not.

## The three tiers

| Tier | Meaning | A break is |
|---|---|---|
| **Stable** | Frozen at 1.0.0 and checked by machine (see "How it is checked"). | a major release |
| **Provisional** | Public and documented, and allowed to change in a minor release. Listed by name below. | a minor release, with a "Provisional" changelog line |
| **Internal** | Not a product, or not public. | no promise |

## Swift API

SwiftPM lets a consumer depend on products, so the products decide who can see what.

| Product | Tier | Notes |
|---|---|---|
| `DesignTokens` | **Stable**, except the Provisional list | The core every consumer imports. Foundation-only (`FoundationEssentials` where it exists) and no package dependencies. |
| `DesignTokensSwiftUI` | **Stable**, except the Provisional list | Apple platforms; an empty target elsewhere. |
| `design-tokens` (executable) | **Stable: flags and exit codes only** | `emit`, `list`, `--all`, `--theme <id>`, `--scope <selector>`, `--components`, `--format <name>[,<name>]`, a trailing output directory. What it prints to the terminal is not part of the contract. |
| `DesignTokensChrome`, `SwissGalleryScenes`, `SkinsGalleryKit`, `swiss-gallery`, `skins-gallery` | **Internal** | Not products, or tools rather than API. |

### Provisional

These are public, documented and allowed to change in a minor release, because they track surfaces that are still being
measured or built out:

- Emitters for surfaces other than the web: `GTKEmitter`, `GlassEmitter`, `SlidesEmitter`, `ANSIEmitter`, `IconEmitter`,
  `GalleryEmitter`, `TumblrEmitter`, `TumblrThemeEmitter`, `BlogChecker`, `BlogStamp`, and the files they write.
- The `banner` and `chip` recipe **values** of the five skinned themes (the recipe types are Stable; the values are data).
  See "Values are not frozen".

### Enums

Adding a case to a public enum breaks a consumer's exhaustive `switch`. So every public enum with cases is one of two kinds:

- **Closed.** Gains no case without a major release. A consumer may switch on it exhaustively.
- **Open.** May gain a case in a minor release. A consumer must write `@unknown default` when switching on it.

**Closed:** `Appearance`, `Side`, `Severity`, `AxisLabelPlacement`, `EdgeStacking`, `ScrollArrowPlacement`, `ControlShape`.

**Open** (every other public enum with cases): `AppearanceSupport`, `BarFill`, `BlogStatus`, `CVDKindName`, `CVDState`,
`CardChrome`, `ChartRuleViolation`, `Check`, `ChipShape`, `ChipTone`, `ColorRole`, `ColorToken`, `ComponentState`,
`CornerRadius`, `EmphasisDefault`, `Fidelity`, `FontFamilyRef`, `FontPlan`, `GeneratedFormat`, `GeneratorError`,
`GlassEmitError`, `GridlineStyle`, `IconError`, `Kind`, `LineEnd`, `MarkFill`, `Mode`, `NumberKind`, `PairSelection`,
`PlatformTextStyle`, `Reason`, `Resolved`, `Rule`, `ScalePolicy`, `Scope`, `SeriesLabeling`, `StatusKind`,
`StatusTreatment`, `Style`, `SurfaceError`, `SurfaceLayer`, `SurfaceLayerPaint`, `SurfaceRole`, `SwissCardChrome`,
`SwissSegmentedPresentation`, `SwissTableNarrow`, `SystemColorName`, `SystemFontDesign`, `ThemeEmitError`, `ThemeError`,
`ThemedButtonRole`, `TitleRulePosition`, `Tone`, `TumblrThemeError`, `TypeRole`, `TypeStyle`, `UIInk`, `UIRole`,
`ValidationAppearance`, `ValidationInputError`, `ValueLabels`, `Weight`, `WindowControl`.

**Namespaces** (an `enum` with no cases, used to group functions; there is nothing to switch on): `ANSIEmitter`,
`BlogChecker`, `Breakpoints`, `BrowserSupport`, `CSSEmitter`, `ComponentsCSSEmitter`, `DesignTokens`,
`DesignTokensSwiftUI`, `Fingerprint`, `FontStack`, `GTKEmitter`, `GalleryBackdrop`, `GalleryEmitter`, `Generator`,
`GlassEmitter`, `Grid`, `IconEmitter`, `JSONEmitter`, `KeyValueGeometry`, `NoTextRoles`, `Palette`, `Radius`,
`SlidesEmitter`, `Snapshot`, `SurfaceCSS`, `SwissEqualGridArrangement`, `SwissFlowArrangement`, `SwissLedger`,
`SwissTableCopy`, `SwissTableGeometry`, `SwissTableSelectionRule`, `SwissTableSorting`, `SwissTableTree`,
`TerminalColour`, `ThemeCSSEmitter`, `ThemeCodec`, `ThemeFont`, `ThemeIdentity`, `ThemeJSONEmitter`, `ThemeValidator`,
`TumblrCommand`, `TumblrEmitter`, `TumblrThemeEmitter`, `ValidationThresholds`.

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
| Theme ids | The 16 registered ids. Removing or renaming one is a major release; adding one is a minor release. |

**Provisional:** a custom property only some skins declare (window frame, title bar, scroll bar, menu, dock and the like),
the `themes/<id>.gtk*` files, `.glass.swift`, `.slides.*`, `.ansi.txt`, `themes/<id>.icons/`, `gallery/` and the Tumblr output.

### Values are not frozen

Every colour, length, radius, shadow, font stack and the look of a skin may change in a minor release. A design system exists
to change them, and an app that hard-codes `#FF8D28` is wrong. The version in the header comment of every generated file
changes on every release.

### Decode permissive, emit strict

`ThemeCodec` decodes a theme whatever its `id` says. The emitters and the validator refuse an `id` that is not a slug
(`ThemeEmitError.invalidID`) and escape the strings a theme supplies. A program that takes theme JSON from outside should
check the id itself; the emitters' refusal is part of the contract, and loosening it would be a major release.

## Visible changes to a default

A change to how an existing control looks, in an existing theme, with no change to any signature, is outside what a compiler
can check. In a minor release it is allowed only if **all** of these hold:

1. A parameter or call restores the previous look exactly.
2. The changelog has a "Changed (visible)" entry that names the control, the themes affected and the opt-out.
3. The gallery's baseline pictures are updated in the same commit.
4. A skin with measured recipes is unaffected, unless the change corrects a measurement.

A new look for a skinned theme, or for a control older than two minor releases, ships first as an opt-in, and the default
changes in the next major release. Otherwise the change is a major release. A change to colour values, or to the
`Snapshot.systemRelease` label after re-measuring, is a minor release with a changelog line.

## Platforms and builds

These are not API, and each has broken once before, so each is part of the contract:

- The core links `FoundationEssentials` only where it exists, builds for WebAssembly (`scripts/check-wasm.sh`) and for Linux
  (`scripts/check-linux.sh`), and has no package dependencies.
- The declared platform floors (macOS 10.15, iOS 13, tvOS 13, watchOS 6) are pinned by a test. Raising one is a major release.
  watchOS is declared but has not been built from this repository; treat it as best effort.
- The minimum toolchain (`swift-tools-version: 6.2`) and a build on Xcode 26.6 (`.github/workflows/older-toolchain.yml`).
  Raising the minimum is a major release.
- The browser floor for the CSS: Chrome 111, Edge 111, Safari 16.2, Firefox 113.
- The generators are deterministic: the same input gives the same bytes, with no clock and no locale.

## How it is checked

- `scripts/check-api.sh` runs `swift package diagnose-api-breaking-changes` for both libraries against the latest tag, and
  fails a pull request that breaks either without a major version bump. It also checks the enum lists above.
- `ContractNamesTests` compares the emitted custom properties, `dt-` classes, JSON key paths and theme ids with the lists in
  `Tests/DesignTokensTests/Contract/Golden/`. A name removed, or added without editing the list, fails the test.
- `JSONRoundTripTests` decodes every theme's JSON and a Swiss file frozen at 1.0.0.
- `StableSurfaceTests`, in both test targets, uses the public API without `@testable`.
- `VersionConsistencyTests` fails when `DesignTokens.version` and the newest `CHANGELOG.md` heading differ.
