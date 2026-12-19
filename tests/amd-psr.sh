#!/bin/sh
# shellcheck disable=SC2034 # variables are read by the sourced nirux functions
# NIRUX 0.15.49: on an AMD laptop whose eDP panel supports Panel Self Refresh,
# nirux update turns PSR off on the kernel command line (amdgpu.dcdebugmask
# 0x10): a GRUB drop-in on Debian, a marked block in /etc/default/grub where
# grub-mkconfig reads no drop-ins. A hand-made drop-in of the same form is
# adopted unchanged, other dcdebugmask bits are kept (OR), [display] amd_psr =
# "keep" removes it, and nothing happens without an amdgpu eDP panel with PSR.
# Offline: /sys, debugfs, the kernel log and update-grub are fakes.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state NIRUX_LIBRARY=1
export NIRUX_SYSFS_DRM=$TEST/sys/class/drm NIRUX_SYSFS_MODULE=$TEST/sys/module NIRUX_DEBUGFS_DRI=$TEST/debug/dri
export NIRUX_GRUB_MKCONFIG=$TEST/bin/grub-mkconfig NIRUX_TEST_GRUB_UPDATE=$TEST/bin/update-grub
export NIRUX_SYSTEM_SNAPSHOT=0
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin" "$TEST/work"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
WORK=$TEST/work
OS=debian
NIRUX_AUTO=0
PATH=$TEST/bin:$PATH
SYS=$NIRUX_SYSTEM_ROOT
DROPIN=$SYS/etc/default/grub.d/60-nirux-amdgpu-psr.cfg
# shellcheck disable=SC2016 # the line is literal shell for GRUB
LINE10='GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT amdgpu.dcdebugmask=0x10"'

# update-grub: count the runs and put the settings' masks into grub.cfg.
cat > "$TEST/bin/update-grub" <<EOF
#!/bin/sh
echo run >> "$TEST/update-runs"
{ echo '# fake grub.cfg'; cat "$SYS"/etc/default/grub "$SYS"/etc/default/grub.d/*.cfg 2>/dev/null | grep -o 'amdgpu.dcdebugmask=[0-9a-fx]*' || :; } > "$SYS/boot/grub/grub.cfg"
EOF
# Debian's grub-mkconfig reads the drop-ins; the other one does not.
printf '#!/bin/sh\nfor x in ${sysconfdir}/default/grub.d/*.cfg ; do :; done\n' > "$TEST/debian-mkconfig"
printf '#!/bin/sh\n. ${sysconfdir}/default/grub\n' > "$TEST/arch-mkconfig"
# The kernel log: what $TEST/klog holds.
printf '#!/bin/sh\ncat "%s/klog" 2>/dev/null\n' "$TEST" > "$TEST/bin/dmesg"
printf '#!/bin/sh\nexit 1\n' > "$TEST/bin/journalctl"
chmod 755 "$TEST/bin/update-grub" "$TEST/debian-mkconfig" "$TEST/arch-mkconfig" "$TEST/bin/dmesg" "$TEST/bin/journalctl"
runs() { if [ -f "$TEST/update-runs" ]; then wc -l < "$TEST/update-runs" | tr -d ' '; else echo 0; fi; }

# A fresh machine: GRUB with Debian's settings, a PCI GPU with DRIVER and an
# eDP panel whose debugfs says SINK (yes, no or nothing).
machine() {
  rm -rf "${SYS:?}" "${TEST:?}/sys" "$TEST/debug" "$TEST/update-runs" "$TEST/klog" "$STATE/amd-psr" "$PENDING_SYSTEM" "$XDG_CONFIG_HOME/nirux"
  mkdir -p "$SYS/boot/grub" "$SYS/etc/default" "$TEST/sys/class/drm/card0-eDP-1" "$TEST/sys/devices/0000:c4:00.0" "$TEST/sys/bus/pci/drivers/$1"
  printf 'GRUB_DEFAULT=0\nGRUB_CMDLINE_LINUX_DEFAULT="quiet splash"\nGRUB_CMDLINE_LINUX=""\n' > "$SYS/etc/default/grub"
  echo '# fake grub.cfg' > "$SYS/boot/grub/grub.cfg"
  mkdir -p "$TEST/sys/devices/0000:c4:00.0/drm/card0"
  ln -s "$TEST/sys/devices/0000:c4:00.0/drm/card0" "$TEST/sys/class/drm/card0"
  ln -s "$TEST/sys/devices/0000:c4:00.0" "$TEST/sys/devices/0000:c4:00.0/drm/card0/device"
  ln -s "$TEST/sys/bus/pci/drivers/$1" "$TEST/sys/devices/0000:c4:00.0/driver"
  if [ -n "${2:-}" ]; then
    mkdir -p "$TEST/debug/dri/0000:c4:00.0/eDP-1"
    printf 'Sink support: %s\nDriver support: yes [0x01]\n' "$2" > "$TEST/debug/dri/0000:c4:00.0/eDP-1/psr_capability"
  fi
  cp "$TEST/debian-mkconfig" "$TEST/bin/grub-mkconfig"
}

# 1. amdgpu, a PSR panel, Debian: the drop-in, update-grub once, then nothing.
machine amdgpu 'yes [0x03]'
out=$(amd_psr_apply)
[ "$(grep -v '^#' "$DROPIN")" = "$LINE10" ] || fail "drop-in line: $(cat "$DROPIN")"
[ "$(runs)" = 1 ] || fail "update-grub ran $(runs) times"
printf '%s\n' "$out" | grep -q 'off from the next boot (amdgpu.dcdebugmask=0x10)' || fail "no report: $out"
grep -qx 'sink=yes' "$STATE/amd-psr" || fail 'sink answer not kept'
before=$(sha256sum "$DROPIN")
out=$(amd_psr_apply)
[ "$(runs)" = 1 ] || fail 'second run wrote GRUB again'
[ -z "$out" ] || fail "second run said: $out"
[ "$(sha256sum "$DROPIN")" = "$before" ] || fail 'second run changed the drop-in'

# 2. niruxwork's hand-made file is adopted byte for byte; GRUB already has it.
machine amdgpu 'yes [0x03]'
mkdir -p "$SYS/etc/default/grub.d"
{
  echo '# NIRUX: AMD eDP Panel Self Refresh makes Xorg animations stutter (lock, screensaver, editors).'
  echo '# Disable PSR only (amdgpu DC_DISABLE_PSR = 0x10). Added 2026-12-19 after owner test.'
  echo "$LINE10"
} > "$DROPIN"
cp "$DROPIN" "$TEST/hand.cfg"
echo 'linux /vmlinuz quiet splash amdgpu.dcdebugmask=0x10' >> "$SYS/boot/grub/grub.cfg"
amd_psr_apply >/dev/null
cmp -s "$DROPIN" "$TEST/hand.cfg" || fail 'the hand-made drop-in was rewritten'
[ "$(runs)" = 0 ] || fail 'update-grub ran for an adopted drop-in'
# The same file before update-grub ran: GRUB is written once, the file kept.
sed -i '/dcdebugmask/d' "$SYS/boot/grub/grub.cfg"
amd_psr_apply >/dev/null
cmp -s "$DROPIN" "$TEST/hand.cfg" || fail 'the hand-made drop-in was rewritten (2)'
[ "$(runs)" = 1 ] || fail 'GRUB not written for a drop-in it lacked'

# 3. Bits set elsewhere are kept: 0x2 in GRUB's settings gives 0x12.
machine amdgpu 'yes [0x03]'
sed -i 's/^GRUB_CMDLINE_LINUX=""/GRUB_CMDLINE_LINUX="amdgpu.dcdebugmask=0x2"/' "$SYS/etc/default/grub"
amd_psr_apply >/dev/null
grep -qxF 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT amdgpu.dcdebugmask=0x12"' "$DROPIN" || fail "not OR-ed: $(cat "$DROPIN")"
# ... and a modprobe option counts too (0x2 | 0x200 | 0x10).
mkdir -p "$SYS/etc/modprobe.d"
echo 'options amdgpu dcdebugmask=512 ppfeaturemask=0xffffffff' > "$SYS/etc/modprobe.d/amd.conf"
amd_psr_apply >/dev/null
grep -q 'dcdebugmask=0x212"$' "$DROPIN" || fail "modprobe value not OR-ed: $(cat "$DROPIN")"
# 0x10 already set elsewhere: NIRUX's drop-in goes, nothing doubled.
sed -i 's/dcdebugmask=0x2"/dcdebugmask=0x18"/' "$SYS/etc/default/grub"
amd_psr_apply >/dev/null
[ ! -e "$DROPIN" ] || fail 'drop-in kept although 0x10 is set elsewhere'

# 4. [display] amd_psr = "keep" removes NIRUX's drop-in (also a hand-made one).
machine amdgpu 'yes [0x03]'
amd_psr_apply >/dev/null
mkdir -p "$XDG_CONFIG_HOME/nirux"
printf '[display]\namd_psr = "keep"\n' > "$XDG_CONFIG_HOME/nirux/display.toml"
out=$(amd_psr_apply)
[ ! -e "$DROPIN" ] || fail 'keep left the drop-in'
[ "$(runs)" = 2 ] || fail 'keep did not write GRUB again'
printf '%s\n' "$out" | grep -q 'amd_psr = "keep"' || fail "keep not reported: $out"
amd_psr_apply >/dev/null
[ "$(runs)" = 2 ] || fail 'keep wrote GRUB again for nothing'
printf '[display]\namd_psr = "sometimes"\n' > "$XDG_CONFIG_HOME/nirux/display.toml"
[ "$(amd_psr_mode 2>/dev/null)" = auto ] || fail 'an unknown value is not auto'

# 5. A drop-in with other settings at the same path is left alone.
machine amdgpu 'yes [0x03]'
mkdir -p "$SYS/etc/default/grub.d"
printf 'GRUB_TIMEOUT=2\n' > "$DROPIN"
out=$(amd_psr_apply)
[ "$(cat "$DROPIN")" = 'GRUB_TIMEOUT=2' ] || fail 'a foreign drop-in was changed'
printf '%s\n' "$out" | grep -q 'holds other settings' || fail "no note for a foreign drop-in: $out"

# 6. No drop-ins (Arch, Void): a marked block at the end of /etc/default/grub,
# idempotent, and keep gives back the file as it was.
machine amdgpu 'yes [0x03]'
cp "$TEST/arch-mkconfig" "$TEST/bin/grub-mkconfig"
cp "$SYS/etc/default/grub" "$TEST/grub.orig"
amd_psr_apply >/dev/null
[ ! -e "$DROPIN" ] || fail 'drop-in written where grub-mkconfig reads none'
grep -qxF "$LINE10" "$SYS/etc/default/grub" || fail 'no block in /etc/default/grub'
[ "$(head -n 3 "$SYS/etc/default/grub")" = "$(cat "$TEST/grub.orig")" ] || fail 'the settings above the block changed'
amd_psr_apply >/dev/null
[ "$(grep -c 'NIRUX amd_psr begin' "$SYS/etc/default/grub")" = 1 ] || fail 'block doubled'
[ "$(runs)" = 1 ] || fail 'block run wrote GRUB twice'
mkdir -p "$XDG_CONFIG_HOME/nirux"
printf '[display]\namd_psr = "keep"\n' > "$XDG_CONFIG_HOME/nirux/display.toml"
amd_psr_apply >/dev/null
cmp -s "$SYS/etc/default/grub" "$TEST/grub.orig" || fail 'keep did not restore /etc/default/grub'

# 7. The kernel log answers when debugfs does not: sink PSR ver 3 / 0.
machine amdgpu
echo '[    3.25] amdgpu 0000:c4:00.0: [drm] eDP-1: PSR support 0, DC PSR ver 0, sink PSR ver 3 DPCD caps 0x39 su_y_granularity 4' > "$TEST/klog"
[ "$(amd_psr_sink)" = yes ] || fail 'kernel log PSR ver 3 not seen'
echo '[    3.25] amdgpu 0000:c4:00.0: [drm] eDP-1: PSR support 0, DC PSR ver -1, sink PSR ver 0 DPCD caps 0x0 su_y_granularity 0' > "$TEST/klog"
[ "$(amd_psr_sink)" = no ] || fail 'kernel log PSR ver 0 not no'
# A PSR-less panel: an earlier NIRUX drop-in goes.
mkdir -p "$SYS/etc/default/grub.d"; echo "$LINE10" > "$DROPIN"
amd_psr_apply >/dev/null
[ ! -e "$DROPIN" ] || fail 'drop-in kept for a panel without PSR'
# No answer at all (and none kept): what is set stays.
: > "$TEST/klog"
rm -f "$STATE/amd-psr"
echo "$LINE10" > "$DROPIN"
out=$(amd_psr_apply)
[ -e "$DROPIN" ] || fail 'drop-in removed without an answer'
printf '%s\n' "$out" | grep -q 'could not tell' || fail "unknown not reported: $out"

# 8. Not amdgpu (i915), or no GRUB: nothing written.
machine i915 'yes [0x03]'
amd_psr_apply >/dev/null
[ ! -e "$DROPIN" ] && [ "$(runs)" = 0 ] || fail 'wrote something for i915'
[ -z "$(amd_psr_doctor)" ] || fail 'doctor spoke without an amdgpu panel'
machine amdgpu 'yes [0x03]'
rm -f "$SYS/boot/grub/grub.cfg"
out=$(amd_psr_apply)
[ ! -e "$DROPIN" ] || fail 'drop-in written without GRUB'
printf '%s\n' "$out" | grep -q 'does not start with GRUB' || fail "no-GRUB not reported: $out"
[ -z "$(amd_psr_apply)" ] || fail 'no-GRUB note repeated'

# 9. The nightly update: no answer and nothing set leaves a pending step;
# with the kept answer it writes nothing itself and leaves update-grub.
machine amdgpu
NIRUX_AUTO=1
amd_psr_apply >/dev/null
grep -qx 'check the laptop panel for Panel Self Refresh (amdgpu)' "$PENDING_SYSTEM" || fail 'no pending check'
rm -f "$PENDING_SYSTEM"
amd_psr_state_set sink yes
amd_psr_apply >/dev/null
grep -q 'update-grub' "$PENDING_SYSTEM" || fail "no pending update-grub: $(cat "$PENDING_SYSTEM" 2>/dev/null)"
[ "$(runs)" = 0 ] || fail 'the nightly update ran update-grub'
NIRUX_AUTO=0
rm -f "$PENDING_SYSTEM"

# 10. doctor: running mask, set for the next boot, needed, not needed.
machine amdgpu 'yes [0x03]'
mkdir -p "$TEST/sys/module/amdgpu/parameters"
echo 0 > "$TEST/sys/module/amdgpu/parameters/dcdebugmask"
DOCTOR_FIXES=
out=$(amd_psr_doctor) || :
printf '%s\n' "$out" | grep -q 'not checked yet' || fail "doctor before a check: $out"
amd_psr_state_set sink yes
DOCTOR_FIXES=
amd_psr_doctor >/dev/null && fail 'doctor passed with PSR on a PSR panel'
amd_psr_doctor | grep -q 'doctor --fix turns it off' || fail 'doctor gave no fix'
amd_psr_apply >/dev/null
amd_psr_doctor | grep -q 'off from the next boot' || fail 'doctor missed the pending boot'
echo 16 > "$TEST/sys/module/amdgpu/parameters/dcdebugmask"
amd_psr_doctor | grep -q 'off (dcdebugmask 0x10)' || fail 'doctor missed the running mask'
amd_psr_state_set sink no
rm -f "$DROPIN"; echo 0 > "$TEST/sys/module/amdgpu/parameters/dcdebugmask"
amd_psr_doctor | grep -q 'does not use it' || fail 'doctor for a PSR-less panel'

# 11. uninstall removes NIRUX's drop-in.
machine amdgpu 'yes [0x03]'
amd_psr_apply >/dev/null
amd_psr_remove >/dev/null
[ ! -e "$DROPIN" ] || fail 'uninstall left the drop-in'

echo 'amd-psr: ok'
