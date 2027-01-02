#!/bin/sh
# nirux samples: the sample library shared through a server, only ever
# adding. Two machines (othala and studio) and a server folder in a test
# directory; "ssh" is a fake that runs the command here, so rsync, find and
# sha256sum do the real work. Every sample is a generated dummy file.
# After each step no file may have vanished or changed anywhere.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
# No pause for studio mode here (tests/gentle.sh tests it): a DAW running on
# the test machine must not hold the test up.
NIRUX_GENTLE=0; export NIRUX_GENTLE
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
command -v rsync >/dev/null 2>&1 || { echo 'samples: rsync missing, skipped'; exit 0; }
mkdir -p "$TEST/bin" "$TEST/server/srv/samples"
SRV=$TEST/server/srv/samples
C='NIRU Drum Samples'
cat > "$TEST/bin/fakessh" <<'EOS'
#!/bin/sh
while [ "$#" -gt 0 ]; do
  case "$1" in -o) shift 2 ;; -*) shift ;; *) break ;; esac
done
if [ -f "$FAKESSH_DOWN" ]; then echo 'ssh: connect to host nifelheim port 22: No route to host' >&2; exit 255; fi
echo "$1" >> "$FAKESSH_LOG"
shift
exec sh -c "$*"
EOS
cat > "$TEST/bin/notify" <<EOS
#!/bin/sh
printf '%s|%s\n' "\$1" "\$2" >> "$TEST/notified"
EOS
chmod 755 "$TEST/bin/fakessh" "$TEST/bin/notify"
export FAKESSH_DOWN="$TEST/down" FAKESSH_LOG="$TEST/ssh.log"
host_home() { say "$TEST/h/$1"; }
say() { printf '%s\n' "$*"; }
# conf HOST [extra lines]: the machine's samples.toml.
conf() {
  ch=$1; shift
  mkdir -p "$(host_home "$ch")/.config/nirux"
  { say '[samples]'; say "remote = \"$SRV\""
    for l in "$@"; do say "$l"; done
    say '[samples.local]'; say "\"$C\" = \"$(host_home "$ch")/Music/Drum-machines/$C\""; } > "$(host_home "$ch")/.config/nirux/samples.toml"
}
# on HOST ARGS: nirux samples ARGS as that machine.
on() {
  oh=$1; shift
  env HOME="$(host_home "$oh")" XDG_CONFIG_HOME="$(host_home "$oh")/.config" \
    XDG_STATE_HOME="$(host_home "$oh")/.local/state" XDG_DATA_HOME="$(host_home "$oh")/.local/share" \
    NIRUX_SAMPLES_HOST="$oh" NIRUX_SAMPLES_SSH="$TEST/bin/fakessh" NIRUX_SAMPLES_NOTIFY_CMD="$TEST/bin/notify" \
    NIRUX_SAMPLES_SETTLE="${SETTLE:-0}" NIRUX_SAMPLES_SPAWN=0 NIRUX_PREFIX="$(host_home "$oh")/.local" TMPDIR="$TEST" \
    sh "$SOURCE/nirux" samples "$@"
}
lib() { say "$(host_home "$1")/Music/Drum-machines/$C"; }
dummy() { mkdir -p "$(dirname "$1")"; head -c "$2" /dev/urandom > "$1"; }
# Every file below DIR with its hash, for the "nothing vanished" checks.
inventory() {
  [ -d "$1" ] || return 0
  ( cd "$1" && find . -path '*/.incoming' -prune -o -type f -print | sort | while IFS= read -r f; do
      printf '%s\t%s\n' "$(sha256sum < "$f" | cut -c1-64)" "$f"; done ) | LC_ALL=C sort
}
snap_all() {
  for s in server othala studio; do
    case "$s" in server) d=$SRV ;; *) d=$(host_home "$s")/Music/Drum-machines ;; esac
    inventory "$d" > "$TEST/inv.$s"
  done
}
# Nothing that was there before is gone or different.
kept_all() {
  for s in server othala studio; do
    case "$s" in server) d=$SRV ;; *) d=$(host_home "$s")/Music/Drum-machines ;; esac
    inventory "$d" > "$TEST/inv.$s.now"
    missing=$(LC_ALL=C comm -23 "$TEST/inv.$s" "$TEST/inv.$s.now")
    [ -z "$missing" ] || fail "$1: lost or changed on $s: $missing"
  done
}
same_tree() { diff -r "$1" "$2" >/dev/null || fail "$3: $1 and $2 differ"; }

# 1. Who has it: the sample machines by name, an explicit switch over that.
mkdir -p "$(host_home debian)"
conf othala; conf studio; conf debian
on othala status > "$TEST/out" 2>&1 || :
grep -q 'sample sync: on (othala is one of the sample machines' "$TEST/out" || fail "othala not on by default: $(cat "$TEST/out")"
on debian status > "$TEST/out" 2>&1
grep -q 'sample sync: off (debian is not one of the sample machines' "$TEST/out" || fail 'debian on by default'
on debian sync > "$TEST/out" 2>&1 && fail 'a sync ran on a machine where it is off'
conf debian 'hosts = ["debian"]'
on debian status 2>&1 | grep -q 'sample sync: on (debian is one of' || fail 'hosts = [...] not used'
conf debian 'collections = ["a/b"]' 'enabled = true'
on debian sync > "$TEST/out" 2>&1 && fail 'a collection with a slash was accepted'
grep -q 'must not be empty, start with a dot or hold a slash' "$TEST/out" || fail 'no reason for the bad collection'

# 2. othala's packs go to the server, whole, under the same names; names
# with spaces, quotes and parentheses survive.
P1="NIRU-DS-FUNERALDOOM"; P2="It's (dark) pack"
dummy "$(lib othala)/$P1/Kicks/kick 01.wav" 3000
dummy "$(lib othala)/$P1/Snares/snare.wav" 2000
dummy "$(lib othala)/$P2/hit.wav" 1500
mkdir -p "$(lib othala)/Empty pack"
dummy "$(lib othala)/loose file.txt" 10
snap_all
on othala sync > "$TEST/out" 2>&1 || fail "first sync: $(cat "$TEST/out")"
kept_all 'first sync'
same_tree "$(lib othala)/$P1" "$SRV/$C/$P1" 'P1 on the server'
same_tree "$(lib othala)/$P2" "$SRV/$C/$P2" 'P2 on the server'
[ ! -e "$SRV/$C/Empty pack" ] || fail 'an empty pack was sent'
[ ! -e "$SRV/$C/loose file.txt" ] || fail 'a loose file was sent'
[ -z "$(ls -A "$SRV/.incoming/othala/$C" 2>/dev/null)" ] || fail 'the server staging folder is not empty'
grep -q '2 sent' "$TEST/out" || fail "summary: $(cat "$TEST/out")"

# 3. studio fetches both; a second sync moves nothing.
snap_all
on studio sync > "$TEST/out" 2>&1 || fail "studio sync: $(cat "$TEST/out")"
kept_all 'studio fetch'
same_tree "$(lib othala)/$P1" "$(lib studio)/$P1" 'P1 on studio'
same_tree "$(lib othala)/$P2" "$(lib studio)/$P2" 'P2 on studio'
[ -z "$(find "$(host_home studio)/.local/state/nirux/samples/incoming" -type f 2>/dev/null)" ] || fail 'fetch staging left files'
on studio sync > "$TEST/out" 2>&1
grep -q '^2 in sync, 0 sent, 0 fetched, 0 waiting, 0 kept twice, 0 failed$' "$TEST/out" || fail "no-change sync: $(cat "$TEST/out")"
: > "$FAKESSH_LOG"
on othala sync > /dev/null 2>&1
[ "$(wc -l < "$FAKESSH_LOG")" = 1 ] || fail "a sync with nothing new used $(wc -l < "$FAKESSH_LOG") SSH calls"

# 4. A file added on studio reaches the server and othala; nothing else moves.
dummy "$(lib studio)/$P1/Kicks/kick 02.wav" 2500
snap_all
on studio sync > /dev/null 2>&1
on othala sync > /dev/null 2>&1
kept_all 'added file'
cmp -s "$(lib studio)/$P1/Kicks/kick 02.wav" "$SRV/$C/$P1/Kicks/kick 02.wav" || fail 'the new file is not on the server'
cmp -s "$(lib studio)/$P1/Kicks/kick 02.wav" "$(lib othala)/$P1/Kicks/kick 02.wav" || fail 'the new file is not on othala'

# 5. Same size, other time, same bytes: hashed once, then remembered.
touch -d '2020-01-01 00:00' "$(lib studio)/$P2/hit.wav"
on studio sync > "$TEST/out" 2>&1
grep -q '2 in sync' "$TEST/out" || fail "equal file seen as a difference: $(cat "$TEST/out")"
[ "$(wc -l < "$(host_home studio)/.local/state/nirux/samples/equal")" = 1 ] || fail 'the equal file was not remembered'
: > "$FAKESSH_LOG"
on studio sync > /dev/null 2>&1
[ "$(wc -l < "$FAKESSH_LOG")" = 1 ] || fail 'the remembered file was hashed again'

# 6. The same pack with other content: both kept, nothing replaced, one
# notification, and the pairing holds on the next syncs.
dummy "$(lib othala)/$P1/Snares/snare.wav" 2222
snap_all
rm -f "$TEST/notified"
on othala sync > "$TEST/out" 2>&1 || fail "conflict sync: $(cat "$TEST/out")"
kept_all 'conflict'
same_tree "$(lib othala)/$P1" "$SRV/$C/$P1 (othala)" "othala's version on the server"
same_tree "$SRV/$C/$P1" "$(lib othala)/$P1 (nifelheim)" "the server's version on othala"
cmp -s "$SRV/$C/$P1/Snares/snare.wav" "$(lib studio)/$P1/Snares/snare.wav" || fail 'the server copy was replaced'
[ "$(wc -l < "$TEST/notified")" = 1 ] || fail 'no notification for the conflict'
grep -q "both versions kept|\"$P1\" ($C) is not the same here and on nifelheim" "$TEST/notified" || fail "notification: $(cat "$TEST/notified")"
on othala sync > "$TEST/out" 2>&1
grep -q ' 0 kept twice' "$TEST/out" || fail "the conflict came back: $(cat "$TEST/out")"
[ "$(wc -l < "$TEST/notified")" = 1 ] || fail 'a second notification'
snap_all
on studio sync > /dev/null 2>&1
kept_all 'studio after the conflict'
same_tree "$(lib othala)/$P1" "$(lib studio)/$P1 (othala)" "othala's version on studio"
on othala status > "$TEST/out" 2>&1
grep -q "$C/$P1 (here) = $P1 (othala) (server)" "$TEST/out" || fail "status shows no pairing: $(cat "$TEST/out")"
# A file added to the renamed pack on othala goes to its pair on the server.
dummy "$(lib othala)/$P1/Toms/tom.wav" 900
on othala sync > /dev/null 2>&1
cmp -s "$(lib othala)/$P1/Toms/tom.wav" "$SRV/$C/$P1 (othala)/Toms/tom.wav" || fail 'the paired pack did not get the new file'
[ ! -e "$SRV/$C/$P1/Toms/tom.wav" ] || fail 'the new file went into the other version'

# 7. Same size, other bytes, other time: the hash finds the difference.
P3=NIRU-DS-DARKAMBIENT
dummy "$(lib othala)/$P3/a.wav" 700
on othala sync > /dev/null 2>&1
dummy "$(lib studio)/$P3/a.wav" 700
touch -d '2021-06-01 12:00' "$(lib studio)/$P3/a.wav"
snap_all
on studio sync > "$TEST/out" 2>&1
kept_all 'same size conflict'
same_tree "$(lib studio)/$P3" "$SRV/$C/$P3 (studio)" "studio's same-size version"

# 8. A pack deleted on a machine comes back: nothing is deleted anywhere.
rm -rf "$(lib studio)/${P2:?}"
on studio sync > /dev/null 2>&1
same_tree "$SRV/$C/$P2" "$(lib studio)/$P2" 'the deleted pack came back'
[ -d "$SRV/$C/$P2" ] || fail 'the server lost a pack'

# 9. A changed pack waits until it has settled.
SETTLE=3
P4=NIRU-DS-DEATHINDUSTRIAL
dummy "$(lib othala)/$P4/x.wav" 400
on othala sync > "$TEST/out" 2>&1
[ ! -e "$SRV/$C/$P4" ] || fail 'a fresh pack was sent at once'
grep -q '1 waiting' "$TEST/out" || fail "no waiting pack: $(cat "$TEST/out")"
next=$(sed -n 's/^next=//p' "$(host_home othala)/.local/state/nirux/samples/last")
[ "$next" -le 60 ] || fail "the next sync is not soon after the wait: $next"
on othala sync --dry-run > "$TEST/out" 2>&1
grep -q "waiting: $C/$P4" "$TEST/out" || fail "dry run: $(cat "$TEST/out")"
sleep 4
on othala sync > /dev/null 2>&1
same_tree "$(lib othala)/$P4" "$SRV/$C/$P4" 'the settled pack'
dummy "$(lib othala)/$P4/y.wav" 300
on othala sync --now > /dev/null 2>&1
cmp -s "$(lib othala)/$P4/y.wav" "$SRV/$C/$P4/y.wav" || fail '--now did not skip the wait'
SETTLE=0

# 10. Dry run changes nothing; offline is not an error.
dummy "$(lib othala)/NIRU-DS-NEW/z.wav" 100
snap_all
on othala sync --dry-run > "$TEST/out" 2>&1
grep -q "to send: $C/NIRU-DS-NEW" "$TEST/out" || fail "dry run plan: $(cat "$TEST/out")"
[ ! -e "$SRV/$C/NIRU-DS-NEW" ] || fail 'the dry run sent a pack'
touch "$FAKESSH_DOWN"
on othala sync > "$TEST/out" 2>&1 || fail 'offline is an error'
grep -q 'does not answer over SSH' "$TEST/out" || fail "offline: $(cat "$TEST/out")"
grep -qx 'result=offline' "$(host_home othala)/.local/state/nirux/samples/last" || fail 'offline not recorded'
rm -f "$FAKESSH_DOWN"
kept_all 'dry run and offline'

# 11. Excluded packs stay away from a machine.
conf studio 'exclude = ["NIRU-DS-NEW"]'
on othala sync > /dev/null 2>&1
on studio sync > /dev/null 2>&1
[ -d "$SRV/$C/NIRU-DS-NEW" ] || fail 'othala did not send the new pack'
[ ! -e "$(lib studio)/NIRU-DS-NEW" ] || fail 'an excluded pack was fetched'

# 12. add: a folder or a zip, never over a pack, sent at once.
SETTLE=600
mkdir -p "$TEST/in/MY PACK/sub"; dummy "$TEST/in/MY PACK/sub/one.wav" 120
on studio add "$TEST/in/MY PACK" > "$TEST/out" 2>&1 || fail "add folder: $(cat "$TEST/out")"
same_tree "$TEST/in/MY PACK" "$SRV/$C/MY PACK" 'an added folder is sent at once'
on studio add "$TEST/in/MY PACK" > "$TEST/out" 2>&1 && fail 'add replaced a pack'
grep -q 'exists already; nothing is replaced' "$TEST/out" || fail 'no reason for the refused add'
if command -v zip >/dev/null 2>&1; then
  mkdir -p "$TEST/z/ZIPPACK"; dummy "$TEST/z/ZIPPACK/two.wav" 130
  ( cd "$TEST/z" && zip -qr ../pack.zip ZIPPACK )
  on studio add "$TEST/pack.zip" --name 'Zipped one' > "$TEST/out" 2>&1 || fail "add zip: $(cat "$TEST/out")"
  cmp -s "$TEST/z/ZIPPACK/two.wav" "$(lib studio)/Zipped one/two.wav" || fail 'the zip pack is not in place'
  [ -f "$SRV/$C/Zipped one/two.wav" ] || fail 'the zip pack was not sent'
fi
SETTLE=0

# 12b. Every collection follows the same rules: NIRU Instruments sits in
# ~/Music/Instruments by default, a collection of its own in ~/Music/NAME.
I='NIRU Instruments'
dummy "$(host_home othala)/Music/Instruments/$I/NIRU-INST-JUNO/JUNO_C3.flac" 900
dummy "$(host_home othala)/Music/Field/rain/rain 1.flac" 300
conf othala 'collections = ["NIRU Drum Samples", "NIRU Instruments", "Field"]'
conf studio 'collections = ["NIRU Drum Samples", "NIRU Instruments", "Field"]'
on othala status > "$TEST/out" 2>&1
grep -q "NIRU Instruments: $(host_home othala)/Music/Instruments/NIRU Instruments <-> " "$TEST/out" || fail "instrument folder: $(cat "$TEST/out")"
# The NIRU CC0 packs sit beside it, where NIRUDDS finds them.
conf othala 'collections = ["NIRU Drum Samples", "NIRU Instruments", "CC0 Instruments", "Field"]'
on othala status > "$TEST/out" 2>&1
grep -q "CC0 Instruments: $(host_home othala)/Music/Instruments/CC0 Instruments <-> " "$TEST/out" || fail "CC0 folder: $(cat "$TEST/out")"
conf othala 'collections = ["NIRU Drum Samples", "NIRU Instruments", "Field"]'
on othala sync > /dev/null 2>&1
on studio sync > /dev/null 2>&1
same_tree "$(host_home othala)/Music/Instruments/$I" "$SRV/$I" 'instruments on the server'
same_tree "$(host_home othala)/Music/Instruments/$I/NIRU-INST-JUNO" "$(host_home studio)/Music/Instruments/$I/NIRU-INST-JUNO" 'instruments on studio'
same_tree "$SRV/Field/rain" "$(host_home studio)/Music/Field/rain" 'a collection of its own'
snap_all
dummy "$(host_home studio)/Music/Instruments/$I/NIRU-INST-JUNO/JUNO_C3.flac" 901
on studio sync > /dev/null 2>&1
[ -d "$SRV/$I/NIRU-INST-JUNO (studio)" ] || fail 'an instrument conflict was not kept twice'
cmp -s "$SRV/$I/NIRU-INST-JUNO/JUNO_C3.flac" "$(host_home othala)/Music/Instruments/$I/NIRU-INST-JUNO/JUNO_C3.flac" || fail 'an instrument was replaced'

# 13. A missing server folder is an error with a reason.
printf '[samples]\nenabled = true\nremote = "%s/nowhere"\n' "$TEST" > "$(host_home debian)/.config/nirux/samples.toml"
on debian sync > "$TEST/out" 2>&1 && fail 'a missing server folder was no error'
grep -q "has no $TEST/nowhere" "$TEST/out" || fail "no reason: $(cat "$TEST/out")"

# 14. on and off write enabled and keep the other settings.
conf studio 'exclude = ["NIRU-DS-NEW"]'
on studio off > "$TEST/out" 2>&1
grep -qx 'enabled = false' "$(host_home studio)/.config/nirux/samples.toml" || fail 'off did not write enabled = false'
grep -q '^exclude = \["NIRU-DS-NEW"\]' "$(host_home studio)/.config/nirux/samples.toml" || fail 'off lost a setting'
on studio status 2>&1 | grep -q 'sample sync: off (enabled = false' || fail 'off not in status'
on studio on > /dev/null 2>&1
[ "$(grep -c '^enabled' "$(host_home studio)/.config/nirux/samples.toml")" = 1 ] || fail 'on wrote enabled twice'
grep -qx 'enabled = true' "$(host_home studio)/.config/nirux/samples.toml" || fail 'on did not write enabled = true'
rm -f "$(host_home studio)/.config/nirux/samples.toml"
on studio off > /dev/null 2>&1
grep -q '^\[samples\]' "$(host_home studio)/.config/nirux/samples.toml" || fail 'off without a file wrote no table'

# 15. The autostart entry and the watcher (library functions).
(
  HOME=$(host_home othala); XDG_CONFIG_HOME=$HOME/.config; XDG_STATE_HOME=$HOME/.local/state
  export HOME XDG_CONFIG_HOME XDG_STATE_HOME NIRUX_LIBRARY=1 NIRUX_SAMPLES_HOST=othala
  # shellcheck disable=SC1091
  . "$SOURCE/nirux"
  unset NIRUX_SYSTEM_ROOT
  ENTRY=$XDG_CONFIG_HOME/autostart/nirux-samples.desktop
  samples_autostart_apply
  grep -qx 'Exec=nirux samples watch' "$ENTRY" || fail 'no autostart entry where it is on'
  grep -qx 'X-NIRUX-Managed=nirux-samples' "$ENTRY" || fail 'the entry is not marked'
  samples_set_enabled false
  samples_autostart_apply
  [ ! -e "$ENTRY" ] || fail 'the entry stayed where it is off'
  printf '[Desktop Entry]\nType=Application\nExec=nirux samples watch\nHidden=true\n' > "$ENTRY"
  samples_set_enabled true
  samples_autostart_apply
  grep -qx 'Hidden=true' "$ENTRY" || fail "the user's entry was replaced"
  # One round of the watcher: a sync, the state, no pid left.
  printf '#!/bin/sh\necho "$*" >> %s/watch-ran\nprintf "time=1\\nresult=ok\\nnext=600\\n" > "%s/last"\n' "$TEST" "$(samples_dir)" > "$TEST/bin/fake-nirux"
  chmod 755 "$TEST/bin/fake-nirux"
  NIRUX_SAMPLES_SELF=$TEST/bin/fake-nirux NIRUX_SAMPLES_DELAY=0 NIRUX_SAMPLES_ONCE=1 NIRUX_SAMPLES_ANY_SESSION=1 samples_watch
  grep -qx 'samples sync --auto' "$TEST/watch-ran" || fail 'the watcher did not sync'
  [ ! -e "$(samples_dir)/watch.pid" ] || fail 'the watcher left its pid file'
  # No session: the watcher leaves without a sync.
  rm -f "$TEST/watch-ran"
  printf '#!/bin/sh\nexit 1\n' > "$TEST/bin/pgrep"; chmod 755 "$TEST/bin/pgrep"
  PATH=$TEST/bin:$PATH NIRUX_SAMPLES_SELF=$TEST/bin/fake-nirux NIRUX_SAMPLES_DELAY=0 NIRUX_SAMPLES_ONCE=1 samples_watch
  [ ! -e "$TEST/watch-ran" ] || fail 'the watcher synced without a session'
  grep -q 'samples) shift; samples_command' "$SOURCE/nirux" || fail 'nirux samples is not dispatched'
  grep -q 'samples_apply || :' "$SOURCE/nirux" || fail 'install and update do not set up the watcher'
)

# The whole time, the server and the machines only gained files.
[ -z "$(find "$SRV" -name '.~tmp~' 2>/dev/null)" ] || fail 'rsync temporary folders left'
echo 'samples: ok'
