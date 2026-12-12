#!/bin/bash
# Loads every generated GTK stylesheet (Generated/themes/*.gtk.css and *.gtk-dark.css) into a real GTK 3 and a real GTK 4
# window on a Linux host over ssh, and fails if GTK reports a CSS parse error or a window does not render. GTK needs a display,
# so the host runs a Broadway daemon (gtk4-broadwayd for GTK 4, broadwayd for GTK 3) and the windows draw into that; no screen
# is needed. The host needs python3 with PyGObject, the Gtk 3.0 and Gtk 4.0 typelibs, and the two daemons.
# Usage: scripts/check-gtk.sh [host]   (default: linux-host.example)
# Exits 0 only if every stylesheet loads with no parse error under both versions; a host that cannot be reached, or that lacks
# GTK, exits 2, never 0.
set -u
cd "$(dirname "$0")/.."
host="${1:-linux-host.example}"
dest="DesignTokens-gtk-check"

if ! ssh -o BatchMode=yes -o ConnectTimeout=10 "$host" true 2>/dev/null; then
    echo "UNREACHABLE  $host"
    exit 2
fi
if ! ssh "$host" 'command -v gtk4-broadwayd >/dev/null && command -v broadwayd >/dev/null && python3 -c "import gi"' 2>/dev/null; then
    echo "NO GTK  $host lacks python3-gi, gtk4-broadwayd or broadwayd"
    exit 2
fi

ssh "$host" "rm -rf $dest && mkdir -p $dest/css" || exit 2
scp -q scripts/gtk-render.py "$host:$dest/" || exit 2
scp -q Generated/themes/*.gtk.css Generated/themes/*.gtk-dark.css "$host:$dest/css/" || exit 2

# Runs on the host. One Broadway display per GTK version; each stylesheet is its own process so a crash names its file.
ssh "$host" "cd $dest && bash -s" <<'REMOTE'
failed=0
total=0
run_version() {
    version="$1"; daemon="$2"; display="$3"
    ($daemon "$display" >/dev/null 2>&1 &)
    sleep 1
    for css in css/*.css; do
        total=$((total + 1))
        out=$(GDK_BACKEND=broadway BROADWAY_DISPLAY="$display" GSK_RENDERER=cairo timeout 30 python3 gtk-render.py "$css" "/tmp/gtk-check-$$.png" "$version" 2>&1)
        code=$?
        errors=$(echo "$out" | grep -E '^css errors: ' | head -1)
        if [ $code -ne 0 ] || [ "$errors" != "css errors: 0" ]; then
            echo "FAILED  $version  $css  (exit $code)"
            echo "$out" | grep -v PyGIWarning | grep -v "from gi.repository" | head -6 | sed 's/^/    /'
            failed=$((failed + 1))
        fi
    done
    pkill -f "$daemon $display"
}
run_version gtk4 gtk4-broadwayd :7
run_version gtk3 broadwayd :8
rm -f /tmp/gtk-check-$$.png
echo "checked $total renders ($(ls css | wc -l | tr -d ' ') stylesheets under GTK 4 and GTK 3), $failed failed"
[ $failed -eq 0 ]
REMOTE
status=$?
[ $status -eq 0 ] && echo "ok       every generated GTK stylesheet loads under GTK 3 and GTK 4 on $host"
exit $status
