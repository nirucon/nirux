#!/bin/sh
# nirux audio check (and the realtime audio lines of nirux doctor): a tuned
# studio computer (preempt=full, threadirqs, rtprio 95, PipeWire real time,
# performance, USB audio awake, PipeWire forced to 128 frames) reads as such,
# an untuned one gets the advice and fails only when realtime is impossible.
# Offline: /proc, /sys and the kernel configuration are fakes; pw-metadata,
# powerprofilesctl and id are stubs. Nothing is changed.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none
export NIRUX_AUDIO_PROC=$TEST/proc NIRUX_AUDIO_SYS=$TEST/sys NIRUX_AUDIO_KCONFIG=$TEST/config
export NIRUX_AUDIO_DEV=$TEST/dev
# Never the live PipeWire graph: pw-top reads this file (missing: no graph).
export NIRUX_AUDIO_PWTOP=$TEST/pw-top.txt
export NIRUX_AUDIO_NIRUDAW_STATUS=$TEST/nirudaw-status
printf 'off\n' > "$TEST/nirudaw-status"
export NIRUX_AUDIO_STUDIO_BUFFER=$TEST/studio-buffer
printf 'off\n' > "$TEST/studio-buffer"
# 0.15.96: never the live shield either.
export NIRUX_AUDIO_SHIELD=$TEST/shield NIRUX_AUDIO_SYSTEMD=yes
printf 'shield: off\n' > "$TEST/shield"
mkdir -p "$TEST/dev"
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
PATH=$TEST/bin:$PATH
P=$NIRUX_AUDIO_PROC
S=$NIRUX_AUDIO_SYS

# A /proc stat line for a thread named NAME at realtime PRIO (0: normal).
stat_line() {
  if [ "$2" -gt 0 ]; then pol=1; else pol=0; fi
  printf '%s (%s) S 1 1 1 0 -1 4194560 0 0 0 0 0 0 0 0 %s 0 1 0 100 0 0 18446744073709551615 0 0 0 0 0 0 0 2147483647 0 0 0 0 17 3 %s %s 0 0 0\n' 1234 "$1" "$((-1 - $2))" "$2" "$pol"
}
thread() { # PID TID NAME PRIO
  mkdir -p "$P/$1/task/$2"
  printf '%s\n' "$3" > "$P/$1/task/$2/comm"
  stat_line "$3" "$4" > "$P/$1/task/$2/stat"
}
proc() { # PID NAME PRIO
  mkdir -p "$P/$1"
  printf '%s\n' "$2" > "$P/$1/comm"
  stat_line "$2" "$3" > "$P/$1/stat"
}
limits() { # FILE RTPRIO MEMLOCK
  mkdir -p "$(dirname "$1")"
  {
    printf 'Limit                     Soft Limit           Hard Limit           Units\n'
    printf 'Max locked memory         %-20s %-20s bytes\n' "$3" "$3"
    printf 'Max realtime priority     %-20s %-20s\n' "$2" "$2"
  } > "$1"
}
cstate() { # N NAME LATENCY
  d=$S/devices/system/cpu/cpu0/cpuidle/state$1
  mkdir -p "$d"
  printf '%s\n' "$2" > "$d/name"; printf '%s\n' "$3" > "$d/latency"; printf '0\n' > "$d/disable"
}
usb() { # DEVICE CONTROL PRODUCT
  mkdir -p "$S/bus/usb/devices/$1/power" "$S/bus/usb/devices/$1:1.0" "$S/bus/usb/devices/$1:1.1"
  printf '%s\n' "$2" > "$S/bus/usb/devices/$1/power/control"
  printf '%s\n' "$3" > "$S/bus/usb/devices/$1/product"
  printf '01\n' > "$S/bus/usb/devices/$1:1.0/bInterfaceClass"
  printf '03\n' > "$S/bus/usb/devices/$1:1.1/bInterfaceClass"
}
machine() {
  rm -rf "$P" "$S" "$TEST/config"
  mkdir -p "$P/sys/vm" "$S/devices/system/cpu/cpu0/cpufreq" "$S/class/power_supply/AC"
  printf 'Mains\n' > "$S/class/power_supply/AC/type"
}

# A tuned studio computer, like othala.
machine
printf 'BOOT_IMAGE=/vmlinuz root=UUID=x ro quiet preempt=full threadirqs\n' > "$P/cmdline"
printf 'CONFIG_PREEMPT_VOLUNTARY=y\nCONFIG_PREEMPT_DYNAMIC=y\n' > "$TEST/config"
proc 700 pipewire 0
thread 700 700 pipewire 0
thread 700 701 data-loop.0 83
limits "$P/700/limits" 95 unlimited
proc 90 'irq/129-xhci_hcd' 50
proc 91 'irq/40-snd_hda_intel:card0' 50
proc 92 'irq/9-acpi' 50
printf '10\n' > "$P/sys/vm/swappiness"
printf 'powersave\n' > "$S/devices/system/cpu/cpu0/cpufreq/scaling_governor"
printf 'performance\n' > "$S/devices/system/cpu/cpu0/cpufreq/energy_performance_preference"
printf '1\n' > "$S/class/power_supply/AC/online"
cstate 0 POLL 0; cstate 1 C1 2; cstate 2 C1E 10; cstate 3 C6 133
usb 3-2 on 'Scarlett 4i4 4th Gen'
cat > "$TEST/bin/pw-metadata" <<'EOF'
#!/bin/sh
echo 'Found "settings" metadata 32'
echo "update: id:0 key:'clock.rate' value:'48000' type:''"
echo "update: id:0 key:'clock.allowed-rates' value:'[ 44100 48000 ]' type:''"
echo "update: id:0 key:'clock.quantum' value:'256' type:''"
echo "update: id:0 key:'clock.min-quantum' value:'16' type:''"
echo "update: id:0 key:'clock.max-quantum' value:'2048' type:''"
echo "update: id:0 key:'clock.force-quantum' value:'128' type:''"
EOF
printf '#!/bin/sh\necho performance\n' > "$TEST/bin/powerprofilesctl"
chmod 755 "$TEST/bin/pw-metadata" "$TEST/bin/powerprofilesctl"
id() { if [ "${1:-}" = -nG ]; then echo 'niru audio users'; else command id "$@"; fi; }
export NIRUX_AUDIO_RTKIT=yes
out=$(audio_rt_doctor) || fail "a tuned computer failed: $out"
for want in \
  'kernel preemption full' \
  'interrupt threads on (threadirqs)' \
  'realtime priority up to 95 (groups: audio)' \
  'locked memory unlimited' \
  'rtkit running' \
  "PipeWire's audio thread runs real time at 83" \
  'irq/129-xhci_hcd runs at 50, under the audio threads (83)' \
  'irq/40-snd_hda_intel:card0 runs at 50' \
  'swappiness 10' \
  'energy preference performance, power profile performance' \
  'CPU idle states wake within 133 us' \
  'USB audio Scarlett 4i4 4th Gen: never suspended' \
  'PipeWire runs 48000 Hz, 128 frames (2.7 ms), programs may ask for 16 to 2048' \
  'buffer: forced to 128 frames by something other than studio mode'
do
  printf '%s\n' "$out" | grep -qF "$want" || fail "tuned: no '$want' in: $out"
done
# 0.15.94: studio mode holds the buffer; NIRUDAW chose the record size.
printf 'buffer 128\nforced: 128 frames (2.7 ms at 48 kHz)\nbuffer: record size, chosen by NIRUDAW (held for recording)\nrecord 128 / play 256 frames ([studio] pipewire_quantum, pipewire_quantum_play)\n' > "$TEST/studio-buffer"
out=$(NIRUX_AUDIO_STUDIO_BUFFER=$TEST/studio-buffer audio_rt_doctor) || fail "studio buffer: $out"
printf '%s\n' "$out" | grep -qF 'buffer: studio mode forces it (record size, chosen by NIRUDAW (held for recording)); record 128 / play 256 frames' \
  || fail "studio buffer: no model line in: $out"
printf 'off\n' > "$TEST/studio-buffer"
printf '%s\n' "$out" | grep -q 'acpi' && fail "tuned: an unrelated interrupt thread listed: $out"
printf '%s\n' "$out" | grep -qE 'add preempt|add threadirqs|on battery|reaper-suite --tune' && fail "tuned: advice for a tuned computer: $out"

# An untuned laptop on battery: voluntary kernel, no threadirqs, no limits,
# deep C-states, a USB interface that may sleep. rtkit still makes it work.
machine
printf 'BOOT_IMAGE=/vmlinuz root=UUID=x ro quiet\n' > "$P/cmdline"
printf 'CONFIG_PREEMPT_VOLUNTARY=y\nCONFIG_PREEMPT_DYNAMIC=y\n' > "$TEST/config"
proc 700 pipewire 0
thread 700 700 pipewire 0
thread 700 701 data-loop.0 20
limits "$P/700/limits" 0 8388608
printf '60\n' > "$P/sys/vm/swappiness"
printf 'powersave\n' > "$S/devices/system/cpu/cpu0/cpufreq/scaling_governor"
printf 'balance_power\n' > "$S/devices/system/cpu/cpu0/cpufreq/energy_performance_preference"
printf '0\n' > "$S/class/power_supply/AC/online"
cstate 0 POLL 0; cstate 1 C1 1; cstate 2 C10 1048
usb 1-4 auto 'UMC204HD 192k'
printf '#!/bin/sh\necho power-saver\n' > "$TEST/bin/powerprofilesctl"
id() { if [ "${1:-}" = -nG ]; then echo 'niru users'; else command id "$@"; fi; }
out=$(audio_rt_doctor) || fail "rtkit alone is enough to run: $out"
for want in \
  'kernel preemption voluntary: a busy kernel' \
  'interrupt threads off: add threadirqs' \
  'no realtime limit for your session (groups: none), rtkit grants it per thread' \
  'locked memory only 8 MB' \
  "PipeWire's audio thread runs real time at 20" \
  'swappiness 60: ' \
  'power profile power-saver: the CPU slows down' \
  'on battery: plug in the charger' \
  'the deepest CPU idle state (C10) takes 1048 us to wake from, a part of' \
  'GROUP="audio", MODE="0660"' \
  'USB audio UMC204HD 192k: may be suspended when idle'
do
  printf '%s\n' "$out" | grep -qF "$want" || fail "untuned: no '$want' in: $out"
done
# When the audio group may write the PM QoS file, NIRUDAW holds the CPUs.
: > "$TEST/dev/cpu_dma_latency"
out=$(audio_rt_doctor) || :
printf '%s\n' "$out" | grep -qF 'NIRUDAW keeps the CPUs within 50 us of waking' || fail "writable PM QoS: $out"
rm -f "$TEST/dev/cpu_dma_latency"
# No rule yet: nirux update installs it.
out=$(audio_rt_doctor) || :
printf '%s\n' "$out" | grep -qF 'nirux update installs the udev rule' || fail "untuned: no rule hint: $out"
# The udev rule nirux install and update put on every host.
(
  export NIRUX_TEST_AS_ROOT=1 NIRUX_TEST_AUDIO_GROUP=1
  WORK=$TEST/work; mkdir -p "$WORK"
  install_audio_qos_rule
  rule=$NIRUX_SYSTEM_ROOT$AUDIO_QOS_RULE
  [ "$AUDIO_QOS_RULE" = /etc/udev/rules.d/70-nirux-audio-latency.rules ] || fail 'rule path'
  grep -qx 'KERNEL=="cpu_dma_latency", GROUP="audio", MODE="0660"' "$rule" || fail "rule content: $(cat "$rule")"
  grep -qx "# NIRUX owner: $NIRUX_PREFIX" "$rule" || fail 'rule is owned'
  # 0.15.96: the CPU rule for studio mode's cpu_performance.
  cpurule=$NIRUX_SYSTEM_ROOT$AUDIO_CPU_RULE
  [ "$AUDIO_CPU_RULE" = /etc/udev/rules.d/70-nirux-cpu-performance.rules ] || fail 'cpu rule path'
  grep -qF 'SUBSYSTEM=="cpu", ACTION=="add|change|online", RUN+="/bin/sh -c '"'"'for f in /sys%p/cpufreq/energy_performance_preference /sys%p/cpufreq/scaling_governor; do [ -e $$f ] && chgrp audio $$f && chmod 0664 $$f; done; :'"'"'"' "$cpurule" \
    || fail "cpu rule content: $(cat "$cpurule")"
  grep -qx "# NIRUX owner: $NIRUX_PREFIX" "$cpurule" || fail 'cpu rule is owned'
  # Installed, but this user is not in the audio group.
  out=$(audio_rt_doctor) || :
  printf '%s\n' "$out" | grep -qF 'you are not in the audio group (sudo usermod -aG audio' || fail "rule, no group: $out"
  # In the group, the device not yet writable: the rule waits for udev.
  id() { if [ "${1:-}" = -nG ]; then echo 'niru audio users'; else command id "$@"; fi; }
  out=$(audio_rt_doctor) || :
  printf '%s\n' "$out" | grep -qF 'is there but not applied yet' || fail "rule, group, not applied: $out"
  # Installing again changes nothing; uninstall removes it.
  install_audio_qos_rule
  [ -f "$rule" ] || fail 'rule stays'
  remove_system "$rule"
  [ ! -e "$rule" ] || fail 'uninstall removes the rule'
  remove_system "$cpurule"
  [ ! -e "$cpurule" ] || fail 'uninstall removes the cpu rule'
)
# 0.15.92: which node drives the graph. othala on 0.15.91: the Scarlett's
# capture side drove (pro-audio gives capture 2500 against playback 1500).
pwtop_scarlett() { # DRIVER FOLLOWER
  cat > "$NIRUX_AUDIO_PWTOP" <<PWTOP
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
S   30      0      0    ---     ---   ---   ---     0                  Dummy-Driver
S   57      0      0    ---     ---   ---   ---     0                  $1
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
I   30      0      0   0.0us   0.0us  ???   ???     0                  Dummy-Driver
R   58    128  48000  12.1us  40.3us  0.01  0.02   95    S32LE 6 48000 $1
R   57      0      0   1.3us   2.6us  0.00  0.00    0    S32LE 4 48000  + $2
R   90      0      0  20.0us 900.0us  0.01  0.34   30    F32LE 2 48000  + nirudaw
S   70      0      0    ---     ---   ---   ---     0                  alsa_output.usb-RODE_Microphones_RODE_NT-USB-00.analog-stereo
PWTOP
}
card() { # N ID PLAYBACK_US CAPTURE_US
  mkdir -p "$P/asound/card$1"
  printf '1235:8212\n' > "$P/asound/card$1/usbid"
  {
    if [ -n "$3" ]; then printf 'Playback:\n  Status: Running\n  Interface 1\n    Endpoint: 0x01 (1 OUT) (ASYNC)\n    Data packet interval: %s us\n' "$3"; fi
    if [ -n "$4" ]; then printf 'Capture:\n  Status: Running\n  Interface 2\n    Endpoint: 0x81 (1 IN) (ASYNC)\n    Data packet interval: %s us\n' "$4"; fi
  } > "$P/asound/card$1/stream0"
  printf '%s %s\n' "$1" "$2" >> "$TEST/card-ids"
}
studio_if_card_id() { awk -v n="$1" '$1 == n { print $2 }' "$TEST/card-ids" 2>/dev/null; }
: > "$TEST/card-ids"
sc=usb-Focusrite_Scarlett_4i4_USB_D88VHDR252929B-00
card 4 "$sc" 125 125
card 1 usb-BRIO_4K_Stream_Edition_00000000-04 '' 1000
[ "$(studio_if_usb_streams)" = "4|$sc|125|125" ] || fail "USB streams: $(studio_if_usb_streams)"
[ "$(audio_pw_drivers)" = '' ] || fail "no graph should give no driver: $(audio_pw_drivers)"
pwtop_scarlett "alsa_input.$sc.pro-input-0" "alsa_output.$sc.pro-output-0"
[ "$(audio_pw_drivers)" = "alsa_input.$sc.pro-input-0 128 95 48000" ] || fail "drivers: $(audio_pw_drivers)"
out=$(audio_driver_doctor)
printf '%s\n' "$out" | grep -qF "alsa_input.$sc.pro-input-0 drives the audio clock (128 frames): the capture side drives; the playback side is steadier" || fail "capture driver: $out"
printf '%s\n' "$out" | grep -qF '95 errors (xruns)' || fail "driver errors: $out"
! printf '%s\n' "$out" | grep -q nirudaw || fail "a follower was taken for a driver: $out"
# A capture endpoint with coarse packets: a warning with the numbers.
: > "$TEST/card-ids"; rm -rf "$P/asound"
card 4 "$sc" 125 1000
out=$(audio_driver_doctor)
printf '%s\n' "$out" | grep -qF 'WARNING its capture endpoint sends a packet every 1000 us (playback 125 us)' || fail "coarse capture: $out"
# The playback side drives (NIRUX's rule): no warning.
pwtop_scarlett "alsa_output.$sc.pro-output-0" "alsa_input.$sc.pro-input-0"
out=$(audio_driver_doctor)
printf '%s\n' "$out" | grep -qF "alsa_output.$sc.pro-output-0 drives the audio clock (128 frames): the playback side, packets every 125 us" || fail "playback driver: $out"
! printf '%s\n' "$out" | grep -q WARNING || fail "playback driver warned: $out"
# In the whole check too.
audio_rt_doctor | grep -qF 'drives the audio clock' || fail 'audio check has no driver line'
# Nothing plays: say when to look.
cat > "$NIRUX_AUDIO_PWTOP" <<'PWTOP'
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
S   30      0      0    ---     ---   ---   ---     0                  Dummy-Driver
PWTOP
audio_driver_doctor | grep -qF 'no audio device runs now' || fail "idle graph: $(audio_driver_doctor)"
rm -f "$NIRUX_AUDIO_PWTOP"
[ -z "$(audio_driver_doctor)" ] || fail 'no pw-top should say nothing'
echo 'PASS: the clock driver is named, a capture driver is warned about'

# No rtkit either: realtime is impossible, the check fails.
export NIRUX_AUDIO_RTKIT=no
thread 700 701 data-loop.0 0
if out=$(audio_rt_doctor); then fail "no realtime at all passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'NO realtime priority' || fail "no realtime: $out"
printf '%s\n' "$out" | grep -qF "PipeWire's audio thread is NOT real time" || fail "no realtime: $out"
# The kernel configuration's default counts when the command line says nothing.
printf 'CONFIG_PREEMPT=y\nCONFIG_PREEMPT_DYNAMIC=y\n' > "$TEST/config"
[ "$(audio_preempt_model)" = full ] || fail 'CONFIG_PREEMPT=y is full'
printf 'CONFIG_PREEMPT_RT=y\n' > "$TEST/config"
[ "$(audio_preempt_model)" = rt ] || fail 'PREEMPT_RT'
printf 'BOOT_IMAGE=/vmlinuz preempt=voluntary\n' > "$P/cmdline"
printf 'CONFIG_PREEMPT=y\n' > "$TEST/config"
[ "$(audio_preempt_model)" = voluntary ] || fail 'preempt= on the command line wins'

# 0.15.96: the real-time shield. Studio mode on: what it holds.
printf 'shield: on; 12 desktop programs at nice 10, kept off CPU 0,6 (audio core)\nshield: app.slice CPU weight 20 (was 100)\n' > "$TEST/shield"
out=$(audio_shield_doctor 'realtime audio:')
printf '%s\n' "$out" | grep -qF 'realtime audio: shield: on; 12 desktop programs at nice 10, kept off CPU 0,6' || fail "shield on: $out"
printf '%s\n' "$out" | grep -qF 'app.slice CPU weight 20' || fail "shield on, slices: $out"
# Off: what it will do, with systemd and without (Void), and a session
# that could not give a raised nice back.
printf 'shield: off\n' > "$TEST/shield"
limits "$P/self/limits" 95 unlimited
printf 'Max nice priority         0                    0\n' >> "$P/self/limits"
out=$(audio_shield_doctor 'realtime audio:')
printf '%s\n' "$out" | grep -qF "systemd's app and background slices CPU weight 20" || fail "shield with systemd: $out"
printf '%s\n' "$out" | grep -qF 'cannot undo a raised nice value (nice limit 0)' || fail "shield nice limit: $out"
out=$(NIRUX_AUDIO_SYSTEMD=no audio_shield_doctor 'realtime audio:')
printf '%s\n' "$out" | grep -qF 'without systemd there are no cgroup slices' || fail "shield on Void: $out"
mkdir -p "$HOME/.config/niruwm"
printf '[studio]\nshield = false\n' > "$HOME/.config/niruwm/config.toml"
out=$(XDG_CONFIG_HOME=$HOME/.config audio_shield_doctor 'realtime audio:')
printf '%s\n' "$out" | grep -qF 'shield: off ([studio] shield = false)' || fail "shield off by the setting: $out"
rm -f "$HOME/.config/niruwm/config.toml" "$P/self/limits"

# 0.15.96: a player left the graph at 44.1 kHz (clock.allowed-rates).
cat > "$NIRUX_AUDIO_PWTOP" <<'PWTOP'
S   ID  QUANT   RATE    WAIT    BUSY   W/Q   B/Q  ERR FORMAT           NAME
R   58    128  44100  12.1us  40.3us  0.01  0.02    0    S32LE 6 44100 alsa_output.usb-Focusrite.pro-output-0
PWTOP
out=$(ard_rate=48000 audio_driver_doctor)
printf '%s\n' "$out" | grep -qF 'WARNING runs at 44100 Hz, not PipeWire'"'"'s 48000 Hz: a player with a 44100 Hz file switched it' || fail "rate mismatch: $out"
# The running NIRUDAW says its project is at another rate.
printf '{"t":"status","status":{"beat":0.0,"rate":44100,"rate_off":44100}}\n' > "$TEST/nirudaw-status"
out=$(NIRUX_AUDIO_NIRUDAW_STATUS=$TEST/nirudaw-status audio_nirudaw_rate)
printf '%s\n' "$out" | grep -qF 'NIRUDAW: WARNING the sound card runs at 44100 Hz, not the open project'"'"'s rate' || fail "nirudaw rate: $out"
printf '{"t":"status","status":{"beat":0.0,"rate":48000}}\n' > "$TEST/nirudaw-status"
out=$(NIRUX_AUDIO_NIRUDAW_STATUS=$TEST/nirudaw-status audio_nirudaw_rate)
printf '%s\n' "$out" | grep -qF "NIRUDAW: the sound card runs at the open project's rate" || fail "nirudaw same rate: $out"
# At the graph's own rate: no warning.
sed -i 's/44100/48000/g' "$NIRUX_AUDIO_PWTOP"
out=$(ard_rate=48000 audio_driver_doctor)
printf '%s\n' "$out" | grep -q 'WARNING runs at' && fail "a warning at the right rate: $out"
echo 'audio-doctor: ok'
