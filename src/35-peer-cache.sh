# ── Peer cache: release files from another NIRUX host on the tailnet ───────
# NIRUX_MIRROR=peer:HOST[:PORT] asks HOST for every release file before
# GitHub. HOST runs `nirux peer-cache serve`, which hands out files it already
# has (the asset cache, the content store and the programs of its installed
# generations) by their SHA-256 and nothing else: GET /sha256/<64 hex digits>.
# A peer is only transport, never trusted for content: the checksum list and
# its signature still come from the release, and a file from a peer is used
# only when its checksum is the one that list names. Any failure (peer
# offline, file not there, wrong content) falls back to GitHub, and to the
# GitLab mirror after that, as without a peer. The server and the client are
# nirux-core's (core/src/peer.rs); nirux-core fetch asks the peer itself, and
# the shell's own download path asks through `nirux-core peer-cache fetch`.
# docs/design/peer-cache.md
PEER_CACHE_DOWN=
# Put the file with checksum SUM at OUT from the peer. 1 when the peer cannot
# give it; a peer that does not answer is not asked again in this run.
peer_cache_fetch() { # SUM OUT
  case "${NIRUX_MIRROR:-}" in peer:?*) ;; *) return 1 ;; esac
  [ -z "$PEER_CACHE_DOWN" ] || return 1
  nirux_core_find || return 1
  pf_rc=0
  "$NIRUX_CORE_BIN" peer-cache fetch "$1" "$2" || pf_rc=$?
  case "$pf_rc" in
    0) return 0 ;;
    4) ;; # the peer does not have this file
    *) PEER_CACHE_DOWN=1 ;;
  esac
  return 1
}
peer_cache_command() {
  nirux_core_need 'nirux peer-cache'
  nirux_core_exec peer-cache --state "$STATE" "$@"
}
