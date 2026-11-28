#!/usr/bin/env bash
# Screenshots the skins gallery in headless Chrome, one picture per theme and appearance, and compares them with the last pictures
# you accepted on this machine. It catches what the string tests cannot: a scene that is present in the markup and unstyled on screen.
#
#   scripts/gallery-shot.sh                 render, compare with the baseline, exit 1 if anything changed
#   scripts/gallery-shot.sh --accept        render and take the new pictures as the baseline (after you have looked at them)
#   scripts/gallery-shot.sh --scale 2       the same at 2x (the scale is in each picture's name; 1 is the default)
#
# The first run has no baseline: it takes one and exits 0. Pictures are never committed (Generated/ holds only generated text, and the
# live-system reference captures stay in the owner's scratchpad); they live under .build/gallery-shots by default.
#
# A theme with both appearances is shot light and dark (pinned with data-theme, so the picture does not depend on the machine's setting);
# a light-only theme is shot light, a dark-only theme dark.
#
# Environment:
#   CHROME                    the browser to run (default: Google Chrome on macOS, else google-chrome or chromium on PATH)
#   GALLERY_SHOT_OUT          where pictures go (default .build/gallery-shots): baseline/ is the accepted set, new/ the latest run
#   GALLERY_SHOT_THEMES       theme ids to shoot (default: every theme in the gallery)
#   GALLERY_SHOT_TOLERANCE    percent of pixels allowed to differ before a picture counts as changed (default 0; needs python3 and Pillow)
#   GALLERY_SHOT_WIDTH, GALLERY_SHOT_HEIGHT   window size (default 1300 x 3400, tall enough for the longest skin)
#
# Exit codes: 0 same or accepted, 1 something changed or went missing, 2 the script could not run (no browser, no gallery).
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
INDEX="$REPO/Generated/gallery/index.html"
OUT="${GALLERY_SHOT_OUT:-$REPO/.build/gallery-shots}"
TOLERANCE="${GALLERY_SHOT_TOLERANCE:-0}"
WIDTH="${GALLERY_SHOT_WIDTH:-1300}"
HEIGHT="${GALLERY_SHOT_HEIGHT:-3400}"
SCALE=1
ACCEPT=0

while [ $# -gt 0 ]; do
    case "$1" in
        --accept) ACCEPT=1 ;;
        --scale) shift; SCALE="${1:?--scale needs a value (1, 1.5, 2 or 3)}" ;;
        *) echo "gallery-shot: unknown argument $1" >&2; exit 2 ;;
    esac
    shift
done

if [ ! -f "$INDEX" ]; then
    echo "gallery-shot: $INDEX does not exist; run: swift run design-tokens Generated" >&2
    exit 2
fi

browser="${CHROME:-}"
if [ -z "$browser" ]; then
    if [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ]; then
        browser="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    elif command -v google-chrome >/dev/null 2>&1; then browser="$(command -v google-chrome)"
    elif command -v chromium >/dev/null 2>&1; then browser="$(command -v chromium)"
    fi
fi
if [ -z "$browser" ] || [ ! -x "$browser" ]; then
    echo "gallery-shot: no browser to run. Set CHROME to a Chrome or Chromium executable (got: ${browser:-nothing})." >&2
    exit 2
fi

# the themes and the appearances each has, read from the page itself so the script cannot disagree with it
pairs="$(grep -o 'data-theme="[a-z0-9_+-]*" data-appearances="[A-Za-z]*"' "$INDEX" | sed -E 's/data-theme="([^"]*)" data-appearances="([^"]*)"/\1 \2/')"
if [ -z "$pairs" ]; then
    echo "gallery-shot: found no themes in $INDEX" >&2
    exit 2
fi
wanted=" ${GALLERY_SHOT_THEMES:-} "

NEW="$OUT/new"
BASE="$OUT/baseline"
rm -rf "$NEW"
mkdir -p "$NEW"
profiles="$(mktemp -d)"
trap 'rm -rf "$profiles"' EXIT

while read -r id appearances; do
    if [ -n "${GALLERY_SHOT_THEMES:-}" ] && [[ "$wanted" != *" $id "* ]]; then continue; fi
    case "$appearances" in
        both) shots="light dark" ;;
        lightOnly) shots="light" ;;
        fixedDark) shots="dark" ;;
        *) echo "gallery-shot: $id has unknown appearances '$appearances'" >&2; exit 2 ;;
    esac
    for appearance in $shots; do
        hash="theme=$id&appearance=$appearance"
        if [ "$SCALE" != "1" ]; then hash="$hash&scale=$SCALE"; fi
        file="$NEW/$id-$appearance-${SCALE}x.png"
        # A fresh profile each time: a browser still shutting down holds its profile, and the next launch would hand over to it and exit.
        # Headless Chrome writes the picture and then often crashes in its own teardown (non-zero exit after ten seconds), so the picture is
        # what counts: wait for the browser to say it wrote it, or to exit, then stop it.
        profile="$profiles/$id-$appearance"
        log="$profiles/log-$id-$appearance.txt"
        "$browser" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$profile" \
            --window-size="$WIDTH,$HEIGHT" --screenshot="$file" "file://$INDEX#$hash" >"$log" 2>&1 &
        pid=$!
        for _ in $(seq 1 300); do
            if grep -q "bytes written" "$log" 2>/dev/null; then break; fi
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.2
        done
        pkill -P "$pid" 2>/dev/null || true
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        if [ ! -s "$file" ]; then
            echo "gallery-shot: the browser wrote no picture for $id ($appearance):" >&2
            tail -5 "$log" >&2
            exit 2
        fi
    done
done <<< "$pairs"

# how many percent of pixels differ, or "?" when it cannot be measured (no python3 or Pillow, or not a picture)
percent_different() {
    python3 - "$1" "$2" <<'PY' 2>/dev/null || echo "?"
import sys
from PIL import Image, ImageChops
a, b = Image.open(sys.argv[1]).convert("RGB"), Image.open(sys.argv[2]).convert("RGB")
if a.size != b.size:
    print("100"); sys.exit(0)
diff = ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v else 0)
count = sum(1 for v in diff.getdata() if v)
print("%.3f" % (100.0 * count / (a.size[0] * a.size[1])))
PY
}

status=0
if [ ! -d "$BASE" ]; then
    mkdir -p "$BASE"
    for picture in "$NEW"/*.png; do
        cp "$picture" "$BASE/"
        echo "baseline  $(basename "$picture" .png)"
    done
    echo "gallery-shot: no baseline existed, so this run is it ($BASE)"
    exit 0
fi

for picture in "$NEW"/*.png; do
    name="$(basename "$picture" .png)"
    if [ ! -f "$BASE/$name.png" ]; then
        echo "new       $name"
    elif cmp -s "$picture" "$BASE/$name.png"; then
        echo "same      $name"
    else
        percent="$(percent_different "$picture" "$BASE/$name.png")"
        if [ "$percent" != "?" ] && awk "BEGIN { exit !($percent <= $TOLERANCE) }"; then
            echo "same      $name  ($percent% of pixels differ, within the $TOLERANCE% tolerance)"
        else
            echo "changed  $name  ($percent% of pixels)"
            status=1
        fi
    fi
done
for picture in "$BASE"/*.png; do
    name="$(basename "$picture" .png)"
    id="${name%-*-*}"   # drop the trailing -<appearance>-<scale>x
    if [ ! -f "$NEW/$name.png" ] && { [ -z "${GALLERY_SHOT_THEMES:-}" ] || [[ "$wanted" == *" $id "* ]]; }; then
        echo "missing   $name"
        status=1
    fi
done

if [ "$ACCEPT" = 1 ]; then
    rm -rf "$BASE"
    mkdir -p "$BASE"
    cp "$NEW"/*.png "$BASE/"
    echo "gallery-shot: accepted $(ls "$NEW" | wc -l | tr -d ' ') pictures as the baseline"
    exit 0
fi
if [ "$status" = 1 ]; then
    echo "gallery-shot: something changed. Look at $NEW, then run again with --accept to keep it as the baseline."
fi
exit "$status"
