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
