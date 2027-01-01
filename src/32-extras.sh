# The extras are pinned in the manifest, one line each after the core
# components (docs/design/gui-generations.md):
#   NAME VERSION app repo=REPO (sums=SHA256|bundle=SHA256) source=SHA256
#   NAME VERSION vendor repo=REPO source=SHA256 [bundle=SHA256]
# `app` extras live in program generations (src/53-apps.sh); `vendor` extras
# are installed by their own installer from the pinned source (or the pinned
# prebuilt bundle), as before.
#
# The logic of `nirux extras` is in nirux-core (core/src/extras.rs): the
# manifest rows, the selection, installed versions, the pinned downloads
# (several extras at once, through the content store), the vendor installers
# and uninstallers, and the extras that left the suite. This file keeps what
# needs the shell: the sudo shim the vendor installers get, apps in program
# generations (apps_rebuild), the safety snapshot and the REAPER steps after
# an update. docs/design/nirux-core.md
#
# The manifest is the one of this nirux: beside the script (a checkout, a
# staged target) or the active generation's.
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
# nirux-core extras COMMAND ARGS with this nirux's manifest, selection, state
# and sudo shim. Returns 1 without a word when no usable nirux-core is here,
# so the lookups below (status, snapshots, uninstall) only come up empty.
extras_core() {
  nirux_core_find || return 1
  "$NIRUX_CORE_BIN" extras --state "$STATE" --manifest "$(extras_manifest)" \
    --selected "$EXTRAS_SELECTED" --sudo-path "$EXTRAS_SHIM_PATH" "$@"
}
# The extras commands need nirux-core; say so instead of doing nothing.
extras_need_core() { nirux_core_need 'nirux extras'; }
# A nirux-core extras command that ends nirux when it fails, like die (the
# core printed why).
extras_run() {
  extras_need_core
  er_rc=0
  extras_core "$@" || er_rc=$?
  [ "$er_rc" != 0 ] || return 0
  extras_shim_close
  [ "$er_rc" = 1 ] || say "nirux: nirux-core extras $1 failed (status $er_rc)" >&2
  sudo_secret_forget
  exit 1
}
# NAME REPO VERSION SOURCE_SHA256 [BUNDLE_SHA256] per extra.
extras_table() { extras_core table 2>/dev/null; }
extras_row() { extras_core row "$1" 2>/dev/null; }
# app or vendor; empty for a name the manifest does not class.
extras_class() { extras_core class "$1" 2>/dev/null || :; }
# Is NAME selected? Read here, not by the core: the REAPER steps of nirux
# update ask it on any computer.
extras_selected() {
  [ -f "$EXTRAS_SELECTED" ] && awk -v n="$1" '$1 == n {found=1} END {exit found ? 0 : 1}' "$EXTRAS_SELECTED"
}
extras_installed_version() { extras_core version "$1"; }
extras_select() { extras_run select "$1"; }
extras_unselect() { extras_run unselect "$1"; }
# An app and the apps it needs (NIRUAMP plays through NPLAY).
extras_select_app() {
  extras_select "$1"
  for esa_need in $(app_spec_builtin "$1" 2>/dev/null | awk '$1 == "needs" {print $2}'); do
    extras_select "$esa_need"
  done
}
# A vendor installer calls plain `sudo`. Without a terminal (a deployment
# script, a graphical update) that sudo cannot ask, so when NIRUX already holds
# the password it hands the installer a private `sudo` that answers through
# askpass from the secret file. The password never reaches argv or the
# environment; the shim lives in a 0700 work directory of this command and is
# removed with it. With no held password nothing changes and sudo asks as
# usual. nirux-core puts EXTRAS_SHIM_PATH first on the installers' PATH.
EXTRAS_SHIM_PATH=
EXTRAS_SHIM_DIR=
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
# The shim for the installers one extras command runs, before the first.
extras_shim_open() {
  extras_shim_close
  # The shim's askpass leads to the password file: a private folder.
  private_tmp -d nirux-extra || { EXTRAS_SHIM_DIR=; return 0; }
  EXTRAS_SHIM_DIR=$PRIVATE_TMP
  extras_sudo_shim "$EXTRAS_SHIM_DIR"
}
extras_shim_close() {
  [ -z "${EXTRAS_SHIM_DIR:-}" ] || private_tmp_drop "$EXTRAS_SHIM_DIR"
  EXTRAS_SHIM_DIR=
  EXTRAS_SHIM_PATH=
}
# Extras that left the suite (NIRUORG, replaced by NIRUFM in 0.12.317) are
# removed once with the uninstaller of their last pinned source.
extras_retire() {
  extras_need_core
  [ -z "$(extras_core retire --check)" ] || extras_shim_open
  extras_run retire
  extras_shim_close
}
extras_list() { extras_run list; }
# Remove extras with their own uninstaller from the pinned source, then forget
# the selection. `--purge` is passed on. Apps leave with a new generation that
# does not hold them (nirux rollback brings them back); their data stays
# unless --purge runs the app's own uninstaller for it.
extras_uninstall() {
  extras_need_core
  eu_out=$(extras_core uninstall --apps-only "$@") || { sudo_secret_forget; exit 1; }
  eu_apps=
  for eu_name in $eu_out; do eu_apps="$eu_apps $eu_name"; done
  if [ -n "$eu_apps" ]; then
    apps_rebuild
    say "Removed$eu_apps from the active generation; nirux rollback brings them back."
  fi
  extras_shim_open
  extras_run uninstall "$@"
  extras_shim_close
}
# Install one extra: an app goes into a new generation; a vendor extra comes
# from its prebuilt bundle (x86_64 with glibc, unless
# NIRUX_EXTRAS_FROM_SOURCE=1) or its pinned source, through its installer.
extras_install_one() {
  name=$1
  extras_need_core
  extras_row "$name" >/dev/null || die "unknown extra: $name"
  if [ "$(extras_class "$name")" = app ]; then
    extras_select_app "$name"
    apps_rebuild
    installed=$(extras_installed_version "$name" 2>/dev/null || :)
    [ -n "$installed" ] || die "$name could not be installed"
    say "Installed $name $installed"
    return 0
  fi
  extras_shim_open
  extras_run install "$name"
  extras_shim_close
}
extras_install() {
  extras_need_core
  if [ "$#" -eq 0 ]; then
    # shellcheck disable=SC2046
    set -- $(awk '{print $1}' "$EXTRAS_SELECTED" 2>/dev/null || :)
  fi
  [ "$#" -gt 0 ] || die 'select an extra first, or name one: nirux extras install niruflow'
  ei_classes=$(extras_core classify "$@") || { sudo_secret_forget; exit 1; }
  # All apps asked for go into one new generation.
  ei_apps=
  ei_vendor=
  while read -r ei_name ei_class; do
    [ -n "$ei_name" ] || continue
    if [ "$ei_class" = app ]; then extras_select_app "$ei_name"; ei_apps="$ei_apps $ei_name"
    else ei_vendor="$ei_vendor $ei_name"
    fi
  done <<EOF
$ei_classes
EOF
  if [ -n "$ei_apps" ]; then
    apps_rebuild
    for name in $ei_apps; do
      installed=$(extras_installed_version "$name" 2>/dev/null || :)
      [ -n "$installed" ] || die "$name could not be installed"
      say "Installed $name $installed"
    done
  fi
  [ -n "$ei_vendor" ] || return 0
  extras_shim_open
  # shellcheck disable=SC2086 # extra names are single words
  extras_run install $ei_vendor
  extras_shim_close
}
extras_update() {
  extras_retire
  [ -f "$EXTRAS_SELECTED" ] || die 'no extras selected'
  # Vendor installers may write their config and keys.d entries, so a round
  # that installs anything starts with a snapshot.
  eu_pending=$(extras_core pending) || { sudo_secret_forget; exit 1; }
  eu_note=
  for eu_word in $eu_pending; do eu_note="$eu_note $eu_word"; done
  if [ -n "$eu_note" ]; then
    snapshot_guard extras '' '' "extras update:$eu_note"
    extras_shim_open
  fi
  # nirux-core downloads what the vendor extras need at once, then runs
  # their installers one after the other.
  extras_run update
  extras_shim_close
  # The apps normally arrive with nirux update; this makes the active
  # generation match the selection when it does not (an older host, a
  # selection changed by hand).
  eu_m=$STATE/current/manifest
  if [ -L "$STATE/current" ] && [ -n "$(awk 'NF > 2 && $3 == "app"' "$eu_m" 2>/dev/null)" ]; then
    apps_rebuild
  fi
  studio_tune
  studio_defaults
  studio_keys
}
# `nirux update` also brings the selected vendor extras (NIRUX AUDIO,
# reaper-suite, ...) to the versions this release pins, so one command
# updates everything. The nightly update leaves them (their installers may
# need sudo and take a while) and only says what to run. A failed extras
# round does not undo the update; it says how to run it again.
# NIRUX_UPDATE_EXTRAS=0 skips the step.
vendor_extras_after_update() {
  [ "${operation:-}" = update ] || return 0
  [ -z "${NIRUX_SYSTEM_ROOT:-}" ] || return 0
  [ -s "$EXTRAS_SELECTED" ] || return 0
  veu_pending=$(extras_core pending 2>/dev/null) || return 0
  veu_list=$(printf '%s\n' "$veu_pending" | awk 'NF {printf "%s%s %s", (n++ ? ", " : " "), $1, $2}')
  [ -n "$veu_list" ] || return 0
  if [ "$NIRUX_AUTO" = 1 ] || [ "${NIRUX_UPDATE_EXTRAS:-1}" = 0 ]; then
    say "Extras with a newer version:$veu_list. Run: nirux extras update"
    return 0
  fi
  say "Updating the selected extras:$veu_list"
  if ! (extras_update) 9>&-; then
    say 'The extras update did not finish; run it again with: nirux extras update'
  fi
}
# ddc (src/36-ddc.sh) is a distribution package and system setup, not a
# pinned release: it is taken out of the names before nirux-core sees them.
extras_without_ddc() {
  for ewd_name in "$@"; do [ "$ewd_name" = ddc ] || printf '%s ' "$ewd_name"; done
}
extras_has_ddc() {
  for ehd_name in "$@"; do [ "$ehd_name" != ddc ] || return 0; done
  return 1
}
extras_command() {
  action=${1:-list}
  case "$action" in
    list|status) extras_list; ddc_list_row ;;
    select|unselect)
      [ "${2:-}" != ddc ] || die "ddc is not updated like the other extras: nirux extras install ddc sets it up, nirux extras uninstall ddc removes it"
      ;;
  esac
  case "$action" in
    install|uninstall|remove)
      shift
      if extras_has_ddc "$@"; then
        # shellcheck disable=SC2046 # extra names and options are single words
        set -- $(extras_without_ddc "$@")
        if [ "$action" = install ]; then
          [ "$#" = 0 ] || extras_install "$@"
          ddc_apply
        else
          # --purge alone was meant for ddc, which has no data to purge.
          if [ "$*" = --purge ]; then set --; fi
          [ "$#" = 0 ] || extras_uninstall "$@"
          ddc_remove
        fi
        return 0
      fi
      set -- "$action" "$@" ;;
  esac
  case "$action" in
    list|status) ;;
    select)
      [ "$#" = 2 ] || die 'usage: nirux extras select NAME'
      extras_need_core
      extras_select "$2"; say "selected $2" ;;
    unselect)
      [ "$#" = 2 ] || die 'usage: nirux extras unselect NAME'
      extras_need_core
      extras_unselect "$2"; say "unselected $2" ;;
    install) shift; extras_install "$@" ;;
    update) shift; extras_update ;;
    uninstall|remove) shift; extras_uninstall "$@" ;;
    *) die 'usage: nirux extras [list|status|select NAME|unselect NAME|install [NAME...]|uninstall NAME... [--purge]|update]' ;;
  esac
}
