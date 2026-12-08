#!/bin/sh
# Extras from prebuilt release bundles: a bundle that matches its pin is
# installed with `install.sh --prebuilt`; every other case (no bundle pin, a
# pin mismatch, a failed download, another architecture, a newer glibc, a
# failing prebuilt installer, NIRUX_EXTRAS_FROM_SOURCE=1) builds from the
# pinned source instead, and an unverified bundle is never run. Offline,
# through nirux-core (NIRUX_CORE) and a fake release server.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
command -v bash >/dev/null 2>&1 || { echo 'extras-prebuilt: skipped (extras installers need bash)'; exit 0; }
[ -n "${NIRUX_CORE:-}" ] && [ -x "$NIRUX_CORE" ] ||
  { echo 'extras-prebuilt: skipped (nirux extras needs nirux-core: NIRUX_CORE=PATH)'; exit 0; }
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
export HOME=$TEST/home XDG_STATE_HOME=$TEST/state
mkdir -p "$HOME"
# shellcheck source=tests/fake-release.sh
. "$SOURCE/tests/fake-release.sh"
fake_release_server "$TEST/server"
export NIRUX_LIBRARY=1
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
STATE=$TEST/state/nirux
# shellcheck disable=SC2034 # read by the sourced installer
EXTRAS_SELECTED=$STATE/extras-selected
EXTRAS_MANIFEST=$TEST/manifest
mkdir -p "$STATE"

FIX=$TEST/fixture
mkdir -p "$FIX/src/game-1.0.0" "$FIX/bundle/game-1.0.0-x86_64-linux"
# The source tree: its installer says that it built.
cat > "$FIX/src/game-1.0.0/install.sh" <<'EOS'
mkdir -p "$HOME/.local/bin"
printf '#!/bin/sh\necho "game 1.0.0"\n' > "$HOME/.local/bin/game"; chmod +x "$HOME/.local/bin/game"
echo "source $*" >> "$HOME/installs"
EOS
mkdir -p "$FAKE_RELEASES/game/archive" "$FAKE_RELEASES/game/1.0.0"
tar -czf "$FAKE_RELEASES/game/archive/1.0.0.tar.gz" -C "$FIX/src" game-1.0.0
# The bundle: its installer is told where the bundle is.
b=$FIX/bundle/game-1.0.0-x86_64-linux
cat > "$b/install.sh" <<'EOS'
[ "$1" = --prebuilt ] && [ -f "$2/MANIFEST" ] || exit 9
[ ! -f "$2/fail" ] || exit 1
mkdir -p "$HOME/.local/bin"
cp "$2/prebuilt/game" "$HOME/.local/bin/game"; chmod +x "$HOME/.local/bin/game"
echo "prebuilt" >> "$HOME/installs"
EOS
mkdir -p "$b/prebuilt"
printf '#!/bin/sh\necho "game 1.0.0"\n' > "$b/prebuilt/game"
printf 'name game\nversion 1.0.0\narch x86_64\nglibc 2.34\n' > "$b/MANIFEST"
tar -czf "$FIX/bundle.tar.gz" -C "$FIX/bundle" game-1.0.0-x86_64-linux
sed 's/^glibc .*/glibc 99.0/' "$b/MANIFEST" > "$b/MANIFEST.new"; mv "$b/MANIFEST.new" "$b/MANIFEST"
tar -czf "$FIX/newglibc.tar.gz" -C "$FIX/bundle" game-1.0.0-x86_64-linux
sed 's/^glibc .*/glibc 2.34/' "$b/MANIFEST" > "$b/MANIFEST.new"; mv "$b/MANIFEST.new" "$b/MANIFEST"
: > "$b/fail"
tar -czf "$FIX/failing.tar.gz" -C "$FIX/bundle" game-1.0.0-x86_64-linux
rm -f "$b/fail"
SOURCE_SHA=$(sha256sum "$FAKE_RELEASES/game/archive/1.0.0.tar.gz" | awk '{print $1}')
BUNDLE_SHA=$(sha256sum "$FIX/bundle.tar.gz" | awk '{print $1}')

# The release serves BUNDLE_FILE as the bundle asset; the manifest pins the
# source and PIN.
BUNDLE_FILE=$FIX/bundle.tar.gz
PIN=$BUNDLE_SHA

run() { # CASE EXPECTED_INSTALLER: install once on a computer that has nothing yet
  printf 'suite %s\ngame 1.0.0 vendor repo=game source=%s%s\n' "$VERSION" "$SOURCE_SHA" "${PIN:+ bundle=$PIN}" > "$EXTRAS_MANIFEST"
  rm -f "$FAKE_RELEASES/game/1.0.0/game-1.0.0-x86_64-linux.tar.gz"
  [ -z "$BUNDLE_FILE" ] || cp "$BUNDLE_FILE" "$FAKE_RELEASES/game/1.0.0/game-1.0.0-x86_64-linux.tar.gz"
  rm -rf "$HOME/installs" "$HOME/.local/bin/game" "$STATE/store"
  : > "$FAKE_RELEASE_LOG"
  ( extras_install_one game < /dev/null > "$TEST/out" 2>&1 ) || { cat "$TEST/out" >&2; fail "$1: the install failed"; }
  [ "$(cat "$HOME/installs" 2>/dev/null)" = "$2" ] || { cat "$TEST/out" >&2; fail "$1: expected the $2 installer, got: $(cat "$HOME/installs" 2>/dev/null)"; }
  [ "$("$HOME/.local/bin/game" --version)" = 'game 1.0.0' ] || fail "$1: no working program"
  [ -z "$(find "$TMPDIR" -mindepth 1 -maxdepth 1 -name 'nirux-extra.*')" ] || fail "$1: a work directory was left behind"
}

export TMPDIR=$TEST/tmp
mkdir -p "$TMPDIR"
run 'a bundle that matches its pin' prebuilt
grep -q 'archive/refs/tags' "$FAKE_RELEASE_LOG" && fail 'the prebuilt install also downloaded the source'
grep -qx game "$EXTRAS_SELECTED" || fail 'the prebuilt install did not select the extra'
grep -q '(prebuilt)' "$TEST/out" || fail 'the prebuilt install did not say so'
grep -q 'minisig' "$FAKE_RELEASE_LOG" && fail 'a pinned bundle asked for a signature'
# Installed again, the verified bundle comes from the content store.
rm -f "$HOME/installs"; : > "$FAKE_RELEASE_LOG"
( extras_install_one game < /dev/null > "$TEST/out" 2>&1 ) || { cat "$TEST/out" >&2; fail 'the second install failed'; }
[ ! -s "$FAKE_RELEASE_LOG" ] || fail "the second install downloaded again: $(cat "$FAKE_RELEASE_LOG")"
[ "$(cat "$HOME/installs")" = prebuilt ] || fail 'the second install did not use the stored bundle'

PIN=0000000000000000000000000000000000000000000000000000000000000000
run 'a bundle that does not match its pin' 'source '
grep -q 'does not match its pin' "$TEST/out" || fail 'a pin mismatch was not reported'
PIN=$BUNDLE_SHA

BUNDLE_FILE=
run 'a bundle that cannot be downloaded' 'source '
grep -q 'could not be downloaded; building from source' "$TEST/out" || fail 'a failed bundle download was not reported'
BUNDLE_FILE=$FIX/bundle.tar.gz

PIN=
run 'a pin without a bundle' 'source '
grep -q 'releases/download' "$FAKE_RELEASE_LOG" && fail 'a bundle was fetched without a bundle pin'
PIN=$BUNDLE_SHA

export NIRUX_EXTRAS_FROM_SOURCE=1
run 'NIRUX_EXTRAS_FROM_SOURCE=1' 'source '
grep -q 'releases/download' "$FAKE_RELEASE_LOG" && fail 'NIRUX_EXTRAS_FROM_SOURCE=1 still fetched the bundle'
unset NIRUX_EXTRAS_FROM_SOURCE

export NIRUX_EXTRAS_ARCH=aarch64
run 'another architecture' 'source '
grep -q 'releases/download' "$FAKE_RELEASE_LOG" && fail 'a bundle was fetched for another architecture'
unset NIRUX_EXTRAS_ARCH

BUNDLE_FILE=$FIX/newglibc.tar.gz PIN=$(sha256sum "$FIX/newglibc.tar.gz" | awk '{print $1}')
run 'a bundle that needs a newer glibc' 'source '
grep -q 'need glibc 99.0' "$TEST/out" || fail 'the glibc floor was not reported'

BUNDLE_FILE=$FIX/failing.tar.gz PIN=$(sha256sum "$FIX/failing.tar.gz" | awk '{print $1}')
run 'a failing prebuilt installer' 'source '
BUNDLE_FILE=$FIX/bundle.tar.gz PIN=$BUNDLE_SHA

# The source pin still guards the fallback: a mismatch stops with nothing run.
SOURCE_SHA=1111111111111111111111111111111111111111111111111111111111111111
PIN=0000000000000000000000000000000000000000000000000000000000000000
printf 'suite %s\ngame 1.0.0 vendor repo=game source=%s bundle=%s\n' "$VERSION" "$SOURCE_SHA" "$PIN" > "$EXTRAS_MANIFEST"
rm -rf "$HOME/installs" "$STATE/store"
if ( extras_install_one game < /dev/null > "$TEST/out" 2>&1 ); then fail 'an unverified source was installed'; fi
[ ! -e "$HOME/installs" ] || fail 'an installer ran although neither archive matched its pin'
grep -q 'checksum mismatch for game 1.0.0; nothing changed' "$TEST/out" || { cat "$TEST/out" >&2; fail 'the source mismatch was not reported'; }
[ -z "$(find "$TMPDIR" -mindepth 1 -maxdepth 1 -name 'nirux-extra.*')" ] || fail 'a failed install left a work directory behind'
echo 'extras-prebuilt: ok'
