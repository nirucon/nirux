#!/bin/sh
# Apps in program generations (docs/design/gui-generations.md). Offline and
# hermetic: a fake release server, a temporary prefix and system root.
#   A: install, add apps (per-file, prebuilt bundle, source files, a release
#      descriptor, a needed app, system files, a default config, a data
#      directory), update one app, roll back and forward, a broken app pin,
#      remove one, doctor's link repair, uninstall.
#   B: migration from the plain files today's extras installers leave, a
#      rollback to the generation from before, and forward again.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
# The fixture releases are not signed; tests/update-pipeline.sh covers
# signatures (required by default).
export NIRUX_SIGNATURES=warn
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache XDG_DATA_HOME=$HOME/.local/share
export NIRUX_LIBRARY=1 NIRUX_TEST_AS_ROOT=1 NIRUX_WALLPAPERS=default NIRUX_APPS=pinned NIRUX_SYSTEM_BROWSER=none NIRUX_STUDIO_TUNE=0
export NIRUX_TEST_TOUCHPAD=1 NIRUX_TEST_UDEV_REPLAY=1 NIRUX_TEST_BATTERY=1
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT/etc/pam.d" "$NIRUX_SYSTEM_ROOT/usr/share/xsessions"
: > "$NIRUX_SYSTEM_ROOT/etc/pam.d/system-auth"; : > "$NIRUX_SYSTEM_ROOT/etc/pam.d/common-auth"; : > "$NIRUX_SYSTEM_ROOT/etc/pam.d/common-account"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
FIXTURE=$TEST/releases
export FIXTURE
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
platform() { :; }
TEST_OS=arch
distro() { say "$TEST_OS"; }
as_root() { "$@"; }
operation() { ( "$@" ); }
all_present() { :; }
internal_package_query all_present
command -v getconf >/dev/null 2>&1 && getconf GNU_LIBC_VERSION >/dev/null 2>&1 ||
  { echo 'app-generations: skipped (prebuilt bundles need glibc)'; exit 0; }
# Apps are added and removed with nirux extras, which lives in nirux-core.
[ -n "${NIRUX_CORE:-}" ] && [ -x "$NIRUX_CORE" ] ||
  { echo 'app-generations: skipped (nirux extras needs nirux-core: NIRUX_CORE=PATH)'; exit 0; }

# The fake release server: release assets and source archives from FIXTURE,
# every URL logged. The target installer runs in its own process and gets the
# same files through a curl on PATH.
mkdir -p "$TEST/bin"
cat > "$TEST/bin/curl" <<'EOF'
#!/bin/sh
out=; url=
while [ "$#" -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2 ;; -w|--connect-timeout|--max-time) shift 2 ;; -*) shift ;; *) url=$1; shift ;; esac
done
[ -n "$out" ] && [ -n "$url" ] || exit 22
url=${url%%\?*}
echo "$url" >> "$FIXTURE/fetched"
case "$url" in
  https://github.com/nirucon/*/releases/download/v*)
    rel=${url#https://github.com/nirucon/}; repo=${rel%%/*}; rel=${rel#*/releases/download/v}
    [ -f "$FIXTURE/$repo/$rel" ] && cp "$FIXTURE/$repo/$rel" "$out" ;;
  https://github.com/nirucon/*/archive/refs/tags/v*.tar.gz)
    rel=${url#https://github.com/nirucon/}; repo=${rel%%/*}; ver=${rel##*/v}; ver=${ver%.tar.gz}
    [ -f "$FIXTURE/$repo/source-$ver.tar.gz" ] && cp "$FIXTURE/$repo/source-$ver.tar.gz" "$out" ;;
  *) exit 22 ;;
esac
EOF
chmod +x "$TEST/bin/curl"
export PATH="$TEST/bin:$PATH" NIRUX_FETCH_ATTEMPTS=1 NIRUX_MIRROR=none
fetch() { fetch_attempts "$1" "$2" 1; }

make_binary() { { say '#!/bin/sh'; say "printf '%s\\n' '$2 $3'"; } > "$1"; chmod +x "$1"; }
checksums() { (cd "$1"; find . -type f ! -name SHA256SUMS ! -name 'source-*' | sed 's@^\./@@' | LC_ALL=C sort | xargs sha256sum > SHA256SUMS); }
sha() { sha256sum "$1" | cut -d ' ' -f1; }

# Core components, from the manifest, as in tests/integration.sh.
core_fixture() {
  repo=$1; ver=$2; dir=$FIXTURE/$repo/$ver
  mkdir -p "$dir"
  for program in $(component_files "$repo" "$ver"); do make_binary "$dir/$program" "$program" "$ver"; done
  case "$repo" in
    nirulink) printf 'Cr24 placeholder\n' > "$dir/nirulink-extension.crx" ;;
    nirulock)
      for os in arch void; do printf 'auth include system-auth\naccount include system-auth\n' > "$dir/pam-$os"; done
      printf 'auth include common-auth\naccount include common-account\n' > "$dir/pam-debian" ;;
    nirudemo)
      mkdir -p "$TEST/music/music"; printf 'OggS' > "$TEST/music/music/nirux-1-test.ogg"
      tar -cf "$dir/nirudemo-music.tar" -C "$TEST/music" music ;;
    nirufm|nirueditview|niruterm)
      printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s %%F\n' "$repo" "$repo" > "$dir/$repo.desktop"
      printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > "$dir/$repo.svg" ;;
    niruclip)
      printf '[Desktop Entry]\nType=Application\nName=Clip\nExec=niruclip edit %%F\n' > "$dir/niruclip-edit.desktop"
      printf '[Desktop Entry]\nType=Application\nName=Clip tools\nExec=niruclip tools %%F\n' > "$dir/niruclip-tools.desktop"
      printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > "$dir/niruclip.svg" ;;
    nirufont)
      # The font archive in the release layout, placeholder faces.
      mkdir -p "$TEST/font/nirufont-$ver/ttf"
      for face in NirufontMono-Regular NirufontMono-Bold NirufontSans-Regular NirufontSans-SemiBold NirufontIcons-Outline NirufontIcons-Solid NirufontElderfutharkCarved-Regular NirufontElderfutharkLine-Regular; do
        printf 'placeholder\n' > "$TEST/font/nirufont-$ver/ttf/$face.ttf"
      done
      printf '%s\n' "$ver" > "$TEST/font/nirufont-$ver/VERSION"
      tar -czf "$dir/nirufont-$ver.tar.gz" -C "$TEST/font" "nirufont-$ver" ;;
  esac
  checksums "$dir"
}
awk 'NF == 2 && $1 != "schema" && $1 != "suite" {print $1, $2}' "$SOURCE/manifest" | while read -r repo ver; do
  core_fixture "$repo" "$ver"
done
terminal_archive() { ( cd "$SOURCE" && tar -cJf "$1" terminal ); }
integration_archive() {
  build=$TEST/integration-build; rm -rf "$build"; mkdir -p "$build/polkit" "$build/checkup"
  cp -R "$SOURCE/greeters/." "$build/"
  cp "$SOURCE/polkit/49-nirux-power.rules" "$SOURCE/polkit/nirux-wifi" "$build/polkit/"
  cp "$SOURCE/checkup/nirux-checkup" "$SOURCE/checkup/nirux-autoupdate" "$SOURCE/checkup/nirux-sleep" "$build/checkup/"
  cp "$SOURCE/wallpaper/nirux-wallpaper-noir-4k.png" "$build/background.png"
  tar -cJf "$1" -C "$build" .
}

# ── App fixtures ────────────────────────────────────────────────────────────
# Per-file release with SHA256SUMS. Desktop entries may be listed as
# assets/NAME in SHA256SUMS (NIRUSEC and NIRUGAME publish them so).
perfile_app() { # NAME VERSION [assets-prefix]
  dir=$FIXTURE/$1/$2; mkdir -p "$dir"
  case "$1" in
    nplay) make_binary "$dir/nplay" NPLAY "$2"; printf '[general]\nvolume = 70\n' > "$dir/config.example.ini" ;;
    niruamp) make_binary "$dir/niruamp" NIRUAMP "$2" ;;
    niruspot) make_binary "$dir/niruspot" NIRUSPOT "$2" ;;
    niruauvi)
      make_binary "$dir/niruauvi" niruauvi "$2"
      printf '[Desktop Entry]\nType=Application\nName=NIRUAUVI\nExec=niruauvi\nIcon=niruauvi\n' > "$dir/niruauvi.desktop"
      printf '<svg xmlns="http://www.w3.org/2000/svg"><!-- %s --></svg>\n' "$2" > "$dir/niruauvi.svg" ;;
    nirusec)
      make_binary "$dir/nirusec" NIRUSEC "$2"
      printf '[Desktop Entry]\nType=Application\nName=NIRUSEC\nExec=nirusec\nIcon=nirusec\n' > "$dir/nirusec.desktop"
      printf '<svg xmlns="http://www.w3.org/2000/svg"><!-- %s --></svg>\n' "$2" > "$dir/nirusec.svg"
      printf '<?xml version="1.0"?>\n<policyconfig><!-- %s --></policyconfig>\n' "$2" > "$dir/se.nirucon.nirusec.policy" ;;
    appone)
      make_binary "$dir/appone" 'APP ONE' "$2"
      printf '[Desktop Entry]\nType=Application\nName=App One\nExec=appone --open %%F\nTryExec=appone\n' > "$dir/appone.desktop"
      printf 'bin appone\ndesktop appone.desktop\n' > "$dir/nirux-app" ;;
  esac
  (cd "$dir"; for f in *; do
     case "$f" in SHA256SUMS|source-*) continue ;; esac
     case "$f" in *.desktop|*.svg|*.policy) [ "$1" = nirusec ] && p=assets/ || p= ;; *) p= ;; esac
     printf '%s  %s%s\n' "$(sha256sum "$f" | cut -d ' ' -f1)" "$p" "$f"
   done > SHA256SUMS)
}
source_archive() { # NAME VERSION: the tag archive, with assets/
  src=$TEST/src/$1-$2; mkdir -p "$src/assets"
  printf '[Desktop Entry]\nType=Application\nName=NIRUAMP\nExec=niruamp\nIcon=niruamp\n' > "$src/assets/$1.desktop"
  printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > "$src/assets/$1.svg"
  printf 'echo never run\n' > "$src/install.sh"
  mkdir -p "$FIXTURE/$1"
  tar -czf "$FIXTURE/$1/source-$2.tar.gz" -C "$TEST/src" "$1-$2"
}
bundle_app() { # NAME VERSION: REPO-VERSION-x86_64-linux.tar.gz with a MANIFEST
  b=$TEST/bundles/$1-$2-x86_64-linux; rm -rf "$b"; mkdir -p "$b/prebuilt" "$b/assets" "$b/schema"
  make_binary "$b/prebuilt/$1" NIRUSETTINGS "$2"
  printf '[Desktop Entry]\nType=Application\nName=NIRUSETTINGS\nExec=nirusettings\nIcon=nirusettings\n\n[Desktop Action bar]\nExec=nirusettings bar\n' > "$b/assets/$1.desktop"
  printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n' > "$b/assets/$1.svg"
  printf 'schema = "%s"\n' "$2" > "$b/schema/niruwm.toml"
  printf 'echo must never run; exit 9\n' > "$b/install.sh"
  { printf 'name %s\nversion %s\narch x86_64\nglibc 2.17\n' "$1" "$2"
    (cd "$b" && find . -type f ! -name MANIFEST | sed 's@^\./@@' | LC_ALL=C sort | while read -r f; do printf 'sha256 %s %s\n' "$(sha256sum "$f" | cut -d ' ' -f1)" "$f"; done)
  } > "$b/MANIFEST"
  mkdir -p "$FIXTURE/$1/$2"
  tar -czf "$FIXTURE/$1/$2/$1-$2-x86_64-linux.tar.gz" -C "$TEST/bundles" "$1-$2-x86_64-linux"
}
perfile_app nplay 2.0.0
perfile_app niruamp 1.0.0
perfile_app niruspot 0.1.0
perfile_app niruauvi 0.1.0
source_archive niruamp 1.0.0
perfile_app nirusec 1.0.0
perfile_app appone 1.0.0
bundle_app nirusettings 1.0.0
bundle_app nirusettings 1.1.0
app_line() { # NAME VERSION
  case "$1" in
    nirusettings) printf '%s %s app repo=%s bundle=%s source=%s\n' "$1" "$2" "$1" "$(sha "$FIXTURE/$1/$2/$1-$2-x86_64-linux.tar.gz")" 0000 ;;
    niruamp) printf '%s %s app repo=%s sums=%s source=%s\n' "$1" "$2" "$1" "$(sha "$FIXTURE/$1/$2/SHA256SUMS")" "$(sha "$FIXTURE/$1/source-$2.tar.gz")" ;;
    *) printf '%s %s app repo=%s sums=%s source=0000\n' "$1" "$2" "$1" "$(sha "$FIXTURE/$1/$2/SHA256SUMS")" ;;
  esac
}
# A NIRUX release: the core of the checkout's manifest plus these app pins.
nirux_release() { # RELEASE APP:VERSION...
  rel=$1; shift
  dir=$FIXTURE/nirux/$rel; mkdir -p "$dir"
  sed "s/^VERSION=$VERSION$/VERSION=$rel/" "$SOURCE/nirux" > "$dir/nirux"; chmod +x "$dir/nirux"
  { awk 'NF == 2' "$SOURCE/manifest" | sed "s/^suite .*/suite $rel/"
    say 'nirudictate 0.4.0 vendor repo=nirudictate source=0000'
    for app in "$@"; do app_line "${app%:*}" "${app#*:}"; done
  } > "$dir/manifest"
  cp "$SOURCE/config.example.toml" "$SOURCE/appearance.example.toml" "$dir/"
  terminal_archive "$dir/nirux-terminal.tar.xz"
  integration_archive "$dir/nirux-integration.tar.xz"
  checksums "$dir"
}
nirux_release "$VERSION" nplay:2.0.0 niruspot:0.1.0 niruauvi:0.1.0 niruamp:1.0.0 nirusec:1.0.0 appone:1.0.0 nirusettings:1.0.0
nirux_release 99.0.0 nplay:2.0.0 niruspot:0.1.0 niruauvi:0.1.0 niruamp:1.0.0 nirusec:1.0.0 appone:1.0.0 nirusettings:1.1.0
# 99.1.0 pins a NIRUAMP checksum list that does not match its release.
nirux_release 99.1.0 nplay:2.0.0 niruspot:0.1.0 niruauvi:0.1.0 niruamp:1.0.0 nirusec:1.0.0 appone:1.0.0 nirusettings:1.1.0
sed -i 's/^\(niruamp .* sums=\)[0-9a-f]*/\1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/' "$FIXTURE/nirux/99.1.0/manifest"
checksums "$FIXTURE/nirux/99.1.0"

# 98.0.0 is today's installer from before this change (git main), for the
# downgrade.
if git -C "$SOURCE" cat-file -e 4d1ce6c:nirux 2>/dev/null; then
  mkdir -p "$FIXTURE/nirux/98.0.0"
  git -C "$SOURCE" show 4d1ce6c:nirux | sed "s/^VERSION=.*/VERSION=98.0.0/" > "$FIXTURE/nirux/98.0.0/nirux"
  chmod +x "$FIXTURE/nirux/98.0.0/nirux"
  git -C "$SOURCE" show 4d1ce6c:manifest | sed "s/^suite .*/suite 98.0.0/" > "$FIXTURE/nirux/98.0.0/manifest"
  # Its core components where they differ from today's (NIRUWM before 0.39.0).
  awk 'NF == 2 && $1 != "schema" && $1 != "suite" {print $1, $2}' "$FIXTURE/nirux/98.0.0/manifest" | while read -r repo ver; do
    [ -d "$FIXTURE/$repo/$ver" ] || core_fixture "$repo" "$ver"
  done
  cp "$SOURCE/config.example.toml" "$SOURCE/appearance.example.toml" "$FIXTURE/nirux/98.0.0/"
  terminal_archive "$FIXTURE/nirux/98.0.0/nirux-terminal.tar.xz"
  integration_archive "$FIXTURE/nirux/98.0.0/nirux-integration.tar.xz"
  checksums "$FIXTURE/nirux/98.0.0"
fi
DATA=$XDG_DATA_HOME
ROOT=$NIRUX_SYSTEM_ROOT
use_prefix() {
  PREFIX=$1; BIN=$PREFIX/bin; STATE=$PREFIX/share/nirux; EXTRAS_SELECTED=$STATE/extras-selected
  export NIRUX_PREFIX=$PREFIX
  rm -rf "${DATA:?}" "$XDG_CONFIG_HOME/nplay" "${ROOT:?}/usr/local" "${ROOT:?}/usr/share/polkit-1"
}
gen_version() { awk 'NR == 1 {print $2}' "$STATE/current/apps/$1" 2>/dev/null; }

# ── A: a fresh installation ─────────────────────────────────────────────────
use_prefix "$TEST/a"
operation install_or_update install --no-packages --browser none --display-manager startx --release "$VERSION" > "$TEST/a.log" 2>&1 ||
  { tail -20 "$TEST/a.log" >&2; fail 'install failed'; }
[ -d "$STATE/current/apps" ] || fail 'a new generation does not record its apps'
[ -z "$(ls "$STATE/current/apps")" ] || fail 'an app was installed without being selected'
grep -q 'appone\|nirusettings' "$FIXTURE/fetched" && fail 'an unselected app was downloaded'
gen0=$(readlink "$STATE/current")

: > "$FIXTURE/fetched"
operation extras_command install niruamp nirusettings nirusec appone > "$TEST/a-install.log" 2>&1 ||
  { cat "$TEST/a-install.log" >&2; fail 'extras install of four apps failed'; }
gen1=$(readlink "$STATE/current")
[ "$gen1" != "$gen0" ] || fail 'installing apps did not activate a new generation'
[ "$(readlink "$STATE/previous")" = "$gen0" ] || fail 'the generation without the apps is not the rollback target'
grep -qx nplay "$EXTRAS_SELECTED" || fail 'NIRUAMP did not select the NPLAY it needs'
grep -qx niruauvi "$EXTRAS_SELECTED" || fail 'NIRUAMP did not select the NIRUAUVI it needs'
# NPLAY brings its Spotify engine NIRUSPOT along.
for app in nplay:2.0.0 niruspot:0.1.0 niruauvi:0.1.0 niruamp:1.0.0 nirusec:1.0.0 appone:1.0.0 nirusettings:1.0.0; do
  [ "$(gen_version "${app%:*}")" = "${app#*:}" ] || fail "${app%:*} is not in the generation"
  [ "$(readlink "$BIN/${app%:*}")" = "$STATE/current/bin/${app%:*}" ] || fail "${app%:*} has no front link"
done
[ "$("$BIN/nirusettings" --version)" = 'NIRUSETTINGS 1.0.0' ] || fail 'the bundle program does not run'
grep -q 'must never run' "$TEST/a-install.log" && fail 'a bundle installer was run'
grep -q 'never run' "$TEST/a-install.log" && fail 'a source installer was run'
# Desktop entries: linked through current, Exec at the front link.
for entry in niruamp niruauvi nirusec appone nirusettings nplay; do
  [ "$(readlink "$DATA/applications/$entry.desktop")" = "$STATE/current/share/applications/$entry.desktop" ] ||
    fail "$entry.desktop is not linked through the active generation"
done
grep -qxF "Exec=$BIN/nirusec" "$DATA/applications/nirusec.desktop" || fail 'NIRUSEC Exec does not use the front link'
grep -qxF "Exec=$BIN/appone --open %F" "$DATA/applications/appone.desktop" || fail 'arguments after Exec were lost'
grep -qxF "TryExec=$BIN/appone" "$DATA/applications/appone.desktop" || fail 'TryExec does not use the front link'
grep -qxF "Exec=$BIN/nirusettings bar" "$DATA/applications/nirusettings.desktop" || fail 'a desktop action Exec was not rewritten'
grep -qxF 'Terminal=true' "$DATA/applications/nplay.desktop" || fail 'the NPLAY entry is not a terminal entry'
grep -qxF "Exec=$BIN/nplay" "$DATA/applications/nplay.desktop" || fail 'the NPLAY entry does not start NPLAY'
[ -e "$DATA/icons/hicolor/scalable/apps/niruamp.svg" ] || fail 'the NIRUAMP icon from its source is missing'
[ -e "$DATA/icons/hicolor/scalable/apps/nirusec.svg" ] || fail 'the NIRUSEC icon is missing'
[ -e "$DATA/icons/hicolor/scalable/apps/niruauvi.svg" ] || fail 'the NIRUAUVI icon is missing'
[ ! -e "$DATA/icons/hicolor/scalable/apps/appone.svg" ] || fail 'the descriptor did not replace the built-in facts'
[ "$(cat "$DATA/nirusettings/schema/niruwm.toml")" = 'schema = "1.0.0"' ] || fail 'the NIRUSETTINGS schema is not linked'
# A default config is copied once, private, and never replaced.
[ "$(stat -c %a "$XDG_CONFIG_HOME/nplay/config.ini")" = 600 ] || fail 'the NPLAY config was not copied with mode 600'
say 'volume = 10' > "$XDG_CONFIG_HOME/nplay/config.ini"
# System files: installed with the generation's bytes and mode.
helper=$ROOT/usr/local/libexec/nirusec-helper
policy=$ROOT/usr/share/polkit-1/actions/se.nirucon.nirusec.policy
[ -x "$helper" ] && [ "$(stat -c %a "$helper")" = 755 ] || fail 'the NIRUSEC helper was not installed 0755'
[ "$(sha "$helper")" = "$(sha "$BIN/nirusec")" ] || fail 'the helper is not the NIRUSEC program'
grep -q '1.0.0' "$policy" || fail 'the NIRUSEC policy was not installed'
# What was downloaded: the source archive only for NIRUAMP's assets; no
# source archive for anything else.
grep -q 'niruamp/archive' "$FIXTURE/fetched" || fail 'NIRUAMP assets did not come from its pinned source'
[ "$(grep -c '/archive/' "$FIXTURE/fetched")" = 1 ] || fail 'a source archive was downloaded for an app with release assets'
operation extras_command list > "$TEST/list" 2>&1
grep -q '^nirusettings *1.0.0 *1.0.0 *yes' "$TEST/list" || { cat "$TEST/list" >&2; fail 'extras list does not show the app version'; }
gen_apps_status > "$TEST/status" || fail 'the app status found a problem'
grep -qx 'app nirusec 1.0.0' "$TEST/status" || fail 'status does not list the apps'

# Rollback takes the apps away, with their links and system files.
operation rollback > /dev/null 2>&1 || fail 'rollback failed'
[ "$(readlink "$STATE/current")" = "$gen0" ] || fail 'rollback did not restore the generation without apps'
for app in nplay niruamp nirusec appone nirusettings; do
  [ ! -e "$BIN/$app" ] && [ ! -L "$BIN/$app" ] || fail "rollback left $app"
done
[ ! -L "$DATA/applications/nirusec.desktop" ] || fail 'rollback left a desktop entry'
[ ! -L "$DATA/nirusettings/schema" ] || fail 'rollback left a data link'
[ ! -e "$helper" ] && [ ! -e "$policy" ] || fail 'rollback left the system files of NIRUSEC'
[ "$(cat "$XDG_CONFIG_HOME/nplay/config.ini")" = 'volume = 10' ] || fail 'rollback touched the user config'
operation rollback > /dev/null 2>&1 || fail 'rolling forward again failed'
[ "$(readlink "$STATE/current")" = "$gen1" ] || fail 'the apps generation did not come back'
[ -x "$helper" ] && [ -L "$DATA/applications/nirusec.desktop" ] || fail 'the apps did not come back with their side effects'
[ "$(cat "$XDG_CONFIG_HOME/nplay/config.ini")" = 'volume = 10' ] || fail 'the user config was replaced'

# An update brings one app forward; unchanged apps are not downloaded again.
: > "$FIXTURE/fetched"
operation install_or_update update --no-packages --release 99.0.0 > "$TEST/a-update.log" 2>&1 ||
  { tail -20 "$TEST/a-update.log" >&2; fail 'update with apps failed'; }
grep -q 'Staged components. Validating generation' "$TEST/a-update.log" || fail 'the target installer did not stage'
[ "$(gen_version nirusettings)" = 1.1.0 ] || fail 'the update did not bring NIRUSETTINGS 1.1.0'
[ "$("$BIN/nirusettings" --version)" = 'NIRUSETTINGS 1.1.0' ] || fail 'the front link does not run the new NIRUSETTINGS'
[ "$(cat "$DATA/nirusettings/schema/niruwm.toml")" = 'schema = "1.1.0"' ] || fail 'the data directory did not follow the update'
[ "$(gen_version nirusec)" = 1.0.0 ] || fail 'NIRUSEC changed'
grep -q '/nplay/\|/nirusec/\|/appone/\|niruamp/archive' "$FIXTURE/fetched" && fail 'an unchanged app was downloaded again'
gen2=$(readlink "$STATE/current")
operation rollback > /dev/null 2>&1 || fail 'rollback after the update failed'
[ "$("$BIN/nirusettings" --version)" = 'NIRUSETTINGS 1.0.0' ] || fail 'rollback did not bring back NIRUSETTINGS 1.0.0'
[ "$(cat "$DATA/nirusettings/schema/niruwm.toml")" = 'schema = "1.0.0"' ] || fail 'the data directory did not follow the rollback'
operation rollback > /dev/null 2>&1
[ "$(readlink "$STATE/current")" = "$gen2" ] || fail 'could not roll forward to the update'

# A broken app pin never stops an update: the installed version stays.
operation install_or_update update --no-packages --release 99.1.0 > "$TEST/a-bad.log" 2>&1 ||
  { tail -20 "$TEST/a-bad.log" >&2; fail 'a broken app pin stopped the NIRUX update'; }
grep -q 'do not match the NIRUX pin' "$TEST/a-bad.log" || fail 'the checksum mismatch was not reported'
grep -q 'niruamp could not be updated; the installed 1.0.0 stays' "$TEST/a-bad.log" || fail 'the broken app was not kept'
[ "$(awk '$1 == "suite" {print $2}' "$STATE/current/manifest")" = 99.1.0 ] || fail 'the release was not activated'
[ -x "$BIN/niruamp" ] || fail 'NIRUAMP was lost'

# Removing an app is a new generation; rollback brings it back.
operation extras_command uninstall nirusec > /dev/null 2>&1 || fail 'extras uninstall failed'
[ ! -e "$BIN/nirusec" ] && [ ! -e "$helper" ] && [ ! -L "$DATA/applications/nirusec.desktop" ] || fail 'NIRUSEC was not removed'
grep -qx nirusec "$EXTRAS_SELECTED" && fail 'NIRUSEC is still selected'
operation extras_command update > "$TEST/a-eu.log" 2>&1 || { cat "$TEST/a-eu.log" >&2; fail "extras update failed"; }
[ ! -e "$BIN/nirusec" ] || fail 'extras update brought back an unselected app'
grep -q 'nirusettings 1.1.0 is current' "$TEST/a-eu.log" || fail 'extras update did not report the apps as current'

# doctor --fix puts back a deleted link.
rm -f "$DATA/applications/appone.desktop"
if gen_apps_status > "$TEST/status" 2>&1; then fail 'status missed a deleted desktop entry'; fi
apps_sync_links
gen_apps_status > /dev/null || fail 'the link was not put back'

operation uninstall > /dev/null 2>&1 || fail 'uninstall failed'
for app in nplay niruamp appone nirusettings; do [ ! -e "$BIN/$app" ] && [ ! -L "$BIN/$app" ] || fail "uninstall left $app"; done
[ -z "$(find "$DATA" -type l 2>/dev/null)" ] || fail "uninstall left links: $(find "$DATA" -type l)"
[ -f "$XDG_CONFIG_HOME/nplay/config.ini" ] || fail 'uninstall removed user config'

# ── B: migration from today's extras installers ─────────────────────────────
# Today's installers put programs in ~/.local/bin, the default prefix.
use_prefix "$HOME/.local"
operation install_or_update install --no-packages --browser none --display-manager startx --release "$VERSION" > "$TEST/b.log" 2>&1 ||
  { tail -20 "$TEST/b.log" >&2; fail 'install for the migration failed'; }
# The generation an older NIRUX made has no apps/, and the extras are plain
# files where their installers put them, a root helper among them.
old=$(readlink "$STATE/current")
rm -rf "$old/apps"
mkdir -p "$DATA/applications" "$DATA/icons/hicolor/scalable/apps" "$ROOT/usr/local/libexec" "$DATA/nirusettings/schema"
make_binary "$BIN/nirusec" NIRUSEC 0.9.0
make_binary "$BIN/nirusettings" NIRUSETTINGS 0.9.0
printf '[Desktop Entry]\nName=old NIRUSEC\nExec=%s/nirusec\n' "$BIN" > "$DATA/applications/nirusec.desktop"
printf '<svg>old</svg>\n' > "$DATA/icons/hicolor/scalable/apps/nirusec.svg"
printf 'old schema\n' > "$DATA/nirusettings/schema/niruwm.toml"
cp "$BIN/nirusec" "$ROOT/usr/local/libexec/nirusec-helper"
printf '[Desktop Entry]\nName=My own\n' > "$DATA/applications/mine.desktop"
printf 'nirusec\nnirusettings\n' > "$EXTRAS_SELECTED"
legacy_sum=$(sha "$BIN/nirusec")
[ "$(operation extras_installed_version nirusec)" = 0.9.0 ] || fail 'the pre-migration version is not read from the plain file'

# The update is run by today's installer (git main) when the checkout has it,
# exactly as on a host: it hands staging and apply to the new target.
if [ -f "$FIXTURE/nirux/98.0.0/nirux" ]; then
  migrate_with() { sh "$FIXTURE/nirux/98.0.0/nirux" update --no-packages --release 99.0.0; }
else
  migrate_with() { operation install_or_update update --no-packages --release 99.0.0; }
fi
migrate_with > "$TEST/b-update.log" 2>&1 ||
  { tail -20 "$TEST/b-update.log" >&2; fail 'the migrating update failed'; }
mig=$(readlink "$STATE/current")
[ "$(gen_version nirusec)" = 1.0.0 ] && [ "$(gen_version nirusettings)" = 1.1.0 ] || fail 'the apps were not migrated into the generation'
[ -L "$BIN/nirusec" ] && [ "$("$BIN/nirusec" --version)" = 'NIRUSEC 1.0.0' ] || fail 'the plain program was not replaced by a front link'
[ -L "$DATA/applications/nirusec.desktop" ] && [ -L "$DATA/icons/hicolor/scalable/apps/nirusec.svg" ] || fail 'the plain entry and icon were not replaced by links'
[ -L "$DATA/nirusettings/schema" ] || fail 'the plain data directory was not replaced by a link'
[ "$(sha "$ROOT/usr/local/libexec/nirusec-helper")" = "$(sha "$BIN/nirusec")" ] || fail 'the helper was not updated'
[ -f "$ROOT/usr/local/libexec/nirusec-helper.nirux-backup" ] || fail 'the helper NIRUX did not write was not saved'
[ -f "$DATA/applications/mine.desktop" ] && [ ! -L "$DATA/applications/mine.desktop" ] || fail 'an unrelated desktop entry was touched'
[ -d "$STATE/legacy-apps/nirusec" ] || fail 'the earlier files were not kept for rollback'
grep -q 'Moved nirusec into the program generations' "$TEST/b-update.log" || fail 'the migration was not reported'
grep -q "Staged components. Validating generation" "$TEST/b-update.log" || fail "the migrating update did not hand over to the target installer"

# A rollback to the generation from before puts the earlier files back, so
# the older nirux finds exactly the host it left.
operation rollback > "$TEST/b-rollback.log" 2>&1 || { cat "$TEST/b-rollback.log" >&2; fail 'rollback across the migration failed'; }
[ "$(readlink "$STATE/current")" = "$old" ] || fail 'rollback did not restore the pre-migration generation'
[ -f "$BIN/nirusec" ] && [ ! -L "$BIN/nirusec" ] || fail 'the plain NIRUSEC did not come back'
[ "$(sha "$BIN/nirusec")" = "$legacy_sum" ] || fail 'the restored NIRUSEC is not the earlier one'
[ "$("$BIN/nirusettings" --version)" = 'NIRUSETTINGS 0.9.0' ] || fail 'the plain NIRUSETTINGS did not come back'
grep -q 'old NIRUSEC' "$DATA/applications/nirusec.desktop" || fail 'the earlier desktop entry did not come back'
[ "$(cat "$DATA/icons/hicolor/scalable/apps/nirusec.svg")" = '<svg>old</svg>' ] || fail 'the earlier icon did not come back'
[ "$(cat "$DATA/nirusettings/schema/niruwm.toml")" = 'old schema' ] || fail 'the earlier data directory did not come back'
[ "$(sha "$ROOT/usr/local/libexec/nirusec-helper")" = "$legacy_sum" ] || fail 'the earlier helper did not come back'
[ ! -e "$ROOT/usr/share/polkit-1/actions/se.nirucon.nirusec.policy" ] || fail 'the policy NIRUX installed stayed'
[ ! -d "$STATE/legacy-apps/nirusec" ] || fail 'the kept files were not used up'
[ "$(operation extras_installed_version nirusec)" = 0.9.0 ] || fail 'the restored host does not report the earlier version'

# Forward again: the migration repeats.
operation rollback > /dev/null 2>&1 || fail 'rolling forward over the migration failed'
[ "$(readlink "$STATE/current")" = "$mig" ] || fail 'the migrated generation did not come back'
[ -L "$BIN/nirusec" ] && [ -L "$DATA/applications/nirusec.desktop" ] || fail 'rolling forward did not link the apps'
[ -d "$STATE/legacy-apps/nirusec" ] || fail 'rolling forward did not keep the earlier files again'
# A downgrade to a release from before apps lived in generations hands the
# apply to that older installer; the running one then puts the earlier files
# back, as a rollback does.
if [ -f "$FIXTURE/nirux/98.0.0/nirux" ]; then
  operation install_or_update update --no-packages --release 98.0.0 > "$TEST/b-down.log" 2>&1 ||
    { tail -20 "$TEST/b-down.log" >&2; fail 'the downgrade failed'; }
  [ ! -d "$STATE/current/apps" ] || fail 'the older release made an apps generation'
  [ -f "$BIN/nirusec" ] && [ ! -L "$BIN/nirusec" ] && [ "$(sha "$BIN/nirusec")" = "$legacy_sum" ] ||
    fail 'the downgrade did not put the earlier NIRUSEC back'
  grep -q 'old NIRUSEC' "$DATA/applications/nirusec.desktop" || fail 'the downgrade did not put the earlier entry back'
  operation rollback > /dev/null 2>&1 || fail 'rolling forward after the downgrade failed'
  [ "$(readlink "$STATE/current")" = "$mig" ] && [ -L "$BIN/nirusec" ] || fail 'rolling forward after the downgrade did not link the apps'
else
  echo "app-generations: downgrade skipped (a shallow checkout has no older nirux)"
fi
# Once no generation from before is left, the kept files go.
# (a fresh install also keeps the empty legacy-* generation it adopted)
rm -rf "$old" "$STATE"/generations/legacy-* "$STATE"/generations/98.0.0-*
gc_generations 5 0 > /dev/null
[ ! -d "$STATE/legacy-apps" ] || fail 'the kept files outlived the last generation from before'

echo 'app-generations: ok'
