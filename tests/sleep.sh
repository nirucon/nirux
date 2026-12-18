#!/bin/sh
# nirux sleep against fake ssh and tailscale (hermetic): which machines are
# listed, the table, --dry-run, --idle, named hosts, busy and blocked hosts,
# --force, this machine refused, no terminal without --yes, the check that a
# machine left Tailscale, and fish-safe remote command lines. Each fake host's
# nirux answers `sleep --here` from files; the busy check itself is tested in
# core/src/sleep.rs.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
CORE=${NIRUX_CORE:-}
[ -n "$CORE" ] && [ -x "$CORE" ] || { echo 'sleep: skipped (set NIRUX_CORE to a built nirux-core)'; exit 0; }
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
FAKE=$TEST/fake
mkdir -p "$TEST/bin" "$FAKE/hosts"
export FAKE
fail() { printf 'FAIL: %s\n' "$1" >&2; [ ! -f "$TEST/output" ] || cat "$TEST/output" >&2; exit 1; }

# ssh: HOST is a directory under $FAKE/hosts; "denied" refuses the key, an
# asleep host times out. The command must hold no shell syntax (fish).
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
[ ! -f "$d/asleep" ] || { echo "ssh: connect to host $host port 22: Connection timed out" >&2; exit 255; }
[ "$(cat "$d/mode" 2>/dev/null)" != denied ] || { echo "$host: Permission denied (publickey)." >&2; exit 255; }
cd "$d/home" || exit 255
HOME=$d/home FAKE_HOST_DIR=$d exec "$@"
SSH
# tailscale: the peers in $FAKE/peers ("NAME OS ONLINE"); a host that went to
# sleep (its "asleep" file) is offline.
cat > "$TEST/bin/tailscale" <<'TS'
#!/bin/sh
[ "$*" = 'status --json' ] || exit 1
printf '{"BackendState": "Running", "Self": {"HostName": "ygg", "DNSName": "ygg.tail0.ts.net.", "OS": "linux"}, "Peer": {'
sep=
while read -r name os online; do
  [ ! -f "$FAKE/hosts/$name/asleep" ] || online=false
  printf '%s"k-%s": {"HostName": "%s", "DNSName": "%s.tail0.ts.net.", "OS": "%s", "Online": %s}' "$sep" "$name" "$name" "$name" "$os" "$online"
  sep=,
done < "$FAKE/peers"
printf '}}\n'
TS
chmod +x "$TEST/bin/"*
mkdir -p "$TEST/sys"
for dir in /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin; do
  [ -d "$dir" ] || continue
  ln -s "$dir"/* "$TEST/sys/" 2>/dev/null || :
done
rm -f "$TEST/sys/"niru* "$TEST/sys/"nplay* "$TEST/sys/tailscale" "$TEST/sys/ssh"
for v in $(env | sed -n 's/^\(NIRUX_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
export NIRUX_CORE="$CORE" NIRUX_SLEEP_WAIT=3 NIRUX_SLEEP_POLL=1
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME DISPLAY XAUTHORITY DBUS_SESSION_BUS_ADDRESS SSH_AUTH_SOCK
export PATH="$TEST/bin:$TEST/sys" HOME="$TEST/home" XDG_RUNTIME_DIR="$TEST/run" LC_ALL=C TZ=UTC
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
nirux() { sh "$SOURCE/nirux" "$@" < /dev/null; }

# HOST VERSION CHECK-LINES: a NIRUX machine whose `nirux sleep --here --check`
# prints CHECK-LINES (empty: an old NIRUX without the command). Without
# --check it prints them plus result=, from the file "result" (default
# started); "started" also makes it fall asleep unless the file "insomnia"
# is there.
make_host() {
  d=$FAKE/hosts/$1
  mkdir -p "$d/home/.local/bin"
  printf '%s' "$3" > "$d/check"
  cat > "$d/home/.local/bin/nirux" <<NIRUX
#!/bin/sh
VERSION=$2
d=\$FAKE_HOST_DIR
printf '%s\n' "\$*" >> "\$d/nirux.log"
[ "\$1 \$2" = 'sleep --here' ] && [ -s "\$d/check" ] || { echo 'nirux: unknown command: sleep' >&2; exit 1; }
cat "\$d/check"
[ "\${3:-}" != --check ] || exit 0
r=\$(cat "\$d/result" 2>/dev/null || echo started)
case "\$r \$*" in "busy "*--force*) r=started ;; esac
echo "result=\$r"
[ "\$r" != started ] || [ -f "\$d/insomnia" ] || : > "\$d/asleep"
NIRUX
  chmod +x "$d/home/.local/bin/nirux"
}
free='sleep=1
session=1
idle=9000
can=yes
method=suspend
'
# alpha has open SSH sessions: a note for --verbose, never busy.
make_host alpha 0.15.42 "${free}ssh=niru from 100.1.2.3
"
make_host bravo 0.15.42 "sleep=1
session=1
idle=60
busy=in use (input 1 min ago)
busy=cargo running
can=yes
method=suspend
"
make_host charlie 0.15.41 ''
mkdir -p "$FAKE/hosts/delta/home"
make_host echo 0.15.42 "$free"
printf 'denied\n' > "$FAKE/hosts/echo/mode"
make_host foxtrot 0.15.42 "sleep=1
session=0
can=challenge
method=suspend
"
make_host golf 0.15.42 "sleep=1
session=1
idle=4000
block=Backup blocks sleep: Copying
can=yes
method=suspend
"
make_host hotel 0.15.42 "$free"
# india is a control host (nirux control install): its nirux steers the
# fleet but has no desktop to put to sleep; the probe sees no NIRUX there.
make_host india 0.15.44 "$free"
mkdir -p "$FAKE/hosts/india/home/.local/share/nirux-control"
: > "$FAKE/hosts/india/home/.local/share/nirux-control/control-host"
make_host ygg 0.15.42 "$free"
cat > "$FAKE/peers" <<'PEERS'
alpha linux true
bravo linux true
charlie linux true
delta linux true
echo linux true
foxtrot linux true
golf linux true
hotel linux false
india linux true
phone android true
ygg linux true
PEERS
mkdir -p "$FAKE/hosts/phone/home/.local/bin"
cp "$FAKE/hosts/alpha/home/.local/bin/nirux" "$FAKE/hosts/phone/home/.local/bin/nirux"

# The list: NIRUX machines only; not this one, not offline ones, not phones.
nirux sleep --dry-run > "$TEST/output" || fail 'dry run failed'
grep -q '^#  host *distro *NIRUX *state' "$TEST/output" || fail 'no table header'
grep -Eq '^1  alpha .*0\.15\.42 +free \(idle 2 h\)$' "$TEST/output" || fail 'alpha is not free'
grep -Eq '^2  bravo .*busy: in use \(input 1 min ago\), cargo running$' "$TEST/output" || fail 'bravo is not busy'
grep -Eq '^3  charlie .*0\.15\.41 +needs a newer NIRUX' "$TEST/output" || fail 'charlie is not old'
grep -Eq '^4  foxtrot .*not allowed yet: run nirux update with sudo there$' "$TEST/output" || fail 'foxtrot is not denied'
grep -Eq '^5  golf .*busy: Backup blocks sleep: Copying$' "$TEST/output" || fail 'golf is not blocked'
for h in delta echo hotel india phone ygg; do
  ! grep -q " $h " "$TEST/output" || fail "$h is listed"
done
[ ! -s "$FAKE/hosts/india/nirux.log" ] || fail "the control host's nirux was asked: $(cat "$FAKE/hosts/india/nirux.log")"
! grep -q 'Would put' "$TEST/output" || fail 'a dry run without a choice chose something'
grep -q 'ygg\|hotel\|phone' "$FAKE/ssh.log" && fail 'probed this machine, an offline host or a phone'
for h in alpha bravo golf; do ! grep -qx 'sleep --here' "$FAKE/hosts/$h/nirux.log" || fail "dry run suspended $h"; done
[ ! -e "$FAKE/violations" ] || fail "shell syntax in an ssh command: $(cat "$FAKE/violations")"

# --verbose also names the machines without NIRUX or without access.
nirux sleep --dry-run --verbose > "$TEST/output"
grep -Eq ' delta .*no NIRUX$' "$TEST/output" || fail 'verbose: delta missing'
grep -Eq ' india .*no NIRUX$' "$TEST/output" || fail 'verbose: the control host india is not "no NIRUX"'
grep -Eq ' echo .*no access \(echo: Permission denied \(publickey\)\.\)$' "$TEST/output" || fail 'verbose: echo missing'
grep -qx 'Note: alpha has an SSH session open: niru from 100.1.2.3 (does not count as busy)' "$TEST/output" || fail 'verbose: no SSH note'
nirux sleep --dry-run > "$TEST/output"
! grep -q 'SSH' "$TEST/output" || fail 'SSH sessions shown without --verbose'

# --idle --dry-run: every free machine, the method shown when it is not plain.
nirux sleep --idle --dry-run > "$TEST/output"
grep -qx 'Would put to sleep: alpha (suspend). Dry run: nothing was suspended.' "$TEST/output" || fail 'idle dry run'

# Without a terminal, nothing happens without --yes.
if nirux sleep --idle > "$TEST/output" 2>&1; then fail 'suspended without a terminal and without --yes'; fi
grep -q 'add --yes' "$TEST/output" || fail 'no hint about --yes'
if nirux sleep > "$TEST/output" 2>&1; then fail 'picked without a terminal'; fi
grep -q 'nirux sleep HOST... or nirux sleep --idle' "$TEST/output" || fail 'no hint about HOST or --idle'

# This machine is never put to sleep from here.
if nirux sleep ygg --yes > "$TEST/output" 2>&1; then fail 'this machine was accepted'; fi
grep -q 'is this machine' "$TEST/output" || fail 'no reason for refusing this machine'
if nirux sleep 'bad;host' --yes > "$TEST/output" 2>&1; then fail 'an invalid host was accepted'; fi

# --idle --yes: alpha goes to sleep and leaves Tailscale.
nirux sleep --idle --yes > "$TEST/output" || fail 'idle sleep failed'
grep -qx 'alpha: going to sleep (suspend)' "$TEST/output" || fail 'alpha did not start'
grep -q '^alpha: asleep (left Tailscale after [0-9]* s)$' "$TEST/output" || fail 'alpha not seen asleep'
grep -qx 'sleep --here' "$FAKE/hosts/alpha/nirux.log" || fail 'alpha was not asked without --force'
[ ! -f "$FAKE/hosts/bravo/asleep" ] || fail 'busy bravo was put to sleep'
rm -f "$FAKE/hosts/alpha/asleep"

# A busy machine by name: refused, then put to sleep with --force.
if nirux sleep bravo --yes > "$TEST/output"; then fail 'busy bravo was accepted'; fi
grep -q '^bravo: skipped, busy: .*(--force puts it to sleep anyway)$' "$TEST/output" || fail 'no busy reason'
nirux sleep bravo --force --yes > "$TEST/output" || fail 'forced sleep failed'
grep -qx 'sleep --here --force' "$FAKE/hosts/bravo/nirux.log" || fail 'bravo was not forced'
grep -q '^bravo: asleep' "$TEST/output" || fail 'bravo not seen asleep'
rm -f "$FAKE/hosts/bravo/asleep"

# A program that blocks sleep wins even over --force; an old NIRUX and a
# missing permission are named; nothing is suspended there.
if nirux sleep golf charlie foxtrot --force --yes > "$TEST/output"; then fail 'blocked, old or denied hosts were accepted'; fi
grep -q '^golf: skipped, .*cannot override' "$TEST/output" || fail 'golf not refused'
grep -q '^charlie: skipped, needs a newer NIRUX' "$TEST/output" || fail 'charlie not refused'
grep -q '^foxtrot: skipped, not allowed yet' "$TEST/output" || fail 'foxtrot not refused'
for h in golf charlie foxtrot; do ! grep -q -- '--here$\|--here --force' "$FAKE/hosts/$h/nirux.log" 2>/dev/null || fail "$h was asked to sleep"; done

# The machine became busy between the list and the suspend.
printf 'busy\n' > "$FAKE/hosts/alpha/result"
if nirux sleep alpha --yes > "$TEST/output"; then fail 'a machine that became busy counted as asleep'; fi
grep -q '^alpha: not put to sleep, it became busy' "$TEST/output" || fail 'no became-busy message'
rm -f "$FAKE/hosts/alpha/result"

# A machine that says it suspends but stays on Tailscale and SSH.
: > "$FAKE/hosts/alpha/insomnia"
if nirux sleep alpha --yes > "$TEST/output"; then fail 'an awake machine counted as asleep'; fi
grep -q '^alpha: still awake after 3 s' "$TEST/output" || fail 'no still-awake message'
rm -f "$FAKE/hosts/alpha/insomnia"

# [fleet] exclude hides a machine from the list.
mkdir -p "$HOME/.config/nirux"
printf '[fleet]\nexclude = ["alpha"]\n' > "$HOME/.config/nirux/fleet.toml"
nirux sleep --dry-run > "$TEST/output"
! grep -q ' alpha ' "$TEST/output" || fail 'excluded alpha is listed'
rm -f "$HOME/.config/nirux/fleet.toml"

[ ! -e "$FAKE/violations" ] || fail "shell syntax in an ssh command: $(cat "$FAKE/violations")"
nirux sleep --help > "$TEST/output"
grep -q 'Usage: nirux sleep' "$TEST/output" || fail 'no usage text'
echo 'sleep: ok'
