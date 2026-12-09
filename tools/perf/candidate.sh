#!/bin/sh
# Make the release files of the checkout, as .github/workflows/release.yml
# makes them, in DIR: the gate installs the candidate from these, not from
# the published release of the same version. Files that come from component
# releases (the desktop files and icons) are taken from the published suite
# release and kept in $NIRUX_PERF_DIR/release-cache. No deltas, no zstd
# copies and no signature (the VM installs with NIRUX_SIGNATURES=warn).
#
#   tools/perf/candidate.sh DIR
set -eu
# shellcheck source=tools/perf/lib.sh
. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"
OUT=${1:?usage: candidate.sh DIR}
SUITE=$(sed -n 's/^suite //p' "$PERF_REPO/manifest")
mkdir -p "$OUT"
OUT=$(CDPATH='' cd -- "$OUT" && pwd)

pack() {
  out=$1; shift
  tar --sort=name --mtime=@1767225600 --owner=0 --group=0 --numeric-owner \
    --format=gnu --mode='u+rwX,go+rX,go-w' -cf - "$@" | xz -T1 -6 -c > "$out"
}

cache=$PERF_DIR/release-cache/$SUITE
extras='niruwallpaper.desktop niruwallpaper.png nirudisplay.desktop nirudisplay.png nirulayout.desktop nirulayout.png niruthemeselector.desktop niruthemeselector.png'
# From the component release the manifest pins (as release.yml takes them),
# so a component that is new in this suite needs no published suite yet.
# shellcheck disable=SC2086
for f in $extras; do
  repo=${f%.*}
  ver=$(awk -v n="$repo" '$1 == n {print $2}' "$PERF_REPO/manifest")
  [ -n "$ver" ] || perf_die "the manifest pins no $repo"
  mkdir -p "$cache/$repo-$ver"
  if [ ! -s "$cache/$repo-$ver/$f" ]; then
    curl -fsSL --retry 3 "https://github.com/nirucon/$repo/releases/download/v$ver/$f" -o "$cache/$repo-$ver/$f.part" ||
      perf_die "could not download $f of $repo $ver"
    mv -f "$cache/$repo-$ver/$f.part" "$cache/$repo-$ver/$f"
  fi
  cp "$cache/$repo-$ver/$f" "$cache/$f"
done

perf_say "candidate release files of NIRUX $SUITE"
cd "$PERF_REPO"
for f in nirux manifest config.example.toml appearance.example.toml CHANGELOG.md; do
  cp "$f" "$OUT/$f"
done
# shellcheck disable=SC2086
for f in $extras; do cp "$cache/$f" "$OUT/$f"; done
pack "$OUT/nirux-wallpapers.tar.xz" wallpaper/nirux-wallpaper-noir-4k.png wallpaper/nirux-wallpaper-noir-8k.png
pack "$OUT/nirux-terminal.tar.xz" terminal
pack "$OUT/nirux-sounds.tar.xz" sounds
pack "$OUT/nirux-manual.tar.xz" -C docs manual
ib=$(mktemp -d "$PERF_DIR/integration.XXXXXX")
mkdir -p "$ib/polkit" "$ib/checkup"
cp -R greeters/. "$ib/"
cp polkit/49-nirux-power.rules polkit/nirux-wifi polkit/nirux-browser-theme "$ib/polkit/"
cp checkup/nirux-checkup checkup/nirux-autoupdate checkup/nirux-sleep "$ib/checkup/"
pack "$OUT/nirux-integration.tar.xz" -C "$ib" .
rm -rf "$ib"
# The update core, built from this checkout's core/ (cached build).
(cd core && CARGO_TARGET_DIR=$PERF_DIR/core-target cargo build -q --release --locked --target x86_64-unknown-linux-musl) ||
  perf_die 'nirux-core does not build'
cp "$PERF_DIR/core-target/x86_64-unknown-linux-musl/release/nirux-core" "$OUT/nirux-core"
[ "$("$OUT/nirux-core" protocol)" = "$(sed -n 's/^NIRUX_CORE_PROTOCOL=//p' nirux)" ] ||
  perf_die 'nirux-core and nirux disagree on the protocol'
# shellcheck disable=SC2086 # file names, one per word
(cd "$OUT" && sha256sum nirux nirux-core manifest config.example.toml appearance.example.toml \
  nirux-wallpapers.tar.xz nirux-terminal.tar.xz nirux-sounds.tar.xz \
  nirux-manual.tar.xz nirux-integration.tar.xz CHANGELOG.md $extras > SHA256SUMS)
printf '%s\n' "$SUITE" > "$OUT/.suite"
