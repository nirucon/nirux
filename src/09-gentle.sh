# ── Gentle big copies: low priority, paused while studio mode is on ──────
# NIRUX's own big copies (nirux samples sync, nirux backup) must never cost
# a recording: a sample sync of a few GB made the USB interface on othala
# miss its deadline at 128 frames. Between gentle_begin and gentle_end the
# command and everything it starts run at nice 19 and in the idle I/O class,
# and a watcher stops them (SIGSTOP) while studio mode is on (NIRUDAW and
# other DAWs turn it on) and lets them go on (SIGCONT) once it is off.
#   NIRUX_GENTLE=0         no lower priority and no pause (also --anyway)
#   NIRUX_GENTLE_POLL=2    seconds between two looks at studio mode
#   NIRUX_GENTLE_NICE=0    keep the priority (the pause still applies)
GENTLE_WATCH=
GENTLE_ON=0
# niructl of this NIRUX, else the one on PATH.
gentle_niructl() {
  if [ -x "$BIN/niructl" ]; then say "$BIN/niructl"
  else command -v niructl 2>/dev/null
  fi
}
# The X display of this user's NIRU session: DISPLAY, else the one a running
# niruwm has (a timer or an SSH shell has none).
gentle_display() {
  [ -z "${DISPLAY:-}" ] || { say "$DISPLAY"; return 0; }
  for gd_pid in $(pgrep -u "$(id -u)" -x niruwm 2>/dev/null); do
    gd_d=$(tr '\0' '\n' < "/proc/$gd_pid/environ" 2>/dev/null | sed -n 's/^DISPLAY=//p' | head -n 1)
    [ -z "$gd_d" ] || { say "$gd_d"; return 0; }
  done
  return 1
}
# 0 when a recording session runs: studio mode is on in the NIRU session,
# or, when studio mode cannot be asked (no session, an older NIRUWM), a DAW
# process (NIRUDAW, REAPER, ML Studio, Ardour, Bitwig) of this user runs.
gentle_studio_busy() {
  gsb_ctl=$(gentle_niructl) || gsb_ctl=
  if [ -n "$gsb_ctl" ] && gsb_d=$(gentle_display); then
    gsb_first=$(DISPLAY=$gsb_d timeout 5 "$gsb_ctl" studio status 2>/dev/null | head -n 1) || :
    case "$gsb_first" in
      'studio on') return 0 ;;
      'studio off') return 1 ;;
    esac
  fi
  pgrep -u "$(id -u)" -x 'nirudaw|reaper|ml-studio|ardour[0-9]*|bitwig-studio' >/dev/null 2>&1
}
# Every process below PID, one per line (deepest last).
gentle_tree() {
  for gt_c in $(pgrep -P "$1" 2>/dev/null); do
    say "$gt_c"
    gentle_tree "$gt_c"
  done
}
# The watcher: runs in the background next to the copy (OWNER is the main
# nirux process). Its own processes are never stopped.
gentle_watch() {
  gw_owner=$1; gw_self=$(sh -c 'echo "$PPID"'); gw_stopped=; gw_said=0
  gw_poll=${NIRUX_GENTLE_POLL:-2}
  while kill -0 "$gw_owner" 2>/dev/null; do
    if gentle_studio_busy; then
      # Each look stops what the copy started since the last one too.
      gw_mine=$(gentle_tree "$gw_self" | tr '\n' ' ')
      gw_new=
      for gw_p in $(gentle_tree "$gw_owner"); do
        case " $gw_self $gw_mine $gw_stopped " in *" $gw_p "*) continue ;; esac
        kill -STOP "$gw_p" 2>/dev/null && gw_new="$gw_new $gw_p"
      done
      if [ -n "$gw_new" ]; then
        gw_stopped="$gw_stopped$gw_new"
        if [ "$gw_said" = 0 ]; then
          say "${GENTLE_WHAT:-The copy} is paused while studio mode is on; it goes on by itself when studio mode is off (--anyway runs it now)." >&2
          gw_said=1
        fi
        [ -z "${NIRUX_GENTLE_LOG:-}" ] || say "paused$gw_new" >> "$NIRUX_GENTLE_LOG"
      fi
    elif [ -n "$gw_stopped" ]; then
      # shellcheck disable=SC2086 # a list of pids
      kill -CONT $gw_stopped 2>/dev/null || :
      [ -z "${NIRUX_GENTLE_LOG:-}" ] || say "resumed$gw_stopped" >> "$NIRUX_GENTLE_LOG"
      gw_stopped=
    fi
    sleep "$gw_poll"
  done
  # shellcheck disable=SC2086
  [ -z "$gw_stopped" ] || kill -CONT $gw_stopped 2>/dev/null || :
}
# Lower this process's priority (children inherit it) and start the watcher.
# WHAT names the copy in the pause message.
gentle_begin() {
  GENTLE_WHAT=${1:-The copy}
  [ "${NIRUX_GENTLE:-1}" != 0 ] || return 0
  [ "$GENTLE_ON" = 0 ] || return 0
  GENTLE_ON=1
  if [ "${NIRUX_GENTLE_NICE:-1}" != 0 ]; then
    command -v renice >/dev/null 2>&1 && renice -n 19 -p "$$" >/dev/null 2>&1 || :
    command -v ionice >/dev/null 2>&1 && ionice -c 3 -p "$$" >/dev/null 2>&1 || :
  fi
  command -v pgrep >/dev/null 2>&1 || return 0
  gentle_watch "$$" </dev/null >/dev/null &
  GENTLE_WATCH=$!
}
# Stop the watcher; anything it stopped goes on.
gentle_end() {
  [ -n "$GENTLE_WATCH" ] || { GENTLE_ON=0; return 0; }
  gentle_tree "$GENTLE_WATCH" | while IFS= read -r ge_p; do kill "$ge_p" 2>/dev/null || :; done
  kill "$GENTLE_WATCH" 2>/dev/null || :
  for ge_p in $(gentle_tree "$$"); do kill -CONT "$ge_p" 2>/dev/null || :; done
  GENTLE_WATCH=; GENTLE_ON=0
}
