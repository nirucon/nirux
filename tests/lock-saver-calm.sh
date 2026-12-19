#!/bin/sh
# NIRUX 0.15.45: haxxrain-calm is the default lock screen (NIRULOCK 0.50)
# and screensaver (NIRUSCREENSAVER 0.33). Once per user, an existing
# lock.toml `layout` and screensaver.toml `scene` move to haxxrain-calm:
# only that line changes, a repeated key becomes one line, the file as it
# was is kept beside it, and a choice made after the first run stays.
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
MARKER=$STATE/lock-saver-haxxrain-calm-0.15.45
DIR=$XDG_CONFIG_HOME/niruui
LOCK=$DIR/lock.toml
SAVER=$DIR/screensaver.toml
fresh() { rm -f "$MARKER" "$LOCK" "$SAVER" "$LOCK".bak-* "$SAVER".bak-*; }
mkdir -p "$DIR"

# 1. Another layout and scene move to haxxrain-calm; the rest stays.
fresh
cat > "$LOCK" <<'TOML'
# my lock
layout = "ascii-cava" # was the default
font_size = 24.0

[pause_music]
enabled = true
layout = "not-a-top-level-key"
TOML
cp "$LOCK" "$TEST/lock.before"
chmod 600 "$LOCK"
cat > "$SAVER" <<'TOML'
# NIRUSCREENSAVER settings; every setting is optional. Written by NIRUSETTINGS.
scene = "haxxrain"
shuffle = ["clock", "photos", "dark"]
scene = "clock"
TOML
cp "$SAVER" "$TEST/saver.before"
upgrade_lock_saver_haxxrain_calm > "$TEST/out.log"
[ "$(toml_value "$LOCK" '' layout)" = haxxrain-calm ] || fail "layout was not moved: $(cat "$LOCK")"
grep -qx 'layout = "haxxrain-calm" # was the default' "$LOCK" || fail "the comment after the value was lost"
grep -qx '# my lock' "$LOCK" && grep -qx 'font_size = 24.0' "$LOCK" || fail "other lines in lock.toml changed"
grep -qx 'layout = "not-a-top-level-key"' "$LOCK" || fail "a key inside a table was changed"
[ "$(stat -c %a "$LOCK")" = 600 ] || fail "the file mode was not kept"
[ "$(grep -c '^scene' "$SAVER")" = 1 ] || fail "the repeated scene key was not reduced to one line: $(cat "$SAVER")"
grep -qx 'scene = "haxxrain-calm"' "$SAVER" || fail "scene was not moved"
grep -qx 'shuffle = \["clock", "photos", "dark"\]' "$SAVER" || fail "shuffle changed"
head -n 1 "$SAVER" | grep -q '^# NIRUSCREENSAVER settings' || fail "the header comment was lost"
same_file "$LOCK.bak-haxxrain-calm-0.15.45" "$TEST/lock.before" || fail "lock.toml as it was is not kept"
same_file "$SAVER.bak-haxxrain-calm-0.15.45" "$TEST/saver.before" || fail "screensaver.toml as it was is not kept"
grep -q 'lock.toml layout and screensaver.toml scene set to haxxrain-calm' "$TEST/out.log" || fail "the change was not reported: $(cat "$TEST/out.log")"
[ -e "$MARKER" ] || fail "no marker after the migration"
for left in "$DIR"/*.nirux-calm.*; do [ ! -e "$left" ] || fail "a staging file was left behind: $left"; done

# 2. Once only: a later choice stays.
printf 'layout = "noir"\n' > "$LOCK"
printf 'scene = "clock"\n' > "$SAVER"
upgrade_lock_saver_haxxrain_calm > "$TEST/out.log"
grep -qx 'layout = "noir"' "$LOCK" || fail "a layout chosen after the migration was undone"
grep -qx 'scene = "clock"' "$SAVER" || fail "a scene chosen after the migration was undone"
[ -s "$TEST/out.log" ] && fail "a second run reported a change"

# 3. Already haxxrain-calm, no key or no file: nothing is written, the
#    built-in default applies.
fresh
printf 'layout = "haxxrain-calm"\n[pause_music]\nenabled = false\n' > "$LOCK"
printf 'follow_lock = true\n' > "$SAVER"
cp "$LOCK" "$TEST/lock.before"; cp "$SAVER" "$TEST/saver.before"
upgrade_lock_saver_haxxrain_calm > "$TEST/out.log"
same_file "$LOCK" "$TEST/lock.before" || fail "a lock.toml already on haxxrain-calm was changed"
same_file "$SAVER" "$TEST/saver.before" || fail "a screensaver.toml without scene was changed"
[ ! -e "$LOCK.bak-haxxrain-calm-0.15.45" ] && [ ! -e "$SAVER.bak-haxxrain-calm-0.15.45" ] || fail "a backup was made of an unchanged file"
[ -s "$TEST/out.log" ] && fail "nothing changed but a change was reported"
[ -e "$MARKER" ] || fail "no marker after a run with nothing to do"
fresh
upgrade_lock_saver_haxxrain_calm > "$TEST/out.log"
[ ! -e "$LOCK" ] && [ ! -e "$SAVER" ] || fail "a missing file was created"
[ -e "$MARKER" ] || fail "no marker on a new installation"

# 4. A symlinked lock.toml is edited at its target and stays a link.
fresh
mkdir -p "$TEST/dotfiles"
printf 'layout = "demo"\n' > "$TEST/dotfiles/lock.toml"
ln -s "$TEST/dotfiles/lock.toml" "$LOCK"
upgrade_lock_saver_haxxrain_calm > /dev/null
[ -L "$LOCK" ] || fail "the symlink was replaced"
grep -qx 'layout = "haxxrain-calm"' "$TEST/dotfiles/lock.toml" || fail "the link target was not moved"

# 5. 0.15.46: the login look the same way, once.
LOGIN=$XDG_CONFIG_HOME/nirux/login.toml
LMARK=$STATE/login-haxxrain-calm-0.15.46
mkdir -p "${LOGIN%/*}"
rm -f "$LMARK"
printf '# NIRU Login\nstyle = "chrome" # mine\nwallpaper = true\n' > "$LOGIN"
cp "$LOGIN" "$TEST/login.before"
upgrade_login_haxxrain_calm > "$TEST/out.log"
grep -qx 'style = "haxxrain-calm" # mine' "$LOGIN" || fail "the login style was not moved: $(cat "$LOGIN")"
grep -qx 'wallpaper = true' "$LOGIN" || fail "another login setting changed"
same_file "$LOGIN.bak-haxxrain-calm-0.15.46" "$TEST/login.before" || fail "login.toml as it was is not kept"
[ "$(login_style)" = haxxrain-calm ] || fail "login_style does not read haxxrain-calm"
grep -q 'login.toml style set to haxxrain-calm' "$TEST/out.log" || fail "the login change was not reported"
[ -e "$LMARK" ] || fail "no login marker"
printf 'style = "deck"\n' > "$LOGIN"
upgrade_login_haxxrain_calm > /dev/null
grep -qx 'style = "deck"' "$LOGIN" || fail "a login style chosen after the migration was undone"
rm -f "$LMARK" "$LOGIN" "$LOGIN".bak-*
upgrade_login_haxxrain_calm > /dev/null
[ ! -e "$LOGIN" ] || fail "a missing login.toml was created"
[ "$(login_style)" = haxxrain-calm ] || fail "no login.toml is not haxxrain-calm"

# 6. install_config runs them (update and install alike).
for fn in upgrade_lock_saver_haxxrain_calm upgrade_login_haxxrain_calm; do
  awk -v fn="$fn" '/^install_config\(\) \{/ { inside = 1 } inside && $1 == fn { found = 1 } inside && /^}/ { exit } END { exit !found }' "$SOURCE/nirux" ||
    fail "install_config does not run $fn"
done

printf 'lock-saver-calm: ok\n'
