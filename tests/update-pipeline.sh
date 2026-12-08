#!/bin/sh
# The update pipeline (docs/design/update-pipeline.md), offline and hermetic
# with a fake release server:
#   A. signatures on SHA256SUMS: valid, missing (warned, or refused when
#      required), invalid, another key, another release, no tool to check,
#      the OpenSSL verifier, checked once and only when something downloads;
#   B. deltas: chosen when this computer has the base, a bad delta or a bad
#      zstd copy falls back to the whole file, apps and cached archives as
#      bases, NIRUX_DELTAS=0;
#   C. the login picture comes from the wallpaper archive when the
#      integration archive has none.
# A test key pair is made in the test directory with minisign.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
export DBUS_SESSION_BUS_ADDRESS=disabled:
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
command -v minisign >/dev/null 2>&1 && command -v zstd >/dev/null 2>&1 ||
  { echo 'update-pipeline: skipped (needs minisign and zstd)'; exit 0; }
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache XDG_DATA_HOME=$HOME/.local/share
export NIRUX_LIBRARY=1 NIRUX_TEST_AS_ROOT=1 NIRUX_MIRROR=none NIRUX_FETCH_ATTEMPTS=1
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT"
FIXTURE=$TEST/releases LOG=$TEST/log
export FIXTURE LOG
# The fake release server: REPO/VERSION/FILE under FIXTURE; every request is
# logged as "REPO VERSION FILE BYTES".
mkdir -p "$TEST/bin" "$FIXTURE"
cat > "$TEST/bin/curl" <<'CURL'
#!/bin/sh
out=; url=
while [ "$#" -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2 ;; -w|--connect-timeout|--max-time|--retry) shift 2 ;; -*) shift ;; *) url=$1; shift ;; esac
done
url=${url%%\?*}
case "$url" in
  https://github.com/nirucon/*/releases/download/v*)
    rel=${url#https://github.com/nirucon/}; repo=${rel%%/*}; rel=${rel#*/releases/download/v}
    ver=${rel%%/*}; file=${rel#*/}
    if [ -f "$FIXTURE/$repo/$ver/$file" ]; then
      printf '%s %s %s %s\n' "$repo" "$ver" "$file" "$(wc -c < "$FIXTURE/$repo/$ver/$file")" >> "$LOG"
      cp "$FIXTURE/$repo/$ver/$file" "$out"
      exit 0
    fi
    printf '%s %s %s missing\n' "$repo" "$ver" "$file" >> "$LOG"
    exit 22 ;;
esac
exit 22
CURL
chmod +x "$TEST/bin/curl"
export PATH="$TEST/bin:$PATH"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
sha() { sha256sum "$1" | cut -d ' ' -f1; }
fetched() { awk -v f="$1" '$3 == f && $4 != "missing"' "$LOG" | wc -l; }
asked() { awk -v f="$1" '$3 == f' "$LOG" | wc -l; }
bytes() { awk '$4 != "missing" {s += $4} END {print s + 0}' "$LOG"; }
# With nirux-core (NIRUX_CORE) every step starts without the content store;
# it is rebuilt from the generations and the asset cache, which is what the
# shell looks at.
new_work() {
  WORK=$TEST/work-$1; rm -rf "$WORK" "$STATE/store"; mkdir -p "$WORK/download"; : > "$LOG"
  find "$STATE/generations" -name .nirux-store -delete 2>/dev/null || :
}
# A program: an ELF header and incompressible bytes; the next version changes
# a few bytes, like a rebuild after a small library fix.
program() { { printf '\177ELF'; head -c 400000 /dev/urandom; } > "$1"; chmod +x "$1"; }
patch_program() { cp "$1" "$2"; printf 'NIRUKIT-FIX-%s' "$3" | dd of="$2" bs=1 seek=200000 conv=notrunc 2>/dev/null; }
sums() { (cd "$1" && find . -maxdepth 1 -type f ! -name SHA256SUMS ! -name '*.minisig' | sed 's@^\./@@' | LC_ALL=C sort | xargs sha256sum > SHA256SUMS); }
KEYS=$TEST/keys
mkdir -p "$KEYS"
minisign -G -W -p "$KEYS/test.pub" -s "$KEYS/test.key" >/dev/null 2>&1
minisign -G -W -p "$KEYS/other.pub" -s "$KEYS/other.key" >/dev/null 2>&1
TEST_KEY=$(sed -n 2p "$KEYS/test.pub")
sign() { # DIR REPO VERSION [KEY]
  rm -f "$1/SHA256SUMS.minisig"
  minisign -S -s "$KEYS/${4:-test}.key" -m "$1/SHA256SUMS" \
    -t "$(printf 'timestamp:0\tfile:SHA256SUMS\trelease:%s %s\thashed' "$2" "$3")" >/dev/null 2>&1
}

# ── A. Signatures ───────────────────────────────────────────────────────────
R=$FIXTURE/niruwm/1.0.0
mkdir -p "$R"
program "$R/niruwm"
printf 'helper\n' > "$R/niructl"
sums "$R"
NIRUX_SIGN_KEY=$TEST_KEY

# A1. A valid signature: downloaded, no warning.
sign "$R" niruwm 1.0.0
new_work a1
release_files niruwm 1.0.0 niruwm niructl 2> "$TEST/err" >/dev/null
[ "$(fetched SHA256SUMS.minisig)" = 1 ] || fail 'the signature was not fetched'
cmp -s "$WORK/download/niruwm/niruwm" "$R/niruwm" || fail 'signed release not installed'
! grep -q warning "$TEST/err" || fail "a valid signature warned: $(cat "$TEST/err")"
# Checked once per list: an optional file of the same release asks no more.
release_optional_file niruwm 1.0.0 niructl 2>/dev/null
[ "$(asked SHA256SUMS.minisig)" = 1 ] || fail 'the signature was checked twice'
# The OpenSSL verifier agrees with minisign.
if command -v openssl >/dev/null 2>&1 && openssl dgst -blake2b512 /dev/null >/dev/null 2>&1; then
  minisig_verify_openssl "$TEST_KEY" "$R/SHA256SUMS" "$R/SHA256SUMS.minisig" || fail 'OpenSSL rejects a valid signature'
  cp "$R/SHA256SUMS" "$TEST/sums-bad"; printf 'x\n' >> "$TEST/sums-bad"
  ! minisig_verify_openssl "$TEST_KEY" "$TEST/sums-bad" "$R/SHA256SUMS.minisig" || fail 'OpenSSL accepts a changed list'
  ! minisig_verify_openssl "$(sed -n 2p "$KEYS/other.pub")" "$R/SHA256SUMS" "$R/SHA256SUMS.minisig" ||
    fail 'OpenSSL accepts another key'
  sed '3s/release:niruwm/release:nirubar/' "$R/SHA256SUMS.minisig" > "$TEST/sig-comment"
  ! minisig_verify_openssl "$TEST_KEY" "$R/SHA256SUMS" "$TEST/sig-comment" || fail 'OpenSSL accepts a changed trusted comment'
  # The whole path through OpenSSL when minisign is missing.
  mkdir -p "$TEST/no-minisign"
  for dir in $(printf '%s' "$PATH" | tr ':' ' '); do
    for tool in "$dir"/*; do
      [ -x "$tool" ] && [ "${tool##*/}" != minisign ] && [ ! -e "$TEST/no-minisign/${tool##*/}" ] &&
        ln -s "$tool" "$TEST/no-minisign/${tool##*/}"
    done
  done
  (
    # shellcheck disable=SC2123 # a PATH without minisign on purpose
    PATH=$TEST/no-minisign
    ! command -v minisign >/dev/null 2>&1 || fail 'minisign still on the test PATH'
    new_work a1o
    release_files niruwm 1.0.0 niruwm 2> "$TEST/err" >/dev/null
    grep -q warning "$TEST/err" && fail "the OpenSSL path warned: $(cat "$TEST/err")"
    cmp -s "$WORK/download/niruwm/niruwm" "$R/niruwm" || fail 'the OpenSSL path did not install'
  ) || fail "the OpenSSL path refused a valid signature: $(cat "$TEST/err")"
else
  echo 'update-pipeline: OpenSSL 3 with BLAKE2b missing; its verifier is not tested'
fi

# A2. Nothing to download: no signature is fetched.
mkdir -p "$STATE/generations/g1/bin"
cp "$R/niruwm" "$R/niructl" "$STATE/generations/g1/bin/"
ln -sfn "$STATE/generations/g1" "$STATE/current"
new_work a2
release_files niruwm 1.0.0 niruwm niructl >/dev/null 2>&1
[ "$(asked SHA256SUMS.minisig)" = 0 ] || fail 'a signature was fetched although nothing downloads'
# With nirux-core (NIRUX_CORE) the content store keeps what the generations had.
rm -rf "$STATE/generations" "$STATE/current" "$STATE/store"

# A3. Missing: refused by default (signatures are required since 0.13.0), a
#     warning with NIRUX_SIGNATURES=warn.
rm -f "$R/SHA256SUMS.minisig"
new_work a3
# shellcheck disable=SC2034 # read by release_files
(NIRUX_SIGNATURES=warn; release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null
grep -q 'niruwm 1.0.0 is not signed' "$TEST/err" || fail 'a missing signature did not warn'
[ -f "$WORK/download/niruwm/niruwm" ] || fail 'an unsigned release was refused with NIRUX_SIGNATURES=warn'
new_work a3r
if (release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null; then
  fail 'a missing signature was accepted although signatures are required by default'
fi
grep -q 'not signed' "$TEST/err" || fail "unclear refusal: $(cat "$TEST/err")"
[ ! -f "$WORK/download/niruwm/niruwm" ] || fail 'the program was downloaded before the signature was refused'

# A4. Invalid: the list changed after signing. Always refused.
sign "$R" niruwm 1.0.0
cp "$R/SHA256SUMS" "$TEST/sums-good"
printf '%s  extra\n' "$(sha "$R/niructl")" >> "$R/SHA256SUMS"
new_work a4
if (release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null; then fail 'a changed list was accepted'; fi
grep -q 'signature of niruwm 1.0.0 is not valid' "$TEST/err" || fail "unclear refusal: $(cat "$TEST/err")"
[ ! -f "$WORK/download/niruwm/niruwm" ] || fail 'the program was downloaded with an invalid signature'
cp "$TEST/sums-good" "$R/SHA256SUMS"

# A5. Another key.
sign "$R" niruwm 1.0.0 other
new_work a5
if (release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null; then fail 'a signature by another key was accepted'; fi
grep -q 'not valid' "$TEST/err" || fail "unclear refusal: $(cat "$TEST/err")"

# A6. A valid signature of another release (an old list served again).
sign "$R" niruwm 0.9.0
new_work a6
if (release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null; then fail 'the signature of another release was accepted'; fi
grep -q 'belongs to another release' "$TEST/err" || fail "unclear refusal: $(cat "$TEST/err")"

# A7. No tool to check with: a warning, refused when required. (nirux-core
#     checks signatures itself and always has the tool.)
sign "$R" niruwm 1.0.0
[ "${NIRUX_CORE:-off}" != off ] || (
  minisig_verify() { return 2; }
  new_work a7
  # shellcheck disable=SC2034 # read by release_files
  (NIRUX_SIGNATURES=warn; release_files niruwm 1.0.0 niruwm) 2> "$TEST/err" >/dev/null
  grep -q 'cannot check the signature' "$TEST/err" || fail 'no warning without a verifier'
  new_work a7r
  # shellcheck disable=SC2034 # read by release_files
  if (release_files niruwm 1.0.0 niruwm) 2>/dev/null >/dev/null; then
    fail 'accepted without a verifier although required by default'
  fi
)

# A8. No key embedded: no signature is asked for.
(
  # shellcheck disable=SC2034 # read by release_files
  NIRUX_SIGN_KEY=
  new_work a8
  release_files niruwm 1.0.0 niruwm >/dev/null 2>&1
  [ "$(asked SHA256SUMS.minisig)" = 0 ] || fail 'a signature was fetched without a key'
)
echo 'update-pipeline: signatures OK'

# ── B. Deltas ───────────────────────────────────────────────────────────────
# Version 1 is installed (generation g1, active); version 2 is a rebuild.
V1=$FIXTURE/niruwm/1.0.0 V2=$FIXTURE/niruwm/2.0.0
mkdir -p "$V2"
patch_program "$V1/niruwm" "$V2/niruwm" 2
printf 'helper\n' > "$V2/niructl"
mkdir -p "$STATE/generations/g1/bin"
cp "$V1/niruwm" "$V1/niructl" "$STATE/generations/g1/bin/"
ln -sfn "$STATE/generations/g1" "$STATE/current"
OLD=$(sha "$V1/niruwm")
zstd -q -19 --single-thread --patch-from="$V1/niruwm" "$V2/niruwm" -o "$V2/niruwm.from-$OLD.zst"
zstd -q -19 --single-thread "$V2/niruwm" -o "$V2/niruwm.zst"
sums "$V2"; sign "$V2" niruwm 2.0.0
FULL_BYTES=$(wc -c < "$V2/niruwm")

# B1. The delta is chosen: no zstd copy, no whole file.
new_work b1
release_files niruwm 2.0.0 niruwm niructl >/dev/null 2>&1
cmp -s "$WORK/download/niruwm/niruwm" "$V2/niruwm" || fail 'the delta did not rebuild the program'
[ "$(fetched "niruwm.from-$OLD.zst")" = 1 ] || fail 'the delta was not used'
[ "$(fetched niruwm)" = 0 ] && [ "$(fetched niruwm.zst)" = 0 ] || fail 'the whole program was downloaded besides the delta'
DELTA_BYTES=$(bytes)
[ "$DELTA_BYTES" -lt $((FULL_BYTES / 20)) ] || fail "the update cost $DELTA_BYTES bytes for a $FULL_BYTES byte program"
for left in "$WORK/download/niruwm"/.niruwm*; do [ ! -e "$left" ] || fail "delta leftover: $left"; done
# The base may also be in an older generation, not only the active one.
mkdir -p "$STATE/generations/g0/bin"; mv "$STATE/generations/g1/bin/niruwm" "$STATE/generations/g0/bin/niruwm"
new_work b1b
release_files niruwm 2.0.0 niruwm >/dev/null 2>&1
[ "$(fetched "niruwm.from-$OLD.zst")" = 1 ] || fail 'a base in an older generation was not used'
mv "$STATE/generations/g0/bin/niruwm" "$STATE/generations/g1/bin/niruwm"; rm -rf "$STATE/generations/g0"

# B2. A bad delta (listed with its own checksum, but it does not rebuild the
# program): the zstd copy is taken, and the result is still right.
cp "$V2/niruwm.from-$OLD.zst" "$TEST/good-delta"
# Made against another base: the new program with other bytes elsewhere.
cp "$V2/niruwm" "$TEST/other-base"
printf 'ANOTHER-BASE' | dd of="$TEST/other-base" bs=1 seek=300000 conv=notrunc 2>/dev/null
zstd -q -f --patch-from="$TEST/other-base" "$V2/niruwm" -o "$V2/niruwm.from-$OLD.zst"
sums "$V2"; sign "$V2" niruwm 2.0.0
new_work b2
release_files niruwm 2.0.0 niruwm >/dev/null 2> "$TEST/err"
cmp -s "$WORK/download/niruwm/niruwm" "$V2/niruwm" || fail 'a bad delta left a wrong program'
[ "$(fetched niruwm.zst)" = 1 ] && [ "$(fetched niruwm)" = 0 ] || fail 'no clean fallback to the zstd copy after a bad delta'
grep -q 'did not apply' "$TEST/err" || fail 'the fallback was not reported'
# A delta that does not match its listed checksum (changed on the server).
cp "$TEST/good-delta" "$V2/niruwm.from-$OLD.zst"
sums "$V2"; sign "$V2" niruwm 2.0.0
printf 'x' >> "$V2/niruwm.from-$OLD.zst"
new_work b2b
release_files niruwm 2.0.0 niruwm >/dev/null 2>&1
cmp -s "$WORK/download/niruwm/niruwm" "$V2/niruwm" || fail 'a changed delta left a wrong program'
[ "$(fetched niruwm.zst)" = 1 ] || fail 'a changed delta did not fall back'
cp "$TEST/good-delta" "$V2/niruwm.from-$OLD.zst"

# B3. A bad zstd copy too: the whole file. And no base here: the zstd copy.
printf 'garbage' > "$TEST/garbage"; zstd -q -f "$TEST/garbage" -o "$V2/niruwm.zst"
printf 'y' >> "$V2/niruwm.from-$OLD.zst"
new_work b3
release_files niruwm 2.0.0 niruwm >/dev/null 2>&1
cmp -s "$WORK/download/niruwm/niruwm" "$V2/niruwm" || fail 'no clean fallback to the whole file'
[ "$(fetched niruwm)" = 1 ] || fail 'the whole file was not downloaded after both shortcuts failed'
cp "$TEST/good-delta" "$V2/niruwm.from-$OLD.zst"
zstd -q -f -19 "$V2/niruwm" -o "$V2/niruwm.zst"
sums "$V2"; sign "$V2" niruwm 2.0.0
mv "$STATE/generations/g1/bin/niruwm" "$TEST/away"
new_work b3b
release_files niruwm 2.0.0 niruwm >/dev/null 2>&1
[ "$(fetched niruwm.zst)" = 1 ] && [ "$(fetched niruwm)" = 0 ] || fail 'without a base the zstd copy was not used'
[ "$(asked "niruwm.from-$OLD.zst")" = 0 ] || fail 'a delta was fetched without its base'
mv "$TEST/away" "$STATE/generations/g1/bin/niruwm"

# B4. Deltas off: the whole file, as before.
new_work b4
NIRUX_DELTAS=0 release_files niruwm 2.0.0 niruwm >/dev/null 2>&1
[ "$(fetched niruwm)" = 1 ] && [ "$(fetched niruwm.zst)" = 0 ] || fail 'NIRUX_DELTAS=0 did not download the whole file'

# B5. An app program (pinned list, no signature needed) from a delta.
A1=$FIXTURE/nirusec/0.3.3 A2=$FIXTURE/nirusec/0.3.4
mkdir -p "$A1" "$A2"
program "$A1/nirusec"; patch_program "$A1/nirusec" "$A2/nirusec" 4
for d in "$A1" "$A2"; do
  printf '[Desktop Entry]\nName=NIRUSEC\nExec=nirusec\n' > "$d/nirusec.desktop"
  printf '<svg/>\n' > "$d/nirusec.svg"
  printf '<policyconfig/>\n' > "$d/se.nirucon.nirusec.policy"
done
AOLD=$(sha "$A1/nirusec")
zstd -q -19 --single-thread --patch-from="$A1/nirusec" "$A2/nirusec" -o "$A2/nirusec.from-$AOLD.zst"
sums "$A2"
cp "$A1/nirusec" "$STATE/generations/g1/bin/nirusec"
new_work b5
app_fetch_sums nirusec nirusec 0.3.4 "$(sha "$A2/SHA256SUMS")" "$WORK/app" >/dev/null 2>&1
cmp -s "$WORK/app/files/nirusec" "$A2/nirusec" || fail 'the app program was not rebuilt from its delta'
[ "$(fetched "nirusec.from-$AOLD.zst")" = 1 ] && [ "$(fetched nirusec)" = 0 ] || fail 'the app did not use its delta'
[ "$(asked SHA256SUMS.minisig)" = 0 ] || fail 'a pinned app list asked for a signature'

# B6. An uncompressed archive from a delta against the copy in the asset
# cache (the NIRUDEMO music: same songs, new archive headers).
M1=$FIXTURE/nirudemo/0.3.0 M2=$FIXTURE/nirudemo/0.3.1
mkdir -p "$M1" "$M2" "$TEST/music/music"
head -c 300000 /dev/urandom > "$TEST/music/music/song.ogg"
tar -cf "$M1/nirudemo-music.tar" -C "$TEST/music" --mtime=@1 music
tar -cf "$M2/nirudemo-music.tar" -C "$TEST/music" --mtime=@2 music
MOLD=$(sha "$M1/nirudemo-music.tar")
zstd -q -19 --single-thread --patch-from="$M1/nirudemo-music.tar" "$M2/nirudemo-music.tar" -o "$M2/nirudemo-music.tar.from-$MOLD.zst"
sums "$M1"; sums "$M2"; sign "$M1" nirudemo 0.3.0; sign "$M2" nirudemo 0.3.1
new_work b6a
release_files nirudemo 0.3.0 nirudemo-music.tar >/dev/null 2>&1
new_work b6
release_files nirudemo 0.3.1 nirudemo-music.tar >/dev/null 2>&1
cmp -s "$WORK/download/nirudemo/nirudemo-music.tar" "$M2/nirudemo-music.tar" || fail 'the archive was not rebuilt from the cache'
[ "$(fetched "nirudemo-music.tar.from-$MOLD.zst")" = 1 ] && [ "$(fetched nirudemo-music.tar)" = 0 ] ||
  fail 'the cached archive was not used as the delta base'
[ "$(bytes)" -lt 20000 ] || fail "the new archive cost $(bytes) bytes"

# B7. The changelog (an optional file) against the generation's copy.
N1=$FIXTURE/nirux/1.0.0 N2=$FIXTURE/nirux/1.0.1
mkdir -p "$N1" "$N2"
i=0; while [ "$i" -lt 3000 ]; do printf -- '- change number %s of the suite\n' "$i"; i=$((i + 1)); done > "$N1/CHANGELOG.md"
{ printf '## 1.0.1\n\n- one more\n\n'; cat "$N1/CHANGELOG.md"; } > "$N2/CHANGELOG.md"
cp "$N1/CHANGELOG.md" "$STATE/generations/g1/CHANGELOG.md"
COLD=$(sha "$N1/CHANGELOG.md")
zstd -q -19 --single-thread --patch-from="$N1/CHANGELOG.md" "$N2/CHANGELOG.md" -o "$N2/CHANGELOG.md.from-$COLD.zst"
sums "$N2"; sign "$N2" nirux 1.0.1
new_work b7
mkdir -p "$WORK/download/nirux"; cp "$N2/SHA256SUMS" "$WORK/download/nirux/"
release_optional_file nirux 1.0.1 CHANGELOG.md 2>/dev/null
cmp -s "$WORK/download/nirux/CHANGELOG.md" "$N2/CHANGELOG.md" || fail 'the changelog was not rebuilt'
[ "$(fetched "CHANGELOG.md.from-$COLD.zst")" = 1 ] && [ "$(fetched CHANGELOG.md)" = 0 ] || fail 'the changelog delta was not used'
echo "update-pipeline: deltas OK (a $FULL_BYTES byte program updated for $DELTA_BYTES bytes)"

# ── C. The login picture without background.png in the integration archive ──
(
  ROOT=$TEST/greeter-root
  WORK=$TEST/greeter-work
  rm -rf "$ROOT" "$WORK"; mkdir -p "$WORK/download/nirux" "$TEST/integration-build/polkit"
  cp -R "$SOURCE/greeters/." "$TEST/integration-build/"
  cp "$SOURCE/polkit/49-nirux-power.rules" "$SOURCE/polkit/nirux-wifi" "$TEST/integration-build/polkit/"
  tar -cJf "$WORK/download/nirux/nirux-integration.tar.xz" -C "$TEST/integration-build" .
  (cd "$SOURCE" && tar -cJf "$WORK/download/nirux/nirux-wallpapers.tar.xz" wallpaper/nirux-wallpaper-noir-4k.png)
  selected_login_wallpaper() { return 1; }
  theme_login_wallpaper() { return 1; }
  sddm_qt_version() { say 6; }
  as_root() { "$@"; }
  install_greeters sddm >/dev/null
  cmp -s "$ROOT/usr/share/sddm/themes/nirux/background.png" "$SOURCE/wallpaper/nirux-wallpaper-noir-4k.png" ||
    fail 'the login picture did not come from the wallpaper archive'
)
echo 'update-pipeline: login picture OK'
# ── D. A generation without nirux-core (the installer of 0.13.2) ───────────
# shellcheck disable=SC2034 # the variables are read by the sourced functions
(
  # The core under test (NIRUX_CORE) would stand in for the healed one.
  NIRUX_CORE='' STATE=$TEST/heal-state BIN=$TEST/heal-bin VERSION=9.9.1 NIRUX_CORE_BIN='' ASSET_CACHE=$TEST/heal-state/cache/assets
  G=$STATE/generations/9.9.1-x
  mkdir -p "$G/bin" "$BIN"
  printf 'schema 1\nsuite 9.9.1\n' > "$G/manifest"
  printf '#!/bin/sh\necho NIRUX 9.9.1\n' > "$G/bin/nirux"; chmod 755 "$G/bin/nirux"
  ln -s "$G" "$STATE/current"
  ln -s "$STATE/current/bin/nirux" "$BIN/nirux"
  H=$FIXTURE/nirux/9.9.1
  mkdir -p "$H"
  printf '#!/bin/sh\n[ "$1" = protocol ] && echo %s\n' "$NIRUX_CORE_PROTOCOL" > "$H/nirux-core"
  chmod 644 "$H/nirux-core"
  printf 'x\n' > "$H/manifest"
  sums "$H"
  # D1. Another key's signature: refused, nothing changes.
  sign "$H" nirux 9.9.1 other
  : > "$LOG"
  ! nirux_core_heal 2>/dev/null || fail 'heal accepted a release signed with another key'
  [ ! -e "$G/bin/nirux-core" ] && [ ! -e "$BIN/nirux-core" ] || fail 'a refused heal left a core behind'
  [ "$(fetched nirux-core)" = 0 ] || fail 'heal downloaded the core before the signature was checked'
  # D2. A signed list, but the file does not match it: refused.
  sign "$H" nirux 9.9.1
  cp "$H/nirux-core" "$TEST/heal-good"; printf '# changed\n' >> "$H/nirux-core"
  ! nirux_core_heal 2>/dev/null || fail 'heal accepted a core that does not match the signed list'
  [ ! -e "$G/bin/nirux-core" ] || fail 'a core with a wrong checksum was installed'
  cp "$TEST/heal-good" "$H/nirux-core"
  # D3. Valid: installed executable in the active generation, with its front link.
  : > "$LOG"
  nirux_core_heal 2> "$TEST/heal-err" || fail "heal failed: $(cat "$TEST/heal-err")"
  [ -x "$G/bin/nirux-core" ] && [ "$(stat -c %a "$G/bin/nirux-core")" = 755 ] || fail 'the healed core is not mode 755'
  [ "$(readlink "$BIN/nirux-core")" = "$STATE/current/bin/nirux-core" ] || fail 'the healed core has no front link'
  [ "$(fetched SHA256SUMS.minisig)" = 1 ] || fail 'heal did not check the signature'
  grep -q 'installed (signature and checksum checked)' "$TEST/heal-err" || fail "heal did not say the signature was checked: $(cat "$TEST/heal-err")"
  nirux_core_find && [ "$NIRUX_CORE_BIN" = "$STATE/current/bin/nirux-core" ] || fail 'the healed core is not found'
  # D4. Present: nothing is asked.
  : > "$LOG"
  nirux_core_heal 2>/dev/null || fail 'heal failed with the core in place'
  [ ! -s "$LOG" ] || fail 'heal downloaded with the core in place'
  # D5. Another release than this script's: left alone.
  rm -f "$G/bin/nirux-core"; NIRUX_CORE_BIN=
  ( VERSION=9.9.2; ! nirux_core_heal 2>/dev/null ) || fail 'heal changed a generation of another release'
  [ ! -s "$LOG" ] || fail 'heal downloaded for a generation of another release'
  # D6. NIRUX_CORE=off and NIRUX_CORE_HEAL=0 turn it off.
  ( NIRUX_CORE=off; ! nirux_core_heal 2>/dev/null ) || fail 'NIRUX_CORE=off still heals'
  ( NIRUX_CORE_HEAL=0; ! nirux_core_heal 2>/dev/null ) || fail 'NIRUX_CORE_HEAL=0 still heals'
  # D7. A command that needs the core heals first.
  ( nirux_core_need 'nirux test' 2> "$TEST/heal-err" ) || fail "nirux_core_need did not heal: $(cat "$TEST/heal-err")"
  [ -x "$G/bin/nirux-core" ] || fail 'nirux_core_need left the core missing'
  # D8. Unsigned under NIRUX_SIGNATURES=warn: installed, and the message says
  # the signature was not checked.
  rm -f "$G/bin/nirux-core" "$H/SHA256SUMS.minisig"; NIRUX_CORE_BIN=
  ( NIRUX_SIGNATURES=warn; nirux_core_heal 2> "$TEST/heal-err" ) || fail "heal under warn failed: $(cat "$TEST/heal-err")"
  ! grep -q 'signature and checksum checked' "$TEST/heal-err" || fail 'an unsigned heal claimed a checked signature'
  grep -q 'installed (checksum checked; the release is not signed' "$TEST/heal-err" || fail "an unsigned heal did not say so: $(cat "$TEST/heal-err")"
) || exit 1
echo 'update-pipeline: missing nirux-core healed from the signed release OK'
echo 'PASS: update pipeline (signatures, deltas, fallbacks, login picture, core heal)'
