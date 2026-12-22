#!/bin/sh
# NIRUNANOK2's post hook: it writes the XDG autostart entry for the service
# (and keeps an entry the user wrote), and replaces a running service with
# the new program. Offline, with a fake service.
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
BIN=$TEST/bin
mkdir -p "$BIN"
printf '#!/bin/sh\necho "$*" >> %s/started\n' "$TEST" > "$BIN/nirunanok2d"
chmod 755 "$BIN/nirunanok2d"
unset NIRUX_SYSTEM_ROOT

# No session (no NIRUWM of this user): the entry, but no service.
printf '#!/bin/sh\nexit 1\n' > "$BIN/pgrep"; chmod 755 "$BIN/pgrep"
PATH=$BIN:$PATH app_post_nirunanok2
sleep 0.3
[ ! -e "$TEST/started" ] || fail 'the service was started outside a session'
rm -f "$XDG_CONFIG_HOME/autostart/nirunanok2d.desktop"

export NIRUX_NANOK2_ANY_SESSION=1
app_post_nirunanok2
ENTRY=$XDG_CONFIG_HOME/autostart/nirunanok2d.desktop
grep -qx 'Exec=nirunanok2d' "$ENTRY" || fail 'no Exec line'
grep -qx 'TryExec=nirunanok2d' "$ENTRY" || fail 'no TryExec line (a removed extra must not start)'
i=0; while [ ! -s "$TEST/started" ] && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
grep -qx -- '--replace' "$TEST/started" || fail 'the service was not replaced'

# An entry the user wrote is kept.
printf '[Desktop Entry]\nType=Application\nExec=nirunanok2d\nHidden=true\n' > "$ENTRY"
app_post_nirunanok2
grep -qx 'Hidden=true' "$ENTRY" || fail "the user's entry was overwritten"

app_spec_builtin nirunanok2 | grep -qx 'post nirunanok2' || fail 'app spec has no post nirunanok2'
grep -q 'reapertheme|niruchess|nirutank|nirunanok2|niruvault)' "$SOURCE/nirux" || fail 'apps_post does not run the nirunanok2 hook'
sync_item_roots nanok2 | grep -qx '.config/nirux/nanokontrol2' || fail 'nirux sync has no nanok2 item'
echo 'nirunanok2-autostart: ok'
