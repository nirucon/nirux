#!/bin/sh
# nirux wake: Wake-on-LAN through the relay. The relay (ssh), the host check,
# sleep, ethtool and sudo are stubs: no packet is sent, no wake list or card
# is changed. Offline.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none NIRUX_WAKE_SYS=$TEST/sys
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
PATH=$TEST/bin:$PATH
# The relay's list and what was asked of it.
cat > "$TEST/wake-hosts" <<'LIST'
# Wake-on-LAN targets on the home LAN (used by /usr/local/bin/wake)
# name  MAC
othala  bc:e9:2f:a4:60:06
urdr    48:9e:bd:a4:b3:17
LIST
: > "$TEST/relay.log"
wake_ssh() {
  printf '%s\n' "$*" >> "$TEST/relay.log"
  case "$*" in
    "cat /etc/wake-hosts") [ -f "$TEST/relay-down" ] && return 255; cat "$TEST/wake-hosts" ;;
    "wake "*) [ -f "$TEST/relay-down" ] && return 255; return 0 ;;
    *) return 1 ;;
  esac
}
# A host answers once it is in $TEST/up (after "boots" checks).
wake_host_up() {
  [ -f "$TEST/up-$1" ] || return 1
  n=$(cat "$TEST/up-$1"); [ "$n" -le 0 ] && return 0
  echo $((n - 1)) > "$TEST/up-$1"; return 1
}
sleep() { :; }

# Awake already: says so, sends nothing.
echo 0 > "$TEST/up-othala"
out=$(wake_command othala) || fail "awake host failed: $out"
[ "$out" = 'othala is awake already' ] || fail "awake: $out"
! grep -q '^wake ' "$TEST/relay.log" || fail 'a packet was sent to an awake host'
# Asleep: the packet goes through the relay, then it answers.
echo 3 > "$TEST/up-othala"
out=$(wake_command othala) || fail "waking failed: $out"
grep -qx 'wake othala' "$TEST/relay.log" || fail "the relay was not asked: $(cat "$TEST/relay.log")"
printf '%s\n' "$out" | grep -qF 'othala: Wake-on-LAN sent through nifelheim; waiting up to 120 s' || fail "progress: $out"
printf '%s\n' "$out" | grep -qF 'othala is awake (after 9 s)' || fail "result: $out"
# A long name is the short one in the list.
echo 1 > "$TEST/up-urdr.tail1234.ts.net"
out=$(wake_command urdr.tail1234.ts.net) || fail "a long name: $out"
grep -qx 'wake urdr' "$TEST/relay.log" || fail 'the short name was not sent'
# It never answers: the timeout, BIOS advice, exit 1.
rm -f "$TEST/up-urdr"
if out=$(wake_command urdr --timeout 30 2>&1); then fail "no answer passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'urdr did not answer within 30 s' || fail "timeout: $out"
printf '%s\n' "$out" | grep -qF 'still waiting for urdr (15 s)' || fail "no progress line: $out"
printf '%s\n' "$out" | grep -qF 'ErP' || fail "no BIOS advice: $out"
# niruxwork is never woken.
: > "$TEST/relay.log"
if out=$(wake_command niruxwork 2>&1); then fail 'niruxwork was woken'; fi
printf '%s\n' "$out" | grep -qF 'niruxwork is never woken by nirux wake' || fail "niruxwork: $out"
[ ! -s "$TEST/relay.log" ] || fail 'the relay was asked about niruxwork'
# Not in the list: one line on why, and what to run.
if out=$(wake_command void3 2>&1); then fail 'a host not in the list was woken'; fi
printf '%s\n' "$out" | grep -qF "void3 is not in nifelheim's wake list (a laptop on WiFi only, no Wake-on-LAN set up, or not on the home LAN); run nirux wake --setup on void3" || fail "not listed: $out"
! grep -q '^wake void3' "$TEST/relay.log" || fail 'a packet for a host not in the list'
# The relay is down.
touch "$TEST/relay-down"; rm -f "$TEST/up-othala"
if out=$(wake_command othala 2>&1); then fail 'a down relay passed'; fi
printf '%s\n' "$out" | grep -qF 'cannot reach nifelheim' || fail "relay down: $out"
if (wake_list_command >/dev/null 2>&1); then fail 'the list passed without a relay'; fi
rm -f "$TEST/relay-down"
# Bad names and options.
! (wake_command -- 2>/dev/null) || fail 'an option was taken for a host'
! (wake_command 'a;b' 2>/dev/null) || fail 'a bad host name was accepted'
! (wake_command othala --timeout soon 2>/dev/null) || fail 'a bad timeout was accepted'
! (wake_command othala urdr 2>/dev/null) || fail 'two hosts at once'
# The list.
out=$(wake_command --list)
printf '%s\n' "$out" | grep -qF 'Machines nifelheim can wake' || fail "list: $out"
printf '%s\n' "$out" | grep -qE '^  othala +bc:e9:2f:a4:60:06$' || fail "list: $out"
! printf '%s\n' "$out" | grep -q '#' || fail "the list shows comments: $out"
wake_command --help | grep -qF 'nirux wake --setup' || fail 'help'
echo 'PASS: nirux wake wakes through the relay, waits, and refuses what it cannot wake'

# The relay's list: the machine's line is added or replaced, the rest kept.
# ssh is a stub that runs the remote command here, on a copy of the list.
cp "$TEST/wake-hosts" "$TEST/list"
cat > "$TEST/bin/ssh" <<SSH
#!/bin/sh
for a; do cmd=\$a; done
cat > /dev/null
cmd=\${cmd#"sudo -S -p '' "}
cmd=\${cmd#"sudo "}
cmd=\$(printf '%s' "\$cmd" | sed "s|/etc/wake-hosts|$TEST/list|")
eval "\$cmd"
SSH
chmod 755 "$TEST/bin/ssh"
mkdir -p "$HOME/.config/nirux-rollout"; echo secret > "$HOME/.config/nirux-rollout/sudo"
wake_register studio aa:bb:cc:00:00:04 < /dev/null || fail 'register failed'
wake_register othala bc:e9:2f:a4:60:07 < /dev/null || fail 'register again failed'
[ "$(grep -c . "$TEST/list")" = 5 ] || fail "list: $(cat "$TEST/list")"
grep -qx 'studio  aa:bb:cc:00:00:04' "$TEST/list" || fail "added: $(cat "$TEST/list")"
grep -qx 'othala  bc:e9:2f:a4:60:07' "$TEST/list" || fail "replaced: $(cat "$TEST/list")"
grep -q '^urdr ' "$TEST/list" && grep -q '^# name' "$TEST/list" || fail "kept: $(cat "$TEST/list")"
echo 'PASS: the wake list on the relay gets the machine, the rest is kept'

# --setup: the wired card (not Wi-Fi, not a bridge or a VPN), Wake-on-LAN on,
# a udev rule that keeps it, the relay's list, the BIOS reminders.
net() { # NAME MAC TYPE CARRIER [wireless|virtual]
  d=$NIRUX_WAKE_SYS/class/net/$1; mkdir -p "$d"
  printf '%s\n' "$2" > "$d/address"; printf '%s\n' "$3" > "$d/type"; printf '%s\n' "$4" > "$d/carrier"
  case "${5:-}" in wireless) mkdir -p "$d/wireless" "$d/device" ;; virtual) ;; *) mkdir -p "$d/device" ;; esac
}
net lo 00:00:00:00:00:00 772 1 virtual
net wlp2s0 aa:bb:cc:00:00:01 1 1 wireless
net br0 aa:bb:cc:00:00:02 1 1 virtual
net tailscale0 '' 65534 1 virtual
net enp3s0 aa:bb:cc:00:00:04 1 0
net enp4s0 aa:bb:cc:00:00:05 1 1
[ "$(wake_wired_nic)" = 'enp4s0 aa:bb:cc:00:00:05' ] || fail "wired card with a cable: $(wake_wired_nic)"
rm -rf "$NIRUX_WAKE_SYS/class/net/enp4s0"
[ "$(wake_wired_nic)" = 'enp3s0 aa:bb:cc:00:00:04' ] || fail "wired card without a cable: $(wake_wired_nic)"
cat > "$TEST/bin/ethtool" <<'ETH'
#!/bin/sh
echo "ethtool $*" >> "$NIRUX_TEST_LOG"
case "$*" in
  *' -s '*|'-s '*) exit 0 ;;
  *) printf 'Settings for %s:\n\tSupports Wake-on: pumbg\n\tWake-on: d\n' "$1" ;;
esac
ETH
chmod 755 "$TEST/bin/ethtool"
export NIRUX_TEST_LOG=$TEST/ethtool.log NIRUX_TEST_AS_ROOT=1
hostname() { echo Studio; }
wake_register() { echo "register $*" >> "$TEST/relay.log"; }
out=$(wake_command --setup) || fail "setup failed: $out"
grep -qF "ethtool -s enp3s0 wol g" "$NIRUX_TEST_LOG" || fail "Wake-on-LAN was not turned on: $(cat "$NIRUX_TEST_LOG")"
rule=$NIRUX_SYSTEM_ROOT$WAKE_RULE
grep -qF 'ACTION=="add", SUBSYSTEM=="net", ATTR{address}=="aa:bb:cc:00:00:04", RUN+="'"$TEST/bin/ethtool"' -s $name wol g"' "$rule" || fail "rule: $(cat "$rule" 2>&1)"
grep -qx "# NIRUX owner: $NIRUX_PREFIX" "$rule" || fail 'the rule is not owned'
grep -qx 'register studio aa:bb:cc:00:00:04' "$TEST/relay.log" || fail "not registered: $(cat "$TEST/relay.log")"
for want in 'wired card: enp3s0 (aa:bb:cc:00:00:04)' 'Wake on LAN' 'ErP' 'nirux wake studio'; do
  printf '%s\n' "$out" | grep -qF "$want" || fail "setup: no '$want' in: $out"
done
# A card without magic packets is refused; no wired card at all is refused.
printf '#!/bin/sh\nprintf "\\tSupports Wake-on: d\\n"\n' > "$TEST/bin/ethtool"
if out=$(wake_command --setup 2>&1); then fail "no magic packet support passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'does not support Wake-on-LAN magic packets' || fail "no support: $out"
rm -rf "$NIRUX_WAKE_SYS/class/net/enp3s0"
if out=$(wake_command --setup 2>&1); then fail "WiFi only passed: $out"; fi
printf '%s\n' "$out" | grep -qF 'no wired network card here' || fail "WiFi only: $out"
echo 'PASS: nirux wake --setup turns Wake-on-LAN on, keeps it and registers the machine'

