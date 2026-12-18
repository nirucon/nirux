#!/bin/sh
# nirux extras end to end through nirux-core and a local release server
# (real curl, HTTP on 127.0.0.1): install several vendor extras with their
# archives fetched in parallel, list, update (current ones left alone, the
# changed ones fetched together before the first installer runs), uninstall
# with --purge, an extra that left the suite retired by its uninstaller, and
# the failures (unknown extra, missing archive, checksum mismatch) with their
# messages and exit status. Pinned archives never ask for a signature, also
# with NIRUX_SIGNATURES=require.
#   NIRUX_CORE=PATH sh tests/extras-core.sh
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
[ -n "${NIRUX_CORE:-}" ] && [ -x "$NIRUX_CORE" ] ||
  { echo 'extras-core: skipped (give the path of a built nirux-core: NIRUX_CORE=PATH)'; exit 0; }
command -v python3 >/dev/null 2>&1 && command -v curl >/dev/null 2>&1 && command -v bash >/dev/null 2>&1 ||
  { echo 'extras-core: skipped (needs python3, curl and bash)'; exit 0; }
TEST=$(mktemp -d)
SERVER_PID=
trap '[ -z "$SERVER_PID" ] || kill "$SERVER_PID" 2>/dev/null; rm -rf "$TEST"' EXIT
trap 'exit 130' INT TERM HUP
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix TMPDIR=$TEST/tmp
export NIRUX_MIRROR=none NIRUX_FETCH_ATTEMPTS=1 NIRUX_FETCH_BACKOFF=0 NIRUX_STUDIO_TUNE=0 NIRUX_STUDIO_DEFAULTS=0 NIRUX_STUDIO_KEYS=0
export NIRUX_SIGNATURES=require EXTRAS_MANIFEST=$TEST/manifest NIRUX_EXTRAS_RETIRED=$TEST/retired
mkdir -p "$HOME" "$TMPDIR" "$TEST/www/nirucon"
STATE=$NIRUX_PREFIX/share/nirux
SERVER_LOG=$TEST/requests
export SERVER_LOG
: > "$SERVER_LOG"

# The release server: files under www/, every request path logged.
cat > "$TEST/server.py" <<'PY'
import http.server, os, sys, time
root, log, portfile = sys.argv[1:4]
delay = float(os.environ.get("FAKE_DELAY", "0"))
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=root, **k)
    def log_message(self, *a):
        pass
    def do_GET(self):
        with open(log, "a") as f:
            f.write(self.path.split("?")[0] + "\n")
        if delay:
            time.sleep(delay)
        super().do_GET()
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
with open(portfile + ".tmp", "w") as f:
    f.write(str(srv.server_address[1]))
os.rename(portfile + ".tmp", portfile)
srv.serve_forever()
PY
python3 -I "$TEST/server.py" "$TEST/www" "$SERVER_LOG" "$TEST/port" 2>/dev/null &
SERVER_PID=$!
i=0
while [ ! -s "$TEST/port" ]; do
  i=$((i + 1)); [ "$i" -lt 100 ] || fail 'the release server did not start'
  sleep 0.1
done
NIRUX_CORE_GITHUB=http://127.0.0.1:$(cat "$TEST/port")
export NIRUX_CORE_GITHUB

# extra NAME VERSION: its source archive on the server; prints the pin. The
# installer logs what the server had been asked for when it ran.
extra() {
  tree=$TEST/tree/$1-$2
  mkdir -p "$tree" "$TEST/www/nirucon/$1/archive/refs/tags"
  cat > "$tree/install.sh" <<EOS
mkdir -p "\$HOME/.local/bin"
printf '#!/bin/sh\necho "$1 $2"\n' > "\$HOME/.local/bin/$1"; chmod +x "\$HOME/.local/bin/$1"
echo "install $1 $2 consent=\${NIRUX_ASSUME_YES:-unset}" >> "\$HOME/installs"
cp "\$SERVER_LOG" "\$HOME/requests-at-$1"
EOS
  cat > "$tree/uninstall.sh" <<EOS
rm -f "\$HOME/.local/bin/$1"
echo "uninstall $1 \$*" >> "\$HOME/installs"
EOS
  tar -czf "$TEST/www/nirucon/$1/archive/refs/tags/v$2.tar.gz" -C "$TEST/tree" "$1-$2"
  sha256sum "$TEST/www/nirucon/$1/archive/refs/tags/v$2.tar.gz" | cut -d ' ' -f1
}
nirux() { "$SOURCE/nirux" "$@" < /dev/null; }
asked() { grep -c "$1" "$SERVER_LOG" || :; }

# ── install ─────────────────────────────────────────────────────────────────
printf 'suite 0.0.0\nalpha 1.0.0 vendor repo=alpha source=%s\nbeta 1.0.0 vendor repo=beta source=%s\ngamma 1.0.0 vendor repo=gamma source=%s\n' \
  "$(extra alpha 1.0.0)" "$(extra beta 1.0.0)" "$(extra gamma 1.0.0)" > "$EXTRAS_MANIFEST"
: > "$TEST/retired"
nirux extras install gamma alpha beta > "$TEST/out" 2>&1 || { cat "$TEST/out" >&2; fail 'extras install failed'; }
cat > "$TEST/want" <<'OUT'
Downloading gamma 1.0.0 ...
Installing gamma 1.0.0 (the vendor installer may ask for confirmation).
Installed gamma 1.0.0
Downloading alpha 1.0.0 ...
Installing alpha 1.0.0 (the vendor installer may ask for confirmation).
Installed alpha 1.0.0
Downloading beta 1.0.0 ...
Installing beta 1.0.0 (the vendor installer may ask for confirmation).
Installed beta 1.0.0
OUT
diff -u "$TEST/want" "$TEST/out" || fail 'extras install output'
[ "$(cat "$STATE/extras-selected")" = "$(printf 'alpha\nbeta\ngamma')" ] || fail 'the selection is not sorted'
grep -q 'install gamma 1.0.0 consent=1' "$HOME/installs" || fail 'an unattended install did not get the consent'
# All three archives were on the way before the first installer ran.
[ "$(grep -c 'archive/refs/tags' "$HOME/requests-at-gamma")" = 3 ] || fail "the archives were not fetched together: $(cat "$HOME/requests-at-gamma")"
[ "$(asked minisig)" = 0 ] || fail 'a pinned archive asked for a signature'
[ -z "$(find "$TMPDIR" -mindepth 1 -maxdepth 1)" ] || fail "work directories were left: $(ls "$TMPDIR")"

# ── list ────────────────────────────────────────────────────────────────────
nirux extras list > "$TEST/out" 2>&1 || fail 'extras list failed'
cat > "$TEST/want" <<'OUT'
NAME         PINNED    INSTALLED    SELECTED
alpha        1.0.0     1.0.0        yes
beta         1.0.0     1.0.0        yes
gamma        1.0.0     1.0.0        yes
OUT
# The opt-in ddc extra (a distribution package, src/36-ddc.sh) ends the
# table; its INSTALLED column is the ddcutil of the computer, if any.
grep -Eq '^ddc +distro +[^ ]+ +no$' "$TEST/out" || fail "extras list has no ddc row: $(cat "$TEST/out")"
grep -v '^ddc ' "$TEST/out" > "$TEST/out.core"
diff -u "$TEST/want" "$TEST/out.core" || fail 'extras list output'

# ── update: nothing changed ─────────────────────────────────────────────────
: > "$SERVER_LOG"; : > "$HOME/installs"
nirux extras update > "$TEST/out" 2>&1 || { cat "$TEST/out" >&2; fail 'a current extras update failed'; }
printf 'alpha 1.0.0 is current\nbeta 1.0.0 is current\ngamma 1.0.0 is current\n' > "$TEST/want"
diff -u "$TEST/want" "$TEST/out" || fail 'a current extras update output'
[ ! -s "$SERVER_LOG" ] && [ ! -s "$HOME/installs" ] || fail 'a current extras update downloaded or installed'

# ── update: two changed ─────────────────────────────────────────────────────
printf 'suite 0.0.0\nalpha 1.1.0 vendor repo=alpha source=%s\nbeta 1.0.0 vendor repo=beta source=%s\ngamma 1.1.0 vendor repo=gamma source=%s\n' \
  "$(extra alpha 1.1.0)" "$(sed -n 's/.*beta.*source=//p' "$EXTRAS_MANIFEST")" "$(extra gamma 1.1.0)" > "$TEST/manifest.new"
mv "$TEST/manifest.new" "$EXTRAS_MANIFEST"
nirux extras update > "$TEST/out" 2>&1 || { cat "$TEST/out" >&2; fail 'extras update failed'; }
grep -q '^Saving a snapshot of your NIRUX configuration' "$TEST/out" || fail 'an extras update that installs took no snapshot'
sed -n '/^Downloading alpha/,$p' "$TEST/out" > "$TEST/got"
cat > "$TEST/want" <<'OUT'
Downloading alpha 1.1.0 ...
Installing alpha 1.1.0 (the vendor installer may ask for confirmation).
Installed alpha 1.1.0
beta 1.0.0 is current
Downloading gamma 1.1.0 ...
Installing gamma 1.1.0 (the vendor installer may ask for confirmation).
Installed gamma 1.1.0
OUT
diff -u "$TEST/want" "$TEST/got" || fail 'extras update output'
grep -q 'gamma/archive/refs/tags/v1.1.0' "$HOME/requests-at-alpha" || fail 'the update did not fetch the changed extras together'
[ "$(asked beta)" = 0 ] || fail 'the current extra was downloaded'
[ "$(asked minisig)" = 0 ] || fail 'an extras update asked for a signature'

# ── a failed download, a checksum mismatch, an unknown extra ────────────────
printf 'delta 1.0.0 vendor repo=delta source=%s\n' "$(printf x | sha256sum | cut -d ' ' -f1)" >> "$EXTRAS_MANIFEST"
rc=0; nirux extras install delta > "$TEST/out" 2>&1 || rc=$?
[ "$rc" = 1 ] && grep -qx 'nirux: could not download delta 1.0.0' "$TEST/out" || { cat "$TEST/out" >&2; fail "a missing archive (status $rc)"; }
extra delta 1.0.0 > /dev/null
rc=0; nirux extras install delta > "$TEST/out" 2>&1 || rc=$?
[ "$rc" = 1 ] && grep -qx 'nirux: checksum mismatch for delta 1.0.0; nothing changed' "$TEST/out" || { cat "$TEST/out" >&2; fail "a checksum mismatch (status $rc)"; }
[ ! -e "$HOME/.local/bin/delta" ] || fail 'an unverified extra was installed'
rc=0; nirux extras install nosuch > "$TEST/out" 2>&1 || rc=$?
[ "$rc" = 1 ] && [ "$(cat "$TEST/out")" = 'nirux: unknown extra: nosuch' ] || fail "an unknown extra (status $rc): $(cat "$TEST/out")"
rc=0; nirux extras uninstall alpha --bogus > "$TEST/out" 2>&1 || rc=$?
[ "$rc" = 1 ] && [ "$(cat "$TEST/out")" = 'nirux: unknown option: --bogus' ] || fail "an unknown option (status $rc): $(cat "$TEST/out")"
[ -z "$(find "$TMPDIR" -mindepth 1 -maxdepth 1)" ] || fail "a failure left work directories: $(ls "$TMPDIR")"

# ── uninstall ───────────────────────────────────────────────────────────────
: > "$HOME/installs"
nirux extras uninstall alpha --purge > "$TEST/out" 2>&1 || { cat "$TEST/out" >&2; fail 'extras uninstall failed'; }
cat > "$TEST/want" <<'OUT'
Downloading alpha 1.1.0 ...
Removing alpha with its 1.1.0 uninstaller (purge).
Removed alpha; it is no longer selected for updates.
OUT
diff -u "$TEST/want" "$TEST/out" || fail 'extras uninstall output'
[ "$(cat "$HOME/installs")" = 'uninstall alpha --purge' ] || fail 'the uninstaller did not get --purge'
[ ! -e "$HOME/.local/bin/alpha" ] || fail 'uninstall left the program'
grep -qx alpha "$STATE/extras-selected" && fail 'uninstall kept the selection'

# ── retire ──────────────────────────────────────────────────────────────────
printf 'oldone oldone 0.1.0 %s\n' "$(extra oldone 0.1.0)" > "$TEST/retired"
mkdir -p "$HOME/.local/bin"
printf '#!/bin/sh\necho "oldone 0.1.0"\n' > "$HOME/.local/bin/oldone"; chmod +x "$HOME/.local/bin/oldone"
printf 'oldone\n' >> "$STATE/extras-selected"
: > "$HOME/installs"
nirux extras update > "$TEST/out" 2>&1 || { cat "$TEST/out" >&2; fail 'extras update with a retired extra failed'; }
head -n 2 "$TEST/out" > "$TEST/got"
printf 'oldone left the suite (NIRUFM replaces it); removing it with its 0.1.0 uninstaller.\nRemoved oldone.\n' > "$TEST/want"
diff -u "$TEST/want" "$TEST/got" || fail 'retire output'
[ "$(cat "$HOME/installs")" = 'uninstall oldone ' ] || fail "the retired extra's uninstaller did not run"
grep -qx oldone "$STATE/extras-selected" && fail 'the retired extra is still selected'
# Not installed: only forgotten, nothing fetched.
printf 'oldone\n' >> "$STATE/extras-selected"; : > "$SERVER_LOG"
nirux extras update > "$TEST/out" 2>&1 || fail 'extras update after retiring failed'
[ "$(asked oldone)" = 0 ] && ! grep -qx oldone "$STATE/extras-selected" || fail 'a retired extra that is gone was not just forgotten'
[ -z "$(find "$TMPDIR" -mindepth 1 -maxdepth 1)" ] || fail "work directories were left: $(ls "$TMPDIR")"
echo 'extras-core: ok'
