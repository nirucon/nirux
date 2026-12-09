#!/bin/sh
# The theme in programs outside the suite after `nirux update` without the
# session's environment (a rollout over SSH: no DISPLAY, no D-Bus address, no
# XDG_RUNTIME_DIR). The theme hook runs before the new generation is active,
# with the old core; the update then applies the files with the new core
# (theme_apps_after_update), so `nirux theme-apps status` is up to date at
# once. gsettings needs the desktop session: with none it is reported as
# pending and runs at the next login (the hook in the session); with a
# running NIRUWM it is handed that session's bus.
#   NIRUX_CORE=PATH sh tests/theme-apps-update.sh
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
[ -n "${NIRUX_CORE:-}" ] && [ -x "$NIRUX_CORE" ] ||
  { echo 'theme-apps-update: skipped (give the path of a built nirux-core: NIRUX_CORE=PATH)'; exit 0; }
CORE=$NIRUX_CORE
unset NIRUX_CORE
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix
export XDG_CONFIG_HOME=$HOME/.config
mkdir -p "$HOME/.config/niruwm" "$TEST/bin" "$TEST/proc" "$TEST/run"
printf 'theme = "niru-nord"\n' > "$HOME/.config/niruwm/config.toml"

# Fake gsettings and sudo: they log what they were asked and with which bus.
for tool in gsettings sudo; do
  cat > "$TEST/bin/$tool" <<EOF
#!/bin/sh
printf '%s bus=%s %s\n' $tool "\${DBUS_SESSION_BUS_ADDRESS:-none}" "\$*" >> "$TEST/calls"
EOF
  chmod +x "$TEST/bin/$tool"
done
export PATH="$TEST/bin:$PATH"
# The core runs gsettings and the browser helper only through these fakes,
# and finds no session of the real user (empty proc and runtime folders).
export NIRUX_THEME_APPS_SPAWN=1 NIRUX_THEME_APPS_PROC=$TEST/proc NIRUX_THEME_APPS_RUNTIME=$TEST/run

STATE=$NIRUX_PREFIX/share/nirux
mkdir -p "$STATE/generations/old/bin" "$STATE/generations/new/bin"
# The previous release's core knows no theme-apps (NIRUX 0.14).
printf '#!/bin/sh\necho "usage: nirux-core ..." >&2\nexit 2\n' > "$STATE/generations/old/bin/nirux-core"
chmod +x "$STATE/generations/old/bin/nirux-core"
cp "$CORE" "$STATE/generations/new/bin/nirux-core"
ln -s generations/old "$STATE/current"

# Files from an earlier theme: status must call them stale.
NIRUX_THEME_APPS_NO_SPAWN=1 "$CORE" theme-apps apply --theme niru-noir --quiet
"$CORE" theme-apps status > "$TEST/before"
grep -q 'not up to date' "$TEST/before" || fail "the earlier theme's files were not stale: $(cat "$TEST/before")"
STAMP=$HOME/.config/nirux/theme/apps-gsettings
cp "$STAMP" "$TEST/stamp-before"

# The update over SSH: the hook's old core did nothing, then the new
# generation is activated and the update applies the theme without any
# session environment.
[ "$(id -u)" != 0 ] || { echo 'theme-apps-update: skipped (runs as a user, not root)'; exit 0; }
"$STATE/current/bin/nirux-core" theme-apps apply --quiet 2>/dev/null && fail 'the old core knew theme-apps'
ln -sfn generations/new "$STATE/current"
env -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS -u XDG_RUNTIME_DIR -u WAYLAND_DISPLAY sh -c '
  NIRUX_LIBRARY=1 . "$1/nirux"; unset NIRUX_LIBRARY; theme_apps_after_update' sh "$SOURCE"
env -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS -u XDG_RUNTIME_DIR "$CORE" theme-apps status > "$TEST/after"
grep -q 'not up to date' "$TEST/after" && fail "stale after the update: $(cat "$TEST/after")"
grep -q '^gtk3: updated\|^gtk3: managed' "$TEST/after" || fail "gtk3 not managed: $(cat "$TEST/after")"
grep -q '^gtk4: pending .*next login' "$TEST/after" || fail "gsettings not reported as pending: $(cat "$TEST/after")"
cmp -s "$STAMP" "$TEST/stamp-before" || fail 'gsettings stamp changed without a session'
sleep 0.3
! grep -q '^gsettings' "$TEST/calls" 2>/dev/null || fail "gsettings ran without a session bus: $(cat "$TEST/calls")"
grep -q 'niru-nord' "$HOME/.config/gtk-4.0/gtk.css" || fail 'gtk4 css is not the configured theme'

# The next login: the hook in the session (its own bus) applies gsettings and
# clears the pending state.
DBUS_SESSION_BUS_ADDRESS=unix:path=/login/bus "$CORE" theme-apps apply --theme niru-nord --quiet
i=0
until grep -q '^gsettings bus=unix:path=/login/bus set org.gnome.desktop.interface color-scheme prefer-dark' "$TEST/calls" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 50 ] || fail "gsettings not run at login: $(cat "$TEST/calls" 2>/dev/null)"; sleep 0.1
done
env -u DBUS_SESSION_BUS_ADDRESS "$CORE" theme-apps status > "$TEST/login"
grep -q '^gtk4: managed .*gsettings' "$TEST/login" || fail "still pending after login: $(cat "$TEST/login")"

# An update over SSH while a session runs: gsettings gets the bus of this
# user's running NIRUWM (from its environment), nothing waits for a login.
printf 'theme = "niru-satie"\n' > "$HOME/.config/niruwm/config.toml"
mkdir -p "$TEST/proc/4242"
printf 'niruwm\n' > "$TEST/proc/4242/comm"
printf 'DISPLAY=:0\0DBUS_SESSION_BUS_ADDRESS=unix:path=/session/bus\0' > "$TEST/proc/4242/environ"
: > "$TEST/calls"
env -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS -u XDG_RUNTIME_DIR sh -c '
  NIRUX_LIBRARY=1 . "$1/nirux"; unset NIRUX_LIBRARY; theme_apps_after_update' sh "$SOURCE"
i=0
until grep -q '^gsettings bus=unix:path=/session/bus set org.gnome.desktop.interface color-scheme' "$TEST/calls" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 50 ] || fail "gsettings not sent to the running session: $(cat "$TEST/calls" 2>/dev/null)"; sleep 0.1
done
env -u DBUS_SESSION_BUS_ADDRESS "$CORE" theme-apps status > "$TEST/session"
grep -q 'not up to date\|pending' "$TEST/session" && fail "not applied with a running session: $(cat "$TEST/session")"
grep -q 'niru-satie' "$HOME/.config/gtk-4.0/gtk.css" || fail 'gtk4 css did not follow the theme'

echo 'theme-apps-update: ok'
