# The extras are pinned in the manifest, one line each after the core
# components (docs/design/gui-generations.md):
#   NAME VERSION app repo=REPO (sums=SHA256|bundle=SHA256) source=SHA256
#   NAME VERSION vendor repo=REPO source=SHA256 [bundle=SHA256]
# `app` extras live in program generations (src/53-apps.sh); `vendor` extras
# are installed by their own installer from the pinned source (or the pinned
# prebuilt bundle), as before. The manifest is the one of this nirux: beside
# the script (a checkout, a staged target) or the active generation's.
extras_manifest() {
  if [ -n "${EXTRAS_MANIFEST:-}" ]; then say "$EXTRAS_MANIFEST"; return 0; fi
  em_fallback=
  for em_file in "$(dirname "$0")/manifest" "$STATE/current/manifest"; do
    [ -f "$em_file" ] || continue
    [ -n "$em_fallback" ] || em_fallback=$em_file
    if [ "$(awk '$1 == "suite" {print $2}' "$em_file")" = "$VERSION" ]; then say "$em_file"; return 0; fi
  done
  [ -z "$em_fallback" ] || say "$em_fallback"
}
# NAME REPO VERSION SOURCE_SHA256 [BUNDLE_SHA256], the row format the extras
# commands use. Only vendor extras carry a bundle: an app never runs an
# installer.
extras_table() {
  et_m=$(extras_manifest)
  [ -n "$et_m" ] || return 0
  awk 'NF > 2 && ($3 == "app" || $3 == "vendor") {
    repo = $1; src = "-"; bundle = ""
    for (i = 4; i <= NF; i++) {
      eq = index($i, "="); k = substr($i, 1, eq - 1); v = substr($i, eq + 1)
      if (k == "repo") repo = v; else if (k == "source") src = v; else if (k == "bundle" && $3 == "vendor") bundle = v
    }
    print $1, repo, $2, src (bundle == "" ? "" : " " bundle)
  }' "$et_m"
}
# app or vendor; empty for a name the manifest does not class.
extras_class() {
  ec_m=$(extras_manifest)
  [ -n "$ec_m" ] || return 0
  mf_class "$ec_m" "$1"
}
# Extras that left the suite. Each is removed once with the uninstaller of
# its last pinned source: NIRUORG was replaced by NIRUFM (0.12.317).
extras_retired_table() {
  say 'niruorg niruorg 0.6.1 d012b5802fdf1253bb887c50395a2d611cd4958c43cad57650a0752bdefd1138'
}
extras_retire() {
  extras_retired_table | while read -r name repo version expected; do
    installed=$(extras_installed_version "$name" 2>/dev/null || :)
    if [ -z "$installed" ]; then
      extras_unselect "$name" >/dev/null 2>&1 || :
      continue
    fi
    say "$name left the suite (NIRUFM replaces it); removing it with its $version uninstaller."
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/nirux-extra.XXXXXX") || continue
    archive=$tmp/$repo.tar.gz
    if ! fetch "https://github.com/nirucon/$repo/archive/refs/tags/v$version.tar.gz" "$archive" ||
       [ "$(sha256sum "$archive" | awk '{print $1}')" != "$expected" ] ||
       ! tar -xzf "$archive" -C "$tmp"; then
      rm -rf "$tmp"; say "could not fetch the $name uninstaller; it stays installed"; continue
    fi
    src=$(find "$tmp" -mindepth 1 -maxdepth 1 -type d | head -n 1)
    extras_sudo_shim "$tmp"
    if [ -f "$src/uninstall.sh" ] && ( cd "$src" && extras_consent && PATH="$EXTRAS_SHIM_PATH$HOME/.local/bin:$PATH" bash ./uninstall.sh ); then
      extras_unselect "$name" >/dev/null 2>&1 || :
      say "Removed $name."
    else
      say "the $name uninstaller failed; it stays installed"
    fi
    rm -rf "$tmp"
  done
}
extras_row() {
  extras_table | awk -v n="$1" '$1 == n {print; found=1} END {exit found ? 0 : 1}'
}
extras_selected() {
  [ -f "$EXTRAS_SELECTED" ] && awk -v n="$1" '$1 == n {found=1} END {exit found ? 0 : 1}' "$EXTRAS_SELECTED"
}
extras_select() {
  name=$1
  extras_row "$name" >/dev/null || die "unknown extra: $name"
  mkdir -p "$STATE"
  touch "$EXTRAS_SELECTED"
  grep -qxF "$name" "$EXTRAS_SELECTED" 2>/dev/null || printf '%s\n' "$name" >> "$EXTRAS_SELECTED"
  LC_ALL=C sort -u "$EXTRAS_SELECTED" -o "$EXTRAS_SELECTED" 2>/dev/null || :
}
# An app and the apps it needs (NIRUAMP plays through NPLAY).
extras_select_app() {
  extras_select "$1"
  for esa_need in $(app_spec_builtin "$1" 2>/dev/null | awk '$1 == "needs" {print $2}'); do
    extras_select "$esa_need"
  done
}
extras_unselect() {
  [ -f "$EXTRAS_SELECTED" ] || return 0
  awk -v n="$1" '$1 != n' "$EXTRAS_SELECTED" > "$EXTRAS_SELECTED.tmp.$$" &&
    mv -f "$EXTRAS_SELECTED.tmp.$$" "$EXTRAS_SELECTED" || {
      rm -f "$EXTRAS_SELECTED.tmp.$$"; die 'could not update extras selection'
    }
}
extras_installed_version() {
  name=$1
  # An app is what the active generation holds; once apps live in
  # generations, a plain file of the same name is not it.
  if [ -d "$STATE/current/apps" ] && [ "$(extras_class "$name")" = app ]; then
    [ -f "$STATE/current/apps/$name" ] || return 1
    awk 'NR == 1 {print $2}' "$STATE/current/apps/$name"
    return 0
  fi
  bin=
  if [ -x "$HOME/.local/bin/$name" ]; then bin=$HOME/.local/bin/$name
  elif command -v "$name" >/dev/null 2>&1; then bin=$(command -v "$name")
  fi
  [ -n "$bin" ] || return 1
  # The first non-empty line names the version ("NIRUSID 0.1.1"); later
  # lines may describe libraries ("libsidplayfp 2.12.0 with reSIDfp"). The
  # whole output is read so the program never sees a closed pipe.
  "$bin" --version 2>/dev/null | awk 'NF && v == "" {v=$NF} END {print v}'
}
extras_list() {
  printf '%-12s %-9s %-12s %s\n' NAME PINNED INSTALLED SELECTED
  extras_table | while read -r name _repo version _sha; do
    installed=$(extras_installed_version "$name" 2>/dev/null || :)
    selected=no
    extras_selected "$name" && selected=yes
    printf '%-12s %-9s %-12s %s\n' "$name" "$version" "${installed:--}" "$selected"
  done
}
# A vendor installer calls plain `sudo`. Without a terminal (a deployment
# script, a graphical update) that sudo cannot ask, so when NIRUX already holds
# the password it hands the installer a private `sudo` that answers through
# askpass from the secret file. The password never reaches argv or the
# environment; the shim lives in the extra's 0700 work directory and is removed
# with it. With no held password nothing changes and sudo asks as usual.
EXTRAS_SHIM_PATH=
extras_sudo_shim() {
  EXTRAS_SHIM_PATH=
  [ "$(id -u)" != 0 ] || return 0
  real_sudo=$(command -v sudo 2>/dev/null) || return 0
  # No `sudo -n` shortcut: a timestamp NIRUX created can be keyed to its own
  # process and still refuse the installer's sudo.
  if [ -z "${SUDO_SECRET:-}" ] && ! sudo_secret_file; then
    # No terminal and no password: every sudo the vendor installer runs fails
    # with "a terminal is required", and pam_faillock counts each of them.
    # Three extras in a row locked the account for ten minutes, the lock
    # screen included (seen on Arch). Answer such a sudo here instead, unless
    # sudo works without a password for this user.
    [ -t 0 ] && return 0
    mkdir -p "$1/.sudo" && chmod 700 "$1/.sudo" || return 0
    {
      printf '#!/bin/sh\n'
      printf '"%s" -n "$@" 2>/dev/null && exit 0\n' "$real_sudo"
      printf 'echo "nirux: this extra needs sudo, and there is no terminal to ask for the password." >&2\n'
      printf 'echo "nirux: run nirux extras install in a terminal." >&2\n'
      printf 'exit 1\n'
    } > "$1/.sudo/sudo" || return 0
    chmod 700 "$1/.sudo/sudo" || return 0
    EXTRAS_SHIM_PATH="$1/.sudo:"
    return 0
  fi
  if [ -z "${SUDO_SECRET_FILE:-}" ] || [ ! -f "$SUDO_SECRET_FILE" ]; then
    sudo_secret_keep "$SUDO_SECRET" >/dev/null 2>&1 || return 0
  fi
  mkdir -p "$1/.sudo" && chmod 700 "$1/.sudo" || return 0
  printf '#!/bin/sh\ncat "%s"\n' "$SUDO_SECRET_FILE" > "$1/.sudo/askpass" || return 0
  cat > "$1/.sudo/sudo" <<EOF || return 0
#!/bin/sh
for a in "\$@"; do
  case \$a in -S|--stdin|-A|--askpass) exec "$real_sudo" "\$@" ;; -*) ;; *) break ;; esac
done
SUDO_ASKPASS="$1/.sudo/askpass" exec "$real_sudo" -A "\$@"
EOF
  chmod 700 "$1/.sudo/sudo" "$1/.sudo/askpass" || return 0
  EXTRAS_SHIM_PATH="$1/.sudo:"
}
# Download the pinned source of an extra and verify it against the pin. Sets
# repo, version, tmp (the work directory to remove) and src (the unpacked tree).
extras_fetch() {
  row=$(extras_row "$1") || die "unknown extra: $1"
  repo=$(printf '%s\n' "$row" | awk '{print $2}')
  version=$(printf '%s\n' "$row" | awk '{print $3}')
  expected=$(printf '%s\n' "$row" | awk '{print $4}')
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/nirux-extra.XXXXXX") || die 'could not create extras work directory'
  archive=$tmp/$repo.tar.gz
  url="https://github.com/nirucon/$repo/archive/refs/tags/v$version.tar.gz"
  say "Downloading $repo $version ..."
  if ! fetch "$url" "$archive"; then rm -rf "$tmp"; die "could not download $repo $version"; fi
  actual=$(sha256sum "$archive" | awk '{print $1}')
  if [ "$actual" != "$expected" ]; then rm -rf "$tmp"; die "checksum mismatch for $repo $version; nothing changed"; fi
  if ! tar -xzf "$archive" -C "$tmp"; then rm -rf "$tmp"; die "could not unpack $repo $version"; fi
  src=$(find "$tmp" -mindepth 1 -maxdepth 1 -type d | head -n 1)
  [ -n "$src" ] || { rm -rf "$tmp"; die "$repo $version is empty"; }
}
# Asking for an extra is the consent to install its packages. With a terminal
# the vendor installer still asks as usual; without one (a deployment, a
# graphical update) it cannot ask, so it is told that the answer is yes.
extras_consent() {
  if [ -t 0 ]; then unset NIRUX_ASSUME_YES; else NIRUX_ASSUME_YES=1; export NIRUX_ASSUME_YES; fi
}
# Remove an extra with its own uninstaller from the pinned source, then forget
# the selection. `--purge` is passed on; an uninstaller without purge support
# keeps its data, as its README describes.
extras_uninstall() {
  purge=
  names=
  for argument in "$@"; do
    case "$argument" in
      --purge) purge=--purge ;;
      -*) die "unknown option: $argument" ;;
      *) names="$names $argument" ;;
    esac
  done
  [ -n "$names" ] || die 'usage: nirux extras uninstall NAME... [--purge]'
  # Apps leave with a new generation that does not hold them (nirux rollback
  # brings them back); their data stays unless --purge runs the app's own
  # uninstaller for it.
  eu_apps=
  for name in $names; do
    extras_row "$name" >/dev/null || die "unknown extra: $name"
    [ "$(extras_class "$name")" = app ] || continue
    eu_apps="$eu_apps $name"
    extras_unselect "$name"
  done
  if [ -n "$eu_apps" ]; then
    apps_rebuild
    say "Removed$eu_apps from the active generation; nirux rollback brings them back."
  fi
  for name in $names; do
    case " $eu_apps " in
      *" $name "*)
        [ -n "$purge" ] || continue
        extras_fetch "$name"
        if [ -f "$src/uninstall.sh" ]; then
          extras_sudo_shim "$tmp"
          ( cd "$src" && extras_consent && PATH="$EXTRAS_SHIM_PATH$HOME/.local/bin:$PATH" bash ./uninstall.sh --purge ) ||
            say "the $name uninstaller could not remove all of its data"
        fi
        rm -rf "$tmp"
        continue ;;
    esac
    extras_row "$name" >/dev/null || die "unknown extra: $name"
    extras_fetch "$name"
    [ -f "$src/uninstall.sh" ] || { rm -rf "$tmp"; die "$repo $version has no uninstaller; see its README"; }
    say "Removing $name with its $version uninstaller${purge:+ (purge)}."
    extras_sudo_shim "$tmp"
    # shellcheck disable=SC2086 # purge is empty or one fixed word
    if ! ( cd "$src" && extras_consent && PATH="$EXTRAS_SHIM_PATH$HOME/.local/bin:$PATH" bash ./uninstall.sh $purge ); then
      rm -rf "$tmp"; die "$name uninstaller failed"
    fi
    rm -rf "$tmp"
    extras_unselect "$name"
    say "Removed $name; it is no longer selected for updates."
  done
}
# Install a compiled extra from its prebuilt release bundle: the program is
# built once by the extra's release workflow (Debian 12, glibc 2.36) instead
# of by cargo on every computer. Used when the pin carries the bundle's
# SHA-256, this is x86_64 with glibc, and NIRUX_EXTRAS_FROM_SOURCE is not 1.
# The download is checked against the pin before it is unpacked; a bundle
# that cannot be fetched, does not match, needs a newer glibc or whose
# installer fails returns 1, and the caller builds from the pinned source.
# Sets tmp (the work directory, which the caller removes) like extras_fetch.
extras_prebuilt() {
  row=$(extras_row "$1") || return 1
  repo=$(printf '%s\n' "$row" | awk '{print $2}')
  version=$(printf '%s\n' "$row" | awk '{print $3}')
  bundle_sha=$(printf '%s\n' "$row" | awk '{print $5}')
  tmp=
  [ "${NIRUX_EXTRAS_FROM_SOURCE:-0}" != 1 ] || return 1
  case "$bundle_sha" in *[!0-9a-f]*|'') return 1 ;; esac
  [ "${#bundle_sha}" = 64 ] || return 1
  [ "${NIRUX_EXTRAS_ARCH:-$(uname -m)}" = x86_64 ] || return 1
  host_glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
  [ -n "$host_glibc" ] || return 1
  bundle=$repo-$version-x86_64-linux
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/nirux-extra.XXXXXX") || { tmp=; return 1; }
  say "Downloading $repo $version (prebuilt) ..."
  if ! fetch "https://github.com/nirucon/$repo/releases/download/v$version/$bundle.tar.gz" "$tmp/$bundle.tar.gz"; then
    say "$repo $version: the prebuilt bundle could not be downloaded; building from source."
    return 1
  fi
  if [ "$(sha256sum "$tmp/$bundle.tar.gz" | awk '{print $1}')" != "$bundle_sha" ]; then
    say "$repo $version: the prebuilt bundle does not match its pin; building from source."
    return 1
  fi
  if ! tar -xzf "$tmp/$bundle.tar.gz" -C "$tmp" || [ ! -f "$tmp/$bundle/install.sh" ] || [ ! -f "$tmp/$bundle/MANIFEST" ]; then
    say "$repo $version: the prebuilt bundle is incomplete; building from source."
    return 1
  fi
  rm -f "$tmp/$bundle.tar.gz"
  floor=$(awk '$1 == "glibc" {print $2}' "$tmp/$bundle/MANIFEST")
  if [ -z "$floor" ] || ! version_at_least "$host_glibc" "$floor"; then
    say "$repo $version: the prebuilt programs need glibc ${floor:-?} (this computer has $host_glibc); building from source."
    return 1
  fi
  say "Installing $repo $version (prebuilt)."
  extras_sudo_shim "$tmp"
  if ! ( cd "$tmp/$bundle" && extras_consent && PATH="$EXTRAS_SHIM_PATH$HOME/.local/bin:$PATH" bash ./install.sh --prebuilt "$tmp/$bundle" ); then
    say "the prebuilt $repo installer failed; building from source."
    return 1
  fi
}
extras_install_one() {
  name=$1
  extras_row "$name" >/dev/null || die "unknown extra: $name"
  if [ "$(extras_class "$name")" = app ]; then
    extras_select_app "$name"
    apps_rebuild
    installed=$(extras_installed_version "$name" 2>/dev/null || :)
    [ -n "$installed" ] || die "$name could not be installed"
    say "Installed $name $installed"
    return 0
  fi
  if ! extras_prebuilt "$name"; then
    [ -z "$tmp" ] || rm -rf "$tmp"
    extras_fetch "$name"
    [ -f "$src/install.sh" ] || { rm -rf "$tmp"; die "$repo $version has no installer"; }
    say "Installing $repo $version (the vendor installer may ask for confirmation)."
    extras_sudo_shim "$tmp"
    if ! ( cd "$src" && extras_consent && PATH="$EXTRAS_SHIM_PATH$HOME/.local/bin:$PATH" bash ./install.sh ); then rm -rf "$tmp"; die "$repo installer failed; existing data was not intentionally removed"; fi
  fi
  installed=$(extras_installed_version "$name" 2>/dev/null || :)
  if [ -z "$installed" ]; then rm -rf "$tmp"; die "$repo installed without a working $name command"; fi
  rm -rf "$tmp"
  extras_select "$name"
  say "Installed $name $installed"
}
extras_install() {
  if [ "$#" -eq 0 ]; then
    # shellcheck disable=SC2046
    set -- $(awk '{print $1}' "$EXTRAS_SELECTED" 2>/dev/null || :)
  fi
  [ "$#" -gt 0 ] || die 'select an extra first, or name one: nirux extras install niruflow'
  # All apps asked for go into one new generation.
  ei_apps=
  for name in "$@"; do
    extras_row "$name" >/dev/null || die "unknown extra: $name"
    if [ "$(extras_class "$name")" = app ]; then extras_select_app "$name"; ei_apps="$ei_apps $name"; fi
  done
  if [ -n "$ei_apps" ]; then
    apps_rebuild
    for name in $ei_apps; do
      installed=$(extras_installed_version "$name" 2>/dev/null || :)
      [ -n "$installed" ] || die "$name could not be installed"
      say "Installed $name $installed"
    done
  fi
  for name in "$@"; do
    [ "$(extras_class "$name")" = app ] || extras_install_one "$name"
  done
}
extras_update() {
  extras_retire
  [ -f "$EXTRAS_SELECTED" ] || die 'no extras selected'
  # Vendor installers may write their config and keys.d entries, so a round
  # that installs anything starts with a snapshot.
  extras_pending=
  while read -r name; do
    row=$(extras_row "$name" 2>/dev/null) || continue
    pinned=$(printf '%s\n' "$row" | awk '{print $3}')
    [ "$(extras_installed_version "$name" 2>/dev/null || :)" = "$pinned" ] || extras_pending="$extras_pending $name $pinned"
  done < "$EXTRAS_SELECTED"
  [ -z "$extras_pending" ] || snapshot_guard extras '' '' "extras update:$extras_pending"
  while read -r name; do
    [ -n "$name" ] || continue
    [ "$(extras_class "$name")" != app ] || continue
    row=$(extras_row "$name") || continue
    pinned=$(printf '%s\n' "$row" | awk '{print $3}')
    installed=$(extras_installed_version "$name" 2>/dev/null || :)
    if [ "$installed" = "$pinned" ]; then say "$name $installed is current"; else extras_install_one "$name"; fi
  done < "$EXTRAS_SELECTED"
  # The apps normally arrive with nirux update; this makes the active
  # generation match the selection when it does not (an older host, a
  # selection changed by hand).
  eu_m=$STATE/current/manifest
  if [ -L "$STATE/current" ] && [ -n "$(awk 'NF > 2 && $3 == "app"' "$eu_m" 2>/dev/null)" ]; then
    apps_rebuild
  fi
  studio_tune
  studio_defaults
}
extras_command() {
  action=${1:-list}
  case "$action" in
    list|status) extras_list ;;
    select)
      [ "$#" = 2 ] || die 'usage: nirux extras select NAME'
      extras_select "$2"; say "selected $2" ;;
    unselect)
      [ "$#" = 2 ] || die 'usage: nirux extras unselect NAME'
      extras_unselect "$2"; say "unselected $2" ;;
    install) shift; extras_install "$@" ;;
    update) shift; extras_update ;;
    uninstall|remove) shift; extras_uninstall "$@" ;;
    *) die 'usage: nirux extras [list|status|select NAME|unselect NAME|install [NAME...]|uninstall NAME... [--purge]|update]' ;;
  esac
}

