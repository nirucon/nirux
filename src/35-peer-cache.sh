# ── Peer cache: release files from another NIRUX host on the tailnet ───────
# NIRUX_MIRROR=peer:HOST[:PORT] asks HOST for every release file before
# GitHub. HOST runs `nirux peer-cache serve`, which hands out files it already
# has (the asset cache and the programs of its installed generations) by
# their SHA-256 and nothing else: GET /sha256/<64 hex digits>. A peer is only
# transport, never trusted for content: the checksum list and its signature
# still come from the release, and a file from a peer is used only when its
# checksum is the one that list names. Any failure (peer offline, file not
# there, wrong content) falls back to GitHub, and to the GitLab mirror after
# that, as without a peer.
# docs/design/peer-cache.md
PEER_CACHE_PORT=47833
PEER_CACHE_DOWN=
# Resolve NIRUX_MIRROR=peer:HOST[:PORT] once into PEER_CACHE_AT (ADDRESS:PORT).
# HOST is a Tailscale address (100.64.0.0/10), a name Tailscale resolves to
# one, or a loopback address (tests, and a peer on this machine). Fails when
# there is no usable peer.
PEER_CACHE_AT=
peer_cache_target() {
  case "${NIRUX_MIRROR:-}" in peer:?*) ;; *) return 1 ;; esac
  [ -z "$PEER_CACHE_DOWN" ] || return 1
  [ -z "$PEER_CACHE_AT" ] || return 0
  pt_spec=${NIRUX_MIRROR#peer:}
  pt_host=${pt_spec%%:*}
  pt_port=$PEER_CACHE_PORT
  [ "$pt_host" = "$pt_spec" ] || pt_port=${pt_spec#*:}
  case "$pt_port" in ''|*[!0-9]*) PEER_CACHE_DOWN=1; return 1 ;; esac
  case "$pt_host" in ''|-*|*[!A-Za-z0-9._-]*) PEER_CACHE_DOWN=1; return 1 ;; esac
  if ! peer_cache_ip_ok "$pt_host"; then
    pt_ip=
    command -v tailscale >/dev/null 2>&1 && pt_ip=$(fleet_timeout 5 tailscale ip -4 "$pt_host" 2>/dev/null | head -n 1)
    if ! peer_cache_ip_ok "$pt_ip"; then
      say "nirux: peer $pt_host has no Tailscale address; using GitHub" >&2
      PEER_CACHE_DOWN=1
      return 1
    fi
    pt_host=$pt_ip
  fi
  PEER_CACHE_AT=$pt_host:$pt_port
}
# 0 when $1 is an IPv4 address in Tailscale's range or on loopback.
peer_cache_ip_ok() {
  printf '%s' "$1" | awk -F . 'NF == 4 && $0 ~ /^[0-9.]+$/ {
    for (i = 1; i <= 4; i++) if ($i == "" || $i > 255) exit 1
    if ($1 == 127 || ($1 == 100 && $2 >= 64 && $2 <= 127)) exit 0 } { exit 1 }'
}
# Put the file with checksum SUM at OUT from the peer. 1 when the peer cannot
# give it; a peer that does not answer is not asked again in this run.
peer_cache_fetch() { # SUM OUT
  case "$1" in *[!0-9a-f]*) return 1 ;; esac
  [ "${#1}" = 64 ] || return 1
  peer_cache_target || return 1
  command -v curl >/dev/null 2>&1 || return 1
  pf_rc=0
  curl -fsS --connect-timeout 5 --max-time 600 -o "$2.peer" "http://$PEER_CACHE_AT/sha256/$1" 2>/dev/null || pf_rc=$?
  if [ "$pf_rc" = 0 ] && [ "$(sha256sum "$2.peer" | cut -d ' ' -f1)" = "$1" ]; then
    mv -f "$2.peer" "$2" && return 0
  fi
  rm -f "$2.peer"
  case "$pf_rc" in
    0) say "nirux: peer ${NIRUX_MIRROR#peer:} sent a file with the wrong checksum; not asking it again" >&2; PEER_CACHE_DOWN=1 ;;
    22) ;; # the peer does not have this file
    *) say "nirux: peer ${NIRUX_MIRROR#peer:} did not answer; using GitHub" >&2; PEER_CACHE_DOWN=1 ;;
  esac
  return 1
}
peer_cache_usage() {
  say 'Usage: nirux peer-cache serve [--port PORT] [--for SECONDS] [--until-stdin-closes]'
  say 'Serves the release files this machine has (asset cache and installed programs)'
  say "to the other NIRUX hosts, read-only, on its Tailscale address (port $PEER_CACHE_PORT),"
  say 'by checksum only. Stops after --for seconds (default 1800). The others use it with'
  say 'NIRUX_MIRROR=peer:THISHOST nirux update; they check every file against the signed'
  say 'checksum list of the release, and fall back to GitHub on any failure.'
}
peer_cache_command() {
  case "${1:-}" in
    serve) shift ;;
    ''|--help|-h|help) peer_cache_usage; return 0 ;;
    *) die "unknown peer-cache command: $1 (serve)" ;;
  esac
  ps_port=$PEER_CACHE_PORT ps_for=1800 ps_stdin=0
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --port) ps_port=${2:-}; shift ;;
      --for) ps_for=${2:-}; shift ;;
      --until-stdin-closes) ps_stdin=1 ;;
      --help|-h) peer_cache_usage; return 0 ;;
      *) die "unknown option for peer-cache serve: $1" ;;
    esac
    shift
  done
  case "$ps_port" in ''|*[!0-9]*|0) die 'the port is a number from 1 to 65535' ;; esac
  case "$ps_for" in ''|*[!0-9]*|0) die 'the time is whole seconds, at least 1' ;; esac
  [ "$ps_port" -le 65535 ] || die 'the port is a number from 1 to 65535'
  command -v python3 >/dev/null 2>&1 || die 'python3 is needed to serve the peer cache'
  # Tests bind to loopback; nothing can make the server listen elsewhere
  # than a Tailscale or loopback address.
  if [ -n "${NIRUX_PEER_TEST_BIND:-}" ]; then
    ps_ip=$NIRUX_PEER_TEST_BIND
    case "$ps_ip" in 127.*) ;; *) die 'NIRUX_PEER_TEST_BIND takes a loopback address only' ;; esac
  else
    command -v tailscale >/dev/null 2>&1 || die 'tailscale is not installed'
    ps_ip=$(fleet_timeout 5 tailscale ip -4 2>/dev/null | head -n 1)
  fi
  peer_cache_ip_ok "$ps_ip" || die 'no Tailscale address (is Tailscale up?)'
  NX_BIND=$ps_ip NX_PORT=$ps_port NX_FOR=$ps_for NX_STDIN=$ps_stdin \
    NX_CACHE=$ASSET_CACHE NX_STATE=$STATE python3 -I -c "$(peer_cache_server)"
}
# The server: one file, standard library only. It builds an index of
# checksum to file once (regular files only, links are not followed) and
# answers GET /sha256/SUM with that file; everything else is 404. At most
# four transfers run at a time.
peer_cache_server() {
  cat <<'PY'
import hashlib, http.server, ipaddress, os, re, socketserver, stat, sys, threading
bind, port = os.environ["NX_BIND"], int(os.environ["NX_PORT"])
cache, state = os.environ["NX_CACHE"], os.environ["NX_STATE"]
index = {}
def add(path, known=None):
    try:
        st = os.lstat(path)
    except OSError:
        return
    if not stat.S_ISREG(st.st_mode) or st.st_size > (1 << 31):
        return
    if known is None:
        h = hashlib.sha256()
        with open(path, "rb") as f:
            for block in iter(lambda: f.read(1 << 20), b""):
                h.update(block)
        known = h.hexdigest()
    index.setdefault(known, path)
if os.path.isdir(cache):
    for name in os.listdir(cache):
        if re.fullmatch(r"[0-9a-f]{64}", name):
            add(os.path.join(cache, name), name)
gens = os.path.join(state, "generations")
dirs = [os.path.join(state, "current", "bin")]
if os.path.isdir(gens):
    dirs += [os.path.join(gens, g, "bin") for g in sorted(os.listdir(gens), reverse=True)]
for d in dirs:
    if os.path.isdir(d) and not os.path.islink(d):
        for name in sorted(os.listdir(d)):
            add(os.path.join(d, name))
nets = [ipaddress.ip_network(n) for n in ("100.64.0.0/10", "127.0.0.0/8", "fd7a:115c:a1e0::/48")]
slots = threading.BoundedSemaphore(4)
served = [0, 0]
class Handler(http.server.BaseHTTPRequestHandler):
    server_version = "nirux-peer-cache"
    sys_version = ""
    def log_message(self, *args):
        pass
    def do_GET(self):
        try:
            client = ipaddress.ip_address(self.client_address[0])
        except ValueError:
            client = None
        if client is None or not any(client in n for n in nets):
            self.send_error(403)
            return
        m = re.fullmatch(r"/sha256/([0-9a-f]{64})", self.path)
        path = index.get(m.group(1)) if m else None
        if path is None:
            self.send_error(404)
            return
        if not slots.acquire(blocking=False):
            self.send_error(503)
            return
        try:
            try:
                fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
            except OSError:
                self.send_error(404)
                return
            with os.fdopen(fd, "rb") as f:
                size = os.fstat(f.fileno()).st_size
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream")
                self.send_header("Content-Length", str(size))
                self.end_headers()
                while True:
                    block = f.read(1 << 20)
                    if not block:
                        break
                    self.wfile.write(block)
            served[0] += 1
            served[1] += size
        finally:
            slots.release()
class Server(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True
try:
    httpd = Server((bind, port), Handler)
except OSError as e:
    sys.stderr.write("nirux: peer cache cannot listen on %s:%d: %s\n" % (bind, port, e.strerror))
    sys.exit(1)
httpd.timeout = 30
stop = threading.Event()
threading.Timer(int(os.environ["NX_FOR"]), stop.set).start()
if os.environ.get("NX_STDIN") == "1":
    def watch():
        while sys.stdin.buffer.read(4096):
            pass
        stop.set()
    threading.Thread(target=watch, daemon=True).start()
print("peer-cache: serving %d files on %s:%d" % (len(index), bind, port), flush=True)
threading.Thread(target=lambda: (stop.wait(), httpd.shutdown()), daemon=True).start()
httpd.serve_forever(poll_interval=5)
print("peer-cache: stopped after %d files (%d MB)" % (served[0], served[1] >> 20), flush=True)
os._exit(0)
PY
}
