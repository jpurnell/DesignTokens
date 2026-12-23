# ``DesignTokens``

The design system's values, held once as typed Swift and generated for the surfaces that cannot import Swift.

## Overview

``ColorToken`` names the colour roles, ``Palette`` holds the chart colours (validated for adjacency and colour-vision separation; see ``SwissLedger`` for the slots that fail the lightness band), and ``Rule``,
``Grid`` and ``Radius`` hold the structural metrics. ``CSSEmitter`` and ``JSONEmitter`` turn them into
files; the `design-tokens` executable writes those files into `Generated/`.

System colours here are a snapshot (``Snapshot/systemRelease``). Apple platforms should defer to the
system's own colours and use these values only where the system cannot reach.

## Browser support

The CSS the package emits needs Chrome 111, Edge 111, Safari 16.2 or Firefox 113, and provides no fallbacks; ``BrowserSupport`` lists each feature with its first versions and where it is used, and ``BrowserSupport/Breakpoints`` the size thresholds (a 600 px table stack, a 30 rem key and value stack, 88-base-unit cards). The 600 px breakpoint cannot be a custom property, so an app writing its own responsive rules uses ``BrowserSupport/Breakpoints/narrowMediaQuery``. Since 0.13.0 `components.css` also has a page shell with a sticky navigation column, `dt-prose` for rendered Markdown, `mark`, item meta and columns, banners that hold paragraphs and links, and verified hover, focus, forced-colour and increased-contrast states; for the a host application adoption a usage meter, a page header, a disclosure, form helpers, a light plate, banner actions and long-value modifiers (the class list is in ``ComponentsCSSEmitter``).

## Web list and navigation (0.14.0)

`dt-list--columns` is CSS multi-column layout, so a list reads down each column and shares one rule between rows; `dt-nav__count` puts a count at the end of a `dt-nav__item`; consecutive `dt-nav` groups are spaced from the spacing unit. Multi-column layout is in ``BrowserSupport`` and does not move the page floor.

## A theme is cheap to copy (1.3.0)

``Theme`` keeps its fields in one immutable shared box, so copying one is a retain and holding one in a view's frame costs 8 bytes, not 3.5 KB. It behaves as a value: copies are independent, and equality and hashing compare every field.

## NetNewsWire themes

``NetNewsWireEmitter`` writes a theme as a NetNewsWire article theme bundle (`<Name>.nnwtheme/`: `Info.plist`, `stylesheet.css`, `template.html`, `template7.3.html`). The committed set holds Swiss's (``Generator/netNewsWireThemeIDs``); ``GeneratedFormat/netnewswire`` with `--theme <id>` writes any other.

## Print (1.2.0)

Paper is a design target on equal footing with the screen: ``PrintTokens`` derives a theme's values for print, in points, with contrast guarantees in colour and in grayscale. See <doc:PrintTokensGuide>.

## Topics

### Colour

- ``ColorToken``
- ``Appearance``
- ``Palette``
- ``RGB``

### Structure

- ``Rule``
- ``Grid``
- ``Radius``

### Themes

- ``Theme``
- ``Structure``
- ``ThemePalette``
- ``AppPalette``
- ``AppPaletteSource``
- ``AppPaletteConformance``
- ``LabelRequirement``
- ``ChartRuleViolation``
- ``Adaptive``
- ``ColorValue``
- ``ThemeCodec``
- ``ThemeError``
- ``Theme/all``
- ``SwissLedger``

### Validation

- ``ThemeValidator``
- ``ValidationThresholds``
- ``ValidationInputError``
- ``Finding``
- ``Conformance``
- ``Check``
- ``Severity``
- ``ValidationAppearance``
- ``SeriesMeasurement``
- ``RampMeasurement``

### Colour references and ramps

- ``Ramp``
- ``ColourReference``
- ``AppearanceSupport``
- ``SystemColorName``

### Generated files

- ``CSSEmitter``
- ``JSONEmitter``
- ``ThemeCSSEmitter``
- ``ThemeJSONEmitter``
- ``ComponentsCSSEmitter``
- ``BrowserSupport``
- ``CardChrome``
- ``NetNewsWireEmitter``
- ``NetNewsWireCreator``
- ``NetNewsWireEmitError``
- ``Generator``
- ``GeneratedFile``
- ``GeneratedFormat``
- ``Snapshot``

### Print

- <doc:PrintTokensGuide>
- ``PrintTokens``
- ``PrintOverrides``
- ``PrintInks``
- ``PrintInkMode``
- ``PrintTypeScale``
- ``PrintTextStyle``
- ``PrintRules``
- ``PrintPageGridTokens``
- ``PrintMargins``
- ``PrintBleedTokens``
- ``PrintPageBoxes``
- ``PrintRect``
- ``PrintUnits``
- ``PaperClassName``
- ``PaperClassDefinition``
- ``PerClass``
- ``PrintPaperSize``

### Print images

- ``ImageTokens``
- ``ImageSizeToken``
- ``ImagePositionToken``
- ``CaptionTokens``
- ``MinimumDPIAction``
- ``ImageDPIStatus``
- ``ImageFitDecision``

### Print validation and output

- ``ContrastPair``
- ``ContrastKind``
- ``ContrastFinding``
- ``PrintTokenValidator``
- ``PrintTokenError``
- ``PrintTokensEmitter``
