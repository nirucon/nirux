#!/bin/sh
# The peer cache end to end, with two homes on this machine: a seed that runs
# `nirux peer-cache serve` on loopback, and a client that updates through
# nirux-core with NIRUX_MIRROR=peer:127.0.0.1:PORT. GitHub is a fake curl that
# logs every download. Checked: files come from the peer, only by checksum, nothing but
# release files is served, a peer with wrong content or none at all falls
# back to GitHub, and the server never listens outside loopback/Tailscale.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
# The server and the client are nirux-core's (core/src/peer.rs).
CORE=${NIRUX_CORE:-}
[ -n "$CORE" ] && [ -x "$CORE" ] || { echo 'peer-cache: skipped (set NIRUX_CORE to a built nirux-core)'; exit 0; }
REAL_CURL=$(command -v curl) || { echo 'peer-cache: skipped (no curl)'; exit 0; }
TEST=$(mktemp -d)
SERVER=
cleanup() {
  [ -z "$SERVER" ] || { pkill -P "$SERVER" 2>/dev/null; kill "$SERVER" 2>/dev/null; } || :
  rm -rf "$TEST"
}
trap cleanup EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$1" >&2; [ ! -f "$TEST/serve.err" ] || cat "$TEST/serve.err" >&2; exit 1; }
mkdir -p "$TEST/bin" "$TEST/release"
# GitHub: files from $TEST/release by name; the peer: the real curl.
cat > "$TEST/bin/curl" <<CURL
#!/bin/sh
for a; do case "\$a" in http://127.0.0.1:*) exec "$REAL_CURL" "\$@" ;; esac; done
out= url=
while [ \$# -gt 0 ]; do
  case "\$1" in
    -o) out=\$2; shift 2 ;;
    --connect-timeout|--max-time|--retry) shift 2 ;;
    -*) shift ;;
    *) url=\$1; shift ;;
  esac
done
name=\${url%%\?*}; name=\${name##*/}
printf '%s\n' "\$name" >> "\$LOG"
[ -f "\$RELEASE_DIR/\$name" ] || exit 22
cp "\$RELEASE_DIR/\$name" "\$out"
CURL
chmod +x "$TEST/bin/curl"
for v in $(env | sed -n 's/^\(NIRUX_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
export NIRUX_CORE="$CORE" NIRUX_FETCH_BACKOFF=0
unset XDG_STATE_HOME XDG_DATA_HOME XDG_CONFIG_HOME
# The fixture releases are not signed; tests/update-pipeline.sh covers
# signatures (required by default).
export NIRUX_SIGNATURES=warn
export PATH="$TEST/bin:$PATH" LOG="$TEST/log" RELEASE_DIR="$TEST/release"
: > "$LOG"
github() { grep -c -x "$1" "$LOG" 2>/dev/null || :; }
sum() { sha256sum "$1" | cut -d ' ' -f1; }
PORT=$((20000 + $$ % 20000))

# The release: a program and an asset archive.
printf 'niruwm build 2\n' > "$TEST/release/niruwm"
printf 'wallpapers 2\n' > "$TEST/release/nirux-wallpapers.tar.xz"
printf 'nirubar build 2\n' > "$TEST/release/nirubar"
(cd "$TEST/release" && sha256sum niruwm nirux-wallpapers.tar.xz nirubar > SHA256SUMS)

# The seed has the new niruwm in its generation and the archive in its asset
# cache; nirubar it has with other content (an older build). Beside them: a
# link to a file outside, and a file outside every served directory.
SEED=$TEST/seed
SG=$SEED/.local/share/nirux/generations/2-x/bin
mkdir -p "$SG" "$SEED/.local/share/nirux/cache/assets"
cp "$TEST/release/niruwm" "$SG/niruwm"
printf 'nirubar build 1\n' > "$SG/nirubar"
ln -s "$SEED/secret" "$SG/link"
printf 'private\n' > "$SEED/secret"
ln -sfn "$SEED/.local/share/nirux/generations/2-x" "$SEED/.local/share/nirux/current"
cp "$TEST/release/nirux-wallpapers.tar.xz" "$SEED/.local/share/nirux/cache/assets/$(sum "$TEST/release/nirux-wallpapers.tar.xz")"

# Only loopback or a Tailscale address: anything else is refused.
if HOME=$SEED NIRUX_PEER_TEST_BIND=0.0.0.0 sh "$SOURCE/nirux" peer-cache serve --port "$PORT" --for 5 > /dev/null 2>&1; then
  fail 'the server listened on 0.0.0.0'
fi

serve() {
  mkfifo "$TEST/stdin"
  HOME=$SEED NIRUX_PEER_TEST_BIND=127.0.0.1 sh "$SOURCE/nirux" peer-cache serve --port "$PORT" --for 120 \
    --until-stdin-closes < "$TEST/stdin" > "$TEST/serve.out" 2> "$TEST/serve.err" &
  SERVER=$!
  exec 9> "$TEST/stdin"
  i=0
  until grep -q '^peer-cache: serving' "$TEST/serve.out" 2>/dev/null; do
    i=$((i + 1)); [ "$i" -lt 100 ] || fail 'the server did not start'
    sleep 0.1
  done
}
serve
grep -q 'serving 3 files on 127.0.0.1' "$TEST/serve.out" || fail "unexpected index: $(cat "$TEST/serve.out")"

# Direct requests: by checksum only, release files only.
get() { "$REAL_CURL" -fsS -o "$TEST/got" "http://127.0.0.1:$PORT$1" 2>/dev/null; }
get "/sha256/$(sum "$TEST/release/niruwm")" && cmp -s "$TEST/got" "$TEST/release/niruwm" || fail 'program not served by checksum'
! get "/sha256/$(sum "$SEED/secret")" || fail 'a file behind a link was served'
! get "/secret" || fail 'a path was served'
! get "/sha256/../../secret" || fail 'a relative path was served'
! get "/" || fail 'a listing was served'

# The shell's own download path asks through nirux-core peer-cache fetch:
# 0 with the file in place, 4 when the peer does not have it.
NIRUX_MIRROR=peer:127.0.0.1:$PORT "$CORE" peer-cache fetch "$(sum "$TEST/release/niruwm")" "$TEST/direct" &&
  cmp -s "$TEST/direct" "$TEST/release/niruwm" && [ ! -e "$TEST/direct.peer" ] || fail 'peer-cache fetch'
rc=0; NIRUX_MIRROR=peer:127.0.0.1:$PORT "$CORE" peer-cache fetch "$(sum "$SEED/secret")" "$TEST/direct2" || rc=$?
[ "$rc" = 4 ] && [ ! -e "$TEST/direct2" ] || fail "peer-cache fetch of a file the peer lacks: $rc"

# The client: the program and the archive come from the peer; nirubar, which
# the peer has only in another build, from GitHub.
(
  export HOME=$TEST/client NIRUX_LIBRARY=1 NIRUX_MIRROR=peer:127.0.0.1:$PORT
  mkdir -p "$HOME"
  . "$SOURCE/nirux"
  WORK=$TEST/work1
  release_files nirux 2.0.0 niruwm nirux-wallpapers.tar.xz nirubar > /dev/null 2> "$TEST/client.err"
  for f in niruwm nirux-wallpapers.tar.xz nirubar; do
    cmp -s "$WORK/download/nirux/$f" "$TEST/release/$f" || fail "$f differs from the release"
  done
)
[ "$(github niruwm)" = 0 ] || fail 'niruwm came from GitHub although the peer has it'
[ "$(github nirux-wallpapers.tar.xz)" = 0 ] || fail 'the archive came from GitHub although the peer has it'
[ "$(github nirubar)" = 1 ] || fail 'nirubar (not on the peer) did not come from GitHub'
[ "$(github SHA256SUMS)" = 1 ] || fail 'the checksum list must come from the release'

# A peer that sends the wrong content: refused, not asked again, GitHub used.
printf 'niruwm tampered\n' > "$SG/niruwm"
(
  # One download at a time, so "not asked again" has an order to check.
  export HOME=$TEST/client2 NIRUX_LIBRARY=1 NIRUX_MIRROR=peer:127.0.0.1:$PORT NIRUX_JOBS=1
  mkdir -p "$HOME"
  . "$SOURCE/nirux"
  WORK=$TEST/work2
  release_files nirux 2.0.0 niruwm nirux-wallpapers.tar.xz > /dev/null 2> "$TEST/client2.err"
  cmp -s "$WORK/download/nirux/niruwm" "$TEST/release/niruwm" || fail 'tampered content was installed'
)
grep -q 'wrong checksum' "$TEST/client2.err" || fail 'the bad peer was not reported'
[ "$(github niruwm)" = 1 ] || fail 'niruwm did not fall back to GitHub'
[ "$(github nirux-wallpapers.tar.xz)" = 1 ] || fail 'a bad peer was asked again'

# Closing standard input stops the server; a peer that is gone falls back.
exec 9>&-
i=0
while kill -0 "$SERVER" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 100 ] || fail 'the server did not stop when its input closed'
  sleep 0.1
done
SERVER=
grep -q '^peer-cache: stopped after 5 files' "$TEST/serve.out" || fail "unexpected summary: $(tail -n 1 "$TEST/serve.out")"
(
  export HOME=$TEST/client3 NIRUX_LIBRARY=1 NIRUX_MIRROR=peer:127.0.0.1:$PORT
  mkdir -p "$HOME"
  . "$SOURCE/nirux"
  WORK=$TEST/work3
  release_files nirux 2.0.0 niruwm nirubar > /dev/null 2> "$TEST/client3.err"
  cmp -s "$WORK/download/nirux/niruwm" "$TEST/release/niruwm" || fail 'no fallback when the peer is gone'
)
grep -q 'did not answer' "$TEST/client3.err" || fail 'the missing peer was not reported'
[ "$(grep -c 'did not answer' "$TEST/client3.err")" = 1 ] || fail 'a missing peer was asked more than once'

# Peer names that are not host names are never used.
(
  export HOME=$TEST/client4 NIRUX_LIBRARY=1 NIRUX_MIRROR='peer:-oProxyCommand=x'
  mkdir -p "$HOME"
  . "$SOURCE/nirux"
  WORK=$TEST/work4
  release_files nirux 2.0.0 niruwm > /dev/null 2>&1
  cmp -s "$WORK/download/nirux/niruwm" "$TEST/release/niruwm" || fail 'an invalid peer name broke the update'
)
echo 'peer-cache: ok'
