#!/bin/sh
# shellcheck disable=SC2034 # variables are read by the sourced nirux functions
# NIRUX 0.15.63: a home media server in ~/.config/nirux/media.toml ([media]
# server) becomes a read-only NFSv4 automount (systemd units marked as
# NIRUX's, or an autofs direct map on runit), installed once and left alone
# while it matches; a new mount point replaces the old units, an empty server
# removes everything NIRUX set up, bad values change nothing, and the nightly
# update only asks for missing packages. Offline: systemctl, sv and the NFS
# client are fakes in a test system root.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state NIRUX_LIBRARY=1
export NIRUX_SYSTEM_SNAPSHOT=0 NIRUX_TEST_SV=$TEST/bin/sv NIRUX_MEDIA_PROBE=0
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin" "$TEST/work"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
WORK=$TEST/work
OS=debian
NIRUX_AUTO=0
PATH=$TEST/bin:$PATH
SYS=$NIRUX_SYSTEM_ROOT
UNITS=$SYS/etc/systemd/system
CONF=$XDG_CONFIG_HOME/nirux/media.toml
for f in systemctl sv; do
  printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\nexit 0\n' "$f" "$TEST" > "$TEST/bin/$f"
  chmod 755 "$TEST/bin/$f"
done
calls() { cat "$TEST/calls" 2>/dev/null || :; }
reset_calls() { rm -f "$TEST/calls"; }
machine() {
  rm -rf "${SYS:?}" "$TEST/calls" "$XDG_CONFIG_HOME/nirux" "${STATE:?}/media" "${PENDING_SYSTEM:?}" "${WANTED_PACKAGES:?}"
  mkdir -p "$SYS/usr/sbin" "$UNITS" "$XDG_CONFIG_HOME/nirux"
  printf '#!/bin/sh\n' > "$SYS/usr/sbin/mount.nfs4"
  chmod 755 "$SYS/usr/sbin/mount.nfs4"
  NIRUX_MEDIA_INIT=${1:-systemd}
  export NIRUX_MEDIA_INIT
}
conf() { { echo '[media]'; printf '%s\n' "$@"; } > "$CONF"; }

# 1. Defaults and checks.
machine
[ "$(media_mount nifelheim)" = /mnt/nifelheim ] || fail "default mount: $(media_mount nifelheim)"
[ "$(media_mount nifelheim.tail1234.ts.net)" = /mnt/nifelheim ] || fail 'mount of a full name'
[ "$(media_mount 192.168.50.194)" = /mnt/media ] || fail 'mount of an address'
[ "$(media_unit /mnt/nifelheim)" = mnt-nifelheim ] || fail "unit: $(media_unit /mnt/nifelheim)"
[ "$(media_unit /mnt/home-media)" = 'mnt-home\x2dmedia' ] || fail "unit with a dash: $(media_unit /mnt/home-media)"
media_server_ok 'a;b' && fail 'a;b accepted as server'
media_server_ok '-o' && fail '-o accepted as server'
media_server_ok 'fd7a:115c::5' || fail 'IPv6 address refused'
[ "$(media_what fd7a:115c::5)" = '[fd7a:115c::5]:/' ] || fail 'IPv6 in brackets'
media_mount_ok /etc/x && fail '/etc accepted as mount'
media_mount_ok '/mnt/../etc' && fail '.. accepted in mount'
media_mount_ok '/mnt/a b' && fail 'space accepted in mount'
conf 'server = "nifelheim"' 'music = ["music", "mp3"]'
[ "$(media_list music | tr '\n' ' ')" = 'music mp3 ' ] || fail "music list: $(media_list music)"
[ "$(media_list photos)" = photos ] || fail 'photos default'

# 2. No server: nothing at all.
machine
out=$(media_apply)
[ -z "$out" ] || fail "no server said: $out"
[ -z "$(ls "$UNITS")" ] || fail 'units without a server'
[ -z "$(calls)" ] || fail "no server ran: $(calls)"

# 3. A server: both units, the automount enabled; a second run changes nothing.
machine
conf 'server = "nifelheim"'
out=$(media_apply)
printf '%s\n' "$out" | grep -q 'nifelheim:/ at /mnt/nifelheim' || fail "no report: $out"
grep -qx 'What=nifelheim:/' "$UNITS/mnt-nifelheim.mount" || fail 'What='
grep -qx 'Where=/mnt/nifelheim' "$UNITS/mnt-nifelheim.mount" || fail 'Where='
grep -qx 'Type=nfs4' "$UNITS/mnt-nifelheim.mount" || fail 'Type='
grep -q '^Options=ro,soft,' "$UNITS/mnt-nifelheim.mount" || fail 'Options= not ro,soft'
grep -qx 'DefaultDependencies=no' "$UNITS/mnt-nifelheim.mount" || fail 'the mount waits for the network'
grep -qx 'TimeoutIdleSec=600' "$UNITS/mnt-nifelheim.automount" || fail 'idle timeout'
calls | grep -q 'enable --now mnt-nifelheim.automount' || fail "not enabled: $(calls)"
reset_calls
before=$(cat "$UNITS"/*)
out=$(media_apply)
[ -z "$out" ] || fail "second run said: $out"
[ "$(cat "$UNITS"/*)" = "$before" ] || fail 'second run changed the units'
calls | grep -q 'daemon-reload' && fail 'second run reloaded systemd'

# 4. Another mount point: the old units go.
conf 'server = "nifelheim"' 'mount = "/mnt/home-media"'
reset_calls
media_apply > /dev/null
[ ! -e "$UNITS/mnt-nifelheim.mount" ] || fail 'old mount unit kept'
[ ! -e "$UNITS/mnt-nifelheim.automount" ] || fail 'old automount unit kept'
[ -f "$UNITS/mnt-home\\x2dmedia.automount" ] || fail "new units: $(ls "$UNITS")"
calls | grep -q 'disable --now mnt-nifelheim.automount' || fail "old automount not disabled: $(calls)"

# 5. A unit that is not NIRUX's is never touched; bad values change nothing.
printf '[Mount]\nWhere=/mnt/other\n' > "$UNITS/mnt-other.mount"
conf 'server = "evil;rm"'
out=$(media_apply 2>&1)
printf '%s\n' "$out" | grep -q 'is not a host name' || fail "bad server: $out"
[ -f "$UNITS/mnt-home\\x2dmedia.mount" ] || fail 'bad server removed the units'
conf 'server = "nifelheim"' 'mount = "/etc/nifel"'
out=$(media_apply 2>&1)
printf '%s\n' "$out" | grep -q 'must be a plain path' || fail "bad mount: $out"

# 6. Off: NIRUX's units go, others stay.
conf 'server = ""'
out=$(media_apply)
printf '%s\n' "$out" | grep -q "mount removed" || fail "off said: $out"
[ "$(ls "$UNITS")" = mnt-other.mount ] || fail "after off: $(ls "$UNITS")"

# 7. The nightly update without the NFS client: asks for the package, no units.
machine
rm -f "$SYS/usr/sbin/mount.nfs4"
conf 'server = "nifelheim"'
NIRUX_AUTO=1
media_apply > /dev/null
NIRUX_AUTO=0
grep -qx nfs-common "$WANTED_PACKAGES" || fail 'nfs-common not wanted'
[ -z "$(ls "$UNITS")" ] || fail 'units without the NFS client'

# 8. runit (Void): autofs direct map, master entry, the service linked once.
machine runit
OS=void
mkdir -p "$SYS/etc/autofs" "$SYS/usr/bin"
printf '#!/bin/sh\n' > "$SYS/usr/bin/automount"; chmod 755 "$SYS/usr/bin/automount"
printf '/misc\t/etc/autofs/auto.misc\n' > "$SYS/etc/autofs/auto.master"
conf 'server = "nifelheim"'
media_apply > /dev/null
grep -qx '/mnt/nifelheim -fstype=nfs4,ro,soft,[^ ]* nifelheim:/' "$SYS/etc/autofs/auto.nirux-media" ||
  grep -q '^/mnt/nifelheim -fstype=nfs4,ro,soft,.* nifelheim:/$' "$SYS/etc/autofs/auto.nirux-media" || fail "map: $(cat "$SYS/etc/autofs/auto.nirux-media")"
grep -qx '/- /etc/autofs/auto.nirux-media --timeout=600' "$SYS/etc/autofs/auto.master" || fail 'master entry'
grep -q '^/misc' "$SYS/etc/autofs/auto.master" || fail 'master lost its own line'
[ "$(readlink "$SYS/var/service/autofs")" = /etc/sv/autofs ] || fail 'autofs service not linked'
before=$(cat "$SYS/etc/autofs/auto.master" "$SYS/etc/autofs/auto.nirux-media")
media_apply > /dev/null
[ "$(cat "$SYS/etc/autofs/auto.master" "$SYS/etc/autofs/auto.nirux-media")" = "$before" ] || fail 'second runit run changed files'
[ "$(grep -c 'auto.nirux-media' "$SYS/etc/autofs/auto.master")" = 1 ] || fail 'master entry twice'
conf 'server = ""'
media_apply > /dev/null
[ ! -e "$SYS/etc/autofs/auto.nirux-media" ] || fail 'map kept after off'
[ "$(cat "$SYS/etc/autofs/auto.master")" = "$(printf '/misc\t/etc/autofs/auto.misc')" ] || fail "master after off: $(cat "$SYS/etc/autofs/auto.master")"
[ ! -L "$SYS/var/service/autofs" ] || fail 'autofs service NIRUX linked is still linked'
OS=debian

# 9. nirux media set: writes the file (keeping other keys) and applies.
machine
printf '[media]\nmusic = ["music", "mp3"]\n' > "$CONF"
out=$(media_command set nifelheim 2>&1)
grep -qx 'server = "nifelheim"' "$CONF" || fail "set did not write the server: $(cat "$CONF")"
grep -qx 'music = \["music", "mp3"\]' "$CONF" || fail 'set lost the music key'
[ -f "$UNITS/mnt-nifelheim.automount" ] || fail "set did not apply: $out"
(media_command set 'a b') 2>/dev/null && fail 'set accepted a bad server'
out=$(media_command off 2>&1)
grep -qx 'server = ""' "$CONF" || fail 'off did not clear the server'
[ ! -e "$UNITS/mnt-nifelheim.automount" ] || fail 'off kept the units'
rm -f "$CONF"
media_command set 192.168.50.194 --mount /mnt/nifelheim > /dev/null 2>&1
grep -qx 'mount = "/mnt/nifelheim"' "$CONF" || fail 'set --mount'
[ -f "$UNITS/mnt-nifelheim.mount" ] && grep -qx 'What=192.168.50.194:/' "$UNITS/mnt-nifelheim.mount" || fail 'address server'

# 10. Status reads /proc/mounts and never touches the mount point.
NIRUX_PROC_MOUNTS=$TEST/mounts
printf '192.168.50.194:/ /mnt/nifelheim nfs4 ro 0 0\n' > "$TEST/mounts"
media_mounted /mnt/nifelheim || fail 'mounted not seen'
media_mounted /mnt/other && fail 'other seen as mounted'
echo 'media: ok'
