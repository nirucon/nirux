# ── nirux-core: the update core in Rust (docs/design/nirux-core.md) ────────
# A release ships the program nirux-core beside this script, and every
# generation holds it. When it is here and speaks the protocol this script
# knows, downloads and their checks (signatures, checksums, deltas), the
# content store under $STATE/store and the generation switch go through it:
# files of all components download in parallel, a file this computer already
# has costs one stat, and generations share unchanged files as hard links.
# Without it (an installation from before it, a computer without curl, or
# NIRUX_CORE=off) the shell below does the same work itself, so the first
# update from an older NIRUX works exactly as before.
NIRUX_CORE_PROTOCOL=2
NIRUX_CORE_BIN=
# Which nirux-core to use: NIRUX_CORE (a path, for tests), the one the
# release being installed brought, then the installed one.
nirux_core_find() {
  [ "${NIRUX_CORE:-}" != off ] || return 1
  if [ -n "$NIRUX_CORE_BIN" ]; then [ "$NIRUX_CORE_BIN" != none ]; return; fi
  NIRUX_CORE_BIN=none
  for nc_candidate in "${NIRUX_CORE:-}" "${WORK:+$WORK/download/nirux/nirux-core}" "$STATE/current/bin/nirux-core"; do
    [ -n "$nc_candidate" ] && [ -f "$nc_candidate" ] && [ -x "$nc_candidate" ] || continue
    [ "$("$nc_candidate" protocol 2>/dev/null || :)" = "$NIRUX_CORE_PROTOCOL" ] || continue
    NIRUX_CORE_BIN=$nc_candidate
    return 0
  done
  return 1
}
# For a command only nirux-core has (fleet, peer-cache, extras, the fleet part of
# sync): stop with a clear message when it is missing or too old here.
nirux_core_need() {
  nirux_core_find && return 0
  [ "${NIRUX_CORE:-}" != off ] || die "$1 needs nirux-core, and NIRUX_CORE=off turns it off"
  die "$1 needs nirux-core (protocol $NIRUX_CORE_PROTOCOL), which is missing or too old here; run: nirux update"
}
# Hand the rest of the command to nirux-core: it takes over this process
# (a signal reaches it directly) unless a sudo password file is still to be
# removed when this script ends.
nirux_core_exec() {
  if [ -z "${SUDO_SECRET:-}" ] && [ -z "${SUDO_SECRET_FILE:-}" ]; then exec "$NIRUX_CORE_BIN" "$@"; fi
  "$NIRUX_CORE_BIN" "$@"
}
# nirux_core ARGS: 0 done; 1 it failed and said why; 3 the shell does it.
nirux_core() {
  nirux_core_find || return 3
  nc_rc=0
  "$NIRUX_CORE_BIN" "$@" --state "$STATE" || nc_rc=$?
  case "$nc_rc" in 0|1) return "$nc_rc" ;; *) return 3 ;; esac
}
# Fetch release files through the core. Returns 0 when they are in place and
# 3 when the shell has to fetch them; a failure ends nirux (the core said why).
core_fetch() {
  cf_rc=0
  nirux_core fetch --key "$NIRUX_SIGN_KEY" --signatures "$(signature_policy)" "$@" || cf_rc=$?
  case "$cf_rc" in
    0) return 0 ;;
    1) sudo_secret_forget; exit 1 ;;
    *) return 3 ;;
  esac
}
# Were FILE... of VERSION put into DIR by the core in this run (a prefetch of
# every component)? They were checked then; nothing is fetched again.
core_fetched() { # DIR VERSION FILE...
  cfd_dir=$1 cfd_version=$2; shift 2
  [ -f "$cfd_dir/.nirux-core-files" ] || return 1
  for cfd_file in "$@"; do
    [ -f "$cfd_dir/$cfd_file" ] && grep -qxF "file $cfd_version $cfd_file" "$cfd_dir/.nirux-core-files" || return 1
  done
}
