#!/bin/sh
# LocalSend in NIRU Share: with LocalSend on and ufw on, TCP and UDP 53317
# are allowed from the local network only; with LocalSend off, ufw off, or
# in the nightly update, nothing runs as root. Offline, with a fake ufw.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_LIBRARY=1
unset XDG_CONFIG_HOME
mkdir -p "$HOME/.config/nirushare" "$TEST/bin" "$NIRUX_SYSTEM_ROOT/etc/ufw" "$NIRUX_SYSTEM_ROOT/etc/default"
# shellcheck disable=SC1091
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
LOG=$TEST/ufw.log
printf '#!/bin/sh\necho "$*" >> %s\n' "$LOG" > "$TEST/bin/ufw"
chmod 755 "$TEST/bin/ufw"
PATH=$TEST/bin:$PATH
as_root() { "$@"; }
export NIRUX_AUTO=0 NIRUX_LOCALSEND_STOCK=no
CONF=$HOME/.config/nirushare/localsend.toml
echo 'ENABLED=yes' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
echo 'IPV6=no' > "$NIRUX_SYSTEM_ROOT/etc/default/ufw"

# LocalSend off (no file, enabled = false, commented out): nothing.
share_localsend_ports >/dev/null
printf 'enabled = false\n' > "$CONF"; share_localsend_ports >/dev/null
printf '# enabled = true\n' > "$CONF"; share_localsend_ports >/dev/null
[ ! -e "$LOG" ] || fail 'ufw ran while LocalSend is off'

# LocalSend on, ufw off: nothing.
printf 'alias = "x"\nenabled = true # on\n' > "$CONF"
echo 'ENABLED=no' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
share_localsend_ports >/dev/null
[ ! -e "$LOG" ] || fail 'ufw ran while the firewall is off'

# LocalSend on, ufw on, IPv4: four networks, TCP and UDP 53317 each.
echo 'ENABLED=yes' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
out=$(share_localsend_ports)
case "$out" in *'phones with LocalSend allowed through the firewall'*) ;; *) fail "no confirmation: $out" ;; esac
[ "$(wc -l < "$LOG")" = 8 ] || fail "expected 8 rules, got $(wc -l < "$LOG")"
grep -qx 'allow in proto tcp from 192.168.0.0/16 to any port 53317 comment LocalSend' "$LOG" || fail 'no TCP rule for 192.168/16'
grep -qx 'allow in proto udp from 10.0.0.0/8 to any port 53317 comment LocalSend' "$LOG" || fail 'no UDP rule for 10/8'
grep -v 'from \(10\.0\.0\.0/8\|172\.16\.0\.0/12\|192\.168\.0\.0/16\|169\.254\.0\.0/16\) ' "$LOG" && fail 'a rule for a network that is not local'

# With IPv6: the unique local and link-local ranges too.
rm -f "$LOG"
echo 'IPV6=yes' > "$NIRUX_SYSTEM_ROOT/etc/default/ufw"
share_localsend_ports >/dev/null
[ "$(wc -l < "$LOG")" = 12 ] || fail "expected 12 rules with IPv6, got $(wc -l < "$LOG")"

# The nightly update never asks for root; it names nirux update.
rm -f "$LOG"
export NIRUX_AUTO=1
out=$(share_localsend_ports)
[ ! -e "$LOG" ] || fail 'ufw ran in the nightly update'
case "$out" in *'run nirux update once'*) ;; *) fail "no hint in the nightly update: $out" ;; esac

# A failing ufw is reported, not fatal.
export NIRUX_AUTO=0
printf '#!/bin/sh\nexit 1\n' > "$TEST/bin/ufw"
out=$(share_localsend_ports) || fail 'the hook failed'
case "$out" in *'could not add'*'phones with LocalSend need TCP 53317'*) ;; *) fail "no warning when ufw fails: $out" ;; esac

# The games keep their own wording.
printf '#!/bin/sh\necho "$*" >> %s\n' "$LOG" > "$TEST/bin/ufw"
out=$(app_post_nirutank)
case "$out" in *'NIRUTANK: network games allowed'*) ;; *) fail "the games' message changed: $out" ;; esac

# 0.15.96: the stock LocalSend app (NIRU Share's LocalSend off) gets the
# same rules, from NIRUX's own install too.
printf 'enabled = false\n' > "$CONF"
rm -f "$LOG"
out=$(NIRUX_LOCALSEND_STOCK=yes share_localsend_ports)
case "$out" in *'phones with LocalSend allowed through the firewall'*) ;; *) fail "stock app: $out" ;; esac
[ "$(wc -l < "$LOG")" = 12 ] || fail "stock app: expected 12 rules, got $(wc -l < "$LOG")"
grep -qx 'allow in proto udp from 192.168.0.0/16 to any port 53317 comment LocalSend' "$LOG" || fail 'stock app: no UDP rule'
rm -f "$LOG"
mkdir -p "$STATE/localsend/current"
printf '#!/bin/sh\n' > "$STATE/localsend/current/localsend_app"; chmod 755 "$STATE/localsend/current/localsend_app"
NIRUX_LOCALSEND_STOCK='' share_localsend_ports >/dev/null
[ -s "$LOG" ] || fail "NIRUX's own LocalSend install opened nothing"
rm -rf "$STATE/localsend" "$LOG"
echo 'PASS: the stock LocalSend app opens the port too'

# nirux doctor: LocalSend runs, ufw is on, no rule for 53317.
export NIRUX_LOCALSEND_LISTEN=yes NIRUX_LOCALSEND_RULES=$TEST/rules
printf '### tuple ### allow tcp 22 0.0.0.0/0 any 0.0.0.0/0 in\n-A ufw-user-input -p tcp --dport 22 -j ACCEPT\n' > "$TEST/rules"
if out=$(localsend_port_doctor); then fail "a closed port passed: $out"; fi
case "$out" in *'firewall blocks port 53317'*'run nirux update once'*) ;; *) fail "closed port words: $out" ;; esac
printf -- '-A ufw-user-input -p udp --dport 53317 -s 192.168.0.0/16 -j ACCEPT\n' >> "$TEST/rules"
out=$(localsend_port_doctor) || fail "an open port failed: $out"
case "$out" in *'53317 allowed'*) ;; *) fail "open port words: $out" ;; esac
printf '53317/tcp                  ALLOW       192.168.0.0/16             # LocalSend\n' > "$TEST/rules"
localsend_port_doctor >/dev/null || fail 'ufw status output was not read'
NIRUX_LOCALSEND_LISTEN=no localsend_port_doctor > "$TEST/o" || fail 'LocalSend not running failed'
[ ! -s "$TEST/o" ] || fail "LocalSend not running said: $(cat "$TEST/o")"
echo 'ENABLED=no' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
printf 'x\n' > "$TEST/rules"
localsend_port_doctor >/dev/null || fail 'the doctor failed with the firewall off'
grep -q '  localsend_port_doctor || result=1' "$SOURCE/nirux" || fail 'nirux doctor does not check the port'
echo 'PASS: nirux doctor finds a closed LocalSend port'

# Install and update run it.
grep -q '^  share_localsend_ports || :$' "$SOURCE/nirux" || fail 'apply does not run share_localsend_ports'
echo 'localsend-firewall: ok'
