//! The peer cache: release files from another NIRUX host on the tailnet
//! (`nirux peer-cache serve`, NIRUX_MIRROR=peer:HOST[:PORT]).
//!
//! The server hands out files this machine already has (the asset cache,
//! the content store and the programs of its installed generations) by their
//! SHA-256 and nothing else: GET /sha256/<64 hex digits>. It listens only on
//! this machine's Tailscale address (or loopback, for tests), answers only
//! Tailscale peers (100.64.0.0/10, fd7a:115c:a1e0::/48) and loopback, never
//! follows a link, lists nothing and runs at most four transfers at a time.
//! A peer is only transport, never trusted for content: the client keeps a
//! file only when its checksum is the one asked for, the one the release's
//! signed checksum list names. Any failure falls back to GitHub, and to the
//! GitLab mirror after that. docs/design/peer-cache.md

use crate::proc::{self, which};
use crate::util::{self, sha256_file, Fail, Res};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::fs::{self, File};
use std::io::{self, Read, Write};
use std::net::{IpAddr, Ipv4Addr, Shutdown, SocketAddr, SocketAddrV4, TcpListener, TcpStream};
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicUsize, Ordering};
use std::sync::{Arc, OnceLock};
use std::thread;
use std::time::{Duration, Instant};

pub const PORT: u16 = 47833;
/// Transfers at a time; a request beyond them gets 503.
const SLOTS: usize = 4;
/// Connections handled at a time; more are closed at once.
const CONNECTIONS: usize = 32;
/// The largest file served (as the Python server had it).
const MAX_SIZE: u64 = 1 << 31;

/// An IPv4 address in Tailscale's range (100.64.0.0/10) or on loopback
/// (`peer_cache_ip_ok`): the only addresses the server listens on or the
/// client asks.
pub fn listen_ok(s: &str) -> Option<Ipv4Addr> {
    let parts: Vec<&str> = s.split('.').collect();
    if parts.len() != 4 {
        return None;
    }
    let mut o = [0u8; 4];
    for (i, p) in parts.iter().enumerate() {
        if p.is_empty() || p.len() > 3 || !p.bytes().all(|c| c.is_ascii_digit()) {
            return None;
        }
        o[i] = p.parse::<u16>().ok().filter(|&v| v <= 255)? as u8;
    }
    let ok = o[0] == 127 || (o[0] == 100 && (64..=127).contains(&o[1]));
    ok.then(|| Ipv4Addr::from(o))
}

/// May this client ask: a Tailscale peer (100.64.0.0/10 or
/// fd7a:115c:a1e0::/48) or this machine (127.0.0.0/8)?
pub fn client_ok(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(v) => {
            let o = v.octets();
            o[0] == 127 || (o[0] == 100 && (o[1] & 0xc0) == 64)
        }
        IpAddr::V6(v) => {
            let s = v.segments();
            s[0] == 0xfd7a && s[1] == 0x115c && s[2] == 0xa1e0
        }
    }
}

// ── Client ──────────────────────────────────────────────────────────────────

/// Why a peer did not give a file.
#[derive(Debug, PartialEq, Eq)]
pub enum Miss {
    /// It does not have it (an HTTP error, curl's 22).
    NotThere,
    /// It sent other content than asked for.
    Wrong,
    /// It did not answer, or broke off.
    NoAnswer,
}

/// Ask the peer at AT for the file with checksum SUM and put it at OUT,
/// checked. OUT is removed when anything is wrong.
pub fn get(at: SocketAddr, sum: &str, out: &Path) -> Result<u64, Miss> {
    let r = get_inner(at, sum, out);
    if r.is_err() {
        let _ = fs::remove_file(out);
    }
    r
}

fn get_inner(at: SocketAddr, sum: &str, out: &Path) -> Result<u64, Miss> {
    let started = Instant::now();
    let limit = Duration::from_secs(600);
    let mut s =
        TcpStream::connect_timeout(&at, Duration::from_secs(5)).map_err(|_| Miss::NoAnswer)?;
    let left = |started: Instant| {
        limit
            .saturating_sub(started.elapsed())
            .max(Duration::from_millis(1))
    };
    let _ = s.set_write_timeout(Some(Duration::from_secs(30)));
    s.write_all(
        format!("GET /sha256/{sum} HTTP/1.0\r\nHost: {at}\r\nUser-Agent: nirux-core\r\n\r\n")
            .as_bytes(),
    )
    .map_err(|_| Miss::NoAnswer)?;
    // The head: status line and headers.
    let mut head = Vec::new();
    let mut buf = vec![0u8; 64 * 1024];
    let body_start;
    loop {
        let _ = s.set_read_timeout(Some(left(started).min(Duration::from_secs(60))));
        let n = s.read(&mut buf).map_err(|_| Miss::NoAnswer)?;
        if n == 0 {
            return Err(Miss::NoAnswer);
        }
        head.extend_from_slice(&buf[..n]);
        if let Some(p) = find(&head, b"\r\n\r\n") {
            body_start = p + 4;
            break;
        }
        if head.len() > 64 * 1024 || started.elapsed() >= limit {
            return Err(Miss::NoAnswer);
        }
    }
    let text = String::from_utf8_lossy(&head[..body_start]).into_owned();
    let mut lines = text.split("\r\n");
    let status: u16 = lines
        .next()
        .and_then(|l| l.split_whitespace().nth(1))
        .and_then(|c| c.parse().ok())
        .ok_or(Miss::NoAnswer)?;
    if status >= 400 {
        return Err(Miss::NotThere);
    }
    let length: Option<u64> = lines.find_map(|l| {
        let (k, v) = l.split_once(':')?;
        k.trim()
            .eq_ignore_ascii_case("content-length")
            .then(|| v.trim().parse().ok())?
    });
    let mut f = File::create(out).map_err(|_| Miss::NoAnswer)?;
    let mut h = Sha256::new();
    let mut got: u64 = 0;
    let first = &head[body_start..];
    f.write_all(first).map_err(|_| Miss::NoAnswer)?;
    h.update(first);
    got += first.len() as u64;
    loop {
        if length.is_some_and(|l| got >= l) {
            break;
        }
        if started.elapsed() >= limit {
            return Err(Miss::NoAnswer);
        }
        let _ = s.set_read_timeout(Some(left(started).min(Duration::from_secs(60))));
        let n = s.read(&mut buf).map_err(|_| Miss::NoAnswer)?;
        if n == 0 {
            break;
        }
        f.write_all(&buf[..n]).map_err(|_| Miss::NoAnswer)?;
        h.update(&buf[..n]);
        got += n as u64;
    }
    if length.is_some_and(|l| got < l) {
        return Err(Miss::NoAnswer);
    }
    f.sync_all().map_err(|_| Miss::NoAnswer)?;
    if util::hex(&h.finalize()) != sum || length.is_some_and(|l| got != l) {
        return Err(Miss::Wrong);
    }
    Ok(got)
}

fn find(hay: &[u8], needle: &[u8]) -> Option<usize> {
    hay.windows(needle.len()).position(|w| w == needle)
}

/// The peer of NIRUX_MIRROR=peer:HOST[:PORT] for one run; a peer that
/// failed is not asked again in the same run.
pub struct Peer {
    at: SocketAddr,
    spec: String,
    down: AtomicBool,
}

impl Peer {
    /// None when no peer is set, or the one set cannot be used (said why
    /// when it is a name without a Tailscale address).
    pub fn from_env() -> Option<Peer> {
        let mirror = std::env::var("NIRUX_MIRROR").ok()?;
        let spec = mirror.strip_prefix("peer:").filter(|s| !s.is_empty())?;
        let (host, port) = match spec.split_once(':') {
            Some((h, p)) => (h, p),
            None => (spec, ""),
        };
        let port: u16 = if spec.contains(':') {
            if port.is_empty() || !port.bytes().all(|c| c.is_ascii_digit()) {
                return None;
            }
            port.parse().ok().filter(|&p| p > 0)?
        } else {
            PORT
        };
        if host.is_empty()
            || host.starts_with('-')
            || !host
                .bytes()
                .all(|c| c.is_ascii_alphanumeric() || b"._-".contains(&c))
        {
            return None;
        }
        let ip = match listen_ok(host) {
            Some(ip) => ip,
            None => {
                let found = if which("tailscale").is_some() {
                    proc::first_line(
                        "tailscale",
                        &["ip", "-4", host],
                        Some(Duration::from_secs(5)),
                    )
                } else {
                    String::new()
                };
                match listen_ok(&found) {
                    Some(ip) => ip,
                    None => {
                        eprintln!("nirux: peer {host} has no Tailscale address; using GitHub");
                        return None;
                    }
                }
            }
        };
        Some(Peer {
            at: SocketAddr::V4(SocketAddrV4::new(ip, port)),
            spec: spec.to_string(),
            down: AtomicBool::new(false),
        })
    }

    /// The file with checksum SUM at OUT, checked; messages as the shell's
    /// `peer_cache_fetch` had them.
    pub fn fetch(&self, sum: &str, out: &Path) -> Result<u64, Miss> {
        if !util::is_sha256(sum) {
            return Err(Miss::NotThere);
        }
        if self.down.load(Ordering::Relaxed) {
            return Err(Miss::NoAnswer);
        }
        let r = get(self.at, sum, out);
        match &r {
            Err(Miss::Wrong) if !self.down.swap(true, Ordering::Relaxed) => eprintln!(
                "nirux: peer {} sent a file with the wrong checksum; not asking it again",
                self.spec
            ),
            Err(Miss::NoAnswer) if !self.down.swap(true, Ordering::Relaxed) => {
                eprintln!("nirux: peer {} did not answer; using GitHub", self.spec)
            }
            _ => {}
        }
        r
    }
}

/// The peer for `nirux-core fetch`, set up once on first use.
pub fn global() -> Option<&'static Peer> {
    static P: OnceLock<Option<Peer>> = OnceLock::new();
    P.get_or_init(|| {
        let set = std::env::var("NIRUX_MIRROR").is_ok_and(|m| m.starts_with("peer:"));
        if set {
            Peer::from_env()
        } else {
            None
        }
    })
    .as_ref()
}

// ── Server ──────────────────────────────────────────────────────────────────

/// Checksum to file: the asset cache and the store by their names, the
/// programs of the generations hashed (each inode once). Regular files only;
/// links are not followed.
pub fn index(state: &Path) -> HashMap<String, PathBuf> {
    let mut idx: HashMap<String, PathBuf> = HashMap::new();
    let mut inodes: HashMap<(u64, u64), String> = HashMap::new();
    let mut add = |path: PathBuf, known: Option<String>| {
        let Ok(m) = fs::symlink_metadata(&path) else {
            return;
        };
        if !m.file_type().is_file() || m.len() > MAX_SIZE {
            return;
        }
        let key = (m.dev(), m.ino());
        let sum = match known.or_else(|| inodes.get(&key).cloned()) {
            Some(s) => s,
            None => match sha256_file(&path) {
                Ok(s) => s,
                Err(_) => return,
            },
        };
        inodes.entry(key).or_insert_with(|| sum.clone());
        idx.entry(sum).or_insert(path);
    };
    for dir in [state.join("cache/assets"), state.join("store")] {
        let Ok(rd) = fs::read_dir(&dir) else { continue };
        let mut names: Vec<String> = rd
            .flatten()
            .filter_map(|e| e.file_name().into_string().ok())
            .filter(|n| util::is_sha256(n))
            .collect();
        names.sort();
        for n in names {
            add(dir.join(&n), Some(n));
        }
    }
    let mut dirs = vec![state.join("current/bin")];
    if let Ok(rd) = fs::read_dir(state.join("generations")) {
        let mut gens: Vec<String> = rd
            .flatten()
            .filter_map(|e| e.file_name().into_string().ok())
            .collect();
        gens.sort();
        gens.reverse();
        dirs.extend(
            gens.iter()
                .map(|g| state.join("generations").join(g).join("bin")),
        );
    }
    for d in dirs {
        let is_dir = fs::metadata(&d).map(|m| m.is_dir()).unwrap_or(false);
        let is_link = fs::symlink_metadata(&d)
            .map(|m| m.file_type().is_symlink())
            .unwrap_or(true);
        if !is_dir || is_link {
            continue;
        }
        let Ok(rd) = fs::read_dir(&d) else { continue };
        let mut names: Vec<_> = rd.flatten().map(|e| e.file_name()).collect();
        names.sort();
        for n in names {
            add(d.join(n), None);
        }
    }
    idx
}

/// The request line's target when it is GET /sha256/SUM, the error status
/// otherwise.
fn route(head: &str) -> Result<String, u16> {
    let line = head.lines().next().unwrap_or("");
    let mut w = line.split(' ');
    let (Some(method), Some(target), Some(version)) = (w.next(), w.next(), w.next()) else {
        return Err(400);
    };
    if w.next().is_some() || !version.starts_with("HTTP/") {
        return Err(400);
    }
    if method != "GET" {
        return Err(501);
    }
    match target.strip_prefix("/sha256/") {
        Some(sum) if util::is_sha256(sum) => Ok(sum.to_string()),
        _ => Err(404),
    }
}

fn reason(code: u16) -> &'static str {
    match code {
        200 => "OK",
        400 => "Bad Request",
        403 => "Forbidden",
        404 => "Not Found",
        501 => "Not Implemented",
        503 => "Service Unavailable",
        _ => "Error",
    }
}

fn send_error(s: &mut TcpStream, code: u16) {
    let _ = s.write_all(
        format!(
            "HTTP/1.0 {code} {}\r\nServer: nirux-peer-cache\r\nConnection: close\r\nContent-Length: 0\r\n\r\n",
            reason(code)
        )
        .as_bytes(),
    );
}

pub struct Server {
    pub index: HashMap<String, PathBuf>,
    slots: AtomicUsize,
    connections: AtomicUsize,
    pub files: AtomicU64,
    pub bytes: AtomicU64,
    pub stop: AtomicBool,
}

impl Server {
    pub fn new(index: HashMap<String, PathBuf>) -> Arc<Server> {
        Arc::new(Server {
            index,
            slots: AtomicUsize::new(0),
            connections: AtomicUsize::new(0),
            files: AtomicU64::new(0),
            bytes: AtomicU64::new(0),
            stop: AtomicBool::new(false),
        })
    }

    /// Accept until stopped; each connection on its own thread, at most
    /// CONNECTIONS at a time.
    pub fn run(self: &Arc<Self>, listener: TcpListener) {
        for conn in listener.incoming() {
            if self.stop.load(Ordering::SeqCst) {
                break;
            }
            let Ok(stream) = conn else {
                // Out of file descriptors, say: do not spin.
                thread::sleep(Duration::from_millis(100));
                continue;
            };
            if self.connections.fetch_add(1, Ordering::SeqCst) >= CONNECTIONS {
                self.connections.fetch_sub(1, Ordering::SeqCst);
                let _ = stream.shutdown(Shutdown::Both);
                continue;
            }
            let me = Arc::clone(self);
            thread::spawn(move || {
                me.handle(stream);
                me.connections.fetch_sub(1, Ordering::SeqCst);
            });
        }
    }

    /// Stop accepting: the flag, then a connection that wakes the loop.
    pub fn shut(&self, addr: SocketAddr) {
        if !self.stop.swap(true, Ordering::SeqCst) {
            let _ = TcpStream::connect_timeout(&addr, Duration::from_secs(1));
        }
    }

    fn handle(&self, mut s: TcpStream) {
        let _ = s.set_read_timeout(Some(Duration::from_secs(30)));
        let _ = s.set_write_timeout(Some(Duration::from_secs(60)));
        let Ok(peer) = s.peer_addr() else { return };
        // The request head, bounded.
        let mut head = Vec::new();
        let mut buf = [0u8; 4096];
        loop {
            match s.read(&mut buf) {
                Ok(0) | Err(_) => return,
                Ok(n) => head.extend_from_slice(&buf[..n]),
            }
            if find(&head, b"\r\n\r\n").is_some() || find(&head, b"\n\n").is_some() {
                break;
            }
            if head.len() > 16 * 1024 {
                send_error(&mut s, 400);
                return;
            }
        }
        if !client_ok(peer.ip()) {
            send_error(&mut s, 403);
            return;
        }
        let sum = match route(&String::from_utf8_lossy(&head)) {
            Ok(sum) => sum,
            Err(code) => {
                send_error(&mut s, code);
                return;
            }
        };
        let Some(path) = self.index.get(&sum) else {
            send_error(&mut s, 404);
            return;
        };
        if self.slots.fetch_add(1, Ordering::SeqCst) >= SLOTS {
            self.slots.fetch_sub(1, Ordering::SeqCst);
            send_error(&mut s, 503);
            return;
        }
        self.send_file(&mut s, path);
        self.slots.fetch_sub(1, Ordering::SeqCst);
    }

    /// The file, if it is still the regular file the index named: what is
    /// opened must be what lstat saw (no link swapped in since).
    fn send_file(&self, s: &mut TcpStream, path: &Path) {
        let Ok(before) = fs::symlink_metadata(path) else {
            return send_error(s, 404);
        };
        if !before.file_type().is_file() {
            return send_error(s, 404);
        }
        let Ok(mut f) = File::open(path) else {
            return send_error(s, 404);
        };
        let Ok(m) = f.metadata() else {
            return send_error(s, 404);
        };
        if m.dev() != before.dev() || m.ino() != before.ino() || !m.is_file() {
            return send_error(s, 404);
        }
        let size = m.len();
        let head = format!(
            "HTTP/1.0 200 OK\r\nServer: nirux-peer-cache\r\nContent-Type: application/octet-stream\r\nContent-Length: {size}\r\nConnection: close\r\n\r\n"
        );
        if s.write_all(head.as_bytes()).is_err() {
            return;
        }
        if let Ok(n) = io::copy(&mut (&mut f).take(size), s) {
            if n == size {
                self.files.fetch_add(1, Ordering::SeqCst);
                self.bytes.fetch_add(size, Ordering::SeqCst);
            }
        }
    }
}

fn usage() {
    println!("Usage: nirux peer-cache serve [--port PORT] [--for SECONDS] [--until-stdin-closes]");
    println!("Serves the release files this machine has (asset cache and installed programs)");
    println!("to the other NIRUX hosts, read-only, on its Tailscale address (port {PORT}),");
    println!("by checksum only. Stops after --for seconds (default 1800). The others use it with");
    println!("NIRUX_MIRROR=peer:THISHOST nirux update; they check every file against the signed");
    println!("checksum list of the release, and fall back to GitHub on any failure.");
}

/// `nirux-core peer-cache [--state DIR] serve ... | fetch SUM OUT`.
/// fetch exits 0 with the file in place, 4 when the peer does not have it,
/// 1 when the peer is unusable (not to be asked again in this run).
pub fn main(args: &[String], default_state: PathBuf) -> Res<u8> {
    let mut state = default_state;
    let mut i = 0;
    while i + 1 < args.len() && args[i] == "--state" {
        state = PathBuf::from(&args[i + 1]);
        i += 2;
    }
    let args = &args[i..];
    match args.first().map(String::as_str).unwrap_or("") {
        "serve" => serve(&state, &args[1..]),
        "fetch" => {
            let (Some(sum), Some(out)) = (args.get(1), args.get(2)) else {
                return Err(Fail::new("usage: nirux-core peer-cache fetch SUM OUT"));
            };
            if !util::is_sha256(sum) {
                return Ok(4);
            }
            let Some(peer) = Peer::from_env() else {
                return Ok(1);
            };
            let part = PathBuf::from(format!("{out}.peer"));
            match peer.fetch(sum, &part) {
                Ok(_) => {
                    fs::rename(&part, out).map_err(|e| Fail::new(format!("{out}: {e}")))?;
                    Ok(0)
                }
                Err(Miss::NotThere) => Ok(4),
                Err(_) => Ok(1),
            }
        }
        "" | "--help" | "-h" | "help" => {
            usage();
            Ok(0)
        }
        s => Err(Fail::new(format!(
            "unknown peer-cache command: {s} (serve)"
        ))),
    }
}

fn serve(state: &Path, args: &[String]) -> Res<u8> {
    let (mut port, mut secs, mut until_stdin) = (PORT.to_string(), "1800".to_string(), false);
    let mut it = args.iter();
    while let Some(a) = it.next() {
        match a.as_str() {
            "--port" => port = it.next().cloned().unwrap_or_default(),
            "--for" => secs = it.next().cloned().unwrap_or_default(),
            "--until-stdin-closes" => until_stdin = true,
            "--help" | "-h" => {
                usage();
                return Ok(0);
            }
            s => {
                return Err(Fail::new(format!(
                    "unknown option for peer-cache serve: {s}"
                )))
            }
        }
    }
    let digits = |s: &str| !s.is_empty() && s.bytes().all(|c| c.is_ascii_digit());
    let port: u16 = match port.parse::<u32>() {
        Ok(p) if digits(&port) && (1..=65535).contains(&p) => p as u16,
        _ => return Err(Fail::new("the port is a number from 1 to 65535")),
    };
    let secs: u64 = match secs.parse::<u64>() {
        Ok(s) if digits(&secs) && s > 0 => s,
        _ => return Err(Fail::new("the time is whole seconds, at least 1")),
    };
    // Tests bind to loopback; nothing can make the server listen elsewhere
    // than a Tailscale or loopback address.
    let ip = match std::env::var("NIRUX_PEER_TEST_BIND") {
        Ok(b) if !b.is_empty() => {
            if !b.starts_with("127.") {
                return Err(Fail::new(
                    "NIRUX_PEER_TEST_BIND takes a loopback address only",
                ));
            }
            b
        }
        _ => {
            if which("tailscale").is_none() {
                return Err(Fail::new("tailscale is not installed"));
            }
            proc::first_line("tailscale", &["ip", "-4"], Some(Duration::from_secs(5)))
        }
    };
    let Some(ip) = listen_ok(&ip) else {
        return Err(Fail::new("no Tailscale address (is Tailscale up?)"));
    };
    let idx = index(state);
    let addr = SocketAddr::V4(SocketAddrV4::new(ip, port));
    let listener = TcpListener::bind(addr).map_err(|e| {
        let msg = e.to_string();
        let msg = msg.split(" (os error").next().unwrap_or(&msg).to_string();
        Fail::new(format!("peer cache cannot listen on {ip}:{port}: {msg}"))
    })?;
    let server = Server::new(idx);
    {
        let srv = Arc::clone(&server);
        thread::spawn(move || {
            thread::sleep(Duration::from_secs(secs));
            srv.shut(addr);
        });
    }
    if until_stdin {
        let srv = Arc::clone(&server);
        thread::spawn(move || {
            let mut sink = [0u8; 4096];
            let mut stdin = io::stdin().lock();
            while let Ok(n) = stdin.read(&mut sink) {
                if n == 0 {
                    break;
                }
            }
            srv.shut(addr);
        });
    }
    println!(
        "peer-cache: serving {} files on {ip}:{port}",
        server.index.len()
    );
    server.run(listener);
    println!(
        "peer-cache: stopped after {} files ({} MB)",
        server.files.load(Ordering::SeqCst),
        server.bytes.load(Ordering::SeqCst) >> 20
    );
    let _ = io::stdout().flush();
    std::process::exit(0);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn addresses() {
        assert_eq!(listen_ok("100.64.0.1"), Some(Ipv4Addr::new(100, 64, 0, 1)));
        assert_eq!(
            listen_ok("100.127.255.255"),
            Some(Ipv4Addr::new(100, 127, 255, 255))
        );
        assert!(listen_ok("127.0.0.1").is_some());
        for bad in [
            "100.128.0.1",
            "100.63.0.1",
            "0.0.0.0",
            "192.168.1.2",
            "100.64.0",
            "100.64.0.256",
            "",
            "a.b.c.d",
            "100.64.0.1.2",
            "-1.0.0.0",
        ] {
            assert!(listen_ok(bad).is_none(), "{bad}");
        }
        assert!(client_ok("100.100.1.2".parse().unwrap()));
        assert!(client_ok("127.0.0.1".parse().unwrap()));
        assert!(client_ok("fd7a:115c:a1e0:ab12::1".parse().unwrap()));
        assert!(!client_ok("100.128.0.1".parse().unwrap()));
        assert!(!client_ok("10.0.0.1".parse().unwrap()));
        assert!(!client_ok("fd7a:115c:a1e1::1".parse().unwrap()));
        assert!(!client_ok("::1".parse().unwrap()));
        assert!(!client_ok("::ffff:100.64.0.1".parse().unwrap()));
    }

    #[test]
    fn routes() {
        let sum = "a".repeat(64);
        assert_eq!(
            route(&format!("GET /sha256/{sum} HTTP/1.1\r\n\r\n")),
            Ok(sum.clone())
        );
        assert_eq!(route(&format!("HEAD /sha256/{sum} HTTP/1.1\r\n")), Err(501));
        assert_eq!(route("GET / HTTP/1.0\r\n"), Err(404));
        assert_eq!(route("GET /sha256/../../etc/passwd HTTP/1.0\r\n"), Err(404));
        assert_eq!(
            route(&format!("GET /sha256/{sum}?x HTTP/1.0\r\n")),
            Err(404)
        );
        assert_eq!(
            route(&format!("GET /sha256/{} HTTP/1.0\r\n", "A".repeat(64))),
            Err(404)
        );
        assert_eq!(route("garbage\r\n"), Err(400));
    }

    /// The server and the client end to end on loopback.
    #[test]
    fn loopback() {
        let t = std::env::temp_dir().join(format!("nirux-peer-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let state = t.join("state");
        let gen = state.join("generations/2-x/bin");
        fs::create_dir_all(&gen).unwrap();
        fs::create_dir_all(state.join("cache/assets")).unwrap();
        fs::write(gen.join("niruwm"), b"niruwm build 2\n").unwrap();
        fs::write(t.join("secret"), b"private\n").unwrap();
        std::os::unix::fs::symlink(t.join("secret"), gen.join("link")).unwrap();
        let wall = b"wallpapers\n";
        let wall_sum = util::sha256_bytes(wall);
        fs::write(state.join("cache/assets").join(&wall_sum), wall).unwrap();
        // A cache file named for other content is served as named; the
        // client refuses it.
        let liar_sum = util::sha256_bytes(b"what it claims");
        fs::write(state.join("cache/assets").join(&liar_sum), b"other content").unwrap();
        std::os::unix::fs::symlink(state.join("generations/2-x"), state.join("current")).unwrap();
        let idx = index(&state);
        assert_eq!(idx.len(), 3, "{idx:?}");
        let server = Server::new(idx);
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let addr = listener.local_addr().unwrap();
        let srv = Arc::clone(&server);
        let runner = thread::spawn(move || srv.run(listener));
        let out = t.join("got");
        let wm_sum = util::sha256_bytes(b"niruwm build 2\n");
        assert_eq!(get(addr, &wm_sum, &out), Ok(15));
        assert_eq!(fs::read(&out).unwrap(), b"niruwm build 2\n");
        assert_eq!(get(addr, &wall_sum, &out), Ok(wall.len() as u64));
        assert_eq!(
            get(addr, &util::sha256_bytes(b"private\n"), &out),
            Err(Miss::NotThere)
        );
        assert!(!out.exists());
        assert_eq!(get(addr, &liar_sum, &out), Err(Miss::Wrong));
        assert!(!out.exists());
        // Raw requests: no listing, no paths, GET only.
        let raw = |req: &str| {
            let mut s = TcpStream::connect(addr).unwrap();
            s.write_all(req.as_bytes()).unwrap();
            let mut r = String::new();
            let _ = s.read_to_string(&mut r);
            r.lines().next().unwrap_or("").to_string()
        };
        assert!(raw("GET / HTTP/1.0\r\n\r\n").contains(" 404 "));
        assert!(raw("GET /sha256/../../secret HTTP/1.0\r\n\r\n").contains(" 404 "));
        assert!(raw(&format!("POST /sha256/{wm_sum} HTTP/1.0\r\n\r\n")).contains(" 501 "));
        // A client that never finishes its request does not block others.
        let _idle = TcpStream::connect(addr).unwrap();
        assert_eq!(get(addr, &wm_sum, &out), Ok(15));
        // A peer that is gone: no answer.
        server.shut(addr);
        runner.join().unwrap();
        assert_eq!(server.files.load(Ordering::SeqCst), 4);
        drop(server);
        thread::sleep(Duration::from_millis(50));
        assert_eq!(get(addr, &wm_sum, &out), Err(Miss::NoAnswer));
        fs::remove_dir_all(&t).unwrap();
    }
}
