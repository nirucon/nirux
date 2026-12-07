#!/bin/sh
# Void's zzz bypasses elogind: NIRUX installs /etc/zzz.d/suspend/50-nirux-lock,
# which locks every NIRUX session first and never holds the sleep up for
# long. Offline: a test root and a stand-in /proc. Never touches the host.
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

# Only on Void, and only where zzz exists.
for OS in debian arch; do
  ROOT=$TEST/$OS; mkdir -p "$ROOT/etc/zzz.d"
  install_void_zzz_lock
  [ ! -e "$ROOT$ZZZ_LOCK_HOOK" ] || fail "$OS got a zzz hook"
done
OS=void
ROOT=$TEST/void-nozzz; mkdir -p "$ROOT/etc"
install_void_zzz_lock
[ ! -e "$ROOT$ZZZ_LOCK_HOOK" ] || fail 'a Void root without zzz got the hook'

ROOT=$TEST/void; mkdir -p "$ROOT/etc/zzz.d/suspend" "$ROOT/usr/bin"
install_void_zzz_lock
hook=$ROOT$ZZZ_LOCK_HOOK
[ -x "$hook" ] || fail 'no executable zzz hook'
owned_system "$hook" || fail 'the zzz hook is not owned by NIRUX'
sh -n "$hook" || fail 'the zzz hook has a syntax error'
sum=$(sha256sum "$hook")
touch -d '2001-01-01' "$hook"
install_void_zzz_lock
[ "$(sha256sum "$hook")" = "$sum" ] || fail 'a second install changed the hook'
[ "$(stat -c %Y "$hook")" = "$(date -d '2001-01-01' +%s)" ] || fail 'a second install rewrote the hook'
echo 'PASS: Void only, installed once, owned and idempotent'

# A stand-in /proc: two NIRUX sessions of this user on :5 and :6, a second
# niruwm on :5 (a restart in place), a niruwm without DISPLAY, and other
# processes. niructl records how it was called.
P=$TEST/proc; uid=$(id -u); gid=$(id -g)
mkdir -p "$TEST/bin"
cat > "$TEST/bin/niructl" <<EOS
#!/bin/sh
printf '%s %s %s %s\n' "\$DISPLAY" "\$XAUTHORITY" "\$HOME" "\$*" >> "$TEST/calls"
[ ! -e "$TEST/slow" ] || exec /bin/sleep 29.5
EOS
chmod 755 "$TEST/bin/niructl"
proc() { # PID COMM ENV...
  d=$P/$1; mkdir -p "$d"; printf '%s\n' "$2" > "$d/comm"; shift 2
  printf 'Uid:\t%s\t%s\t%s\t%s\nGid:\t%s\t%s\t%s\t%s\n' "$uid" "$uid" "$uid" "$uid" "$gid" "$gid" "$gid" "$gid" > "$d/status"
  : > "$d/environ"; for e in "$@"; do printf '%s\0' "$e" >> "$d/environ"; done
}
proc 100 niruwm DISPLAY=:5 XAUTHORITY=/x/auth5 PATH="$TEST/bin"
proc 101 niruwm DISPLAY=:5 PATH="$TEST/bin"
proc 102 niruwm DISPLAY=:6 PATH="$TEST/bin"
proc 103 niruwm PATH="$TEST/bin"
proc 104 nirubar DISPLAY=:7 PATH="$TEST/bin"
printf 'me:x:%s:%s::%s:/bin/sh\n' "$uid" "$gid" "$TEST/userhome" > "$TEST/passwd"
export NIRUX_ZZZ_PROC=$P NIRUX_ZZZ_PASSWD=$TEST/passwd
"$hook" || fail 'the hook failed'
[ "$(wc -l < "$TEST/calls")" -eq 2 ] || { cat "$TEST/calls"; fail 'not one lock per session'; }
grep -qx ":5 /x/auth5 $TEST/userhome lock --reason suspend" "$TEST/calls" || fail 'session :5 not locked with its XAUTHORITY'
grep -qx ":6 $TEST/userhome/.Xauthority $TEST/userhome lock --reason suspend" "$TEST/calls" || fail 'session :6 not locked with the default XAUTHORITY'
echo 'PASS: every NIRUX session is locked once, as its user, with its display'

# A lock that never finishes holds the sleep up for about 5 s at most.
: > "$TEST/calls"; : > "$TEST/slow"
start=$(date +%s)
"$hook" || fail 'the hook failed with a slow lock'
took=$(( $(date +%s) - start ))
[ "$took" -le 7 ] || fail "a hanging lock held the hook for $took s"
pkill -u "$uid" -xf '/bin/sleep 29.5' 2>/dev/null || :
[ "$took" -ge 4 ] || fail "the hook did not wait for the lock ($took s)"
echo "PASS: a hanging lock is waited for at most about 5 s ($took s)"

# Nothing to lock: the hook returns at once.
rm -rf "$P"; mkdir -p "$P"
start=$(date +%s); "$hook"; [ $(( $(date +%s) - start )) -le 1 ] || fail 'no sessions, yet the hook waited'

remove_void_zzz_lock
[ ! -e "$hook" ] || fail 'remove left the hook'
echo 'PASS: Void zzz lock hook'
