#!/bin/sh
# systemd 256+ freezes user.slice before sleep, and a frozen greeter X server
# then hangs the console switch. NIRUX writes a drop-in per sleep unit that
# turns the freeze off: systemd only, owned, idempotent, removed on uninstall,
# a hand-made drop-in kept, and nirux doctor reports it. Offline: test roots
# only; never touches the host.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none
mkdir -p "$HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
as_root() { "$@"; }
WORK=$TEST/work
mkdir -p "$WORK"
units='systemd-suspend systemd-hibernate systemd-suspend-then-hibernate systemd-hybrid-sleep'
dropin() { say "$ROOT/etc/systemd/system/$1.service.d/50-nirux-no-freeze.conf"; }

# elogind (Void) and a root without systemd: nothing is written.
ROOT=$TEST/void; mkdir -p "$ROOT/etc" "$ROOT/usr/libexec/elogind/system-sleep"
install_sleep_no_freeze
[ ! -e "$ROOT/etc/systemd" ] || fail 'an elogind root got systemd drop-ins'
out=$(sleep_no_freeze_doctor) || fail 'doctor failed without systemd'
[ -z "$out" ] || fail "doctor spoke without systemd: $out"
echo 'PASS: nothing on elogind'

# systemd: one drop-in per sleep unit, owned by NIRUX, with the setting.
for layout in run usr lib; do
  ROOT=$TEST/systemd-$layout
  case "$layout" in
    run) mkdir -p "$ROOT/run/systemd/system" ;;
    usr) mkdir -p "$ROOT/usr/lib/systemd"; : > "$ROOT/usr/lib/systemd/systemd-sleep"; chmod 755 "$ROOT/usr/lib/systemd/systemd-sleep" ;;
    lib) mkdir -p "$ROOT/lib/systemd"; : > "$ROOT/lib/systemd/systemd-sleep"; chmod 755 "$ROOT/lib/systemd/systemd-sleep" ;;
  esac
  ! sleep_no_freeze_doctor >/dev/null || fail "$layout: doctor passed without the drop-ins"
  sleep_no_freeze_doctor | grep -q 'may freeze the sessions' || fail "$layout: doctor did not name the problem"
  install_sleep_no_freeze
  for unit in $units; do
    f=$(dropin "$unit")
    [ -f "$f" ] || fail "$layout: no drop-in for $unit"
    owned_system "$f" || fail "$layout: the $unit drop-in is not owned by NIRUX"
    grep -qx '\[Service\]' "$f" || fail "$layout: no [Service] section in $unit"
    grep -qx 'Environment=SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false' "$f" || fail "$layout: $unit does not turn the freeze off"
    [ "$(stat -c %a "$f")" = 644 ] || fail "$layout: $unit drop-in mode $(stat -c %a "$f")"
  done
done
echo 'PASS: a drop-in per sleep unit on systemd (detected three ways)'

ROOT=$TEST/systemd-run
out=$(sleep_no_freeze_doctor) || fail 'doctor failed with the drop-ins'
printf '%s\n' "$out" | grep -q 'do not freeze the sessions' || fail "doctor: $out"
f=$(dropin systemd-suspend)
sum=$(sha256sum "$f"); touch -d '2001-01-01' "$f"
install_sleep_no_freeze
[ "$(sha256sum "$f")" = "$sum" ] || fail 'a second install changed the drop-in'
[ "$(stat -c %Y "$f")" = "$(date -d '2001-01-01' +%s)" ] || fail 'a second install rewrote the drop-in'
echo 'PASS: idempotent, and doctor reports it'

# The owner's own drop-in with the same setting counts for doctor and stays.
ROOT=$TEST/systemd-hand; mkdir -p "$ROOT/run/systemd/system"
for unit in $units; do
  mkdir -p "$ROOT/etc/systemd/system/$unit.service.d"
  printf '[Service]\nEnvironment=SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false\n' > "$ROOT/etc/systemd/system/$unit.service.d/50-no-freeze.conf"
done
sleep_no_freeze_doctor >/dev/null || fail 'doctor did not accept a hand-made drop-in'
install_sleep_no_freeze
remove_sleep_no_freeze
for unit in $units; do
  [ -f "$ROOT/etc/systemd/system/$unit.service.d/50-no-freeze.conf" ] || fail "uninstall removed the owner's $unit drop-in"
  [ ! -e "$(dropin "$unit")" ] || fail "uninstall left NIRUX's $unit drop-in"
done
echo "PASS: the owner's own drop-in is kept and counts"

# Uninstall removes NIRUX's drop-ins and the directories it made.
ROOT=$TEST/systemd-run
remove_sleep_no_freeze
for unit in $units; do
  [ ! -e "$ROOT/etc/systemd/system/$unit.service.d" ] || fail "uninstall left $unit.service.d"
done
echo 'PASS: systemd sleep without freezing the sessions'
