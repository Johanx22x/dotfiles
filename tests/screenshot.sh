#!/usr/bin/env bash
# desktop-screenshot: does the clipboard survive everything that can go wrong?
#
# Every case here is something the old `hyprshot` binds got wrong on a real
# desktop: cancelling put a zero-byte PNG on the clipboard, and each extra press
# stacked another selector.
#
# NO COMPOSITOR. slurp, grim, satty, hyprpicker, wl-copy and notify-send are
# stubs, because the questions are about what the script does with their answers
# -- and because the real ones would draw on, copy to and notify whoever runs
# this.
#
# IT CHECKS THAT IT CAN FAIL. The same cases are run over copies of the script
# with one safeguard removed each, and a copy that still passes is a failure.
#
# Run it from anywhere:  tests/screenshot.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

mkdir -p "$SANDBOX"/{stubs,run,home,tree/bin,tree/lib}
cp "$REPO/bin/.local/lib/desktop-lib.sh" "$SANDBOX/tree/lib/"
cp "$REPO/bin/.local/bin/desktop-screenshot" "$SANDBOX/tree/bin/"
# No freeze: an unknown compositor is the path that skips it.
printf '#!/bin/sh\necho unknown\n' > "$SANDBOX/tree/bin/compositor"

stub() { printf '#!/usr/bin/env bash\n%s\n' "$2" > "$SANDBOX/stubs/$1"; }
# shellcheck disable=SC2016  # expanded by the stubs, not here
{
    stub slurp 'echo x >> "$T/slurps"; sleep "${SLURP_TAKES:-0}"
case $SLURP in
    cancel) echo "selection cancelled" >&2; exit 1 ;;
    broken) echo "compositor has no layer-shell" >&2; exit 1 ;;
    *) echo "$SLURP" ;;
esac'
    stub grim '[[ $GRIM == ok ]] || exit 1; printf IMAGE > "${@: -1}"'
    # Leaves a child behind holding whatever it inherited, as wl-copy does.
    stub wl-copy 'cat > "$T/clipboard"; sleep 3 >/dev/null 2>&1 &'
    stub satty 'echo "$*" > "$T/satty"; exit "${SATTY:-0}"'
    stub hyprpicker 'exit 1'
    stub notify-send 'echo "$*" >> "$T/notified"'
}
chmod +x "$SANDBOX"/stubs/* "$SANDBOX"/tree/bin/*

export T="$SANDBOX/run" HOME="$SANDBOX/home" XDG_RUNTIME_DIR="$SANDBOX/run"
export PATH="$SANDBOX/stubs:$PATH" DBUS_SESSION_BUS_ADDRESS="unix:path=$SANDBOX/no-bus"
unset XDG_PICTURES_DIR NIRI_SOCKET HYPRLAND_INSTANCE_SIGNATURE

SCRIPT=""
PROBLEMS=()
problem() { PROBLEMS+=("$*"); }

fresh() {
    rm -f "$T"/{slurps,satty,notified,*.lock,*.png}
    printf PRECIOUS > "$T/clipboard"
    export SLURP="0,0 300x200" GRIM=ok SATTY=0 SLURP_TAKES=0
}
shoot() { "$SCRIPT" "$@" >/dev/null 2>&1; }
clipboard_is() { [[ "$(< "$T/clipboard")" == "$2" ]] || problem "$1: the clipboard holds '$(< "$T/clipboard")', not '$2'"; }

cases() {
    PROBLEMS=()

    fresh; shoot copy || problem "copy: failed"
    clipboard_is "copy" IMAGE

    local mode
    for mode in copy annotate; do
        fresh; SLURP=cancel shoot "$mode" || problem "$mode cancelled: reported as an error"
        clipboard_is "$mode cancelled" PRECIOUS
        [[ ! -e $T/satty ]] || problem "$mode cancelled: the editor opened anyway"
        [[ ! -e $T/notified ]] || problem "$mode cancelled: sent a notification"
    done

    fresh; SLURP="5,5 1x1" shoot copy || problem "click: reported as an error"
    clipboard_is "a click without a drag" PRECIOUS

    fresh; if SLURP=broken shoot copy; then problem "slurp broken: passed off as a cancel"; fi
    clipboard_is "slurp broken" PRECIOUS

    fresh; if GRIM=no shoot copy; then problem "grim failed: reported as success"; fi
    clipboard_is "grim failed" PRECIOUS

    fresh
    local i pids=()
    for i in 1 2 3 4 5 6; do SLURP_TAKES=0.5 shoot copy & pids+=($!); done
    for i in "${pids[@]}"; do wait "$i" || true; done
    [[ "$(wc -l < "$T/slurps")" == 1 ]] || problem "six presses: $(wc -l < "$T/slurps") selectors"

    # The stub wl-copy from that one is still alive, like the real one would be.
    shoot copy || true
    [[ "$(wc -l < "$T/slurps")" == 2 ]] || problem "the next press: still locked out"

    fresh; shoot annotate || problem "annotate: failed"
    [[ -e $T/satty ]] || problem "annotate: the editor never opened"
    clipboard_is "annotate" PRECIOUS

    fresh; SATTY=1 shoot annotate || true
    clipboard_is "satty crashed" IMAGE

    ! compgen -G "$T/*.png" >/dev/null || problem "a temporary image was left behind"
}

SCRIPT="$SANDBOX/tree/bin/desktop-screenshot"
cases
if (( ${#PROBLEMS[@]} )); then
    printf 'screenshot: FAIL %s\n' "${PROBLEMS[@]}" >&2
    exit 1
fi

# name, then a sed expression that takes the safeguard out
MUTANTS=(
    "no lock"              's/^flock -n 9 .*$/:/'
    "wl-copy keeps lock"   's/"\$SHOT" 9>&-$/"$SHOT"/; s/^exec 9>&-$/:/'
    "cancel is an error"   's/\*"selection cancelled"\*/*never*/'
    "a click is a capture" 's/^(( BASH_REMATCH.*$/:/'
    "grim is trusted"      's/^if ! grim \(.*\) 9>&- .*$/grim \1 || true; if false; then/'
    "satty is trusted"     's/^    copy_shot || die "satty failed.*$/    :/'
)
SCRIPT="$SANDBOX/tree/bin/mutant"
for (( i = 0; i < ${#MUTANTS[@]}; i += 2 )); do
    sed "${MUTANTS[i + 1]}" "$SANDBOX/tree/bin/desktop-screenshot" > "$SCRIPT"
    chmod +x "$SCRIPT"
    if cmp -s "$SCRIPT" "$SANDBOX/tree/bin/desktop-screenshot"; then
        echo "screenshot: FAIL the mutant '${MUTANTS[i]}' changed nothing -- its sed no longer matches" >&2
        exit 1
    fi
    cases
    if (( ${#PROBLEMS[@]} == 0 )); then
        echo "screenshot: FAIL the mutant '${MUTANTS[i]}' passed every case" >&2
        exit 1
    fi
done

echo "screenshot: the clipboard survives, and $(( ${#MUTANTS[@]} / 2 )) broken copies were caught"
