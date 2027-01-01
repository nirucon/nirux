#!/bin/sh
# The REAPER tuning step of nirux update and nirux extras update: runs
# reaper-suite --tune --yes once per tuning version with the held password
# through askpass, never fails the update, waits in the nightly update, and
# brings an old reaper-suite to the pin first. reaper-suite is a fake here.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export HOME=$T/home NIRUX_PREFIX=$T/prefix NIRUX_SYSTEM_ROOT=$T/root NIRUX_LIBRARY=1 TMPDIR=$T/tmp XDG_RUNTIME_DIR=$T/run
mkdir -p "$HOME/.local/bin" "$T/prefix/bin" "$T/tmp" "$T/run"
chmod 700 "$T/run"
# shellcheck source=/dev/null
. "$SOURCE/nirux"
STATE=$T/prefix/share/nirux
STUDIO_TUNE_MARK=$STATE/studio-tuning
EXTRAS_SELECTED=$STATE/extras-selected
# A sourced nirux cannot find the manifest beside itself; the pins are there.
# shellcheck disable=SC2034 # read by extras_manifest in the sourced nirux
EXTRAS_MANIFEST=$SOURCE/manifest
fail() { echo "FAIL: $1" >&2; exit 1; }
# Keep a reaper or /opt/REAPER of the machine running the test out of it.
PATH=$HOME/.local/bin:/usr/bin:/bin
[ ! -d /opt/REAPER ] || studio_tune_daw_present() { [ -d "$HOME/.local/opt/reaper" ] || extras_selected nirux-audio; }

fake() { # VERSION-OF-TUNING TUNE-EXIT
  cat > "$HOME/.local/bin/reaper-suite" <<FAKE
#!/bin/sh
case "\$*" in
  --version) echo "reaper-suite 1.1.0" ;;
  "--tune-status --json") [ "$1" = old ] && { echo 'unrecognized arguments' >&2; exit 2; }
    printf '{\n  "format": 1,\n  "tuning_version": %s\n}\n' "$1" ;;
  "--tune --yes")
    printf '%s\n' "\$*" > "$T/argv"
    if [ -n "\${SUDO_ASKPASS:-}" ]; then "\$SUDO_ASKPASS" > "$T/askpass-said"; else : > "$T/askpass-said"; fi
    env > "$T/env"
    echo "wrote /etc/security/limits.d/99-reaper-suite.conf"
    exit $2 ;;
  *) exit 9 ;;
esac
FAKE
  chmod 755 "$HOME/.local/bin/reaper-suite"
}

# 1. Nothing for audio here: silent.
out=$(studio_tune)
[ -z "$out" ] || fail "no DAW, no output: $out"

# 2. REAPER without reaper-suite: a hint, nothing else.
mkdir -p "$HOME/.local/opt/reaper"
out=$(studio_tune)
case "$out" in *"nirux extras install reaper-suite"*) ;; *) fail "install hint: $out" ;; esac

# 3. The first run tunes with the held password through askpass.
SUDO_SECRET_FILE=$T/secret
printf 'hunter2\n' > "$SUDO_SECRET_FILE"
fake 1 0
out=$(studio_tune)
[ "$(cat "$T/askpass-said")" = hunter2 ] || fail 'the password reaches reaper-suite through askpass'
[ "$(cat "$T/argv")" = "--tune --yes" ] || fail "argv: $(cat "$T/argv")"
! grep -q hunter2 "$T/env" || fail 'the password is not in the environment'
! grep -q -- --kernel "$T/argv" || fail 'the bootloader is left alone'
[ "$(cat "$STUDIO_TUNE_MARK")" = 1 ] || fail 'marker 1'
case "$out" in *"limits.d"*"REAPER tuning 1: done."*) ;; *) fail "output: $out" ;; esac
[ -z "$(find "$T/tmp" "$T/run" -name '.nirux-askpass.*')" ] || fail 'the askpass helper is removed'
[ -f "$SUDO_SECRET_FILE" ] || fail 'the secret file stays for the rest of the update'

# 4. Once per tuning version.
rm -f "$T/argv"
out=$(studio_tune)
[ ! -f "$T/argv" ] || fail 'not run again for the same version'
[ -z "$out" ] || fail "quiet when current: $out"
fake 2 0
studio_tune >/dev/null
[ -f "$T/argv" ] && [ "$(cat "$STUDIO_TUNE_MARK")" = 2 ] || fail 'a new tuning version runs again'

# 5. A failing tuning never fails the update and is tried again.
fake 3 1
rm -f "$T/argv"
out=$(studio_tune) || fail 'studio_tune returns 0 when reaper-suite fails'
case "$out" in *"did not finish (exit 1)"*) ;; *) fail "failure output: $out" ;; esac
[ "$(cat "$STUDIO_TUNE_MARK")" = 2 ] || fail 'marker unchanged after a failure'

# 6. The nightly update holds no password: it waits.
rm -f "$T/argv"
out=$(NIRUX_AUTO=1 studio_tune)
[ ! -f "$T/argv" ] || fail 'not run by the nightly update'
case "$out" in *"waits for nirux update in a terminal"*) ;; *) fail "auto output: $out" ;; esac

# 7. Turned off.
out=$(NIRUX_STUDIO_TUNE=0 studio_tune)
[ -z "$out" ] && [ ! -f "$T/argv" ] || fail 'NIRUX_STUDIO_TUNE=0'

# 8. Without a held password: no askpass, sudo -n only (inside reaper-suite).
fake 4 0
out=$(SUDO_SECRET_FILE='' SUDO_ASKPASS=/bin/false studio_tune)
[ ! -s "$T/askpass-said" ] || fail 'no askpass without a held password'
[ "$(cat "$STUDIO_TUNE_MARK")" = 4 ] || fail 'marker 4'

# 9. reaper-suite 1.0.0 (no --tune-status) is brought to the pin first; when
# that fails the update goes on, and the borrowed password file is kept.
fake old 0
extras_install_one() { SUDO_SECRET_BORROWED=${SUDO_SECRET_BORROWED:-0}; [ "$SUDO_SECRET_BORROWED" = 1 ] || rm -f "$SUDO_SECRET_FILE"; die 'checksum mismatch'; }
extras_installed_version() { say 1.0.0; }
# The pin as the manifest has it (nirux-core reads it on a real computer).
extras_row() { awk -v n="$1" '$1 == n {print $1, "reaper", $2, "-"}' "$EXTRAS_MANIFEST"; }
out=$(studio_tune 2>&1) || fail 'an old reaper-suite never fails the update'
case "$out" in *"updating reaper-suite 1.0.0 to"*"could not be updated; skipped"*) ;; *) fail "old output: $out" ;; esac
[ -f "$SUDO_SECRET_FILE" ] || fail 'the failed extras install did not remove the password file'
extras_install_one() { fake 5 0; }
out=$(studio_tune)
[ "$(cat "$STUDIO_TUNE_MARK")" = 5 ] || fail "tuned after the update of reaper-suite: $out"

# 10. NIRUX AUDIO alone counts as a computer that records.
rm -rf "$HOME/.local/opt/reaper" "$HOME/.local/bin/reaper-suite"
mkdir -p "$STATE"; printf 'nirux-audio\n' > "$EXTRAS_SELECTED"
out=$(studio_tune)
case "$out" in *"reaper-suite is not installed"*) ;; *) fail "nirux-audio hint: $out" ;; esac

echo 'studio-tune: ok'
