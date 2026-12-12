# Stability

What a 1.x release promises, and what it leaves free to change.

## Overview

From 1.0.0 the package follows Semantic Versioning for a contract of three tiers: **Stable** (a break is a major release),
**Provisional** (a break is a minor release, with a changelog line) and **Internal** (no promise). The Stable surface is the
public API of `DesignTokens` and `DesignTokensSwiftUI`, the `design-tokens` command's flags, and the names and structure of
the files it writes: custom property names, `dt-` classes, the top two levels of the JSON keys and the theme ids. Colour,
length and font *values* are not frozen.

A public enum is either **closed** (gains no case without a major release) or **open** (a consumer writes `@unknown default`).
A stored property added to a public struct arrives as a defaulted parameter on its existing initialiser.

`STABILITY.md` at the root of the repository is the full statement, with the lists of closed and open enums and the
Provisional emitters. `scripts/check-api.sh` checks it against the previous tag.
