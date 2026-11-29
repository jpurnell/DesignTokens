# Session summary: handoff of the Editorial approved-design report (no DesignTokens code this session)

| Date | Phase | Status |
| :--- | :--- | :--- |
| 2026-11-14 | Handoff only | COMPLETED (nothing shipped in this repo) |

Nothing in DesignTokens changed in this session. `main` is `7cc3266` (Components 0.14.0), level with `origin/main`, working tree clean. The session's
work was the swift-oauth beta.11 rollout (swift-oauth, SwiftMCPServer, SwiftPushHub, FleetWatch, VaultMCP); this note exists because a subagent
report about the BusinessMath-UI Editorial charts was delivered into the session and needs somewhere to live.

## The report (EDIT2, "Editorial approved design"), as received
A subagent spawned about four days earlier (it ran 371 million ms) handed back, on 2026-11-13, a patch making the Editorial charting path match the
approved Hybrid chart under Swiss, in both the SVG and SwiftUI renderers. These are the subagent's claims; none of them was re-run here.
- Reported changes: new `Editorial/Renderers/EditorialMarks.swift`; edits to `SVGChartRenderer`, `EditorialLineChartView`, `ChartFrame`, `EditorialSmallMultiples`,
  `EditorialStyle`, `ChartSpec`; `emphasis:` and `referenceLines:` on `BarChart`, `Histogram`, `IndexedLineChart`; 53 new tests in `EditorialApprovedDesignTests.swift`.
- Reported results: 220 tests in its suites passed with 0 warnings; the full run had 8 failures in suites it did not own, attributed to DesignTokens changes in its worktree
  (`LegacyThemeEquivalenceTests` Swiss cases, `StandardChartStructureTests.categoricalSwissDefersToTheTheme`,
  `StandardChartSVGEquivalenceTests.swissDrawsAWeightThreeRuleBelowTheTitle`).
- Reported equivalence: FT and Economist archetype hashes unchanged; House unchanged except 12 PNGs that now draw a reference-line label; SVG horizontal bars with a reference
  line now draw a vertical line at the value (an existing bug fixed, outside the pinned fixtures).

## What was checked here, and what it showed
- The patch file the report names (`scratchpad/patches2/edit2.patch`) **no longer exists**; `patches/`, `patches2/`, `patches3/` and several sibling scratch
  directories are empty. The worktree it names (`Tools/DesignTokens-bmui`) is gone too.
- BusinessMath-UI `main` (`1fd1d5f`, tag `v0.8.0`, 2026-11-10) already contains `EditorialMarks.swift` and `EditorialApprovedDesignTests.swift`, and the history of that
  file runs from `aeedb30` ("align the charts to the approved Swiss and Apple Hybrid design") through rounds 3 to 7. The report is therefore most likely the
  record of work that was merged and released on 2026-11-10, delivered late, not new work waiting to land. **Not verified:** I did not diff the report's
  claims against `main` line by line, so any part of the patch that was not merged is unaccounted for.
- `quality-gate` in this repo: PASSED, 51 of 51 checkers, at `7cc3266`. I read the closing lines only and did not count warnings.

## Open items the report named (check each against current `main` before acting)
- SwiftUI: categorical y-axis labels (horizontal bars, heatmap rows) sit at the top of each band; House did the same before the change. The SVG is correct. The
  report called this the main open SwiftUI defect and said named ticks, centred labels, `preset: .aligned` and removing `position(by:)` all failed.
- `emphasis:` and `referenceLines:` were not added to the waterfall, stacked and tornado archetypes. `FanReferenceLine` unification belongs to the Charts side.
- DesignTokens gaps: Swiss `gapAfter` is 8 where the approved drawing is about 10, and the subtitle and plot gaps are tight; there is no theme field for the
  heatmap key size or the grouped-series label gap (hard-coded 160 x 8 pt and an estimated 0.58 em text width).
- The value axis tops out at 80 rather than 60 over a 0 to 70 domain, because the nice-ticks step rounds out.
- Swift Charts `.ratio` is relative to 0.7 of the slot; the code passes `barWidthRatio / 0.7`, which depends on Charts internals.

## Capability map
`project/capability_map.md` is unchanged: no capability shipped, changed interface or was removed in this repo this session.

## Next step
Decide whether the report's open items still apply. First step: read the current Swiss `gapAfter` in `Sources/DesignTokens/Theme/` and run the BusinessMath-UI
suites against `main`; if the 8 named tests fail there, they are the work, and if they pass, the report is already fully absorbed and can be closed.

## Blockers / decisions needed
None blocking. One question for the owner: should the Swiss title-block gap move from 8 to about 10 to match the drawing (a visible change to every Swiss chart)?
