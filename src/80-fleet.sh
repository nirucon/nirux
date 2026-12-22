# nirux fleet: see and update the NIRUX machines on this Tailscale network.
# The command is nirux-core's (core/src/fleet.rs): host discovery from
# Tailscale or [fleet] in ~/.config/nirux/fleet.toml, the probes of all hosts
# in parallel, the table and --json, update, setup, set, pending and top.
# What stays here is shared with nirux sync, backup and the update checks.
# Settings waiting for a host that was offline: "HOST<TAB>KEY<TAB>VALUE<TAB>EPOCH".
FLEET_PENDING=$STATE/fleet-pending
FLEET_WORK=
fleet_cleanup() { [ -z "$FLEET_WORK" ] || rm -rf "$FLEET_WORK"; }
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
