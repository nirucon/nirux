#!/bin/sh
# Release assets are downloaded once: the target apply finds what staging put
# in the work directory, and a later update takes unchanged assets from the
# checksum cache. A cached or staged copy is used only when it matches the
# checksum list of the release being installed.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
# The fixture releases are not signed; tests/update-pipeline.sh covers
# signatures (required by default).
export NIRUX_SIGNATURES=warn
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
mkdir -p "$TEST/bin" "$TEST/release"
# A curl that serves files from $TEST/release by name and logs each download.
cat > "$TEST/bin/curl" <<'CURL'
#!/bin/sh
out= url=
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    --connect-timeout|--max-time|--retry) shift 2 ;;
    -*) shift ;;
    *) url=$1; shift ;;
  esac
done
name=${url%%\?*}; name=${name##*/}
printf '%s\n' "$name" >> "$LOG"
[ -f "$RELEASE_DIR/$name" ] || exit 22
cp "$RELEASE_DIR/$name" "$out"
CURL
chmod +x "$TEST/bin/curl"
export PATH="$TEST/bin:$PATH" HOME="$TEST/home" NIRUX_LIBRARY=1 NIRUX_MIRROR=none
export LOG="$TEST/log" RELEASE_DIR="$TEST/release"
mkdir -p "$HOME"
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
downloads() { grep -c -x "$1" "$LOG" 2>/dev/null || :; }

printf 'wallpapers v1\n' > "$TEST/release/nirux-wallpapers.tar.xz"
printf 'music v1\n' > "$TEST/release/nirudemo-music.tar"
printf 'binary\n' > "$TEST/release/nirudemo"
(cd "$TEST/release" && sha256sum nirux-wallpapers.tar.xz nirudemo-music.tar nirudemo > SHA256SUMS)
: > "$LOG"

# 1. First update: the optional asset is downloaded once, even though staging
#    and the target apply both ask for it in the same work directory.
WORK=$TEST/work1
mkdir -p "$WORK/download/nirux"
cp "$TEST/release/SHA256SUMS" "$WORK/download/nirux/"
release_optional_file nirux 1.0.0 nirux-wallpapers.tar.xz
release_optional_file nirux 1.0.0 nirux-wallpapers.tar.xz
[ "$(downloads nirux-wallpapers.tar.xz)" = 1 ] || fail "staged asset was downloaded again by the target apply"
[ -f "$STATE/cache/assets/$(sha256sum "$TEST/release/nirux-wallpapers.tar.xz" | cut -d ' ' -f1)" ] ||
  fail "verified asset was not cached"

# 2. Next update with the same content: taken from the cache.
WORK=$TEST/work2
mkdir -p "$WORK/download/nirux"
cp "$TEST/release/SHA256SUMS" "$WORK/download/nirux/"
release_optional_file nirux 1.0.1 nirux-wallpapers.tar.xz
[ "$(downloads nirux-wallpapers.tar.xz)" = 1 ] || fail "unchanged asset was downloaded again"
cmp -s "$WORK/download/nirux/nirux-wallpapers.tar.xz" "$TEST/release/nirux-wallpapers.tar.xz" ||
  fail "cached asset differs from the release"

# 3. The NIRUDEMO music archive (a required file) is cached the same way;
#    the program next to it still comes from the release.
WORK=$TEST/work3
release_files nirudemo 0.3.0 nirudemo nirudemo-music.tar >/dev/null
WORK=$TEST/work4
release_files nirudemo 0.3.0 nirudemo nirudemo-music.tar >/dev/null
[ "$(downloads nirudemo-music.tar)" = 1 ] || fail "unchanged music archive was downloaded again"
# With nirux-core (NIRUX_CORE) the program comes from the content store.
programs=2; case ${NIRUX_CORE:-off} in off) ;; *) programs=1 ;; esac
[ "$(downloads nirudemo)" = "$programs" ] || fail "program download count changed ($(downloads nirudemo))"

# 4. Changed content: the new checksum list wins and the asset is downloaded.
printf 'wallpapers v2\n' > "$TEST/release/nirux-wallpapers.tar.xz"
(cd "$TEST/release" && sha256sum nirux-wallpapers.tar.xz nirudemo-music.tar nirudemo > SHA256SUMS)
WORK=$TEST/work5
mkdir -p "$WORK/download/nirux"
cp "$TEST/release/SHA256SUMS" "$WORK/download/nirux/"
release_optional_file nirux 1.0.2 nirux-wallpapers.tar.xz
[ "$(downloads nirux-wallpapers.tar.xz)" = 2 ] || fail "changed asset was not downloaded"
[ "$(cat "$WORK/download/nirux/nirux-wallpapers.tar.xz")" = 'wallpapers v2' ] || fail "old content installed"

# 5. A damaged cache entry is never used: it is removed and the file downloaded.
sum=$(sha256sum "$TEST/release/nirux-wallpapers.tar.xz" | cut -d ' ' -f1)
# (With nirux-core the entry is a read-only link to the store's copy.)
chmod u+w "$STATE/cache/assets/$sum"
printf 'tampered\n' > "$STATE/cache/assets/$sum"
WORK=$TEST/work6
mkdir -p "$WORK/download/nirux"
cp "$TEST/release/SHA256SUMS" "$WORK/download/nirux/"
release_optional_file nirux 1.0.2 nirux-wallpapers.tar.xz
[ "$(downloads nirux-wallpapers.tar.xz)" = 3 ] || fail "damaged cache entry was not replaced by a download"
[ "$(cat "$WORK/download/nirux/nirux-wallpapers.tar.xz")" = 'wallpapers v2' ] || fail "damaged cache content installed"

# 6. A stale file in the work directory with the wrong content is replaced.
rm -f "$WORK/download/nirux/nirux-wallpapers.tar.xz"
printf 'stale\n' > "$WORK/download/nirux/nirux-wallpapers.tar.xz"
rm -f "$STATE/cache/assets/$sum"
release_optional_file nirux 1.0.2 nirux-wallpapers.tar.xz
[ "$(cat "$WORK/download/nirux/nirux-wallpapers.tar.xz")" = 'wallpapers v2' ] || fail "stale work file was kept"

# 7. An asset missing from the checksum list is skipped, as before.
release_optional_file nirux 1.0.2 nirux-unknown.tar.xz
[ ! -e "$WORK/download/nirux/nirux-unknown.tar.xz" ] || fail "unlisted asset was fetched"

echo 'asset-cache: ok'
