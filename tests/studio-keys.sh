#!/bin/sh
# The REAPER studio keys step of nirux update and nirux extras update: runs
# reaper-suite --keys apply --yes once per keys version (and again while a
# learned pedal layout waits for REAPER to close), waits while REAPER is
# open (75) or never started (76), skips an older reaper-suite and never
# fails the update. reaper-suite is a fake here.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME=$T/home NIRUX_PREFIX=$T/prefix NIRUX_SYSTEM_ROOT=$T/root NIRUX_LIBRARY=1 TMPDIR=$T/tmp
mkdir -p "$HOME/.local/bin" "$T/prefix/bin" "$T/tmp"
# shellcheck source=/dev/null
. "$SOURCE/nirux"
STATE=$T/prefix/share/nirux
STUDIO_KEYS_MARK=$STATE/studio-keys
fail() { echo "FAIL: $1" >&2; exit 1; }
PATH=$HOME/.local/bin:/usr/bin:/bin

fake() { # KEYS-VERSION EXIT [PENDING]
  cat > "$HOME/.local/bin/reaper-suite" <<FAKE
#!/bin/sh
case "\$*" in
  "--keys status --json") [ "$1" = old ] && { echo 'unrecognized arguments' >&2; exit 2; }
    printf '{\n  "keys_version": %s,\n  "pending": %s\n}\n' "$1" "${3:-false}" ;;
  "--keys apply --yes") echo run >> "$T/runs"; exit $2 ;;
  *) exit 9 ;;
esac
FAKE
  chmod 755 "$HOME/.local/bin/reaper-suite"
}
runs() { [ -f "$T/runs" ] && wc -l < "$T/runs" | tr -d ' ' || echo 0; }

# An older reaper-suite (1.5.0 has no --keys): nothing happens.
fake old 0
out=$(studio_keys)
[ "$(runs)" = 0 ] || fail 'ran an old reaper-suite'
[ -z "$out" ] || fail "old reaper-suite printed: $out"

# REAPER open: no marker, a message, tried again next time.
fake 1 75
out=$(studio_keys)
[ "$(runs)" = 1 ] || fail 'did not run'
[ ! -f "$STUDIO_KEYS_MARK" ] || fail 'marker written while REAPER was open'
printf '%s' "$out" | grep -q 'REAPER is open' || fail "no open message: $out"

# Never started.
fake 1 76
out=$(studio_keys)
[ ! -f "$STUDIO_KEYS_MARK" ] || fail 'marker written before REAPER started'
printf '%s' "$out" | grep -q 'not been started' || fail "no start message: $out"

# Failure never fails the update.
fake 1 1
studio_keys > /dev/null || fail 'failure failed the update'
[ ! -f "$STUDIO_KEYS_MARK" ] || fail 'marker written after a failure'

# Success: marker, and once only.
fake 1 0
studio_keys > /dev/null
[ "$(cat "$STUDIO_KEYS_MARK")" = 1 ] || fail 'marker missing after success'
n=$(runs)
studio_keys > /dev/null
[ "$(runs)" = "$n" ] || fail 'ran again for the same version'

# A pedal layout learned while REAPER ran: runs again for the same version.
fake 1 0 true
studio_keys > /dev/null
[ "$(runs)" = $((n + 1)) ] || fail 'pending pedal layout not written'
n=$(runs)

# A new version runs again; NIRUX_STUDIO_KEYS=0 turns it off.
fake 2 0
NIRUX_STUDIO_KEYS=0 studio_keys > /dev/null
[ "$(runs)" = "$n" ] || fail 'ran while turned off'
studio_keys > /dev/null
[ "$(cat "$STUDIO_KEYS_MARK")" = 2 ] || fail 'version 2 not recorded'
echo 'studio-keys: ok'
