#!/bin/sh
# Session services an update starts get no descriptor of the update (the
# wallpaper lock on fd 9) and the session's environment, and a wallpaper
# lock left with such a service by an older update heals itself. Offline.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
STRAY=
trap '[ -z "$STRAY" ] || kill "$STRAY" 2>/dev/null; rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_LIBRARY=1 XDG_CONFIG_HOME=$TEST/home/.config
mkdir -p "$HOME"
# shellcheck disable=SC1091
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
command -v flock >/dev/null 2>&1 || { echo 'session-spawn: skipped (no flock)'; exit 0; }
STATE=$TEST/state
mkdir -p "$STATE"

# 1. A service started while the wallpaper lock is held: no fd 9, and the
# session's variables instead of the update's.
printf '#!/bin/sh\nls -l /proc/$$/fd > %s/fds\nenv > %s/env\n' "$TEST" "$TEST" > "$TEST/service"
chmod 755 "$TEST/service"
session_environ() { printf 'DISPLAY=:77\nHOME=%s\nPATH=%s\n' "$HOME" "$PATH"; }
NIRUX_UPDATE_SECRET_LEAK=yes
export NIRUX_UPDATE_SECRET_LEAK
wallpapers_lock
session_spawn "$TEST/service" --replace
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  [ -s "$TEST/env" ] && break
  sleep 0.1
done
[ -s "$TEST/fds" ] || fail 'the service did not start'
if grep -q 'wallpapers.lock' "$TEST/fds"; then fail 'the service inherited the wallpaper lock'; fi
grep -qx 'DISPLAY=:77' "$TEST/env" || fail 'the service does not have the session DISPLAY'
if grep -q NIRUX_UPDATE_SECRET_LEAK "$TEST/env"; then fail 'the service got the update environment'; fi
exec 9>&-
# shellcheck disable=SC2034 # read by wallpapers_lock
WP_LOCKED_STATE=

# 2. A stray service (not nirux) holds the lock: the lock heals.
flock "$STATE/wallpapers.lock" sleep 30 &
STRAY=$!
sleep 0.3
out=$(wallpapers_lock 2>&1) || fail "the lock did not heal: $out"
printf '%s\n' "$out" | grep -q 'taking a new lock' || fail "no note about the healed lock: $out"
[ -f "$STATE/wallpapers.lock.stale" ] || fail 'the old lock was not moved aside'
kill "$STRAY" 2>/dev/null || :
wait "$STRAY" 2>/dev/null || :
STRAY=
rm -f "$STATE/wallpapers.lock.stale"

# 3. A nirux run holds it: no healing, the usual message.
printf '#!/bin/sh\nsleep 30\n' > "$TEST/nirux"
chmod 755 "$TEST/nirux"
flock "$STATE/wallpapers.lock" sh "$TEST/nirux" &
STRAY=$!
sleep 0.3
if (wallpapers_lock) >/dev/null 2>&1; then fail 'a running nirux lost its lock'; fi
echo 'session-spawn: ok'
