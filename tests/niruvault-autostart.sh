#!/bin/sh
# NIRUVAULT's post hook: it writes the XDG autostart entry for the agent
# (and keeps an entry the user wrote), and replaces a running agent with
# the new program. Offline, with a fake agent.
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
printf '#!/bin/sh\necho "$*" >> %s/started\n' "$TEST" > "$BIN/niruvault"
chmod 755 "$BIN/niruvault"
unset NIRUX_SYSTEM_ROOT

# No session (no NIRUWM of this user): the entry, but no service.
printf '#!/bin/sh\nexit 1\n' > "$BIN/pgrep"; chmod 755 "$BIN/pgrep"
PATH=$BIN:$PATH app_post_niruvault
sleep 0.3
[ ! -e "$TEST/started" ] || fail 'the agent was started outside a session'
rm -f "$XDG_CONFIG_HOME/autostart/niruvault-agent.desktop"

export NIRUX_VAULT_ANY_SESSION=1
app_post_niruvault
ENTRY=$XDG_CONFIG_HOME/autostart/niruvault-agent.desktop
grep -qx 'Exec=niruvault agent --replace' "$ENTRY" || fail 'no Exec line'
grep -qx 'TryExec=niruvault' "$ENTRY" || fail 'no TryExec line (a removed extra must not start)'
i=0; while [ ! -s "$TEST/started" ] && [ "$i" -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
grep -qx -- 'agent --replace' "$TEST/started" || fail 'the agent was not replaced'

# An entry the user wrote is kept.
printf '[Desktop Entry]\nType=Application\nExec=niruvault agent\nHidden=true\n' > "$ENTRY"
app_post_niruvault
grep -qx 'Hidden=true' "$ENTRY" || fail "the user's entry was overwritten"

app_spec_builtin niruvault | grep -qx 'post niruvault' || fail 'app spec has no post niruvault'
grep -q 'reapertheme|niruchess|nirutank|nirunanok2|niruvault)' "$SOURCE/nirux" || fail 'apps_post does not run the niruvault hook'
echo 'niruvault-autostart: ok'
