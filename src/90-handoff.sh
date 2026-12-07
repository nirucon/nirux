# ── Session handoff (NIRULINK) ──────────────────────────────────────────────
# `nirux handoff HOST` takes the session of another NIRUX machine in the same
# tailnet: its windows, workspaces, the content of programs that take part (NPLAY,
# NIRUAMP, NIRUTERM, NIRUNOTE) and the clipboard open here as they were there. The work
# is done by the nirulink binary; this is the dispatch, so the same command
# works from a terminal, the launcher and scripts.
#   nirux handoff                       paired machines and whether they are online
#   nirux handoff HOST [OPTIONS]        take the session of HOST
#   nirux handoff trust HOST            pair with HOST (once, on both machines)
handoff_command() {
  handoff_bin=$BIN/nirulink
  [ -x "$handoff_bin" ] || handoff_bin=$(command -v nirulink 2>/dev/null) ||
    die 'nirulink is not installed; run nirux update'
  case "${1:-}" in
    trust) shift; exec "$handoff_bin" trust "$@" ;;
    -h|--help) exec "$handoff_bin" --help ;;
    *) exec "$handoff_bin" handoff "$@" ;;
  esac
}
# ── NIRULINK in Helium ──────────────────────────────────────────────────────
# NIRULINK 0.2.0 and later ship nirulink-browser (the native-messaging host)
# and nirulink-extension.crx (the packed extension that hands Helium's windows
# and tabs over). The CRX lives in the generation; the browser is pointed at it
# through `current`, a path that stays valid across generations, and at the
# host through its front link in BIN. Registering writes two small files in
# Helium's user data directory, idempotently and without sudo.
NIRULINK_BROWSER_SINCE=0.2.0
NIRULINK_BROWSER_CRX=share/nirulink/nirulink-extension.crx
NIRULINK_BROWSER_NOTE='Restart Helium once so it loads the NIRULINK extension (nirux handoff then moves its tabs)'
NIRULINK_BROWSER_WROTE=0
# Staging: the packed extension joins the generation (not bin/: it is no program).
nirulink_stage_crx() {
  [ -f "$WORK/download/nirulink/nirulink-extension.crx" ] || return 0
  mkdir -p "$WORK/generation/${NIRULINK_BROWSER_CRX%/*}"
  install -m 644 "$WORK/download/nirulink/nirulink-extension.crx" "$WORK/generation/$NIRULINK_BROWSER_CRX"
}
# After `current` moved (activation, rollback, doctor --fix): register the
# active generation's host and extension, or, when it has none, unregister
# with the program of generation OLD that had them. Never fatal: a handoff
# without the browser layer still moves everything else.
nirulink_browser_sync() {
  nbs_old=${1:-}
  nbs_host=$STATE/current/bin/nirulink-browser
  if [ -x "$nbs_host" ] && [ -f "$STATE/current/$NIRULINK_BROWSER_CRX" ]; then
    # Without Helium there is nothing to register with; the next update
    # registers once it is installed.
    browser_path >/dev/null 2>&1 || return 0
    if [ ! -e "$BIN/nirulink-browser" ]; then
      mkdir -p "$BIN" && ln -sfn "$STATE/current/bin/nirulink-browser" "$BIN/nirulink-browser" || return 0
    fi
    if nbs_out=$("$nbs_host" install --host "$BIN/nirulink-browser" --crx "$STATE/current/$NIRULINK_BROWSER_CRX" 2>&1); then
      case "$nbs_out" in
        *wrote*) NIRULINK_BROWSER_WROTE=1; say "NIRULINK: $NIRULINK_BROWSER_NOTE." ;;
      esac
    else
      say "NIRULINK could not register its Helium extension: $(printf '%s\n' "$nbs_out" | tail -n 1)"
      say 'Handoff still moves windows and programs; the next nirux update tries again.'
    fi
    return 0
  fi
  nirulink_browser_remove "$nbs_old/bin/nirulink-browser"
}
# Unregister with PROGRAM (a nirulink-browser of some generation), if any.
nirulink_browser_remove() {
  [ -n "${1:-}" ] && [ -x "$1" ] || return 0
  nbr_out=$("$1" install --remove 2>&1) || return 0
  case "$nbr_out" in *removed*) say 'NIRULINK: removed its Helium extension registration.' ;; esac
}
