# ── Void: lock before zzz (docs: manual chapter 10) ─────────────────────────
# `zzz` and `zzz -Z` write /sys/power/state themselves, so elogind sends no
# PrepareForSleep and NIRUWM's lock before sleep does not run. zzz runs the
# hooks in /etc/zzz.d/suspend before both; this one locks every NIRUX session
# (a running niruwm with a DISPLAY) as its user and waits at most about 5 s,
# so the sleep is never held up for long.
ZZZ_LOCK_HOOK=/etc/zzz.d/suspend/50-nirux-lock
zzz_lock_hook() {
  say '#!/bin/sh'
  say "# NIRUX owner: $PREFIX"
  cat <<'HOOK'
# Lock every NIRUX session before zzz suspends or hibernates. Run by zzz as
# root; NIRUX_ZZZ_PROC and NIRUX_ZZZ_PASSWD are for tests only.
proc=${NIRUX_ZZZ_PROC:-/proc}
passwd=${NIRUX_ZZZ_PASSWD:-/etc/passwd}
me=$(id -u)
pids=''
seen=' '
for p in "$proc"/[0-9]*; do
  [ "$(cat "$p/comm" 2>/dev/null)" = niruwm ] || continue
  env=$(tr '\0' '\n' < "$p/environ" 2>/dev/null) || continue
  get() { printf '%s\n' "$env" | sed -n "s/^$1=//p" | head -n 1; }
  display=$(get DISPLAY)
  [ -n "$display" ] || continue
  uid=$(awk '/^Uid:/ { print $2; exit }' "$p/status" 2>/dev/null)
  gid=$(awk '/^Gid:/ { print $2; exit }' "$p/status" 2>/dev/null)
  [ -n "$uid" ] && [ -n "$gid" ] || continue
  case "$seen" in *" $uid$display "*) continue ;; esac
  seen="$seen$uid$display "
  home=$(awk -F: -v u="$uid" '$3 == u { print $6; exit }' "$passwd")
  user=$(awk -F: -v u="$uid" '$3 == u { print $1; exit }' "$passwd")
  [ -n "$home" ] && [ -n "$user" ] || continue
  xauth=$(get XAUTHORITY); [ -n "$xauth" ] || xauth=$home/.Xauthority
  path=$(get PATH); [ -n "$path" ] || path=$home/.local/bin:/usr/local/bin:/usr/bin:/bin
  set -- env -i HOME="$home" USER="$user" LOGNAME="$user" DISPLAY="$display" \
    XAUTHORITY="$xauth" XDG_RUNTIME_DIR="$(get XDG_RUNTIME_DIR)" \
    DBUS_SESSION_BUS_ADDRESS="$(get DBUS_SESSION_BUS_ADDRESS)" PATH="$path" \
    niructl lock --reason suspend
  if [ "$uid" = "$me" ]; then :
  elif command -v setpriv >/dev/null 2>&1; then
    set -- setpriv --reuid "$uid" --regid "$gid" --init-groups "$@"
  else
    set -- chpst -u "$user" "$@"
  fi
  "$@" </dev/null >/dev/null 2>&1 &
  pids="$pids $!"
done
# Wait for the locks to be ready, at most 5 s; never hold the sleep longer.
i=0
while [ -n "$pids" ] && [ "$i" -lt 50 ]; do
  left=''
  for pid in $pids; do kill -0 "$pid" 2>/dev/null && left="$left $pid"; done
  pids=$left
  [ -n "$pids" ] || break
  sleep 0.1
  i=$((i + 1))
done
exit 0
HOOK
}
install_void_zzz_lock() {
  [ "$OS" = void ] || return 0
  [ -d "$ROOT/etc/zzz.d" ] || [ -x "$ROOT/usr/bin/zzz" ] || return 0
  zzz_lock_hook > "$WORK/zzz-lock"
  write_system "$ROOT$ZZZ_LOCK_HOOK" "$WORK/zzz-lock"
  as_root chmod 0755 "$ROOT$ZZZ_LOCK_HOOK" || die 'could not secure the zzz lock hook'
}
remove_void_zzz_lock() {
  remove_system "$ROOT$ZZZ_LOCK_HOOK"
}
