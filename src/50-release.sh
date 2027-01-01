# NIRUTERM 0.7.0 and later also ship nirugreet (the login banner).
NIRUGREET_SINCE=0.7.0
# NIRUCLIP 0.16.0 and later also ship the video tools' desktop entry.
NIRUCLIP_TOOLS_SINCE=0.16.0
manifest_version() {
  value=$(awk -v n="$1" '$1 == n {print $2}' "$WORK/download/nirux/manifest")
  valid_version "$value" || die "invalid manifest entry: $1"
  say "$value"
}
# component_files NAME [VERSION]: the programs a core component installs into
# the generation's bin/. Without VERSION, the newest layout.
component_files() {
  case "$1" in
    niruwm) say "niruwm niructl niruidle niruwm-session niruclipboard nirugestured" ;;
    niruterm)
      if [ -z "${2:-}" ] || version_at_least "$2" "$NIRUGREET_SINCE"; then say "niruterm niruprompt nirugreet"
      else say "niruterm niruprompt"; fi ;;
    # Fonts, not programs (src/24-fonts.sh): nothing goes to bin/.
    nirufont) : ;;
    nirulink)
      if [ -z "${2:-}" ] || version_at_least "$2" "$NIRULINK_BROWSER_SINCE"; then say "nirulink nirulink-browser"
      else say nirulink; fi ;;
    *) say "$1" ;;
  esac
}
# component_assets NAME VERSION: the release files of a core component.
component_assets() {
  case "$1" in
    niruwm) say "niruwm niructl niruidle niruwm-session niruclipboard nirugestured" ;;
    nirulock) say "nirulock pam-arch pam-debian pam-void" ;;
    nirudemo) say "nirudemo nirudemo-music.tar" ;;
    nirufm) say "nirufm nirufm.desktop nirufm.svg" ;;
    nirueditview) say "nirueditview nirueditview.desktop nirueditview.svg" ;;
    niruterm)
      if version_at_least "$2" "$NIRUGREET_SINCE"; then say "niruterm niruprompt nirugreet niruterm.desktop niruterm.svg"
      else say "niruterm niruprompt niruterm.desktop niruterm.svg"; fi ;;
    niruclip)
      if version_at_least "$2" "$NIRUCLIP_TOOLS_SINCE"; then say "niruclip niruclip-edit.desktop niruclip-tools.desktop niruclip.svg"
      else say "niruclip niruclip-edit.desktop niruclip.svg"; fi ;;
    nirufont) fonts_archive_name "$2" ;;
    nirulink)
      if version_at_least "$2" "$NIRULINK_BROWSER_SINCE"; then say "nirulink nirulink-browser nirulink-extension.crx"
      else say nirulink; fi ;;
    nirux) : ;;
    *) say "$1" ;;
  esac
}
stage_component_assets() {
  [ "$1" != nirux ] || return 0
  # shellcheck disable=SC2046 # file names, one per word
  release_files "$1" "$2" $(component_assets "$1" "$2")
}
# With nirux-core, the files of every component download at once, in
# parallel; the per-component staging below then finds them in place.
stage_prefetch() {
  nirux_core_find || return 0
  for component in $(manifest_components); do
    [ "$component" != nirux ] || continue
    component_version=$(manifest_version "$component")
    say "$component $component_version $(component_assets "$component" "$component_version")"
  done > "$WORK/core-plan"
  core_fetch --work "$WORK" --plan "$WORK/core-plan" || :
}
# The update core of the release being staged joins its generation, when the
# release has one that runs here. It was checked against the release's
# checksum list like every other file.
stage_core() {
  release_optional_file nirux "$1" nirux-core
  sc_core=$WORK/download/nirux/nirux-core
  [ -f "$sc_core" ] || return 0
  # A download is not executable (umask), and the question below would fail
  # with "permission denied": every installation made by the shell then went
  # on without its core, and nirux-core never bootstrapped itself.
  chmod 755 "$sc_core" 2>/dev/null || :
  if [ "$("$sc_core" protocol 2>/dev/null || :)" != "$NIRUX_CORE_PROTOCOL" ]; then
    say 'nirux: warning: the nirux-core of this release does not run here; the shell does its work' >&2
    return 0
  fi
  install -m 755 "$sc_core" "$WORK/generation/bin/nirux-core"
  # From here on the core of the release being installed does the work.
  NIRUX_CORE_BIN=
}
# Core components: the two-field lines. Extras (a class in the third field)
# are staged by apps_stage_all, only when selected.
manifest_components() {
  awk '$1 != "schema" && $1 != "suite" && NF == 2 {print $1}' "$WORK/download/nirux/manifest"
}
verify_staged_version() {
  staged_program=$1
  staged_version=$2
  [ -x "$WORK/generation/bin/$staged_program" ] || die "staged $staged_program is missing or not executable"
  staged_reported=$("$WORK/generation/bin/$staged_program" --version | awk '{print $2}')
  [ "$staged_reported" = "$staged_version" ] || die "$staged_program does not report expected version $staged_version"
}
# `fixaudio`, short for `nirux audio fix`: a command of its own beside nirux
# in every generation, so it is on PATH wherever nirux is.
stage_fixaudio() {
  {
    say '#!/bin/sh'
    say '# NIRUX: fixaudio is short for `nirux audio fix` (no sound anywhere).'
    say 'here=$(dirname "$0")'
    say 'if [ -x "$here/nirux" ]; then exec "$here/nirux" audio fix "$@"; fi'
    say 'exec nirux audio fix "$@"'
  } > "$1" && chmod 755 "$1" || die 'could not stage fixaudio'
}
stage_components() {
  stage_suite=$(manifest_version suite)
  # These components are part of the desktop contract even if a future manifest
  # adds more entries.
  for required in niruwm nirubar niruscreensaver nirulock nirulauncher nirunotify; do
    manifest_version "$required" >/dev/null
  done
  mkdir -p "$WORK/generation/bin"
  install -m 755 "$WORK/download/nirux/nirux" "$WORK/generation/bin/nirux"
  stage_fixaudio "$WORK/generation/bin/fixaudio"
  stage_core "$stage_suite"
  stage_prefetch
  # The manifest, not a hardcoded list in the running installer, decides which
  # components this release contains. Unknown components use the convention of
  # one release asset with the component name.
  for component in $(manifest_components); do
    [ "$component" = nirux ] && continue
    component_version=$(manifest_version "$component")
    stage_component_assets "$component" "$component_version"
    for staged_program in $(component_files "$component" "$component_version"); do
      staged_source=$WORK/download/$component/$staged_program
      [ -f "$staged_source" ] || die "release $component $component_version is missing $staged_program"
      install -m 755 "$staged_source" "$WORK/generation/bin/$staged_program"
    done
  done
  nirulink_stage_crx
  cp "$WORK/download/nirux/manifest" "$WORK/generation/manifest"
  stage_manual "$stage_suite"
  [ -f "$WORK/download/nirulock/pam-$OS" ] || die "release nirulock is missing pam-$OS"
  cp "$WORK/download/nirulock/pam-$OS" "$WORK/generation/pam"
  verify_staged_version nirux "$stage_suite"
  # Running --version also catches missing loaders/shared libraries before activation.
  for component in $(manifest_components); do
    [ "$component" = nirux ] && continue
    component_version=$(manifest_version "$component")
    case "$component" in
      niruwm)
        verify_staged_version niruwm "$component_version"
        verify_staged_version niruidle "$component_version"
        verify_staged_version niruclipboard "$component_version"
        verify_staged_version nirugestured "$component_version"
        ;;
      nirufont) fonts_verify_staged "$component_version" ;;
      *) verify_staged_version "$component" "$component_version" ;;
    esac
  done
  # The selected apps join the generation (and are verified) here too.
  apps_stage_all "$WORK/download/nirux/manifest" "$WORK/generation"
}
stage_target_release() {
  [ "$1" = 1 ] || die "unsupported staging protocol: $1"
  [ -n "${NIRUX_STAGE_WORK:-}" ] || die 'staging work directory is missing'
  WORK=$NIRUX_STAGE_WORK
  OS=${NIRUX_PROVISION_OS:-$(distro)}
  [ "$(manifest_version schema)" = 1 ] || die "unsupported manifest schema"
  [ "$(manifest_version suite)" = "$VERSION" ] || die "target installer/manifest version mismatch"
  # An older running installer does not know about rolled-back releases.
  ! rolled_back_release "$VERSION" ||
    die "NIRUX $VERSION was rolled back after two failed logins; the nightly update skips it"
  stage_components
}
apply_prepare_backup() {
  mkdir -p "$WORK/apply-backup" || die 'could not create the apply backup directory'
  APPLY_CONFIG_TARGET=$CONFDIR/config.toml
  APPLY_CONFIG_EXISTED=0
  if [ -e "$CONFDIR/config.toml" ] || [ -L "$CONFDIR/config.toml" ]; then
    if [ -L "$CONFDIR/config.toml" ]; then
      APPLY_CONFIG_TARGET=$(readlink -f "$CONFDIR/config.toml" 2>/dev/null || :)
      [ -n "$APPLY_CONFIG_TARGET" ] || die 'the configuration symlink does not resolve'
    fi
    cp -p "$APPLY_CONFIG_TARGET" "$WORK/apply-backup/config.toml" || \
      die 'could not back up the configuration before apply'
    APPLY_CONFIG_EXISTED=1
  fi
  APPLY_APPEARANCE_TARGET=$CONFDIR/appearance.toml
  APPLY_APPEARANCE_EXISTED=0
  if [ -e "$CONFDIR/appearance.toml" ] || [ -L "$CONFDIR/appearance.toml" ]; then
    if [ -L "$CONFDIR/appearance.toml" ]; then
      APPLY_APPEARANCE_TARGET=$(readlink -f "$CONFDIR/appearance.toml" 2>/dev/null || :)
      [ -n "$APPLY_APPEARANCE_TARGET" ] || die 'the appearance symlink does not resolve'
    fi
    cp -p "$APPLY_APPEARANCE_TARGET" "$WORK/apply-backup/appearance.toml" || \
      die 'could not back up the appearance file before apply'
    APPLY_APPEARANCE_EXISTED=1
  fi
}
# The target installer runs as a child of the running one: a failed apply
# puts the configuration back, and its own password file and askpass helpers
# go on every exit path too, a failing sudo and a signal included.
apply_traps() {
  trap 'apply_restore_config; sudo_secret_forget' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
}
apply_restore_config() {
  if [ "$APPLY_OK" = 1 ]; then
    rm -rf "$WORK/apply-backup"
    return 0
  fi
  if [ -n "${APPLY_CONFIG_TARGET:-}" ]; then
    if [ "${APPLY_CONFIG_EXISTED:-0}" = 1 ]; then
      cp -p "$WORK/apply-backup/config.toml" "$APPLY_CONFIG_TARGET" 2>/dev/null || :
    else
      rm -f "$APPLY_CONFIG_TARGET" 2>/dev/null || :
    fi
  fi
  if [ -n "${APPLY_APPEARANCE_TARGET:-}" ]; then
    if [ "${APPLY_APPEARANCE_EXISTED:-0}" = 1 ]; then
      cp -p "$WORK/apply-backup/appearance.toml" "$APPLY_APPEARANCE_TARGET" 2>/dev/null || :
    else
      rm -f "$APPLY_APPEARANCE_TARGET" 2>/dev/null || :
    fi
  fi
  rm -rf "$WORK/apply-backup"
  say 'Target apply failed; original configuration restored.' >&2
}
# A running installer from before snapshots hands over without one; the
# target then takes it before it changes anything.
apply_snapshot() {
  [ "$operation" = update ] && [ "${NIRUX_APPLY_SNAPSHOT:-}" != taken ] || return 0
  snapshot_guard update "$(installed_version)" "$RELEASE" ''
}
apply_target_release() {
  [ "$1" = 2 ] || die "unsupported apply protocol: $1"
  [ -n "${NIRUX_STAGE_WORK:-}" ] || die 'target apply work directory is missing'
  WORK=$NIRUX_STAGE_WORK
  OS=${NIRUX_APPLY_OS:-$(distro)}
  DM=${NIRUX_APPLY_DM:-keep}
  BROWSER_EFFECTIVE=${NIRUX_APPLY_BROWSER:-keep}
  LOCALSEND_EFFECTIVE=${NIRUX_APPLY_LOCALSEND:-yes}
  OPENCODE_EFFECTIVE=${NIRUX_APPLY_OPENCODE:-yes}
  TAILSCALE_EFFECTIVE=${NIRUX_APPLY_TAILSCALE:-keep}
  ICONS_EFFECTIVE=${NIRUX_APPLY_ICONS:-none}
  BROWSER_ADDON_EFFECTIVE=${NIRUX_APPLY_BROWSER_ADDON:-none}
  packages=${NIRUX_APPLY_PACKAGES:-1}
  operation=${NIRUX_APPLY_OPERATION:-update}
  RELEASE=${NIRUX_APPLY_RELEASE:-$(manifest_version suite)}
  [ "$(manifest_version schema)" = 1 ] || die 'unsupported manifest schema'
  [ "$(manifest_version suite)" = "$VERSION" ] || die 'target installer/manifest version mismatch'
  [ "$RELEASE" = "$VERSION" ] || die 'apply release does not match the target installer'
  [ -f "$WORK/generation/manifest" ] || die 'target apply has no staged generation'
  [ "$(awk '$1 == "suite" {print $2}' "$WORK/generation/manifest")" = "$RELEASE" ] || \
    die 'staged generation does not match the apply release'
  # The caller may predate an asset added by this target. The target owns the
  # new asset list and fetches/verifies anything it needs before changing user
  # or system files.
  release_optional_file nirux "$RELEASE" nirux-wallpapers.tar.xz
  release_optional_file nirux "$RELEASE" nirux-terminal.tar.xz
  release_optional_file nirux "$RELEASE" nirux-sounds.tar.xz
  release_optional_file nirux "$RELEASE" nirux-integration.tar.xz
  release_optional_file nirux "$RELEASE" CHANGELOG.md
  release_optional_file nirux "$RELEASE" niruwallpaper.desktop
  release_optional_file nirux "$RELEASE" niruwallpaper.png
  release_optional_file nirux "$RELEASE" nirudisplay.desktop
  release_optional_file nirux "$RELEASE" nirudisplay.png
  release_optional_file nirux "$RELEASE" nirulayout.desktop
  release_optional_file nirux "$RELEASE" nirulayout.png
  release_optional_file nirux "$RELEASE" niruthemeselector.desktop
  release_optional_file nirux "$RELEASE" niruthemeselector.png
  # The wallpaper policy is the running installer's answer. It is validated
  # here before any file changes, even when the target ships no wallpaper
  # files of its own.
  case "${NIRUX_APPLY_WALLPAPERS:-}" in
    ''|default|all) ;;
    *) die "invalid wallpaper choice: $NIRUX_APPLY_WALLPAPERS" ;;
  esac
  # A release without wallpaper files still accepts the policy, so the answer
  # outlives an update that lands between two releases carrying the set.
  wallpapers_policy=${NIRUX_APPLY_WALLPAPERS:-}
  if [ -z "$wallpapers_policy" ]; then
    wallpapers_policy_read
    wallpapers_policy=$wp_persisted
  fi
  [ -n "$wallpapers_policy" ] || wallpapers_policy=keep
  say "Applying NIRUX $RELEASE..."
  apply_snapshot
  apply_prepare_backup
  APPLY_OK=0
  apply_traps
  browser_install
  hwvideo_apply
  widevine_apply
  browser_addon_apply "${NIRUX_APPLY_BROWSER_ADDON:-$(browser_addon_policy)}"
  browser_m365_apply
  if [ "$LOCALSEND_EFFECTIVE" = yes ]; then localsend_install; else localsend_remove_managed; fi
  if [ "$OPENCODE_EFFECTIVE" = yes ]; then opencode_install; else opencode_remove_managed; fi
  share_localsend_ports || :
  ensure_user_dirs
  say 'Installing configuration and desktop assets...'
  install_config
  install_wallpapers
  # Recorded once the assets are in place: a failure before this point leaves
  # the policy file untouched, and the running installer keeps its answer.
  if [ "$wallpapers_policy" != keep ]; then
    wp_persisted=$wallpapers_policy
    wallpapers_policy_write
  fi
  wallpapers_install_bundle
  if [ "$operation" = update ]; then wallpapers_refresh_installed || :; fi
  icons_apply
  install_terminal
  install_sounds
  install_fonts
  install_music
  prepare_pam
  install_greeters "$DM"
  boot_look_apply
  sleep_apply
  amd_psr_apply
  media_apply
  spell_apply
  # A session with no NIRUX greeter still must not keep a grant from a release
  # that installed one; the helper writes nothing when no greeter is present.
  [ -n "${rule_user:-}" ] || rule_user=${SUDO_USER:-$(id -un)}
  install_wifi_rule
  install_browser_theme_rule
  install_checkup
  install_autoupdate
  install_sleep_hook
  install_sleep_no_freeze
  install_report_timer
  install_login_wallpaper_rule
  install_wallpaper_app
  install_file_manager_app
  file_manager_default
  install_viewer_app
  viewer_default
  viewer_default_phone
  install_terminal_app
  greet_apply
  install_video_editor_app
  install_display_app
  install_layout_app
  install_theme_selector_app
  register_session
  setup_dm_session
  setup_startx
  say 'Enabling session services...'
  enable_services
  install_touchpad_rule
  install_battery_rule
  install_keyboard_rule
  install_audio_qos_rule
  install_void_udev_replay
  install_void_zzz_lock
  say 'Activating the new program generation...'
  wn_previous=$(installed_version)
  [ ! -f "$WORK/download/nirux/CHANGELOG.md" ] ||
    install -m 444 "$WORK/download/nirux/CHANGELOG.md" "$WORK/generation/CHANGELOG.md" || :
  activate
  # A generation the installer of NIRUX 0.13.2 left without nirux-core gets it.
  nirux_core_heal || :
  keyboard_after_update
  theme_apps_after_update
  [ "$operation" != update ] || whats_new_record "$wn_previous" "$VERSION"
  [ "${NIRULINK_BROWSER_WROTE:-0}" != 1 ] || whats_new_add "$NIRULINK_BROWSER_NOTE"
  webapps_apply "${NIRUX_APPLY_WEBAPPS:-}" "${NIRUX_APPLY_NEXTCLOUD:-}"
  start_selected_dm
  APPLY_OK=1
  secret_traps
  rm -rf "$WORK/apply-backup"
  auto_finished
  apply_to_running_session 'Applied through the target installer.'
  refresh_running_theme
  tailscale_setup
  vendor_extras_after_update
  studio_tune
  studio_if_apply
  studio_defaults
  studio_keys
}
# Re-apply the active theme after a wallpaper set becomes available. The
# installer may run from a real session (update/manual download), where the
# window manager is already using its earlier colour fallback. A fresh install
# without DISPLAY gets the files before its first session instead.
refresh_running_theme() {
  [ -n "${DISPLAY:-}" ] || return 0
  [ -x "$BIN/niructl" ] || return 0
  "$BIN/niructl" reload >/dev/null 2>&1 || :
}

# The optional theme wallpaper set is downloaded before a fresh session starts,
# so its images are present when NIRUWM first paints the desktop. On an update
# the current session is refreshed after the new generation is activated.
wallpapers_install_bundle() {
  [ "$wallpapers_policy" = all ] || return 0
  wp_install_work=$(mktemp -d "${TMPDIR:-/tmp}/nirux-wallpapers.XXXXXX") || wp_install_work=
  if [ -n "$wp_install_work" ] && WP_WORK=$wp_install_work wallpapers_download; then
    rm -rf "$wp_install_work"
    say 'Theme wallpapers installed.'
  elif [ -n "$wp_install_work" ]; then
    rm -rf "$wp_install_work"
    say 'The theme wallpapers could not be downloaded; the themes keep their background colours.'
    say 'Try again from the launcher under Wallpaper, or: nirux wallpapers download'
  else
    say 'Could not create a temporary directory for the wallpaper download.'
  fi
}
# A named release that GitHub answers 404 for was cleaned up (each repository
# keeps its two newest releases) or never existed: say so, and name what is
# there, instead of retrying downloads. Any other answer, or none (offline, a
# mirror), goes on as before.
release_missing_check() {
  rm_code=$(curl -sS -o /dev/null -w '%{http_code}' -I -L --connect-timeout 10 --max-time 20 \
    "https://github.com/nirucon/nirux/releases/download/v$1/SHA256SUMS" 2>/dev/null || :)
  [ "$rm_code" = 404 ] || return 0
  rm_have=$(curl -fsSL --connect-timeout 10 --max-time 20 \
    'https://api.github.com/repos/nirucon/nirux/releases?per_page=5' 2>/dev/null |
    tr ',' '\n' | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -n 2 | paste -sd, - | sed 's/,/, /' || :)
  printf 'nirux: NIRUX %s is not available. Only the two newest releases are kept' "$1" >&2
  if [ -n "$rm_have" ]; then printf ': %s' "$rm_have" >&2; fi
  printf '.\n  Update to one of them, or go back to an installed version with: nirux rollback\n' >&2
  exit 1
}

stage_release() {
  if [ -z "$RELEASE" ]; then
    say 'Checking the latest NIRUX release...'
    fetch https://api.github.com/repos/nirucon/nirux/releases/latest "$WORK/latest.json"
    RELEASE=$(sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' "$WORK/latest.json" | head -n 1)
  else
    release_missing_check "$RELEASE"
  fi
  if rolled_back_release "$RELEASE"; then
    say "NIRUX $RELEASE was rolled back after two failed logins; the nightly update skips it (nirux update installs it on request)."
    exit 0
  fi
  say "Preparing NIRUX $RELEASE..."
  release_files nirux "$RELEASE" nirux manifest config.example.toml appearance.example.toml
  release_optional_file nirux "$RELEASE" nirux-wallpapers.tar.xz
  release_optional_file nirux "$RELEASE" nirux-terminal.tar.xz
  release_optional_file nirux "$RELEASE" nirux-sounds.tar.xz
  release_optional_file nirux "$RELEASE" nirux-integration.tar.xz
  release_optional_file nirux "$RELEASE" CHANGELOG.md
  release_optional_file nirux "$RELEASE" niruwallpaper.desktop
  release_optional_file nirux "$RELEASE" niruwallpaper.png
  release_optional_file nirux "$RELEASE" nirudisplay.desktop
  release_optional_file nirux "$RELEASE" nirudisplay.png
  release_optional_file nirux "$RELEASE" nirulayout.desktop
  release_optional_file nirux "$RELEASE" nirulayout.png
  release_optional_file nirux "$RELEASE" niruthemeselector.desktop
  release_optional_file nirux "$RELEASE" niruthemeselector.png
  [ "$(manifest_version schema)" = 1 ] || die "unsupported manifest schema"
  [ "$(manifest_version suite)" = "$RELEASE" ] || die "suite/manifest version mismatch"
  say 'Verifying the downloaded installer and checksums...'
  sh -n "$WORK/download/nirux/nirux"
  reported=$(sh "$WORK/download/nirux/nirux" --version | awk '{print $2}')
  [ "$reported" = "$RELEASE" ] || die 'installer/manifest version mismatch'
  APPLY_PROTOCOL=0
  apply_version=$(sh "$WORK/download/nirux/nirux" _apply-version 2>/dev/null || :)
  if [ "$apply_version" = 2 ]; then APPLY_PROTOCOL=2; fi
  # Packages come from the verified target installer and are provisioned before
  # any staged binary is executed. This lets a new shared-library dependency be
  # present when the new component is first started and version-checked. The
  # staged target resolves renames (Debian trixie's *t64 libraries) from this
  # machine's own package database, so its list is the one installed.
  if [ "$packages" = 1 ]; then
    say 'Checking required OS packages...'
    NIRUX_SYSTEM_ROOT=$ROOT NIRUX_PROVISION_OS=$OS NIRUX_PROVISION_DM=$DM NIRUX_PROVISION_BROWSER=$BROWSER_EFFECTIVE \
      sh "$WORK/download/nirux/nirux" _provision missing
  fi
  # A new target installer stages the release through a versioned handoff, so a
  # newly added component is included on the first update rather than one later.
  handoff=$(sh "$WORK/download/nirux/nirux" _handoff-version 2>/dev/null || :)
  if [ "$handoff" = 1 ]; then
    if ! NIRUX_STAGE_WORK=$WORK NIRUX_PROVISION_OS=$OS \
      sh "$WORK/download/nirux/nirux" _stage 1; then
      die 'target installer staging failed; current installation kept'
    fi
    say 'Staged components. Validating generation...'
    NIRUX_STAGE_COMPONENTS=1
  else
    stage_components
    NIRUX_STAGE_COMPONENTS=0
  fi
  [ -f "$WORK/generation/manifest" ] || die 'target installer produced no staged generation'
  [ "$(awk '$1 == "suite" {print $2}' "$WORK/generation/manifest")" = "$RELEASE" ] || \
    die 'staged generation does not match the requested release'
}
switch_link() {
  ln -s "$2" "$STATE/.$1.$$"
  mv -Tf "$STATE/.$1.$$" "$STATE/$1"
}
sync_front_links() {
  for front in "$BIN"/*; do
    [ -L "$front" ] || continue
    case "$(readlink "$front")" in
      "$STATE/current/bin/"*)
        program=${front##*/}
        [ -e "$STATE/current/bin/$program" ] || rm -f "$front"
        ;;
    esac
  done
}
activate() {
  mkdir -p "$STATE/generations" "$BIN"
  # Adopt a legacy flat installation without changing its active versions.
  if [ ! -L "$STATE/current" ]; then
    legacy=$STATE/generations/legacy-$(date +%s)-$$
    mkdir -p "$legacy/bin"
    for program in $PROGRAMS; do
      [ ! -f "$BIN/$program" ] || cp -pL "$BIN/$program" "$legacy/bin/$program"
    done
    switch_link current "$legacy"
  fi
  old=$(readlink "$STATE/current")
  # Every generation built by this installer says which apps it holds, even
  # none; a generation without apps/ predates apps in generations.
  mkdir -p "$WORK/generation/apps"
  # System files of the apps first: when sudo fails, nothing is switched.
  apps_root_sync "$WORK/generation"
  generation=$STATE/generations/$RELEASE-${WORK##*.}
  mv "$WORK/generation" "$generation"
  apps_adopt_legacy "$generation" "$old"
  # nirux-core links the generation's files into the content store, then
  # makes the same switch as below.
  ac_rc=0
  nirux_core activate --bin "$BIN" --generation "$generation" || ac_rc=$?
  [ "$ac_rc" != 1 ] || die 'could not activate the new program generation; the previous one stays active'
  if [ "$ac_rc" != 0 ]; then
    # These front links stay constant; current is the single activation point.
    # Use the staged generation rather than this installer's old PROGRAMS list so
    # a component added by the target release is linked on the first update.
    for staged in "$generation/bin"/*; do
      [ -f "$staged" ] || continue
      program=${staged##*/}
      ln -s "$STATE/current/bin/$program" "$BIN/.$program.$$"
      mv -Tf "$BIN/.$program.$$" "$BIN/$program"
    done
    switch_link previous "$old"
    switch_link current "$generation"
    sync_front_links
  fi
  apps_sync_links
  apps_configs
  apps_post "$old"
  nirulink_browser_sync "$old"
  say "Activated NIRUX $RELEASE. Previous generation retained for nirux rollback."
  gc_generations "${NIRUX_KEEP_GENERATIONS:-5}" 0 || :
}
# Remove old program generations. Kept no matter what: current, previous (the
# rollback target) and any generation a running program still executes from,
# such as a session that has not logged out since an update. Of the rest, the
# KEEP newest stay. Only directories directly under generations/ are removed.
gc_generations() {
  gc_keep=$1; gc_dry=$2
  [ -d "$STATE/generations" ] || return 0
  # Physical path: /proc/PID/exe and readlink -f report resolved paths.
  gc_dir=$(cd "$STATE/generations" && pwd -P) || return 0
  case "$gc_keep" in ''|*[!0-9]*) die 'keep must be a number' ;; esac
  # nirux-core keeps the same generations, then frees the store's files no
  # generation uses any more.
  gc_rc=0
  if [ "$gc_dry" = 1 ]; then nirux_core gc --keep "$gc_keep" --dry-run || gc_rc=$?
  else nirux_core gc --keep "$gc_keep" || gc_rc=$?; fi
  [ "$gc_rc" = 3 ] || return "$gc_rc"
  gc_current=$(readlink -f "$STATE/current" 2>/dev/null || :)
  gc_previous=$(readlink -f "$STATE/previous" 2>/dev/null || :)
  gc_running=$(for gc_exe in /proc/[0-9]*/exe; do readlink "$gc_exe" 2>/dev/null || :; done |
    sed -n "s#^\($gc_dir/[^/]*\)/.*#\1#p" | sort -u)
  gc_seen=0; gc_removed=0; gc_kept=0
  # Newest first by modification time; generation names never contain spaces.
  # shellcheck disable=SC2012
  gc_list=$(ls -1dt "$gc_dir"/*/ 2>/dev/null || :)
  for gc_gen in $gc_list; do
    gc_gen=${gc_gen%/}
    case "$gc_gen" in "$gc_dir"/*/*|"$gc_dir"/.*) continue ;; esac
    [ -d "$gc_gen" ] && [ ! -L "$gc_gen" ] || continue
    gc_seen=$((gc_seen + 1))
    gc_reason=
    if [ "$gc_gen" = "$gc_current" ]; then gc_reason=current
    elif [ "$gc_gen" = "$gc_previous" ]; then gc_reason=previous
    elif printf '%s\n' "$gc_running" | grep -qxF "$gc_gen"; then gc_reason=running
    elif [ "$gc_seen" -le "$gc_keep" ]; then gc_reason=recent
    fi
    if [ -n "$gc_reason" ]; then
      gc_kept=$((gc_kept + 1))
      [ "$gc_dry" = 1 ] && say "keep   ${gc_gen##*/} ($gc_reason)"
      continue
    fi
    if [ "$gc_dry" = 1 ]; then
      say "remove ${gc_gen##*/}"
    else
      rm -rf -- "$gc_gen"
    fi
    gc_removed=$((gc_removed + 1))
  done
  # The files apps had before they moved into generations are needed only
  # while a generation from before is left to roll back to.
  if [ "$gc_dry" != 1 ] && [ -d "$STATE/legacy-apps" ]; then
    gc_pre=0
    for gc_gen in "$gc_dir"/*/; do [ -d "${gc_gen}apps" ] || gc_pre=1; done
    [ "$gc_pre" = 1 ] || rm -rf "$STATE/legacy-apps"
  fi
  if [ "$gc_dry" = 1 ]; then
    say "Would remove $gc_removed of $gc_seen generations; $gc_kept kept."
  elif [ "$gc_removed" -gt 0 ]; then
    say "Removed $gc_removed old program generations; $gc_kept kept (current, previous, running and the $gc_keep newest)."
  fi
}
gc_command() {
  gc_keep=${NIRUX_KEEP_GENERATIONS:-5}; gc_dry=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --keep) shift; [ "$#" -gt 0 ] || die 'missing --keep value'; gc_keep=$1 ;;
      --dry-run|-n) gc_dry=1 ;;
      *) die "usage: nirux gc [--keep N] [--dry-run]" ;;
    esac
    shift
  done
  lock
  gc_generations "$gc_keep" "$gc_dry"
}
