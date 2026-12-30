#!/bin/sh
# NIRUX 0.12.418: the NIRU Login look. `nirux login style NAME` keeps the
# choice in ~/.config/nirux/login.toml and writes /etc/nirulogin/theme.toml
# from the active NIRU theme; the install/update step (install_nirulogin)
# and `nirux login sync --no-password` (the theme hook) keep it in sync; the
# nightly update records a changed file as a pending root step; the
# passwordless path only ever uses the exact sudo grant.
# Offline: nothing outside a temporary system root is touched.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_TEST_AS_ROOT=1
mkdir -p "$HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
WORK=$TEST/work
mkdir -p "$WORK" "$ROOT/etc/greetd" "$CONFDIR"
THEME=$ROOT/etc/nirulogin/theme.toml
key() { sed -n "s/^$1 = \"\(.*\)\"/\1/p" "$THEME"; }

# 1. Not the greeter here: the choice is saved, nothing under /etc.
login_command style deck >/dev/null
[ "$(login_style)" = deck ] || fail 'style not saved'
grep -qx 'style = "deck"' "$XDG_CONFIG_HOME/nirux/login.toml" || fail 'login.toml not written'
[ ! -e "$THEME" ] || fail 'theme.toml written although NIRU Login is not installed'
echo 'OK   the style is a user setting, saved even without NIRU Login'

# 2. Validation: only the known styles, in any case; an unknown one in the
#    file reads as ascii.
for bad in vaporwave '' 'deck;rm' ../x; do
  if (login_command style "$bad" >/dev/null 2>&1); then fail "accepted style '$bad'"; fi
done
login_command style STUDIO >/dev/null
[ "$(login_style)" = studio ] || fail 'upper case style not accepted'
printf 'style = "future"\n' > "$XDG_CONFIG_HOME/nirux/login.toml"
[ "$(login_style)" = ascii ] || fail 'unknown style in the file is not ascii'
[ "$(login_command styles | tr '\n' ' ')" = 'haxxrain-calm ascii classic chrome deck studio ' ] || fail 'style list'
printf 'wallpaper = false\n' > "$XDG_CONFIG_HOME/nirux/login.toml"
[ "$(login_style)" = haxxrain-calm ] || fail 'no style is not the default haxxrain-calm'
rm "$XDG_CONFIG_HOME/nirux/login.toml"
[ "$(login_style)" = haxxrain-calm ] || fail 'no login.toml is not the default haxxrain-calm'
login_command style haxxrain-calm >/dev/null
[ "$(login_style)" = haxxrain-calm ] || fail 'haxxrain-calm not accepted'
echo 'OK   styles are validated; an unknown one is ascii, none is haxxrain-calm'

# 3. NIRU Login is the greeter: the theme file follows the theme and style.
printf '# NIRULOGIN owner: %s\n[default_session]\n' "$PREFIX" > "$ROOT/etc/greetd/config.toml"
printf 'theme = "niru-carl-larsson"\n' > "$CONFDIR/config.toml"
login_command style chrome >/dev/null
[ -f "$THEME" ] || fail 'theme.toml not written'
owned "$THEME" || fail 'theme.toml has no owner line'
[ "$(key style)" = chrome ] || fail 'style not written'
[ "$(key background)" = f3ece0 ] || fail 'carl larsson background'
[ "$(key accent)" = a63d2f ] || fail 'carl larsson accent'
[ "$(key error)" = b03a2e ] || fail 'a light theme gets the dark error colour'
[ "$(key surface)" = "$(login_mix f3ece0 3b3228 0.06)" ] || fail 'surface'
grep -q '^wallpaper' "$THEME" && fail 'wallpaper written while off'
grep -qx 'keyboard_idle_off_minutes = 5' "$THEME" || fail 'the keyboard goes dark after 5 min by default'
echo 'OK   theme.toml carries the active theme and the style'

# 3b. The keyboard at the login screen follows idle_off_minutes in
#     keyboard.toml; disabled keyboard lighting is 0 (never dark).
mkdir -p "$NIRUX_CONFIG"
for case in 'idle_off_minutes = 12 # comment:12' 'idle_off_minutes = 0:0' 'idle_off_minutes = 9999:5' \
            'idle_off_minutes = "x":5' 'enabled = false:0' 'idle_off_minutes = 007:7'; do
  printf '[keyboard]\n%s\n[keyboard.theme]\nidle_off_minutes = 3\n' "${case%:*}" > "$NIRUX_CONFIG/keyboard.toml"
  [ "$(login_keyboard_idle)" = "${case##*:}" ] || fail "keyboard.toml '${case%:*}' gives $(login_keyboard_idle), not ${case##*:}"
done
rm "$NIRUX_CONFIG/keyboard.toml"
[ "$(login_keyboard_idle)" = 5 ] || fail 'no keyboard.toml: 5 minutes'
echo 'OK   the login screen keyboard follows idle_off_minutes'

# 4. A user theme file and appearance.toml [colors] win, as in NIRUWM.
mkdir -p "$CONFDIR/themes"
printf 'theme = "mine"\n' > "$CONFDIR/config.toml"
printf 'background = "101820"\nforeground = "f0f0f0"\nfocus = "ff8800"\n' > "$CONFDIR/themes/mine.toml"
printf 'schema = 1\n[colors]\naccent = "00aa77" # mine\n[font]\nsize = 15.0\n' > "$CONFDIR/appearance.toml"
login_sync >/dev/null
[ "$(key background)" = 101820 ] || fail 'user theme background'
[ "$(key accent)" = 00aa77 ] || fail 'appearance accent override'
[ "$(key muted)" = a8a8a8 ] || fail 'missing user key falls back to the noir value'
[ "$(key error)" = d77a7a ] || fail 'dark error colour'
echo 'OK   user themes and appearance overrides reach the greeter'

# 5. The wallpaper option copies a PNG to a greeter-readable path.
mkdir -p "$HOME/Pictures"
printf '\211PNG\r\n\032\nfake' > "$HOME/Pictures/login.png"
printf '%s\n' "$HOME/Pictures/login.png" > "$XDG_CONFIG_HOME/nirux/login-wallpaper"
login_command wallpaper on >/dev/null
[ "$(key wallpaper)" = /usr/share/nirulogin/wallpaper.png ] || fail 'wallpaper line'
cmp -s "$HOME/Pictures/login.png" "$ROOT/usr/share/nirulogin/wallpaper.png" || fail 'picture not copied'
login_command wallpaper off >/dev/null
grep -q '^wallpaper' "$THEME" && fail 'wallpaper still on'
grep -qx 'style = "chrome"' "$XDG_CONFIG_HOME/nirux/login.toml" || fail 'wallpaper switch lost the style'
echo 'OK   the wallpaper option'

# 6. install_nirulogin (every install and update) writes it too.
rm -f "$THEME"
(
  # shellcheck disable=SC2034 # read by the sourced installer
  OS=debian
  mkdir -p "$WORK/generation/bin" "$ROOT/var/lib/greetd" "$ROOT/etc/systemd/system" "$ROOT/lib/systemd/system" "$ROOT/usr/local/bin"
  printf '#!/bin/sh\n' > "$WORK/generation/bin/nirulogin"; chmod +x "$WORK/generation/bin/nirulogin"
  getent() { [ "$1 $2" = "passwd _greetd" ]; }
  id() { case "$1" in -u) echo 4242 ;; -gn) echo _greetd ;; *) command id "$@" ;; esac; }
  chown() { :; }
  # shellcheck disable=SC2086 # test paths have no spaces
  install() { args=; while [ "$#" -gt 0 ]; do case "$1" in -o|-g) shift 2 ;; *) args="$args $1"; shift ;; esac; done; command install $args; }
  ensure_greetd_keyring_pam() { :; }
  install_nirulogin >/dev/null
) || fail 'install_nirulogin failed'
[ "$(key style)" = chrome ] || fail 'install_nirulogin did not write the style'
echo 'OK   install and update write the theme file'

# 7. The nightly update never asks for a password: an unchanged file is fine,
#    a changed one becomes a pending root step.
(
  # shellcheck disable=SC2034 # read by the sourced installer
  NIRUX_TEST_AS_ROOT=0 NIRUX_AUTO=1
  PENDING_SYSTEM=$TEST/pending
  : > "$PENDING_SYSTEM"
  sudo() { echo "sudo was called: $*" >&2; exit 97; }
  write_nirulogin_theme '' >/dev/null
  [ ! -s "$PENDING_SYSTEM" ] || { cat "$PENDING_SYSTEM" >&2; exit 1; }
  login_config_set style '"deck"'
  write_nirulogin_theme '' >/dev/null
  grep -qx "update $ROOT/etc/nirulogin/theme.toml" "$PENDING_SYSTEM"
) || fail 'the nightly update did not defer the theme file'
[ "$(key style)" = chrome ] || fail 'the nightly update changed the file without root'
echo 'OK   the nightly update records a changed theme file as pending'

# 8. Without a password only the exact grant is used.
(
  NIRUX_TEST_AS_ROOT=0
  calls=$TEST/sudo.log
  id() { case "${1:-}" in -u) echo 1000 ;; *) command id "$@" ;; esac; }
  sudo() {
    printf '%s\n' "$*" >> "$calls"
    [ "$1" = -n ] || exit 97
    case "$*" in
      "-n /usr/bin/tee $ROOT/etc/nirulogin/theme.toml")
        command tee "$ROOT/etc/nirulogin/theme.toml" ;;
      *) return 1 ;;
    esac
  }
  login_wallpaper_enabled() { return 1; }
  out=$(login_sync --no-password)
  printf '%s\n' "$out" | grep -q 'deck' || exit 2
  [ "$(wc -l < "$calls")" = 1 ] || exit 3
  # Root never reads a staged file: nothing is left in /tmp for the grant.
  [ ! -e /tmp/nirux-login-theme.toml ] || exit 4
  # Unchanged: no sudo at all.
  : > "$calls"
  login_sync --no-password >/dev/null
  [ ! -s "$calls" ] || exit 5
  # A refused grant leaves the file and says when it applies.
  login_config_set style '"studio"'
  sudo() { return 1; }
  login_sync --no-password | grep -q 'next nirux update' || exit 6
) || fail "passwordless sync (status $?)"
[ "$(key style)" = deck ] || fail 'the grant did not install the theme file'
echo 'OK   nirux login sync --no-password uses only the named grant'

# 9. The sudoers rule names the theme file exactly, and uninstall removes it.
# shellcheck disable=SC2034 # read by the sourced installer
rule_user=alice
(
  as_root() { "$@"; }
  visudo() { return 0; }
  install_login_wallpaper_rule
) >/dev/null
rule=$ROOT/etc/sudoers.d/49-nirux-login-wallpaper
grep -qx "alice ALL=(root) NOPASSWD: /usr/bin/tee /etc/nirulogin/theme.toml" "$rule" ||
  fail 'theme grant missing'
grep -qx "alice ALL=(root) NOPASSWD: /usr/bin/tee /usr/share/nirulogin/wallpaper.png" "$rule" || fail 'picture grant missing'
grep -v '^#' "$rule" | grep -Ev 'NOPASSWD: /usr/bin/(tee /(etc|usr/share)/|install -d -m 755 /usr/share/)' && fail 'a grant runs something other than tee to a greeter file or install -d'
grep -v '^#' "$rule" | grep -q '/tmp/' && fail 'a grant names a file in /tmp'
(
  remove_checkup() { :; }; remove_autoupdate() { :; }; remove_sleep_hook() { :; }
  remove_void_elogind_activation() { :; }; remove_void_udev_replay() { :; }
  remove_passwd_keyring_pam() { :; }; remove_greetd_keyring_pam() { :; }; restore_xwrapper() { :; }
  remove_greeters >/dev/null 2>&1 || :
)
[ ! -e "$THEME" ] || fail 'uninstall left theme.toml'
echo 'OK   the grant is exact and uninstall removes the theme file'
echo 'PASS'
