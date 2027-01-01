# 0.15.96: the network and the audio interface on one USB controller. A
# USB network adapter that carries the default route shares its xHCI
# controller's bandwidth and interrupt with a USB audio interface on the
# same controller; at 128 frames its traffic (a sync, an update, a backup)
# gives xruns. `nirux audio check` says so and names the way out: the
# built-in port, or a port on another controller. With NetworkManager the
# fix is a route metric (the built-in connection 50, the adapter 600), which
# `nirux audio check --fix` sets and `--fix-undo` puts back (the old values
# are saved in $STATE/audio-nic-fix). Read-only otherwise: /proc/net/route
# and /sys (NIRUX_AUDIO_PROC and NIRUX_AUDIO_SYS in tests), nmcli only to
# name the connections.

AUDIO_NIC_FIX=$STATE/audio-nic-fix

# Default routes: "IFACE METRIC" lines, the lowest metric (the one used)
# first.
audio_nic_default_routes() {
  [ -r "$(audio_proc)/net/route" ] || return 0
  awk 'NR > 1 && $2 == "00000000" && $8 == "00000000" { print $1, $7 }' "$(audio_proc)/net/route" 2>/dev/null \
    | sort -k2,2n -u
}

# The sysfs device path behind a class entry ($1: .../class/net/eno1).
audio_nic_devpath() {
  readlink -f "$1/device" 2>/dev/null
}

# The PCI device of the USB host controller in a device path (the part
# before usbN), empty when the path is not on USB.
audio_usb_controller() {
  printf '%s\n' "$1" | awk -F/ '{ for (i = 2; i <= NF; i++) if ($i ~ /^usb[0-9]+$/) { print $(i - 1); exit } }'
}

# USB audio interfaces (sound cards with playback and capture: not a
# webcam's microphone, not a MIDI keyboard): "CONTROLLER PRODUCT" lines.
audio_nic_audio_cards() {
  for anc_c in "$(audio_sys)"/class/sound/card*; do
    [ -e "$anc_c" ] || continue
    anc_n=${anc_c##*card}
    case "$anc_n" in ''|*[!0-9]*) continue ;; esac
    set -- "$(audio_sys)"/class/sound/pcmC"${anc_n}"D*p
    [ -e "$1" ] || continue
    set -- "$(audio_sys)"/class/sound/pcmC"${anc_n}"D*c
    [ -e "$1" ] || continue
    anc_dev=$(audio_nic_devpath "$anc_c")
    anc_ctl=$(audio_usb_controller "$anc_dev")
    [ -n "$anc_ctl" ] || continue
    # The card's device is a USB interface (1-10:1.0); its product is on
    # the USB device above it.
    anc_prod=$(cat "${anc_dev%/*}/product" 2>/dev/null || say "card $anc_n")
    say "$anc_ctl $anc_prod"
  done
}

# Wired built-in ports with a link: interface names.
audio_nic_builtin_up() {
  for anb_i in "$(audio_sys)"/class/net/*; do
    [ -e "$anb_i/device" ] || continue
    [ "$(cat "$anb_i/type" 2>/dev/null)" = 1 ] || continue
    [ ! -d "$anb_i/wireless" ] || continue
    anb_dev=$(audio_nic_devpath "$anb_i")
    [ -z "$(audio_usb_controller "$anb_dev")" ] || continue
    [ "$(cat "$anb_i/carrier" 2>/dev/null)" = 1 ] || continue
    say "${anb_i##*/}"
  done
}

# NetworkManager's active connection on a device (empty: none, or no
# nmcli). Names may hold ':' (escaped by nmcli -t).
audio_nic_connection() {
  command -v nmcli >/dev/null 2>&1 || return 0
  nmcli -t -f DEVICE,NAME connection show --active 2>/dev/null | while IFS= read -r anx_l; do
    case "$anx_l" in "$1:"*) say "${anx_l#"$1":}" | sed 's/\\:/:/g'; break ;; esac
  done
}

# The verdict: "warn ADAPTER CONTROLLER BUILTIN PRODUCTS" when the default
# route leaves through a USB adapter on an audio interface's controller
# (BUILTIN is - without a built-in port that has a link), "ok ..." lines
# for the report otherwise, nothing when there is nothing to say.
audio_nic_verdict() {
  anv_routes=$(audio_nic_default_routes)
  [ -n "$anv_routes" ] || return 0
  anv_cards=$(audio_nic_audio_cards)
  # shellcheck disable=SC2086 # two words
  # shellcheck disable=SC2046 # the first route's words
  set -- $(printf '%s\n' "$anv_routes" | head -n 1)
  anv_if=$1
  anv_metric=$2
  anv_ctl=$(audio_usb_controller "$(audio_nic_devpath "$(audio_sys)/class/net/$anv_if")")
  anv_builtin=$(audio_nic_builtin_up | grep -vx "$anv_if" | head -n 1)
  if [ -n "$anv_ctl" ]; then
    anv_same=$(printf '%s\n' "$anv_cards" | awk -v c="$anv_ctl" '$1 == c { sub(/^[^ ]+ /, ""); print }' | sort -u | paste -sd, - | sed 's/,/, /g')
    if [ -n "$anv_same" ]; then
      say "warn $anv_if $anv_ctl ${anv_builtin:--} $anv_same"
    elif [ -n "$anv_cards" ]; then
      say "ok-usb $anv_if $anv_ctl"
    fi
    return 0
  fi
  # The default route is built in; an adapter on the audio controller that
  # has a route of its own only carries what is sent to it.
  anv_other=$(printf '%s\n' "$anv_routes" | sed 1d | while read -r anv_o anv_om; do
    anv_oc=$(audio_usb_controller "$(audio_nic_devpath "$(audio_sys)/class/net/$anv_o")")
    [ -n "$anv_oc" ] || continue
    printf '%s\n' "$anv_cards" | awk -v c="$anv_oc" '$1 == c { f = 1 } END { exit !f }' || continue
    say "ok-builtin $anv_if $anv_metric $anv_o $anv_om"
  done)
  if [ -n "$anv_other" ]; then say "$anv_other"
  elif [ -n "$anv_cards" ]; then say "ok $anv_if"
  fi
}

# The report lines for `nirux audio check`.
audio_nic_doctor() {
  and_p='realtime audio:'
  audio_nic_verdict | while read -r and_kind and_a and_b and_c and_rest; do
    case "$and_kind" in
      warn)
        and_con=$(audio_nic_connection "$and_a")
        and_way='use a port on another USB controller'
        [ "$and_c" = - ] || and_way="use the built-in port $and_c (it has a link), or a port on another USB controller"
        say "$and_p WARNING the network's default route goes through the USB adapter $and_a on the same USB controller ($and_b) as $and_rest: its traffic shares the audio interface's bus and can give xruns at small buffers; $and_way"
        if [ "$and_c" != - ]; then
          and_bcon=$(audio_nic_connection "$and_c")
          if [ -n "$and_con" ] && [ -n "$and_bcon" ]; then
            say "$and_p with NetworkManager, the built-in port first: nmcli connection modify '$and_bcon' ipv4.route-metric 50 ipv6.route-metric 50; nmcli connection modify '$and_con' ipv4.route-metric 600 ipv6.route-metric 600; nmcli device reapply $and_c; nmcli device reapply $and_a (or: nirux audio check --fix, undone by --fix-undo)"
          else
            say "$and_p give $and_c a lower route metric than $and_a (NetworkManager: nmcli connection modify CONNECTION ipv4.route-metric 50, then nmcli device reapply $and_c)"
          fi
        fi ;;
      ok-usb) say "$and_p network through the USB adapter $and_a, on another USB controller ($and_b) than the audio interface" ;;
      ok-builtin) say "$and_p network through $and_a (built in, metric $and_b); the USB adapter $and_c on the audio interface's controller is not the default route (metric ${and_rest:-?})" ;;
      ok) say "$and_p network through $and_a, not on the audio interface's USB controller" ;;
    esac
  done
}

# `nirux audio check --fix`: the built-in connection gets metric 50 and the
# adapter's 600, only when the default route goes through a USB adapter on
# the audio interface's controller, a built-in port has a link and
# NetworkManager runs both. The old metrics are saved first, once.
audio_nic_fix() {
  anf_v=$(audio_nic_verdict | awk '$1 == "warn"' | head -n 1)
  if [ -z "$anf_v" ]; then
    say 'network: nothing to fix (the default route is not a USB adapter on the audio interface'"'"'s controller)'
    return 0
  fi
  # shellcheck disable=SC2086 # words
  set -- $anf_v
  anf_usb=$2
  anf_bi=$4
  [ "$anf_bi" != - ] || { say "network: no built-in port with a link: plug $anf_usb into a port on another USB controller"; return 1; }
  command -v nmcli >/dev/null 2>&1 || { say 'network: NetworkManager (nmcli) is not here: set the route metrics by hand'; return 1; }
  anf_uc=$(audio_nic_connection "$anf_usb")
  anf_bc=$(audio_nic_connection "$anf_bi")
  if [ -z "$anf_uc" ] || [ -z "$anf_bc" ]; then
    say "network: NetworkManager does not run both $anf_bi and $anf_usb: set the route metrics by hand"
    return 1
  fi
  mkdir -p "$STATE" || die "could not create $STATE"
  if [ ! -s "$AUDIO_NIC_FIX" ]; then
    for anf_c in "$anf_bc" "$anf_uc"; do
      anf_old=$(nmcli -t -g ipv4.route-metric,ipv6.route-metric connection show "$anf_c" 2>/dev/null | tr '\n' ' ')
      # shellcheck disable=SC2086 # two numbers
      set -- $anf_old
      printf '%s\t%s\t%s\n' "${1:--1}" "${2:--1}" "$anf_c"
    done > "$AUDIO_NIC_FIX.tmp" && mv -f "$AUDIO_NIC_FIX.tmp" "$AUDIO_NIC_FIX" || die 'could not save the old route metrics'
  fi
  nmcli connection modify "$anf_bc" ipv4.route-metric 50 ipv6.route-metric 50 \
    && nmcli connection modify "$anf_uc" ipv4.route-metric 600 ipv6.route-metric 600 \
    || { say "network: nmcli could not change the connections (ask an administrator, or run the commands above with sudo)"; return 1; }
  nmcli device reapply "$anf_bi" >/dev/null 2>&1 || :
  nmcli device reapply "$anf_usb" >/dev/null 2>&1 || :
  say "network: $anf_bi ('$anf_bc') is the default route now (metric 50), $anf_usb ('$anf_uc') 600; nirux audio check --fix-undo puts the old metrics back"
}

# `nirux audio check --fix-undo`: the saved metrics back.
audio_nic_fix_undo() {
  [ -s "$AUDIO_NIC_FIX" ] || { say 'network: nothing to undo'; return 0; }
  command -v nmcli >/dev/null 2>&1 || { say 'network: NetworkManager (nmcli) is not here'; return 1; }
  anu_rc=0
  while IFS="$(printf '\t')" read -r anu_4 anu_6 anu_c; do
    [ -n "$anu_c" ] || continue
    if nmcli connection modify "$anu_c" ipv4.route-metric "$anu_4" ipv6.route-metric "$anu_6"; then
      anu_d=$(nmcli -t -g GENERAL.DEVICES connection show "$anu_c" 2>/dev/null | head -n 1)
      [ -z "$anu_d" ] || nmcli device reapply "$anu_d" >/dev/null 2>&1 || :
      say "network: '$anu_c' back to metric $anu_4 (IPv6 $anu_6)"
    else
      anu_rc=1
    fi
  done < "$AUDIO_NIC_FIX"
  [ "$anu_rc" != 0 ] || rm -f "$AUDIO_NIC_FIX"
  return "$anu_rc"
}
