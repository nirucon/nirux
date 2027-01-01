#!/bin/sh
# nirux audio fix (fixaudio) and the stuck-graph check of nirux audio check
# and nirux doctor: a driver that runs no cycles while streams wait on it is
# named with the way out; the fix restarts the trio (systemd user services,
# or on Void this session's own processes), puts studio mode's buffer back
# and waits until the probe's driver runs cycles. Offline: pw-top reads a
# file, systemctl, pw-play, wpctl, pipewire and niructl are stubs.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none
export NIRUX_AUDIO_PWTOP=$TEST/pw-top.txt NIRUX_AUDIO_FIX_WAIT=3
export XDG_RUNTIME_DIR=$TEST/run
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin" "$XDG_RUNTIME_DIR" "$NIRUX_PREFIX/bin"
LOG=$TEST/calls.log
: > "$LOG"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

stuck() {
  cat > "$NIRUX_AUDIO_PWTOP" <<'PWTOP'
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
S   30      0      0    ---     ---   ---   ---     0                  Dummy-Driver
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
S   30      0      0    ---     ---   ---   ---     0                  Dummy-Driver
R   58      0      0    ---     ---   ---   ---     0    S32LE 4 48000 alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0
R   91      0      0    ---     ---   ---   ---     0    F32LE 2 48000  + Helium
R   92      0      0    ---     ---   ---   ---     0    F32LE 2 48000  + pw-play
PWTOP
}
# shellcheck disable=SC2120 # the stream name is optional
running() { # [STREAM]
  cat > "$NIRUX_AUDIO_PWTOP" <<PWTOP
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
R   58    256  48000  12.1us  40.3us  0.01  0.02    0    S32LE 4 48000 alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0
R   93      0      0   1.3us   2.6us  0.00  0.00    0    S16LE 2 48000  + ${1:-nirux-fixaudio-probe}
PWTOP
}
idle() {
  cat > "$NIRUX_AUDIO_PWTOP" <<'PWTOP'
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
S   58      0      0    ---     ---   ---   ---     0                  alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0
PWTOP
}

# Stubs. systemctl --user restart makes the graph run again (AFTER says how).
printf 'running\n' > "$TEST/after"
cat > "$TEST/bin/systemctl" <<EOF
#!/bin/sh
echo "systemctl \$*" >> "$LOG"
case "\$*" in
  *restart*)
    case "\$(cat "$TEST/after")" in
      running) cat > "$NIRUX_AUDIO_PWTOP" <<'X'
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
R   58    256  48000  12.1us  40.3us  0.01  0.02    0    S32LE 4 48000 alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0
R   93      0      0   1.3us   2.6us  0.00  0.00    0    S16LE 2 48000  + nirux-fixaudio-probe
X
      ;;
      fail) exit 1 ;;
      *) : ;;
    esac ;;
esac
exit 0
EOF
cat > "$TEST/bin/wpctl" <<EOF
#!/bin/sh
[ -e "$TEST/wpctl-down" ] && exit 1
exit 0
EOF
cat > "$TEST/bin/pw-play" <<EOF
#!/bin/sh
echo "pw-play \$*" >> "$LOG"
for a in "\$@"; do f=\$a; done
# A real WAV header: RIFF, WAVE, 48000 Hz.
head -c 4 "\$f" | grep -q RIFF || { echo 'pw-play: not a WAV' >> "$LOG"; exit 1; }
[ "\$(od -An -tu4 -j24 -N4 "\$f" | tr -d ' ')" = 48000 ] || { echo 'pw-play: wrong rate' >> "$LOG"; exit 1; }
exec sleep 30
EOF
cat > "$NIRUX_PREFIX/bin/niructl" <<EOF
#!/bin/sh
echo "niructl \$*" >> "$LOG"
case "\$*" in
  'studio status') cat "$TEST/studio" ;;
  'studio reapply') echo 'PipeWire buffer: 128 frames again (PipeWire started again)' ;;
esac
EOF
printf 'studio off\n' > "$TEST/studio"
chmod 755 "$TEST/bin/"* "$NIRUX_PREFIX/bin/niructl"
export PATH="$TEST/bin:$PATH"
export DISPLAY=:77 NIRUX_AUDIO_SYSTEMD=yes
# shellcheck disable=SC1091
. "$SOURCE/nirux"
unset NIRUX_LIBRARY

# The graph state from pw-top.
stuck
[ "$(audio_graph_state)" = 'stuck alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0 2' ] ||
  fail "stuck graph: $(audio_graph_state)"
running
[ "$(audio_graph_state)" = 'runs alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0 256 1' ] ||
  fail "running graph: $(audio_graph_state)"
[ -n "$(audio_graph_state nirux-fixaudio-probe)" ] || fail 'the probe stream was not found'
[ -z "$(audio_graph_state Helium)" ] || fail 'a stream that is not there was found'
idle
[ -z "$(audio_graph_state)" ] || fail "an idle device is not stuck: $(audio_graph_state)"
echo 'PASS: pw-top tells a stuck graph from a running and an idle one'

# nirux audio check names it and fails; an idle or running graph is fine.
stuck
out=$(audio_graph_doctor 'realtime audio:') && fail "a stuck graph passed: $out"
printf '%s\n' "$out" | grep -qF 'WARNING the audio graph is stuck: alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0 is running but runs no cycles while 2 stream(s)' ||
  fail "stuck words: $out"
printf '%s\n' "$out" | grep -qF 'run fixaudio (nirux audio fix)' || fail "no fixaudio hint: $out"
running
out=$(audio_graph_doctor) || fail "a running graph failed: $out"
[ -z "$out" ] || fail "a running graph said: $out"
idle
audio_graph_doctor >/dev/null || fail 'an idle graph failed'
echo 'PASS: nirux audio check names a stuck graph and suggests fixaudio'

# The fix with systemd: restart, probe, OK.
stuck
out=$(audio_fix) || fail "fix failed: $out"
grep -qx 'systemctl --user restart pipewire pipewire-pulse wireplumber' "$LOG" || fail "no restart: $(cat "$LOG")"
printf '%s\n' "$out" | grep -qF 'fixaudio: OK: alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0 runs again (256 frames)' ||
  fail "no OK: $out"
grep -q '^pw-play -P { node.name = nirux-fixaudio-probe' "$LOG" || fail "no probe: $(cat "$LOG")"
grep -q 'pw-play: ' "$LOG" && fail "the probe file: $(cat "$LOG")"
grep -q 'studio reapply' "$LOG" && fail 'studio mode is off but was applied again'
pgrep -f "$TEST/bin/pw-play" >/dev/null 2>&1 && fail 'the probe still plays'
ls "${TMPDIR:-/tmp}"/nirux-fixaudio.* >/dev/null 2>&1 && fail 'the probe folder was left'
echo 'PASS: fixaudio restarts the user services and checks the output runs'

# Studio mode on: its buffer is forced again.
printf 'studio on\n' > "$TEST/studio"
: > "$LOG"; stuck
out=$(audio_fix) || fail "fix with studio mode failed: $out"
grep -qx 'niructl studio reapply' "$LOG" || fail "studio mode not applied again: $(cat "$LOG")"
printf '%s\n' "$out" | grep -qF 'fixaudio: studio mode: PipeWire buffer: 128 frames again' || fail "studio words: $out"
printf 'studio off\n' > "$TEST/studio"
echo 'PASS: fixaudio puts studio mode back'

# Still stuck after the restart: FAILED with the next step.
printf 'nothing\n' > "$TEST/after"
: > "$LOG"; stuck
cp "$NIRUX_AUDIO_PWTOP" "$TEST/stuck.txt"
# The probe joins the stuck driver.
sed 's/+ pw-play/+ nirux-fixaudio-probe/' "$TEST/stuck.txt" > "$NIRUX_AUDIO_PWTOP"
if out=$(audio_fix); then fail "a graph that stays stuck passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'FAILED: alsa_output.usb-Focusrite_Scarlett_4i4_USB-00.pro-output-0 still runs no cycles' || fail "stays stuck: $out"
# Nothing takes the probe.
idle
if out=$(audio_fix); then fail "no output passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'FAILED: no output took the test sound' || fail "no output: $out"
# The restart itself fails.
printf 'fail\n' > "$TEST/after"
if out=$(audio_fix); then fail "a failed restart passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'FAILED: the restart did not work' || fail "failed restart: $out"
# PipeWire never answers.
printf 'running\n' > "$TEST/after"; touch "$TEST/wpctl-down"
out=$(NIRUX_AUDIO_FIX_WAIT=1 audio_fix 2>&1) && fail "PipeWire down passed: $out"
rm -f "$TEST/wpctl-down"
echo 'PASS: fixaudio says what is still wrong'

# Void (no systemd): only this session's processes, started as the session does.
export NIRUX_AUDIO_SYSTEMD=no
for p in pipewire wireplumber pipewire-pulse; do
  printf '#!/bin/sh\necho "start %s" >> %s\n' "$p" "$LOG" > "$TEST/bin/$p"
  chmod 755 "$TEST/bin/$p"
done
session_spawn() { "$@"; }
: > "$LOG"; stuck
: > "$XDG_RUNTIME_DIR/pipewire-0"
out=$(audio_pipewire_restart) || fail "void restart: $out"
[ "$(grep -c '^start ' "$LOG")" = 3 ] || fail "void starts: $(cat "$LOG")"
[ "$(sed -n 1p "$LOG")" = 'start pipewire' ] || fail "PipeWire is not first: $(cat "$LOG")"
grep -q systemctl "$LOG" && fail 'systemctl on Void'
[ ! -e "$XDG_RUNTIME_DIR/pipewire-0" ] || fail 'the stale socket was left'
echo 'PASS: on Void the session way'

# nirux doctor offers the fix; the launcher's command line and fixaudio.
grep -q "audio) audio_fix ;;" "$SOURCE/nirux" || fail 'doctor --fix does not run fixaudio'
WORK=$TEST/work; mkdir -p "$WORK"
stage_fixaudio "$TEST/fixaudio"
printf '#!/bin/sh\necho "nirux $*"\n' > "$TEST/nirux"; chmod 755 "$TEST/nirux"
[ "$("$TEST/fixaudio")" = 'nirux audio fix' ] || fail "fixaudio runs: $("$TEST/fixaudio")"
grep -q 'stage_fixaudio "$WORK/generation/bin/fixaudio"' "$SOURCE/nirux" || fail 'fixaudio is not staged'
usage | grep -qF 'nirux audio fix' || fail 'usage lacks audio fix'
echo 'audio-fix: ok'
