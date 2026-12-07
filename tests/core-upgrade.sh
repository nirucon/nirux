#!/bin/sh
# The first run of nirux-core on an installation made by the shell-only
# nirux: the content store adopts every program generation without changing
# a byte, gc keeps current and previous, and the disk use is reported.
#   sh tests/core-upgrade.sh CORE [STATE-COPY-SOURCE]
# STATE-COPY-SOURCE (an installed ~/.local/share/nirux) is copied into a
# temporary directory first and only read; without it a small installation
# with three generations is made here.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
CORE=${1:-${NIRUX_CORE:-}}
[ -n "$CORE" ] && [ -x "$CORE" ] || { echo 'core-upgrade: skipped (give the path of a built nirux-core)'; exit 0; }
FROM=${2:-}
TEST=$(mktemp -d)
trap 'chmod -R u+w "$TEST" 2>/dev/null; rm -rf "$TEST"' EXIT HUP INT TERM
STATE=$TEST/state
BIN=$TEST/bin
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
if [ -n "$FROM" ]; then
  # cp -a keeps the symlinks (current, previous) pointing into the source,
  # so they are made again relative to the copy.
  mkdir -p "$STATE"
  cp -a "$FROM/generations" "$STATE/"
  [ ! -d "$FROM/cache" ] || cp -a "$FROM/cache" "$STATE/"
  for l in current previous; do
    t=$(readlink "$FROM/$l") || continue
    ln -s "$STATE/generations/${t##*/}" "$STATE/$l"
  done
else
  mkdir -p "$STATE/generations"
  for v in 1.0.0 1.1.0 1.2.0; do
    g=$STATE/generations/$v-x
    mkdir -p "$g/bin" "$g/manual"
    printf 'schema 1\nsuite %s\n' "$v" > "$g/manifest"
    head -c 3000000 /dev/zero | tr '\0' a > "$g/bin/niruwm"
    printf '#!/bin/sh\necho %s\n' "$v" > "$g/bin/nirux"
    printf 'manual\n' > "$g/manual/README.md"
    chmod 755 "$g/bin/niruwm" "$g/bin/nirux"
  done
  ln -s "$STATE/generations/1.2.0-x" "$STATE/current"
  ln -s "$STATE/generations/1.1.0-x" "$STATE/previous"
fi
mkdir -p "$BIN"
for p in "$STATE/current/bin/"*; do ln -s "$STATE/current/bin/${p##*/}" "$BIN/${p##*/}"; done

sums() { (cd "$STATE/generations" && find . -type f ! -name .nirux-store -exec sha256sum {} + | sort -k2); }
sums > "$TEST/before"
# Hard links count once in one du run: generations, store and cache together.
du_mb() {
  (cd "$STATE" && set -- generations && for d in store cache; do [ ! -d "$d" ] || set -- "$@" "$d"; done &&
    du -smc "$@" | tail -n 1 | cut -f1)
}
before=$(du_mb)
start=$(date +%s.%N)
"$CORE" store --state "$STATE" migrate > "$TEST/migrate.log"
end=$(date +%s.%N)
sums > "$TEST/after"
cmp -s "$TEST/before" "$TEST/after" || { diff "$TEST/before" "$TEST/after" | head; fail 'a file changed in the store migration'; }
after=$(du_mb)
[ "$after" -le "$before" ] || fail "the store made the generations larger: $before MB -> $after MB"
for p in "$BIN/"*; do [ -e "$p" ] || fail "front link broken: $p"; done
"$CORE" store --state "$STATE" verify > /dev/null || fail 'store verify failed after the migration'
# A second migration has nothing to do.
"$CORE" store --state "$STATE" migrate > "$TEST/again.log"
grep -q " 0 new in the store.* 0 B saved" "$TEST/again.log" || fail "the second migration did work again: $(cat "$TEST/again.log")"
printf 'PASS: store migration keeps every file (%s files), %s MB -> %s MB in %.2f s\n' \
  "$(wc -l < "$TEST/before")" "$before" "$after" "$(awk "BEGIN {print $end - $start}")"

cur=$(readlink "$STATE/current"); prev=$(readlink "$STATE/previous")
"$CORE" gc --state "$STATE" --keep 0 > "$TEST/gc.log"
[ "$(find "$STATE/generations" -mindepth 1 -maxdepth 1 -type d | wc -l)" -le 3 ] || fail "gc kept more than current, previous and the running one"
[ -d "$cur" ] && [ -d "$prev" ] || fail 'gc removed current or previous'
(cd "$STATE/generations" && find . -type f ! -name .nirux-store -exec sha256sum {} + | sort -k2) > "$TEST/kept"
grep -F -f "$TEST/kept" "$TEST/before" > /dev/null || fail 'kept files changed'
printf 'PASS: gc keeps current and previous: %s MB in all\n' "$(du_mb)"
printf 'core-upgrade: ok\n'
