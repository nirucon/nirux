#!/bin/sh
# NIRUCHESS's post hook: with ufw on, LAN games are allowed from the local
# network only (IPv6 ranges when ufw has IPv6); with ufw off, or in the
# nightly update, nothing runs as root. Offline, with a fake ufw.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_LIBRARY=1
mkdir -p "$HOME" "$TEST/bin" "$NIRUX_SYSTEM_ROOT/etc/ufw" "$NIRUX_SYSTEM_ROOT/etc/default"
# shellcheck disable=SC1091
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
LOG=$TEST/ufw.log
printf '#!/bin/sh\necho "$*" >> %s\n' "$LOG" > "$TEST/bin/ufw"
chmod 755 "$TEST/bin/ufw"
PATH=$TEST/bin:$PATH
as_root() { "$@"; }
export NIRUX_AUTO=0

# ufw off: nothing.
echo 'ENABLED=no' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
app_post_niruchess >/dev/null
[ ! -e "$LOG" ] || fail 'ufw ran while the firewall is off'

# ufw on, IPv4 only: four networks, TCP 7464 and UDP 7465 each.
echo 'ENABLED=yes' > "$NIRUX_SYSTEM_ROOT/etc/ufw/ufw.conf"
echo 'IPV6=no' > "$NIRUX_SYSTEM_ROOT/etc/default/ufw"
out=$(app_post_niruchess)
case "$out" in *'allowed through the firewall'*) ;; *) fail "no confirmation: $out" ;; esac
[ "$(wc -l < "$LOG")" = 8 ] || fail "expected 8 rules, got $(wc -l < "$LOG")"
grep -qx 'allow in proto tcp from 192.168.0.0/16 to any port 7464 comment NIRUCHESS' "$LOG" || fail 'no TCP rule for 192.168/16'
grep -qx 'allow in proto udp from 10.0.0.0/8 to any port 7465 comment NIRUCHESS' "$LOG" || fail 'no UDP rule for 10/8'
grep -v 'from \(10\.0\.0\.0/8\|172\.16\.0\.0/12\|192\.168\.0\.0/16\|169\.254\.0\.0/16\) ' "$LOG" && fail 'a rule for a network that is not local'
grep -q 'fc00::/7' "$LOG" && fail 'an IPv6 rule without IPv6 in ufw'

# With IPv6: the unique local and link-local ranges too.
rm -f "$LOG"
echo 'IPV6=yes' > "$NIRUX_SYSTEM_ROOT/etc/default/ufw"
app_post_niruchess >/dev/null
[ "$(wc -l < "$LOG")" = 12 ] || fail "expected 12 rules with IPv6, got $(wc -l < "$LOG")"
grep -qx 'allow in proto tcp from fe80::/10 to any port 7464 comment NIRUCHESS' "$LOG" || fail 'no IPv6 link-local rule'

# The nightly update never asks for root.
rm -f "$LOG"
export NIRUX_AUTO=1
out=$(app_post_niruchess)
[ ! -e "$LOG" ] || fail 'ufw ran in the nightly update'
case "$out" in *'nirux extras install niruchess'*) ;; *) fail "no hint in the nightly update: $out" ;; esac

# A failing ufw is reported, not fatal.
export NIRUX_AUTO=0
printf '#!/bin/sh\nexit 1\n' > "$TEST/bin/ufw"
out=$(app_post_niruchess) || fail 'the hook failed'
case "$out" in *'could not add'*) ;; *) fail "no warning when ufw fails: $out" ;; esac

# The app spec names the hook, and apps_post runs it.
app_spec_builtin niruchess | grep -qx 'post niruchess' || fail 'app spec has no post niruchess'
grep -q 'reapertheme|niruchess|nirutank|nirunanok2|niruvault)' "$SOURCE/nirux" || fail 'apps_post does not run the niruchess hook'
echo 'niruchess-firewall: ok'
