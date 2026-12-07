#!/bin/sh
# Variables read by the sourced nirux library:
# shellcheck disable=SC2034
# Automatic rollback (docs/design/nirux-core.md, section 5) with the real
# nirux and nirux-core: two logins die before NIRUWM's session is healthy,
# and the third goes back to the previous program generation together with
# the configuration from before the update that installed the failing one.
#   sh tests/auto-rollback.sh [PATH-TO-NIRUX-CORE]   (or NIRUX_CORE=PATH)
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
CORE=${1:-${NIRUX_CORE:-}}
[ -n "$CORE" ] && [ -x "$CORE" ] || { echo 'auto-rollback: skipped (give the path of a built nirux-core)'; exit 0; }
TEST=$(mktemp -d)
# Store files are read-only; their directories are not.
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_DATA_HOME=$HOME/.local/share
export DBUS_SESSION_BUS_ADDRESS=disabled: NIRUX_MIRROR=none
unset DISPLAY NIRUX_CORE
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT"
STATE=$NIRUX_PREFIX/share/nirux
BIN=$NIRUX_PREFIX/bin
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
gen() { # NAME VERSION
  g=$STATE/generations/$1
  mkdir -p "$g/bin" "$g/apps"
  printf 'schema 1\nsuite %s\n' "$2" > "$g/manifest"
  printf '#!/bin/sh\necho "niruwm %s"\n' "$2" > "$g/bin/niruwm"
  sed "s/^VERSION=.*/VERSION=$2/" "$SOURCE/nirux" > "$g/bin/nirux"
  cp "$CORE" "$g/bin/nirux-core"
  chmod 755 "$g/bin/niruwm" "$g/bin/nirux" "$g/bin/nirux-core"
}
gen 1.0.0-a 1.0.0
gen 2.0.0-b 2.0.0
ln -s "$STATE/generations/2.0.0-b" "$STATE/current"
ln -s "$STATE/generations/1.0.0-a" "$STATE/previous"
mkdir -p "$BIN"
for p in niruwm nirux nirux-core; do ln -s "$STATE/current/bin/$p" "$BIN/$p"; done

# The configuration 1.0.0 used, its snapshot as `nirux update` takes it, and
# what the update to 2.0.0 made of it.
mkdir -p "$XDG_CONFIG_HOME/niruwm"
printf 'format = 1\n' > "$XDG_CONFIG_HOME/niruwm/config.toml"
(NIRUX_LIBRARY=1; . "$SOURCE/nirux"; snapshot_create update 1.0.0 2.0.0 '') >/dev/null
printf 'format = 2\n' > "$XDG_CONFIG_HOME/niruwm/config.toml"

login() { PATH="$BIN:$PATH" nirux-core session begin 2>> "$TEST/session.log"; }
[ "$(login)" = 2.0.0-b ] || fail 'the first login did not run 2.0.0'
# A healthy login clears the count.
"$BIN/nirux-core" session ok --generation 2.0.0-b
login >/dev/null
login >/dev/null
[ "$(readlink "$STATE/current")" = "$STATE/generations/2.0.0-b" ] || fail 'rolled back after one failed login'
# Two logins died; the third goes back.
[ "$(login)" = 1.0.0-a ] || fail "the third login did not go back: $(cat "$TEST/session.log")"
[ "$(readlink "$STATE/current")" = "$STATE/generations/1.0.0-a" ] || fail 'current was not switched'
[ "$(readlink "$STATE/previous")" = "$STATE/generations/2.0.0-b" ] || fail 'previous was not switched'
[ "$("$BIN/niruwm")" = 'niruwm 1.0.0' ] || fail 'the front link does not run 1.0.0'
[ "$(cat "$XDG_CONFIG_HOME/niruwm/config.toml")" = 'format = 1' ] || fail 'the configuration was not restored'
grep -qx 2.0.0 "$STATE/session/bad" || fail '2.0.0 was not recorded as rolled back'
grep -q 'NIRUX 1.0.0 is back' "$STATE/session/notice" || fail 'no notice for the next login'
find "$XDG_STATE_HOME/nirux/snapshots" -name '*before-restore*' | grep -q . || fail 'no safety snapshot of the migrated configuration'
[ ! -e "$STATE/.lock" ] || fail 'the lock was left behind'
printf 'PASS: two failed logins go back to 1.0.0 with its configuration\n'

# The nightly update skips 2.0.0; an update in a terminal does not.
(NIRUX_LIBRARY=1; . "$SOURCE/nirux"; NIRUX_AUTO=1; rolled_back_release 2.0.0) || fail 'the nightly update would install 2.0.0 again'
(NIRUX_LIBRARY=1; . "$SOURCE/nirux"; NIRUX_AUTO=0; ! rolled_back_release 2.0.0) || fail 'a manual update would skip 2.0.0'
printf 'PASS: the nightly update skips the release rolled back from\n'

# Failing on 1.0.0 as well: never back to 2.0.0.
login >/dev/null; login >/dev/null; login >/dev/null
[ "$(readlink "$STATE/current")" = "$STATE/generations/1.0.0-a" ] || fail 'rolled back to a release rolled back from'
printf 'PASS: no rollback to a release rolled back from\n'

# Without the update's snapshot, nothing moves: the programs would run with
# a configuration migrated for the newer release.
rm -rf "$STATE/session" "$XDG_STATE_HOME/nirux/snapshots"
"$BIN/nirux" rollback >/dev/null 2>&1 || fail 'manual rollback failed'
[ "$(readlink "$STATE/current")" = "$STATE/generations/2.0.0-b" ] || fail 'manual rollback did not switch'
login >/dev/null; login >/dev/null; login >/dev/null
[ "$(readlink "$STATE/current")" = "$STATE/generations/2.0.0-b" ] || fail 'rolled back without the configuration snapshot'
grep -q 'no configuration snapshot' "$STATE/session/notice" || fail 'no notice why nothing was rolled back'
printf 'PASS: no rollback without the configuration snapshot of the update\n'
echo 'auto-rollback: ok'
