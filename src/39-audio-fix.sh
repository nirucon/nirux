# `nirux audio fix` (also `fixaudio`) and the stuck-graph check of
# `nirux audio check` (0.15.96).
#
# A PipeWire graph can get stuck: the sound card's node says "running" and
# ALSA's pointer moves, but the driver runs no cycles (pw-top shows QUANT 0
# for it) while the programs' streams are linked to it and pile up. No
# program has sound until PipeWire, pipewire-pulse and WirePlumber restart.
# othala had it on 2027-01-01 after perf tests with a forced quantum.
#
# The fix restarts the three the way this computer runs them (systemd user
# services, or on Void the way niruwm-session starts them), puts studio
# mode's forced buffer and rate back (`niructl studio reapply`), plays a
# short silent probe to the default output and waits until its driver runs
# cycles again. Test seams: NIRUX_AUDIO_PWTOP (a pw-top -b file, read on
# every look), NIRUX_AUDIO_SYSTEMD (yes/no), NIRUX_AUDIO_FIX_WAIT (seconds,
# default 10).

# pw-top -b, two refreshes (the first has no timings yet).
audio_pw_top_raw() {
  if [ -n "${NIRUX_AUDIO_PWTOP:-}" ]; then
    cat "$NIRUX_AUDIO_PWTOP" 2>/dev/null
    return
  fi
  command -v pw-top >/dev/null 2>&1 || return 1
  aptr_t=
  if command -v timeout >/dev/null 2>&1; then aptr_t='timeout 5'; fi
  aptr_out=$($aptr_t pw-top -b -n 2 2>/dev/null) || [ -n "${aptr_out:-}" ] || return 1
  printf '%s\n' "$aptr_out"
}

# The drivers that have running streams, from the last refresh of pw-top:
# "stuck NAME STREAMS" for a driver that runs no cycles (QUANT 0) while
# streams are linked to it, "runs NAME QUANTUM STREAMS" for one that runs.
# $1 (optional): only drivers one of whose streams is named so.
audio_graph_state() {
  ags_raw=$(audio_pw_top_raw) || return 1
  printf '%s\n' "$ags_raw" | awk -v want="${1:-}" '
    $1 == "S" && $2 == "ID" { n = 0; cur = 0; next }
    NF >= 4 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ {
      if (index($0, " + ") > 0) {
        if (cur) {
          if ($1 == "R") run[cur]++
          if (want != "" && $NF == want) hit[cur] = 1
        }
        next
      }
      cur = ++n; name[n] = $NF; q[n] = $3 + 0; run[n] = 0; hit[n] = 0
    }
    END {
      for (i = 1; i <= n; i++) {
        if (run[i] == 0) continue
        if (want != "" && !hit[i]) continue
        if (q[i] == 0) print "stuck", name[i], run[i]
        else print "runs", name[i], q[i], run[i]
      }
    }'
}

# `nirux audio check`: a stuck graph, with the way out. $1 the line prefix.
audio_graph_doctor() {
  agd_p=${1:-'realtime audio:'}
  agd_state=$(audio_graph_state) || return 0
  agd_rc=0
  while read -r agd_what agd_name agd_a agd_b; do
    case "$agd_what" in
      stuck)
        say "$agd_p WARNING the audio graph is stuck: $agd_name is running but runs no cycles while $agd_a stream(s) wait on it, so no program has sound; run fixaudio (nirux audio fix) to restart PipeWire"
        agd_rc=1 ;;
      runs) : "$agd_b" ;;
    esac
  done <<EOF
$agd_state
EOF
  return "$agd_rc"
}

# yes when PipeWire runs as systemd user services here.
audio_pw_systemd() {
  case "${NIRUX_AUDIO_SYSTEMD:-}" in
    yes|no) say "$NIRUX_AUDIO_SYSTEMD"; return 0 ;;
  esac
  if command -v systemctl >/dev/null 2>&1 && systemctl --user cat wireplumber.service >/dev/null 2>&1; then
    say yes
  else
    say no
  fi
}

audio_pw_answers() {
  command -v wpctl >/dev/null 2>&1 || return 1
  if command -v timeout >/dev/null 2>&1; then timeout 2 wpctl status >/dev/null 2>&1
  else wpctl status >/dev/null 2>&1
  fi
}

# This session's processes named $1 (their XDG_RUNTIME_DIR is ours): a
# user-wide kill could take the sound of another session of the account.
audio_own_pids() {
  for aop_pid in $(pgrep -u "$(id -u)" -x "$1" 2>/dev/null); do
    aop_rt=$(tr '\0' '\n' < "/proc/$aop_pid/environ" 2>/dev/null | sed -n 's/^XDG_RUNTIME_DIR=//p')
    [ "$aop_rt" = "${XDG_RUNTIME_DIR:-}" ] && say "$aop_pid"
  done
  return 0
}

# Restart PipeWire, pipewire-pulse and WirePlumber. With systemd: the user
# services. Without (Void): as niruwm-session starts them, only this
# session's own processes (another session of the same account keeps its
# sound), PipeWire first, then WirePlumber and pipewire-pulse once it answers.
audio_pipewire_restart() {
  if [ "$(audio_pw_systemd)" = yes ]; then
    apr_t=
    if command -v timeout >/dev/null 2>&1; then apr_t='timeout 20'; fi
    $apr_t systemctl --user restart pipewire pipewire-pulse wireplumber
    return
  fi
  command -v pipewire >/dev/null 2>&1 || { say 'fixaudio: pipewire is not installed' >&2; return 1; }
  for apr_name in pipewire-pulse wireplumber pipewire; do
    for apr_pid in $(audio_own_pids "$apr_name"); do kill "$apr_pid" 2>/dev/null || :; done
  done
  apr_i=0
  while [ "$apr_i" -lt 20 ] && [ -n "$(audio_own_pids pipewire)" ]; do sleep 0.1; apr_i=$((apr_i + 1)); done
  if [ -n "${XDG_RUNTIME_DIR:-}" ]; then
    rm -f "$XDG_RUNTIME_DIR/pipewire-0" "$XDG_RUNTIME_DIR/pipewire-0.lock" 2>/dev/null || :
  fi
  session_spawn pipewire
  apr_i=0
  while [ "$apr_i" -lt 50 ] && ! audio_pw_answers; do sleep 0.1; apr_i=$((apr_i + 1)); done
  audio_pw_answers || { say 'fixaudio: PipeWire did not answer after the restart' >&2; return 1; }
  for apr_name in wireplumber pipewire-pulse; do
    command -v "$apr_name" >/dev/null 2>&1 || continue
    [ -z "$(audio_own_pids "$apr_name")" ] || continue
    session_spawn "$apr_name"
  done
}

# A silent WAV of $2 seconds at 48 kHz, 16-bit stereo, in file $1.
audio_silence_wav() {
  asw_bytes=$(( ${2:-3} * 192000 ))
  asw_le() { printf "$(printf '\\%03o\\%03o\\%03o\\%03o' $(( $1 & 255 )) $(( ($1 >> 8) & 255 )) $(( ($1 >> 16) & 255 )) $(( ($1 >> 24) & 255 )))"; }
  {
    printf 'RIFF'; asw_le $((asw_bytes + 36)); printf 'WAVEfmt '
    asw_le 16; printf '\001\000\002\000'; asw_le 48000; asw_le 192000; printf '\004\000\020\000'
    printf 'data'; asw_le "$asw_bytes"
    head -c "$asw_bytes" /dev/zero
  } > "$1"
}

# Play silence to the default output and look at its driver until it runs
# cycles. Prints "runs NAME QUANTUM", "stuck NAME" or "none"; 0 when it runs.
AUDIO_PROBE_NAME=nirux-fixaudio-probe
audio_graph_probe() {
  agp_wait=${NIRUX_AUDIO_FIX_WAIT:-10}
  agp_dir=$(mktemp -d "${TMPDIR:-/tmp}/nirux-fixaudio.XXXXXX") || return 1
  audio_silence_wav "$agp_dir/silence.wav" $((agp_wait + 2))
  agp_pid=
  if command -v pw-play >/dev/null 2>&1; then
    pw-play -P "{ node.name = $AUDIO_PROBE_NAME media.name = $AUDIO_PROBE_NAME }" "$agp_dir/silence.wav" >/dev/null 2>&1 &
    agp_pid=$!
  fi
  agp_last=none
  agp_i=0
  agp_rc=1
  while [ "$agp_i" -lt "$agp_wait" ]; do
    sleep 1
    agp_i=$((agp_i + 1))
    agp_state=$(audio_graph_state "$AUDIO_PROBE_NAME" 2>/dev/null | head -n 1)
    # An older pw-play without -P names its node pw-play.
    [ -n "$agp_state" ] || agp_state=$(audio_graph_state pw-play 2>/dev/null | head -n 1)
    # shellcheck disable=SC2086 # words
    set -- $agp_state
    case "${1:-}" in
      runs) agp_last="runs $2 $3"; agp_rc=0; break ;;
      stuck) agp_last="stuck $2" ;;
    esac
  done
  if [ -n "$agp_pid" ]; then kill "$agp_pid" 2>/dev/null || :; wait "$agp_pid" 2>/dev/null || :; fi
  rm -rf "$agp_dir"
  say "$agp_last"
  return "$agp_rc"
}

# `nirux audio fix`, `fixaudio`.
audio_fix() {
  case "${1:-}" in
    '') ;;
    -h|--help|help)
      say 'usage: fixaudio (or nirux audio fix)'
      say '  restarts PipeWire, pipewire-pulse and WirePlumber, puts studio mode'"'"'s'
      say '  buffer and rate back, and checks that the default output runs again'
      return 0 ;;
    *) die 'usage: nirux audio fix' ;;
  esac
  doctor_session_env
  if [ "$(audio_pw_systemd)" = yes ]; then
    say 'fixaudio: restarting PipeWire, pipewire-pulse and WirePlumber (user services)...'
  else
    say "fixaudio: restarting this session's PipeWire, WirePlumber and pipewire-pulse..."
  fi
  audio_pipewire_restart || { say 'fixaudio: FAILED: the restart did not work; log out and in to start the sound again'; return 1; }
  af_i=0
  while [ "$af_i" -lt 50 ] && ! audio_pw_answers; do sleep 0.2; af_i=$((af_i + 1)); done
  if ! audio_pw_answers; then
    say 'fixaudio: FAILED: PipeWire does not answer after the restart (wpctl status); log out and in'
    return 1
  fi
  # Studio mode: its forced buffer and rate are gone with the old PipeWire.
  af_ctl=$(gentle_niructl) || af_ctl=
  if [ -n "$af_ctl" ] && af_d=$(gentle_display); then
    af_st=$(DISPLAY=$af_d timeout 5 "$af_ctl" studio status 2>/dev/null | head -n 1) || af_st=
    if [ "$af_st" = 'studio on' ]; then
      if af_out=$(DISPLAY=$af_d timeout 10 "$af_ctl" studio reapply 2>&1); then
        printf '%s\n' "$af_out" | sed 's/^/fixaudio: studio mode: /'
      else
        say 'fixaudio: studio mode is on; its buffer comes back within a few seconds (session daemon)'
      fi
    fi
  fi
  af_probe=$(audio_graph_probe) && af_ok=1 || af_ok=0
  # shellcheck disable=SC2086 # words
  set -- $af_probe
  if [ "$af_ok" = 1 ]; then
    say "fixaudio: OK: $2 runs again ($3 frames)"
    return 0
  fi
  case "${1:-}" in
    stuck) say "fixaudio: FAILED: $2 still runs no cycles; unplug and plug in the audio interface, then run fixaudio again" ;;
    *)
      if ! command -v pw-play >/dev/null 2>&1; then
        say 'fixaudio: PipeWire answers again; pw-play is missing, so the output was not tested'
        return 0
      fi
      say 'fixaudio: FAILED: no output took the test sound; check the default output (wpctl status, nirux doctor)' ;;
  esac
  return 1
}
