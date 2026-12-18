n=$HOME/.local/bin/nirux
if [ ! -e "$n" ]; then echo nirux=absent; exit 0; fi
# A control host (nirux control install) steers the fleet; it is not part of it.
if [ -f "$HOME/.local/share/nirux-control/control-host" ] && [ ! -e "$HOME/.local/share/nirux/current" ]; then echo nirux=absent; exit 0; fi
echo nirux=present
echo "version=$(sed -n 's/^VERSION=//p' "$n" 2>/dev/null | head -n 1)"
gen=$(readlink -f "$HOME/.local/share/nirux/current" 2>/dev/null || :)
uid=$(id -u)
session=0 stale=
for p in niruwm nirubar; do
  for pid in $(pgrep -u "$uid" -x "$p" 2>/dev/null); do
    session=1
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null) || continue
    [ -n "$gen" ] || { stale="$stale $p"; continue; }
    case "$exe" in "$gen"/*) continue ;; esac
    # A program the update did not change is the same file in the new
    # generation; only a different binary needs a new session.
    if [ -f "$exe" ] && [ -f "$gen/bin/$p" ] &&
       [ "$(sha256sum < "$exe" 2>/dev/null)" = "$(sha256sum < "$gen/bin/$p" 2>/dev/null)" ]; then continue; fi
    case "$stale " in *" $p "*) ;; *) stale="$stale $p" ;; esac
  done
done
echo "session=$session"
echo "relogin=${stale# }"
if pgrep -u "$uid" -x nirulock >/dev/null 2>&1; then echo locked=1; else echo locked=0; fi
# Health: disk use of the home file system, failed systemd units (system and
# user; none on runit), other seat0 sessions left over beside the one that
# runs niruwm, and whether locking can work (binary, PAM file, idle locker).
df -Pk "$HOME" 2>/dev/null | awk 'NR == 2 { sub("%", "", $5); print "disk=" $5; print "disk_free_kib=" $4 }'
if command -v systemctl >/dev/null 2>&1 && systemctl --version >/dev/null 2>&1; then
  echo "failed=$(( $(systemctl --failed --no-legend --plain 2>/dev/null | grep -c .) + $(systemctl --user --failed --no-legend --plain 2>/dev/null | grep -c .) ))"
fi
wm=$(pgrep -u "$uid" -x niruwm 2>/dev/null | head -n 1)
if [ -n "$wm" ] && command -v loginctl >/dev/null 2>&1; then
  sid=$(cat "${NIRUX_FLEET_PROC:-/proc}/$wm/sessionid" 2>/dev/null)
  case "$sid" in ''|4294967295) ;; *)
    echo "stale_sessions=$(loginctl list-sessions --no-legend 2>/dev/null |
      awk -v u="$(id -un)" -v s="$sid" '$3 == u && $4 == "seat0" && $1 != s { n++ } END { print n + 0 }')" ;;
  esac
fi
# For a canary rollout (nirurel): how long the running NIRUWM process has run
# and when the session last wrote its session-ok marker; for the dashboards:
# what NPLAY plays.
if [ -n "$wm" ]; then
  echo "session_age=$(ps -o etimes= -p "$wm" 2>/dev/null | tr -d ' ')"
  bus=$(tr '\0' '\n' < "${NIRUX_FLEET_PROC:-/proc}/$wm/environ" 2>/dev/null | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p' | head -n 1)
  if [ -n "$bus" ] && command -v playerctl >/dev/null 2>&1 && command -v timeout >/dev/null 2>&1 &&
     [ "$(DBUS_SESSION_BUS_ADDRESS=$bus timeout 2 playerctl -p nplay status 2>/dev/null)" = Playing ]; then
    echo "playing=$(DBUS_SESSION_BUS_ADDRESS=$bus timeout 2 playerctl -p nplay metadata --format '{{artist}} - {{title}}' 2>/dev/null | head -n 1 | cut -c 1-120)"
  fi
fi
# The session-ok marker: nirux-core writes the generation of every login that
# came up healthy to session/good. It counts only for the active generation.
good=$HOME/.local/share/nirux/session/good
if [ -n "$gen" ] && [ -f "$good" ] && [ "$(tail -n 1 "$good" 2>/dev/null)" = "${gen##*/}" ]; then
  echo "session_ok=$(stat -c %Y "$good" 2>/dev/null)"
fi
# An opaque name for the LAN this host is on (its default gateway's address
# and MAC, hashed): hosts with the same name can share downloads (peer cache).
gw=$(ip -4 route show default 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "via") { print $(i + 1); exit } }')
if [ -n "$gw" ]; then
  mac=$(ip -4 neigh show "$gw" 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "lladdr") { print $(i + 1); exit } }')
  [ -z "$mac" ] || echo "lan=$(printf '%s %s' "$gw" "$mac" | sha256sum | cut -c 1-12)"
fi
# The idle locker runs inside NIRU-SESSIOND in a NIRUWM session. Its client
# finds the daemon through the session's DISPLAY and runtime directory, which
# a plain SSH login (the fleet probe) does not have: take both from the
# running NIRUWM, else this process, else /run/user/UID.
sessiond_idle() {
  if [ -x "${gen:-/nonexistent}/bin/niru-sessiond" ]; then sd=$gen/bin/niru-sessiond
  elif command -v niru-sessiond >/dev/null 2>&1; then sd=niru-sessiond
  elif [ -x "$HOME/.local/bin/niru-sessiond" ]; then sd=$HOME/.local/bin/niru-sessiond
  else return 1
  fi
  sd_display=${DISPLAY:-} sd_run=${XDG_RUNTIME_DIR:-}
  if [ -n "$wm" ]; then
    sd_env=$(tr '\0' '\n' < "${NIRUX_FLEET_PROC:-/proc}/$wm/environ" 2>/dev/null)
    v=$(printf '%s\n' "$sd_env" | sed -n 's/^DISPLAY=//p' | head -n 1); [ -z "$v" ] || sd_display=$v
    v=$(printf '%s\n' "$sd_env" | sed -n 's/^XDG_RUNTIME_DIR=//p' | head -n 1); [ -z "$v" ] || sd_run=$v
  fi
  [ -n "$sd_run" ] || sd_run=/run/user/$uid
  DISPLAY=$sd_display XDG_RUNTIME_DIR=$sd_run "$sd" status 2>/dev/null | grep -Eq '^  idle +running'
}
lock=ok
if [ ! -x "${gen:-/nonexistent}/bin/nirulock" ] && ! command -v nirulock >/dev/null 2>&1; then lock=no-nirulock
elif [ ! -f "${NIRUX_FLEET_PAM:-/etc/pam.d/nirulock}" ]; then lock=no-pam
elif [ "$session" = 1 ] && ! grep -qs '^[[:space:]]*START_IDLE=["'\'']\{0,1\}0' "$HOME/.config/niruwm/session.conf" &&
     ! pgrep -u "$uid" -x niruidle >/dev/null 2>&1 &&
     ! sessiond_idle; then lock=no-idle
fi
echo "lock=$lock"
(. /etc/os-release 2>/dev/null; echo "distro=${ID:-unknown}${VERSION_ID:+ $VERSION_ID}")
echo "uptime=$(cut -d. -f1 /proc/uptime 2>/dev/null)"
echo "updated=$(stat -c %Y "$HOME/.local/share/nirux/current" 2>/dev/null)"
echo "extras=$(grep -c . "$HOME/.local/share/nirux/extras-selected" 2>/dev/null)"
echo "now=$(date +%s)"
# For nirux fleet top: load, cores, memory in use and programs on an old
# version (`nirux stale`, NIRUX 0.12.302 and later).
echo "load=$(cut -d ' ' -f 1 /proc/loadavg 2>/dev/null)"
echo "cores=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null)"
awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 } END { if (t) printf "mem=%d\n", (t - a) * 100 / t }' /proc/meminfo 2>/dev/null
if grep -q '^stale_command()' "$n" 2>/dev/null; then
  echo "stale=$("$n" stale --json 2>/dev/null | grep -o '"name":"[^"]*"' | sed 's/"name":"//; s/"$//' | paste -sd, -)"
fi
