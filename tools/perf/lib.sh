# shellcheck shell=sh disable=SC2034
# Shared by the performance gate scripts (sourced, POSIX sh). See
# docs/manual/17-development-and-maintenance.md.
#
# The VM stands in for a ThinkPad x240: 2 vCPUs that together get
# NIRUX_PERF_CPU percent of one host core (default 120, so two busy cores
# run at 60 % of an othala core each, about a 1.9 GHz Haswell), 4 GiB of
# memory, a 1366x768 screen, an HDA sound card (as the x240's, so the audio
# start of the session is the real one) and a disk throttled to SATA SSD speed. The
# guest is Void Linux installed by niruboot as a laptop, unencrypted.

PERF_HERE=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
PERF_REPO=$(CDPATH='' cd -- "$PERF_HERE/../.." && pwd)
PERF_DIR=${NIRUX_PERF_DIR:-/var/tmp/nirux-perf}
PERF_CPU=${NIRUX_PERF_CPU:-120}
PERF_MEM=${NIRUX_PERF_MEM:-4096}
PERF_BASE=$PERF_DIR/base.qcow2
OVMF_CODE=${NIRUX_PERF_OVMF_CODE:-/usr/share/OVMF/OVMF_CODE_4M.fd}
OVMF_VARS=${NIRUX_PERF_OVMF_VARS:-/usr/share/OVMF/OVMF_VARS_4M.fd}

perf_say() { printf '[perf] %s\n' "$*"; }
perf_die() { printf '[perf] error: %s\n' "$*" >&2; exit 1; }

perf_need() {
  for t in "$@"; do
    command -v "$t" >/dev/null 2>&1 || perf_die "$t is missing"
  done
}

# The probe: one static binary that runs in the guest and compares on the host.
# Built in $PERF_DIR/probe-target, so a fresh copy of the checkout reuses it.
perf_probe() {
  bin=$PERF_DIR/probe-target/x86_64-unknown-linux-musl/release/nirux-perf
  perf_say 'building the probe' >&2
  (cd "$PERF_HERE/probe" && CARGO_TARGET_DIR=$PERF_DIR/probe-target \
     cargo build -q --release --locked --target x86_64-unknown-linux-musl) >&2 ||
      perf_die 'the probe does not build (see above; it needs the x86_64-unknown-linux-musl target)'
  printf '%s\n' "$bin"
}

# perf_boot IMAGE SHARE NET TIMEOUT: start the VM and wait until it powers
# off. Every boot starts with fresh firmware variables (the guest boots from
# the removable path, EFI/BOOT/BOOTX64.EFI): a stored boot entry names the
# disk by its PCI slot and would send the firmware to its shell when the
# slots change. The slots are fixed anyway. NET is user (internet, for installing) or none (measuring: no network
# means no update checks and no fetches that differ from run to run).
perf_boot() {
  img=$1 share=$2 net=$3 limit=$4
  vars=$share/../vars.fd
  cp "$OVMF_VARS" "$vars"
  case "$net" in
    user) nic='-netdev user,id=net0 -device virtio-net-pci,netdev=net0,addr=0x7' ;;
    *) nic='-nic none' ;;
  esac
  if [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then perf_die '/dev/kvm is not usable'; fi
  # A user scope caps the CPU time; a short period keeps the cap smooth, so
  # latencies are not stretched by 100 ms throttling steps.
  # shellcheck disable=SC2086
  systemd-run --user --scope --quiet --collect \
    -p CPUQuota="$PERF_CPU%" -p CPUQuotaPeriodSec=10ms -p MemoryMax=$((PERF_MEM + 1024))M -- \
    timeout --foreground -k 10 "$limit" \
    qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 2,sockets=1,cores=2,threads=1 -m "$PERF_MEM" \
      -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
      -drive if=pflash,format=raw,file="$vars" \
      -drive file="$img",id=disk0,if=none,format=qcow2,cache=none,aio=threads,throttling.bps-total=419430400,throttling.iops-total=40000 \
      -device virtio-blk-pci,drive=disk0,addr=0x5 \
      -fsdev local,id=perf,path="$share",security_model=none -device virtio-9p-pci,fsdev=perf,mount_tag=perf,addr=0x6 \
      $nic -device VGA,edid=on,xres=1366,yres=768,addr=0x2 \
      -audiodev none,id=snd0 -device ich9-intel-hda,addr=0x8 -device hda-duplex,audiodev=snd0 \
      -rtc base=utc -no-reboot -display none -serial file:"$share/serial.log" -monitor none
}
