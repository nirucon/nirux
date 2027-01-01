# `nirux audio check` and the realtime audio part of `nirux doctor`: whether
# this computer can record at a small buffer (128 frames, 2.7 ms at 48 kHz)
# without dropouts. Read-only: it reads /proc, /sys and the kernel command
# line, and asks PipeWire and the power profile daemon; it changes nothing.
# The persistent tuning comes from reaper-suite (src/34-studio-tune.sh), the
# session from NIRUWM's studio mode; the advice names them.
# NIRUX_AUDIO_PROC, NIRUX_AUDIO_SYS and NIRUX_AUDIO_KCONFIG replace /proc,
# /sys and the kernel configuration in tests.
audio_proc() { say "${NIRUX_AUDIO_PROC:-/proc}"; }

# NIRUDAW keeps the CPUs within 50 us of waking while sound runs (PM QoS,
# NIRUDAW 1.15.0) by writing /dev/cpu_dma_latency, which is root's alone by
# default. This rule, installed on every host by install and update, lets the
# audio group write it. Without the group the rule is left out.
AUDIO_QOS_RULE=/etc/udev/rules.d/70-nirux-audio-latency.rules
# 0.15.96: studio mode (NIRUWM 0.60, [studio] cpu_performance) sets every
# CPU's energy preference (or governor) to performance while it is on and
# puts it back afterwards. The files are root's; this rule lets the audio
# group write them, so studio mode needs no sudo at run time.
AUDIO_CPU_RULE=/etc/udev/rules.d/70-nirux-cpu-performance.rules
AUDIO_CPU_RULE_LINE='SUBSYSTEM=="cpu", ACTION=="add|change|online", RUN+="/bin/sh -c '"'"'for f in /sys%p/cpufreq/energy_performance_preference /sys%p/cpufreq/scaling_governor; do [ -e $$f ] && chgrp audio $$f && chmod 0664 $$f; done; :'"'"'"'
install_audio_qos_rule() {
  if [ -z "${NIRUX_TEST_AUDIO_GROUP:-}" ] && ! getent group audio >/dev/null 2>&1; then
    remove_system "$ROOT$AUDIO_QOS_RULE"
    remove_system "$ROOT$AUDIO_CPU_RULE"
    return 0
  fi
  {
    say "# NIRUX owner: $PREFIX"
    say '# Studio mode runs the CPU at full speed while a DAW records ([studio]'
    say '# cpu_performance): the audio group may write the energy preference and'
    say '# the governor.'
    say "$AUDIO_CPU_RULE_LINE"
  } > "$WORK/cpu-performance.rules"
  as_root mkdir -p "$ROOT/etc/udev/rules.d"
  write_system "$ROOT$AUDIO_CPU_RULE" "$WORK/cpu-performance.rules"
  as_root chmod 0644 "$ROOT$AUDIO_CPU_RULE" || :
  {
    say "# NIRUX owner: $PREFIX"
    say '# NIRUDAW keeps the CPUs awake while it plays, records or monitors (PM QoS):'
    say '# the audio group may write the CPU wake latency request.'
    say 'KERNEL=="cpu_dma_latency", GROUP="audio", MODE="0660"'
  } > "$WORK/audio-latency.rules"
  as_root mkdir -p "$ROOT/etc/udev/rules.d"
  write_system "$ROOT$AUDIO_QOS_RULE" "$WORK/audio-latency.rules"
  as_root chmod 0644 "$ROOT$AUDIO_QOS_RULE" || :
  [ -z "$ROOT" ] || return 0
  as_root udevadm control --reload-rules >/dev/null 2>&1 || :
  as_root udevadm trigger --action=change --sysname-match=cpu_dma_latency >/dev/null 2>&1 || :
  as_root udevadm trigger --action=change --subsystem-match=cpu >/dev/null 2>&1 || :
}
# Whether this user is in group $1.
audio_in_group() {
  aig=$(id -nG 2>/dev/null || :)
  case " $aig " in *" $1 "*) return 0 ;; esac
  return 1
}
audio_sys() { say "${NIRUX_AUDIO_SYS:-/sys}"; }

# The kernel's preemption model: rt, full, voluntary, none or unknown. The
# command line (preempt=) wins over the built-in default; debugfs shows the
# running one in parentheses when it can be read (root).
audio_preempt_model() {
  apm_cmd=$(cat "$(audio_proc)/cmdline" 2>/dev/null || :)
  apm_cfg=${NIRUX_AUDIO_KCONFIG:-/boot/config-$(uname -r 2>/dev/null)}
  if [ -r "$apm_cfg" ] && grep -q '^CONFIG_PREEMPT_RT=y' "$apm_cfg"; then say rt; return 0; fi
  case " $apm_cmd " in
    *' preempt=full '*) say full; return 0 ;;
    *' preempt=voluntary '*) say voluntary; return 0 ;;
    *' preempt=none '*) say none; return 0 ;;
  esac
  apm_dbg=$(cat "$(audio_sys)/kernel/debug/sched/preempt" 2>/dev/null || :)
  case "$apm_dbg" in
    *'(full)'*) say full; return 0 ;;
    *'(voluntary)'*) say voluntary; return 0 ;;
    *'(none)'*) say none; return 0 ;;
  esac
  if [ -r "$apm_cfg" ]; then
    if grep -q '^CONFIG_PREEMPT=y' "$apm_cfg"; then say full
    elif grep -q '^CONFIG_PREEMPT_VOLUNTARY=y' "$apm_cfg"; then say voluntary
    elif grep -q '^CONFIG_PREEMPT_NONE=y' "$apm_cfg"; then say none
    else say unknown
    fi
    return 0
  fi
  say unknown
}

# A value from a /proc/PID/limits file: "soft hard" for NAME ("Max realtime
# priority", "Max locked memory").
audio_limit() {
  awk -v name="$2" 'index($0, name) == 1 { sub(name, ""); print $1, $2; exit }' "$1" 2>/dev/null
}

# This user's PipeWire (its limits and threads are what the DAW gets).
audio_pipewire_pid() {
  for ap_dir in "$(audio_proc)"/[0-9]*; do
    [ "$(cat "$ap_dir/comm" 2>/dev/null)" = pipewire ] || continue
    [ "$(stat -c %u "$ap_dir" 2>/dev/null)" = "$(id -u)" ] || [ -n "${NIRUX_AUDIO_PROC:-}" ] || continue
    say "${ap_dir##*/}"
    return 0
  done
  return 1
}

# The SCHED_FIFO/RR priority in a /proc stat file (0: the normal class).
audio_rt_prio() {
  sed 's/.*) //' "$1" 2>/dev/null | awk '{ if ($39 == 1 || $39 == 2) print $38; else print 0 }'
}

# The highest priority of the threads of PID named like PATTERN (a shell
# glob), empty when none runs.
audio_thread_prio() {
  atp_best=
  for atp_task in "$(audio_proc)/$1"/task/*; do
    # shellcheck disable=SC2254 # $2 is a glob on purpose
    case "$(cat "$atp_task/comm" 2>/dev/null)" in
      $2) atp_p=$(audio_rt_prio "$atp_task/stat")
          if [ -z "$atp_best" ] || [ "${atp_p:-0}" -gt "$atp_best" ]; then atp_best=${atp_p:-0}; fi ;;
    esac
  done
  say "$atp_best"
}

# Interrupt threads (threadirqs) of the USB controllers and sound cards:
# "PRIO NAME" lines.
audio_irq_threads() {
  for ait_dir in "$(audio_proc)"/[0-9]*; do
    ait_name=$(cat "$ait_dir/comm" 2>/dev/null) || continue
    case "$ait_name" in
      irq/*xhci*|irq/*ehci*|irq/*snd*|irq/*hda*) say "$(audio_rt_prio "$ait_dir/stat") $ait_name" ;;
    esac
  done
}

# USB devices with an audio interface: "control product" lines, where
# control is power/control ("on": never suspended, "auto": may suspend).
audio_usb_devices() {
  for aud_if in "$(audio_sys)"/bus/usb/devices/*:*; do
    [ "$(cat "$aud_if/bInterfaceClass" 2>/dev/null)" = 01 ] || continue
    aud_dev=${aud_if%:*}
    say "$(cat "$aud_dev/power/control" 2>/dev/null || say '?') $(cat "$aud_dev/product" 2>/dev/null || say "${aud_dev##*/}")"
  done | sort -u
}

# The longest exit latency (us) of the CPU idle states that are enabled.
audio_cstate_latency() {
  acl_max=0
  acl_name=
  for acl_s in "$(audio_sys)"/devices/system/cpu/cpu0/cpuidle/state*; do
    [ -r "$acl_s/latency" ] || continue
    [ "$(cat "$acl_s/disable" 2>/dev/null || echo 0)" = 0 ] || continue
    acl_l=$(cat "$acl_s/latency")
    if [ "$acl_l" -gt "$acl_max" ]; then acl_max=$acl_l; acl_name=$(cat "$acl_s/name" 2>/dev/null); fi
  done
  say "$acl_max $acl_name"
}

# On battery: a mains supply that is not online, with a battery.
audio_on_battery() {
  aob_mains=
  for aob_p in "$(audio_sys)"/class/power_supply/*; do
    [ "$(cat "$aob_p/type" 2>/dev/null)" = Mains ] || continue
    aob_mains=$(cat "$aob_p/online" 2>/dev/null)
    [ "$aob_mains" = 1 ] && return 1
  done
  [ -n "$aob_mains" ]
}

# PipeWire's clock settings: "rate quantum force-quantum min max".
audio_pw_clock() {
  command -v pw-metadata >/dev/null 2>&1 || return 1
  # pw-metadata waits when the settings object is missing: at most 3 s.
  apc_t=
  if command -v timeout >/dev/null 2>&1; then apc_t='timeout 3'; fi
  $apc_t pw-metadata -n settings 0 2>/dev/null | awk '
    { for (i = 1; i <= NF; i++) if ($i ~ /^key:/) { k = $i; v = $(i + 1) } }
    { gsub(/key:|\047/, "", k); gsub(/value:|\047/, "", v) }
    k == "clock.rate" { r = v } k == "clock.quantum" { q = v } k == "clock.force-quantum" { f = v }
    k == "clock.min-quantum" { lo = v } k == "clock.max-quantum" { hi = v }
    END { if (r != "") print r, q, f + 0, lo, hi; else exit 1 }'
}

# The drivers of PipeWire's graph now, from the last refresh of `pw-top -b`:
# "NAME QUANTUM ERRORS RATE" lines (followers, "+ NAME", left out; a driver that
# runs no quantum is idle). NIRUX_AUDIO_PWTOP (a file) replaces pw-top in
# tests.
audio_pw_drivers() {
  if [ -n "${NIRUX_AUDIO_PWTOP:-}" ]; then
    apd_out=$(cat "$NIRUX_AUDIO_PWTOP" 2>/dev/null) || return 1
  else
    command -v pw-top >/dev/null 2>&1 || return 1
    apd_t=
    if command -v timeout >/dev/null 2>&1; then apd_t='timeout 5'; fi
    apd_out=$($apd_t pw-top -b -n 2 2>/dev/null) || [ -n "${apd_out:-}" ] || return 1
  fi
  printf '%s\n' "$apd_out" | awk '
    $1 == "S" && $2 == "ID" { n = 0; next }
    NF >= 4 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ {
      if ($(NF - 1) == "+") next
      if ($3 + 0 == 0) next
      err = ($9 ~ /^[0-9]+$/) ? $9 : 0
      rate = ($4 ~ /^[0-9]+$/) ? $4 : 0
      row[++n] = $NF " " $3 " " err " " rate
    }
    END { for (i = 1; i <= n; i++) print row[i] }'
}

# Which node drives the graph, and a warning when it is the capture side of
# a USB interface: the playback side clocks it more evenly at small buffers
# (0.15.92, src/37-studio-interfaces.sh), and a capture endpoint with
# coarse packets (1 ms) wakes the graph up to a packet late.
audio_driver_doctor() {
  ard_p='realtime audio:'
  ad_drivers=$(audio_pw_drivers) || return 0
  if [ -z "$ad_drivers" ]; then
    say "$ard_p no audio device runs now; check the driver while the DAW plays (nirux audio check)"
    return 0
  fi
  ad_streams=$(studio_if_usb_streams)
  ad_want=${ard_rate:-48000}
  printf '%s\n' "$ad_drivers" | while read -r ad_name ad_q ad_err ad_rate; do
    ad_line="$ard_p $ad_name drives the audio clock ($ad_q frames)"
    ad_kind=
    case "$ad_name" in
      alsa_input.usb-*) ad_kind=capture ;;
      alsa_output.usb-*) ad_kind=playback ;;
    esac
    # The card's packet intervals, by the node's name.
    ad_play=; ad_cap=
    if [ -n "$ad_kind" ]; then
      ad_rest=${ad_name#alsa_*put.}
      ad_hit=$(printf '%s\n' "$ad_streams" | while IFS='|' read -r _ ai_id ai_play ai_cap; do
        [ -n "$ai_id" ] || continue
        case "$ad_rest" in "$ai_id".*|"$ai_id") say "$ai_play $ai_cap"; break ;; esac
      done)
      # shellcheck disable=SC2086 # two numbers
      [ -z "$ad_hit" ] || set -- $ad_hit
      [ -z "$ad_hit" ] || { ad_play=$1; ad_cap=$2; }
    fi
    case "$ad_kind" in
      capture)
        if [ -n "$ad_play" ] && [ "$ad_cap" -gt "$ad_play" ]; then
          say "$ad_line: WARNING its capture endpoint sends a packet every $ad_cap us (playback $ad_play us), so the graph wakes up to $ad_cap us late at small buffers; let the playback side drive (nirux audio studio-interfaces on, then restart WirePlumber while no sound plays)"
        elif [ -n "$ad_play" ] && [ "$ad_cap" -lt "$ad_play" ]; then
          say "$ad_line: its capture endpoint has the finer packets ($ad_cap us, playback $ad_play us), so capture drives"
        else
          say "$ad_line: the capture side drives; the playback side is steadier at small buffers (nirux audio studio-interfaces on, then restart WirePlumber while no sound plays)"
        fi ;;
      playback)
        say "$ad_line: the playback side${ad_play:+, packets every $ad_play us}" ;;
      *) say "$ad_line" ;;
    esac
    case "$ad_err" in ''|0) ;; *) say "$ard_p $ad_name: $ad_err errors (xruns) since it started" ;; esac
    # 0.15.96: a player switched the graph to its file's rate.
    case "${ad_rate:-0}" in
      0|"$ad_want") ;;
      *) say "$ard_p $ad_name: WARNING runs at $ad_rate Hz, not PipeWire's $ad_want Hz: a player with a $ad_rate Hz file switched it (clock.allowed-rates). A DAW project at $ad_want Hz plays out of time at this rate: stop the player, or let studio mode force the project's rate (NIRUDAW asks by itself; REAPER: niructl studio buffer record --rate $ad_want)" ;;
    esac
  done
  audio_nirudaw_rate
}

# 0.15.96: the open NIRUDAW project against the sound card's rate, from
# the running engine (`nirudaw ctl status`: rate_off is the device's rate
# when it differs). NIRUX_AUDIO_NIRUDAW_STATUS (a file with that output,
# or "off") replaces it in tests.
audio_nirudaw_rate() {
  if [ -n "${NIRUX_AUDIO_NIRUDAW_STATUS:-}" ]; then
    anr_out=$(cat "$NIRUX_AUDIO_NIRUDAW_STATUS" 2>/dev/null) || anr_out=
    [ "$anr_out" != off ] || anr_out=
  elif command -v nirudaw >/dev/null 2>&1; then
    anr_t=
    if command -v timeout >/dev/null 2>&1; then anr_t='timeout 3'; fi
    anr_out=$($anr_t nirudaw ctl status 2>/dev/null) || anr_out=
  else
    anr_out=
  fi
  [ -n "$anr_out" ] || return 0
  anr_off=$(printf '%s\n' "$anr_out" | sed -n 's/.*"rate_off":\([0-9]*\).*/\1/p' | head -n 1)
  if [ -n "$anr_off" ] && [ "$anr_off" != 0 ]; then
    say "realtime audio: NIRUDAW: WARNING the sound card runs at $anr_off Hz, not the open project's rate: its audio does not play (it would drift against the MIDI) until FIX RATE (TOOLS) or the player that holds the rate stops"
  else
    say "realtime audio: NIRUDAW: the sound card runs at the open project's rate"
  fi
}

# The report. Returns 1 when the computer cannot run audio in real time at
# all (no realtime priority and no rtkit); everything else is advice.
audio_rt_doctor() {
  ard_rc=0
  ard_p='realtime audio:'
  # Kernel.
  ard_model=$(audio_preempt_model)
  ard_cmd=$(cat "$(audio_proc)/cmdline" 2>/dev/null || :)
  ard_threaded=no
  case " $ard_cmd " in *' threadirqs '*) ard_threaded=yes ;; esac
  [ "$ard_model" != rt ] || ard_threaded=yes
  case "$ard_model" in
    rt|full) say "$ard_p kernel preemption $ard_model" ;;
    *) say "$ard_p kernel preemption $ard_model: a busy kernel can hold the audio thread up at small buffers; add preempt=full (reaper-suite --tune --yes --kernel, then restart)" ;;
  esac
  if [ "$ard_threaded" = yes ]; then say "$ard_p interrupt threads on (threadirqs)"
  else say "$ard_p interrupt threads off: add threadirqs (reaper-suite --tune --yes --kernel, then restart)"
  fi
  # Limits, as the session's PipeWire got them (else this shell's).
  ard_pw=$(audio_pipewire_pid || :)
  ard_lim=$(audio_proc)/self/limits
  [ -z "$ard_pw" ] || ard_lim=$(audio_proc)/$ard_pw/limits
  ard_rtprio=$(audio_limit "$ard_lim" 'Max realtime priority' | awk '{print $1}')
  ard_mem=$(audio_limit "$ard_lim" 'Max locked memory' | awk '{print $1}')
  ard_rtkit=no
  if pgrep -x rtkit-daemon >/dev/null 2>&1; then ard_rtkit=yes; fi
  [ -z "${NIRUX_AUDIO_RTKIT:-}" ] || ard_rtkit=$NIRUX_AUDIO_RTKIT
  ard_group=$(id -nG 2>/dev/null | tr ' ' '\n' | grep -xE 'audio|realtime|pipewire' | tr '\n' ' ' | sed 's/ $//')
  [ -n "$ard_group" ] || ard_group=none
  case "${ard_rtprio:-0}" in
    unlimited) ard_rtnum=99 ;;
    *[!0-9]*|'') ard_rtnum=0 ;;
    *) ard_rtnum=$ard_rtprio ;;
  esac
  if [ "$ard_rtnum" -ge 70 ]; then
    say "$ard_p realtime priority up to $ard_rtprio (groups: $ard_group)"
  elif [ "$ard_rtnum" -gt 0 ]; then
    say "$ard_p realtime priority only up to $ard_rtprio: the audio threads get less than PipeWire asks for (reaper-suite --tune: rtprio 95 for the audio group, then log out and in)"
  elif [ "$ard_rtkit" = yes ]; then
    say "$ard_p no realtime limit for your session (groups: $ard_group), rtkit grants it per thread: NIRUDAW's worker threads stay off; reaper-suite --tune adds rtprio 95 for the audio group (log out and in after)"
  else
    say "$ard_p NO realtime priority: no limit and no rtkit, so any program can delay the sound; run reaper-suite --tune"
    ard_rc=1
  fi
  case "${ard_mem:-}" in
    unlimited) say "$ard_p locked memory unlimited" ;;
    ''|*[!0-9]*) ;;
    *) if [ "$ard_mem" -lt 268435456 ]; then
         say "$ard_p locked memory only $((ard_mem / 1048576)) MB: plugins cannot keep their memory resident (reaper-suite --tune: unlimited for the audio group)"
       else
         say "$ard_p locked memory $((ard_mem / 1048576)) MB"
       fi ;;
  esac
  if [ "$ard_rtkit" = yes ]; then say "$ard_p rtkit running"; else say "$ard_p rtkit not running"; fi
  # PipeWire's own threads and the interrupt threads under them.
  ard_dl=
  [ -z "$ard_pw" ] || ard_dl=$(audio_thread_prio "$ard_pw" 'data-loop*')
  if [ -n "$ard_dl" ]; then
    if [ "$ard_dl" -gt 0 ]; then say "$ard_p PipeWire's audio thread runs real time at $ard_dl"
    else say "$ard_p PipeWire's audio thread is NOT real time: check the limits above, then log out and in"
    fi
  fi
  if [ "$ard_threaded" = yes ]; then
    audio_irq_threads | sort -u | while read -r ard_ip ard_in; do
      if [ -n "$ard_dl" ] && [ "$ard_dl" -gt 0 ] && [ "$ard_ip" -lt "$ard_dl" ]; then
        say "$ard_p $ard_in runs at $ard_ip, under the audio threads ($ard_dl): fine for most interfaces; if a USB interface still drops out at small buffers, raise its controller's thread (an rtirq rule, e.g. 90)"
      else
        say "$ard_p $ard_in runs at $ard_ip"
      fi
    done
  fi
  # Memory and power.
  ard_swap=$(cat "$(audio_proc)/sys/vm/swappiness" 2>/dev/null || :)
  if [ -n "$ard_swap" ]; then
    if [ "$ard_swap" -le 10 ]; then say "$ard_p swappiness $ard_swap"
    else say "$ard_p swappiness $ard_swap: memory of a paused plugin can go to swap and come back late; 10 is better (reaper-suite --tune)"
    fi
  fi
  ard_cpu=$(audio_sys)/devices/system/cpu/cpu0/cpufreq
  ard_gov=$(cat "$ard_cpu/scaling_governor" 2>/dev/null || :)
  ard_epp=$(cat "$ard_cpu/energy_performance_preference" 2>/dev/null || :)
  ard_prof=
  if command -v powerprofilesctl >/dev/null 2>&1; then ard_prof=$(powerprofilesctl get 2>/dev/null || :); fi
  ard_power="governor ${ard_gov:-?}${ard_epp:+, energy preference $ard_epp}${ard_prof:+, power profile $ard_prof}"
  case "$ard_prof:$ard_epp:$ard_gov" in
    performance:*|*:performance:*|::performance) say "$ard_p $ard_power" ;;
    *) say "$ard_p $ard_power: the CPU slows down between blocks; studio mode selects performance while a DAW is open (on the charger)" ;;
  esac
  # 0.15.96: whether studio mode can set it itself ([studio] cpu_performance).
  ard_cpf=$ard_cpu/energy_performance_preference
  [ -e "$ard_cpf" ] || ard_cpf=$ard_cpu/scaling_governor
  if [ -e "$ard_cpf" ] && [ "$ard_gov" != performance ]; then
    if [ -w "$ard_cpf" ]; then
      say "$ard_p studio mode may set the CPU to performance itself ([studio] cpu_performance)"
    elif [ ! -f "$ROOT$AUDIO_CPU_RULE" ]; then
      say "$ard_p studio mode cannot set the CPU to performance itself: nirux update installs the udev rule for it ($AUDIO_CPU_RULE)"
    elif ! audio_in_group audio; then
      say "$ard_p studio mode cannot set the CPU to performance itself: you are not in the audio group (sudo usermod -aG audio $(id -un 2>/dev/null || say "\$USER"), then log out and in)"
    else
      say "$ard_p studio mode cannot set the CPU to performance itself yet: the udev rule ($AUDIO_CPU_RULE) is there but not applied (sudo udevadm trigger --action=change --subsystem-match=cpu, or restart)"
    fi
  fi
  if audio_on_battery; then
    say "$ard_p on battery: plug in the charger to record (studio mode keeps the battery profile otherwise)"
  fi
  # shellcheck disable=SC2046 # two words: latency and name
  set -- $(audio_cstate_latency)
  ard_qos=${NIRUX_AUDIO_DEV:-/dev}/cpu_dma_latency
  if [ "${1:-0}" -gt 200 ] && [ -w "$ard_qos" ]; then
    say "$ard_p the deepest CPU idle state ($2) takes $1 us to wake from; NIRUDAW keeps the CPUs within 50 us of waking while it plays, records or monitors"
  elif [ "${1:-0}" -gt 200 ]; then
    ard_cw="the deepest CPU idle state ($2) takes $1 us to wake from, a part of a 2.7 ms block at 128 frames; NIRUDAW keeps the CPUs awake while it plays when the audio group may write $ard_qos"
    if [ ! -f "$ROOT$AUDIO_QOS_RULE" ]; then
      say "$ard_p $ard_cw: nirux update installs the udev rule for it ($AUDIO_QOS_RULE: KERNEL==\"cpu_dma_latency\", GROUP=\"audio\", MODE=\"0660\")"
    elif ! audio_in_group audio; then
      say "$ard_p $ard_cw: you are not in the audio group (sudo usermod -aG audio $(id -un 2>/dev/null || say "\$USER"), then log out and in)"
    else
      say "$ard_p $ard_cw: the udev rule ($AUDIO_QOS_RULE) is there but not applied yet (sudo udevadm trigger --action=change --sysname-match=cpu_dma_latency, or restart)"
    fi
  elif [ "${1:-0}" -gt 0 ]; then
    say "$ard_p CPU idle states wake within $1 us"
  fi
  # USB audio interfaces.
  audio_usb_devices | while read -r ard_ctl ard_prod; do
    case "$ard_ctl" in
      on) say "$ard_p USB audio $ard_prod: never suspended" ;;
      auto) say "$ard_p USB audio $ard_prod: may be suspended when idle (USB autosuspend); reaper-suite --tune keeps USB audio awake" ;;
      *) say "$ard_p USB audio $ard_prod: power control $ard_ctl" ;;
    esac
  done
  # PipeWire's clock.
  if ard_clock=$(audio_pw_clock); then
    # shellcheck disable=SC2086 # five numbers
    set -- $ard_clock
    ard_rate=$1
    ard_q=$2
    [ "${3:-0}" = 0 ] || ard_q=$3
    ard_ms=$(awk -v q="$ard_q" -v r="$1" 'BEGIN { if (r > 0) printf "%.1f", q * 1000 / r }')
    say "$ard_p PipeWire runs $1 Hz, $ard_q frames ($ard_ms ms), programs may ask for ${4:-?} to ${5:-?}"
    audio_buffer_model "$ard_p" "${3:-0}"
  fi
  audio_shield_doctor "$ard_p"
  audio_driver_doctor
  audio_graph_doctor "$ard_p" || ard_rc=1
  audio_nic_doctor
  return "$ard_rc"
}

# 0.15.96: studio mode's real-time shield (NIRUWM 0.60, [studio] shield).
# $1 the line prefix. While studio mode is on it names what the shield
# holds (`niructl studio shield status`); otherwise what it will do here.
# NIRUX_AUDIO_SHIELD (a file with that output, or "off") replaces niructl
# in tests; NIRUX_AUDIO_SYSTEMD ("yes"/"no") replaces the systemd check.
audio_shield_doctor() {
  asd_p=$1
  if [ -n "${NIRUX_AUDIO_SHIELD:-}" ]; then
    asd_out=$(cat "$NIRUX_AUDIO_SHIELD" 2>/dev/null)
  elif command -v niructl >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
    asd_out=$(niructl studio shield status 2>/dev/null) || asd_out=
  else
    asd_out=
  fi
  asd_cfg=${XDG_CONFIG_HOME:-$HOME/.config}/niruwm/config.toml
  asd_systemd=${NIRUX_AUDIO_SYSTEMD:-}
  if [ -z "$asd_systemd" ]; then
    if [ -d /run/systemd/system ]; then asd_systemd=yes; else asd_systemd=no; fi
  fi
  case "$asd_out" in
    'shield: on'*)
      printf '%s
' "$asd_out" | while IFS= read -r asd_l; do say "$asd_p $asd_l"; done
      return 0 ;;
  esac
  if [ -r "$asd_cfg" ] && awk '/^\[/ { s = ($0 ~ /^\[studio\]/) } s && /^[[:space:]]*shield[[:space:]]*=[[:space:]]*false/ { f = 1 } END { exit !f }' "$asd_cfg"; then
    say "$asd_p shield: off ([studio] shield = false); desktop programs compete with the audio programs while studio mode is on"
    return 0
  fi
  if [ "$asd_systemd" = yes ]; then
    say "$asd_p shield: while studio mode is on, desktop programs get nice 10 and leave the audio core, systemd's app and background slices CPU weight 20; PipeWire, NIRUDAW, REAPER and every real-time program keep their own ([studio] shield)"
  else
    say "$asd_p shield: while studio mode is on, desktop programs get nice 10 and leave the audio core; without systemd there are no cgroup slices to lower ([studio] shield)"
  fi
  # This session's limits (the session daemon that sweeps has the same).
  asd_nice=$(audio_limit "$(audio_proc)/self/limits" 'Max nice priority' | awk '{ print $1 }')
  case "$asd_nice" in
    ''|unlimited) ;;
    *) if [ "$asd_nice" -lt 20 ] 2>/dev/null; then
         say "$asd_p shield: your session cannot undo a raised nice value (nice limit $asd_nice), so the shield only keeps desktop programs off the audio core; reaper-suite --tune sets nice -19 for the audio group (log out and in after)"
       fi ;;
  esac
}

# 0.15.94: who decides the buffer. $1 the line prefix, $2 PipeWire's
# clock.force-quantum (0: not forced). Studio mode forces its record size
# ([studio] pipewire_quantum) and lets NIRUDAW ask for its PLAY and RECORD
# buffer (niructl studio buffer); a force nobody owns is named.
# NIRUX_AUDIO_STUDIO_BUFFER (a file with `niructl studio buffer` output, or
# "off") replaces niructl in tests.
audio_buffer_model() {
  abm_p=$1
  abm_f=${2:-0}
  if [ -n "${NIRUX_AUDIO_STUDIO_BUFFER:-}" ]; then
    abm_out=$(cat "$NIRUX_AUDIO_STUDIO_BUFFER" 2>/dev/null)
    [ "$abm_out" = off ] && abm_out=
  elif command -v niructl >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
    abm_out=$(niructl studio buffer 2>/dev/null) || abm_out=
  else
    abm_out=
  fi
  if [ -n "$abm_out" ]; then
    abm_who=$(printf '%s\n' "$abm_out" | sed -n 's/^buffer: //p' | head -n 1)
    abm_sizes=$(printf '%s\n' "$abm_out" | sed -n 's/^\(record [0-9]* \/ play [0-9]* frames\).*/\1/p' | head -n 1)
    say "$abm_p buffer: studio mode forces it${abm_who:+ ($abm_who)}; ${abm_sizes:-record / play sizes from [studio]}. NIRUDAW asks for its PLAY and RECORD buffer itself; with REAPER: niructl studio buffer play or record (key action studio_buffer)"
  elif [ "$abm_f" != 0 ]; then
    say "$abm_p buffer: forced to $abm_f frames by something other than studio mode; NIRUDAW's and REAPER's own choice cannot apply (pw-metadata -n settings 0 clock.force-quantum 0 clears it)"
  else
    say "$abm_p buffer: not forced; each program asks for its own (NIRUDAW: PLAY and RECORD buffer in Settings > Audio) and PipeWire runs the smallest"
  fi
}

# Run in doctor where audio matters: a DAW (NIRUDAW, REAPER or ML Studio) is here.
audio_rt_doctor_if_daw() {
  studio_tune_daw_present || command -v nirudaw >/dev/null 2>&1 || [ -x "$BIN/nirudaw" ] ||
    command -v ml-studio >/dev/null 2>&1 || return 0
  audio_rt_doctor
}
