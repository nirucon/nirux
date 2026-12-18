#!/bin/sh
# nirux control: a control host (the fleet commands without the desktop).
# Against a local release folder (file:// URLs) signed with a test key:
# install checks the signature and the checksums and puts only nirux and
# nirux-core in place (~/.local/bin links, ~/.local/share/nirux-control);
# there `nirux sleep` and `nirux fleet` reach nirux-core with the control
# state, `nirux sleep --here` is always blocked, every desktop command
# refuses; a bad signature, a wrong checksum, a release without control
# support, a NIRUX desktop and a foreign ~/.local/bin/nirux are refused and
# change nothing; update moves to a newer release and keeps one previous;
# --from installs a local build by checksums; remove takes it all away. The
# fleet probe sees no NIRUX on a control host.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
command -v minisign >/dev/null 2>&1 && command -v curl >/dev/null 2>&1 ||
  { echo 'control-host: skipped (needs minisign and curl)'; exit 0; }
TEST=$(mktemp -d)
trap 'chmod -R u+w "$TEST" 2>/dev/null; rm -rf "$TEST"' EXIT
trap 'exit 130' INT TERM HUP
fail() { printf 'FAIL: %s\n' "$*" >&2; [ ! -f "$TEST/out" ] || cat "$TEST/out" >&2; exit 1; }
for v in $(env | sed -n 's/^\(NIRUX_[A-Za-z0-9_]*\)=.*/\1/p'); do
  case "$v" in NIRUX_TEST_HOME) ;; *) unset "$v" ;; esac
done
export HOME="$TEST/home" XDG_CACHE_HOME="$TEST/home/.cache" NIRUX_FETCH_ATTEMPTS=1 NIRUX_MIRROR_ATTEMPTS=0
unset XDG_DATA_HOME XDG_CONFIG_HOME DISPLAY
mkdir -p "$HOME"
CONTROL=$HOME/.local/share/nirux-control
REL=$TEST/releases
KEYS=$TEST/keys
mkdir -p "$KEYS"
minisign -G -W -p "$KEYS/test.pub" -s "$KEYS/test.key" >/dev/null 2>&1
minisign -G -W -p "$KEYS/other.pub" -s "$KEYS/other.key" >/dev/null 2>&1
TEST_KEY=$(sed -n 2p "$KEYS/test.pub")
VERSION_NOW=$(sed -n 's/^VERSION=//p' "$SOURCE/nirux" | head -n 1)

# A release folder: this nirux (with VERSION set to V and the test key) and
# a stand-in nirux-core that records its arguments.
release() { # VERSION [KEY] [plain]
  d=$REL/v$1
  rm -rf "$d"; mkdir -p "$d"
  sed -e "s/^VERSION=.*/VERSION=$1/" -e "s|^NIRUX_SIGN_KEY=.*|NIRUX_SIGN_KEY='$TEST_KEY'|" "$SOURCE/nirux" > "$d/nirux"
  [ "${3:-}" != plain ] || sed -i 's/^control_main()/no_control_main()/' "$d/nirux"
  cat > "$d/nirux-core" <<EOF
#!/bin/sh
[ "\$1" = protocol ] && { echo 2; exit 0; }
printf '%s\n' "core \$1 \$*" >> "$TEST/core.log"
EOF
  (cd "$d" && sha256sum nirux nirux-core > SHA256SUMS)
  minisign -S -s "$KEYS/${2:-test}.key" -m "$d/SHA256SUMS" \
    -t "$(printf 'timestamp:0\tfile:SHA256SUMS\trelease:nirux %s\thashed' "$1")" >/dev/null 2>&1
}
release 9.0.1
release 9.0.2
# The first install runs a nirux that trusts the test key, from anywhere.
sed "s|^NIRUX_SIGN_KEY=.*|NIRUX_SIGN_KEY='$TEST_KEY'|" "$SOURCE/nirux" > "$TEST/nirux"
export NIRUX_CONTROL_BASE="file://$REL"
nx() { sh "$TEST/nirux" "$@" < /dev/null; }
installed() { "$HOME/.local/bin/nirux" "$@" < /dev/null; }

# 1. Refusals that change nothing.
release 9.0.3 other
nx control install --version 9.0.3 > "$TEST/out" 2>&1 && fail 'a release signed with another key was installed'
grep -q 'signature of nirux 9.0.3 is not valid' "$TEST/out" || fail "bad signature message"
[ ! -e "$HOME/.local/bin/nirux" ] && [ ! -e "$CONTROL/current" ] || fail 'a refused install left files'
release 9.0.3
printf 'tampered\n' >> "$REL/v9.0.3/nirux-core"
nx control install --version 9.0.3 > "$TEST/out" 2>&1 && fail 'a wrong checksum was installed'
grep -q 'checksum mismatch for nirux-core' "$TEST/out" || fail 'checksum message'
release 9.0.3 test plain
nx control install --version 9.0.3 > "$TEST/out" 2>&1 && fail 'a release without control support was installed'
grep -q 'no control host support' "$TEST/out" || fail 'old release message'
[ ! -e "$HOME/.local/bin/nirux" ] || fail 'a refused install left ~/.local/bin/nirux'
mkdir -p "$HOME/.local/share/nirux/generations/a"
ln -s generations/a "$HOME/.local/share/nirux/current"
nx control install --version 9.0.1 > "$TEST/out" 2>&1 && fail 'a NIRUX desktop became a control host'
grep -q 'installed here as a desktop' "$TEST/out" || fail 'desktop message'
rm -rf "$HOME/.local/share/nirux"
mkdir -p "$HOME/.local/bin"
printf '#!/bin/sh\n' > "$HOME/.local/bin/nirux"
nx control install --version 9.0.1 > "$TEST/out" 2>&1 && fail 'a foreign ~/.local/bin/nirux was replaced'
grep -q 'is not a NIRUX control host link' "$TEST/out" || fail 'foreign nirux message'
rm -f "$HOME/.local/bin/nirux"
ls "$CONTROL"/.work.* >/dev/null 2>&1 && fail 'a refused install left a work folder'
printf 'PASS: bad signature, wrong checksum, old release, desktop and foreign nirux are refused\n'

# 2. Install.
nx control install --version 9.0.1 > "$TEST/out" 2>&1 || fail 'install failed'
grep -q 'NIRUX 9.0.1 installed (signature and checksums checked)' "$TEST/out" || fail 'install message'
[ "$(readlink "$HOME/.local/bin/nirux")" = "$CONTROL/current/nirux" ] || fail 'nirux link'
[ "$(readlink "$HOME/.local/bin/nirux-core")" = "$CONTROL/current/bin/nirux-core" ] || fail 'nirux-core link'
[ "$(readlink "$CONTROL/current")" = v9.0.1 ] || fail 'current link'
[ -f "$CONTROL/control-host" ] || fail 'no control-host marker'
cmp -s "$CONTROL/v9.0.1/bin/nirux-core" "$REL/v9.0.1/nirux-core" || fail 'nirux-core content'
[ ! -e "$HOME/.local/share/nirux" ] || fail 'the desktop state folder was made'
[ "$(find "$HOME" -type f | grep -v '/.cache/' | sed "s|$HOME/||" | LC_ALL=C sort | tr '\n' ' ')" = \
  '.local/share/nirux-control/control-host .local/share/nirux-control/v9.0.1/SHA256SUMS .local/share/nirux-control/v9.0.1/bin/nirux-core .local/share/nirux-control/v9.0.1/nirux ' ] ||
  fail "unexpected files: $(find "$HOME" -type f | sed "s|$HOME/||")"
printf 'PASS: install puts only nirux and nirux-core in place, checked\n'

# 3. What the control host does.
installed --version | grep -qx 'NIRUX 9.0.1 (control host)' || fail 'version'
installed sleep --dry-run >/dev/null 2>&1 || fail 'sleep did not reach nirux-core'
grep -qx "core sleep sleep --state $CONTROL --config $HOME/.config/nirux --dry-run" "$TEST/core.log" || fail "core call: $(cat "$TEST/core.log")"
installed fleet status >/dev/null 2>&1 || fail 'fleet did not reach nirux-core'
grep -qx "core fleet fleet --state $CONTROL --config $HOME/.config/nirux status" "$TEST/core.log" || fail "fleet call: $(cat "$TEST/core.log")"
installed sleep --here --check > "$TEST/out"
grep -qx 'block=NIRUX control host (no desktop)' "$TEST/out" && ! grep -q '^result=' "$TEST/out" || fail 'sleep --here --check'
installed sleep --here --force > "$TEST/out"
grep -qx 'result=blocked' "$TEST/out" || fail 'sleep --here is not blocked'
[ "$(grep -c 'here' "$TEST/core.log")" = 0 ] || fail 'sleep --here reached nirux-core'
for cmd in update install status doctor 'extras update' rollback uninstall; do
  # shellcheck disable=SC2086 # the words on purpose
  installed $cmd > "$TEST/out" 2>&1 && fail "$cmd ran on a control host"
  grep -q 'NIRUX control host (fleet commands only)' "$TEST/out" || fail "$cmd message"
done
installed control status > "$TEST/out"
grep -qx "NIRUX control host: NIRUX 9.0.1 in $CONTROL" "$TEST/out" || fail 'control status'
# The probe other machines run (nirux fleet) sees no NIRUX here.
sh "$SOURCE/core/src/fleet-probe.sh" > "$TEST/out" 2>/dev/null || :
[ "$(head -n 1 "$TEST/out")" = nirux=absent ] || fail "fleet probe: $(head -n 3 "$TEST/out")"
printf 'PASS: sleep and fleet work, sleep --here is blocked, the rest refuses, probes see no NIRUX\n'

# 4. Update: current, then a newer release, one previous kept.
mkdir -p "$XDG_CACHE_HOME/nirux"
printf '9.0.1\n' > "$XDG_CACHE_HOME/nirux/latest-release"
installed control update --auto > "$TEST/out" 2>&1 || fail 'update --auto (current)'
[ ! -s "$TEST/out" ] || fail "update --auto said something while current: $(cat "$TEST/out")"
printf '9.0.2\n' > "$XDG_CACHE_HOME/nirux/latest-release"
installed control update --auto > "$TEST/out" 2>&1 || fail 'update --auto (newer)'
[ "$(readlink "$CONTROL/current")" = v9.0.2 ] || fail 'not updated to 9.0.2'
installed --version | grep -qx 'NIRUX 9.0.2 (control host)' || fail 'version after update'
[ -d "$CONTROL/v9.0.1" ] || fail 'the previous version was not kept'
release 9.0.4
printf '9.0.4\n' > "$XDG_CACHE_HOME/nirux/latest-release"
installed control update --auto > "$TEST/out" 2>&1 || fail 'update --auto (9.0.4)'
[ "$(readlink "$CONTROL/current")" = v9.0.4 ] && [ -d "$CONTROL/v9.0.2" ] && [ ! -e "$CONTROL/v9.0.1" ] ||
  fail "versions after two updates: $(ls "$CONTROL")"
# A broken newer release: the installed one stays.
release 9.0.5 other
printf '9.0.5\n' > "$XDG_CACHE_HOME/nirux/latest-release"
installed control update --auto > "$TEST/out" 2>&1 && fail 'a bad release was installed by update'
[ "$(readlink "$CONTROL/current")" = v9.0.4 ] || fail 'a failed update changed the version'
printf 'PASS: update installs a newer signed release, keeps one previous, refuses a bad one\n'

# 5. A desktop nirux: control update --auto does nothing, status says so.
HOME=$TEST/desktop NIRUX_CONTROL_DIR=$TEST/desktop/none sh "$SOURCE/nirux" control update --auto > "$TEST/out" 2>&1 ||
  fail 'control update --auto failed outside a control host'
[ ! -s "$TEST/out" ] || fail "control update --auto outside a control host: $(cat "$TEST/out")"
printf 'PASS: outside a control host update --auto is quiet\n'

# 6. Remove, then a local build with --from.
installed control remove > "$TEST/out"
[ ! -e "$HOME/.local/bin/nirux" ] && [ ! -e "$HOME/.local/bin/nirux-core" ] && [ ! -e "$CONTROL" ] || fail 'remove left files'
mkdir -p "$TEST/build"
cp "$REL/v9.0.2/nirux" "$REL/v9.0.2/nirux-core" "$TEST/build/"
(cd "$TEST/build" && sha256sum nirux nirux-core > SHA256SUMS)
nx control install --from "$TEST/build" > "$TEST/out" 2>&1 || fail '--from failed'
grep -q 'NIRUX 9.0.2 installed (a local build, checksums checked, not signed' "$TEST/out" || fail '--from message'
printf 'x' >> "$TEST/build/nirux-core"
installed control remove >/dev/null
nx control install --from "$TEST/build" > "$TEST/out" 2>&1 && fail '--from accepted a wrong checksum'
printf 'PASS: remove, and --from a local build by checksums\n'
[ "$VERSION_NOW" != '' ] || fail 'no VERSION in nirux'
