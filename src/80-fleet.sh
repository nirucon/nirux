# nirux fleet: see and update the NIRUX machines on this Tailscale network.
# The command is nirux-core's (core/src/fleet.rs): host discovery from
# Tailscale or [fleet] in ~/.config/nirux/fleet.toml, the probes of all hosts
# in parallel, the table and --json, update, setup, set, pending and top.
# What stays here is shared with nirux sync, backup and the update checks.
# Settings waiting for a host that was offline: "HOST<TAB>KEY<TAB>VALUE<TAB>EPOCH".
FLEET_PENDING=$STATE/fleet-pending
FLEET_WORK=
fleet_cleanup() { [ -z "$FLEET_WORK" ] || rm -rf "$FLEET_WORK"; sudo_secret_forget; }
fleet_work() {
  [ -z "$FLEET_WORK" ] || return 0
  FLEET_WORK=$(mktemp -d "${TMPDIR:-/tmp}/nirux-fleet.XXXXXX") || die 'could not create a temporary directory'
  trap fleet_cleanup EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
}
# A host name goes to ssh as an argument, so it must look like one (and can
# never start with "-", which ssh would read as an option).
fleet_valid_host() {
  case "$1" in ''|-*|*[!A-Za-z0-9._@-]*) return 1 ;; *) return 0 ;; esac
}
# The strings of array KEY ($3) in table [$2] of TOML file $1, one per line.
# Arrays may span lines; an absent file or key prints nothing (the default).
toml_list() {
  [ -f "$1" ] || return 0
  awk -v table="$2" -v want="$3" '
    function trim(s) { sub(/^[[:space:]]+/, "", s); sub(/[[:space:]]+$/, "", s); return s }
    function emit(v) {
      while (match(v, /"[^"]*"|\047[^\047]*\047/)) {
        print substr(v, RSTART + 1, RLENGTH - 2); v = substr(v, RSTART + RLENGTH)
      }
    }
    { line = $0; sub(/#.*/, "", line) }
    collecting { buf = buf " " line; if (index(line, "]")) { emit(buf); collecting = 0 }; next }
    line ~ /^[[:space:]]*\[/ { s = line; gsub(/[][[:space:]]/, "", s); sec = s; next }
    sec != table { next }
    {
      eq = index(line, "="); if (eq == 0) next
      key = trim(substr(line, 1, eq - 1)); gsub(/"/, "", key)
      if (key != want) next
      buf = substr(line, eq + 1)
      if (index(buf, "]")) emit(buf); else collecting = 1
    }' "$1" 2>/dev/null || :
}
fleet_timeout() {
  if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi
}
# 0 when version $1 is older than $2.
fleet_older() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    na = split(a, x, "."); nb = split(b, y, "."); n = na > nb ? na : nb
    for (i = 1; i <= n; i++) { if (x[i] + 0 < y[i] + 0) exit 0; if (x[i] + 0 > y[i] + 0) exit 1 }
    exit 1 }'
}
# nirux-core fleet with this installation's state and configuration.
fleet_core() {
  nirux_core_need 'nirux fleet'
  "$NIRUX_CORE_BIN" fleet --state "$STATE" --config "$NIRUX_CONFIG" "$@"
}
# For nirux sync: the online fleet as "|"-separated rows in $FLEET_WORK/rows
# (name|local|state|version|...; the note, if any, on standard error), and
# this machine's Tailscale name.
fleet_rows() { fleet_core rows > "$FLEET_WORK/rows"; }
fleet_self() {
  nirux_core_find || return 0
  "$NIRUX_CORE_BIN" fleet self 2>/dev/null || :
}
# At login and wake-up (NIRUWM's whats-new and resume-check hooks): deliver
# waiting settings in the background, logged to $STATE/fleet-pending.log.
fleet_pending_background() {
  [ -s "$FLEET_PENDING" ] || return 0
  fpb_self=$HOME/.local/bin/nirux
  [ -x "$fpb_self" ] || return 0
  (cd / && "$fpb_self" fleet pending apply --quiet >> "$STATE/fleet-pending.log" 2>&1 < /dev/null 9>&- &) || :
}
fleet_command() {
  nirux_core_need 'nirux fleet'
  nirux_core_exec fleet --state "$STATE" --config "$NIRUX_CONFIG" "$@"
}
# nirux sleep: put other NIRUX machines to sleep (nirux-core sleep,
# core/src/sleep.rs). `nirux sleep --here` is what it runs on each machine:
# the busy check, then that machine's own suspend.
sleep_fleet_command() {
  nirux_core_need 'nirux sleep'
  nirux_core_exec sleep --state "$STATE" --config "$NIRUX_CONFIG" "$@"
}
# ── nirux wake: Wake-on-LAN through the home relay ─────────────────────────
# The counterpart of nirux sleep. A sleeping machine hears only a magic
# packet on its own wired LAN, so the packet comes from a machine that is
# always on there: the relay (nifelheim; NIRUX_WAKE_RELAY), whose `wake HOST`
# sends it to the MAC that /etc/wake-hosts lists ("name MAC" per line, root's
# file). This works from any NIRUX machine that reaches the relay over SSH.
# `nirux wake --setup`, on the machine itself, turns Wake-on-LAN on for its
# wired card, keeps it on across restarts (a udev rule, the same on systemd
# and runit) and adds the machine to the relay's list.
WAKE_RELAY=${NIRUX_WAKE_RELAY:-nifelheim}
WAKE_LIST=/etc/wake-hosts
WAKE_RULE=/etc/udev/rules.d/71-nirux-wake-on-lan.rules
# Never woken by nirux wake (the rollout rule: it is the owner's work laptop).
WAKE_NEVER='niruxwork'
wake_ssh() { ssh -o ConnectTimeout=10 -o BatchMode=yes "$WAKE_RELAY" "$@"; }
# The relay's list: "name MAC" lines, comments and blanks left out.
wake_list() {
  wake_ssh "cat $WAKE_LIST" 2>/dev/null | awk '!/^[[:space:]]*#/ && NF >= 2 { print $1, $2 }'
}
# Whether HOST answers (its SSH port, else a ping).
wake_host_up() {
  if command -v nc >/dev/null 2>&1; then
    nc -z -w 2 "$1" 22 >/dev/null 2>&1 && return 0
  fi
  ping -c 1 -W 2 "$1" >/dev/null 2>&1
}
wake_usage() {
  say 'usage: nirux wake HOST [--timeout SECONDS]   wake a sleeping machine (Wake-on-LAN through the relay)'
  say '       nirux wake --list                     the machines that can be woken'
  say '       nirux wake --setup                    on this machine: Wake-on-LAN on, and add it to the list'
}
wake_command() {
  wc_host=; wc_timeout=${NIRUX_WAKE_TIMEOUT:-120}
  case "${1:-}" in
    ''|-h|--help|help) wake_usage; return 0 ;;
    --list) [ "$#" = 1 ] || die 'usage: nirux wake --list'; wake_list_command; return ;;
    --setup) [ "$#" = 1 ] || die 'usage: nirux wake --setup'; wake_setup; return ;;
  esac
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --timeout)
        [ "$#" -ge 2 ] || die 'usage: nirux wake HOST [--timeout SECONDS]'
        case "$2" in ''|*[!0-9]*) die "--timeout takes seconds: $2" ;; esac
        wc_timeout=$2; shift 2 ;;
      -*) die "wake: unknown option $1 (see nirux wake --help)" ;;
      *) [ -z "$wc_host" ] || die 'nirux wake wakes one machine at a time'; wc_host=$1; shift ;;
    esac
  done
  wake_host "$wc_host" "$wc_timeout"
}
wake_list_command() {
  wl_list=$(wake_list) || :
  if [ -z "$wl_list" ]; then
    die "the wake list on $WAKE_RELAY could not be read (is $WAKE_RELAY reachable over SSH?)"
  fi
  say "Machines $WAKE_RELAY can wake (Wake-on-LAN, $WAKE_LIST):"
  printf '%s\n' "$wl_list" | while read -r wl_name wl_mac; do
    printf '  %-12s %s\n' "$wl_name" "$wl_mac"
  done
}
wake_host() { # HOST TIMEOUT
  wh_host=$1; wh_timeout=$2
  fleet_valid_host "$wh_host" || die "not a host name: $wh_host"
  wh_short=$(printf '%s' "${wh_host%%.*}" | tr '[:upper:]' '[:lower:]')
  case " $WAKE_NEVER " in
    *" $wh_short "*) die "$wh_host is never woken by nirux wake (it is woken by hand); press its power button or open its lid" ;;
  esac
  if wake_host_up "$wh_host"; then
    say "$wh_host is awake already"
    return 0
  fi
  wh_list=$(wake_list) || :
  [ -n "$wh_list" ] || die "cannot reach $WAKE_RELAY, which sends the Wake-on-LAN packet: wake $wh_host by hand"
  if ! printf '%s\n' "$wh_list" | awk -v n="$wh_short" '$1 == n { f = 1 } END { exit !f }'; then
    die "$wh_host is not in $WAKE_RELAY's wake list (a laptop on WiFi only, no Wake-on-LAN set up, or not on the home LAN); run nirux wake --setup on $wh_host while it is awake"
  fi
  wake_ssh "wake $wh_short" >/dev/null 2>&1 || die "$WAKE_RELAY could not send the Wake-on-LAN packet to $wh_host"
  say "$wh_host: Wake-on-LAN sent through $WAKE_RELAY; waiting up to $wh_timeout s for it to answer"
  wh_waited=0
  while [ "$wh_waited" -lt "$wh_timeout" ]; do
    sleep 3
    wh_waited=$((wh_waited + 3))
    if wake_host_up "$wh_host"; then
      say "$wh_host is awake (after $wh_waited s)"
      return 0
    fi
    [ $((wh_waited % 15)) != 0 ] || say "  still waiting for $wh_host ($wh_waited s)"
  done
  say "$wh_host did not answer within $wh_timeout s: check that Wake-on-LAN is on in its BIOS and ErP or deep sleep is off, or press its power button" >&2
  return 1
}
# The wired network card: "NAME MAC" of the first Ethernet card with a
# device behind it (no Wi-Fi, bridge, VPN or virtual card), one with a cable
# first. NIRUX_WAKE_SYS replaces /sys in tests.
wake_wired_nic() {
  ww_sys=${NIRUX_WAKE_SYS:-/sys}/class/net
  ww_best=; ww_any=
  for ww_dir in "$ww_sys"/*; do
    [ -d "$ww_dir" ] || continue
    ww_if=${ww_dir##*/}
    [ "$ww_if" != lo ] || continue
    [ -e "$ww_dir/device" ] || continue
    [ ! -e "$ww_dir/wireless" ] && [ ! -e "$ww_dir/phy80211" ] || continue
    [ "$(cat "$ww_dir/type" 2>/dev/null)" = 1 ] || continue
    ww_mac=$(cat "$ww_dir/address" 2>/dev/null) || continue
    case "$ww_mac" in ??:??:??:??:??:??) ;; *) continue ;; esac
    [ -n "$ww_any" ] || ww_any="$ww_if $ww_mac"
    if [ "$(cat "$ww_dir/carrier" 2>/dev/null)" = 1 ]; then ww_best="$ww_if $ww_mac"; break; fi
  done
  say "${ww_best:-$ww_any}"
}
# This machine's name in the wake list: its short host name, lower case.
wake_self_name() {
  ws_name=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || :)
  printf '%s\n' "${ws_name%%.*}" | tr '[:upper:]' '[:lower:]'
}
# Add or update NAME MAC in the relay's list. It is root's file there: sudo
# reads the password from the fleet sudo file through standard input when
# there is one (NIRUX_FLEET_SUDO), else asks in this terminal.
wake_register() { # NAME MAC
  # No single quotes in it: it goes to the relay inside sh -c '...'. $1 and
  # $2 are a checked host name and MAC.
  wr_script='f=/etc/wake-hosts; t=$(mktemp) || exit 1; { if [ -f "$f" ]; then grep -v "^$1[[:space:]]" "$f" || :; else printf "%s\n" "# Wake-on-LAN targets on the home LAN (used by /usr/local/bin/wake)" "# name  MAC"; fi; printf "%s  %s\n" "$1" "$2"; } > "$t" && install -m 644 "$t" "$f"; s=$?; rm -f "$t"; exit $s'
  case "$2" in ??:??:??:??:??:??) ;; *) return 1 ;; esac
  fleet_valid_host "$1" || return 1
  wr_pass=${NIRUX_FLEET_SUDO:-$HOME/.config/nirux-rollout/sudo}
  if [ -r "$wr_pass" ]; then
    ssh -o ConnectTimeout=10 -o BatchMode=yes "$WAKE_RELAY" "sudo -S -p '' sh -c '$wr_script' nirux-wake $1 $2" < "$wr_pass"
  else
    ssh -t -o ConnectTimeout=10 "$WAKE_RELAY" "sudo sh -c '$wr_script' nirux-wake $1 $2"
  fi
}
wake_setup() {
  [ -n "$WORK" ] || lock
  ws_nic=$(wake_wired_nic)
  [ -n "$ws_nic" ] || die 'no wired network card here: Wake-on-LAN needs a cable (a laptop on WiFi only cannot be woken by nirux wake)'
  # shellcheck disable=SC2086 # two words: the card and its MAC
  set -- $ws_nic
  ws_if=$1; ws_mac=$2
  ws_name=$(wake_self_name)
  fleet_valid_host "$ws_name" || die "this machine's name is not a host name: $ws_name"
  case " $WAKE_NEVER " in *" $ws_name "*) die "$ws_name is never woken by nirux wake; nothing to set up" ;; esac
  command -v ethtool >/dev/null 2>&1 || die 'ethtool is missing: install it (apt install ethtool, pacman -S ethtool, xbps-install ethtool), then run nirux wake --setup again'
  ws_ethtool=$(command -v ethtool)
  ws_supports=$(as_root "$ws_ethtool" "$ws_if" 2>/dev/null | sed -n 's/^[[:space:]]*Supports Wake-on:[[:space:]]*//p' | head -n 1)
  case "$ws_supports" in
    *g*) ;;
    '') say "nirux: ethtool does not say whether $ws_if supports Wake-on-LAN; trying" >&2 ;;
    *) die "$ws_if does not support Wake-on-LAN magic packets (Supports Wake-on: $ws_supports)" ;;
  esac
  say "wired card: $ws_if ($ws_mac)"
  as_root "$ws_ethtool" -s "$ws_if" wol g || die "could not turn Wake-on-LAN on for $ws_if"
  say "Wake-on-LAN: on for $ws_if (magic packet)"
  # Kept across restarts: the card gets it again each time it appears.
  {
    say "# NIRUX owner: $PREFIX"
    say '# nirux wake --setup: Wake-on-LAN (magic packet) on the wired card at every start.'
    say "ACTION==\"add\", SUBSYSTEM==\"net\", ATTR{address}==\"$ws_mac\", RUN+=\"$ws_ethtool -s \$name wol g\""
  } > "${WORK:?}/wake-on-lan.rules"
  as_root mkdir -p "$ROOT/etc/udev/rules.d"
  write_system "$ROOT$WAKE_RULE" "$WORK/wake-on-lan.rules"
  say "kept on after a restart: $WAKE_RULE"
  if wake_register "$ws_name" "$ws_mac"; then
    say "$WAKE_RELAY can wake $ws_name now: nirux wake $ws_name (from any NIRUX machine)"
  else
    say "nirux: could not add $ws_name to $WAKE_RELAY's wake list; add \"$ws_name $ws_mac\" to $WAKE_LIST there" >&2
  fi
  say 'In the BIOS or UEFI setup of this machine, once:'
  say '  - Wake on LAN (or "Power on by PCI-E", "Resume by LAN"): on'
  say '  - ErP, EuP or deep sleep (S5 deep sleep): off, or the card has no power while off'
  say "The cable must go to the home LAN ($WAKE_RELAY sends the packet there)."
}
