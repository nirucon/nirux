#!/bin/sh
# NIRUX 0.15.28: the idle lock and display-off come 5 minutes apart instead
# of 15 (NIRUWM 0.48; 2 minutes on battery from NIRUWM's own defaults). An
# [idle] value that is still the previous default 15 moves to 5 once, with
# a copy in the config history; a value the owner chose is kept, and an edit
# back to 15 after the first run is never undone.
# Offline: nothing outside a temporary HOME is touched.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1
mkdir -p "$HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
HISTORY=$XDG_STATE_HOME/niruwm/config-history
MARKER=$STATE/idle-shorter-0.15.28
history_count() { find "$HISTORY" -name '*.toml' 2>/dev/null | wc -l; }
key() { toml_value "$1" idle "$2"; }
fresh() { rm -f "$MARKER"; }

# 1. The previous defaults move to 5; everything else stays.
fresh
cat > "$TEST/old.toml" <<'TOML'
theme = "niru-noir"

[idle]
screensaver_timeout = 15
lock_after_screensaver = 15 # minutes
dpms_off_after_lock = 15
honor_app_inhibit = true

[studio]
lock_after_screensaver = 15
TOML
cp "$TEST/old.toml" "$TEST/old.orig"
before=$(history_count)
upgrade_idle_shorter "$TEST/old.toml" "$TEST/old.orig" > "$TEST/out.log"
[ "$(key "$TEST/old.toml" lock_after_screensaver)" = 5 ] || fail "lock_after_screensaver 15 was not moved to 5"
[ "$(key "$TEST/old.toml" dpms_off_after_lock)" = 5 ] || fail "dpms_off_after_lock 15 was not moved to 5"
[ "$(key "$TEST/old.toml" screensaver_timeout)" = 15 ] || fail "screensaver_timeout was changed"
grep -q '^lock_after_screensaver = 5 # minutes$' "$TEST/old.toml" || fail "the comment was lost"
[ "$(toml_value "$TEST/old.toml" studio lock_after_screensaver)" = 15 ] || fail "another section was changed"
[ "$(history_count)" -gt "$before" ] || fail "the old file was not kept in the config history"
grep -rq '^dpms_off_after_lock = 15$' "$HISTORY" || fail "the history copy is not the file as it was"
grep -q 'Idle: lock_after_screensaver dpms_off_after_lock 15 -> 5' "$TEST/out.log" || fail "the change was not reported"
grep -q 'battery' "$TEST/old.toml" && fail "battery keys were added to an existing file"
[ -e "$MARKER" ] || fail "no marker after the migration"

# 2. Once only: an edit back to 15 stays.
sed 's/^lock_after_screensaver = 5/lock_after_screensaver = 15/' "$TEST/old.toml" > "$TEST/back.toml"
upgrade_idle_shorter "$TEST/back.toml" > /dev/null
[ "$(key "$TEST/back.toml" lock_after_screensaver)" = 15 ] || fail "a 15 chosen after the migration was undone"

# 3. Chosen values are kept, each key on its own.
fresh
printf '[idle]\nscreensaver_timeout = 10\nlock_after_screensaver = 30\ndpms_off_after_lock = 15\n' > "$TEST/mix.toml"
upgrade_idle_shorter "$TEST/mix.toml" > /dev/null
[ "$(key "$TEST/mix.toml" lock_after_screensaver)" = 30 ] || fail "a chosen 30 was changed"
[ "$(key "$TEST/mix.toml" dpms_off_after_lock)" = 5 ] || fail "the default dpms_off_after_lock was not moved"
fresh
printf '[idle]\nlock_after_screensaver = 5\ndpms_off_after_lock = 0\n' > "$TEST/own.toml"
cp "$TEST/own.toml" "$TEST/own.before"
before=$(history_count)
upgrade_idle_shorter "$TEST/own.toml" > /dev/null
same_file "$TEST/own.toml" "$TEST/own.before" || fail "a file with chosen values was changed"
[ "$(history_count)" = "$before" ] || fail "an unchanged file was added to the history"
[ -e "$MARKER" ] || fail "no marker after a kept choice"

# 4. No [idle] section, or missing keys: nothing to write (NIRUWM's new
#    defaults apply by themselves).
fresh
printf 'theme = "niru-noir"\n\n[bar]\ndpms_off_after_lock = 15\n' > "$TEST/none.toml"
cp "$TEST/none.toml" "$TEST/none.before"
upgrade_idle_shorter "$TEST/none.toml" > /dev/null
same_file "$TEST/none.toml" "$TEST/none.before" || fail "a file without [idle] was changed"

# 5. The shipped example has the new defaults and the battery keys.
[ "$(key "$SOURCE/config.example.toml" lock_after_screensaver)" = 5 ] || fail "config.example.toml lock is not 5"
[ "$(key "$SOURCE/config.example.toml" dpms_off_after_lock)" = 5 ] || fail "config.example.toml display-off is not 5"
[ "$(key "$SOURCE/config.example.toml" lock_after_screensaver_battery)" = 2 ] || fail "config.example.toml lacks the battery lock"
[ "$(key "$SOURCE/config.example.toml" dpms_off_after_lock_battery)" = 2 ] || fail "config.example.toml lacks the battery display-off"
[ "$(key "$SOURCE/config.example.toml" screensaver_timeout_battery)" = 15 ] || fail "config.example.toml lacks the battery screensaver"

printf 'idle-defaults: ok\n'
