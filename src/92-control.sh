# ── A control host: the fleet commands without the desktop ─────────────────
# `nirux control install` puts only what steers the fleet on a machine that
# is not a NIRUX desktop (the control plane): this script and the static
# nirux-core of one NIRUX release, both checked like an update checks them
# (the release's signed SHA256SUMS, then each file's checksum), in
# ~/.local/share/nirux-control/vX/, with ~/.local/bin/nirux and
# ~/.local/bin/nirux-core pointing at the current one. No desktop parts, no
# system change, no sudo, nothing that starts by itself.
#
# There `nirux sleep` and `nirux fleet` work as on a desktop; every other
# command refuses. `nirux sleep --here` answers "blocked" (a control host is
# never put to sleep by another machine), and the probes of `nirux sleep`
# and `nirux fleet` on other machines see no NIRUX on it.
#
# `nirux control update` installs the latest NIRUX release's pair when it is
# newer; `--auto` asks GitHub at most every six hours (for a timer or the
# pending rollout). The previous version stays beside it for one update.
NIRUX_CONTROL_BASE=${NIRUX_CONTROL_BASE:-https://github.com/nirucon/nirux/releases/download}
control_usage() {
  say "NIRUX $VERSION (control host: fleet commands only)"
  say "Usage: nirux sleep [HOST...|--idle] [--dry-run] [--force] [--yes] [--verbose]"
  say "       nirux wake HOST [--timeout SECONDS] | --list"
  say "       nirux fleet [status [--json]|update HOST...|--all|--behind|top|...]"
  say "       nirux control status|update [--auto]|install [--version X]|remove"
  say "The NIRUX desktop is not installed here; see nirux manual fleet (on a desktop) or docs/manual/11-updates.md."
}
control_main() {
  case "${1:-}" in
    sleep)
      shift
      for cm_arg in "$@"; do
        case "$cm_arg" in --here)
          # Never suspended from another machine: there is no desktop to
          # put to sleep here, and this machine steers the others.
          say 'sleep=1'
          say 'session=0'
          say 'block=NIRUX control host (no desktop)'
          say 'can=no'
          say 'method=none'
          case " $* " in *" --check "*) ;; *) say 'result=blocked' ;; esac
          return 0 ;;
        esac
      done
      sleep_fleet_command "$@" ;;
    fleet) shift; fleet_command "$@" ;;
    wake)
      shift
      # --setup changes this machine; a control host is never woken.
      [ "${1:-}" != --setup ] || die 'nirux wake --setup runs on a NIRUX desktop (a control host is never asleep)'
      wake_command "$@" ;;
    control) shift; control_command "$@" ;;
    --version) say "NIRUX $VERSION (control host)" ;;
    --help|help|'') control_usage ;;
    *) die "this is a NIRUX control host (fleet commands only): $1 needs the NIRUX desktop. Try nirux sleep, nirux fleet or nirux control." ;;
  esac
}
control_installed_version() {
  cv_link=$(readlink "$NIRUX_CONTROL_DIR/current" 2>/dev/null) || return 1
  cv_version=${cv_link##*/}
  cv_version=${cv_version#v}
  valid_version "$cv_version" || return 1
  say "$cv_version"
}
control_command() {
  cc_sub=${1:-status}
  [ "$#" = 0 ] || shift
  case "$cc_sub" in
    install) control_install "$@" ;;
    update) control_update "$@" ;;
    status) [ "$#" = 0 ] || die 'control status takes no arguments'; control_status ;;
    remove) [ "$#" = 0 ] || die 'control remove takes no arguments'; control_remove ;;
    -h|--help|help) control_usage ;;
    *) die "unknown control command: $cc_sub (install, update, status or remove)" ;;
  esac
}
# A NIRUX desktop is never turned into a control host, and a nirux that is
# not ours is never replaced.
control_refuse_desktop() {
  if [ -e "$PREFIX/share/nirux/current" ] || [ -L "$PREFIX/share/nirux/current" ]; then
    die 'NIRUX is installed here as a desktop; it already has nirux sleep and nirux fleet (nirux control is for a machine without the desktop)'
  fi
  for cr_name in nirux nirux-core; do
    cr_path=$BIN/$cr_name
    [ -e "$cr_path" ] || [ -L "$cr_path" ] || continue
    case "$(readlink "$cr_path" 2>/dev/null || :)" in
      "$NIRUX_CONTROL_DIR"/current/*) ;;
      *) die "$cr_path exists and is not a NIRUX control host link; move it away first" ;;
    esac
  done
}
# --from DIR installs a local build instead (DIR holds nirux, nirux-core and
# their SHA256SUMS, as a release has them): checksums only, no signature;
# the next `nirux control update` replaces it with the signed release.
control_install() {
  ci_version=$VERSION
  CONTROL_FROM=
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --version) [ "$#" -ge 2 ] || die '--version needs a version'; ci_version=${2#v}; shift 2 ;;
      --from) [ "$#" -ge 2 ] || die '--from needs a folder'; CONTROL_FROM=$2; shift 2 ;;
      *) die "unknown control install option: $1" ;;
    esac
  done
  if [ -n "$CONTROL_FROM" ]; then
    [ -f "$CONTROL_FROM/nirux" ] || die "no nirux in $CONTROL_FROM"
    ci_version=$(sed -n 's/^VERSION=//p' "$CONTROL_FROM/nirux" | head -n 1)
  fi
  valid_version "$ci_version" || die "invalid version: $ci_version"
  control_refuse_desktop
  control_put "$ci_version"
}
# Fetch (or take from CONTROL_FROM), check and switch to VERSION.
control_put() {
  cp_version=$1
  cp_dir=$NIRUX_CONTROL_DIR/v$cp_version
  mkdir -p "$NIRUX_CONTROL_DIR"
  cp_work=$(mktemp -d "$NIRUX_CONTROL_DIR/.work.XXXXXX") || die "cannot write $NIRUX_CONTROL_DIR"
  cp_base=$NIRUX_CONTROL_BASE/v$cp_version
  cp_rc=0
  # A subshell: a failed check ends only this attempt, and the folder goes.
  # The control host always needs a valid signature.
  (
    NIRUX_SIGNATURES=require
    if [ -n "${CONTROL_FROM:-}" ]; then
      for cp_file in SHA256SUMS nirux nirux-core; do
        cp "$CONTROL_FROM/$cp_file" "$cp_work/$cp_file" || die "no $cp_file in $CONTROL_FROM"
      done
      for cp_file in nirux nirux-core; do verify "$cp_work" "$cp_file"; done
    else
      fetch "$cp_base/SHA256SUMS" "$cp_work/SHA256SUMS" || die "cannot download the checksums of NIRUX $cp_version"
      release_signature "$cp_work" "$cp_base" nirux "$cp_version"
      [ "${RS_STATE:-}" = signed ] || [ "${RS_STATE:-}" = cached ] ||
        die "the signature of NIRUX $cp_version could not be checked (install minisign, or OpenSSL 3)"
      for cp_file in nirux nirux-core; do
        fetch "$cp_base/$cp_file" "$cp_work/$cp_file" || die "cannot download $cp_file of NIRUX $cp_version"
        verify "$cp_work" "$cp_file"
      done
    fi
    chmod 755 "$cp_work/nirux" "$cp_work/nirux-core"
    # A release from before control hosts would run as a desktop nirux.
    grep -q '^control_main()' "$cp_work/nirux" ||
      die "NIRUX $cp_version has no control host support (it came with NIRUX 0.15.44)"
    [ "$(sed -n 's/^VERSION=//p' "$cp_work/nirux" | head -n 1)" = "$cp_version" ] ||
      die "the nirux of NIRUX $cp_version names another version"
    "$cp_work/nirux-core" protocol >/dev/null 2>&1 ||
      die "nirux-core of NIRUX $cp_version does not run on this computer"
  ) || cp_rc=$?
  if [ "$cp_rc" != 0 ]; then
    rm -rf "$cp_work"
    exit "$cp_rc"
  fi
  rm -rf "$cp_dir.new"
  mkdir -p "$cp_dir.new/bin"
  mv "$cp_work/nirux" "$cp_dir.new/nirux"
  mv "$cp_work/nirux-core" "$cp_dir.new/bin/nirux-core"
  mv "$cp_work/SHA256SUMS" "$cp_dir.new/SHA256SUMS"
  rm -rf "$cp_work"
  cp_previous=$(control_installed_version || :)
  [ "$cp_previous" != "$cp_version" ] || rm -rf "$cp_dir.old"
  [ ! -d "$cp_dir" ] || mv "$cp_dir" "$cp_dir.old"
  mv "$cp_dir.new" "$cp_dir"
  rm -rf "$cp_dir.old"
  {
    say '# NIRUX control host (nirux control): the fleet commands without the desktop.'
    say '# Remove with: nirux control remove'
  } > "$NIRUX_CONTROL_DIR/control-host"
  ln -sfn "v$cp_version" "$NIRUX_CONTROL_DIR/current.new"
  mv -T "$NIRUX_CONTROL_DIR/current.new" "$NIRUX_CONTROL_DIR/current"
  mkdir -p "$BIN"
  ln -sfn "$NIRUX_CONTROL_DIR/current/nirux" "$BIN/nirux"
  ln -sfn "$NIRUX_CONTROL_DIR/current/bin/nirux-core" "$BIN/nirux-core"
  # Keep the version before this one for a manual step back; older ones go.
  for cp_old in "$NIRUX_CONTROL_DIR"/v*; do
    [ -d "$cp_old" ] || continue
    case "${cp_old##*/}" in "v$cp_version"|"v$cp_previous") continue ;; esac
    rm -rf "$cp_old"
  done
  if [ -n "${CONTROL_FROM:-}" ]; then cp_how='a local build, checksums checked, not signed; nirux control update replaces it with the signed release'
  else cp_how='signature and checksums checked'; fi
  say "NIRUX control host: NIRUX $cp_version installed ($cp_how): $BIN/nirux, $BIN/nirux-core"
  case ":$PATH:" in *":$BIN:"*) ;; *) say "Note: $BIN is not in PATH." ;; esac
}
control_update() {
  cu_auto=0
  for cu_arg in "$@"; do
    case "$cu_arg" in
      --auto) cu_auto=1 ;;
      *) die "unknown control update option: $cu_arg" ;;
    esac
  done
  if [ "$NIRUX_CONTROL_HOST" != 1 ]; then
    [ "$cu_auto" = 1 ] && return 0
    die 'not a control host; set it up with nirux control install'
  fi
  # By hand: ask GitHub now; --auto: the six-hour cache of update-check.
  [ "$cu_auto" = 1 ] || rm -f "$UPDATE_CHECK_CACHE"
  cu_latest=$(update_check_latest)
  if [ -z "$cu_latest" ]; then
    [ "$cu_auto" = 1 ] && return 0
    die 'cannot find the latest NIRUX release (offline?)'
  fi
  cu_have=$(control_installed_version || :)
  if [ -n "$cu_have" ] && ! fleet_older "$cu_have" "$cu_latest"; then
    [ "$cu_auto" = 1 ] || say "NIRUX control host: $cu_have is current (latest release $cu_latest)."
    return 0
  fi
  control_put "$cu_latest"
}
control_status() {
  if [ "$NIRUX_CONTROL_HOST" != 1 ]; then
    say 'NIRUX control host: not installed here (nirux control install)'
    return 0
  fi
  cs_have=$(control_installed_version || :)
  say "NIRUX control host: NIRUX ${cs_have:-?} in $NIRUX_CONTROL_DIR"
  say "commands: nirux sleep, nirux fleet (the rest needs the NIRUX desktop)"
  cs_latest=$(head -n 1 "$UPDATE_CHECK_CACHE" 2>/dev/null || :)
  [ -z "$cs_latest" ] || say "latest release seen: $cs_latest"
  for cs_v in "$NIRUX_CONTROL_DIR"/v*; do
    [ -d "$cs_v" ] && [ "${cs_v##*/}" != "v$cs_have" ] && say "previous: ${cs_v##*/v}"
  done
  return 0
}
control_remove() {
  [ "$NIRUX_CONTROL_HOST" = 1 ] || die 'not a control host'
  for cr_name in nirux nirux-core; do
    case "$(readlink "$BIN/$cr_name" 2>/dev/null || :)" in
      "$NIRUX_CONTROL_DIR"/current/*) rm -f "$BIN/$cr_name" ;;
    esac
  done
  rm -rf "$NIRUX_CONTROL_DIR"
  say 'NIRUX control host removed.'
}
