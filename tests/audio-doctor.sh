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
  'PipeWire runs 48000 Hz, 128 frames (2.7 ms) (forced; studio mode sets [studio] pipewire_quantum), programs may ask for 16 to 2048'
do
  printf '%s\n' "$out" | grep -qF "$want" || fail "tuned: no '$want' in: $out"
done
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
)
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
echo 'audio-doctor: ok'
