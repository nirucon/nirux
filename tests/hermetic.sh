# shellcheck shell=sh
# Sourced first by every test: the test runs in a HOME and XDG folders of its
# own, never in the user's real home, so no test reads or changes the real
# ~/.local, ~/.config or ~/.cache (a test once migrated a developer machine's
# real installation that way). The first time, this runs the test again with
# a fresh temporary HOME and removes it afterwards; inside that run it aborts
# if HOME is the user's real home.
nirux_test_real_home() {
  nirux_test_h=$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f6) || nirux_test_h=
  [ -n "$nirux_test_h" ] || nirux_test_h=$(awk -F: -v u="$(id -u)" '$3 == u { print $6; exit }' /etc/passwd 2>/dev/null) || nirux_test_h=
  printf '%s\n' "$nirux_test_h"
}
if [ -z "${NIRUX_TEST_HOME:-}" ]; then
  NIRUX_TEST_HOME=$(mktemp -d "${TMPDIR:-/tmp}/nirux-test-home.XXXXXX")
  export NIRUX_TEST_HOME
  trap 'chmod -R u+w "$NIRUX_TEST_HOME" 2>/dev/null; rm -rf "$NIRUX_TEST_HOME"' EXIT
  trap 'exit 130' INT TERM HUP
  mkdir -p "$NIRUX_TEST_HOME/home"
  if env HOME="$NIRUX_TEST_HOME/home" \
    XDG_CONFIG_HOME="$NIRUX_TEST_HOME/home/.config" \
    XDG_DATA_HOME="$NIRUX_TEST_HOME/home/.local/share" \
    XDG_STATE_HOME="$NIRUX_TEST_HOME/home/.local/state" \
    XDG_CACHE_HOME="$NIRUX_TEST_HOME/home/.cache" \
    sh "$0" "$@"; then
    exit 0
  else
    exit $?
  fi
fi
if [ -z "${HOME:-}" ] || [ "$HOME" = "$(nirux_test_real_home)" ]; then
  echo "FAIL: ${0##*/} would run in the real home ($HOME); tests must use their own HOME" >&2
  exit 1
fi
# Tests never download the Arch Swedish dictionary from the network during an
# install or update (tests/spell.sh turns it on with a local copy).
NIRUX_SPELL_APPLY=${NIRUX_SPELL_APPLY:-0}
export NIRUX_SPELL_APPLY
