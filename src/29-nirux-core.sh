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
  nirux_core_heal && nirux_core_find && return 0
  die "$1 needs nirux-core (protocol $NIRUX_CORE_PROTOCOL), which is missing or too old here; run: nirux update"
}
# ── A generation without its core ──────────────────────────────────────────
# The installer of NIRUX 0.13.2 never made the downloaded nirux-core
# executable, so no generation of it got its core, while keyboard, fleet and
# extras had already moved into it. When the active generation belongs to the
# release of this script and has no working core, the release's own
# nirux-core is fetched and checked exactly as an update checks it (the
# signed SHA256SUMS, then the file's checksum), then added to the generation.
# A check that fails changes nothing. NIRUX_CORE_HEAL=0 turns this off.
nirux_core_heal() {
  [ "${NIRUX_CORE:-}" != off ] && [ "${NIRUX_CORE_HEAL:-1}" != 0 ] || return 1
  [ "$(id -u)" != 0 ] || return 1
  ch_gen=$(readlink -f "$STATE/current" 2>/dev/null) || return 1
  [ -d "$ch_gen/bin" ] && [ -w "$ch_gen/bin" ] && [ -f "$ch_gen/manifest" ] || return 1
  [ "$(awk '$1 == "suite" {print $2}' "$ch_gen/manifest")" = "$VERSION" ] || return 1
  ch_core=$ch_gen/bin/nirux-core
  if [ -f "$ch_core" ] && [ -x "$ch_core" ] &&
     [ "$("$ch_core" protocol 2>/dev/null || :)" = "$NIRUX_CORE_PROTOCOL" ]; then
    return 0
  fi
  ch_work=$(mktemp -d "$STATE/.core-heal.XXXXXX" 2>/dev/null) || return 1
  say "nirux: NIRUX $VERSION is missing its nirux-core here; fetching the signed one of the release..." >&2
  ch_rc=0
  # A subshell: a failed check ends only this attempt (die), and never removes
  # a sudo password file of the caller. Few download attempts: this may run
  # at login, offline.
  (
    SUDO_SECRET_BORROWED=1
    NIRUX_FETCH_ATTEMPTS=${NIRUX_CORE_HEAL_ATTEMPTS:-2}
    NIRUX_MIRROR_ATTEMPTS=1
    nirux_core_heal_fetch "$ch_work"
  ) || ch_rc=$?
  ch_sig=$(cat "$ch_work/.heal-signature" 2>/dev/null || :)
  if [ "$ch_rc" = 0 ]; then
    chmod 755 "$ch_work/nirux-core" 2>/dev/null || :
    if [ "$("$ch_work/nirux-core" protocol 2>/dev/null || :)" = "$NIRUX_CORE_PROTOCOL" ] &&
       install -m 755 "$ch_work/nirux-core" "$ch_gen/bin/.nirux-core.$$" &&
       mv -f "$ch_gen/bin/.nirux-core.$$" "$ch_core"; then
      # The front link every program of a generation has.
      [ -e "$BIN/nirux-core" ] || [ -L "$BIN/nirux-core" ] ||
        ln -s "$STATE/current/bin/nirux-core" "$BIN/nirux-core" 2>/dev/null || :
    else
      ch_rc=1
    fi
  fi
  rm -rf "$ch_work"
  rm -f "$ch_gen/bin/.nirux-core.$$"
  NIRUX_CORE_BIN=
  if [ "$ch_rc" = 0 ]; then
    case "$ch_sig" in
      signed|cached) ch_how='signature and checksum checked' ;;
      unsigned) ch_how='checksum checked; the release is not signed (NIRUX_SIGNATURES=warn)' ;;
      unchecked) ch_how='checksum checked; signature not checked (no minisign or OpenSSL 3)' ;;
      *) ch_how='checksum checked; signature not checked' ;;
    esac
    say "nirux: nirux-core of NIRUX $VERSION installed ($ch_how)." >&2
    return 0
  fi
  say 'nirux: could not install nirux-core now; the next nirux command that needs it tries again.' >&2
  return 1
}
nirux_core_heal_fetch() { # DIR
  chf_base=https://github.com/nirucon/nirux/releases/download/v$VERSION
  fetch "$chf_base/SHA256SUMS" "$1/SHA256SUMS" || exit 1
  awk '$2 == "nirux-core" {found = 1} END {exit !found}' "$1/SHA256SUMS" ||
    die "NIRUX $VERSION has no nirux-core in its release"
  release_signature "$1" "$chf_base" nirux "$VERSION"
  say "${RS_STATE:-}" > "$1/.heal-signature"
  if ! asset_cache_take "$1" nirux-core; then
    release_fetch "$1" "$chf_base" nirux-core "$1/nirux-core" \
      "$(sums_lookup "$1/SHA256SUMS" nirux-core)" || exit 1
  fi
  verify "$1" nirux-core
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
