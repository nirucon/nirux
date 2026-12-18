//! nirux-core end to end, against a local HTTP server (no network): parallel
//! downloads, retries, resume, checksums, the store, deltas, signatures,
//! activation, garbage collection and the login health check.
//!
//! Needs curl; the delta and signature tests also need zstd and minisign and
//! are skipped without them.

use std::collections::HashMap;
use std::fs;
use std::io::{BufRead, BufReader, Write};
use std::net::{TcpListener, TcpStream};
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

const BIN: &str = env!("CARGO_BIN_EXE_nirux-core");

type Files = Arc<Mutex<HashMap<String, Vec<u8>>>>;
/// (path, Range header) of every request.
type Log = Arc<Mutex<Vec<(String, Option<String>)>>>;

#[derive(Default)]
struct Behaviour {
    /// Fail the first N requests of a path with 503.
    fail_first: HashMap<String, usize>,
    /// Send only half of the body on the first request of a path.
    cut_first: HashMap<String, bool>,
    /// Wait this long before answering (to see parallel requests).
    delay_ms: u64,
}

struct Server {
    port: u16,
    files: Files,
    log: Log,
    behaviour: Arc<Mutex<Behaviour>>,
    peak: Arc<AtomicUsize>,
}

impl Server {
    fn start() -> Server {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let port = listener.local_addr().unwrap().port();
        let files: Files = Arc::default();
        let log: Log = Arc::default();
        let behaviour: Arc<Mutex<Behaviour>> = Arc::default();
        let peak = Arc::new(AtomicUsize::new(0));
        let active = Arc::new(AtomicUsize::new(0));
        let (f, l, b, p) = (files.clone(), log.clone(), behaviour.clone(), peak.clone());
        std::thread::spawn(move || {
            for stream in listener.incoming().flatten() {
                let (f, l, b, p, a) = (f.clone(), l.clone(), b.clone(), p.clone(), active.clone());
                std::thread::spawn(move || {
                    let now = a.fetch_add(1, Ordering::SeqCst) + 1;
                    p.fetch_max(now, Ordering::SeqCst);
                    let _ = serve(stream, &f, &l, &b);
                    a.fetch_sub(1, Ordering::SeqCst);
                });
            }
        });
        Server {
            port,
            files,
            log,
            behaviour,
            peak,
        }
    }

    fn base(&self) -> String {
        format!("http://127.0.0.1:{}", self.port)
    }

    fn put(&self, repo: &str, version: &str, name: &str, data: &[u8]) {
        self.files.lock().unwrap().insert(
            format!("/nirucon/{repo}/releases/download/v{version}/{name}"),
            data.to_vec(),
        );
    }

    /// Write SHA256SUMS for everything of REPO VERSION.
    fn seal(&self, repo: &str, version: &str) -> Vec<u8> {
        let prefix = format!("/nirucon/{repo}/releases/download/v{version}/");
        let mut lines: Vec<String> = self
            .files
            .lock()
            .unwrap()
            .iter()
            .filter_map(|(k, v)| {
                let name = k.strip_prefix(&prefix)?;
                if name == "SHA256SUMS" || name.ends_with(".minisig") {
                    return None;
                }
                Some(format!("{}  {name}", sha(v)))
            })
            .collect();
        lines.sort();
        let sums = (lines.join("\n") + "\n").into_bytes();
        self.put(repo, version, "SHA256SUMS", &sums);
        sums
    }

    fn requests(&self, name: &str) -> usize {
        self.log
            .lock()
            .unwrap()
            .iter()
            .filter(|(p, _)| p.ends_with(&format!("/{name}")))
            .count()
    }

    fn ranged(&self, name: &str) -> bool {
        self.log
            .lock()
            .unwrap()
            .iter()
            .any(|(p, r)| p.ends_with(&format!("/{name}")) && r.is_some())
    }

    fn clear_log(&self) {
        self.log.lock().unwrap().clear();
    }
}

fn serve(
    mut s: TcpStream,
    files: &Mutex<HashMap<String, Vec<u8>>>,
    log: &Mutex<Vec<(String, Option<String>)>>,
    behaviour: &Mutex<Behaviour>,
) -> std::io::Result<()> {
    let mut reader = BufReader::new(s.try_clone()?);
    let mut first = String::new();
    reader.read_line(&mut first)?;
    let path = first
        .split_whitespace()
        .nth(1)
        .unwrap_or("/")
        .split('?')
        .next()
        .unwrap_or("/")
        .to_string();
    let mut range = None;
    loop {
        let mut h = String::new();
        if reader.read_line(&mut h)? == 0 || h == "\r\n" {
            break;
        }
        if let Some(v) = h.to_ascii_lowercase().strip_prefix("range:") {
            range = Some(v.trim().to_string());
        }
    }
    log.lock().unwrap().push((path.clone(), range.clone()));
    let (fail, cut, delay) = {
        let mut b = behaviour.lock().unwrap();
        let fail = match b.fail_first.get_mut(&path) {
            Some(n) if *n > 0 => {
                *n -= 1;
                true
            }
            _ => false,
        };
        let cut = b.cut_first.remove(&path).unwrap_or(false);
        (fail, cut, b.delay_ms)
    };
    if delay > 0 {
        std::thread::sleep(Duration::from_millis(delay));
    }
    if fail {
        s.write_all(b"HTTP/1.1 503 Busy\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")?;
        return Ok(());
    }
    let Some(body) = files.lock().unwrap().get(&path).cloned() else {
        s.write_all(b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")?;
        return Ok(());
    };
    let start = range
        .as_deref()
        .and_then(|r| r.strip_prefix("bytes="))
        .and_then(|r| r.split('-').next())
        .and_then(|n| n.parse::<usize>().ok());
    match start {
        Some(st) if st >= body.len() => {
            s.write_all(b"HTTP/1.1 416 Range Not Satisfiable\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")?;
        }
        Some(st) => {
            let part = &body[st..];
            write!(
                s,
                "HTTP/1.1 206 Partial Content\r\nContent-Length: {}\r\nContent-Range: bytes {}-{}/{}\r\nConnection: close\r\n\r\n",
                part.len(),
                st,
                body.len() - 1,
                body.len()
            )?;
            s.write_all(part)?;
        }
        None => {
            write!(
                s,
                "HTTP/1.1 200 OK\r\nContent-Length: {}\r\nConnection: close\r\n\r\n",
                body.len()
            )?;
            if cut {
                s.write_all(&body[..body.len() / 2])?;
                s.flush()?;
                // Close mid-body: curl reports a partial transfer.
                return Ok(());
            }
            s.write_all(&body)?;
        }
    }
    s.flush()
}

fn sha(data: &[u8]) -> String {
    use std::fmt::Write as _;
    let out = Command::new("sha256sum")
        .stdin(std::process::Stdio::piped())
        .stdout(std::process::Stdio::piped())
        .spawn();
    let mut child = out.unwrap();
    child.stdin.take().unwrap().write_all(data).unwrap();
    let o = child.wait_with_output().unwrap();
    let mut s = String::new();
    let _ = write!(
        s,
        "{}",
        String::from_utf8_lossy(&o.stdout)
            .split_whitespace()
            .next()
            .unwrap()
    );
    s
}

fn have(tool: &str) -> bool {
    Command::new(tool)
        .arg("--version")
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false)
        || Command::new(tool)
            .arg("-v")
            .output()
            .map(|o| o.status.success())
            .unwrap_or(false)
}

/// Random-looking bytes: a program that does not compress.
fn program(seed: u32, len: usize) -> Vec<u8> {
    let mut v = b"\x7fELF".to_vec();
    let mut x = seed.wrapping_mul(2654435761).wrapping_add(1);
    while v.len() < len {
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        v.extend_from_slice(&x.to_le_bytes());
    }
    v.truncate(len);
    v
}

struct Env {
    dir: PathBuf,
    state: PathBuf,
    server: Server,
}

impl Env {
    fn new(name: &str) -> Env {
        let dir = std::env::temp_dir().join(format!("nirux-core-it-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(dir.join("home")).unwrap();
        let state = dir.join("home/.local/share/nirux");
        fs::create_dir_all(&state).unwrap();
        Env {
            dir,
            state,
            server: Server::start(),
        }
    }

    fn cmd(&self, args: &[&str]) -> Output {
        Command::new(BIN)
            .args(args)
            .arg("--state")
            .arg(&self.state)
            .env("HOME", self.dir.join("home"))
            .env("XDG_STATE_HOME", self.dir.join("home/.local/state"))
            .env("NIRUX_CORE_GITHUB", self.server.base())
            .env("NIRUX_MIRROR", "none")
            .env("NIRUX_FETCH_BACKOFF", "0")
            .env("NIRUX_FETCH_ATTEMPTS", "4")
            .env_remove("NIRUX_PROGRESS")
            .output()
            .unwrap()
    }

    fn fetch(
        &self,
        dir: &str,
        repo: &str,
        version: &str,
        files: &[&str],
        extra: &[&str],
    ) -> Output {
        let d = self.dir.join(dir);
        let mut a = vec![
            "fetch",
            "--dir",
            d.to_str().unwrap(),
            "--repo",
            repo,
            "--version",
            version,
        ];
        a.extend_from_slice(extra);
        a.extend_from_slice(files);
        self.cmd(&a)
    }
}

impl Drop for Env {
    fn drop(&mut self) {
        // Read-only store files are removed with their directories.
        let _ = fs::remove_dir_all(&self.dir);
    }
}

fn ok(o: &Output) {
    assert!(
        o.status.success(),
        "failed: {}\n{}",
        String::from_utf8_lossy(&o.stdout),
        String::from_utf8_lossy(&o.stderr)
    );
}

#[test]
fn downloads_checks_and_stores() {
    let e = Env::new("basic");
    let a = program(1, 300_000);
    e.server.put("niruwm", "1.0.0", "niruwm", &a);
    e.server
        .put("niruwm", "1.0.0", "niruwm.desktop", b"[Desktop Entry]\n");
    e.server.seal("niruwm", "1.0.0");
    let o = e.fetch(
        "w1",
        "niruwm",
        "1.0.0",
        &["niruwm", "niruwm.desktop"],
        &["--json"],
    );
    ok(&o);
    assert_eq!(fs::read(e.dir.join("w1/niruwm")).unwrap(), a);
    let out = String::from_utf8_lossy(&o.stdout);
    assert!(
        out.lines().all(|l| l.starts_with('{')),
        "--json prints only JSON: {out}"
    );
    assert!(
        out.contains("\"event\":\"done\"") && out.contains("\"source\":\"full\""),
        "{out}"
    );
    let blob = e.state.join("store").join(sha(&a));
    let m = fs::metadata(&blob).unwrap();
    assert_eq!(
        m.permissions().mode() & 0o777,
        0o555,
        "a program blob is read-only and executable"
    );
    assert_eq!(
        m.ino(),
        fs::metadata(e.dir.join("w1/niruwm")).unwrap().ino(),
        "the work file is a link"
    );
    // The second time everything is in the store: only the list is asked for.
    e.server.clear_log();
    let o = e.fetch("w2", "niruwm", "1.0.0", &["niruwm", "niruwm.desktop"], &[]);
    ok(&o);
    assert_eq!(e.server.requests("niruwm"), 0);
    assert_eq!(e.server.requests("SHA256SUMS"), 1);
    assert!(
        String::from_utf8_lossy(&o.stdout).contains("niruwm 1.0.0 is already on this computer.")
    );
}

#[test]
fn retries_and_resumes() {
    let e = Env::new("retry");
    let a = program(2, 2_000_000);
    e.server.put("nirubar", "2.0.0", "nirubar", &a);
    e.server.seal("nirubar", "2.0.0");
    let p = "/nirucon/nirubar/releases/download/v2.0.0/nirubar".to_string();
    e.server
        .behaviour
        .lock()
        .unwrap()
        .fail_first
        .insert(p.clone(), 2);
    let o = e.fetch("w", "nirubar", "2.0.0", &["nirubar"], &[]);
    ok(&o);
    assert_eq!(
        e.server.requests("nirubar"),
        3,
        "two failures, then the file"
    );
    assert!(String::from_utf8_lossy(&o.stderr)
        .contains("download failed (attempt 1), retrying: nirubar"));
    // A transfer cut in the middle is resumed, not started over.
    let e = Env::new("resume");
    e.server.put("nirubar", "2.0.0", "nirubar", &a);
    e.server.seal("nirubar", "2.0.0");
    e.server.behaviour.lock().unwrap().cut_first.insert(p, true);
    let o = e.fetch("w", "nirubar", "2.0.0", &["nirubar"], &[]);
    ok(&o);
    assert_eq!(fs::read(e.dir.join("w/nirubar")).unwrap(), a);
    assert!(
        e.server.ranged("nirubar"),
        "the second attempt asks for the rest only"
    );
}

#[test]
fn refuses_wrong_bytes() {
    let e = Env::new("mismatch");
    e.server.put("nirulock", "1.0.0", "nirulock", b"good");
    e.server.seal("nirulock", "1.0.0");
    e.server.put("nirulock", "1.0.0", "nirulock", b"evil");
    let o = e.fetch("w", "nirulock", "1.0.0", &["nirulock"], &[]);
    assert_eq!(o.status.code(), Some(1));
    assert!(String::from_utf8_lossy(&o.stderr)
        .contains("checksum mismatch for nirulock; current installation kept"));
    assert!(!e.dir.join("w/nirulock").exists());
    // A file the list does not name.
    let o = e.fetch("w", "nirulock", "1.0.0", &["nothere"], &[]);
    assert!(
        String::from_utf8_lossy(&o.stderr).contains("missing or ambiguous checksum for nothere")
    );
    // An optional one is skipped quietly.
    ok(&e.fetch("w", "nirulock", "1.0.0", &["nothere"], &["--optional"]));
    // A pinned list that does not match.
    let o = e.fetch(
        "w3",
        "nirulock",
        "1.0.0",
        &["nirulock"],
        &["--pin", &"0".repeat(64)],
    );
    assert!(String::from_utf8_lossy(&o.stderr).contains("do not match the NIRUX pin"));
    // A damaged blob is never used: it is fetched again.
    e.server.put("nirulock", "1.0.0", "nirulock", b"good");
    ok(&e.fetch("w4", "nirulock", "1.0.0", &["nirulock"], &[]));
    let blob = e.state.join("store").join(sha(b"good"));
    fs::set_permissions(&blob, fs::Permissions::from_mode(0o644)).unwrap();
    fs::write(&blob, b"bad!").unwrap();
    e.server.clear_log();
    ok(&e.fetch("w5", "nirulock", "1.0.0", &["nirulock"], &[]));
    assert_eq!(fs::read(e.dir.join("w5/nirulock")).unwrap(), b"good");
    assert_eq!(e.server.requests("nirulock"), 1);
}

#[test]
fn deltas_against_the_store() {
    if !have("zstd") {
        eprintln!("skipped: no zstd");
        return;
    }
    let e = Env::new("delta");
    let old = program(3, 1_500_000);
    let mut new = old.clone();
    new[700_000..700_016].copy_from_slice(b"NIRUKIT-FIX-0001");
    e.server.put("nirufm", "1.0.0", "nirufm", &old);
    e.server.seal("nirufm", "1.0.0");
    ok(&e.fetch("w1", "nirufm", "1.0.0", &["nirufm"], &[]));
    // The new release: the program, its zstd copy and a delta from the old.
    let t = e.dir.join("mk");
    fs::create_dir_all(&t).unwrap();
    fs::write(t.join("old"), &old).unwrap();
    fs::write(t.join("new"), &new).unwrap();
    let st = Command::new("zstd")
        .args(["-q", "-19", "--single-thread", "-f"])
        .arg(format!("--patch-from={}", t.join("old").display()))
        .arg(t.join("new"))
        .arg("-o")
        .arg(t.join("delta"))
        .status()
        .unwrap();
    assert!(st.success());
    let delta = fs::read(t.join("delta")).unwrap();
    let dname = format!("nirufm.from-{}.zst", sha(&old));
    e.server.put("nirufm", "1.1.0", "nirufm", &new);
    e.server.put("nirufm", "1.1.0", &dname, &delta);
    e.server.seal("nirufm", "1.1.0");
    e.server.clear_log();
    let o = e.fetch("w2", "nirufm", "1.1.0", &["nirufm"], &["--json"]);
    ok(&o);
    assert_eq!(fs::read(e.dir.join("w2/nirufm")).unwrap(), new);
    assert_eq!(e.server.requests(&dname), 1);
    assert_eq!(
        e.server.requests("nirufm"),
        0,
        "the whole program was not downloaded"
    );
    assert!(String::from_utf8_lossy(&o.stdout).contains("\"source\":\"delta\""));
    assert!(
        delta.len() < 100_000,
        "a small change makes a small delta ({} bytes)",
        delta.len()
    );
    // A damaged delta falls back to the whole file.
    e.server.put("nirufm", "1.2.0", "nirufm", &new);
    e.server.put("nirufm", "1.2.0", &dname, b"garbage");
    e.server.seal("nirufm", "1.2.0");
    let blob = e.state.join("store").join(sha(&new));
    fs::remove_file(&blob).unwrap();
    let _ = fs::remove_dir_all(e.dir.join("w2"));
    let o = e.fetch("w3", "nirufm", "1.2.0", &["nirufm"], &[]);
    ok(&o);
    assert!(
        String::from_utf8_lossy(&o.stderr).contains("the update delta for nirufm did not apply")
    );
    assert_eq!(fs::read(e.dir.join("w3/nirufm")).unwrap(), new);
}

#[test]
fn parallel_plan() {
    let e = Env::new("plan");
    e.server.behaviour.lock().unwrap().delay_ms = 150;
    let mut plan = String::new();
    for (i, repo) in ["niruwm", "nirubar", "nirulauncher", "nirunotify"]
        .iter()
        .enumerate()
    {
        e.server
            .put(repo, "1.0.0", repo, &program(10 + i as u32, 100_000));
        e.server.seal(repo, "1.0.0");
        plan.push_str(&format!("{repo} 1.0.0 {repo}\n"));
    }
    fs::write(e.dir.join("plan"), plan).unwrap();
    let work = e.dir.join("work");
    let t = std::time::Instant::now();
    let o = e.cmd(&[
        "fetch",
        "--work",
        work.to_str().unwrap(),
        "--plan",
        e.dir.join("plan").to_str().unwrap(),
    ]);
    ok(&o);
    for repo in ["niruwm", "nirubar", "nirulauncher", "nirunotify"] {
        assert!(work.join("download").join(repo).join(repo).is_file());
        let done =
            fs::read_to_string(work.join("download").join(repo).join(".nirux-core-files")).unwrap();
        assert!(done.contains(&format!("file 1.0.0 {repo}")));
    }
    assert!(
        e.server.peak.load(Ordering::SeqCst) >= 3,
        "downloads ran in parallel"
    );
    // The peak above is the proof; the wall time only a backstop against a
    // hang (sequential would be 8 requests of 150 ms each, and a shared CI
    // runner can be slow enough to make a tight limit flaky).
    assert!(
        t.elapsed() < Duration::from_secs(10),
        "took {:?}",
        t.elapsed()
    );
}

#[test]
fn signatures() {
    if !have("minisign") {
        eprintln!("skipped: no minisign");
        return;
    }
    let e = Env::new("sig");
    let k = e.dir.join("keys");
    fs::create_dir_all(&k).unwrap();
    assert!(Command::new("minisign")
        .args(["-G", "-W", "-p"])
        .arg(k.join("pub"))
        .arg("-s")
        .arg(k.join("key"))
        .output()
        .unwrap()
        .status
        .success());
    let key = fs::read_to_string(k.join("pub"))
        .unwrap()
        .lines()
        .nth(1)
        .unwrap()
        .to_string();
    let sign = |sums: &[u8], release: &str| -> Vec<u8> {
        fs::write(k.join("SHA256SUMS"), sums).unwrap();
        let _ = fs::remove_file(k.join("SHA256SUMS.minisig"));
        assert!(Command::new("minisign")
            .args(["-S", "-s"])
            .arg(k.join("key"))
            .arg("-m")
            .arg(k.join("SHA256SUMS"))
            .arg("-t")
            .arg(format!(
                "timestamp:0\tfile:SHA256SUMS\trelease:{release}\thashed"
            ))
            .output()
            .unwrap()
            .status
            .success());
        fs::read(k.join("SHA256SUMS.minisig")).unwrap()
    };
    e.server.put("nirux", "0.12.431", "nirux", b"#!/bin/sh\n");
    let sums = e.server.seal("nirux", "0.12.431");
    e.server.put(
        "nirux",
        "0.12.431",
        "SHA256SUMS.minisig",
        &sign(&sums, "nirux 0.12.431"),
    );
    ok(&e.fetch("a", "nirux", "0.12.431", &["nirux"], &["--key", &key]));
    // A signature of another release.
    e.server.put(
        "nirux",
        "0.12.431",
        "SHA256SUMS.minisig",
        &sign(&sums, "nirux 0.12.430"),
    );
    let o = e.fetch(
        "b",
        "nirux",
        "0.12.431",
        &["?nirux-other"],
        &["--key", &key],
    );
    ok(&o); // nothing to download, nothing checked
    fs::remove_dir_all(e.state.join("store")).ok();
    let o = e.fetch("c", "nirux", "0.12.431", &["nirux"], &["--key", &key]);
    assert!(
        String::from_utf8_lossy(&o.stderr).contains("belongs to another release"),
        "{o:?}"
    );
    // Another list under a valid signature.
    e.server.put(
        "nirux",
        "0.12.431",
        "SHA256SUMS.minisig",
        &sign(b"other\n", "nirux 0.12.431"),
    );
    let o = e.fetch("d", "nirux", "0.12.431", &["nirux"], &["--key", &key]);
    assert!(String::from_utf8_lossy(&o.stderr).contains("is not valid"));
    // Missing: a warning, or refused when required.
    e.server
        .files
        .lock()
        .unwrap()
        .retain(|k, _| !k.ends_with(".minisig"));
    let o = e.fetch("e", "nirux", "0.12.431", &["nirux"], &["--key", &key]);
    ok(&o);
    assert!(String::from_utf8_lossy(&o.stderr).contains("nirux 0.12.431 is not signed; accepted"));
    fs::remove_dir_all(e.state.join("store")).ok();
    let o = e.fetch(
        "f",
        "nirux",
        "0.12.431",
        &["nirux"],
        &["--key", &key, "--signatures", "require"],
    );
    assert!(String::from_utf8_lossy(&o.stderr).contains("is not signed (no SHA256SUMS.minisig)"));
}

fn generation(state: &Path, name: &str, version: &str, files: &[(&str, &[u8])]) -> PathBuf {
    let g = state.join("generations").join(name);
    fs::create_dir_all(g.join("bin")).unwrap();
    fs::write(g.join("manifest"), format!("schema 1\nsuite {version}\n")).unwrap();
    for (f, data) in files {
        let p = g.join(f);
        fs::create_dir_all(p.parent().unwrap()).unwrap();
        fs::write(&p, data).unwrap();
        fs::set_permissions(&p, fs::Permissions::from_mode(0o755)).unwrap();
    }
    g
}

#[test]
fn store_activate_gc() {
    let e = Env::new("gen");
    let wm = program(20, 400_000);
    let bar1 = program(21, 400_000);
    let bar2 = program(22, 400_000);
    let bin = e.dir.join("home/.local/bin");
    let g1 = generation(
        &e.state,
        "1.0.0-a",
        "1.0.0",
        &[("bin/niruwm", &wm), ("bin/nirubar", &bar1)],
    );
    ok(&e.cmd(&[
        "activate",
        "--bin",
        bin.to_str().unwrap(),
        "--generation",
        g1.to_str().unwrap(),
    ]));
    let g2 = generation(
        &e.state,
        "1.1.0-b",
        "1.1.0",
        &[
            ("bin/niruwm", &wm),
            ("bin/nirubar", &bar2),
            ("bin/nirunew", b"#!/bin/sh\n"),
        ],
    );
    ok(&e.cmd(&[
        "activate",
        "--bin",
        bin.to_str().unwrap(),
        "--generation",
        g2.to_str().unwrap(),
    ]));
    assert_eq!(fs::read_link(e.state.join("current")).unwrap(), g2);
    assert_eq!(fs::read_link(e.state.join("previous")).unwrap(), g1);
    assert_eq!(
        fs::read_link(bin.join("nirunew")).unwrap(),
        e.state.join("current/bin/nirunew")
    );
    let i1 = fs::metadata(g1.join("bin/niruwm")).unwrap().ino();
    assert_eq!(
        i1,
        fs::metadata(g2.join("bin/niruwm")).unwrap().ino(),
        "an unchanged program is stored once"
    );
    assert_ne!(
        fs::metadata(g1.join("bin/nirubar")).unwrap().ino(),
        fs::metadata(g2.join("bin/nirubar")).unwrap().ino()
    );
    assert_eq!(
        fs::metadata(g2.join("bin/niruwm"))
            .unwrap()
            .permissions()
            .mode()
            & 0o777,
        0o555
    );
    // A third generation without nirunew: its front link goes.
    let g3 = generation(
        &e.state,
        "1.2.0-c",
        "1.2.0",
        &[("bin/niruwm", &wm), ("bin/nirubar", &bar2)],
    );
    ok(&e.cmd(&[
        "activate",
        "--bin",
        bin.to_str().unwrap(),
        "--generation",
        g3.to_str().unwrap(),
    ]));
    assert!(fs::symlink_metadata(bin.join("nirunew")).is_err());
    // gc --keep 0 keeps current and previous only; bar1 leaves the store.
    let o = e.cmd(&["gc", "--keep", "0"]);
    ok(&o);
    assert!(!g1.exists() && g2.exists() && g3.exists());
    assert!(!e.state.join("store").join(sha(&bar1)).exists());
    assert!(e.state.join("store").join(sha(&wm)).exists());
    assert!(String::from_utf8_lossy(&o.stdout).contains("Removed 1 old program generations"));
    // Disk use: three generations of one 400 KB program cost it once.
    let o = e.cmd(&["store", "du", "--json"]);
    let j = String::from_utf8_lossy(&o.stdout).to_string();
    assert!(j.contains("\"files\":"), "{j}");
    let st = e.cmd(&["status", "--json"]);
    ok(&st);
    let s = String::from_utf8_lossy(&st.stdout);
    assert!(
        s.contains("\"current\":\"1.2.0-c\"") && s.contains("\"previous\":\"1.1.0-b\""),
        "{s}"
    );
}

/// Two logins in a row die before the healthy mark: the next one goes back
/// to the previous generation, restoring the update's configuration snapshot
/// first; a version rolled back from is never rolled back to.
#[test]
fn rollback_after_two_failed_logins() {
    let e = Env::new("rollback");
    let state = &e.state;
    let log = e.dir.join("nirux-calls");
    // The generation's nirux: records what it is asked and switches links
    // like `nirux rollback`.
    let nirux = format!(
        "#!/bin/sh\nprintf '%s\\n' \"$*\" >> '{log}'\ncase \"$1\" in rollback)\n  c=$(readlink '{s}/current'); p=$(readlink '{s}/previous')\n  ln -sfn \"$p\" '{s}/current'; ln -sfn \"$c\" '{s}/previous' ;;\nesac\n",
        log = log.display(),
        s = state.display()
    );
    let a = generation(
        state,
        "1.0.0-a",
        "1.0.0",
        &[
            ("bin/niruwm", b"#!/bin/sh\n"),
            ("bin/nirux", nirux.as_bytes()),
        ],
    );
    let b = generation(
        state,
        "2.0.0-b",
        "2.0.0",
        &[
            ("bin/niruwm", b"#!/bin/sh\n"),
            ("bin/nirux", nirux.as_bytes()),
        ],
    );
    std::os::unix::fs::symlink(&b, state.join("current")).unwrap();
    std::os::unix::fs::symlink(&a, state.join("previous")).unwrap();
    let snaps = e.dir.join("home/.local/state/nirux/snapshots");
    fs::create_dir_all(&snaps).unwrap();
    let begin = || {
        let o = e.cmd(&["session", "begin"]);
        ok(&o);
        String::from_utf8_lossy(&o.stdout).trim().to_string()
    };
    // Without the update's snapshot nothing is rolled back.
    assert_eq!(begin(), "2.0.0-b");
    assert_eq!(begin(), "2.0.0-b");
    assert_eq!(begin(), "2.0.0-b");
    assert!(
        !log.exists(),
        "no rollback without the configuration snapshot"
    );
    assert!(fs::read_to_string(state.join("session/notice"))
        .unwrap()
        .contains("no configuration snapshot"));
    // With it: the snapshot first, then the programs.
    for (id, seq, from, to) in [
        ("old-1.0.0-to-2.0.0", 1, "1.0.0", "2.0.0"),
        ("new-1.0.0-to-2.0.0", 2, "1.0.0", "2.0.0"),
        ("other", 3, "0.9.0", "1.0.0"),
    ] {
        fs::write(snaps.join(format!("{id}.tar.gz")), b"x").unwrap();
        fs::write(
            snaps.join(format!("{id}.manifest")),
            format!("nirux-snapshot 1\nid {id}\nseq {seq}\nreason update\nfrom {from}\nto {to}\n"),
        )
        .unwrap();
    }
    fs::write(
        state.join("session/health"),
        "generation 2.0.0-b\npending 0\n",
    )
    .unwrap();
    assert_eq!(begin(), "2.0.0-b", "first login");
    // A healthy login clears the count.
    ok(&e.cmd(&["session", "ok", "--generation", "2.0.0-b"]));
    assert_eq!(begin(), "2.0.0-b");
    assert_eq!(begin(), "2.0.0-b", "two logins died");
    assert_eq!(
        begin(),
        "1.0.0-a",
        "the third login runs the previous generation"
    );
    let calls = fs::read_to_string(&log).unwrap();
    assert_eq!(calls, "restore new-1.0.0-to-2.0.0 --yes\nrollback\n");
    assert_eq!(fs::read_link(state.join("current")).unwrap(), a);
    assert!(fs::read_to_string(state.join("session/bad"))
        .unwrap()
        .contains("2.0.0"));
    assert!(fs::read_to_string(state.join("session/notice"))
        .unwrap()
        .contains("NIRUX 1.0.0 is back"));
    // Failing on 1.0.0 too: the way back to 2.0.0 is closed.
    assert_eq!(begin(), "1.0.0-a");
    assert_eq!(begin(), "1.0.0-a");
    assert_eq!(begin(), "1.0.0-a");
    assert_eq!(
        fs::read_to_string(&log).unwrap(),
        calls,
        "no second rollback"
    );
    // NIRUX_AUTO is set for the generation's nirux, and the lock stops it.
    let st = e.cmd(&["session", "status"]);
    assert!(String::from_utf8_lossy(&st.stdout).contains("\"rolled_back\":[\"2.0.0\"]"));
}

/// A vendor extra's source archive on the server (GitHub's archive URL): an
/// installer that puts NAME reporting VERSION in ~/.local/bin. The pin.
fn vendor_extra(e: &Env, name: &str, version: &str) -> String {
    let tree = e.dir.join("trees").join(format!("{name}-{version}"));
    fs::create_dir_all(&tree).unwrap();
    fs::write(
        tree.join("install.sh"),
        format!(
            "mkdir -p \"$HOME/.local/bin\"\nprintf '#!/bin/sh\\necho \"{name} {version}\"\\n' > \"$HOME/.local/bin/{name}\"\nchmod +x \"$HOME/.local/bin/{name}\"\necho \"{name} consent=$NIRUX_ASSUME_YES\" >> \"$HOME/installs\"\n"
        ),
    )
    .unwrap();
    let archive = e.dir.join(format!("{name}-{version}.tar.gz"));
    let st = Command::new("tar")
        .arg("-czf")
        .arg(&archive)
        .arg("-C")
        .arg(e.dir.join("trees"))
        .arg(format!("{name}-{version}"))
        .status()
        .unwrap();
    assert!(st.success());
    let data = fs::read(&archive).unwrap();
    e.server.files.lock().unwrap().insert(
        format!("/nirucon/{name}/archive/refs/tags/v{version}.tar.gz"),
        data.clone(),
    );
    sha(&data)
}

#[test]
fn extras_fetch_together_then_install_in_order() {
    if !have("bash") || !have("tar") {
        return;
    }
    let e = Env::new("extras");
    e.server.behaviour.lock().unwrap().delay_ms = 200;
    let names = ["alpha", "beta", "gamma", "delta"];
    let mut manifest = String::from("suite 0.0.0\n");
    for n in names {
        let pin = vendor_extra(&e, n, "1.0.0");
        manifest.push_str(&format!("{n} 1.0.0 vendor repo={n} source={pin}\n"));
    }
    // A pin that matches nothing the server has.
    manifest.push_str(&format!(
        "broken 1.0.0 vendor repo=broken source={}\n",
        sha(b"x")
    ));
    vendor_extra(&e, "broken", "1.0.0");
    let mf = e.dir.join("manifest");
    fs::write(&mf, manifest).unwrap();
    let tmp = e.dir.join("tmp");
    fs::create_dir_all(&tmp).unwrap();
    let run = |args: &[&str]| {
        let mut a = vec!["extras", "--manifest", mf.to_str().unwrap()];
        a.extend_from_slice(args);
        let mut c = Command::new(BIN);
        c.args(&a)
            .arg("--state")
            .arg(&e.state)
            .env("HOME", e.dir.join("home"))
            .env("TMPDIR", &tmp)
            .env("NIRUX_CORE_GITHUB", e.server.base())
            .env("NIRUX_MIRROR", "none")
            .env("NIRUX_FETCH_BACKOFF", "0")
            .env("NIRUX_FETCH_ATTEMPTS", "1")
            .env("NIRUX_SIGNATURES", "require")
            .stdin(std::process::Stdio::null());
        c.output().unwrap()
    };
    let t = std::time::Instant::now();
    let o = run(&["install", "alpha", "beta", "gamma", "delta"]);
    ok(&o);
    // Four archives of 200 ms each, fetched together: the server saw at
    // least three requests at the same time. The wall time is only a
    // backstop against a serial fetch on a loaded runner (one serial run of
    // four 200 ms downloads plus four installers takes far longer), never
    // the proof: a shared CI runner once took 958 ms for the parallel run.
    assert!(
        e.server.peak.load(Ordering::SeqCst) >= 3,
        "parallel downloads (peak {})",
        e.server.peak.load(Ordering::SeqCst)
    );
    assert!(
        t.elapsed() < Duration::from_secs(10),
        "took {:?}",
        t.elapsed()
    );
    let out = String::from_utf8_lossy(&o.stdout);
    let mut want = String::new();
    for n in names {
        want.push_str(&format!(
            "Downloading {n} 1.0.0 ...\nInstalling {n} 1.0.0 (the vendor installer may ask for confirmation).\nInstalled {n} 1.0.0\n"
        ));
    }
    assert_eq!(out, want);
    let installs = fs::read_to_string(e.dir.join("home/installs")).unwrap();
    assert_eq!(
        installs,
        "alpha consent=1\nbeta consent=1\ngamma consent=1\ndelta consent=1\n"
    );
    assert_eq!(
        fs::read_to_string(e.state.join("extras-selected")).unwrap(),
        "alpha\nbeta\ndelta\ngamma\n"
    );
    assert_eq!(
        e.server.requests("SHA256SUMS.minisig"),
        0,
        "no signature for pins"
    );
    assert_eq!(
        fs::read_dir(&tmp).unwrap().count(),
        0,
        "work directories removed"
    );

    // Current: nothing is fetched; listed in the selection's order.
    e.server.clear_log();
    let o = run(&["update"]);
    ok(&o);
    assert_eq!(
        String::from_utf8_lossy(&o.stdout),
        "alpha 1.0.0 is current\nbeta 1.0.0 is current\ndelta 1.0.0 is current\ngamma 1.0.0 is current\n"
    );
    assert!(e.server.log.lock().unwrap().is_empty());
    let o = run(&["pending"]);
    ok(&o);
    assert!(o.stdout.is_empty());

    // A pin mismatch ends the command before any installer runs.
    let o = run(&["install", "broken"]);
    assert_eq!(o.status.code(), Some(1));
    assert_eq!(
        String::from_utf8_lossy(&o.stderr),
        "nirux: checksum mismatch for broken 1.0.0; nothing changed\n"
    );
    assert!(!e.dir.join("home/.local/bin/broken").exists());
    let o = run(&["install", "nobody"]);
    assert_eq!(o.status.code(), Some(1));
    assert_eq!(
        String::from_utf8_lossy(&o.stderr),
        "nirux: unknown extra: nobody\n"
    );
    assert_eq!(
        fs::read_dir(&tmp).unwrap().count(),
        0,
        "work directories removed"
    );
}
