#!/bin/sh
# What an update costs a host, before and after the update pipeline
# (docs/design/update-pipeline.md). Uses the network (GitHub) and gh.
#
#   sh tools/update-budget.sh FROM TO [BEFORE_NIRUX]
#
# With NIRUX_CORE=PATH (a built nirux-core) a third run downloads through the
# core: one parallel plan for every component (stage_prefetch). LATENCY=SECONDS
# makes every request of the fake server wait that long, like the round trips
# to GitHub, so the times compare sequential and parallel downloads.
#
# A host runs NIRUX FROM and updates to TO. The download sequence of an update
# (nirux release files, its optional assets twice, the manual, every core
# component) runs against a fake release server, once with BEFORE_NIRUX (the
# installer without the pipeline; default: the nirux of release TO) and once
# with this checkout's nirux. Sizes are real: the nirux assets of release TO,
# both releases' archives rebuilt from git as the release workflow packs them,
# and the real programs of every component whose version changed. Unchanged
# components cost only their checksum list either way and are stood in for.
set -eu
[ "$#" -ge 2 ] || { echo 'usage: sh tools/update-budget.sh FROM TO [BEFORE_NIRUX]' >&2; exit 2; }
FROM=$1 TO=$2
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT HUP INT TERM
export DBUS_SESSION_BUS_ADDRESS=disabled:
git -C "$SOURCE" fetch -q origin "refs/tags/v$FROM:refs/tags/v$FROM" "refs/tags/v$TO:refs/tags/v$TO" 2>/dev/null || :
# The release workflow's packing (reproducible archives).
pack() {
  out=$1; shift
  tar --sort=name --mtime=@1767225600 --owner=0 --group=0 --numeric-owner \
    --format=gnu --mode='u+rwX,go+rX,go-w' -cf - "$@" | xz -T1 -6 -c > "$out"
}
build_release() { # VERSION DIR: the archives, installer and changelog from git
  src=$T/src-$1; mkdir -p "$src" "$2"
  git -C "$SOURCE" archive "v$1" | tar -x -C "$src"
  (cd "$src"
   pack "$2/nirux-wallpapers.tar.xz" wallpaper/nirux-wallpaper-noir-4k.png wallpaper/nirux-wallpaper-noir-8k.png
   pack "$2/nirux-terminal.tar.xz" terminal
   pack "$2/nirux-sounds.tar.xz" sounds
   pack "$2/nirux-manual.tar.xz" -C docs manual
   mkdir -p ib/polkit ib/checkup
   cp -R greeters/. ib/; cp polkit/49-nirux-power.rules polkit/nirux-wifi polkit/nirux-browser-theme ib/polkit/
   cp checkup/nirux-checkup checkup/nirux-autoupdate checkup/nirux-sleep ib/checkup/
   pack "$2/nirux-integration.tar.xz" -C ib .
   cp nirux manifest config.example.toml appearance.example.toml CHANGELOG.md "$2/")
}
z() { zstd -q -f --single-thread -19 "$@"; }
sums() { (cd "$1" && find . -maxdepth 1 -type f ! -name SHA256SUMS | sed 's@^\./@@' | LC_ALL=C sort | xargs sha256sum > SHA256SUMS); }
sha() { sha256sum "$1" | cut -d ' ' -f1; }
SMALL='niruwallpaper.desktop niruwallpaper.png nirudisplay.desktop nirudisplay.png nirulayout.desktop nirulayout.png niruthemeselector.desktop niruthemeselector.png'

echo "Fetching NIRUX $FROM and $TO..."
A=$T/a B=$T/b
build_release "$FROM" "$A"
build_release "$TO" "$B"
for f in $SMALL; do printf '%s\n' "$f" > "$A/$f"; cp "$A/$f" "$B/$f"; done
# Before: the real assets of release TO, as sized as GitHub serves them.
BEFORE=$T/server-before AFTER=$T/server-after
mkdir -p "$BEFORE/nirux/$TO" "$AFTER/nirux/$TO"
gh release view "v$TO" -R nirucon/nirux --json assets --jq '.assets[] | "\(.size) \(.name)"' > "$T/sizes"
while read -r size name; do
  case "$name" in SHA256SUMS|*.zst|*.minisig) continue ;; esac
  if [ -f "$B/$name" ] && [ "${name%.tar.xz}" = "$name" ]; then cp "$B/$name" "$BEFORE/nirux/$TO/$name"
  else head -c "$size" /dev/urandom > "$BEFORE/nirux/$TO/$name"; fi
done < "$T/sizes"
sums "$BEFORE/nirux/$TO"
# After: the release workflow keeps the previous release's bytes of an
# archive whose content did not change (and packs the others reproducibly);
# the host has the previous release's archives in its asset cache.
cp "$B"/* "$AFTER/nirux/$TO/"
mkdir -p "$T/a-real"
for f in nirux-wallpapers.tar.xz nirux-terminal.tar.xz nirux-sounds.tar.xz nirux-manual.tar.xz nirux-integration.tar.xz; do
  gh release download "v$FROM" -R nirucon/nirux -p "$f" -D "$T/a-real" --clobber || continue
  rm -rf "$T/cmp-old" "$T/cmp-new"; mkdir -p "$T/cmp-old" "$T/cmp-new"
  tar -xJf "$T/a-real/$f" -C "$T/cmp-old"; tar -xJf "$B/$f" -C "$T/cmp-new"
  if diff -r --no-dereference "$T/cmp-old" "$T/cmp-new" >/dev/null; then
    cp "$T/a-real/$f" "$AFTER/nirux/$TO/$f"; echo "  $f: content unchanged, previous bytes kept"
  fi
done
rm -rf "$T/cmp-old" "$T/cmp-new"
z "$B/nirux" -o "$AFTER/nirux/$TO/nirux.zst"
for f in nirux CHANGELOG.md; do
  [ "$(sha "$A/$f")" = "$(sha "$B/$f")" ] || z --patch-from="$A/$f" "$B/$f" -o "$AFTER/nirux/$TO/$f.from-$(sha "$A/$f").zst"
done
sums "$AFTER/nirux/$TO"

# Components: real programs where the version changed, stand-ins elsewhere.
HOST=$T/host-state
mkdir -p "$HOST/generations/g1/bin" "$HOST/cache/assets"
cp "$A/nirux" "$HOST/generations/g1/bin/nirux"; cp "$A/CHANGELOG.md" "$HOST/generations/g1/CHANGELOG.md"
eval "$(sed -n '/^component_files() {/,/^}/p' "$SOURCE/nirux")"
say() { printf '%s\n' "$*"; }
awk 'NF == 2 && $1 != "schema" && $1 != "suite"' "$B/manifest" | while read -r repo ver; do
  old=$(awk -v n="$repo" '$1 == n && NF == 2 {print $2}' "$A/manifest")
  files=$(component_files "$repo")
  case "$repo" in nirulock) files="$files pam-arch pam-debian pam-void" ;; nirudemo) files="$files nirudemo-music.tar" ;;
    nirufm|nirueditview) files="$files $repo.desktop $repo.svg" ;; niruterm) files="$files niruterm.desktop niruterm.svg" ;;
    niruclip) files="$files niruclip-edit.desktop niruclip.svg"; case "$ver" in 0.[0-9].*|0.1[0-5].*) ;; *) files="$files niruclip-tools.desktop" ;; esac ;; nirulink) files="$files nirulink-browser nirulink-extension.crx" ;;
    nirufont) files="nirufont-$ver.tar.gz" ;; esac
  for s in "$BEFORE" "$AFTER"; do mkdir -p "$s/$repo/$ver"; done
  if [ "$old" = "$ver" ]; then
    for f in $files; do
      printf '%s %s %s\n' "$repo" "$ver" "$f" > "$BEFORE/$repo/$ver/$f"
      case "$f" in *.tar) cp "$BEFORE/$repo/$ver/$f" "$HOST/cache/assets/$(sha "$BEFORE/$repo/$ver/$f")" ;;
        *) cp "$BEFORE/$repo/$ver/$f" "$HOST/generations/g1/bin/$f" ;; esac
    done
    cp "$BEFORE/$repo/$ver/"* "$AFTER/$repo/$ver/"
  else
    echo "  $repo $old -> $ver"
    mkdir -p "$T/old/$repo"
    for f in $files; do
      gh release download "v$ver" -R "nirucon/$repo" -p "$f" -D "$BEFORE/$repo/$ver" --clobber
      gh release download "v$old" -R "nirucon/$repo" -p "$f" -D "$T/old/$repo" --clobber
      cp "$T/old/$repo/$f" "$HOST/generations/g1/bin/$f"
      cp "$BEFORE/$repo/$ver/$f" "$AFTER/$repo/$ver/$f"
      if [ "$(head -c 4 "$BEFORE/$repo/$ver/$f")" = "$(printf '\177ELF')" ]; then
        z "$BEFORE/$repo/$ver/$f" -o "$AFTER/$repo/$ver/$f.zst"
        z --patch-from="$T/old/$repo/$f" "$BEFORE/$repo/$ver/$f" -o "$AFTER/$repo/$ver/$f.from-$(sha "$T/old/$repo/$f").zst"
      fi
    done
  fi
  sums "$BEFORE/$repo/$ver"; sums "$AFTER/$repo/$ver"
done

# The fake server: logs FILE BYTES for every download.
mkdir -p "$T/bin"
cat > "$T/bin/curl" <<'CURL'
#!/bin/sh
out=; url=
while [ "$#" -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2 ;; -w|--connect-timeout|--max-time|--retry) shift 2 ;; -*) shift ;; *) url=$1; shift ;; esac
done
url=${url%%\?*}; rel=${url#https://github.com/nirucon/}; repo=${rel%%/*}; rel=${rel#*/releases/download/v}
ver=${rel%%/*}; file=${rel#*/}
[ -f "$SERVER/$repo/$ver/$file" ] || exit 22
[ "${LATENCY:-0}" = 0 ] || sleep "$LATENCY"
printf '%s %s %s\n' "$repo" "$file" "$(wc -c < "$SERVER/$repo/$ver/$file")" >> "$LOG"
cp "$SERVER/$repo/$ver/$file" "$out"
CURL
chmod +x "$T/bin/curl"
run_update() { # LABEL SERVER NIRUX [CORE]
  [ ! -d "$T/run" ] || chmod -R u+w "$T/run"
  rm -rf "$T/run"; mkdir -p "$T/run/prefix/share"
  cp -R "$HOST" "$T/run/prefix/share/nirux"
  # The archives of release FROM, as the host downloaded them.
  for f in "$T"/a-real/*.tar.xz; do
    [ -f "$f" ] && cp "$f" "$T/run/prefix/share/nirux/cache/assets/$(sha "$f")"
  done
  ln -s "$T/run/prefix/share/nirux/generations/g1" "$T/run/prefix/share/nirux/current"
  : > "$T/run/log"
  started=$(date +%s.%N)
  (
    export HOME=$T/run/home NIRUX_PREFIX=$T/run/prefix NIRUX_LIBRARY=1 NIRUX_MIRROR=none NIRUX_FETCH_ATTEMPTS=1
    export PATH="$T/bin:$PATH" SERVER=$2 LOG=$T/run/log NIRUX_CORE=${4:-off}
    mkdir -p "$HOME"
    # shellcheck disable=SC1090
    . "$3"
    WORK=$T/run/work; mkdir -p "$WORK/download"
    release_files nirux "$TO" nirux manifest config.example.toml appearance.example.toml
    for _ in staging target-apply; do
      for f in nirux-wallpapers.tar.xz nirux-terminal.tar.xz nirux-sounds.tar.xz nirux-integration.tar.xz CHANGELOG.md $SMALL; do
        release_optional_file nirux "$TO" "$f"
      done
    done
    release_optional_file nirux "$TO" nirux-manual.tar.xz
    [ -z "${4:-}" ] || stage_prefetch
    for c in $(awk 'NF == 2 && $1 != "schema" && $1 != "suite" {print $1}' "$WORK/download/nirux/manifest"); do
      stage_component_assets "$c" "$(awk -v n="$c" '$1 == n {print $2}' "$WORK/download/nirux/manifest")"
    done
  ) > "$T/run/out" 2>&1 || { echo "$1: the update failed"; tail -5 "$T/run/out"; exit 1; }
  seconds=$(awk -v a="$started" -v b="$(date +%s.%N)" 'BEGIN {printf "%.1f", b - a}')
  awk -v l="$1" -v t="$seconds" '{ s += $3; n++; if ($3 > 100000) big = big sprintf("    %-28s %9d  %s\n", $1 " " $2, $3, "") }
    END { printf "%-44s %6.2f MB in %d requests, %s s\n%s", l, s / 1048576, n, t, big }' "$T/run/log"
}
BEFORE_NIRUX=${3:-$B/nirux}
echo
run_update "before (installer $TO, real assets)" "$BEFORE" "$BEFORE_NIRUX"
run_update "after (this checkout, update pipeline)" "$AFTER" "$SOURCE/nirux"
[ -z "${NIRUX_CORE:-}" ] || run_update "core (this checkout with nirux-core)" "$AFTER" "$SOURCE/nirux" "$NIRUX_CORE"
