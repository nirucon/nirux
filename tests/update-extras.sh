#!/bin/sh
# nirux update brings the selected vendor extras (NIRUX AUDIO) to their pins
# in the same run; the nightly update only says what to run. Offline, with
# stand-ins for nirux-core and the extras round.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_LIBRARY=1 XDG_CONFIG_HOME=$TEST/home/.config
mkdir -p "$HOME"
# shellcheck disable=SC1091
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
STATE=$TEST/state
mkdir -p "$STATE"
EXTRAS_SELECTED=$STATE/extras-selected
printf 'nirux-audio\nreaper-suite\n' > "$EXTRAS_SELECTED"
PENDING='nirux-audio 0.37.0'
extras_core() { [ "$1" = pending ] && printf '%s\n' "$PENDING"; }
extras_update() { echo ran >> "$TEST/updated"; }
unset NIRUX_SYSTEM_ROOT
# shellcheck disable=SC2034 # read by vendor_extras_after_update
operation=update

# shellcheck disable=SC2034 # read by vendor_extras_after_update
NIRUX_AUTO=0
out=$(vendor_extras_after_update)
[ -f "$TEST/updated" ] || fail "an interactive update did not update the extras: $out"
printf '%s\n' "$out" | grep -q 'Updating the selected extras: nirux-audio 0.37.0' || fail "no note: $out"
rm -f "$TEST/updated"

NIRUX_AUTO=1
out=$(vendor_extras_after_update)
[ ! -f "$TEST/updated" ] || fail 'the nightly update ran the extras installers'
printf '%s\n' "$out" | grep -q 'Run: nirux extras update' || fail "the nightly update did not say what to run: $out"

# shellcheck disable=SC2034
NIRUX_AUTO=0
PENDING=
out=$(vendor_extras_after_update)
[ ! -f "$TEST/updated" ] && [ -z "$out" ] || fail "nothing pending, yet: $out"

# A failing extras round does not fail the update.
PENDING='nirux-audio 0.37.0'
extras_update() { exit 1; }
out=$(vendor_extras_after_update) || fail 'a failed extras round failed the update'
printf '%s\n' "$out" | grep -q 'did not finish' || fail "no note about the failed round: $out"
grep -q 'vendor_extras_after_update' "$SOURCE/src/50-release.sh" || fail 'the apply does not run the step'
echo 'update-extras: ok'
