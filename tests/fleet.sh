#!/bin/sh
# nirux fleet against fake ssh, tailscale, curl, df and the process table
# (hermetic: the result does not depend on the machine it runs on): host
# discovery, status parsing, offline and no-access hosts, relogin detection, --json, the
# [fleet] configuration, host selection for update, setup, set and pending.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
# nirux fleet is nirux-core's (core/src/fleet.rs): the shell is the oracle's
# command line, the core does the work.
CORE=${NIRUX_CORE:-}
[ -n "$CORE" ] && [ -x "$CORE" ] || { echo 'fleet: skipped (set NIRUX_CORE to a built nirux-core)'; exit 0; }
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
FAKE=$TEST/fake
mkdir -p "$TEST/bin" "$FAKE/hosts"
export FAKE
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

# ssh: HOST is a directory under $FAKE/hosts; mode "offline" times out and
# "denied" refuses the key. The remote command runs with that host's HOME. It
# must never contain shell syntax: the real login shell there is fish.
cat > "$TEST/bin/ssh" <<'SSH'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE/ssh.log"
while [ $# -gt 0 ]; do
  case "$1" in
    -o|-i) shift 2 ;;
    -*) shift ;;
    *) break ;;
  esac
done
host=$1; shift
case "$*" in
  *[\;\|\&\$\<\>\(\)\`\'\"\{\}]*) printf '%s\n' "$*" >> "$FAKE/violations"; exit 97 ;;
esac
d=$FAKE/hosts/$host
[ -d "$d" ] || { echo "ssh: Could not resolve hostname $host: Name or service not known" >&2; exit 255; }
case "$(cat "$d/mode" 2>/dev/null)" in
  offline) echo "ssh: connect to host $host port 22: Connection timed out" >&2; exit 255 ;;
  denied) echo "$host: Permission denied (publickey,password)." >&2; exit 255 ;;
esac
cd "$d/home" || exit 255
HOME=$d/home FAKE_HOST_DIR=$d exec "$@"
SSH
cat > "$TEST/bin/tailscale" <<'TS'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE/tailscale.log"
[ "$*" = 'status --json' ] || exit 1
[ -f "$FAKE/tailscale.json" ] || { echo 'failed to connect to local tailscaled' >&2; exit 1; }
cat "$FAKE/tailscale.json"
TS
cat > "$TEST/bin/curl" <<'CURL'
#!/bin/sh
out=
while [ $# -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2 ;; --connect-timeout|--max-time) shift 2 ;; *) shift ;; esac
done
[ -f "$FAKE/latest.json" ] || exit 22
cp "$FAKE/latest.json" "$out"
CURL
# pgrep -u UID -x NAME and readlink /proc/PID/exe read the fake host's table.
cat > "$TEST/bin/pgrep" <<'PGREP'
#!/bin/sh
for name; do :; done
[ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/pids.$name" ] || exit 1
cat "$FAKE_HOST_DIR/pids.$name"
PGREP
cat > "$TEST/bin/readlink" <<'READLINK'
#!/bin/sh
case "$*" in
  /proc/*/exe)
    pid=${1#/proc/}; pid=${pid%/exe}
    [ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/exe.$pid" ] || exit 1
    cat "$FAKE_HOST_DIR/exe.$pid"; exit 0 ;;
esac
for real in /usr/bin/readlink /bin/readlink; do [ ! -x "$real" ] || exec "$real" "$@"; done
exit 1
READLINK
# Health inputs per fake host: df, failed units, sessions, sessionid, PAM.
cat > "$TEST/bin/df" <<'DF'
#!/bin/sh
if [ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/df" ]; then
  printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n'; cat "$FAKE_HOST_DIR/df"; exit 0
fi
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 100000000 10000000 90000000 10%% /\n'
DF
cat > "$TEST/bin/systemctl" <<'SYSTEMCTL'
#!/bin/sh
case "$*" in --version) exit 0 ;; esac
f=failed; case "$*" in *--user*) f=failed.user ;; esac
[ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/$f" ] && cat "$FAKE_HOST_DIR/$f"
exit 0
SYSTEMCTL
cat > "$TEST/bin/loginctl" <<'LOGINCTL'
#!/bin/sh
[ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/sessions" ] && cat "$FAKE_HOST_DIR/sessions"
exit 0
LOGINCTL
# Session age, LAN and NPLAY per fake host (nirurel's canary and the dashboards).
cat > "$TEST/bin/ps" <<'PS'
#!/bin/sh
for pid; do :; done
if [ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/etimes.$pid" ]; then cat "$FAKE_HOST_DIR/etimes.$pid"; exit 0; fi
for real in /usr/bin/ps /bin/ps; do [ ! -x "$real" ] || exec "$real" "$@"; done
exit 1
PS
cat > "$TEST/bin/ip" <<'IP'
#!/bin/sh
[ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/gw" ] || exit 0
read -r gw mac < "$FAKE_HOST_DIR/gw"
case "$*" in
  '-4 route show default') printf 'default via %s dev eth0 proto dhcp\n' "$gw" ;;
  "-4 neigh show $gw") printf '%s dev eth0 lladdr %s REACHABLE\n' "$gw" "$mac" ;;
esac
IP
cat > "$TEST/bin/playerctl" <<'PLAYERCTL'
#!/bin/sh
[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && [ -n "${FAKE_HOST_DIR:-}" ] && [ -f "$FAKE_HOST_DIR/playing" ] || exit 1
case "$*" in
  '-p nplay status') echo Playing ;;
  '-p nplay metadata --format {{artist}} - {{title}}') cat "$FAKE_HOST_DIR/playing" ;;
  *) exit 1 ;;
esac
PLAYERCTL
cat > "$TEST/bin/ssh-copy-id" <<'COPY'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE/copy.log"
for host; do :; done
rm -f "$FAKE/hosts/$host/mode"
COPY
cat > "$TEST/bin/ssh-keygen" <<'KEYGEN'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE/keygen.log"
while [ $# -gt 0 ]; do case "$1" in -f) f=$2; shift 2 ;; *) shift ;; esac; done
printf 'private\n' > "$f"; printf 'ssh-ed25519 AAAA test\n' > "$f.pub"
KEYGEN
# This machine is "ygg" whatever it is really called, so a test host that is
# named like one of the fake hosts cannot turn a probe into a local one.
cat > "$TEST/bin/uname" <<'UNAME'
#!/bin/sh
[ "$*" != -n ] || { echo ygg; exit 0; }
for real in /usr/bin/uname /bin/uname; do [ ! -x "$real" ] || exec "$real" "$@"; done
exit 1
UNAME
printf '#!/bin/sh\necho ygg\n' > "$TEST/bin/hostname"
chmod +x "$TEST/bin/"*
# Hermetic environment. The machine running the test may itself run NIRUX:
# its programs (nirulock in ~/.local/bin, say) must not answer the probes'
# `command -v`, so PATH is the fakes plus the system directories, with every
# NIRUX program left out. Nothing of the caller's NIRUX, XDG or display
# environment leaks in either.
mkdir -p "$TEST/sys"
for dir in /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin; do
  [ -d "$dir" ] || continue
  # The first directory wins, as in PATH; ln skips the names already linked.
  ln -s "$dir"/* "$TEST/sys/" 2>/dev/null || :
done
rm -f "$TEST/sys/"niru* "$TEST/sys/"nplay*
for v in $(env | sed -n 's/^\(NIRUX_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
export NIRUX_CORE="$CORE"
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_CONFIG_DIRS XDG_DATA_DIRS \
  DISPLAY XAUTHORITY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS SSH_AUTH_SOCK
export PATH="$TEST/bin:$TEST/sys" HOME="$TEST/home" XDG_RUNTIME_DIR="$TEST/run" LC_ALL=C TZ=UTC
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
nirux() { sh "$SOURCE/nirux" "$@"; }
# OUTPUT_HAS PATTERN COMMAND...: run COMMAND to the end into a file, then grep
# it; `nirux ... | grep -q` would leave nirux writing into a closed pipe.
output_has() {
  oh_pattern=$1; shift
  "$@" > "$TEST/output" && grep -q -- "$oh_pattern" "$TEST/output"
}

# A NIRUX host: generation VERSION, optional running programs. The fake nirux
# logs its arguments and "updates" by switching to generation $FAKE/new.
make_host() {
  h=$FAKE/hosts/$1/home
  gen=$h/.local/share/nirux/generations/$2-x
  mkdir -p "$gen/bin" "$h/.local/bin"
  cat > "$gen/bin/nirux" <<NIRUX
#!/bin/sh
VERSION=$2
printf '%s %s\n' "$1" "\$*" >> "\$FAKE/update.log"
[ ! -f "\$FAKE/hosts/$1/fail" ] || exit 1
if [ "\$1" = update ]; then
  new=\$(cat "\$FAKE/new")
  mkdir -p "\$HOME/.local/share/nirux/generations/\$new-y/bin"
  sed "s/^VERSION=.*/VERSION=\$new/" "\$0" > "\$HOME/.local/share/nirux/generations/\$new-y/bin/nirux"
  chmod +x "\$HOME/.local/share/nirux/generations/\$new-y/bin/nirux"
  printf 'niruwm %s\n' "\$new" > "\$HOME/.local/share/nirux/generations/\$new-y/bin/niruwm"
  cp "\$HOME/.local/share/nirux/current/bin/nirubar" "\$HOME/.local/share/nirux/generations/\$new-y/bin/nirubar"
  ln -sfn "\$HOME/.local/share/nirux/generations/\$new-y" "\$HOME/.local/share/nirux/current"
fi
NIRUX
  chmod +x "$gen/bin/nirux"
  printf 'niruwm %s\n' "$2" > "$gen/bin/niruwm"
  printf 'nirubar\n' > "$gen/bin/nirubar"
  ln -sfn "$gen" "$h/.local/share/nirux/current"
  ln -sfn "$h/.local/share/nirux/current/bin/nirux" "$h/.local/bin/nirux"
}
run_program() { # HOST PID NAME EXE
  printf '%s\n' "$2" >> "$FAKE/hosts/$1/pids.$3"
  printf '%s\n' "$4" > "$FAKE/hosts/$1/exe.$2"
}
printf '0.12.243\n' > "$FAKE/new"
printf '{"tag_name": "v0.12.243", "name": "NIRUX 0.12.243"}\n' > "$FAKE/latest.json"
peer() { printf '"%s": {"HostName": "%s", "DNSName": "%s.tail0.ts.net.", "OS": "%s", "Online": %s},' "$1" "$1" "$1" "$2" "$3"; }
{
  printf '{"BackendState": "Running", "Self": {"HostName": "ygg", "DNSName": "ygg.tail0.ts.net.", "OS": "linux"}, "Peer": {'
  peer alpha linux true; peer bravo linux true; peer carol linux true; peer delta linux false
  peer echo linux false; peer foxtrot linux true; peer golf linux true
  printf '"mac": {"HostName": "mac", "DNSName": "mac.tail0.ts.net.", "OS": "macOS", "Online": true}}}\n'
} > "$FAKE/tailscale.json"

# alpha: current, session running from the current generation, locked.
make_host alpha 0.12.243
A=$FAKE/hosts/alpha/home/.local/share/nirux/generations/0.12.243-x/bin
run_program alpha 101 niruwm "$A/niruwm"; run_program alpha 102 nirubar "$A/nirubar"
run_program alpha 103 nirulock /usr/bin/nirulock
# bravo: one release behind; niruwm runs from an older, different binary,
# nirubar from an older but identical one; two extras selected.
make_host bravo 0.12.242
mkdir -p "$FAKE/hosts/bravo/home/.local/share/nirux/generations/0.12.241-x/bin"
OLD=$FAKE/hosts/bravo/home/.local/share/nirux/generations/0.12.241-x/bin
printf 'niruwm 0.12.241\n' > "$OLD/niruwm"; printf 'nirubar\n' > "$OLD/nirubar"
run_program bravo 201 niruwm "$OLD/niruwm"; run_program bravo 202 nirubar "$OLD/nirubar"
printf 'nirusec\nnplay\n' > "$FAKE/hosts/bravo/home/.local/share/nirux/extras-selected"
# Health: alpha is healthy; bravo has a full disk, a failed unit, a stale
# seat0 session beside the niruwm one, and no PAM file for the lock screen.
export NIRUX_FLEET_PROC=$FAKE/proc NIRUX_FLEET_PAM=$FAKE/pam-nirulock
mkdir -p "$FAKE/proc/101" "$FAKE/proc/201"; : > "$FAKE/pam-nirulock"
printf '7\n' > "$FAKE/proc/101/sessionid"; printf '9\n' > "$FAKE/proc/201/sessionid"
# alpha's session has run 10 minutes and wrote its session-ok marker after
# it started; NPLAY plays there. alpha and bravo share a LAN.
printf '600\n' > "$FAKE/hosts/alpha/etimes.101"; printf '50\n' > "$FAKE/hosts/bravo/etimes.201"
mkdir -p "$FAKE/hosts/alpha/home/.local/share/nirux/session" "$FAKE/hosts/bravo/home/.local/share/nirux/session"
printf '0.12.242-x\n0.12.243-x\n' > "$FAKE/hosts/alpha/home/.local/share/nirux/session/good"
touch -d "@$(($(date +%s) - 590))" "$FAKE/hosts/alpha/home/.local/share/nirux/session/good"
# bravo's last healthy login was on another generation: no marker for it.
printf '0.12.241-x\n' > "$FAKE/hosts/bravo/home/.local/share/nirux/session/good"
printf 'DISPLAY=:0\0DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus\0' > "$FAKE/proc/101/environ"
printf 'Wardruna - Helvegen\n' > "$FAKE/hosts/alpha/playing"
printf '192.168.1.1 3c:7c:3f:aa:bb:cc\n' > "$FAKE/hosts/alpha/gw"; cp "$FAKE/hosts/alpha/gw" "$FAKE/hosts/bravo/gw"
printf '7 1000 %s seat0 tty7\n' "$(id -un)" > "$FAKE/hosts/alpha/sessions"
printf '#!/bin/sh\n' > "$A/nirulock"; chmod +x "$A/nirulock"
run_program alpha 104 niruidle "$A/niruidle"; run_program bravo 204 niruidle "$OLD/niruidle"
printf '/dev/x 100000000 95000000 5000000 95%% /\n' > "$FAKE/hosts/bravo/df"
printf 'x.service loaded failed failed X\n' > "$FAKE/hosts/bravo/failed.user"
printf '4 1000 %s seat0 tty7\n9 1000 %s seat0 tty7\n' "$(id -un)" "$(id -un)" > "$FAKE/hosts/bravo/sessions"
mkdir -p "$FAKE/hosts/bravo/home/.local/share/nirux/generations/0.12.242-x/bin"
# carol: NIRUX, but this machine's key is not accepted.
make_host carol 0.12.243; printf 'denied\n' > "$FAKE/hosts/carol/mode"
# delta: offline, seen before; echo: offline, never seen.
mkdir -p "$HOME/.local/share/nirux"
printf 'delta 0.12.240 %s\n' "$(($(date +%s) - 7200))" > "$HOME/.local/share/nirux/fleet-known"
# foxtrot: answers, no NIRUX. golf: Tailscale says online, SSH times out.
mkdir -p "$FAKE/hosts/foxtrot/home"
make_host golf 0.12.243; printf 'offline\n' > "$FAKE/hosts/golf/mode"

row() { awk -v h="$1" '$1 == h' "$TEST/out"; }
# --- status ------------------------------------------------------------------
nirux fleet > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail "fleet status failed"; }
grep -m 1 '^HOST' "$TEST/out" | grep -q '^HOST *STATE *NIRUX *BEHIND *RELOGIN *LOCKED *DISTRO *UP *UPDATED *HEALTH$' || { cat "$TEST/out"; fail "table header"; }
row alpha | grep -q 'online *0\.12\.243 *no *no *yes ' || fail "alpha row: $(row alpha)"
row bravo | grep -q 'online *0\.12\.242 *yes (0\.12\.243) *yes: niruwm *no ' || fail "bravo row: $(row bravo)"
row alpha | grep -q ' ok$' || fail "alpha health: $(row alpha)"
row bravo | grep -q 'disk 95%, 1 failed unit, 1 stale session, lock: nirulock missing$' || fail "bravo health: $(row bravo)"
row carol | grep -q 'no access (run nirux fleet setup)' || fail "carol should be no access: $(row carol)"
row delta | grep -q 'offline *(0\.12\.240).*seen 2h0m ago' || fail "delta should be offline, last seen: $(row delta)"
row golf | grep -q 'offline' || fail "golf (ssh timeout) should be offline: $(row golf)"
[ -z "$(row echo)" ] && grep -q '^Offline, never seen with NIRUX (not listed): echo' "$TEST/out" || fail "echo should be hidden"
[ -z "$(row foxtrot)" ] && grep -q 'Reachable without NIRUX (not listed): .*foxtrot' "$TEST/out" || fail "foxtrot should be hidden"
grep -q 'ygg' "$TEST/out" && ! grep -q '^ygg' "$TEST/out" || fail "this machine without NIRUX should be named below the table only"
! grep -q '^mac' "$TEST/out" || fail "non-Linux peers must be ignored"
grep -q 'run nirux fleet setup' "$TEST/out" || fail "no-access hint"
grep -q '^bravo 0.12.242 ' "$HOME/.local/share/nirux/fleet-known" &&
  grep -q '^delta 0.12.240 ' "$HOME/.local/share/nirux/fleet-known" || fail "fleet-known not updated"
! grep -v -e '-o BatchMode=yes -o ConnectTimeout=5 [a-z]* sh -s$' "$FAKE/ssh.log" || fail "status must use BatchMode sh -s only"
for h in delta echo; do ! grep -q " $h " "$FAKE/ssh.log" || fail "offline $h was contacted"; done
[ "$(sort -u "$FAKE/tailscale.log")" = 'status --json' ] || fail "tailscale used for more than reading status"

# --- json --------------------------------------------------------------------
nirux fleet status --json > "$TEST/json" || fail "fleet --json failed"
python3 -I - "$TEST/json" <<'PY' || fail "json content"
import json, sys
d = json.load(open(sys.argv[1]))
h = {x["host"]: x for x in d["hosts"]}
assert d["latest"] == "0.12.243" and d["source"] == "tailscale", d
assert set(h) == {"alpha", "bravo", "carol", "delta", "golf"}, set(h)
a, b = h["alpha"], h["bravo"]
assert a["state"] == "online" and a["behind"] is False and a["relogin"] is False and a["locked"] is True and a["session"] is True
assert b["behind"] is True and b["relogin"] is True and b["relogin_programs"] == ["niruwm"] and b["extras"] == 2
assert h["carol"]["state"] == "no-access" and h["carol"]["version"] is None
assert h["delta"]["state"] == "offline" and h["delta"]["last_version"] == "0.12.240"
assert a["health"]["summary"] == "ok" and a["health"]["lock"] == "ok" and a["health"]["stale_sessions"] == 0, a["health"]
bh = b["health"]
assert bh["disk_percent"] == 95 and bh["failed_units"] == 1 and bh["stale_sessions"] == 1, bh
assert bh["lock"] == "no-nirulock" and "health" not in h["carol"]
assert isinstance(a["uptime_seconds"], int) and isinstance(a["updated_seconds_ago"], int)
assert a["session_seconds"] == 600 and 585 <= a["session_ok_seconds_ago"] <= 600, a
assert a["playing"] == "Wardruna - Helvegen" and b["playing"] is None, (a["playing"], b["playing"])
assert a["lan"] and len(a["lan"]) == 12 and a["lan"] == b["lan"] and "3c:7c" not in json.dumps(d), (a["lan"], b["lan"])
assert b["session_seconds"] == 50 and b["session_ok_seconds_ago"] is None
assert "lan" not in h["carol"] and "playing" not in h["delta"]
PY
nirux fleet --json > "$TEST/json2" && python3 -I -c 'import json,sys; json.load(open(sys.argv[1]))' "$TEST/json2" || fail "nirux fleet --json"

# --- configuration -----------------------------------------------------------
mkdir -p "$HOME/.config/nirux"
cat > "$HOME/.config/nirux/fleet.toml" <<'TOML'
# hosts replace discovery; exclude always applies
[other]
hosts = ["nobody"]
[fleet]
hosts = [
  "alpha",   # desk
  "carol", "foxtrot",
  "-oProxyCommand=bad",
]
exclude = ['carol']
TOML
nirux fleet > "$TEST/out" 2>&1 || fail "status with config failed"
[ "$(awk 'NR > 1 && /^[a-z]/ { print $1 }' "$TEST/out" | tr '\n' ' ')" = 'alpha foxtrot ' ] || { cat "$TEST/out"; fail "config hosts/exclude not applied"; }
row foxtrot | grep -q 'no NIRUX' || fail "a configured host without NIRUX is listed"
grep -q 'ignoring invalid host name' "$TEST/out" || fail "invalid host name accepted"
! grep -q 'ProxyCommand' "$FAKE/ssh.log" || fail "invalid host name passed to ssh"
printf '[fleet]\nexclude = ["bravo", "golf"]\n' > "$HOME/.config/nirux/fleet.toml"
nirux fleet > "$TEST/out" 2>&1
[ -z "$(row bravo)" ] && [ -z "$(row golf)" ] && [ -n "$(row alpha)" ] || fail "exclude with Tailscale discovery"
# Without Tailscale: the configuration only, and say so.
mv "$FAKE/tailscale.json" "$FAKE/tailscale.off"
nirux fleet > "$TEST/out" 2>&1
grep -q 'tailscale is not running, and .*fleet.toml lists no hosts' "$TEST/out" || fail "no tailscale, no config message"
printf '[fleet]\nhosts = ["alpha", "golf"]\n' > "$HOME/.config/nirux/fleet.toml"
nirux fleet > "$TEST/out" 2>&1
grep -q '^Note: tailscale is not running; using the hosts in' "$TEST/out" || fail "config-only note"
row alpha | grep -q online && row golf | grep -q offline || fail "config-only probing"
mv "$FAKE/tailscale.off" "$FAKE/tailscale.json"
rm -f "$HOME/.config/nirux/fleet.toml"

# --- update ------------------------------------------------------------------
: > "$FAKE/ssh.log"
nirux fleet update > "$TEST/out" 2>&1 && fail "update without hosts must fail"
nirux fleet update --behind > "$TEST/out" 2>&1 < /dev/null || { cat "$TEST/out"; fail "update --behind failed"; }
[ "$(cat "$FAKE/update.log")" = "bravo update
bravo extras update" ] || fail "--behind should update only bravo, with extras: $(cat "$FAKE/update.log")"
grep -q -- '-t bravo .local/bin/nirux update$' "$FAKE/ssh.log" || fail "update must run over ssh -t"
grep -q '== bravo: updated, now 0.12.243; relogin needed (niruwm); nothing was logged out' "$TEST/out" || { cat "$TEST/out"; fail "update result"; }
grep -q 'updated: bravo; failed: none' "$TEST/out" || fail "update summary"
! grep -qi 'terminate\|loginctl\|pkill' "$FAKE/ssh.log" || fail "update must not end sessions"
: > "$FAKE/update.log"
nirux fleet update --all > "$TEST/out" 2>&1 < /dev/null || fail "update --all failed"
[ "$(cut -d ' ' -f 1 "$FAKE/update.log" | sort -u | tr '\n' ' ')" = 'alpha bravo ' ] || fail "--all hosts: $(cat "$FAKE/update.log")"
grep -q '== alpha: updated, now 0.12.243; running session is current' "$TEST/out" || fail "alpha result"
: > "$FAKE/update.log"
nirux fleet update carol delta nowhere > "$TEST/out" 2>&1 < /dev/null || { cat "$TEST/out"; fail "skips are not failures"; }
[ ! -s "$FAKE/update.log" ] || fail "an unreachable host was updated"
grep -q 'carol: no SSH access, skipped' "$TEST/out" && grep -q 'delta: offline, skipped' "$TEST/out" &&
  grep -q 'nowhere: offline, skipped' "$TEST/out" || { cat "$TEST/out"; fail "skip messages"; }
touch "$FAKE/hosts/alpha/fail"
nirux fleet update alpha bravo > "$TEST/out" 2>&1 < /dev/null && fail "a failed host must fail the command"
grep -q '== alpha: FAILED' "$TEST/out" && grep -q 'updated: bravo; failed: alpha' "$TEST/out" || { cat "$TEST/out"; fail "failure report"; }
rm -f "$FAKE/hosts/alpha/fail"
nirux fleet update -- > /dev/null 2>&1 && fail "unknown option accepted"
nirux fleet update '-oProxyCommand=x' > /dev/null 2>&1 && fail "option-like host accepted"
# --- idle locker in NIRU-SESSIOND ----------------------------------------------
# A session whose idle locker is NIRU-SESSIOND's idle task (no niruidle
# process). Its client answers only with the session's DISPLAY and runtime
# directory, which a plain SSH login lacks: the probe takes both from NIRUWM.
# Before 0.15.12 the probe asked without them and reported "niruidle not
# running" on every such host (void3).
rm -f "$FAKE/hosts/alpha/pids.niruidle"
printf 'DISPLAY=:0\0XDG_RUNTIME_DIR=/run/user/1000\0DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus\0' > "$FAKE/proc/101/environ"
mkdir -p "$FAKE/hosts/alpha/home/.local/bin"
cat > "$FAKE/hosts/alpha/home/.local/bin/niru-sessiond" <<'SESSIOND'
#!/bin/sh
[ "$1" = status ] || exit 2
if [ "${DISPLAY:-}" = :0 ] && [ "${XDG_RUNTIME_DIR:-}" = /run/user/1000 ]; then
  printf 'niru-sessiond 0.1.1: running (pid 105)\n  session    running    up 1 h\n  idle       %s    up 1 h\n' "$(cat "$FAKE_HOST_DIR/idle-task")"
else
  echo 'not running on this display'; exit 1
fi
SESSIOND
chmod +x "$FAKE/hosts/alpha/home/.local/bin/niru-sessiond"
# (The update above moved alpha to a new generation: give it its lock screen.)
printf '#!/bin/sh\n' > "$FAKE/hosts/alpha/home/.local/share/nirux/current/bin/nirulock"
chmod +x "$FAKE/hosts/alpha/home/.local/share/nirux/current/bin/nirulock"
printf 'running\n' > "$FAKE/hosts/alpha/idle-task"
nirux fleet > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail "fleet status (sessiond idle) failed"; }
row alpha | grep -q ' ok$' || fail "idle task of NIRU-SESSIOND not found over SSH: $(row alpha)"
printf 'stopped\n' > "$FAKE/hosts/alpha/idle-task"
nirux fleet > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail "fleet status (sessiond idle stopped) failed"; }
row alpha | grep -q 'lock: niruidle not running$' || fail "a stopped idle task must be reported: $(row alpha)"
[ ! -f "$FAKE/violations" ] || fail "a remote command contained shell syntax: $(cat "$FAKE/violations")"

# --- setup -------------------------------------------------------------------
printf 'n\n' | nirux fleet setup > "$TEST/out" 2>&1 && fail "declined setup must fail"
grep -q 'copy the public key to: carol' "$TEST/out" && grep -q 'Cancelled' "$TEST/out" || { cat "$TEST/out"; fail "setup plan"; }
[ ! -f "$FAKE/copy.log" ] && [ ! -f "$HOME/.ssh/id_ed25519" ] || fail "declined setup changed something"
printf 'y\n' | nirux fleet setup > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail "setup failed"; }
grep -q 'create an ed25519 key' "$TEST/out" && [ -f "$HOME/.ssh/id_ed25519.pub" ] || fail "key not created"
grep -q -- '-t ed25519 -f' "$FAKE/keygen.log" || fail "keygen arguments"
[ "$(cat "$FAKE/copy.log")" = "-i $HOME/.ssh/id_ed25519.pub carol" ] || fail "ssh-copy-id: $(cat "$FAKE/copy.log")"
grep -q -- '-o BatchMode=yes .* carol true$' "$FAKE/ssh.log" && grep -q 'carol: key login works' "$TEST/out" || fail "setup verification"
printf 'y\n' | nirux fleet setup > "$TEST/out" 2>&1 || fail "second setup"
grep -q 'nothing to set up' "$TEST/out" || fail "setup with full access"
printf 'denied\n' > "$FAKE/hosts/golf/mode"
printf 'y\n' | nirux fleet setup golf > "$TEST/out" 2>&1 || fail "named setup"
grep -q 'use your existing key' "$TEST/out" && [ "$(wc -l < "$FAKE/keygen.log")" = 1 ] || fail "existing key reused"
[ "$(sort -u "$FAKE/tailscale.log")" = 'status --json' ] || fail "tailscale settings touched"
# --- set and pending -----------------------------------------------------------
# Fake niructl and niruscreensaver log their arguments, one per line, on the host.
fake_tools() {
  for t in niructl niruscreensaver; do
    cat > "$FAKE/hosts/$1/home/.local/bin/$t" <<TOOL
#!/bin/sh
[ ! -f "\$FAKE/hosts/$1/setfail" ] || { echo "niructl: idle.x = 5 would not load" >&2; exit 1; }
{ printf '$t'; for a; do printf ' [%s]' "\$a"; done; printf '\n'; } >> "\$FAKE/hosts/$1/set.log"
TOOL
    chmod +x "$FAKE/hosts/$1/home/.local/bin/$t"
  done
}
for h in alpha bravo carol; do fake_tools "$h"; done
printf 'denied\n' > "$FAKE/hosts/golf/mode"
setlog() { cat "$FAKE/hosts/$1/set.log" 2>/dev/null; }
nirux fleet set idle.screensaver_timeout 5 > "$TEST/out" 2>&1 < /dev/null || { cat "$TEST/out"; fail "fleet set failed"; }
for h in alpha bravo carol; do
  [ "$(setlog "$h")" = 'niructl [config] [set] [idle.screensaver_timeout] [5] [--yes]' ] || fail "$h set: $(setlog "$h")"
done
grep -q '== delta: offline; set when it is next online' "$TEST/out" || { cat "$TEST/out"; fail "delta not queued"; }
grep -q '== golf: no SSH access, skipped' "$TEST/out" || { cat "$TEST/out"; fail "golf should be skipped"; }
grep -q 'set: alpha bravo carol; waiting: delta; failed: none; skipped: golf' "$TEST/out" || { cat "$TEST/out"; fail "set summary"; }
nirux fleet pending > "$TEST/out"
grep -q 'delta *idle.screensaver_timeout = 5' "$TEST/out" || { cat "$TEST/out"; fail "pending list"; }
# A newer value for the same key replaces the waiting one; quotes survive.
nirux fleet set idle.screensaver_timeout 7 delta > /dev/null 2>&1 < /dev/null || fail "second queue"
nirux fleet set theme "it's \$HOME; \`x\`" alpha > "$TEST/out" 2>&1 < /dev/null || { cat "$TEST/out"; fail "quoted value"; }
[ "$(setlog alpha | tail -n 1)" = "niructl [config] [set] [theme] [it's \$HOME; \`x\`] [--yes]" ] || fail "quoting: $(setlog alpha | tail -n 1)"
nirux fleet set screensaver.scene ascii bravo > /dev/null 2>&1 < /dev/null || fail "screensaver key"
[ "$(setlog bravo | tail -n 1)" = 'niruscreensaver [--set] [scene] [ascii]' ] || fail "screensaver set: $(setlog bravo | tail -n 1)"
[ "$(grep -c '^delta' "$HOME/.local/share/nirux/fleet-pending")" = 1 ] &&
  grep -q '^delta	idle.screensaver_timeout	7	' "$HOME/.local/share/nirux/fleet-pending" || fail "newer value should replace the waiting one"
nirux fleet set 'idle;x' 5 > /dev/null 2>&1 && fail "bad key accepted"
nirux fleet set idle.x > /dev/null 2>&1 && fail "missing value accepted"
touch "$FAKE/hosts/carol/setfail"
nirux fleet set idle.x 5 carol > "$TEST/out" 2>&1 < /dev/null && fail "a failed set must fail the command"
grep -q '== carol: FAILED: niructl: idle.x = 5 would not load' "$TEST/out" || { cat "$TEST/out"; fail "set failure report"; }
rm -f "$FAKE/hosts/carol/setfail"
# lock.KEY: the key is replaced in lock.toml (or added above the first
# table), and a value nirulock complains about is rolled back.
cat > "$FAKE/hosts/alpha/home/.local/bin/nirulock" <<'LOCKBIN'
#!/bin/sh
f=$HOME/.config/niruui/lock.toml
grep -q '^layout = "bogus"' "$f" && { echo "nirulock: $f: layout must be ascii-cava, ascii or cava; using defaults" >&2; }
exit 0
LOCKBIN
chmod +x "$FAKE/hosts/alpha/home/.local/bin/nirulock"
L=$FAKE/hosts/alpha/home/.config/niruui/lock.toml
mkdir -p "${L%/*}"
printf '# mine\nlayout = "cava"   # old\n\n[pause_music]\nlayout = "keep"\n' > "$L"
nirux fleet set lock.layout ascii-cava alpha > "$TEST/out" 2>&1 < /dev/null || { cat "$TEST/out"; fail "lock.layout"; }
[ "$(cat "$L")" = '# mine
layout = "ascii-cava"

[pause_music]
layout = "keep"' ] || fail "lock.toml after set: $(cat "$L")"
nirux fleet set lock.layout bogus alpha > "$TEST/out" 2>&1 < /dev/null && fail "a bad lock value must fail"
grep -q 'alpha: FAILED: nirulock: .*layout must be' "$TEST/out" || { cat "$TEST/out"; fail "lock failure report"; }
grep -q '^layout = "ascii-cava"' "$L" && [ ! -f "$L.fleet-old" ] || fail "a bad lock value was not rolled back"
printf '[pause_music]\nenabled = false\n' > "$L"
nirux fleet set lock.show_hostname true alpha > /dev/null 2>&1 < /dev/null || fail "lock key added"
[ "$(head -n 1 "$L")" = 'show_hostname = true' ] || fail "new key not above the table: $(cat "$L")"
nirux fleet set lock.pause_music.enabled true alpha > /dev/null 2>&1 && fail "nested lock key accepted"
# delta comes online: the next fleet command delivers what waited.
make_host delta 0.12.243; fake_tools delta
sed 's/"delta.tail0.ts.net.", "OS": "linux", "Online": false/"delta.tail0.ts.net.", "OS": "linux", "Online": true/' "$FAKE/tailscale.json" > "$FAKE/ts.new" && mv "$FAKE/ts.new" "$FAKE/tailscale.json"
nirux fleet status > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail "status with pending"; }
[ "$(setlog delta)" = 'niructl [config] [set] [idle.screensaver_timeout] [7] [--yes]' ] || { cat "$TEST/out"; fail "pending not delivered: $(setlog delta)"; }
grep -q '== delta: idle.screensaver_timeout = 7 (waiting since it was offline)' "$TEST/out" || fail "delivery message"
[ ! -f "$HOME/.local/share/nirux/fleet-pending" ] || fail "delivered settings still waiting"
output_has 'No settings are waiting' nirux fleet pending || fail "pending after delivery"
nirux fleet set idle.x 1 delta > /dev/null 2>&1 < /dev/null || fail "set delta"
printf 'delta\tidle.y\t2\t1\n' > "$HOME/.local/share/nirux/fleet-pending"
output_has 'Cleared the waiting settings for delta' nirux fleet pending clear delta || fail "pending clear"
[ ! -f "$HOME/.local/share/nirux/fleet-pending" ] || fail "pending clear left a file"
[ ! -f "$FAKE/violations" ] || fail "a remote command contained shell syntax: $(cat "$FAKE/violations")"
nirux fleet bogus > /dev/null 2>&1 && fail "unknown fleet command accepted"
output_has 'nirux fleet update HOST' nirux fleet --help || fail "fleet help"
output_has 'nirux fleet' nirux --help || fail "usage lists fleet"
# Without a nirux-core that knows fleet, a clear message instead of nothing.
NIRUX_CORE=off nirux fleet > "$TEST/out" 2>&1 && fail "fleet without nirux-core must fail"
grep -q 'nirux fleet needs nirux-core' "$TEST/out" || { cat "$TEST/out"; fail "no clear message without nirux-core"; }
printf '#!/bin/sh\necho 1\n' > "$TEST/old-core"; chmod +x "$TEST/old-core"
NIRUX_CORE=$TEST/old-core nirux fleet > "$TEST/out" 2>&1 && fail "fleet with an old nirux-core must fail"
grep -q 'missing or too old' "$TEST/out" || { cat "$TEST/out"; fail "no clear message with an old nirux-core"; }
echo 'fleet: OK'
