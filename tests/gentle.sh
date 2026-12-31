#!/bin/sh
# Gentle big copies (09-gentle.sh): nirux samples sync runs at nice 19 in
# the idle I/O class, waits while studio mode is on when the watcher starts
# it, and pauses (SIGSTOP) and goes on (SIGCONT) by hand. niructl is a fake
# whose studio status a file says; rsync is a slow wrapper around the real
# one that ticks while it runs.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; [ ! -f "$TEST/err" ] || sed 's/^/  err: /' "$TEST/err" >&2; exit 1; }
command -v rsync >/dev/null 2>&1 || { echo 'gentle: rsync missing, skipped'; exit 0; }
command -v pgrep >/dev/null 2>&1 || { echo 'gentle: pgrep missing, skipped'; exit 0; }
REAL_RSYNC=$(command -v rsync)
mkdir -p "$TEST/bin" "$TEST/srv/samples" "$TEST/h/.config/nirux"
SRV=$TEST/srv/samples C='NIRU Drum Samples' LIB="$TEST/h/Music/$C"
cat > "$TEST/bin/fakessh" <<'EOS'
#!/bin/sh
while [ "$#" -gt 0 ]; do
  case "$1" in -o) shift 2 ;; -*) shift ;; *) break ;; esac
done
shift
exec sh -c "$*"
EOS
cat > "$TEST/bin/niructl" <<EOS
#!/bin/sh
[ "\$1 \$2" = 'studio status' ] || exit 2
cat "$TEST/studio"
EOS
cat > "$TEST/bin/rsync" <<EOS
#!/bin/sh
# Only the local side ticks (the "server" side runs rsync too).
case " \$* " in *' --server '*) exec "$REAL_RSYNC" "\$@" ;; esac
printf '%s %s\n' "\$(ps -o ni= -p \$\$ | tr -d ' ')" "\$(ionice -p \$\$ 2>/dev/null | cut -d: -f1)" >> "$TEST/prio"
i=0
while [ "\$i" -lt 15 ]; do echo tick >> "$TEST/ticks"; sleep 0.1; i=\$((i + 1)); done
exec "$REAL_RSYNC" "\$@"
EOS
chmod 755 "$TEST/bin/fakessh" "$TEST/bin/niructl" "$TEST/bin/rsync"
printf '[samples]\nenabled = true\nremote = "%s"\n[samples.local]\n"%s" = "%s"\n' "$SRV" "$C" "$LIB" > "$TEST/h/.config/nirux/samples.toml"
studio() { echo "studio $1" > "$TEST/studio"; }
on() {
  env PATH="$TEST/bin:$PATH" DISPLAY=:97 HOME="$TEST/h" XDG_CONFIG_HOME="$TEST/h/.config" \
    XDG_STATE_HOME="$TEST/h/.local/state" XDG_DATA_HOME="$TEST/h/.local/share" NIRUX_PREFIX="$TEST/h/.local" \
    NIRUX_SAMPLES_HOST=othala NIRUX_SAMPLES_SSH="$TEST/bin/fakessh" NIRUX_SAMPLES_SETTLE=0 NIRUX_SAMPLES_SPAWN=0 \
    NIRUX_SAMPLES_NOTIFY_CMD=true NIRUX_GENTLE_POLL=0.2 NIRUX_GENTLE_LOG="$TEST/gentle.log" TMPDIR="$TEST" \
    sh "$SOURCE/nirux" samples "$@"
}
pack() { mkdir -p "$LIB/$1"; head -c 2000 /dev/urandom > "$LIB/$1/hit.wav"; }
ticks() { wc -l < "$TEST/ticks" 2>/dev/null | tr -d ' ' || echo 0; }

# 1. Studio mode off: the sync runs, at nice 19 in the idle class.
studio off; pack P1
on sync > "$TEST/out" 2> "$TEST/err" || fail "sync: $(cat "$TEST/out")"
[ -f "$SRV/$C/P1/hit.wav" ] || fail 'P1 not sent'
read -r ni cls < "$TEST/prio" || :
[ "$ni" = 19 ] || fail "rsync ran at nice $ni"
if command -v ionice >/dev/null 2>&1; then [ "$cls" = idle ] || fail "rsync ran in I/O class $cls"; fi
! grep -q paused "$TEST/gentle.log" 2>/dev/null || fail 'paused with studio mode off'

# 2. Studio mode on: the watcher's sync waits and says so; nothing moves.
studio on; pack P2
on sync --auto > "$TEST/out" 2> "$TEST/err" || fail "auto sync: $(cat "$TEST/out")"
[ ! -e "$SRV/$C/P2" ] || fail 'the watcher synced while studio mode is on'
grep -q '^result=waiting' "$TEST/h/.local/state/nirux/samples/last" || fail "no waiting state: $(cat "$TEST/h/.local/state/nirux/samples/last")"
on status > "$TEST/out" 2>&1 || :
grep -q 'studio mode is on' "$TEST/out" || fail "status does not say why: $(cat "$TEST/out")"

# 3. By hand while studio mode is on: it starts, pauses, goes on when it is off.
: > "$TEST/ticks"
on sync > "$TEST/out" 2> "$TEST/err" &
job=$!
n=0; while [ ! -s "$TEST/gentle.log" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n + 1)); done
grep -q paused "$TEST/gentle.log" || fail 'not paused while studio mode is on'
sleep 0.6; t1=$(ticks); sleep 1; t2=$(ticks)
[ "$t1" = "$t2" ] || fail "the copy went on while paused ($t1 -> $t2 ticks)"
[ ! -e "$SRV/$C/P2" ] || fail 'P2 arrived while paused'
studio off
n=0; while kill -0 "$job" 2>/dev/null && [ "$n" -lt 150 ]; do sleep 0.1; n=$((n + 1)); done
wait "$job" || fail "the paused sync failed: $(cat "$TEST/out")"
[ -f "$SRV/$C/P2/hit.wav" ] || fail 'P2 not sent after studio mode went off'
grep -q resumed "$TEST/gentle.log" || fail 'never resumed'
grep -q 'paused while studio mode is on' "$TEST/err" || fail 'no pause message'

# 4. --anyway: no pause.
studio on; pack P3; : > "$TEST/gentle.log"
on sync --anyway > "$TEST/out" 2> "$TEST/err" || fail "--anyway: $(cat "$TEST/out")"
[ -f "$SRV/$C/P3/hit.wav" ] || fail 'P3 not sent with --anyway'
[ ! -s "$TEST/gentle.log" ] || fail '--anyway paused'
echo 'gentle: ok'
