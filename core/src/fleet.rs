//! `nirux fleet`: see and update the NIRUX machines on this Tailscale
//! network (`nirux-core fleet`, called by the shell's `fleet_command`).
//!
//! Hosts come from `tailscale status --json` (Linux peers) or from [fleet] in
//! ~/.config/nirux/fleet.toml. Every remote command is `sh -s` with the script
//! on standard input, or a plain program path: the login shell on a host may
//! be fish, which does not understand sh syntax in an ssh command line. The
//! probes run in parallel, one thread per host; the output, the `--json`
//! shape (NIRUSTORE, NIRUTOUCH and nirurel read it), the configuration and
//! the state files (fleet-known, fleet-pending) are those of the shell
//! version this replaces.

use crate::net::Net;
use crate::proc::{self, capture, which, Output};
use crate::util::{env_num, now_secs, Fail, Res};
use std::collections::{HashMap, HashSet};
use std::fs;
use std::io::{self, IsTerminal, Read, Write};
use std::os::fd::AsFd;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::thread;
use std::time::Duration;

/// Runs on each host through `sh -s`: key=value lines; it only reads files
/// and the process table and never asks for anything.
const PROBE: &str = include_str!("fleet-probe.sh");
/// The remote helper behind `lock.KEY`.
const LOCK: &str = include_str!("fleet-lock.sh");

macro_rules! say {
    ($($t:tt)*) => {
        out_line(&format!($($t)*))
    };
}
macro_rules! esay {
    ($($t:tt)*) => {
        err_line(&format!($($t)*))
    };
}

/// One line on standard output; a closed pipe is not an error here.
fn out_line(s: &str) {
    let mut o = io::stdout().lock();
    let _ = o.write_all(s.as_bytes());
    let _ = o.write_all(b"\n");
}
fn err_line(s: &str) {
    let mut o = io::stderr().lock();
    let _ = o.write_all(s.as_bytes());
    let _ = o.write_all(b"\n");
}

fn die<T>(msg: impl Into<String>) -> Res<T> {
    Err(Fail::new(msg))
}

/// A host name goes to ssh as an argument, so it must look like one (and
/// can never start with "-", which ssh would read as an option).
pub fn valid_host(h: &str) -> bool {
    !h.is_empty()
        && !h.starts_with('-')
        && h.bytes()
            .all(|c| c.is_ascii_alphanumeric() || b"._@-".contains(&c))
}

/// A KEY is section.key (or a top-level key) in bare TOML names.
fn valid_key(k: &str) -> bool {
    !k.is_empty()
        && !k.starts_with('.')
        && !k.ends_with('.')
        && !k.contains("..")
        && k.bytes()
            .all(|c| c.is_ascii_alphanumeric() || b"_.-".contains(&c))
}

/// `${h#*@}`: the host without a user.
pub(crate) fn bare(h: &str) -> &str {
    h.split_once('@').map(|(_, r)| r).unwrap_or(h)
}

/// The strings of array KEY in table [TABLE] of a TOML file (`toml_list`).
/// Arrays may span lines; an absent file or key gives nothing.
pub fn toml_list(file: &Path, table: &str, want: &str) -> Vec<String> {
    let Ok(text) = fs::read(file) else {
        return Vec::new();
    };
    let text = String::from_utf8_lossy(&text);
    let mut out = Vec::new();
    let emit = |v: &str, out: &mut Vec<String>| {
        let b = v.as_bytes();
        let mut i = 0;
        while i < b.len() {
            let q = b[i];
            if q == b'"' || q == b'\'' {
                if let Some(end) = v[i + 1..].find(q as char) {
                    out.push(v[i + 1..i + 1 + end].to_string());
                    i += end + 2;
                    continue;
                }
                break;
            }
            i += 1;
        }
    };
    let mut sec = String::new();
    let mut collecting = false;
    let mut buf = String::new();
    for raw in text.lines() {
        let line = match raw.find('#') {
            Some(p) => &raw[..p],
            None => raw,
        };
        if collecting {
            buf.push(' ');
            buf.push_str(line);
            if line.contains(']') {
                emit(&buf, &mut out);
                collecting = false;
            }
            continue;
        }
        if line.trim_start().starts_with('[') {
            sec = line
                .chars()
                .filter(|c| !matches!(c, '[' | ']') && !c.is_whitespace())
                .collect();
            continue;
        }
        if sec != table {
            continue;
        }
        let Some(eq) = line.find('=') else { continue };
        let key: String = line[..eq].trim().chars().filter(|&c| c != '"').collect();
        if key != want {
            continue;
        }
        buf = line[eq + 1..].to_string();
        if buf.contains(']') {
            emit(&buf, &mut out);
        } else {
            collecting = true;
        }
    }
    out
}

/// awk's `S + 0` in thousandths: the number at the start of S, 0 when
/// there is none (versions and load averages need no more).
fn awk_milli(s: &str) -> i64 {
    let t = s.trim_start();
    let (neg, t) = match t.as_bytes().first() {
        Some(b'-') => (true, &t[1..]),
        Some(b'+') => (false, &t[1..]),
        _ => (false, t),
    };
    let mut v: i64 = 0;
    let mut it = t.bytes().peekable();
    while let Some(c) = it.peek().copied().filter(u8::is_ascii_digit) {
        v = v.saturating_mul(10).saturating_add((c - b'0') as i64);
        it.next();
    }
    v = v.saturating_mul(1000);
    if it.peek() == Some(&b'.') {
        it.next();
        let mut scale = 100;
        while let Some(c) = it.peek().copied().filter(u8::is_ascii_digit) {
            v = v.saturating_add((c - b'0') as i64 * scale);
            scale /= 10;
            it.next();
        }
    }
    if neg {
        -v
    } else {
        v
    }
}

/// Is version A older than B (`fleet_older`)?
pub fn older(a: &str, b: &str) -> bool {
    let x: Vec<&str> = a.split('.').collect();
    let y: Vec<&str> = b.split('.').collect();
    for i in 0..x.len().max(y.len()) {
        let p = awk_milli(x.get(i).copied().unwrap_or(""));
        let q = awk_milli(y.get(i).copied().unwrap_or(""));
        if p < q {
            return true;
        }
        if p > q {
            return false;
        }
    }
    false
}

/// Digits only, or "" (`fleet_num`).
fn num(s: &str) -> String {
    if !s.is_empty() && s.bytes().all(|c| c.is_ascii_digit()) {
        s.to_string()
    } else {
        String::new()
    }
}

/// A duration as 2d3h, 4h5m or 6m; "-" for none (`fleet_age`).
fn age(s: &str) -> String {
    let Ok(v) = s.parse::<i64>() else {
        return "-".into();
    };
    let v = v.max(0);
    if v >= 86400 {
        format!("{}d{}h", v / 86400, v % 86400 / 3600)
    } else if v >= 3600 {
        format!("{}h{}m", v / 3600, v % 3600 / 60)
    } else {
        format!("{}m", v / 60)
    }
}

/// One short health summary from disk use %, free KiB, failed units, stale
/// sessions and lock state: "ok" or the problems, comma separated.
fn health(disk: &str, free: &str, failed: &str, stale: &str, lock: &str) -> String {
    let mut p: Vec<String> = Vec::new();
    if let Ok(d) = disk.parse::<u64>() {
        let warn = std::env::var("NIRUX_FLEET_DISK_WARN")
            .ok()
            .filter(|w| !w.is_empty())
            .unwrap_or_else(|| "90".into());
        let full = warn.parse::<i64>().map(|w| d as i64 >= w).unwrap_or(false)
            || free.parse::<u64>().map(|f| f < 5_242_880).unwrap_or(false);
        if full {
            p.push(format!("disk {disk}%"));
        }
    }
    let plural = |n: u64, what: &str| format!("{n} {what}{}", if n == 1 { "" } else { "s" });
    if let Ok(n) = failed.parse::<u64>() {
        if n > 0 {
            p.push(plural(n, "failed unit"));
        }
    }
    if let Ok(n) = stale.parse::<u64>() {
        if n > 0 {
            p.push(plural(n, "stale session"));
        }
    }
    match lock {
        "" | "ok" => {}
        "no-pam" => p.push("lock: no PAM file".into()),
        "no-idle" => p.push("lock: niruidle not running".into()),
        "no-nirulock" => p.push("lock: nirulock missing".into()),
        other => p.push(format!("lock: {other}")),
    }
    if p.is_empty() {
        "ok".into()
    } else {
        p.join(", ")
    }
}

/// A JSON string as the shell wrote it: control characters dropped.
fn jstr(s: &str) -> String {
    let mut o = String::with_capacity(s.len() + 2);
    o.push('"');
    for c in s.chars() {
        match c {
            '\\' => o.push_str("\\\\"),
            '"' => o.push_str("\\\""),
            c if (c as u32) < 0x20 => {}
            c => o.push(c),
        }
    }
    o.push('"');
    o
}
fn jstr_or_null(s: &str) -> String {
    if s.is_empty() {
        "null".into()
    } else {
        jstr(s)
    }
}
fn jbool(s: &str) -> &'static str {
    match s {
        "" => "null",
        "1" => "true",
        _ => "false",
    }
}
fn jnum(s: &str) -> String {
    if s.is_empty() {
        "null".into()
    } else {
        s.to_string()
    }
}

/// Columns padded to the widest cell plus two, the last one not padded.
pub(crate) fn columns(rows: &[Vec<String>]) -> String {
    let m = rows.iter().map(Vec::len).max().unwrap_or(0);
    let mut w = vec![0usize; m];
    for r in rows {
        for (i, c) in r.iter().enumerate() {
            w[i] = w[i].max(c.chars().count());
        }
    }
    let mut s = String::new();
    for r in rows {
        for (i, width) in w.iter().enumerate() {
            let c = r.get(i).map(String::as_str).unwrap_or("");
            s.push_str(c);
            if i + 1 < m {
                for _ in c.chars().count()..width + 2 {
                    s.push(' ');
                }
            }
        }
        s.push('\n');
    }
    s
}

/// A sparkline of values from 0 to 100, one block per value.
fn spark(values: &[i64]) -> String {
    const B: [char; 8] = ['▁', '▂', '▃', '▄', '▅', '▆', '▇', '█'];
    values
        .iter()
        .map(|&v| B[(v.clamp(0, 100) * 7 / 100) as usize])
        .collect()
}

/// The release number in GitHub's latest-release answer.
fn latest_tag(json: &str) -> String {
    for line in json.lines() {
        // sed's greedy `.*"tag_name"`: the last one on the line.
        let Some(p) = line.rfind("\"tag_name\"") else {
            continue;
        };
        let rest = line[p + 10..].trim_start_matches([' ', '\t']);
        let Some(rest) = rest.strip_prefix(':') else {
            continue;
        };
        let rest = rest.trim_start_matches([' ', '\t']);
        let Some(rest) = rest.strip_prefix('"') else {
            continue;
        };
        let rest = rest.strip_prefix('v').unwrap_or(rest);
        let end = rest
            .find(|c: char| !(c.is_ascii_digit() || c == '.'))
            .unwrap_or(rest.len());
        let v = &rest[..end];
        if v.starts_with(|c: char| c.is_ascii_digit()) && rest[end..].starts_with('"') {
            return v.to_string();
        }
    }
    String::new()
}

fn connect_timeout() -> String {
    std::env::var("NIRUX_FLEET_TIMEOUT")
        .ok()
        .filter(|v| !v.is_empty())
        .unwrap_or_else(|| "5".into())
}

fn ssh_batch(host: &str) -> Command {
    let mut c = Command::new("ssh");
    c.args([
        "-o",
        "BatchMode=yes",
        "-o",
        &format!("ConnectTimeout={}", connect_timeout()),
        host,
    ]);
    c
}

/// A probe of one host: its key=value lines, its error output and exit.
#[derive(Clone, Debug, Default)]
struct Probe {
    o: Output,
}

impl Probe {
    /// The first value of KEY, without `|` and tabs (`fleet_field`).
    fn field(&self, key: &str) -> String {
        for line in self.o.out.lines() {
            if let Some(v) = line.strip_prefix(key).and_then(|r| r.strip_prefix('=')) {
                return v.chars().filter(|&c| c != '|' && c != '\t').collect();
            }
        }
        if key == "rc" {
            return self.o.rc.to_string();
        }
        String::new()
    }
}

fn probe(host: &str, local: bool) -> Probe {
    let o = if local {
        let mut c = Command::new("sh");
        c.arg("-s");
        capture(c, PROBE.as_bytes().to_vec(), None, false)
    } else {
        let t = connect_timeout().parse::<u64>().unwrap_or(5);
        let mut c = ssh_batch(host);
        c.args(["sh", "-s"]);
        capture(
            c,
            PROBE.as_bytes().to_vec(),
            Some(Duration::from_secs(t + 10)),
            false,
        )
    };
    Probe { o }
}

#[derive(Clone, Debug)]
struct Host {
    name: String,
    /// '1' online, '0' Tailscale says offline, '?' unknown (probe it).
    on: char,
    local: bool,
}

/// One host's row; empty strings are unknown values.
#[derive(Clone, Debug, Default)]
struct Row {
    host: String,
    local: bool,
    state: String,
    version: String,
    latest: String,
    behind: String,
    relogin: String,
    session: String,
    locked: String,
    distro: String,
    uptime: String,
    updated: String,
    extras: String,
    last_version: String,
    last_seen: String,
    disk: String,
    disk_free: String,
    failed: String,
    stale: String,
    lock: String,
}

impl Row {
    /// The shell's |-separated row (`nirux-core fleet rows`, for nirux sync).
    fn line(&self) -> String {
        [
            self.host.as_str(),
            if self.local { "1" } else { "0" },
            &self.state,
            &self.version,
            &self.latest,
            &self.behind,
            &self.relogin,
            &self.session,
            &self.locked,
            &self.distro,
            &self.uptime,
            &self.updated,
            &self.extras,
            &self.last_version,
            &self.last_seen,
            &self.disk,
            &self.disk_free,
            &self.failed,
            &self.stale,
            &self.lock,
        ]
        .join("|")
    }
}

pub(crate) struct Tailscale {
    pub me: String,
    pub peers: Vec<(String, bool)>,
}

/// Linux peers and this machine's name; Err is why Tailscale cannot be used.
pub(crate) fn tailscale() -> Result<Tailscale, &'static str> {
    if which("tailscale").is_none() {
        return Err("tailscale is not installed");
    }
    let mut c = Command::new("tailscale");
    c.args(["status", "--json"]);
    let o = capture(c, Vec::new(), Some(Duration::from_secs(10)), false);
    if o.rc != 0 {
        return Err("tailscale is not running");
    }
    let bad = "tailscale is not running or not logged in";
    let d = json::parse(&o.out).ok_or(bad)?;
    if d.get("BackendState").and_then(json::J::str) != Some("Running") {
        return Err(bad);
    }
    let name = |p: Option<&json::J>| -> String {
        let Some(p) = p else { return String::new() };
        let dns = p.get("DNSName").and_then(json::J::str).unwrap_or("");
        let first = dns.split('.').next().unwrap_or("");
        if !first.is_empty() {
            return first.to_string();
        }
        p.get("HostName")
            .and_then(json::J::str)
            .unwrap_or("")
            .to_string()
    };
    let me = name(d.get("Self"));
    let mut peers: Vec<(String, bool)> = Vec::new();
    if let Some(json::J::Obj(m)) = d.get("Peer") {
        let mut all: Vec<(String, &json::J)> = m.iter().map(|(_, p)| (name(Some(p)), p)).collect();
        all.sort_by(|a, b| a.0.cmp(&b.0));
        for (n, p) in all {
            let os = p.get("OS").and_then(json::J::str).unwrap_or("");
            if os.eq_ignore_ascii_case("linux") && !n.is_empty() {
                peers.push((n, p.get("Online").map(json::J::truthy).unwrap_or(false)));
            }
        }
    }
    Ok(Tailscale { me, peers })
}

struct Fleet {
    config: PathBuf,
    state: PathBuf,
    known: PathBuf,
    pending: PathBuf,
    from: &'static str,
    note: String,
    me: String,
    hosts: Vec<Host>,
    hidden_offline: Vec<String>,
    hidden_nonirux: Vec<String>,
    probes: HashMap<String, Probe>,
    rows: Vec<Row>,
    latest: String,
    latest_ok: bool,
    /// nirux fleet top asks GitHub once, not every round.
    keep_latest: bool,
    ask_github: bool,
    now: i64,
    /// Load history per host for nirux fleet top.
    history: HashMap<String, Vec<i64>>,
}

impl Fleet {
    fn new(state: PathBuf, config_dir: PathBuf) -> Fleet {
        Fleet {
            config: config_dir.join("fleet.toml"),
            known: state.join("fleet-known"),
            pending: state.join("fleet-pending"),
            state,
            from: "none",
            note: String::new(),
            me: String::new(),
            hosts: Vec::new(),
            hidden_offline: Vec::new(),
            hidden_nonirux: Vec::new(),
            probes: HashMap::new(),
            rows: Vec::new(),
            latest: String::new(),
            latest_ok: false,
            keep_latest: false,
            ask_github: true,
            now: 0,
            history: HashMap::new(),
        }
    }

    fn usage(&self) {
        say!("Usage: nirux fleet [status] [--json]");
        say!("       nirux fleet update HOST...|--all|--behind");
        say!("       nirux fleet setup [HOST...]");
        say!("       nirux fleet set KEY VALUE [HOST...]");
        say!("       nirux fleet top [--interval SECONDS] [--once]");
        say!("       nirux fleet pending [apply|clear [HOST]]");
        say!("KEY is a NIRUWM key such as idle.screensaver_timeout (niructl config set) or");
        say!("screensaver.KEY for ~/.config/niruui/screensaver.toml (niruscreensaver --set),");
        say!(
            "or lock.KEY for a top-level key of ~/.config/niruui/lock.toml (checked by nirulock)."
        );
        say!("A host that is offline gets the setting later: at the next nirux fleet command,");
        say!("login or wake-up on this machine while it is online (nirux fleet pending).");
        say!(
            "Hosts: Linux peers from Tailscale that have NIRUX, or [fleet] hosts/exclude in {}.",
            self.config.display()
        );
    }

    /// "NAME VERSION EPOCH" lines of the hosts seen with NIRUX.
    fn known_lines(&self) -> Vec<Vec<String>> {
        fs::read(&self.known)
            .map(|b| {
                String::from_utf8_lossy(&b)
                    .lines()
                    .map(|l| l.split_whitespace().map(String::from).collect())
                    .collect()
            })
            .unwrap_or_default()
    }

    /// Decide the host list (`fleet_hosts`).
    fn discover(&mut self) {
        self.hosts.clear();
        self.hidden_offline.clear();
        self.me.clear();
        self.note.clear();
        let ts = match tailscale() {
            Ok(t) => {
                self.me = t.me.clone();
                Some(t)
            }
            Err(why) => {
                self.note = why.to_string();
                None
            }
        };
        let cfg_hosts = toml_list(&self.config, "fleet", "hosts");
        let cfg_exclude = toml_list(&self.config, "fleet", "exclude");
        self.from = "tailscale";
        if !cfg_hosts.is_empty() {
            self.from = "config";
            let myname = proc::first_line("uname", &["-n"], None);
            for h in cfg_hosts {
                if !valid_host(&h) {
                    esay!(
                        "nirux fleet: ignoring invalid host name in {}: {h}",
                        self.config.display()
                    );
                    continue;
                }
                let b = bare(&h);
                let mut on = '?';
                if let Some(t) = &ts {
                    if let Some((_, o)) = t.peers.iter().find(|(n, _)| n == b) {
                        on = if *o { '1' } else { '0' };
                    }
                }
                let local = (!self.me.is_empty() && b == self.me) || b == myname;
                if local {
                    on = '1';
                }
                self.hosts.push(Host { name: h, on, local });
            }
        } else if let Some(t) = &ts {
            if !self.me.is_empty() {
                self.hosts.push(Host {
                    name: self.me.clone(),
                    on: '1',
                    local: true,
                });
            }
            let known = self.known_lines();
            for (h, online) in &t.peers {
                if !valid_host(h) {
                    continue;
                }
                // An offline peer cannot be asked whether it has NIRUX; list
                // it when it was seen with NIRUX before, so a laptop that is
                // away still shows up.
                if !online && !known.iter().any(|l| l.first() == Some(h)) {
                    self.hidden_offline.push(h.clone());
                    continue;
                }
                self.hosts.push(Host {
                    name: h.clone(),
                    on: if *online { '1' } else { '0' },
                    local: false,
                });
            }
        } else {
            self.from = "none";
        }
        if !cfg_exclude.is_empty() {
            let x: HashSet<&str> = cfg_exclude
                .iter()
                .map(|e| e.split_whitespace().next().unwrap_or(""))
                .collect();
            self.hosts.retain(|h| !x.contains(h.name.as_str()));
            self.hidden_offline.retain(|h| !x.contains(h.as_str()));
        }
    }

    /// Probe all hosts in parallel and the latest release once, then make
    /// one row per host (`fleet_collect`).
    fn collect(&mut self) {
        self.discover();
        let github = if self.ask_github && !(self.keep_latest && self.latest_ok) {
            Some(thread::spawn(fetch_latest))
        } else {
            None
        };
        let probes: Vec<_> = self
            .hosts
            .iter()
            .filter(|h| h.on != '0')
            .map(|h| {
                let (n, l) = (h.name.clone(), h.local);
                (h.name.clone(), thread::spawn(move || probe(&n, l)))
            })
            .collect();
        for (name, t) in probes {
            let p = t.join().unwrap_or_default();
            self.probes.insert(name, p);
        }
        if let Some(t) = github {
            let (ok, v) = t.join().unwrap_or((false, String::new()));
            self.latest_ok = ok;
            self.latest = v;
        }
        self.now = now_secs() as i64;
        self.rows.clear();
        self.hidden_nonirux.clear();
        let hosts = self.hosts.clone();
        let from = self.from;
        for h in hosts {
            self.classify(&h.name, h.on, h.local, from);
        }
        self.remember();
    }

    /// Turn the probe of a host into a row (`fleet_classify`). With source
    /// tailscale, a host that answers without NIRUX is not part of the fleet
    /// and is only named below the table.
    fn classify(&mut self, h: &str, on: char, local: bool, from: &str) {
        let mut r = Row {
            host: h.to_string(),
            local,
            latest: self.latest.clone(),
            ..Row::default()
        };
        if on == '0' {
            r.state = "offline".into();
        } else {
            let p = self.probes.get(h).cloned().unwrap_or_default();
            let present = p.field("nirux");
            let err = p.o.err.to_ascii_lowercase();
            let has = |pats: &[&str]| pats.iter().any(|x| err.contains(x));
            if present == "present" {
                r.state = "online".into();
                r.version = p.field("version");
                r.relogin = p.field("relogin");
                r.session = p.field("session");
                r.locked = p.field("locked");
                r.distro = p.field("distro");
                r.uptime = num(&p.field("uptime"));
                let upd = num(&p.field("updated"));
                r.extras = num(&p.field("extras"));
                let rnow = num(&p.field("now"));
                r.disk = num(&p.field("disk"));
                r.disk_free = num(&p.field("disk_free_kib"));
                r.failed = num(&p.field("failed"));
                r.stale = num(&p.field("stale_sessions"));
                r.lock = p
                    .field("lock")
                    .chars()
                    .filter(|c| c.is_ascii_lowercase() || *c == '-')
                    .collect();
                // Age on the host's own clock, so clock skew does not matter.
                r.updated = match (rnow.parse::<i64>(), upd.parse::<i64>()) {
                    (Ok(n), Ok(u)) => (n - u).to_string(),
                    _ => String::new(),
                };
                if !self.latest.is_empty() && !r.version.is_empty() {
                    r.behind = if older(&r.version, &self.latest) {
                        "1"
                    } else {
                        "0"
                    }
                    .into();
                }
            } else if present == "absent" {
                r.state = "nonirux".into();
            } else if has(&[
                "permission denied",
                "host key verification failed",
                "too many authentication",
            ]) {
                r.state = "noaccess".into();
            } else if has(&[
                "timed out",
                "no route to host",
                "could not resolve",
                "name or service not known",
                "network is unreachable",
            ]) || p.field("rc") == "124"
                || on != '1'
            {
                r.state = "offline".into();
            } else {
                r.state = "noaccess".into();
            }
        }
        if r.state == "offline" {
            let known = self.known_lines();
            let last = known
                .iter()
                .rev()
                .find(|l| l.first().map(String::as_str) == Some(h));
            if let Some(l) = last {
                r.last_version = l.get(1).cloned().unwrap_or_default();
                let seen = num(l.get(2).map(String::as_str).unwrap_or(""));
                if let Ok(s) = seen.parse::<i64>() {
                    r.last_seen = (self.now - s).to_string();
                }
            }
        }
        if r.state == "nonirux" && from == "tailscale" {
            self.hidden_nonirux.push(h.to_string());
            return;
        }
        self.rows.push(r);
    }

    /// Remember the hosts seen with NIRUX: "NAME VERSION EPOCH".
    fn remember(&self) {
        let mut seen: Vec<(String, String)> = Vec::new();
        for r in self.rows.iter().filter(|r| r.state == "online") {
            match seen.iter_mut().find(|(h, _)| *h == r.host) {
                Some(s) => s.1 = r.version.clone(),
                None => seen.push((r.host.clone(), r.version.clone())),
            }
        }
        if seen.is_empty() || fs::create_dir_all(&self.state).is_err() {
            return;
        }
        let mut lines: Vec<String> = fs::read(&self.known)
            .map(|b| {
                String::from_utf8_lossy(&b)
                    .lines()
                    .filter(|l| {
                        let first = l.split_whitespace().next().unwrap_or("");
                        !seen.iter().any(|(h, _)| h == first)
                    })
                    .map(String::from)
                    .collect()
            })
            .unwrap_or_default();
        for (h, v) in &seen {
            lines.push(format!("{h} {v} {}", self.now));
        }
        lines.sort();
        let mut text = lines.join("\n");
        text.push('\n');
        let tmp = PathBuf::from(format!(
            "{}.tmp.{}",
            self.known.display(),
            std::process::id()
        ));
        if fs::write(&tmp, text).is_err() || fs::rename(&tmp, &self.known).is_err() {
            let _ = fs::remove_file(&tmp);
        }
    }

    fn row(&self, h: &str) -> Option<&Row> {
        self.rows.iter().find(|r| r.host == h)
    }
    fn state_of(&self, h: &str) -> String {
        self.row(h).map(|r| r.state.clone()).unwrap_or_default()
    }

    fn note_lines(&self) -> Vec<String> {
        if self.from == "none" {
            vec![
                format!(
                    "Note: {}, and {} lists no hosts.",
                    self.note,
                    self.config.display()
                ),
                "Add [fleet] hosts = [\"HOST\", ...] there, or start Tailscale.".into(),
            ]
        } else if self.from == "config" && !self.note.is_empty() {
            vec![format!(
                "Note: {}; using the hosts in {}.",
                self.note,
                self.config.display()
            )]
        } else {
            Vec::new()
        }
    }
    fn note(&self) {
        for l in self.note_lines() {
            say!("{l}");
        }
    }

    /// A named host outside the discovered fleet is still checked before use.
    fn add_named(&mut self, targets: &[String]) {
        for h in targets {
            if self.row(h).is_some() {
                continue;
            }
            let p = probe(h, false);
            self.probes.insert(h.clone(), p);
            self.classify(h, '?', false, "config");
        }
    }

    fn status(&mut self, args: &[String]) -> Res<u8> {
        let mut as_json = false;
        for a in args {
            match a.as_str() {
                "--json" => as_json = true,
                "--help" | "-h" => {
                    self.usage();
                    return Ok(0);
                }
                _ => return die(format!("unknown option for fleet status: {a}")),
            }
        }
        self.collect();
        if as_json {
            let mut o = io::stdout().lock();
            let _ = o.write_all(self.json().as_bytes());
            return Ok(0);
        }
        self.note();
        self.apply_pending(true);
        if self.rows.is_empty() {
            say!("No NIRUX hosts found.");
            return Ok(0);
        }
        let _ = io::stdout().lock().write_all(self.table().as_bytes());
        if !self.hidden_offline.is_empty() {
            say!(
                "Offline, never seen with NIRUX (not listed): {} ",
                self.hidden_offline.join(" ")
            );
        }
        if !self.hidden_nonirux.is_empty() {
            say!(
                "Reachable without NIRUX (not listed): {} ",
                self.hidden_nonirux.join(" ")
            );
        }
        if self.rows.iter().any(|r| r.state == "noaccess") {
            say!("No access: no SSH key login from this machine. Run nirux fleet setup [HOST...],");
            say!(
                "or list a machine that is not a NIRUX desktop under exclude in {}.",
                self.config.display()
            );
        }
        if self.latest.is_empty() {
            say!("Latest release unknown (GitHub could not be reached).");
        }
        let waiting = self.pending_entries();
        if !waiting.is_empty() {
            let mut hosts: Vec<&str> = waiting.iter().map(|e| e.0.as_str()).collect();
            hosts.sort();
            hosts.dedup();
            let mut s = String::new();
            for h in hosts {
                s.push_str(h);
                s.push(' ');
            }
            say!("Waiting for offline hosts: {s}(nirux fleet pending)");
        }
        Ok(0)
    }

    fn table(&self) -> String {
        let mut t: Vec<Vec<String>> = vec![[
            "HOST", "STATE", "NIRUX", "BEHIND", "RELOGIN", "LOCKED", "DISTRO", "UP", "UPDATED",
            "HEALTH",
        ]
        .iter()
        .map(|s| s.to_string())
        .collect()];
        let dash = |n: usize| vec!["-".to_string(); n];
        for r in &self.rows {
            let h = if r.local {
                format!("{} (this)", r.host)
            } else {
                r.host.clone()
            };
            match r.state.as_str() {
                "online" => {
                    let beh = match r.behind.as_str() {
                        "1" => format!("yes ({})", r.latest),
                        "0" => "no".into(),
                        _ => "?".into(),
                    };
                    let rel = if !r.relogin.is_empty() {
                        format!("yes: {}", r.relogin)
                    } else if r.session == "1" {
                        "no".into()
                    } else {
                        "no session".into()
                    };
                    let or_q = |s: &str| {
                        if s.is_empty() {
                            "?".to_string()
                        } else {
                            s.to_string()
                        }
                    };
                    t.push(vec![
                        h,
                        "online".into(),
                        or_q(&r.version),
                        beh,
                        rel,
                        if r.locked == "1" { "yes" } else { "no" }.into(),
                        or_q(&r.distro),
                        age(&r.uptime),
                        if r.updated.is_empty() {
                            "-".into()
                        } else {
                            format!("{} ago", age(&r.updated))
                        },
                        health(&r.disk, &r.disk_free, &r.failed, &r.stale, &r.lock),
                    ]);
                }
                "offline" => {
                    if !r.last_version.is_empty() {
                        let mut v = vec![h, "offline".into(), format!("({})", r.last_version)];
                        v.extend(dash(5));
                        v.push(format!("seen {} ago", age(&r.last_seen)));
                        t.push(v);
                    } else {
                        let mut v = vec![h, "offline".into()];
                        v.extend(dash(7));
                        t.push(v);
                    }
                }
                "noaccess" | "nonirux" => {
                    let what = if r.state == "noaccess" {
                        "no access (run nirux fleet setup)"
                    } else {
                        "no NIRUX"
                    };
                    let mut v = vec![h, what.into()];
                    v.extend(dash(7));
                    t.push(v);
                }
                _ => {}
            }
        }
        columns(&t)
    }

    fn json(&self) -> String {
        let mut s = format!(
            "{{\"schema\":1,\"source\":{},\"note\":{},\"latest\":{},\"hosts\":[",
            jstr(self.from),
            jstr_or_null(&self.note),
            jstr_or_null(&self.latest)
        );
        for (i, r) in self.rows.iter().enumerate() {
            if i > 0 {
                s.push(',');
            }
            let online = r.state == "online";
            let relb = if online {
                if r.relogin.is_empty() {
                    "0"
                } else {
                    "1"
                }
            } else {
                ""
            };
            let progs: Vec<String> = r.relogin.split_whitespace().map(jstr).collect();
            let st = match r.state.as_str() {
                "noaccess" => "no-access",
                "nonirux" => "no-nirux",
                x => x,
            };
            s.push_str(&format!(
                "{{\"host\":{},\"local\":{},\"state\":{},\"version\":{},\"behind\":{},\"relogin\":{},\"relogin_programs\":[{}],",
                jstr(&r.host),
                if r.local { "true" } else { "false" },
                jstr(st),
                jstr_or_null(&r.version),
                jbool(&r.behind),
                jbool(relb),
                progs.join(",")
            ));
            s.push_str(&format!(
                "\"session\":{},\"locked\":{},\"distro\":{},\"uptime_seconds\":{},\"updated_seconds_ago\":{},\"extras\":{},\"last_version\":{},\"last_seen_seconds_ago\":{}",
                jbool(&r.session),
                jbool(&r.locked),
                jstr_or_null(&r.distro),
                jnum(&r.uptime),
                jnum(&r.updated),
                jnum(&r.extras),
                jstr_or_null(&r.last_version),
                jnum(&r.last_seen)
            ));
            if online {
                s.push_str(&format!(
                    ",\"health\":{{\"summary\":{},\"disk_percent\":{},\"disk_free_kib\":{},\"failed_units\":{},\"stale_sessions\":{},\"lock\":{}}}",
                    jstr(&health(&r.disk, &r.disk_free, &r.failed, &r.stale, &r.lock)),
                    jnum(&r.disk),
                    jnum(&r.disk_free),
                    jnum(&r.failed),
                    jnum(&r.stale),
                    jstr_or_null(&r.lock)
                ));
                // Read from the probe itself, as the shell did.
                let p = self.probes.get(&r.host).cloned().unwrap_or_default();
                let sa = num(&p.field("session_age"));
                let sok = match (
                    num(&p.field("now")).parse::<i64>(),
                    num(&p.field("session_ok")).parse::<i64>(),
                ) {
                    (Ok(n), Ok(k)) => (n - k).to_string(),
                    _ => String::new(),
                };
                let lan: String = p
                    .field("lan")
                    .chars()
                    .filter(|c| c.is_ascii_digit() || ('a'..='f').contains(c))
                    .collect();
                s.push_str(&format!(
                    ",\"session_seconds\":{},\"session_ok_seconds_ago\":{},\"lan\":{},\"playing\":{}",
                    jnum(&sa),
                    jnum(&sok),
                    jstr_or_null(&lan),
                    jstr_or_null(&p.field("playing"))
                ));
            }
            s.push('}');
        }
        s.push_str("]}\n");
        s
    }

    /// Run a NIRUX command on a host with a terminal, so sudo asks there.
    /// The command is a plain program path relative to the remote home.
    fn run_on(&self, h: &str, args: &[&str]) -> bool {
        let local = self.row(h).map(|r| r.local).unwrap_or(false);
        let status = if local {
            let home = std::env::var("HOME").unwrap_or_default();
            Command::new(format!("{home}/.local/bin/nirux"))
                .args(args)
                .status()
        } else {
            Command::new("ssh")
                .args(["-t", h, ".local/bin/nirux"])
                .args(args)
                .status()
        };
        status.map(|s| s.success()).unwrap_or(false)
    }

    fn update(&mut self, args: &[String]) -> Res<u8> {
        let mut mode = "";
        let mut targets: Vec<String> = Vec::new();
        for a in args {
            match a.as_str() {
                "--all" => mode = "all",
                "--behind" => mode = "behind",
                "--help" | "-h" => {
                    self.usage();
                    return Ok(0);
                }
                s if s.starts_with('-') => {
                    return die(format!("unknown option for fleet update: {s}"))
                }
                s => {
                    if !valid_host(s) {
                        return die(format!("invalid host name: {s}"));
                    }
                    targets.push(s.to_string());
                }
            }
        }
        if mode.is_empty() && targets.is_empty() {
            return die("usage: nirux fleet update HOST...|--all|--behind");
        }
        if !mode.is_empty() && !targets.is_empty() {
            return die("give host names or --all/--behind, not both");
        }
        if !io::stdin().is_terminal() {
            esay!("nirux fleet: not a terminal; sudo on the hosts may be unable to ask for a password.");
        }
        say!("Checking the fleet...");
        self.collect();
        self.note();
        if !mode.is_empty() {
            targets = self
                .rows
                .iter()
                .filter(|r| r.state == "online" && (mode == "all" || r.behind == "1"))
                .map(|r| r.host.clone())
                .collect();
            if mode == "behind" && self.latest.is_empty() {
                return die(
                    "latest release unknown (GitHub could not be reached); name the hosts instead",
                );
            }
            if targets.is_empty() {
                say!("No online host to update (--{mode}).");
                return Ok(0);
            }
        }
        self.add_named(&targets);
        let (mut failed, mut done, mut skipped) = (String::new(), String::new(), String::new());
        for h in &targets {
            match self.state_of(h).as_str() {
                "online" => {}
                st => {
                    match st {
                        "offline" => say!("== {h}: offline, skipped"),
                        "noaccess" => {
                            say!("== {h}: no SSH access, skipped (run nirux fleet setup {h})")
                        }
                        "nonirux" => say!("== {h}: NIRUX is not installed there, skipped"),
                        _ => say!("== {h}: not a known fleet host, skipped"),
                    }
                    skipped.push(' ');
                    skipped.push_str(h);
                    continue;
                }
            }
            let row = self.row(h).cloned().unwrap_or_default();
            say!("== {h}: nirux update (from {})", row.version);
            let mut ok = self.run_on(h, &["update"]);
            // `nirux update` does not touch extras; update the selected ones
            // too, as a normal update round does.
            if ok && row.extras.parse::<u64>().map(|n| n > 0).unwrap_or(false) {
                say!("== {h}: nirux extras update");
                ok = self.run_on(h, &["extras", "update"]);
            }
            let p = probe(h, row.local);
            let after = p.field("version");
            let rel = p.field("relogin");
            let session = p.field("session");
            self.probes.insert(h.clone(), p);
            let after = if after.is_empty() {
                "?".to_string()
            } else {
                after
            };
            let mut msg = if ok {
                done.push(' ');
                done.push_str(h);
                format!("== {h}: updated, now {after}")
            } else {
                failed.push(' ');
                failed.push_str(h);
                format!("== {h}: FAILED, still {after}")
            };
            if !rel.is_empty() {
                msg.push_str(&format!("; relogin needed ({rel}); nothing was logged out"));
            } else if session == "1" {
                msg.push_str("; running session is current");
            }
            say!("{msg}");
        }
        let or_none = |s: &str| {
            if s.is_empty() {
                " none".to_string()
            } else {
                s.to_string()
            }
        };
        say!(
            "Fleet update: updated:{}; failed:{}; skipped:{}",
            or_none(&done),
            or_none(&failed),
            or_none(&skipped)
        );
        Ok(if failed.is_empty() { 0 } else { 1 })
    }

    fn setup(&mut self, args: &[String]) -> Res<u8> {
        let mut targets: Vec<String> = Vec::new();
        for a in args {
            match a.as_str() {
                "--help" | "-h" => {
                    self.usage();
                    return Ok(0);
                }
                s if s.starts_with('-') => {
                    return die(format!("unknown option for fleet setup: {s}"))
                }
                s => {
                    if !valid_host(s) {
                        return die(format!("invalid host name: {s}"));
                    }
                    targets.push(s.to_string());
                }
            }
        }
        if which("ssh").is_none() {
            return die("install ssh (the OpenSSH client) first");
        }
        if which("ssh-copy-id").is_none() {
            return die("ssh-copy-id is missing (it comes with the OpenSSH client)");
        }
        if targets.is_empty() {
            say!("Checking the fleet...");
            self.collect();
            self.note();
            targets = self
                .rows
                .iter()
                .filter(|r| r.state == "noaccess")
                .map(|r| r.host.clone())
                .collect();
            if targets.is_empty() {
                say!("Every online host already accepts this key; nothing to set up.");
                return Ok(0);
            }
        }
        let home = std::env::var("HOME").unwrap_or_default();
        let key = format!("{home}/.ssh/id_ed25519");
        let pubkey = format!("{key}.pub");
        let have = Path::new(&pubkey).is_file();
        say!("nirux fleet setup will:");
        if have {
            say!("  - use your existing key {pubkey}");
        } else {
            say!("  - create an ed25519 key {key} (ssh-keygen asks for an optional passphrase)");
        }
        say!("  - copy the public key to: {}", targets.join(" "));
        say!("    (ssh-copy-id asks for your password on each host once)");
        say!("  - check that each host then accepts the key (ssh -o BatchMode=yes HOST true)");
        say!("It changes no Tailscale, sshd or PAM settings.");
        {
            let mut o = io::stdout().lock();
            let _ = write!(o, "Continue? [y/N] ");
            let _ = o.flush();
        }
        let answer = read_line();
        if !matches!(answer.as_str(), "y" | "Y" | "yes" | "YES") {
            say!("Cancelled.");
            return Ok(1);
        }
        if !have {
            let dir = PathBuf::from(&home).join(".ssh");
            let _ = fs::create_dir_all(&dir);
            let _ = fs::set_permissions(&dir, std::os::unix::fs::PermissionsExt::from_mode(0o700));
            let user = proc::first_line("id", &["-un"], None);
            let mut host = proc::first_line("hostname", &[], None);
            if host.is_empty() {
                host = proc::first_line("uname", &["-n"], None);
            }
            let ok = Command::new("ssh-keygen")
                .args([
                    "-t",
                    "ed25519",
                    "-f",
                    &key,
                    "-C",
                    &format!("{user}@{host} nirux fleet"),
                ])
                .status()
                .map(|s| s.success())
                .unwrap_or(false);
            if !ok {
                return die("ssh-keygen failed");
            }
        }
        let mut failed = String::new();
        for h in &targets {
            say!("== {h}");
            let ok = Command::new("ssh-copy-id")
                .args(["-i", &pubkey, h])
                .status()
                .map(|s| s.success())
                .unwrap_or(false)
                && ssh_batch(h)
                    .arg("true")
                    .status()
                    .map(|s| s.success())
                    .unwrap_or(false);
            if ok {
                say!("== {h}: key login works");
            } else {
                say!("== {h}: FAILED (key login still does not work)");
                failed.push(' ');
                failed.push_str(h);
            }
        }
        if !failed.is_empty() {
            say!("Setup failed for:{failed}");
            return Ok(1);
        }
        say!("All hosts accept the key. Try: nirux fleet status");
        Ok(0)
    }

    /// Set KEY to VALUE on a host (LOCAL runs it here); Err is the tool's
    /// own output, for a failure report.
    fn set_one(&self, h: &str, local: bool, key: &str, value: &str) -> Result<(), String> {
        let script = set_script(key, value).into_bytes();
        let o = if local {
            let mut c = Command::new("sh");
            c.arg("-s");
            capture(c, script, None, true)
        } else {
            let mut c = ssh_batch(h);
            c.args(["sh", "-s"]);
            capture(c, script, Some(Duration::from_secs(60)), true)
        };
        if o.rc == 0 {
            Ok(())
        } else {
            Err(o.out)
        }
    }

    fn pending_entries(&self) -> Vec<(String, String, String, String)> {
        let Ok(b) = fs::read(&self.pending) else {
            return Vec::new();
        };
        String::from_utf8_lossy(&b)
            .lines()
            .filter(|l| !l.is_empty())
            .map(|l| {
                let mut f = l.splitn(4, '\t');
                let mut n = || f.next().unwrap_or("").to_string();
                (n(), n(), n(), n())
            })
            .collect()
    }

    fn write_pending(&self, entries: &[(String, String, String, String)]) -> io::Result<()> {
        if entries.is_empty() {
            let _ = fs::remove_file(&self.pending);
            return Ok(());
        }
        let mut text = String::new();
        for (h, k, v, t) in entries {
            text.push_str(&format!("{h}\t{k}\t{v}\t{t}\n"));
        }
        fs::create_dir_all(&self.state)?;
        let tmp = PathBuf::from(format!(
            "{}.tmp.{}",
            self.pending.display(),
            std::process::id()
        ));
        fs::write(&tmp, text)?;
        fs::rename(&tmp, &self.pending).inspect_err(|_| {
            let _ = fs::remove_file(&tmp);
        })
    }

    /// Apply queued settings to the hosts that are online now. QUIET prints
    /// only what was applied or failed.
    fn apply_pending(&self, quiet: bool) {
        let entries = self.pending_entries();
        if entries.is_empty() {
            return;
        }
        let mut keep = Vec::new();
        for e in entries {
            let (h, k, v, _) = &e;
            match self.state_of(h).as_str() {
                "online" => {
                    let local = self.row(h).map(|r| r.local).unwrap_or(false);
                    match self.set_one(h, local, k, v) {
                        Ok(()) => {
                            say!("== {h}: {k} = {v} (waiting since it was offline)");
                            continue;
                        }
                        Err(out) => set_failed(h, &out),
                    }
                }
                "nonirux" => {
                    if !quiet {
                        say!("== {h}: NIRUX is gone there; dropped {k}");
                    }
                    continue;
                }
                _ => {}
            }
            keep.push(e);
        }
        let _ = self.write_pending(&keep);
    }

    fn set(&mut self, args: &[String]) -> Res<u8> {
        let mut rest = args;
        if let Some(first) = rest.first() {
            match first.as_str() {
                "--help" | "-h" => {
                    self.usage();
                    return Ok(0);
                }
                "--" => rest = &rest[1..],
                _ => {}
            }
        }
        if rest.len() < 2 {
            return die("usage: nirux fleet set KEY VALUE [HOST...]");
        }
        let (key, value) = (rest[0].clone(), rest[1].clone());
        if !valid_key(&key) {
            return die(format!(
                "not a key: {key} (write section.key, for example idle.screensaver_timeout)"
            ));
        }
        if key.starts_with("lock.") && key[5..].contains('.') {
            return die("lock.KEY sets a top-level key of lock.toml, such as lock.layout");
        }
        if value.contains('\t') || value.contains('\n') {
            return die("a value cannot contain tabs or line breaks");
        }
        let mut hosts: Vec<String> = Vec::new();
        for h in &rest[2..] {
            if !valid_host(h) {
                return die(format!("invalid host name: {h}"));
            }
            hosts.push(h.clone());
        }
        say!("Checking the fleet...");
        self.collect();
        self.note();
        self.apply_pending(true);
        if hosts.is_empty() {
            hosts = self
                .rows
                .iter()
                .filter(|r| matches!(r.state.as_str(), "online" | "offline" | "noaccess"))
                .map(|r| r.host.clone())
                .collect();
            if hosts.is_empty() {
                return die("no NIRUX hosts found (nirux fleet status)");
            }
        }
        self.add_named(&hosts);
        let (mut done, mut queued, mut failed, mut skipped) =
            (String::new(), String::new(), String::new(), String::new());
        let add = |s: &mut String, h: &str| {
            s.push(' ');
            s.push_str(h);
        };
        for h in &hosts {
            match self.state_of(h).as_str() {
                "online" => {
                    let local = self.row(h).map(|r| r.local).unwrap_or(false);
                    match self.set_one(h, local, &key, &value) {
                        Ok(()) => {
                            say!("== {h}: {key} = {value}");
                            add(&mut done, h);
                            // A value set now replaces an older one waiting
                            // for this host.
                            if self.pending.exists() {
                                let mut e = self.pending_entries();
                                e.retain(|(eh, ek, _, _)| !(eh == h && *ek == key));
                                let _ = self.write_pending(&e);
                            }
                        }
                        Err(out) => {
                            set_failed(h, &out);
                            add(&mut failed, h);
                        }
                    }
                }
                "offline" => {
                    let mut e = self.pending_entries();
                    e.retain(|(eh, ek, _, _)| !(eh == h && *ek == key));
                    e.push((
                        h.clone(),
                        key.clone(),
                        value.clone(),
                        now_secs().to_string(),
                    ));
                    if self.write_pending(&e).is_err() {
                        return die(format!("could not write {}", self.pending.display()));
                    }
                    say!("== {h}: offline; set when it is next online");
                    add(&mut queued, h);
                }
                "noaccess" => {
                    say!("== {h}: no SSH access, skipped (nirux fleet setup {h})");
                    add(&mut skipped, h);
                }
                "nonirux" => {
                    say!("== {h}: NIRUX is not installed there, skipped");
                    add(&mut skipped, h);
                }
                _ => {
                    say!("== {h}: not a known fleet host, skipped");
                    add(&mut skipped, h);
                }
            }
        }
        let or_none = |s: &str| {
            if s.is_empty() {
                " none".to_string()
            } else {
                s.to_string()
            }
        };
        say!(
            "Fleet set {key}: set:{}; waiting:{}; failed:{}; skipped:{}",
            or_none(&done),
            or_none(&queued),
            or_none(&failed),
            or_none(&skipped)
        );
        Ok(if failed.is_empty() { 0 } else { 1 })
    }

    fn pending_cmd(&mut self, args: &[String]) -> Res<u8> {
        let sub = args.first().map(String::as_str).unwrap_or("list");
        let arg2 = args.get(1).map(String::as_str).unwrap_or("");
        match sub {
            "list" => {
                let e = self.pending_entries();
                if e.is_empty() {
                    say!("No settings are waiting for an offline host.");
                    return Ok(0);
                }
                say!("Waiting for these hosts to come online:");
                for (h, k, v, _) in e {
                    say!("  {h:<16} {k} = {v}");
                }
            }
            "apply" => {
                if self.pending_entries().is_empty() {
                    return Ok(0);
                }
                self.collect();
                self.apply_pending(arg2 == "--quiet");
            }
            "clear" => {
                if !self.pending.exists() {
                    say!("Nothing is waiting.");
                    return Ok(0);
                }
                if !arg2.is_empty() {
                    let mut e = self.pending_entries();
                    e.retain(|x| x.0 != arg2);
                    let _ = self.write_pending(&e);
                    say!("Cleared the waiting settings for {arg2}.");
                } else {
                    let _ = fs::remove_file(&self.pending);
                    say!("Cleared all waiting settings.");
                }
            }
            s => {
                return die(format!(
                    "unknown fleet pending command: {s} (apply or clear)"
                ))
            }
        }
        Ok(0)
    }

    /// One screen of nirux fleet top from the current probes.
    fn top_render(&mut self, every: u64, samples: usize) {
        let mut out = String::new();
        if io::stdout().is_terminal() {
            out.push_str("\x1b[H\x1b[2J");
        }
        let clock = proc::first_line("date", &["+%H:%M:%S"], None);
        let latest = if self.latest.is_empty() {
            "?"
        } else {
            &self.latest
        };
        out.push_str(&format!(
            "NIRUX fleet  {clock}   latest {latest}   every {every}s, q quits\n\n"
        ));
        let mut t: Vec<Vec<String>> = vec![vec![
            "HOST".into(),
            "STATE".into(),
            "NIRUX".into(),
            "LOAD".into(),
            format!("LAST {samples}"),
            "MEM".into(),
            "DISK".into(),
            "LOCKED".into(),
            "RESTART".into(),
        ]];
        let d = || "-".to_string();
        for r in self.rows.clone() {
            let h = if r.local {
                format!("{}*", r.host)
            } else {
                r.host.clone()
            };
            match r.state.as_str() {
                "online" => {
                    let p = self.probes.get(&r.host).cloned().unwrap_or_default();
                    let cores = p.field("cores");
                    let load = p.field("load");
                    let l = awk_milli(if load.is_empty() { "0" } else { &load });
                    let c = awk_milli(if cores.is_empty() { "1" } else { &cores }).max(1000);
                    let pct = l * 100 / c;
                    let hist = self.history.entry(r.host.clone()).or_default();
                    hist.push(pct);
                    if hist.len() > samples {
                        hist.drain(..hist.len() - samples);
                    }
                    let graph = spark(hist);
                    let mem = p.field("mem");
                    let mut stale = p.field("stale");
                    if !r.relogin.is_empty() && stale.is_empty() {
                        stale = r.relogin.clone();
                    }
                    let mut ver = r.version.clone();
                    if r.behind == "1" {
                        ver = format!("{ver} (behind)");
                    }
                    let q = |s: &str| {
                        if s.is_empty() {
                            "?".to_string()
                        } else {
                            s.to_string()
                        }
                    };
                    t.push(vec![
                        h,
                        "online".into(),
                        q(&ver),
                        q(&load),
                        graph,
                        format!("{}%", q(&mem)),
                        format!("{}%", q(&r.disk)),
                        if r.locked == "1" { "yes" } else { "no" }.into(),
                        if stale.is_empty() { d() } else { stale },
                    ]);
                }
                "offline" => t.push(vec![
                    h,
                    "offline".into(),
                    if r.last_version.is_empty() {
                        String::new()
                    } else {
                        format!("({})", r.last_version)
                    },
                    d(),
                    String::new(),
                    d(),
                    d(),
                    d(),
                    d(),
                ]),
                "noaccess" | "nonirux" => t.push(vec![
                    h,
                    if r.state == "noaccess" {
                        "no access"
                    } else {
                        "no NIRUX"
                    }
                    .into(),
                    d(),
                    d(),
                    String::new(),
                    d(),
                    d(),
                    d(),
                    d(),
                ]),
                _ => {}
            }
        }
        out.push_str(&columns(&t));
        out.push_str("\n* this machine. LOAD is the 1-minute load; the graph is load per core.\n");
        let mut o = io::stdout().lock();
        let _ = o.write_all(out.as_bytes());
        let _ = o.flush();
    }

    fn top(&mut self, args: &[String]) -> Res<u8> {
        let (mut every, mut once, samples) = ("5".to_string(), false, 20usize);
        let mut it = args.iter();
        while let Some(a) = it.next() {
            match a.as_str() {
                "--once" => once = true,
                "--interval" => {
                    every = it
                        .next()
                        .cloned()
                        .filter(|v| !v.is_empty())
                        .unwrap_or_else(|| "5".into())
                }
                "--help" | "-h" => {
                    say!("usage: nirux fleet top [--interval SECONDS] [--once]");
                    return Ok(0);
                }
                s => return die(format!("unknown option for fleet top: {s}")),
            }
        }
        let every: u64 = match every.parse() {
            Ok(n) if n > 0 && every.bytes().all(|c| c.is_ascii_digit()) => n,
            _ => return die("the interval is whole seconds, at least 1"),
        };
        if !(io::stdin().is_terminal() && io::stdout().is_terminal()) {
            once = true;
        }
        self.collect();
        if once {
            self.top_render(every, samples);
            return Ok(0);
        }
        let saved = proc::first_line("stty", &["-g"], None);
        let tenths = (every * 10).min(255).to_string();
        // Without isig, Ctrl+C reaches this loop as a key and the terminal is
        // always put back as it was.
        let _ = Command::new("stty")
            .args(["-icanon", "-echo", "-isig", "min", "0", "time", &tenths])
            .status();
        {
            let mut o = io::stdout().lock();
            let _ = o.write_all(b"\x1b[?25l");
            let _ = o.flush();
        }
        let input = io::stdin()
            .as_fd()
            .try_clone_to_owned()
            .map(fs::File::from)
            .ok();
        self.keep_latest = true;
        loop {
            self.top_render(every, samples);
            let mut b = [0u8; 1];
            let key = match &input {
                Some(f) => match (&*f).read(&mut b) {
                    Ok(1) => b[0],
                    _ => 0,
                },
                None => {
                    thread::sleep(Duration::from_secs(every));
                    0
                }
            };
            if matches!(key, b'q' | b'Q' | 3 | 4) {
                break;
            }
            self.collect();
        }
        if !saved.is_empty() {
            let _ = Command::new("stty").arg(&saved).status();
        }
        let mut o = io::stdout().lock();
        let _ = o.write_all(b"\x1b[?25h\n");
        let _ = o.flush();
        Ok(0)
    }
}

/// One line from standard input, read byte by byte so that nothing meant
/// for the programs started after it is taken (the shell's `read`).
pub(crate) fn read_line() -> String {
    let Ok(fd) = io::stdin().as_fd().try_clone_to_owned() else {
        return String::new();
    };
    let mut f = fs::File::from(fd);
    let mut line = Vec::new();
    let mut b = [0u8; 1];
    while let Ok(1) = f.read(&mut b) {
        if b[0] == b'\n' {
            break;
        }
        line.push(b[0]);
    }
    String::from_utf8_lossy(&line).into_owned()
}

fn set_failed(h: &str, out: &str) {
    let last = out
        .lines()
        .rev()
        .find(|l| !l.starts_with(['-', '+', '@', ' ']) && !l.is_empty())
        .unwrap_or("");
    say!("== {h}: FAILED: {last}");
}

/// Quote for sh: the value travels to the host inside a script on stdin,
/// never on the ssh command line, which a fish login shell would parse.
fn sh_quote(s: &str) -> String {
    format!("'{}'", s.replace('\'', "'\\''"))
}

/// VALUE as TOML: true, false and numbers as they are, anything else a
/// string.
fn toml_value(v: &str) -> String {
    let n = v.strip_prefix('-').unwrap_or(v);
    let number = {
        let (int, frac) = match n.split_once('.') {
            Some((i, f)) => (i, Some(f)),
            None => (n, None),
        };
        !int.is_empty()
            && int.bytes().all(|c| c.is_ascii_digit())
            && frac.is_none_or(|f| !f.is_empty() && f.bytes().all(|c| c.is_ascii_digit()))
    };
    if v == "true" || v == "false" || number {
        v.to_string()
    } else {
        format!("\"{}\"", v.replace('\\', "\\\\").replace('"', "\\\""))
    }
}

/// The script that sets KEY to VALUE on a host. The running session's
/// DISPLAY is borrowed, so NIRUWM reloads at once even over SSH.
fn set_script(key: &str, value: &str) -> String {
    let cmd = if let Some(k) = key.strip_prefix("screensaver.") {
        format!(
            "\"$HOME/.local/bin/niruscreensaver\" --set {} {}",
            sh_quote(k),
            sh_quote(value)
        )
    } else if let Some(k) = key.strip_prefix("lock.") {
        format!(
            "fleet_lock_set {} {}",
            sh_quote(k),
            sh_quote(&toml_value(value))
        )
    } else {
        format!(
            "\"$HOME/.local/bin/niructl\" config set {} {} --yes",
            sh_quote(key),
            sh_quote(value)
        )
    };
    let mut s = String::new();
    if key.starts_with("lock.") {
        s.push_str(LOCK);
    }
    s.push_str(
        r#"if [ -z "${DISPLAY:-}" ]; then
  wm=$(pgrep -o -u "$(id -u)" -x niruwm 2>/dev/null)
  if [ -n "$wm" ] && [ -r "/proc/$wm/environ" ]; then
    for v in DISPLAY XAUTHORITY; do
      x=$(tr '\0' '\n' < "/proc/$wm/environ" | sed -n "s/^$v=//p" | head -n 1)
      [ -z "$x" ] || export "$v=$x"
    done
  fi
fi
"#,
    );
    s.push_str(&cmd);
    s.push_str(" < /dev/null\n");
    s
}

/// GitHub's latest NIRUX release, at most NIRUX_FETCH_ATTEMPTS (2) tries.
fn fetch_latest() -> (bool, String) {
    let mut net = Net::from_env();
    net.attempts = env_num("NIRUX_FETCH_ATTEMPTS", 2).max(1);
    let dir = std::env::var("TMPDIR")
        .ok()
        .filter(|d| !d.is_empty())
        .unwrap_or_else(|| "/tmp".into());
    let tmp = PathBuf::from(dir).join(format!("nirux-fleet-latest.{}", std::process::id()));
    let _ = fs::remove_file(&tmp);
    let ok = net.attempts(
        "https://api.github.com/repos/nirucon/nirux/releases/latest",
        &tmp,
        net.attempts,
        true,
    );
    let text = fs::read(&tmp).unwrap_or_default();
    let _ = fs::remove_file(&tmp);
    let ok = ok && !text.is_empty();
    (ok, latest_tag(&String::from_utf8_lossy(&text)))
}

/// `nirux-core fleet [--state DIR] [--config DIR] ARGS...`.
pub fn main(args: &[String], default_state: PathBuf) -> Res<u8> {
    let mut state = default_state;
    let mut config = match std::env::var("XDG_CONFIG_HOME") {
        Ok(x) if !x.is_empty() => PathBuf::from(x).join("nirux"),
        _ => PathBuf::from(std::env::var("HOME").unwrap_or_default()).join(".config/nirux"),
    };
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--state" | "--config" if i + 1 < args.len() => {
                let v = PathBuf::from(&args[i + 1]);
                if args[i] == "--state" {
                    state = v;
                } else {
                    config = v;
                }
                i += 2;
            }
            _ => break,
        }
    }
    let args = &args[i..];
    let mut f = Fleet::new(state, config);
    let action = args.first().map(String::as_str).unwrap_or("status");
    let rest = if args.is_empty() { args } else { &args[1..] };
    match action {
        "--json" => {
            let mut a = vec!["--json".to_string()];
            a.extend_from_slice(rest);
            f.status(&a)
        }
        "status" => f.status(rest),
        "update" => f.update(rest),
        "setup" => f.setup(rest),
        "set" => f.set(rest),
        "top" => f.top(rest),
        "pending" => f.pending_cmd(rest),
        "--help" | "-h" | "help" => {
            f.usage();
            Ok(0)
        }
        // For nirux sync: the rows of the online fleet (the note on standard
        // error), and this machine's Tailscale name.
        "rows" => {
            f.ask_github = false;
            f.collect();
            for l in f.note_lines() {
                esay!("{l}");
            }
            let mut s = String::new();
            for r in &f.rows {
                s.push_str(&r.line());
                s.push('\n');
            }
            let _ = io::stdout().lock().write_all(s.as_bytes());
            Ok(0)
        }
        "self" => match tailscale() {
            Ok(t) => {
                say!("{}", t.me);
                Ok(0)
            }
            Err(_) => Ok(1),
        },
        s => die(format!(
            "unknown fleet command: {s} (status, update, setup, set or pending)"
        )),
    }
}

/// Just enough JSON for `tailscale status --json` (and `nirux sleep`).
pub(crate) mod json {
    pub enum J {
        Null,
        Bool(bool),
        Num,
        Str(String),
        Arr(Vec<J>),
        Obj(Vec<(String, J)>),
    }

    impl J {
        pub fn get(&self, k: &str) -> Option<&J> {
            match self {
                J::Obj(m) => m.iter().find(|(n, _)| n == k).map(|(_, v)| v),
                _ => None,
            }
        }
        pub fn str(&self) -> Option<&str> {
            match self {
                J::Str(s) => Some(s),
                _ => None,
            }
        }
        /// Python's truth value, as `if p.get("Online")` used it.
        pub fn truthy(&self) -> bool {
            match self {
                J::Null => false,
                J::Bool(b) => *b,
                J::Num => true,
                J::Str(s) => !s.is_empty(),
                J::Arr(a) => !a.is_empty(),
                J::Obj(m) => !m.is_empty(),
            }
        }
    }

    pub fn parse(s: &str) -> Option<J> {
        let mut p = P {
            b: s.as_bytes(),
            i: 0,
        };
        let v = p.value(0)?;
        p.ws();
        (p.i == p.b.len()).then_some(v)
    }

    struct P<'a> {
        b: &'a [u8],
        i: usize,
    }

    impl P<'_> {
        fn ws(&mut self) {
            while self.i < self.b.len() && matches!(self.b[self.i], b' ' | b'\t' | b'\n' | b'\r') {
                self.i += 1;
            }
        }
        fn lit(&mut self, w: &[u8], v: J) -> Option<J> {
            if self.b[self.i..].starts_with(w) {
                self.i += w.len();
                Some(v)
            } else {
                None
            }
        }
        fn value(&mut self, depth: usize) -> Option<J> {
            if depth > 64 {
                return None;
            }
            self.ws();
            match *self.b.get(self.i)? {
                b'{' => {
                    self.i += 1;
                    let mut m = Vec::new();
                    self.ws();
                    if self.b.get(self.i) == Some(&b'}') {
                        self.i += 1;
                        return Some(J::Obj(m));
                    }
                    loop {
                        self.ws();
                        let k = self.string()?;
                        self.ws();
                        if self.b.get(self.i) != Some(&b':') {
                            return None;
                        }
                        self.i += 1;
                        let v = self.value(depth + 1)?;
                        m.push((k, v));
                        self.ws();
                        match self.b.get(self.i)? {
                            b',' => self.i += 1,
                            b'}' => {
                                self.i += 1;
                                return Some(J::Obj(m));
                            }
                            _ => return None,
                        }
                    }
                }
                b'[' => {
                    self.i += 1;
                    let mut a = Vec::new();
                    self.ws();
                    if self.b.get(self.i) == Some(&b']') {
                        self.i += 1;
                        return Some(J::Arr(a));
                    }
                    loop {
                        a.push(self.value(depth + 1)?);
                        self.ws();
                        match self.b.get(self.i)? {
                            b',' => self.i += 1,
                            b']' => {
                                self.i += 1;
                                return Some(J::Arr(a));
                            }
                            _ => return None,
                        }
                    }
                }
                b'"' => self.string().map(J::Str),
                b't' => self.lit(b"true", J::Bool(true)),
                b'f' => self.lit(b"false", J::Bool(false)),
                b'n' => self.lit(b"null", J::Null),
                b'-' | b'0'..=b'9' => {
                    let start = self.i;
                    while self.i < self.b.len()
                        && matches!(
                            self.b[self.i],
                            b'-' | b'+' | b'.' | b'e' | b'E' | b'0'..=b'9'
                        )
                    {
                        self.i += 1;
                    }
                    (self.b[start..self.i].iter().any(u8::is_ascii_digit)).then_some(J::Num)
                }
                _ => None,
            }
        }
        fn hex4(&mut self) -> Option<u32> {
            let h = std::str::from_utf8(self.b.get(self.i..self.i + 4)?).ok()?;
            self.i += 4;
            u32::from_str_radix(h, 16).ok()
        }
        fn string(&mut self) -> Option<String> {
            if self.b.get(self.i) != Some(&b'"') {
                return None;
            }
            self.i += 1;
            let mut out: Vec<u8> = Vec::new();
            loop {
                let c = *self.b.get(self.i)?;
                self.i += 1;
                match c {
                    b'"' => return String::from_utf8(out).ok(),
                    b'\\' => {
                        let e = *self.b.get(self.i)?;
                        self.i += 1;
                        let ch = match e {
                            b'"' => '"',
                            b'\\' => '\\',
                            b'/' => '/',
                            b'b' => '\u{8}',
                            b'f' => '\u{c}',
                            b'n' => '\n',
                            b'r' => '\r',
                            b't' => '\t',
                            b'u' => {
                                let mut u = self.hex4()?;
                                if (0xd800..0xdc00).contains(&u)
                                    && self.b.get(self.i..self.i + 2) == Some(b"\\u")
                                {
                                    self.i += 2;
                                    let lo = self.hex4()?;
                                    u = 0x10000
                                        + ((u - 0xd800) << 10)
                                        + (lo.wrapping_sub(0xdc00) & 0x3ff);
                                }
                                char::from_u32(u).unwrap_or('\u{fffd}')
                            }
                            _ => return None,
                        };
                        let mut buf = [0u8; 4];
                        out.extend_from_slice(ch.encode_utf8(&mut buf).as_bytes());
                    }
                    c => out.push(c),
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn hosts_and_keys() {
        assert!(valid_host("othala") && valid_host("niru@10.0.0.1") && valid_host("a-b.c_d"));
        assert!(
            !valid_host("")
                && !valid_host("-oProxyCommand=x")
                && !valid_host("a b")
                && !valid_host("a;b")
        );
        assert!(valid_key("idle.screensaver_timeout") && valid_key("theme"));
        assert!(!valid_key(".a") && !valid_key("a.") && !valid_key("a..b") && !valid_key("a;b"));
        assert_eq!(bare("niru@othala"), "othala");
        assert_eq!(bare("othala"), "othala");
    }

    #[test]
    fn versions() {
        assert!(older("0.12.242", "0.12.243"));
        assert!(!older("0.12.243", "0.12.243"));
        assert!(older("0.9", "0.10"));
        assert!(!older("1.0.0", "0.99"));
        assert!(older("0.13", "0.13.1"));
        assert_eq!(awk_milli("1.97"), 1970);
        assert_eq!(awk_milli(" 12abc"), 12000);
        assert_eq!(awk_milli("-0.5"), -500);
        assert_eq!(awk_milli("x"), 0);
        assert_eq!(
            latest_tag("{\"tag_name\": \"v0.12.243\", \"name\": \"x\"}"),
            "0.12.243"
        );
        assert_eq!(latest_tag("  \"tag_name\":\"0.13.1\",\n"), "0.13.1");
        assert_eq!(latest_tag("{\"tag_name\": \"models-sv-1\"}"), "");
        assert_eq!(latest_tag(""), "");
    }

    #[test]
    fn ages_and_health() {
        assert_eq!(age(""), "-");
        assert_eq!(age("-5"), "0m");
        assert_eq!(age("7200"), "2h0m");
        assert_eq!(age("90000"), "1d1h");
        assert_eq!(age("599"), "9m");
        assert_eq!(health("10", "9000000", "0", "0", "ok"), "ok");
        assert_eq!(
            health("95", "5000000", "1", "1", "no-nirulock"),
            "disk 95%, 1 failed unit, 1 stale session, lock: nirulock missing"
        );
        assert_eq!(
            health("50", "100", "2", "", "weird"),
            "disk 50%, 2 failed units, lock: weird"
        );
        assert_eq!(health("", "", "", "", ""), "ok");
    }

    #[test]
    fn toml_lists() {
        let d = std::env::temp_dir().join(format!("nirux-fleet-toml-{}", std::process::id()));
        fs::create_dir_all(&d).unwrap();
        let f = d.join("fleet.toml");
        fs::write(
            &f,
            "# c\n[other]\nhosts = [\"nobody\"]\n[fleet]\nhosts = [\n  \"alpha\",   # desk\n  \"carol\", \"foxtrot\",\n]\nexclude = ['carol']\n",
        )
        .unwrap();
        assert_eq!(
            toml_list(&f, "fleet", "hosts"),
            ["alpha", "carol", "foxtrot"]
        );
        assert_eq!(toml_list(&f, "fleet", "exclude"), ["carol"]);
        assert_eq!(toml_list(&f, "other", "hosts"), ["nobody"]);
        assert!(toml_list(&f, "fleet", "nothing").is_empty());
        assert!(toml_list(&d.join("none.toml"), "fleet", "hosts").is_empty());
        fs::remove_dir_all(&d).unwrap();
    }

    #[test]
    fn values_and_scripts() {
        assert_eq!(sh_quote("it's"), "'it'\\''s'");
        assert_eq!(toml_value("true"), "true");
        assert_eq!(toml_value("-3.5"), "-3.5");
        assert_eq!(toml_value("12"), "12");
        assert_eq!(toml_value("1."), "\"1.\"");
        assert_eq!(toml_value("a\"b\\"), "\"a\\\"b\\\\\"");
        let s = set_script("idle.x", "5");
        assert!(
            s.ends_with("\"$HOME/.local/bin/niructl\" config set 'idle.x' '5' --yes < /dev/null\n")
        );
        assert!(s.contains("tr '\\0' '\\n' < \"/proc/$wm/environ\""));
        let s = set_script("lock.layout", "cava");
        assert!(s.starts_with("fleet_lock_set() {"));
        assert!(s.ends_with("fleet_lock_set 'layout' '\"cava\"' < /dev/null\n"));
        let s = set_script("screensaver.scene", "ascii");
        assert!(
            s.ends_with("\"$HOME/.local/bin/niruscreensaver\" --set 'scene' 'ascii' < /dev/null\n")
        );
    }

    #[test]
    fn json_strings_and_table() {
        assert_eq!(jstr("a\"b\\c\td"), "\"a\\\"b\\\\cd\"");
        assert_eq!(jstr_or_null(""), "null");
        assert_eq!(jbool("1"), "true");
        assert_eq!(jbool("0"), "false");
        assert_eq!(jbool(""), "null");
        let t = columns(&[
            vec!["HOST".into(), "STATE".into(), "X".into()],
            vec!["alpha".into(), "on".into()],
        ]);
        assert_eq!(t, "HOST   STATE  X\nalpha  on     \n");
        assert_eq!(spark(&[0, 50, 100, 200, -3]), "▁▄██▁");
    }

    #[test]
    fn tailscale_json() {
        let d = json::parse(
            r#"{"BackendState": "Running", "Self": {"HostName": "ygg", "DNSName": "ygg.tail0.ts.net."},
               "Peer": {"k1": {"HostName": "b", "DNSName": "", "OS": "linux", "Online": true},
                        "k2": {"HostName": "mac", "DNSName": "mac.x.", "OS": "macOS", "Online": true},
                        "k3": {"HostName": "aå", "DNSName": "a.x.", "OS": "Linux", "Online": false, "n": [1, -2.5e3, null]}}}"#,
        )
        .unwrap();
        assert_eq!(
            d.get("BackendState").and_then(json::J::str),
            Some("Running")
        );
        assert!(json::parse("{\"a\": }").is_none());
        assert!(json::parse("[1, 2] x").is_none());
        let s = json::parse(r#""😀 \"q\"""#).unwrap();
        assert_eq!(s.str(), Some("\u{1F600} \"q\""));
    }

    #[test]
    fn probe_fields() {
        let p = Probe {
            o: Output {
                out: "nirux=present\nversion=0.1|2\tx\nversion=9\nlocked=1\n".into(),
                err: String::new(),
                rc: 0,
            },
        };
        assert_eq!(p.field("version"), "0.12x");
        assert_eq!(p.field("locked"), "1");
        assert_eq!(p.field("rc"), "0");
        assert_eq!(p.field("nothing"), "");
        assert_eq!(num("12"), "12");
        assert_eq!(num("1x"), "");
    }
}
