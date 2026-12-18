//! `nirux sleep`: put other NIRUX machines on this Tailscale network to
//! sleep from the command line (`nirux-core sleep`, called by the shell's
//! `sleep_fleet_command`).
//!
//! The controller lists the online Linux peers that have NIRUX (or the
//! [fleet] hosts of fleet.toml), probes them in parallel over SSH, shows a
//! table and suspends the chosen ones after one question. Every machine
//! decides for itself: `nirux sleep --here` runs there, checks whether it is
//! busy and starts its own suspend, detached so that the SSH session returns
//! first. The controller then watches each one leave Tailscale.
//!
//! Permission comes from the second rule of 49-nirux-power.rules: the NIRUX
//! account may suspend from a session that is not the local active one,
//! without a password and without ignoring inhibitors. Always a plain
//! suspend, never hibernation. There is no wake-up and no automatic sleep.

use crate::fleet::{self, json};
use crate::proc::{capture, which};
use crate::util::{Fail, Res};
use std::collections::HashSet;
use std::fs;
use std::io::{self, IsTerminal, Read, Write};
use std::os::unix::fs::MetadataExt;
use std::os::unix::net::UnixStream;
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::thread;
use std::time::{Duration, Instant};

/// Bumped when the key=value lines of `--here` change incompatibly.
const HERE_PROTOCOL: &str = "1";

/// Runs on each host through `sh -s` (the login shell may be fish): whether
/// NIRUX is there, its version and distribution, then that machine's own
/// busy check. A NIRUX without `nirux sleep` prints no `sleep=` line.
/// `n=$HOME/PROGRAM` comes first (remote_program).
const PROBE: &str = r#"
if [ ! -x "$n" ]; then echo nirux=absent; exit 0; fi
# A control host (nirux control install): no desktop to put to sleep.
if [ -f "$HOME/.local/share/nirux-control/control-host" ] && [ ! -e "$HOME/.local/share/nirux/current" ]; then echo nirux=absent; exit 0; fi
echo nirux=present
echo "version=$(sed -n 's/^VERSION=//p' "$n" 2>/dev/null | head -n 1)"
(. /etc/os-release 2>/dev/null; echo "distro=${ID:-unknown}${VERSION_ID:+ $VERSION_ID}")
"$n" sleep --here --check < /dev/null 2>/dev/null || :
"#;

fn say(s: &str) {
    let mut o = io::stdout().lock();
    let _ = o.write_all(s.as_bytes());
    let _ = o.write_all(b"\n");
    let _ = o.flush();
}
fn esay(s: &str) {
    let mut o = io::stderr().lock();
    let _ = o.write_all(s.as_bytes());
    let _ = o.write_all(b"\n");
}

fn env_secs(name: &str, default: u64) -> u64 {
    std::env::var(name)
        .ok()
        .and_then(|v| v.trim().parse().ok())
        .unwrap_or(default)
}

const USAGE: &str =
    "Usage: nirux sleep [HOST...] [--idle] [--dry-run] [--force] [--yes] [--verbose]
Put other NIRUX machines on this Tailscale network to sleep (suspend).
  nirux sleep            list the online NIRUX machines, pick by number (a = all free), confirm once
  nirux sleep HOST...    these machines, without the list
  --idle                 every machine that is free
  --dry-run, -n          show what would happen; suspend nothing
  --force                also machines that are busy (a program that blocks sleep still wins)
  --yes, -y              do not ask (needed when standard input is not a terminal)
  --verbose, -v          also list machines without NIRUX or without SSH access,
                         and open SSH sessions (a note; they never make a machine busy)
A machine is busy when someone used its keyboard or mouse in the last 10 minutes,
REAPER runs or audio plays, cargo, rustc or nirurel runs, a NIRUX update or a
package manager runs, or a program blocks sleep.
Each machine needs NIRUX with nirux sleep, installed by nirux update with sudo.
There is no wake-up: start a sleeping machine with its power button or keyboard.";

// ── What a machine reports about itself ────────────────────────────────────

/// The facts the busy check reads on the machine itself.
#[derive(Debug, Default, Clone)]
pub struct Facts {
    /// A NIRU session (NIRUWM) runs for this account.
    pub session: bool,
    /// Milliseconds since the last keyboard or mouse input in it.
    pub idle_ms: Option<u64>,
    /// Program names of the running processes (comm, and the script a
    /// shell runs).
    pub procs: Vec<String>,
    /// Applications with an audio output stream that is running.
    pub audio: Vec<String>,
    /// Other remote (SSH) sessions: "USER from HOST". Only a note for
    /// --verbose: you decide, an open SSH session never makes it busy.
    pub ssh: Vec<String>,
    /// Inhibitors: (what, who, why, mode).
    pub inhibitors: Vec<(String, String, String, String)>,
    /// A NIRUX update holds its lock.
    pub update_lock: bool,
    /// The pacman database is locked.
    pub pacman_lock: bool,
}

/// Busy reasons, and the reasons nothing can override (a sleep inhibitor in
/// block mode: logind refuses without ignore-inhibit, which NIRUX does not
/// grant).
pub fn busy_reasons(f: &Facts, idle_limit_ms: u64) -> (Vec<String>, Vec<String>) {
    let mut busy: Vec<String> = Vec::new();
    if let Some(ms) = f.idle_ms {
        if f.session && ms < idle_limit_ms {
            busy.push(format!("in use (input {} ago)", ago(ms / 1000)));
        }
    }
    let has = |n: &str| f.procs.iter().any(|p| p.eq_ignore_ascii_case(n));
    if has("reaper") {
        busy.push("REAPER running".into());
    }
    if !f.audio.is_empty() {
        busy.push(format!("audio playing ({})", f.audio.join(", ")));
    }
    for p in ["cargo", "rustc", "nirurel"] {
        if has(p) {
            busy.push(format!("{p} running"));
        }
    }
    if f.update_lock {
        busy.push("NIRUX update running".into());
    }
    let pkgs = [
        "pacman",
        "apt",
        "apt-get",
        "aptitude",
        "dpkg",
        "unattended-upgr",
        "unattended-upgrade",
        "xbps-install",
        "xbps-remove",
        "xbps-reconfigure",
    ];
    let mut seen = HashSet::new();
    for p in pkgs {
        if has(p) {
            let name = if p.starts_with("unattended") {
                "unattended-upgrades"
            } else {
                p
            };
            if seen.insert(name) {
                busy.push(format!("package manager running ({name})"));
            }
        }
    }
    if f.pacman_lock && !has("pacman") {
        busy.push("pacman database locked".into());
    }
    let mut block = Vec::new();
    for (what, who, why, mode) in &f.inhibitors {
        if mode == "block" && what.split(':').any(|w| w == "sleep") {
            block.push(if why.is_empty() {
                format!("{who} blocks sleep")
            } else {
                format!("{who} blocks sleep: {why}")
            });
        }
    }
    (busy, block)
}

/// "3 min", "2 h" (whole hours), "3 d".
pub fn ago(secs: u64) -> String {
    let m = secs / 60;
    if m < 60 {
        format!("{m} min")
    } else if m < 48 * 60 {
        format!("{} h", m / 60)
    } else {
        format!("{} d", m / 1440)
    }
}

/// Other remote sessions from `loginctl show-session -p Id -p Name -p Remote
/// -p RemoteHost -p State -p Class ID...` (blocks separated by blank lines),
/// without OWN, closing sessions and the user manager.
pub fn other_ssh(text: &str, own: &str) -> Vec<String> {
    let mut out = Vec::new();
    for block in text.split("\n\n") {
        let get = |k: &str| {
            block
                .lines()
                .find_map(|l| l.strip_prefix(k).and_then(|r| r.strip_prefix('=')))
                .unwrap_or("")
                .trim()
                .to_string()
        };
        let id = get("Id");
        if id.is_empty() || id == own || get("Remote") != "yes" {
            continue;
        }
        if !matches!(get("State").as_str(), "active" | "online" | "") {
            continue;
        }
        if get("Class") == "manager" {
            continue;
        }
        let (user, host) = (get("Name"), get("RemoteHost"));
        out.push(match (user.is_empty(), host.is_empty()) {
            (false, false) => format!("{user} from {host}"),
            (false, true) => user,
            (true, false) => format!("from {host}"),
            _ => format!("session {id}"),
        });
    }
    out
}

/// `busctl --json=short call ... ListInhibitors`: (what, who, why, mode).
pub fn inhibitors_busctl(text: &str) -> Vec<(String, String, String, String)> {
    let mut out = Vec::new();
    let Some(d) = json::parse(text.trim()) else {
        return out;
    };
    let Some(json::J::Arr(outer)) = d.get("data") else {
        return out;
    };
    for list in outer {
        let json::J::Arr(items) = list else { continue };
        for it in items {
            let json::J::Arr(f) = it else { continue };
            let s = |i: usize| f.get(i).and_then(json::J::str).unwrap_or("").to_string();
            out.push((s(0), s(1), s(2), s(3)));
        }
    }
    out
}

/// The same from `dbus-send --print-reply`: four strings, then two numbers.
pub fn inhibitors_dbus_send(text: &str) -> Vec<(String, String, String, String)> {
    let mut out = Vec::new();
    let mut cur: Vec<String> = Vec::new();
    for line in text.lines() {
        let l = line.trim();
        if l.starts_with("struct {") {
            cur.clear();
        } else if let Some(v) = l.strip_prefix("string \"") {
            cur.push(v.strip_suffix('"').unwrap_or(v).to_string());
        } else if l == "}" && cur.len() >= 4 {
            out.push((
                cur[0].clone(),
                cur[1].clone(),
                cur[2].clone(),
                cur[3].clone(),
            ));
            cur.clear();
        }
    }
    out
}

/// The answer of a logind Can* call from busctl (`s "yes"`) or dbus-send
/// (`string "yes"`); "" when there is none.
pub fn can_answer(text: &str) -> String {
    for l in text.lines() {
        let l = l.trim();
        for p in ["s \"", "string \""] {
            if let Some(v) = l.strip_prefix(p) {
                return v.trim_end_matches('"').to_string();
            }
        }
    }
    String::new()
}

/// Applications whose audio output stream runs, from `pw-dump`.
pub fn playing(text: &str) -> Vec<String> {
    let mut out: Vec<String> = Vec::new();
    let Some(json::J::Arr(objs)) = json::parse(text.trim()) else {
        return out;
    };
    for o in &objs {
        if o.get("type").and_then(json::J::str) != Some("PipeWire:Interface:Node") {
            continue;
        }
        let Some(info) = o.get("info") else { continue };
        if info.get("state").and_then(json::J::str) != Some("running") {
            continue;
        }
        let Some(props) = info.get("props") else {
            continue;
        };
        let class = props
            .get("media.class")
            .and_then(json::J::str)
            .unwrap_or("");
        if !class.starts_with("Stream/Output/Audio") {
            continue;
        }
        let name = ["application.name", "node.description", "node.name"]
            .iter()
            .find_map(|k| {
                props
                    .get(k)
                    .and_then(json::J::str)
                    .filter(|s| !s.is_empty())
            })
            .unwrap_or("an application")
            .to_string();
        if !out.contains(&name) {
            out.push(name);
        }
    }
    out
}

// ── X11: milliseconds since the last input (MIT-SCREEN-SAVER) ──────────────

fn pad4(n: usize) -> usize {
    (4 - n % 4) % 4
}

/// The MIT-MAGIC-COOKIE-1 for display NUMBER in an Xauthority file.
pub fn xauth_cookie(data: &[u8], hostname: &str, number: &str) -> Option<Vec<u8>> {
    let mut i = 0;
    let field = |i: &mut usize| -> Option<Vec<u8>> {
        let n = u16::from_be_bytes([*data.get(*i)?, *data.get(*i + 1)?]) as usize;
        let v = data.get(*i + 2..*i + 2 + n)?.to_vec();
        *i += 2 + n;
        Some(v)
    };
    let mut fallback = None;
    while i + 2 <= data.len() {
        let family = u16::from_be_bytes([data[i], data[i + 1]]);
        i += 2;
        let addr = field(&mut i)?;
        let num = field(&mut i)?;
        let name = field(&mut i)?;
        let cookie = field(&mut i)?;
        if name != b"MIT-MAGIC-COOKIE-1" || !(num.is_empty() || num == number.as_bytes()) {
            continue;
        }
        if family == 65535 || (family == 256 && addr == hostname.as_bytes()) {
            return Some(cookie);
        }
        if fallback.is_none() && family == 256 {
            fallback = Some(cookie);
        }
    }
    fallback
}

/// The display number of DISPLAY (":0", ":1.0", "unix:0"); None for a
/// display on another machine.
pub fn display_number(display: &str) -> Option<String> {
    let (host, rest) = display.rsplit_once(':')?;
    if !(host.is_empty() || host == "unix" || host.starts_with('/')) {
        return None;
    }
    let n = rest.split('.').next()?;
    (!n.is_empty() && n.bytes().all(|c| c.is_ascii_digit())).then(|| n.to_string())
}

fn x_connect(number: &str) -> Option<UnixStream> {
    let path = format!("/tmp/.X11-unix/X{number}");
    if let Ok(s) = UnixStream::connect(&path) {
        return Some(s);
    }
    use std::os::linux::net::SocketAddrExt;
    let addr = std::os::unix::net::SocketAddr::from_abstract_name(path.as_bytes()).ok()?;
    UnixStream::connect_addr(&addr).ok()
}

/// One reply to the request just sent; events in between are skipped.
fn x_reply(s: &mut UnixStream) -> Option<Vec<u8>> {
    loop {
        let mut head = [0u8; 32];
        s.read_exact(&mut head).ok()?;
        match head[0] {
            0 => return None,
            1 => {
                let extra = u32::from_le_bytes([head[4], head[5], head[6], head[7]]) as usize * 4;
                let mut r = head.to_vec();
                if extra > 0 {
                    if extra > 1 << 20 {
                        return None;
                    }
                    let mut more = vec![0u8; extra];
                    s.read_exact(&mut more).ok()?;
                    r.extend_from_slice(&more);
                }
                return Some(r);
            }
            _ => continue,
        }
    }
}

/// Milliseconds since the last keyboard or mouse input on DISPLAY.
pub fn x_idle_ms(display: &str, xauthority: Option<&Path>) -> Option<u64> {
    let number = display_number(display)?;
    let hostname = fs::read_to_string("/proc/sys/kernel/hostname").unwrap_or_default();
    let cookie = xauthority
        .and_then(|p| fs::read(p).ok())
        .and_then(|d| xauth_cookie(&d, hostname.trim(), &number));
    let mut s = x_connect(&number)?;
    let _ = s.set_read_timeout(Some(Duration::from_secs(2)));
    let _ = s.set_write_timeout(Some(Duration::from_secs(2)));
    let (name, data): (&[u8], Vec<u8>) = match &cookie {
        Some(c) => (b"MIT-MAGIC-COOKIE-1", c.clone()),
        None => (b"", Vec::new()),
    };
    let mut req = vec![b'l', 0, 11, 0, 0, 0];
    req.extend_from_slice(&(name.len() as u16).to_le_bytes());
    req.extend_from_slice(&(data.len() as u16).to_le_bytes());
    req.extend_from_slice(&[0, 0]);
    req.extend_from_slice(name);
    req.extend(std::iter::repeat_n(0u8, pad4(name.len())));
    req.extend_from_slice(&data);
    req.extend(std::iter::repeat_n(0u8, pad4(data.len())));
    s.write_all(&req).ok()?;
    let mut head = [0u8; 8];
    s.read_exact(&mut head).ok()?;
    let extra = u16::from_le_bytes([head[6], head[7]]) as usize * 4;
    let mut setup = vec![0u8; extra];
    s.read_exact(&mut setup).ok()?;
    if head[0] != 1 || setup.len() < 32 {
        return None;
    }
    let vendor = u16::from_le_bytes([setup[16], setup[17]]) as usize;
    let formats = setup[21] as usize;
    let screen = 32 + vendor + pad4(vendor) + 8 * formats;
    let root = setup.get(screen..screen + 4)?.to_vec();
    // QueryExtension "MIT-SCREEN-SAVER".
    let ext = b"MIT-SCREEN-SAVER";
    let mut q = vec![98u8, 0];
    q.extend_from_slice(&(((8 + ext.len() + pad4(ext.len())) / 4) as u16).to_le_bytes());
    q.extend_from_slice(&(ext.len() as u16).to_le_bytes());
    q.extend_from_slice(&[0, 0]);
    q.extend_from_slice(ext);
    q.extend(std::iter::repeat_n(0u8, pad4(ext.len())));
    s.write_all(&q).ok()?;
    let r = x_reply(&mut s)?;
    if r[8] == 0 {
        return None;
    }
    let major = r[9];
    // ScreenSaverQueryInfo (minor 1) on the root window.
    let mut q = vec![major, 1, 2, 0];
    q.extend_from_slice(&root);
    s.write_all(&q).ok()?;
    let r = x_reply(&mut s)?;
    Some(u32::from_le_bytes([r[16], r[17], r[18], r[19]]) as u64)
}

// ── Gathering the facts on this machine ────────────────────────────────────

fn proc_root() -> PathBuf {
    PathBuf::from(
        std::env::var("NIRUX_SLEEP_PROC")
            .ok()
            .filter(|v| !v.is_empty())
            .unwrap_or_else(|| "/proc".into()),
    )
}

/// A system path, under NIRUX_SLEEP_ROOT in tests.
fn sys_path(p: &str) -> PathBuf {
    match std::env::var("NIRUX_SLEEP_ROOT") {
        Ok(r) if !r.is_empty() => PathBuf::from(r).join(p.trim_start_matches('/')),
        _ => PathBuf::from(p),
    }
}

fn uid() -> u32 {
    // SAFETY: getuid cannot fail and has no side effects.
    unsafe { libc::getuid() }
}

fn base(s: &str) -> &str {
    s.rsplit('/').next().unwrap_or(s)
}

/// Program names of all processes, and the environment of this account's
/// NIRUWM (DISPLAY, XAUTHORITY, XDG_RUNTIME_DIR), if it runs.
fn scan_procs() -> (Vec<String>, Option<Vec<(String, String)>>) {
    let root = proc_root();
    let me = uid();
    let mut names = Vec::new();
    let mut wm_env = None;
    let Ok(rd) = fs::read_dir(&root) else {
        return (names, None);
    };
    for e in rd.flatten() {
        let n = e.file_name();
        let n = n.to_string_lossy();
        if n.is_empty() || !n.bytes().all(|c| c.is_ascii_digit()) {
            continue;
        }
        let dir = e.path();
        let comm = fs::read_to_string(dir.join("comm")).unwrap_or_default();
        let comm = comm.trim().to_string();
        if comm.is_empty() {
            continue;
        }
        // A script run by a shell (`bash nirurel ...`) is named by its file.
        if matches!(comm.as_str(), "sh" | "bash" | "dash" | "fish") {
            if let Ok(cmd) = fs::read(dir.join("cmdline")) {
                let args: Vec<&[u8]> = cmd.split(|&b| b == 0).collect();
                if let Some(a) = args.get(1) {
                    let a = String::from_utf8_lossy(a);
                    if !a.starts_with('-') {
                        names.push(base(&a).to_string());
                    }
                }
            }
        }
        if comm == "niruwm" && wm_env.is_none() {
            let owner = fs::metadata(&dir).map(|m| m.uid()).unwrap_or(u32::MAX);
            if owner == me {
                if let Ok(env) = fs::read(dir.join("environ")) {
                    let vars: Vec<(String, String)> = env
                        .split(|&b| b == 0)
                        .filter_map(|kv| {
                            let kv = String::from_utf8_lossy(kv);
                            let (k, v) = kv.split_once('=')?;
                            matches!(k, "DISPLAY" | "XAUTHORITY" | "XDG_RUNTIME_DIR")
                                .then(|| (k.to_string(), v.to_string()))
                        })
                        .collect();
                    wm_env = Some(vars);
                } else {
                    wm_env = Some(Vec::new());
                }
            }
        }
        names.push(comm);
    }
    (names, wm_env)
}

fn run(program: &str, args: &[&str], env: &[(&str, String)], secs: u64) -> Option<String> {
    which(program)?;
    let mut c = Command::new(program);
    c.args(args);
    for (k, v) in env {
        c.env(k, v);
    }
    let o = capture(c, Vec::new(), Some(Duration::from_secs(secs)), false);
    (o.rc == 0).then_some(o.out)
}

const LOGIN1: [&str; 3] = [
    "org.freedesktop.login1",
    "/org/freedesktop/login1",
    "org.freedesktop.login1.Manager",
];

/// A logind Manager method without arguments, through busctl or dbus-send.
fn login1_call(method: &str, json: bool) -> Option<String> {
    let mut args = vec![];
    if json {
        args.push("--json=short");
    }
    args.extend_from_slice(&["call", LOGIN1[0], LOGIN1[1], LOGIN1[2], method]);
    if let Some(o) = run("busctl", &args, &[], 5) {
        return Some(o);
    }
    let member = format!("{}.{method}", LOGIN1[2]);
    let dest = format!("--dest={}", LOGIN1[0]);
    run(
        "dbus-send",
        &["--system", "--print-reply", &dest, LOGIN1[1], &member],
        &[],
        5,
    )
}

fn inhibitors() -> Vec<(String, String, String, String)> {
    match login1_call("ListInhibitors", true) {
        Some(o) if o.trim_start().starts_with('{') => inhibitors_busctl(&o),
        Some(o) => inhibitors_dbus_send(&o),
        None => Vec::new(),
    }
}

fn can(method: &str) -> String {
    login1_call(method, false)
        .map(|o| can_answer(&o))
        .unwrap_or_default()
}

/// This SSH login's own logind session.
fn own_session() -> String {
    run(
        "loginctl",
        &["show-session", "self", "-p", "Id", "--value"],
        &[],
        5,
    )
    .map(|o| o.trim().to_string())
    .filter(|s| !s.is_empty())
    .or_else(|| std::env::var("XDG_SESSION_ID").ok())
    .unwrap_or_default()
}

fn remote_sessions() -> Vec<String> {
    let Some(list) = run("loginctl", &["list-sessions", "--no-legend"], &[], 5) else {
        return Vec::new();
    };
    let ids: Vec<&str> = list
        .lines()
        .filter_map(|l| l.split_whitespace().next())
        .filter(|id| id.bytes().all(|c| c.is_ascii_alphanumeric()))
        .collect();
    if ids.is_empty() {
        return Vec::new();
    }
    let mut args = vec![
        "show-session",
        "-p",
        "Id",
        "-p",
        "Name",
        "-p",
        "Remote",
        "-p",
        "RemoteHost",
        "-p",
        "State",
        "-p",
        "Class",
    ];
    args.extend(ids);
    let text = run("loginctl", &args, &[], 5).unwrap_or_default();
    other_ssh(&text, &own_session())
}

fn gather(state: &Path) -> Facts {
    let (procs, wm) = scan_procs();
    let mut f = Facts {
        session: wm.is_some(),
        procs,
        ..Facts::default()
    };
    let wm = wm.unwrap_or_default();
    let var = |k: &str| wm.iter().find(|(n, _)| n == k).map(|(_, v)| v.clone());
    let runtime = var("XDG_RUNTIME_DIR")
        .or_else(|| std::env::var("XDG_RUNTIME_DIR").ok())
        .filter(|v| !v.is_empty())
        .unwrap_or_else(|| format!("/run/user/{}", uid()));
    // Independent slow parts in parallel: the X server, PipeWire, logind.
    let x = {
        let display = var("DISPLAY");
        let xauth = var("XAUTHORITY").map(PathBuf::from).or_else(|| {
            std::env::var("HOME")
                .ok()
                .map(|h| PathBuf::from(h).join(".Xauthority"))
        });
        let session = f.session;
        thread::spawn(move || {
            if let Ok(v) = std::env::var("NIRUX_SLEEP_X_IDLE") {
                return v.trim().parse().ok();
            }
            if !session {
                return None;
            }
            x_idle_ms(&display?, xauth.as_deref())
        })
    };
    let audio = {
        let runtime = runtime.clone();
        thread::spawn(move || {
            run("pw-dump", &[], &[("XDG_RUNTIME_DIR", runtime)], 5)
                .map(|o| playing(&o))
                .unwrap_or_default()
        })
    };
    let ssh = thread::spawn(remote_sessions);
    f.inhibitors = inhibitors();
    f.idle_ms = x.join().unwrap_or(None);
    f.audio = audio.join().unwrap_or_default();
    f.ssh = ssh.join().unwrap_or_default();
    let lock = state.join(".lock");
    f.update_lock = fs::metadata(&lock)
        .ok()
        .and_then(|m| m.modified().ok())
        .and_then(|t| t.elapsed().ok())
        .is_some_and(|age| age < Duration::from_secs(6 * 3600));
    f.pacman_lock = sys_path("/var/lib/pacman/db.lck").exists();
    f
}

/// How this machine suspends: (verb, program, CanSuspend). Always a plain
/// suspend, also where nirusleep (nirux hibernate) is on: nirux sleep never
/// hibernates.
fn method() -> (&'static str, &'static str, String) {
    let program = if sys_path("/run/systemd/system").is_dir() {
        "systemctl"
    } else {
        "loginctl"
    };
    ("suspend", program, can("CanSuspend"))
}

/// Start the suspend in the background, two seconds from now, so the SSH
/// session that asked has ended first.
fn start(verb: &str, program: &str, state: &Path) -> Result<(), String> {
    let test = std::env::var("NIRUX_SLEEP_TEST_COMMAND")
        .ok()
        .filter(|v| !v.is_empty());
    let cmd: Vec<String> = match &test {
        Some(t) => vec!["sh".into(), "-c".into(), t.clone()],
        None => vec![program.into(), verb.into(), "--no-ask-password".into()],
    };
    let _ = fs::create_dir_all(state);
    let log = state.join("sleep.log");
    let stamp = format!(
        "{} {verb} requested from {}\n",
        crate::util::now_secs(),
        std::env::var("SSH_CONNECTION")
            .ok()
            .and_then(|c| c.split_whitespace().next().map(String::from))
            .unwrap_or_else(|| "this machine".into())
    );
    let _ = fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(&log)
        .and_then(|mut f| f.write_all(stamp.as_bytes()));
    let out = || {
        fs::OpenOptions::new()
            .create(true)
            .append(true)
            .open(&log)
            .map(Stdio::from)
            .unwrap_or_else(|_| Stdio::null())
    };
    // systemd: a transient timer of the user manager, which outlives the
    // SSH session whatever KillUserProcesses says.
    if program == "systemctl" && which("systemd-run").is_some() {
        let runtime = std::env::var("XDG_RUNTIME_DIR")
            .ok()
            .filter(|v| !v.is_empty())
            .unwrap_or_else(|| format!("/run/user/{}", uid()));
        let mut c = Command::new("systemd-run");
        c.args([
            "--user",
            "--quiet",
            "--collect",
            "--on-active=2",
            "--timer-property=AccuracySec=100ms",
        ])
        .args(&cmd)
        .env("XDG_RUNTIME_DIR", &runtime)
        .stdin(Stdio::null())
        .stdout(out())
        .stderr(out());
        if c.status().map(|s| s.success()).unwrap_or(false) {
            return Ok(());
        }
    }
    // elogind (or no user manager): a process of its own session.
    let mut c = Command::new("sh");
    c.args(["-c", "sleep 2; exec \"$@\"", "nirux-sleep"])
        .args(&cmd)
        .stdin(Stdio::null())
        .stdout(out())
        .stderr(out());
    // SAFETY: setsid is async-signal-safe and only affects the child.
    unsafe {
        c.pre_exec(|| {
            libc::setsid();
            Ok(())
        });
    }
    c.spawn().map(|_| ()).map_err(|e| e.to_string())
}

/// `nirux sleep --here [--check] [--force]`: key=value lines for the
/// machine that asked.
fn here(state: &Path, check_only: bool, force: bool) -> Res<u8> {
    let limit = env_secs("NIRUX_SLEEP_IDLE_MINUTES", 10) * 60_000;
    let f = gather(state);
    let (busy, block) = busy_reasons(&f, limit);
    let (verb, program, can) = method();
    let mut lines = vec![
        format!("sleep={HERE_PROTOCOL}"),
        format!("session={}", if f.session { 1 } else { 0 }),
    ];
    if let Some(ms) = f.idle_ms {
        lines.push(format!("idle={}", ms / 1000));
    }
    for b in &busy {
        lines.push(format!("busy={b}"));
    }
    for b in &block {
        lines.push(format!("block={b}"));
    }
    for s in &f.ssh {
        lines.push(format!("ssh={s}"));
    }
    lines.push(format!(
        "can={}",
        if can.is_empty() { "unknown" } else { &can }
    ));
    lines.push(format!("method={verb}"));
    let result = if check_only {
        None
    } else if !block.is_empty() {
        Some("blocked".to_string())
    } else if !busy.is_empty() && !force {
        Some("busy".to_string())
    } else if !can.is_empty() && can != "yes" {
        Some("denied".to_string())
    } else {
        match start(verb, program, state) {
            Ok(()) => Some("started".to_string()),
            Err(e) => {
                lines.push(format!("error={e}"));
                Some("failed".to_string())
            }
        }
    };
    if let Some(r) = result {
        lines.push(format!("result={r}"));
    }
    say(&lines.join("\n"));
    Ok(0)
}

// ── The controller ─────────────────────────────────────────────────────────

#[derive(Debug, Clone, PartialEq)]
pub enum Kind {
    /// Can be put to sleep now.
    Free,
    /// Busy: only with --force.
    Busy,
    /// A sleep inhibitor blocks it: never.
    Blocked,
    /// logind would ask for a password: run nirux update with sudo there.
    Denied,
    /// NIRUX there has no `nirux sleep` yet.
    Old,
    /// No NIRUX on it.
    NoNirux,
    /// SSH refused or timed out.
    NoAccess,
}

/// One machine as its probe described it.
#[derive(Debug, Clone)]
pub struct HostInfo {
    pub host: String,
    pub kind: Kind,
    pub version: String,
    pub distro: String,
    pub session: bool,
    pub idle: Option<u64>,
    pub busy: Vec<String>,
    pub block: Vec<String>,
    pub error: String,
    /// Open SSH sessions there: a note for --verbose, never busy.
    pub ssh: Vec<String>,
}

/// The values of KEY in key=value lines.
fn values<'a>(out: &'a str, key: &str) -> Vec<&'a str> {
    out.lines()
        .filter_map(|l| l.strip_prefix(key).and_then(|r| r.strip_prefix('=')))
        .collect()
}
fn value<'a>(out: &'a str, key: &str) -> &'a str {
    values(out, key).first().copied().unwrap_or("")
}

/// Turn a probe's output into a HostInfo.
pub fn classify(host: &str, out: &str, err: &str, rc: i32) -> HostInfo {
    let mut h = HostInfo {
        host: host.to_string(),
        kind: Kind::NoAccess,
        version: value(out, "version").to_string(),
        distro: value(out, "distro").to_string(),
        session: value(out, "session") == "1",
        idle: value(out, "idle").parse().ok(),
        busy: values(out, "busy").iter().map(|s| s.to_string()).collect(),
        block: values(out, "block").iter().map(|s| s.to_string()).collect(),
        error: String::new(),
        ssh: values(out, "ssh").iter().map(|s| s.to_string()).collect(),
    };
    match value(out, "nirux") {
        "absent" => h.kind = Kind::NoNirux,
        "present" => {
            let can = value(out, "can");
            h.kind = if value(out, "sleep").is_empty() {
                Kind::Old
            } else if !h.block.is_empty() {
                Kind::Blocked
            } else if !matches!(can, "yes" | "unknown" | "") {
                Kind::Denied
            } else if !h.busy.is_empty() {
                Kind::Busy
            } else {
                Kind::Free
            };
        }
        _ => {
            h.error = err
                .lines()
                .rev()
                .find(|l| !l.trim().is_empty())
                .unwrap_or(if rc == 124 { "timed out" } else { "no answer" })
                .trim()
                .to_string();
        }
    }
    h
}

impl HostInfo {
    pub fn state(&self) -> String {
        match self.kind {
            Kind::Free => match (self.session, self.idle) {
                (true, Some(s)) => format!("free (idle {})", ago(s)),
                (true, None) => "free (idle time unknown)".into(),
                (false, _) => "free (no one logged in)".into(),
            },
            Kind::Busy => format!("busy: {}", self.busy.join(", ")),
            Kind::Blocked => {
                let mut all = self.block.clone();
                all.extend(self.busy.iter().cloned());
                format!("busy: {}", all.join(", "))
            }
            Kind::Denied => "not allowed yet: run nirux update with sudo there".into(),
            Kind::Old => "needs a newer NIRUX (nirux update there)".into(),
            Kind::NoNirux => "no NIRUX".into(),
            Kind::NoAccess => format!("no access ({})", self.error),
        }
    }
    fn listed(&self, verbose: bool) -> bool {
        verbose || !matches!(self.kind, Kind::NoNirux | Kind::NoAccess)
    }
}

/// The answer to "which?": indexes into ROWS (1-based numbers, ranges,
/// host names, `a`/`all` for every free one), in order and without
/// duplicates. Empty input chooses nothing.
pub fn parse_selection(input: &str, rows: &[HostInfo]) -> Result<Vec<usize>, String> {
    let mut out: Vec<usize> = Vec::new();
    fn add(i: usize, out: &mut Vec<usize>) {
        if !out.contains(&i) {
            out.push(i);
        }
    }
    for tok in input
        .split(|c: char| c.is_whitespace() || c == ',')
        .filter(|t| !t.is_empty())
    {
        let t = tok.to_ascii_lowercase();
        if t == "a" || t == "all" {
            for (i, r) in rows.iter().enumerate() {
                if r.kind == Kind::Free {
                    add(i, &mut out);
                }
            }
            continue;
        }
        let num = |s: &str| -> Result<usize, String> {
            let n: usize = s.parse().map_err(|_| format!("not a number: {s}"))?;
            if n == 0 || n > rows.len() {
                return Err(format!("no machine number {n}"));
            }
            Ok(n - 1)
        };
        if let Some((a, b)) = t.split_once('-').filter(|(a, b)| {
            !a.is_empty()
                && !b.is_empty()
                && (a.bytes().chain(b.bytes())).all(|c| c.is_ascii_digit())
        }) {
            let (a, b) = (num(a)?, num(b)?);
            if a > b {
                return Err(format!("backwards range: {tok}"));
            }
            for i in a..=b {
                add(i, &mut out);
            }
        } else if t.bytes().all(|c| c.is_ascii_digit()) {
            add(num(&t)?, &mut out);
        } else if let Some(i) = rows.iter().position(|r| r.host.eq_ignore_ascii_case(tok)) {
            add(i, &mut out);
        } else {
            return Err(format!("no such machine in the list: {tok}"));
        }
    }
    Ok(out)
}

/// Which of the chosen rows may be suspended, and a line for each that may
/// not.
pub fn admit(rows: &[HostInfo], chosen: &[usize], force: bool) -> (Vec<usize>, Vec<String>) {
    let mut ok = Vec::new();
    let mut why = Vec::new();
    for &i in chosen {
        let r = &rows[i];
        match r.kind {
            Kind::Free => ok.push(i),
            Kind::Busy if force => ok.push(i),
            Kind::Busy => why.push(format!(
                "{}: skipped, {} (--force puts it to sleep anyway)",
                r.host,
                r.state()
            )),
            Kind::Blocked => why.push(format!(
                "{}: skipped, {} (--force cannot override a program that blocks sleep)",
                r.host,
                r.state()
            )),
            _ => why.push(format!("{}: skipped, {}", r.host, r.state())),
        }
    }
    (ok, why)
}

fn connect_timeout() -> String {
    std::env::var("NIRUX_SLEEP_TIMEOUT")
        .ok()
        .or_else(|| std::env::var("NIRUX_FLEET_TIMEOUT").ok())
        .filter(|v| !v.is_empty() && v.bytes().all(|c| c.is_ascii_digit()))
        .unwrap_or_else(|| "3".into())
}

/// The program run on each machine, relative to its home: the installed
/// nirux, or NIRUX_SLEEP_REMOTE for a test build (no spaces, no "..").
fn remote_program() -> String {
    std::env::var("NIRUX_SLEEP_REMOTE")
        .ok()
        .filter(|p| {
            !p.is_empty()
                && !p.starts_with(['/', '-'])
                && !p.split('/').any(|c| c == ".." || c.is_empty())
                && p.bytes()
                    .all(|c| c.is_ascii_alphanumeric() || b"._/-".contains(&c))
        })
        .unwrap_or_else(|| ".local/bin/nirux".into())
}

fn ssh(host: &str) -> Command {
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

fn probe_all(hosts: &[String]) -> Vec<HostInfo> {
    let t: u64 = connect_timeout().parse().unwrap_or(3);
    let jobs: Vec<_> = hosts
        .iter()
        .map(|h| {
            let h = h.clone();
            thread::spawn(move || {
                let mut c = ssh(&h);
                c.args(["sh", "-s"]);
                let o = capture(
                    c,
                    format!("n=$HOME/{}{PROBE}", remote_program()).into_bytes(),
                    Some(Duration::from_secs(t + 20)),
                    false,
                );
                classify(&h, &o.out, &o.err, o.rc)
            })
        })
        .collect();
    jobs.into_iter()
        .zip(hosts)
        .map(|(j, h)| {
            j.join()
                .unwrap_or_else(|_| classify(h, "", "probe failed", 1))
        })
        .collect()
}

/// For --verbose: the open SSH sessions per machine. Only a note: an open
/// SSH session never makes a machine busy.
pub fn ssh_notes(rows: &[HostInfo]) -> Vec<String> {
    rows.iter()
        .filter(|r| !r.ssh.is_empty())
        .map(|r| {
            format!(
                "Note: {} has {} open: {} (does not count as busy)",
                r.host,
                if r.ssh.len() == 1 {
                    "an SSH session".to_string()
                } else {
                    format!("{} SSH sessions", r.ssh.len())
                },
                r.ssh.join(", ")
            )
        })
        .collect()
}

fn table(rows: &[HostInfo]) -> String {
    let mut t = vec![vec![
        "#".to_string(),
        "host".into(),
        "distro".into(),
        "NIRUX".into(),
        "state".into(),
    ]];
    for (i, r) in rows.iter().enumerate() {
        t.push(vec![
            (i + 1).to_string(),
            r.host.clone(),
            if r.distro.is_empty() {
                "-".into()
            } else {
                r.distro.clone()
            },
            if r.version.is_empty() {
                "-".into()
            } else {
                r.version.clone()
            },
            r.state(),
        ]);
    }
    fleet::columns(&t)
}

/// The machines to probe: the [fleet] hosts of fleet.toml, or the online
/// Linux peers of Tailscale; never this machine, never [fleet] exclude.
fn discover(config: &Path, named: &[String]) -> Res<(Vec<String>, String)> {
    let ts = fleet::tailscale();
    let me = ts.as_ref().map(|t| t.me.clone()).unwrap_or_default();
    let myname = fs::read_to_string("/proc/sys/kernel/hostname")
        .unwrap_or_default()
        .trim()
        .to_string();
    let is_me = |h: &str| {
        let b = fleet::bare(h);
        (!me.is_empty() && b.eq_ignore_ascii_case(&me)) || b.eq_ignore_ascii_case(&myname)
    };
    if !named.is_empty() {
        for h in named {
            if !fleet::valid_host(h) {
                return Err(Fail::new(format!("not a host name: {h}")));
            }
            if is_me(h) {
                return Err(Fail::new(format!(
                    "{h} is this machine; nirux sleep puts other machines to sleep (use the power menu here)"
                )));
            }
        }
        return Ok((named.to_vec(), me));
    }
    let file = config.join("fleet.toml");
    let exclude: HashSet<String> = fleet::toml_list(&file, "fleet", "exclude")
        .iter()
        .filter_map(|e| e.split_whitespace().next().map(String::from))
        .collect();
    let configured = fleet::toml_list(&file, "fleet", "hosts");
    let mut hosts = Vec::new();
    if !configured.is_empty() {
        for h in configured {
            if !fleet::valid_host(&h) || is_me(&h) || exclude.contains(&h) {
                continue;
            }
            let offline = ts
                .as_ref()
                .is_ok_and(|t| t.peers.iter().any(|(n, on)| n == fleet::bare(&h) && !on));
            if !offline {
                hosts.push(h);
            }
        }
    } else {
        let t = ts.map_err(|why| {
            Fail::new(format!(
                "{why}; nirux sleep finds the machines through Tailscale (or [fleet] hosts in {})",
                file.display()
            ))
        })?;
        for (h, online) in t.peers {
            if online && fleet::valid_host(&h) && !is_me(&h) && !exclude.contains(&h) {
                hosts.push(h);
            }
        }
    }
    Ok((hosts, me))
}

/// Ask a question on the terminal; the answer, trimmed.
fn ask(q: &str) -> String {
    let mut o = io::stdout().lock();
    let _ = o.write_all(q.as_bytes());
    let _ = o.flush();
    drop(o);
    fleet::read_line().trim().to_string()
}

/// Is HOST shown online by Tailscale? None when Tailscale cannot say.
fn ts_online(host: &str) -> Option<bool> {
    let t = fleet::tailscale().ok()?;
    let b = fleet::bare(host);
    Some(t.peers.iter().any(|(n, on)| n == b && *on))
}

/// Suspend the chosen machines, then watch them leave Tailscale.
fn suspend(rows: &[HostInfo], chosen: &[usize], force: bool) -> u8 {
    let t: u64 = connect_timeout().parse().unwrap_or(3);
    let jobs: Vec<_> = chosen
        .iter()
        .map(|&i| {
            let h = rows[i].host.clone();
            thread::spawn(move || {
                let mut c = ssh(&h);
                c.args([remote_program().as_str(), "sleep", "--here"]);
                if force {
                    c.arg("--force");
                }
                capture(c, Vec::new(), Some(Duration::from_secs(t + 30)), false)
            })
        })
        .collect();
    let mut started: Vec<(String, Instant)> = Vec::new();
    let mut failed = 0u8;
    for (j, &i) in jobs.into_iter().zip(chosen) {
        let host = &rows[i].host;
        let o = j.join().unwrap_or_default();
        let method = value(&o.out, "method");
        match value(&o.out, "result") {
            "started" => {
                say(&format!(
                    "{host}: going to sleep ({})",
                    if method.is_empty() { "suspend" } else { method }
                ));
                started.push((host.clone(), Instant::now()));
            }
            r @ ("busy" | "blocked") => {
                let mut why: Vec<&str> = values(&o.out, "block");
                why.extend(values(&o.out, "busy"));
                say(&format!(
                    "{host}: not put to sleep, it became busy: {}{}",
                    why.join(", "),
                    if r == "busy" {
                        " (--force puts it to sleep anyway)"
                    } else {
                        ""
                    }
                ));
                failed = 1;
            }
            "denied" => {
                say(&format!(
                    "{host}: not allowed to suspend without a password; run nirux update with sudo there"
                ));
                failed = 1;
            }
            _ => {
                let e = value(&o.out, "error");
                let last = o
                    .err
                    .lines()
                    .rev()
                    .find(|l| !l.trim().is_empty())
                    .unwrap_or("");
                let why = if !e.is_empty() {
                    e
                } else if !last.is_empty() {
                    last
                } else if o.rc == 124 {
                    "timed out"
                } else {
                    "no answer"
                };
                say(&format!("{host}: FAILED: {}", why.trim()));
                failed = 1;
            }
        }
    }
    if started.is_empty() {
        return 1;
    }
    let wait = env_secs("NIRUX_SLEEP_WAIT", 30);
    let poll = env_secs("NIRUX_SLEEP_POLL", 2).max(1);
    say(&format!(
        "Waiting up to {wait} s for {} to leave Tailscale...",
        if started.len() == 1 { "it" } else { "them" }
    ));
    let begin = Instant::now();
    let mut pending: Vec<String> = started.iter().map(|(h, _)| h.clone()).collect();
    let mut no_tailscale = false;
    while !pending.is_empty() && begin.elapsed() < Duration::from_secs(wait) {
        thread::sleep(Duration::from_secs(poll));
        let mut still = Vec::new();
        for h in pending {
            match ts_online(&h) {
                Some(false) => say(&format!(
                    "{h}: asleep (left Tailscale after {} s)",
                    begin.elapsed().as_secs()
                )),
                Some(true) => still.push(h),
                None => {
                    no_tailscale = true;
                    still.push(h)
                }
            }
        }
        pending = still;
        if no_tailscale {
            break;
        }
    }
    // Tailscale's control server can be slow to notice; a machine that no
    // longer answers SSH is asleep too.
    for h in pending {
        let mut c = ssh(&h);
        c.arg("true");
        let o = capture(c, Vec::new(), Some(Duration::from_secs(t + 5)), false);
        if o.rc == 0 {
            say(&format!(
                "{h}: still awake after {wait} s; see ~/.local/share/nirux/sleep.log there"
            ));
            failed = 1;
        } else {
            say(&format!(
                "{h}: asleep (no longer answers; Tailscale still lists it)"
            ));
        }
    }
    failed
}

struct Opts {
    hosts: Vec<String>,
    idle: bool,
    dry: bool,
    force: bool,
    yes: bool,
    verbose: bool,
}

fn controller(config: &Path, o: Opts) -> Res<u8> {
    let (hosts, _me) = discover(config, &o.hosts)?;
    if hosts.is_empty() {
        say("No other machines are online on Tailscale.");
        return Ok(0);
    }
    if o.hosts.is_empty() {
        say("Looking for NIRUX machines...");
    }
    let all = probe_all(&hosts);
    let rows: Vec<HostInfo> = if o.hosts.is_empty() {
        all.iter()
            .filter(|r| r.listed(o.verbose))
            .cloned()
            .collect()
    } else {
        all.clone()
    };
    if rows.is_empty() {
        say("No other NIRUX machines are online.");
        return Ok(0);
    }
    let _ = io::stdout().lock().write_all(table(&rows).as_bytes());
    if o.verbose {
        for n in ssh_notes(&rows) {
            say(&n);
        }
    }
    let chosen: Vec<usize> = if !o.hosts.is_empty() {
        (0..rows.len()).collect()
    } else if o.idle {
        (0..rows.len())
            .filter(|&i| rows[i].kind == Kind::Free)
            .collect()
    } else if o.dry {
        Vec::new()
    } else {
        if !io::stdin().is_terminal() {
            return Err(Fail::new(
                "choose the machines: nirux sleep HOST... or nirux sleep --idle",
            ));
        }
        let free = rows.iter().filter(|r| r.kind == Kind::Free).count();
        loop {
            let a = ask(&format!(
                "Put which to sleep? Numbers or names{}, Enter for none: ",
                if free > 0 { ", a = all free" } else { "" }
            ));
            match parse_selection(&a, &rows) {
                Ok(s) => break s,
                Err(e) => say(&e),
            }
        }
    };
    let (ok, why) = admit(&rows, &chosen, o.force);
    for w in &why {
        say(w);
    }
    if ok.is_empty() {
        if o.dry || chosen.is_empty() {
            if o.idle && chosen.is_empty() {
                say("No machine is free.");
            }
            return Ok(0);
        }
        return Ok(1);
    }
    let names: Vec<&str> = ok.iter().map(|&i| rows[i].host.as_str()).collect();
    if o.dry {
        let how: Vec<String> = ok
            .iter()
            .map(|&i| format!("{} (suspend)", rows[i].host))
            .collect();
        say(&format!(
            "Would put to sleep: {}. Dry run: nothing was suspended.",
            how.join(", ")
        ));
        return Ok(0);
    }
    if !o.yes {
        if !io::stdin().is_terminal() {
            return Err(Fail::new(
                "standard input is not a terminal; add --yes to put the machines to sleep",
            ));
        }
        let a = ask(&format!("Put {} to sleep now? [y/N] ", names.join(", ")));
        if !matches!(a.to_ascii_lowercase().as_str(), "y" | "yes") {
            say("Nothing was put to sleep.");
            return Ok(0);
        }
    }
    let rc = suspend(&rows, &ok, o.force);
    Ok(if rc == 0 && why.is_empty() { 0 } else { 1 })
}

/// `nirux-core sleep [--state DIR] [--config DIR] ARGS...`.
pub fn main(args: &[String], default_state: PathBuf) -> Res<u8> {
    let mut state = default_state;
    let mut config = match std::env::var("XDG_CONFIG_HOME") {
        Ok(x) if !x.is_empty() => PathBuf::from(x).join("nirux"),
        _ => PathBuf::from(std::env::var("HOME").unwrap_or_default()).join(".config/nirux"),
    };
    let mut o = Opts {
        hosts: Vec::new(),
        idle: false,
        dry: false,
        force: false,
        yes: false,
        verbose: false,
    };
    let (mut here_mode, mut check) = (false, false);
    let mut i = 0;
    while i < args.len() {
        let a = args[i].as_str();
        match a {
            "--state" | "--config" => {
                let v = args
                    .get(i + 1)
                    .ok_or_else(|| Fail::new(format!("missing value for {a}")))?;
                if a == "--state" {
                    state = PathBuf::from(v);
                } else {
                    config = PathBuf::from(v);
                }
                i += 1;
            }
            "--here" => here_mode = true,
            "--check" => check = true,
            "--idle" => o.idle = true,
            "--dry-run" | "-n" => o.dry = true,
            "--force" | "-f" => o.force = true,
            "--yes" | "-y" => o.yes = true,
            "--verbose" | "-v" => o.verbose = true,
            "--help" | "-h" | "help" => {
                say(USAGE);
                return Ok(0);
            }
            s if s.starts_with('-') => {
                esay(USAGE);
                return Err(Fail::new(format!("sleep: unknown option {s}")));
            }
            h => o.hosts.push(h.to_string()),
        }
        i += 1;
    }
    if here_mode {
        if !o.hosts.is_empty() {
            return Err(Fail::new("sleep --here takes no host names"));
        }
        return here(&state, check, o.force);
    }
    if check {
        return Err(Fail::new("--check goes with --here"));
    }
    if o.idle && !o.hosts.is_empty() {
        return Err(Fail::new("give host names or --idle, not both"));
    }
    controller(&config, o)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn row(host: &str, kind: Kind) -> HostInfo {
        HostInfo {
            host: host.into(),
            kind,
            version: "0.15.42".into(),
            distro: "arch".into(),
            session: true,
            idle: Some(7200),
            busy: Vec::new(),
            block: Vec::new(),
            error: String::new(),
            ssh: Vec::new(),
        }
    }

    #[test]
    fn busy_logic() {
        let mut f = Facts {
            session: true,
            idle_ms: Some(3 * 60_000),
            ..Facts::default()
        };
        let (b, k) = busy_reasons(&f, 600_000);
        assert_eq!(b, ["in use (input 3 min ago)"]);
        assert!(k.is_empty());
        f.idle_ms = Some(20 * 60_000);
        assert!(busy_reasons(&f, 600_000).0.is_empty());
        // Idle time without a session never counts.
        f.session = false;
        f.idle_ms = Some(0);
        assert!(busy_reasons(&f, 600_000).0.is_empty());
        let f = Facts {
            procs: vec![
                "REAPER".into(),
                "cargo".into(),
                "nirurel".into(),
                "unattended-upgr".into(),
                "pacman".into(),
                "fish".into(),
            ],
            audio: vec!["Helium".into(), "nplay".into()],
            ssh: vec!["niru from 100.1.2.3".into()],
            update_lock: true,
            pacman_lock: true,
            inhibitors: vec![
                (
                    "sleep".into(),
                    "NIRU".into(),
                    "Lock before suspend".into(),
                    "delay".into(),
                ),
                (
                    "shutdown:sleep".into(),
                    "Backup".into(),
                    "Copying".into(),
                    "block".into(),
                ),
                ("idle".into(), "mpv".into(), "".into(), "block".into()),
            ],
            ..Facts::default()
        };
        let (b, k) = busy_reasons(&f, 600_000);
        assert_eq!(
            b,
            [
                "REAPER running",
                "audio playing (Helium, nplay)",
                "cargo running",
                "nirurel running",
                "NIRUX update running",
                "package manager running (pacman)",
                "package manager running (unattended-upgrades)",
            ]
        );
        assert_eq!(k, ["Backup blocks sleep: Copying"]);
        let f = Facts {
            ssh: vec!["a".into(), "b".into()],
            pacman_lock: true,
            ..Facts::default()
        };
        assert_eq!(busy_reasons(&f, 1).0, ["pacman database locked"]);
    }

    #[test]
    fn durations() {
        assert_eq!(ago(59), "0 min");
        assert_eq!(ago(600), "10 min");
        assert_eq!(ago(7200), "2 h");
        assert_eq!(ago(5400), "1 h");
        assert_eq!(ago(11 * 3600 + 120), "11 h");
        assert_eq!(ago(3 * 86400), "3 d");
    }

    #[test]
    fn sessions() {
        let text = "Id=2\nName=niru\nRemote=no\nRemoteHost=\nState=active\nClass=user\n\n\
                    Id=c47\nName=niru\nRemote=yes\nRemoteHost=100.117.102.84\nState=active\nClass=user\n\n\
                    Id=c48\nName=anna\nRemote=yes\nRemoteHost=100.1.1.1\nState=active\nClass=user\n\n\
                    Id=3524\nName=niru\nRemote=yes\nRemoteHost=100.117.102.84\nState=closing\nClass=user\n\n\
                    Id=1\nName=niru\nRemote=yes\nState=active\nClass=manager\n";
        assert_eq!(other_ssh(text, "c47"), ["anna from 100.1.1.1"]);
        assert_eq!(
            other_ssh(text, "x"),
            ["niru from 100.117.102.84", "anna from 100.1.1.1"]
        );
        assert!(other_ssh("", "1").is_empty());
    }

    #[test]
    fn inhibitor_and_can_parsing() {
        let j = r#"{"type":"a(ssssuu)","data":[[["sleep","NIRU","Lock before suspend","delay",1000,2707],["sleep","Backup","Copying","block",0,1]]]}"#;
        let v = inhibitors_busctl(j);
        assert_eq!(v.len(), 2);
        assert_eq!(
            v[1],
            (
                "sleep".into(),
                "Backup".into(),
                "Copying".into(),
                "block".into()
            )
        );
        assert!(inhibitors_busctl("garbage").is_empty());
        let d = "method return time=1 sender=:1.8 -> destination=:1.9 serial=5 reply_serial=2\n   array [\n      struct {\n         string \"sleep\"\n         string \"NIRU\"\n         string \"Lock before suspend\"\n         string \"delay\"\n         uint32 1000\n         uint32 2707\n      }\n      struct {\n         string \"sleep\"\n         string \"Backup\"\n         string \"Copying\"\n         string \"block\"\n         uint32 0\n         uint32 1\n      }\n   ]\n";
        let v = inhibitors_dbus_send(d);
        assert_eq!(v.len(), 2);
        assert_eq!(v[0].1, "NIRU");
        assert_eq!(v[1].3, "block");
        assert_eq!(can_answer("s \"challenge\"\n"), "challenge");
        assert_eq!(can_answer("method return ...\n   string \"yes\"\n"), "yes");
        assert_eq!(can_answer(""), "");
    }

    #[test]
    fn pipewire_streams() {
        let d = r#"[
          {"id": 30, "type": "PipeWire:Interface:Node", "info": {"state": "running",
            "props": {"media.class": "Stream/Output/Audio", "application.name": "Helium"}}},
          {"id": 31, "type": "PipeWire:Interface:Node", "info": {"state": "idle",
            "props": {"media.class": "Stream/Output/Audio", "application.name": "mpv"}}},
          {"id": 32, "type": "PipeWire:Interface:Node", "info": {"state": "running",
            "props": {"media.class": "Stream/Input/Audio", "application.name": "niruauvi"}}},
          {"id": 33, "type": "PipeWire:Interface:Node", "info": {"state": "running",
            "props": {"media.class": "Audio/Sink", "node.name": "alsa_output"}}},
          {"id": 34, "type": "PipeWire:Interface:Node", "info": {"state": "running",
            "props": {"media.class": "Stream/Output/Audio", "node.name": "nplay"}}},
          {"id": 35, "type": "PipeWire:Interface:Node", "info": {"state": "running",
            "props": {"media.class": "Stream/Output/Audio", "application.name": "Helium"}}},
          {"id": 1, "type": "PipeWire:Interface:Core", "info": null}
        ]"#;
        assert_eq!(playing(d), ["Helium", "nplay"]);
        assert!(playing("").is_empty());
    }

    #[test]
    fn xauth_and_display() {
        let entry = |fam: u16, addr: &str, num: &str, name: &str, data: &[u8]| {
            let mut v = fam.to_be_bytes().to_vec();
            for f in [addr.as_bytes(), num.as_bytes(), name.as_bytes(), data] {
                v.extend_from_slice(&(f.len() as u16).to_be_bytes());
                v.extend_from_slice(f);
            }
            v
        };
        let mut file = entry(256, "other", "0", "MIT-MAGIC-COOKIE-1", b"old");
        file.extend(entry(256, "othala", "1", "MIT-MAGIC-COOKIE-1", b"one"));
        file.extend(entry(256, "othala", "0", "XDM-AUTHORIZATION-1", b"xdm"));
        file.extend(entry(256, "othala", "0", "MIT-MAGIC-COOKIE-1", b"zero"));
        assert_eq!(xauth_cookie(&file, "othala", "0"), Some(b"zero".to_vec()));
        assert_eq!(xauth_cookie(&file, "othala", "1"), Some(b"one".to_vec()));
        // Renamed machine: the entry for the display number is still used.
        assert_eq!(xauth_cookie(&file, "renamed", "0"), Some(b"old".to_vec()));
        let wild = entry(65535, "", "", "MIT-MAGIC-COOKIE-1", b"w");
        assert_eq!(xauth_cookie(&wild, "x", "3"), Some(b"w".to_vec()));
        assert_eq!(xauth_cookie(&file[..5], "othala", "0"), None);
        assert_eq!(display_number(":0").as_deref(), Some("0"));
        assert_eq!(display_number(":1.0").as_deref(), Some("1"));
        assert_eq!(display_number("unix:2").as_deref(), Some("2"));
        assert_eq!(display_number("remote:0"), None);
        assert_eq!(display_number("0"), None);
    }

    #[test]
    fn probe_classification() {
        let free = "nirux=present\nversion=0.15.42\ndistro=arch\nsleep=1\nsession=1\nidle=7300\ncan=yes\nmethod=suspend\n";
        let h = classify("othala", free, "", 0);
        assert_eq!(h.kind, Kind::Free);
        assert_eq!(h.state(), "free (idle 2 h)");
        // Open SSH sessions are a note, never busy.
        let h = classify(
            "othala",
            &format!("{free}ssh=niru from 100.1.2.3\nssh=anna from 100.1.1.1\n"),
            "",
            0,
        );
        assert_eq!(h.kind, Kind::Free);
        assert_eq!(
            ssh_notes(std::slice::from_ref(&h)),
            ["Note: othala has 2 SSH sessions open: niru from 100.1.2.3, anna from 100.1.1.1 (does not count as busy)"]
        );
        let h = classify(
            "othala",
            &format!("{free}busy=cargo running\nbusy=REAPER running\n"),
            "",
            0,
        );
        assert_eq!(h.kind, Kind::Busy);
        assert_eq!(h.state(), "busy: cargo running, REAPER running");
        let h = classify("v", &format!("{free}block=Backup blocks sleep\n"), "", 0);
        assert_eq!(h.kind, Kind::Blocked);
        let h = classify("v", &free.replace("can=yes", "can=challenge"), "", 0);
        assert_eq!(h.kind, Kind::Denied);
        let h = classify("v", &free.replace("can=yes", "can=unknown"), "", 0);
        assert_eq!(h.kind, Kind::Free);
        let h = classify("v", "nirux=present\nversion=0.15.41\ndistro=void\n", "", 0);
        assert_eq!(h.kind, Kind::Old);
        let h = classify("phone", "nirux=absent\n", "", 0);
        assert_eq!(h.kind, Kind::NoNirux);
        assert!(!h.listed(false) && h.listed(true));
        let h = classify(
            "p",
            "",
            "x\nniru@p: Permission denied (publickey).\n\n",
            255,
        );
        assert_eq!(h.kind, Kind::NoAccess);
        assert_eq!(
            h.state(),
            "no access (niru@p: Permission denied (publickey).)"
        );
        assert_eq!(classify("p", "", "", 124).state(), "no access (timed out)");
        let h = classify("v", "nirux=present\nsleep=1\nsession=0\ncan=yes\n", "", 0);
        assert_eq!(h.state(), "free (no one logged in)");
    }

    #[test]
    fn selection() {
        let rows = vec![
            row("othala", Kind::Busy),
            row("void3", Kind::Free),
            row("niruxwork", Kind::Free),
            row("old", Kind::Old),
        ];
        assert_eq!(parse_selection("", &rows), Ok(vec![]));
        assert_eq!(parse_selection("a", &rows), Ok(vec![1, 2]));
        assert_eq!(parse_selection("ALL", &rows), Ok(vec![1, 2]));
        assert_eq!(parse_selection("3 1,3", &rows), Ok(vec![2, 0]));
        assert_eq!(parse_selection("1-3", &rows), Ok(vec![0, 1, 2]));
        assert_eq!(parse_selection("void3 1", &rows), Ok(vec![1, 0]));
        assert!(parse_selection("5", &rows).is_err());
        assert!(parse_selection("0", &rows).is_err());
        assert!(parse_selection("3-1", &rows).is_err());
        assert!(parse_selection("nosuch", &rows).is_err());
        let (ok, why) = admit(&rows, &[0, 1, 3], false);
        assert_eq!(ok, [1]);
        assert_eq!(why.len(), 2);
        assert!(why[0].starts_with("othala: skipped, busy"));
        let (ok, _) = admit(&rows, &[0, 1, 3], true);
        assert_eq!(ok, [0, 1]);
        let mut b = row("x", Kind::Blocked);
        b.block = vec!["Backup blocks sleep".into()];
        let (ok, why) = admit(&[b], &[0], true);
        assert!(ok.is_empty() && why[0].contains("cannot override"));
    }

    #[test]
    fn table_layout() {
        let t = table(&[row("othala", Kind::Free)]);
        assert_eq!(
            t,
            "#  host    distro  NIRUX    state\n1  othala  arch    0.15.42  free (idle 2 h)\n"
        );
    }
}
