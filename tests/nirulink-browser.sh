#!/bin/sh
# NIRULINK's browser part (nirulink-browser and nirulink-extension.crx) follows
# the active program generation. Offline and hermetic: fake generations, a
# fake nirulink-browser that writes what the real one writes, no browser.
#   staging: the CRX joins the generation, only from NIRULINK 0.2.0 on;
#   activate: registers after `current` moved, quietly skipped without Helium,
#     idempotent, one note for what's new;
#   a generation without the browser part unregisters with the one before;
#   rollback (both ways) stays consistent; uninstall unregisters.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export DBUS_SESSION_BUS_ADDRESS=disabled:
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache XDG_DATA_HOME=$HOME/.local/share
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none NIRUX_STUDIO_TUNE=0
mkdir -p "$HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
as_root() { "$@"; }
CALLS=$TEST/calls
REG=$XDG_CONFIG_HOME/net.imput.helium
HOSTFILE=$REG/NativeMessagingHosts/net.nirucon.nirulink.json
EXTFILE=$REG/'External Extensions'/nadfcmhjemdlhmpjdhdboieaamnfggka.json
# Helium is "installed" while this file exists (browser_path is the check).
HELIUM=$TEST/helium-present
browser_path() { [ -f "$HELIUM" ] && say "$HELIUM"; }

# A fake nirulink-browser VERSION: the two files the real one writes, with
# "wrote", "up to date" and "removed" as it prints them; every call logged
# with the generation `current` names at that moment.
fake_browser() { # PATH VERSION
  cat > "$1" <<FAKE
#!/bin/sh
printf '%s %s %s\n' "$2" "\$(readlink "$STATE/current")" "\$*" >> "$CALLS"
[ "\$1" = install ] || exit 2; shift
host=; crx=; remove=0
while [ "\$#" -gt 0 ]; do
  case "\$1" in --host) host=\$2; shift 2 ;; --crx) crx=\$2; shift 2 ;; --remove) remove=1; shift ;; *) exit 2 ;; esac
done
for f in "$HOSTFILE" "$EXTFILE"; do
  if [ "\$remove" = 1 ]; then [ ! -e "\$f" ] || { rm -f "\$f"; echo "removed \$f"; }; continue; fi
  [ -f "\$host" ] && [ -f "\$crx" ] || { echo "missing \$host or \$crx" >&2; exit 1; }
  case "\$f" in *NativeMessagingHosts*) want="host \$host" ;; *) want="crx \$crx $2" ;; esac
  if [ "\$(cat "\$f" 2>/dev/null)" = "\$want" ]; then echo "up to date: \$f"; else mkdir -p "\${f%/*}"; echo "\$want" > "\$f"; echo "wrote \$f"; fi
done
FAKE
  chmod +x "$1"
}
make_prog() { printf '#!/bin/sh\necho "%s %s"\n' "${1##*/}" "$2" > "$1"; chmod +x "$1"; }
# A generation: core programs and, with LINK set, NIRULINK's browser part.
new_generation() { # NAME LINK-VERSION|-
  WORK=$TEST/work.$1
  rm -rf "$WORK"; mkdir -p "$WORK/generation/bin"
  make_prog "$WORK/generation/bin/niruwm" 1.0.0
  make_prog "$WORK/generation/bin/nirulink" "${2#-}"
  if [ "$2" != - ]; then
    fake_browser "$WORK/generation/bin/nirulink-browser" "$2"
    mkdir -p "$WORK/download/nirulink"; printf 'Cr24 %s\n' "$2" > "$WORK/download/nirulink/nirulink-extension.crx"
    nirulink_stage_crx
    rm -rf "$WORK/download"
  fi
  # shellcheck disable=SC2034 # read by activate
  RELEASE=$1
}
calls() { cat "$CALLS" 2>/dev/null || :; }
reset_calls() { rm -f "$CALLS"; NIRULINK_BROWSER_WROTE=0; }
CRX=$STATE/current/share/nirulink/nirulink-extension.crx

# ── Staging ──────────────────────────────────────────────────────────────────
[ "$(component_files nirulink 0.1.0)" = nirulink ] || fail 'NIRULINK 0.1.0 has no browser program'
[ "$(component_files nirulink 0.2.0)" = 'nirulink nirulink-browser' ] || fail 'NIRULINK 0.2.0 stages nirulink-browser'
[ "$(component_files nirulink)" = 'nirulink nirulink-browser' ] || fail 'the newest layout has nirulink-browser'
WORK=$TEST/stage; mkdir -p "$WORK/generation"
nirulink_stage_crx
[ ! -e "$WORK/generation/share" ] || fail 'a release without the CRX staged one'
mkdir -p "$WORK/download/nirulink"; echo crx > "$WORK/download/nirulink/nirulink-extension.crx"
nirulink_stage_crx
[ -f "$WORK/generation/share/nirulink/nirulink-extension.crx" ] || fail 'the CRX did not join the generation'
[ "$(stat -c %a "$WORK/generation/share/nirulink/nirulink-extension.crx")" = 644 ] || fail 'the CRX is not 0644'
[ ! -e "$WORK/generation/bin/nirulink-extension.crx" ] || fail 'the CRX landed in bin/'

# ── Activation ───────────────────────────────────────────────────────────────
new_generation g1 -; activate >/dev/null
[ -z "$(calls)" ] || fail "a generation without the browser part called: $(calls)"

reset_calls; new_generation g2 0.2.0; out=$(activate)
[ -z "$(calls)" ] || fail 'registered without Helium'
[ ! -e "$HOSTFILE" ] || fail 'host file written without Helium'
case "$out" in *NIRULINK*) fail "said something without Helium: $out" ;; esac

: > "$HELIUM"
reset_calls; new_generation g3 0.2.0; activate > "$TEST/out"
g3=$STATE/generations/g3-g3
[ "$(calls)" = "0.2.0 $g3 install --host $BIN/nirulink-browser --crx $CRX" ] ||
  fail "activation did not register once, after current moved, with stable paths: $(calls)"
[ "$NIRULINK_BROWSER_WROTE" = 1 ] || fail 'a first registration is not noted'
grep -q 'Restart Helium once' "$TEST/out" || fail 'the restart note was not printed'
[ "$(cat "$HOSTFILE")" = "host $BIN/nirulink-browser" ] || fail 'host file'
[ "$(cat "$EXTFILE")" = "crx $CRX 0.2.0" ] || fail 'extension file'
[ "$(readlink "$BIN/nirulink-browser")" = "$STATE/current/bin/nirulink-browser" ] || fail 'front link'
[ "$(cat "$CRX")" = 'Cr24 0.2.0' ] || fail 'the CRX is not reachable through current'

# The same again: idempotent, no second note.
reset_calls; new_generation g4 0.2.0; activate > "$TEST/out"
[ "$(calls | wc -l)" = 1 ] || fail 'the second activation did not run the hook once'
[ "$NIRULINK_BROWSER_WROTE" = 0 ] || fail 'an unchanged registration was noted again'
! grep -q 'Restart Helium' "$TEST/out" || fail 'the restart note came again'

# A failing registration never fails the activation.
reset_calls; new_generation g4b 0.2.0
printf '#!/bin/sh\necho "boom" >&2\nexit 1\n' > "$WORK/generation/bin/nirulink-browser"
activate > "$TEST/out" || fail 'a failing registration failed the activation'
grep -q 'could not register' "$TEST/out" || fail 'a failing registration was silent'
rm -rf "$STATE/generations/g4b-g4b"
new_generation g4 0.2.0; rm -rf "$STATE/generations/g4-g4"; activate >/dev/null

# A newer NIRULINK changes the version: registered again, noted again.
reset_calls; new_generation g5 0.2.1; activate >/dev/null
[ "$(cat "$EXTFILE")" = "crx $CRX 0.2.1" ] || fail 'the new version was not registered'
[ "$NIRULINK_BROWSER_WROTE" = 1 ] || fail 'a changed registration is not noted'

# A generation without the browser part: unregistered with the one before.
reset_calls; new_generation g6 -; activate >/dev/null
[ "$(calls)" = "0.2.1 $STATE/generations/g6-g6 install --remove" ] || fail "removal: $(calls)"
[ ! -e "$HOSTFILE" ] && [ ! -e "$EXTFILE" ] || fail 'the registration stayed'
[ ! -e "$BIN/nirulink-browser" ] && [ ! -L "$BIN/nirulink-browser" ] || fail 'front link stayed'

# ── Rollback ─────────────────────────────────────────────────────────────────
reset_calls; ( rollback ) >/dev/null
[ "$(readlink "$STATE/current")" = "$STATE/generations/g5-g5" ] || fail 'rollback target'
[ "$(calls)" = "0.2.1 $STATE/generations/g5-g5 install --host $BIN/nirulink-browser --crx $CRX" ] ||
  fail "rollback did not register again: $(calls)"
[ "$(cat "$EXTFILE")" = "crx $CRX 0.2.1" ] && [ -f "$HOSTFILE" ] || fail 'rollback registration'
[ -x "$BIN/nirulink-browser" ] || fail 'rollback front link'
[ "$(cat "$CRX")" = 'Cr24 0.2.1' ] || fail 'the CRX path does not lead to the restored generation'

reset_calls; ( rollback ) >/dev/null
[ "$(readlink "$STATE/current")" = "$STATE/generations/g6-g6" ] || fail 'rollback forward target'
[ "$(calls)" = "0.2.1 $STATE/generations/g6-g6 install --remove" ] || fail "rollback forward: $(calls)"
[ ! -e "$HOSTFILE" ] && [ ! -e "$EXTFILE" ] || fail 'rollback forward left the registration'

# Rollback between two generations with the browser part, older version.
reset_calls; new_generation g7 0.2.1; activate >/dev/null
reset_calls; new_generation g8 0.2.2; activate >/dev/null
reset_calls; ( rollback ) >/dev/null
[ "$(cat "$EXTFILE")" = "crx $CRX 0.2.1" ] || fail 'a rollback to an older NIRULINK left the newer version registered'

# ── What's new ───────────────────────────────────────────────────────────────
printf 'version %s\nfrom 0.0.1\nSomething\n' "$VERSION" > "$WHATS_NEW"
whats_new_add "$NIRULINK_BROWSER_NOTE"; whats_new_add "$NIRULINK_BROWSER_NOTE"
[ "$(grep -cxF "$NIRULINK_BROWSER_NOTE" "$WHATS_NEW")" = 1 ] || fail "what's new note missing or twice"
printf 'version 0.0.2\nfrom 0.0.1\n' > "$WHATS_NEW"
whats_new_add "$NIRULINK_BROWSER_NOTE"
! grep -qF 'Restart Helium' "$WHATS_NEW" || fail "a note was added to another version's what's new"

# ── Uninstall ────────────────────────────────────────────────────────────────
reset_calls; new_generation g9 0.2.2; activate >/dev/null
[ -f "$EXTFILE" ] || fail 'not registered before uninstall'
reset_calls; nirulink_browser_remove "$STATE/current/bin/nirulink-browser" >/dev/null
[ ! -e "$HOSTFILE" ] && [ ! -e "$EXTFILE" ] || fail 'uninstall left the registration'
grep -q 'nirulink_browser_remove "$STATE/current/bin/nirulink-browser"' "$SOURCE/src/71-lifecycle.sh" ||
  fail 'nirux uninstall does not unregister'
echo 'nirulink-browser: all checks passed'
