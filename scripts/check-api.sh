#!/bin/bash
# Checks the 1.x stability promise in STABILITY.md in two steps:
#   1. every public enum is classified there (Closed, Open or Namespace), so a new enum cannot arrive without a decision;
#   2. `swift package diagnose-api-breaking-changes` finds no break in either library against a baseline tag, unless the
#      package's major version is higher than the baseline's (a major release may break).
# Usage: scripts/check-api.sh [baseline-tag]   (default: the newest version tag)
# Needs macOS: DesignTokensSwiftUI cannot be compared elsewhere. Exits 0 only if both steps pass; 2 if it cannot run.
# Provisional breaks listed in scripts/api-breakage-allowlist.txt (one exact message per line, as the tool prints it after
# "API breakage: ") are ignored; the file is absent while there are none.
set -u
cd "$(dirname "$0")/.."

if [ "$(uname -s)" != "Darwin" ]; then
    echo "check-api.sh needs macOS (DesignTokensSwiftUI is an empty target elsewhere)."
    exit 2
fi

status=0

# 1. Enum classification -----------------------------------------------------------------------------------------------
# A public enum is "public enum Name" or "public indirect enum Name" at any nesting depth.
enums=$(grep -rhoE '^[[:space:]]*public (indirect )?enum [A-Za-z0-9_]+' Sources/DesignTokens Sources/DesignTokensSwiftUI \
    | sed -E 's/.*enum //' | sort -u)
if [ -z "$enums" ]; then
    echo "FAILED  found no public enums: the pattern or the paths are wrong"
    exit 2
fi
missing=""
for name in $enums; do
    # Listed as `Name` in backticks in STABILITY.md.
    if ! grep -qF "\`$name\`" STABILITY.md; then
        missing="$missing $name"
    fi
done
if [ -n "$missing" ]; then
    echo "FAILED  public enums not classified in STABILITY.md (add each to Closed, Open or Namespaces):"
    for name in $missing; do echo "  $name"; done
    status=1
else
    echo "ok      $(echo "$enums" | wc -l | tr -d ' ') public enums, all classified in STABILITY.md"
fi

# 2. API break against the baseline ------------------------------------------------------------------------------------
baseline="${1:-$(git tag --list --sort=-v:refname | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | head -1)}"
if [ -z "$baseline" ]; then
    echo "FAILED  no baseline tag to compare against"
    exit 2
fi
current=$(sed -nE 's/.*static let version = "([0-9]+)\.[0-9]+\.[0-9]+".*/\1/p' Sources/DesignTokens/DesignTokens.swift)
base_major="${baseline%%.*}"
if [ -z "$current" ]; then
    echo "FAILED  cannot read DesignTokens.version"
    exit 2
fi

allow=()
if [ -s scripts/api-breakage-allowlist.txt ]; then
    allow=(--breakage-allowlist-path scripts/api-breakage-allowlist.txt)
fi

echo "== API against $baseline (package major $current, baseline major $base_major)"
output=$(swift package diagnose-api-breaking-changes "$baseline" --products DesignTokens --products DesignTokensSwiftUI ${allow[@]+"${allow[@]}"} 2>&1)
code=$?
echo "$output" | grep -E 'No breaking changes|breaking changes? detected|API breakage' || true
if [ $code -ne 0 ]; then
    if [ "$current" -gt "$base_major" ]; then
        echo "note    the package major ($current) is above the baseline's ($base_major): breaks are allowed"
    else
        echo "FAILED  breaking changes against $baseline without a major version bump"
        status=1
    fi
else
    echo "ok      no breaking changes against $baseline"
fi
exit $status
