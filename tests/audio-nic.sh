#!/bin/sh
# nirux audio check: the network beside the audio interface (0.15.96). A
# USB network adapter that carries the default route on the same USB
# controller as the audio interface gets a warning, the built-in port and
# the NetworkManager commands; othala after the fix (eno1 metric 50, the
# adapter 600) and studio (built-in only) read fine. --fix sets the metrics
# through a fake nmcli and --fix-undo puts the saved ones back. Offline:
# /proc/net/route and /sys are fake trees; nothing real is read or changed.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none
export NIRUX_AUDIO_PROC=$TEST/proc NIRUX_AUDIO_SYS=$TEST/sys
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { printf 'OK   %s\n' "$*"; }
PATH=$TEST/bin:$PATH
P=$NIRUX_AUDIO_PROC
S=$NIRUX_AUDIO_SYS
XHCI=devices/pci0000:00/0000:00:14.0
OTHER=devices/pci0000:00/0000:00:0d.0

fresh() {
  rm -rf "$P" "$S"
  mkdir -p "$P/net" "$S/class/net" "$S/class/sound"
  printf 'Iface\tDestination\tGateway \tFlags\tRefCnt\tUse\tMetric\tMask\t\tMTU\tWindow\tIRTT\n' > "$P/net/route"
}
route() { # IFACE METRIC [DEST MASK]
  printf '%s\t%s\t0132A8C0\t0003\t0\t0\t%s\t%s\t0\t0\t0\n' "$1" "${3:-00000000}" "$2" "${4:-00000000}" >> "$P/net/route"
}
nic() { # NAME DEVPATH CARRIER [wifi]
  mkdir -p "$S/$2" "$S/class/net/$1"
  ln -s "../../../$2" "$S/class/net/$1/device"
  printf '1\n' > "$S/class/net/$1/type"
  printf '%s\n' "$3" > "$S/class/net/$1/carrier"
  [ "${4:-}" != wifi ] || mkdir -p "$S/class/net/$1/wireless"
}
card() { # N USBDEVPATH PRODUCT [pc|c]
  mkdir -p "$S/$2/${2##*/}:1.0" "$S/class/sound/card$1"
  printf '%s\n' "$3" > "$S/$2/product"
  ln -s "../../../$2/${2##*/}:1.0" "$S/class/sound/card$1/device"
  case "${4:-pc}" in *p*) mkdir -p "$S/class/sound/pcmC$1D0p" ;; esac
  mkdir -p "$S/class/sound/pcmC$1D0c"
}
# othala's hardware: eno1 built in, a USB adapter on the xHCI with the
# Scarlett, a webcam (capture only) and the built-in sound (not USB).
othala() {
  fresh
  nic eno1 devices/pci0000:00/0000:00:1f.6 1
  nic enxfc4cea07c859 "$XHCI/usb1/1-4/1-4.3/1-4.3:1.0" 1
  card 4 "$XHCI/usb1/1-10" 'Scarlett 4i4 USB'
  card 1 "$XHCI/usb1/1-8" 'BRIO 4K Stream Edition' c
  mkdir -p "$S/devices/pci0000:00/0000:00:1f.3" "$S/class/sound/card0"
  ln -s ../../../devices/pci0000:00/0000:00:1f.3 "$S/class/sound/card0/device"
  mkdir -p "$S/class/sound/pcmC0D0p" "$S/class/sound/pcmC0D0c"
}
cat > "$TEST/bin/nmcli" <<'FAKE'
#!/bin/sh
printf 'nmcli %s\n' "$*" >> "$NMLOG"
case "$*" in
  '-t -f DEVICE,NAME connection show --active') printf 'eno1:Wired connection 1\nenxfc4cea07c859:Wired connection 2\nlo:lo\n' ;;
  '-t -g ipv4.route-metric,ipv6.route-metric connection show Wired connection 1') printf -- '-1\n-1\n' ;;
  '-t -g ipv4.route-metric,ipv6.route-metric connection show Wired connection 2') printf '100\n100\n' ;;
  '-t -g GENERAL.DEVICES connection show Wired connection 1') echo eno1 ;;
  '-t -g GENERAL.DEVICES connection show Wired connection 2') echo enxfc4cea07c859 ;;
esac
exit 0
FAKE
chmod 755 "$TEST/bin/nmcli"
export NMLOG=$TEST/nmcli.log
: > "$NMLOG"

# othala before the fix: the adapter carries the default route.
othala
route enxfc4cea07c859 100
route eno1 20100
route eno1 100 0032A8C0 00FFFFFF
out=$(audio_nic_doctor)
printf '%s\n' "$out" | grep -qF "WARNING the network's default route goes through the USB adapter enxfc4cea07c859 on the same USB controller (0000:00:14.0) as Scarlett 4i4 USB" \
  || fail "no warning: $out"
printf '%s\n' "$out" | grep -qF 'use the built-in port eno1 (it has a link)' || fail "no built-in advice: $out"
printf '%s\n' "$out" | grep -qF "nmcli connection modify 'Wired connection 1' ipv4.route-metric 50 ipv6.route-metric 50; nmcli connection modify 'Wired connection 2' ipv4.route-metric 600" \
  || fail "no NetworkManager commands: $out"
if printf '%s\n' "$out" | grep -q BRIO; then fail "a webcam counted as the audio interface: $out"; fi
if grep -q 'connection modify' "$NMLOG"; then fail "the check changed something: $(cat "$NMLOG")"; fi
ok "othala before: the warning, the built-in port and the nmcli commands"

# --fix: the old metrics saved, the new ones set, both reapplied.
: > "$NMLOG"
fixed=$(audio_nic_fix) || fail "fix failed: $fixed"
grep -qx "nmcli connection modify Wired connection 1 ipv4.route-metric 50 ipv6.route-metric 50" "$NMLOG" || fail "no metric 50: $(cat "$NMLOG")"
grep -qx "nmcli connection modify Wired connection 2 ipv4.route-metric 600 ipv6.route-metric 600" "$NMLOG" || fail "no metric 600: $(cat "$NMLOG")"
grep -qx "nmcli device reapply eno1" "$NMLOG" || fail "eno1 not reapplied"
[ "$(cat "$AUDIO_NIC_FIX")" = "$(printf -- '-1\t-1\tWired connection 1\n100\t100\tWired connection 2')" ] || fail "saved: $(cat "$AUDIO_NIC_FIX")"
printf '%s\n' "$fixed" | grep -qF 'eno1' || fail "fix said: $fixed"
ok "--fix sets 50 and 600 and keeps the old metrics"

# othala after the fix (as the coordinator left it): fine, one line.
othala
route eno1 50
route enxfc4cea07c859 600
out=$(audio_nic_doctor)
if printf '%s\n' "$out" | grep -q WARNING; then fail "othala after the fix still warns: $out"; fi
[ "$(printf '%s\n' "$out" | wc -l)" = 1 ] || fail "more than one line: $out"
printf '%s\n' "$out" | grep -qF "network through eno1 (built in, metric 50); the USB adapter enxfc4cea07c859 on the audio interface's controller is not the default route (metric 600)" \
  || fail "othala after: $out"
audio_nic_fix | grep -qF 'nothing to fix' || fail "fix on a fine computer"
ok "othala after the fix passes"

# --fix-undo: the saved metrics back, the file gone.
: > "$NMLOG"
audio_nic_fix_undo >/dev/null || fail "undo failed"
grep -qx "nmcli connection modify Wired connection 1 ipv4.route-metric -1 ipv6.route-metric -1" "$NMLOG" || fail "undo 1: $(cat "$NMLOG")"
grep -qx "nmcli connection modify Wired connection 2 ipv4.route-metric 100 ipv6.route-metric 100" "$NMLOG" || fail "undo 2: $(cat "$NMLOG")"
[ ! -e "$AUDIO_NIC_FIX" ] || fail "the saved metrics stayed"
audio_nic_fix_undo | grep -qF 'nothing to undo' || fail "second undo"
ok "--fix-undo puts the old metrics back"

# studio: built-in only.
fresh
nic eno1 devices/pci0000:00/0000:00:1f.6 1
card 3 "$XHCI/usb1/1-10/1-10.1/1-10.1.1" UMC1820
route eno1 100
out=$(audio_nic_doctor)
[ "$out" = "realtime audio: network through eno1, not on the audio interface's USB controller" ] || fail "studio: $out"
ok "studio (built in only) passes"

# An adapter on another controller: fine. No built-in link: no nmcli advice.
fresh
nic enx1 "$OTHER/usb3/3-1/3-1:1.0" 1
card 3 "$XHCI/usb1/1-10" UMC1820
route enx1 100
out=$(audio_nic_doctor)
printf '%s\n' "$out" | grep -qF 'on another USB controller (0000:00:0d.0) than the audio interface' || fail "other controller: $out"
fresh
nic enx1 "$XHCI/usb1/1-3/1-3:1.0" 1
nic eno1 devices/pci0000:00/0000:00:1f.6 0
nic wlan0 devices/pci0000:00/0000:00:14.3 1 wifi
card 3 "$XHCI/usb1/1-10" UMC1820
route enx1 100
out=$(audio_nic_doctor)
printf '%s\n' "$out" | grep -qF 'use a port on another USB controller' || fail "no link: $out"
if printf '%s\n' "$out" | grep -q nmcli; then fail "nmcli advice without a built-in link: $out"; fi
if audio_nic_fix >/dev/null; then fail "fix without a built-in port succeeded"; fi
ok "another controller passes; without a built-in link only the port advice"

# No route table, no sound cards: nothing said (a container, a server).
fresh
rm -f "$P/net/route"
[ -z "$(audio_nic_doctor)" ] || fail "said something without a route table"
fresh
nic eno1 devices/pci0000:00/0000:00:1f.6 1
route eno1 100
[ -z "$(audio_nic_doctor)" ] || fail "said something without an audio interface"
ok "quiet without a route table or an audio interface"

# The command line.
out=$(audio_command check --fix-undo) || fail "check --fix-undo: $out"
if ( audio_command check --bogus ) >/dev/null 2>&1; then fail "an unknown option was accepted"; fi
ok "check --fix-undo and an unknown option"
echo 'PASS: audio-nic'
