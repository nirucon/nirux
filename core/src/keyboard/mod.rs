//! `nirux keyboard`: the lighting of QMK/VIA keyboards follows NIRUX.
//!
//! It talks the VIA protocol (version 9 and later, custom value channels)
//! over the keyboard's raw HID interface (usage page 0xFF60, usage 0x61);
//! see device.rs. Only the theme look is ever saved, and only when it
//! changed, so the flash is written once per theme change and not for every
//! screensaver. The status lights of a Keychron (recording, notification
//! flashes, mic, camera) are RAM only, like the modes.
//!
//! The shell `nirux keyboard` execs `nirux-core keyboard ARGS` with
//! NIRUX_KB_SELF (the nirux script, which the watcher starts and restarts
//! into), NIRUX_KB_VERSION and NIRUX_KB_RULE in the environment. The test
//! hooks NIRUX_KB_SYSFS, NIRUX_KB_DEV, NIRUX_KB_PROC, NIRUX_KB_RUN_USER,
//! NIRUX_KB_TIMEOUT, NIRUX_KB_TICK, NIRUX_KB_XPROP and NIRUX_KB_MONITOR
//! replace the system paths, times and helper commands; NIRUX_KB_IDLE_OFF
//! (seconds, in place of an idle_off_minutes that is not 0) and NIRUX_KB_DPMS
//! (xidle.rs) the idle clock's.
//!
//! `nirux-core keyboard greeter` is the login screen's part (greeter.rs):
//! NIRULOGIN starts it to darken the keyboard after a while without input.

mod dbus;
mod device;
mod greeter;
mod looks;
mod sys;
pub(crate) mod value;
mod watch;
mod xidle;

use device::{find_devices, DevErr, Device};
use looks::{
    flash_frames, led_color, light_from, mode_from, mode_reason, resolve, same, studio_from,
    theme_accent, watched_names, Config, LOOKS,
};
use std::fs;
use std::io::{Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt, PermissionsExt};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::OnceLock;
use value::{parse_json, py_strip, read_toml, to_json, Value};

/// The paths and settings, read once from the environment.
pub struct Env {
    pub sys: String,
    pub dev: String,
    pub proc_: String,
    pub config_home: String,
    pub state: String,
    pub runtime: String,
    pub config: String,
    pub niruwm: String,
    pub saved: String,
    pub paused: String,
    pub lock: String,
    pub rule: String,
    pub timeout: f64,
    pub tick: f64,
    /// NIRUX_KB_IDLE_OFF: seconds without input before dark, for tests.
    pub idle_off: Option<f64>,
    pub self_: String,
    pub version: String,
    pub uid: u32,
}

fn var(name: &str) -> Option<String> {
    std::env::var_os(name).map(|v| v.to_string_lossy().into_owned())
}

fn nonempty(name: &str) -> Option<String> {
    var(name).filter(|v| !v.is_empty())
}

fn join(a: &str, b: &str) -> String {
    if b.starts_with('/') {
        b.to_string()
    } else if a.is_empty() || a.ends_with('/') {
        format!("{a}{b}")
    } else {
        format!("{a}/{b}")
    }
}

/// The user's runtime directory: $XDG_RUNTIME_DIR, else /run/user/UID when
/// it is the user's own private directory (a shell over SSH often has no
/// XDG_RUNTIME_DIR, yet the session's watcher keeps its lock there), and
/// only then /tmp.
fn runtime_dir(xdg: Option<String>, run_user: Option<String>, uid: u32) -> String {
    if let Some(e) = xdg.filter(|e| !e.is_empty()) {
        return e;
    }
    let path = join(
        &run_user.unwrap_or_else(|| "/run/user".into()),
        &uid.to_string(),
    );
    match fs::symlink_metadata(&path) {
        Ok(m) if m.is_dir() && m.uid() == uid && m.permissions().mode() & 0o7777 == 0o700 => path,
        _ => "/tmp".into(),
    }
}

fn float_env(name: &str, default: f64) -> f64 {
    var(name)
        .and_then(|v| value::py_float(&v))
        .unwrap_or(default)
}

impl Env {
    fn from_process() -> Env {
        let uid = sys::getuid();
        let home = nonempty("HOME").unwrap_or_else(|| "/".into());
        let config_home = nonempty("XDG_CONFIG_HOME").unwrap_or_else(|| join(&home, ".config"));
        let state_home =
            nonempty("XDG_STATE_HOME").unwrap_or_else(|| join(&join(&home, ".local"), "state"));
        let state = join(&state_home, "nirux");
        let runtime = runtime_dir(var("XDG_RUNTIME_DIR"), var("NIRUX_KB_RUN_USER"), uid);
        Env {
            sys: var("NIRUX_KB_SYSFS").unwrap_or_else(|| "/sys".into()),
            dev: var("NIRUX_KB_DEV").unwrap_or_else(|| "/dev".into()),
            proc_: var("NIRUX_KB_PROC").unwrap_or_else(|| "/proc".into()),
            config: join(&join(&config_home, "nirux"), "keyboard.toml"),
            niruwm: join(&config_home, "niruwm"),
            saved: join(&state, "keyboard-saved.json"),
            paused: join(&state, "keyboard-off"),
            lock: join(&runtime, &format!("nirux-keyboard-{uid}.lock")),
            rule: var("NIRUX_KB_RULE")
                .unwrap_or_else(|| "/etc/udev/rules.d/70-nirux-keyboard.rules".into()),
            timeout: float_env("NIRUX_KB_TIMEOUT", 0.5),
            tick: float_env("NIRUX_KB_TICK", 2.0),
            idle_off: var("NIRUX_KB_IDLE_OFF").and_then(|v| value::py_float(&v)),
            self_: var("NIRUX_KB_SELF").unwrap_or_default(),
            version: var("NIRUX_KB_VERSION").unwrap_or_default(),
            config_home,
            state,
            runtime,
            uid,
        }
    }
}

static ENV: OnceLock<Env> = OnceLock::new();

pub fn env() -> &'static Env {
    ENV.get_or_init(Env::from_process)
}

/// Lighting values: as read from a keyboard, or a look to put on it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Vals {
    pub effect: Option<i64>,
    pub hue: Option<i64>,
    pub saturation: Option<i64>,
    pub speed: Option<i64>,
    pub brightness: Option<i64>,
}

impl Vals {
    /// Take every value LOOK has.
    pub fn overlay(&mut self, look: &Vals) {
        for (dst, src) in [
            (&mut self.effect, look.effect),
            (&mut self.hue, look.hue),
            (&mut self.saturation, look.saturation),
            (&mut self.speed, look.speed),
            (&mut self.brightness, look.brightness),
        ] {
            if src.is_some() {
                *dst = src;
            }
        }
    }

    /// [effect, hue, saturation, speed, brightness], as remembered.
    pub fn key(&self) -> Value {
        let v = |x: Option<i64>| x.map(Value::Int).unwrap_or(Value::Null);
        Value::List(vec![
            v(self.effect),
            v(self.hue),
            v(self.saturation),
            v(self.speed),
            v(self.brightness),
        ])
    }
}

const OFF: Vals = Vals {
    effect: None,
    hue: None,
    saturation: None,
    speed: None,
    brightness: Some(0),
};

// ── Output ───────────────────────────────────────────────────────────────────
static QUIET: AtomicBool = AtomicBool::new(false);

/// A line on standard output (errors such as a closed pipe are ignored).
fn out(text: &str) {
    let mut o = std::io::stdout().lock();
    let _ = writeln!(o, "{text}");
    let _ = o.flush();
}

fn say(text: &str) {
    if !QUIET.load(Ordering::Relaxed) {
        out(text);
    }
}

pub fn log(text: &str) {
    let mut e = std::io::stderr().lock();
    let _ = writeln!(e, "{} nirux keyboard: {text}", sys::local_stamp());
}

fn die(text: &str, code: u8) -> u8 {
    let _ = writeln!(std::io::stderr(), "nirux keyboard: {text}");
    code
}

// ── Saved looks and the watcher's state ──────────────────────────────────────
fn load_saved() -> Vec<(String, Value)> {
    match fs::read(&env().saved)
        .ok()
        .and_then(|b| parse_json(&String::from_utf8_lossy(&b)))
    {
        Some(Value::Map(m)) => m,
        _ => Vec::new(),
    }
}

fn store_saved(data: &[(String, Value)]) -> std::io::Result<()> {
    let e = env();
    fs::create_dir_all(&e.state)?;
    let tmp = format!("{}.{}", e.saved, std::process::id());
    fs::write(&tmp, to_json(&Value::Map(data.to_vec()), None, true))?;
    fs::rename(&tmp, &e.saved)
}

fn saved_get<'a>(saved: &'a [(String, Value)], k: &str) -> Option<&'a Value> {
    saved.iter().rev().find(|(n, _)| n == k).map(|(_, v)| v)
}

fn saved_set(saved: &mut Vec<(String, Value)>, k: &str, v: Value) {
    match saved.iter_mut().find(|(n, _)| n == k) {
        Some(slot) => slot.1 = v,
        None => saved.push((k.to_string(), v)),
    }
}

/// Put the theme look on DEV and save it when the keyboard's flash does not
/// hold it yet. ARRIVAL is what the keyboard showed when it was first seen
/// (fresh from its flash), or None. Returns (sent, saved).
pub fn apply_theme(
    dev: &mut Device,
    cfg: &Config,
    accent: &str,
    arrival: Option<Vals>,
) -> Result<(usize, bool), DevErr> {
    let (theme, _) = resolve(dev, cfg.look("normal"), accent);
    let current = dev.read()?;
    let sent = dev.write(&theme, Some(current))?;
    let mut saved = load_saved();
    let want = theme.key();
    let key = dev.key();
    let mut need = saved_get(&saved, &key) != Some(&want);
    if let Some(arrival) = arrival {
        if same(&arrival, &theme) {
            need = false;
        } else if !need {
            // Our own mode look (a watcher restarted during the screensaver):
            // the flash still holds the theme.
            let own = LOOKS[1..]
                .iter()
                .any(|m| same(&arrival, &resolve(dev, cfg.look(m), accent).0));
            need = !own;
        }
    }
    if need {
        dev.save()?;
        saved_set(&mut saved, &key, want);
        store_saved(&saved)?;
    } else if saved_get(&saved, &key) != Some(&want) {
        saved_set(&mut saved, &key, want);
        store_saved(&saved)?;
    }
    Ok((sent, need))
}

pub fn watcher_state_path() -> String {
    let e = env();
    join(&e.runtime, &format!("nirux-keyboard-{}.json", e.uid))
}

fn read_watcher_state() -> Option<Value> {
    let b = fs::read(watcher_state_path()).ok()?;
    match parse_json(&String::from_utf8_lossy(&b))? {
        v @ Value::Map(_) => Some(v),
        _ => None,
    }
}

// ── Watcher lock ─────────────────────────────────────────────────────────────
/// The PID of the running watcher (-1 when its lock names none), or None.
fn watcher_pid() -> Option<i64> {
    let mut f = fs::OpenOptions::new()
        .read(true)
        .custom_flags(sys::O_NOFOLLOW)
        .open(&env().lock)
        .ok()?;
    let fd = f.as_raw_fd();
    if !sys::flock(fd, sys::LOCK_SH | sys::LOCK_NB) {
        let mut buf = [0u8; 64];
        let n = f.read(&mut buf).unwrap_or(0);
        let text = String::from_utf8_lossy(&buf[..n]).into_owned();
        let first = text.split_whitespace().next().unwrap_or("");
        if !first.is_empty() && first.bytes().all(|c| c.is_ascii_digit()) {
            return Some(first.parse().unwrap_or(i64::MAX));
        }
        return Some(-1);
    }
    sys::flock(fd, sys::LOCK_UN);
    None
}

fn poke_watcher() -> bool {
    match watcher_pid() {
        Some(pid) if pid > 0 => sys::kill(pid.min(i32::MAX as i64) as i32, sys::SIGUSR1),
        _ => false,
    }
}

// ── Mode and status detection ────────────────────────────────────────────────
fn proc_entries() -> Vec<String> {
    match fs::read_dir(&env().proc_) {
        Ok(rd) => rd
            .filter_map(|e| e.ok())
            .map(|e| e.file_name().to_string_lossy().into_owned())
            .filter(|n| !n.is_empty() && n.bytes().all(|c| c.is_ascii_digit()))
            .collect(),
        Err(_) => Vec::new(),
    }
}

fn read_text(path: &str) -> String {
    fs::read(path)
        .map(|b| String::from_utf8_lossy(&b).into_owned())
        .unwrap_or_default()
}

/// The command name of one of our own processes, or None.
fn proc_comm(pid: &str) -> Option<String> {
    proc_comm_in(&env().proc_, env().uid, pid)
}

fn proc_comm_in(proc_: &str, uid: u32, pid: &str) -> Option<String> {
    let path = join(proc_, pid);
    if fs::metadata(&path).ok()?.uid() != uid {
        return None;
    }
    let b = fs::read(join(&path, "comm")).ok()?;
    Some(py_strip(&String::from_utf8_lossy(&b)).to_string())
}

fn running_names(wanted: &[String]) -> Vec<String> {
    let mut found: Vec<String> = Vec::new();
    for pid in proc_entries() {
        if let Some(comm) = proc_comm(&pid) {
            if wanted.contains(&comm) && !found.contains(&comm) {
                found.push(comm);
            }
        }
    }
    found
}

fn xprop_command(spy: bool) -> Result<Option<Vec<String>>, String> {
    if let Some(o) = var("NIRUX_KB_XPROP") {
        if o.is_empty() {
            return Ok(None);
        }
        return value::shlex_split(&o)
            .map(Some)
            .map_err(|e| format!("NIRUX_KB_XPROP: {e}"));
    }
    if nonempty("DISPLAY").is_none() {
        return Ok(None);
    }
    let mut cmd = vec!["xprop".to_string(), "-root".into()];
    if spy {
        cmd.push("-spy".into());
    }
    cmd.push("_NIRUWM_STUDIO".into());
    Ok(Some(cmd))
}

/// Run CMD and return its standard output, or None when it could not run or
/// took longer than TIMEOUT seconds (it is killed then).
fn run_capture(cmd: &[String], timeout: f64, null_stdin: bool) -> Option<String> {
    let mut c = Command::new(&cmd[0]);
    c.args(&cmd[1..])
        .stdout(Stdio::piped())
        .stderr(Stdio::null());
    if null_stdin {
        c.stdin(Stdio::null());
    }
    let mut child = c.spawn().ok()?;
    let stdout = child.stdout.take()?;
    let fd = stdout.as_raw_fd();
    sys::set_nonblocking(fd);
    let deadline = sys::monotonic() + timeout;
    let mut buf = Vec::new();
    let mut chunk = [0u8; 4096];
    loop {
        let left = deadline - sys::monotonic();
        if left <= 0.0 {
            let _ = child.kill();
            let _ = child.wait();
            return None;
        }
        if sys::poll_read(&[fd], left).is_empty() {
            continue;
        }
        match sys::read_fd(fd, &mut chunk) {
            Ok(0) => break,
            Ok(n) => buf.extend_from_slice(&chunk[..n]),
            Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => {}
            Err(_) => break,
        }
    }
    drop(stdout);
    loop {
        match child.try_wait() {
            Ok(Some(_)) => break,
            Ok(None) if sys::monotonic() < deadline => {
                std::thread::sleep(std::time::Duration::from_millis(2))
            }
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return None;
            }
        }
    }
    Some(String::from_utf8_lossy(&buf).into_owned())
}

fn studio_now() -> Result<bool, String> {
    let Some(cmd) = xprop_command(false)? else {
        return Ok(false);
    };
    Ok(run_capture(&cmd, 2.0, false).is_some_and(|o| studio_from(&o)))
}

fn current_mode(cfg: &Config) -> Result<&'static str, String> {
    Ok(mode_from(
        &running_names(&watched_names(cfg)),
        studio_now()?,
        cfg,
    ))
}

/// Where the NIRUX status lamp in REAPER (reaper-suite) writes its state.
pub fn reaper_state_path() -> String {
    let e = env();
    join(&e.runtime, &format!("nirux-reaper-{}.state", e.uid))
}

pub type Reaper = (Option<&'static str>, Option<i64>);

/// ('recording' or 'armed' or None, pid). A state whose REAPER is gone
/// (exited, crashed) counts as nothing, so a stale file never keeps the lamp
/// on.
pub fn reaper_state() -> Reaper {
    let e = env();
    reaper_state_in(&reaper_state_path(), &e.proc_, e.uid)
}

fn reaper_state_in(state_path: &str, proc_: &str, uid: u32) -> Reaper {
    let text = read_text(state_path);
    let words: Vec<&str> = text.split_whitespace().collect();
    if words.len() != 2 || words[1].is_empty() || !words[1].bytes().all(|c| c.is_ascii_digit()) {
        return (None, None);
    }
    let pid_text = words[1].trim_start_matches('0');
    let pid_text = if pid_text.is_empty() { "0" } else { pid_text };
    let pid: i64 = pid_text.parse().unwrap_or(i64::MAX);
    let state = match words[0] {
        "recording" => "recording",
        "armed" => "armed",
        _ => return (None, Some(pid)),
    };
    match proc_comm_in(proc_, uid, pid_text) {
        Some(c) if c.to_lowercase().starts_with("reaper") => {}
        _ => return (None, Some(pid)),
    }
    // A REAPER killed a moment ago can linger as a zombie.
    let stat = read_text(&join(&join(proc_, pid_text), "stat"));
    let after = stat.rsplit_once(')').map(|(_, a)| a).unwrap_or(&stat);
    if matches!(after.split_whitespace().next(), Some("Z") | Some("X")) {
        return (None, Some(pid));
    }
    (Some(state), Some(pid))
}

/// shutil.which(NAME) on $PATH (or /bin:/usr/bin).
pub fn tool(name: &str) -> Option<String> {
    let path = nonempty("PATH").unwrap_or_else(|| "/bin:/usr/bin".into());
    for dir in path.split(':') {
        let dir = if dir.is_empty() { "." } else { dir };
        let p = join(dir, name);
        if let Ok(m) = fs::metadata(&p) {
            if !m.is_dir() && sys::access_x(&p) {
                return Some(p);
            }
        }
    }
    None
}

/// Is the default source muted? None when it cannot be told.
pub fn mic_muted(pactl: Option<&str>) -> Option<bool> {
    let pactl = pactl?;
    let out = run_capture(
        &[
            pactl.to_string(),
            "get-source-mute".into(),
            "@DEFAULT_SOURCE@".into(),
        ],
        2.0,
        true,
    )?;
    let out = py_strip(&out).to_lowercase();
    let rest = out.strip_prefix("mute:")?;
    Some(matches!(py_strip(rest), "yes" | "true" | "1"))
}

/// The camera capture nodes (/dev/videoN), without the V4L metadata nodes:
/// a node with index 1 or more beside an index 0 node of the same device (a
/// UVC camera's second node carries only metadata).
pub fn video_nodes() -> Vec<String> {
    let e = env();
    let names: Vec<String> = match fs::read_dir(&e.dev) {
        Ok(rd) => rd
            .filter_map(|x| x.ok())
            .map(|x| x.file_name().to_string_lossy().into_owned())
            .filter(|n| {
                n.starts_with("video") && n.len() > 5 && n[5..].bytes().all(|c| c.is_ascii_digit())
            })
            .collect(),
        Err(_) => return Vec::new(),
    };
    let info: Vec<(String, String, Option<std::path::PathBuf>)> = names
        .into_iter()
        .map(|name| {
            let base = format!("{}/class/video4linux/{}", e.sys, name);
            let index = py_strip(&read_text(&format!("{base}/index"))).to_string();
            let parent = fs::canonicalize(format!("{base}/device")).ok();
            (name, index, parent)
        })
        .collect();
    let mut out: Vec<(u64, String)> = Vec::new();
    for (name, index, parent) in &info {
        if !index.is_empty() && index != "0" {
            if let Some(p) = parent {
                if info
                    .iter()
                    .any(|(o, i, q)| o != name && q.as_ref() == Some(p) && i == "0")
                {
                    continue;
                }
            }
        }
        out.push((name[5..].parse().unwrap_or(u64::MAX), join(&e.dev, name)));
    }
    out.sort();
    out.into_iter().map(|(_, p)| p).collect()
}

/// [(pid, command)] of our own processes that have a camera open. Other
/// users' processes cannot be seen (and are not yours).
pub fn camera_users(nodes: &[String]) -> Vec<(i64, String)> {
    if nodes.is_empty() {
        return Vec::new();
    }
    let me = std::process::id().to_string();
    let mut found = Vec::new();
    for pid in proc_entries() {
        if pid == me {
            continue;
        }
        let base = join(&env().proc_, &pid);
        match fs::metadata(&base) {
            Ok(m) if m.uid() == env().uid => {}
            _ => continue,
        }
        if holds(&pid, nodes) {
            found.push((
                pid.parse().unwrap_or(i64::MAX),
                proc_comm(&pid).unwrap_or_else(|| "?".into()),
            ));
        }
    }
    found.sort();
    found
}

/// Has process PID one of TARGETS open?
pub fn holds(pid: &str, targets: &[String]) -> bool {
    let fd_dir = join(&join(&env().proc_, pid), "fd");
    let Ok(rd) = fs::read_dir(&fd_dir) else {
        return false;
    };
    rd.filter_map(|e| e.ok()).any(|e| {
        fs::read_link(e.path())
            .map(|l| {
                targets
                    .iter()
                    .any(|t| l.as_os_str() == std::ffi::OsStr::new(t))
            })
            .unwrap_or(false)
    })
}

/// Is NIRUNOTIFY's do not disturb on, without critical notifications
/// breaking through it (critical_ignore_dnd)? Asked on its control socket.
pub fn notify_dnd() -> bool {
    let e = env();
    notify_dnd_at(
        &join(&e.runtime, &format!("nirunotify-{}.sock", e.uid)),
        &join(&e.config_home, "nirunotify/config.toml"),
    )
}

fn notify_dnd_at(path: &str, config: &str) -> bool {
    if fs::metadata(path).is_err() {
        return false;
    }
    let mut reply = Vec::new();
    let ok = (|| -> std::io::Result<()> {
        let mut s = std::os::unix::net::UnixStream::connect(path)?;
        let t = Some(std::time::Duration::from_millis(300));
        s.set_read_timeout(t)?;
        s.set_write_timeout(t)?;
        s.write_all(b"dnd status\n")?;
        let mut chunk = [0u8; 256];
        while reply.len() < 256 {
            let n = s.read(&mut chunk)?;
            if n == 0 {
                break;
            }
            reply.extend_from_slice(&chunk[..n]);
        }
        Ok(())
    })();
    if ok.is_err() || !reply.windows(6).any(|w| w == b"dnd on") {
        return false;
    }
    let cfg = read_toml(config).unwrap_or_default();
    !matches!(
        value::key(value::section(&cfg, ""), "critical_ignore_dnd"),
        Some(Value::Bool(true))
    )
}

/// The status lights that are on, with why: recording or armed, mic, camera.
pub fn status_reasons(
    reaper: Reaper,
    muted: Option<bool>,
    cameras: &[(i64, String)],
) -> Vec<(String, String)> {
    let mut st = Vec::new();
    match reaper {
        (Some("recording"), Some(pid)) => st.push((
            "recording".into(),
            format!("REAPER (pid {pid}) is recording"),
        )),
        (Some("armed"), Some(pid)) => st.push((
            "armed".into(),
            format!("REAPER (pid {pid}) has a track armed"),
        )),
        _ => {}
    }
    if muted == Some(true) {
        st.push(("mic".into(), "the default microphone is muted".into()));
    }
    if !cameras.is_empty() {
        let who: Vec<String> = cameras
            .iter()
            .map(|(p, c)| format!("{c} (pid {p})"))
            .collect();
        st.push((
            "camera".into(),
            format!("a camera is in use by {}", who.join(", ")),
        ));
    }
    st
}

/// The status lights as they are now, asked directly (for `status`).
fn status_now(cfg: &Config) -> Vec<(String, String)> {
    let reaper = if cfg.switch("recording_lamp") {
        reaper_state()
    } else {
        (None, None)
    };
    let muted = if cfg.switch("mic_lamp") {
        mic_muted(tool("pactl").as_deref())
    } else {
        None
    };
    let cameras = if cfg.switch("camera_lamp") {
        camera_users(&video_nodes())
    } else {
        Vec::new()
    };
    status_reasons(reaper, muted, &cameras)
}

// ── Commands ─────────────────────────────────────────────────────────────────
fn rule_installed() -> bool {
    fs::metadata(&env().rule).is_ok_and(|m| m.is_file())
}

fn open_hint(dev: &Device, err: &DevErr) -> String {
    match err {
        e if e.permission() => {
            if rule_installed() {
                format!(
                    "no access to {} yet; unplug and replug the keyboard, or log out and in",
                    dev.node
                )
            } else {
                format!(
                    "no access to {}; run nirux update once to install the keyboard rule",
                    dev.node
                )
            }
        }
        DevErr::Os(_, text) => format!("cannot use {}: {}", dev.node, text),
        DevErr::Silent => format!("cannot use {}", dev.node),
    }
}

fn s(v: &str) -> Value {
    Value::Str(v.to_string())
}

fn opt_int(v: Option<i64>) -> Value {
    v.map(Value::Int).unwrap_or(Value::Null)
}

/// Every VIA keyboard: (device, its status entry).
fn survey() -> Vec<(Device, Vec<(String, Value)>)> {
    let mut out = Vec::new();
    for mut dev in find_devices() {
        let mut e: Vec<(String, Value)> = vec![
            ("device".into(), s(&dev.node)),
            ("hidraw".into(), s(&dev.name)),
            ("vendor".into(), s(&format!("{:04x}", dev.vid))),
            ("product".into(), s(&format!("{:04x}", dev.pid))),
            ("name".into(), s(&dev.product)),
            ("serial".into(), s(&dev.uniq)),
            ("access".into(), Value::Bool(sys::access_rw(&dev.node))),
            ("protocol".into(), Value::Null),
            ("lighting".into(), Value::Null),
            ("channel".into(), Value::Null),
            ("values".into(), Value::Null),
            ("note".into(), Value::Null),
        ];
        let set = |e: &mut Vec<(String, Value)>, k: &str, v: Value| match e
            .iter_mut()
            .find(|(n, _)| n == k)
        {
            Some(slot) => slot.1 = v,
            None => e.push((k.into(), v)),
        };
        let r = (|| -> Result<(), DevErr> {
            dev.probe()?;
            set(&mut e, "protocol", opt_int(dev.protocol.map(i64::from)));
            set(
                &mut e,
                "lighting",
                dev.kind.map(|k| s(k.name())).unwrap_or(Value::Null),
            );
            set(&mut e, "channel", opt_int(dev.channel.map(i64::from)));
            if dev.kind.is_none() {
                set(
                    &mut e,
                    "note",
                    s("no lighting that VIA can set (no rgb_matrix, rgblight or backlight)"),
                );
            } else {
                let v = dev.read()?;
                let mut m: Vec<(String, Value)> = vec![
                    ("brightness".into(), opt_int(v.brightness)),
                    ("effect".into(), opt_int(v.effect)),
                ];
                if v.speed.is_some() {
                    m.push(("speed".into(), opt_int(v.speed)));
                    m.push(("hue".into(), opt_int(v.hue)));
                    m.push(("saturation".into(), opt_int(v.saturation)));
                }
                m.push((
                    "effect_name".into(),
                    s(&dev.effect_name(v.effect.unwrap_or(0))),
                ));
                set(&mut e, "values", Value::Map(m));
                let kind = if dev.effects_are_keychron() {
                    "keychron"
                } else {
                    dev.kind.map(|k| k.name()).unwrap_or("")
                };
                set(&mut e, "effects", s(kind));
            }
            Ok(())
        })();
        match r {
            Ok(()) => {}
            Err(DevErr::Silent) => set(
                &mut e,
                "note",
                s("no answer (a wireless receiver answers only while its keyboard is connected through it)"),
            ),
            Err(err) => {
                let hint = open_hint(&dev, &err);
                set(&mut e, "note", s(&hint));
            }
        }
        dev.close();
        out.push((dev, e));
    }
    out
}

fn entry<'a>(e: &'a [(String, Value)], k: &str) -> &'a Value {
    e.iter()
        .find(|(n, _)| n == k)
        .map(|(_, v)| v)
        .unwrap_or(&Value::Null)
}

fn cmd_status(args: &[String]) -> Result<u8, String> {
    let e = env();
    let cfg = Config::load();
    let (name, accent) = theme_accent();
    let (h, sat) = led_color(&accent);
    let mode = current_mode(&cfg)?;
    let paused = fs::metadata(&e.paused).is_ok();
    let pid = watcher_pid();
    let devices = survey();
    let keychron = devices
        .iter()
        .any(|(d, en)| d.keychron() && entry(en, "lighting").truthy());
    let mut light = Value::Null;
    let mut reason = Value::Null;
    let seen = if pid.is_some() {
        read_watcher_state().filter(|seen| seen.get("pid") == Some(&Value::Int(pid.unwrap_or(0))))
    } else {
        None
    };
    // Dark after a while without input (or with the display off), as the
    // watcher saw it: the minutes count on.
    let idle = seen.as_ref().and_then(|seen| {
        let dark = match seen.get("idle").map(Value::py_str).as_deref() {
            Some("input") => xidle::Dark::Input,
            Some("display") => xidle::Dark::Display,
            _ => return None,
        };
        let since = seen.get("idle_since").and_then(Value::as_int);
        Some(watch::idle_reason(dark, since, watch::wall()))
    });
    if keychron && cfg.enabled {
        match seen {
            Some(seen) if seen.get("keychron").is_some_and(Value::truthy) => {
                light = seen.get("light").cloned().unwrap_or(Value::Null);
                reason = seen.get("reason").cloned().unwrap_or(Value::Null);
                if let (Some(why), true) = (&idle, light == s("idle")) {
                    reason = s(why);
                }
            }
            _ if paused => {
                light = s("off");
                reason = s(mode_reason("off").unwrap());
            }
            _ => {
                let status = status_now(&cfg);
                let l = light_from(mode, &status, &cfg, false);
                let r = status
                    .iter()
                    .find(|(k, v)| *k == l && !v.is_empty())
                    .map(|(_, v)| v.clone())
                    .or_else(|| mode_reason(&l).map(String::from))
                    .unwrap_or_else(|| l.clone());
                light = s(&l);
                reason = s(&r);
            }
        }
    } else if let (Some(why), true, false) = (&idle, cfg.enabled, paused) {
        light = s("idle");
        reason = s(why);
    }
    if args.iter().any(|a| a == "--json") {
        let switches: Vec<(String, Value)> = looks::SWITCHES
            .iter()
            .zip(&cfg.switch)
            .map(|(k, v)| (k.to_string(), Value::Bool(*v)))
            .collect();
        let doc = Value::Map(vec![
            ("enabled".into(), Value::Bool(cfg.enabled)),
            ("follow_modes".into(), Value::Bool(cfg.follow_modes)),
            ("idle_off_minutes".into(), Value::Int(cfg.idle_off_minutes)),
            ("off".into(), Value::Bool(paused)),
            ("mode".into(), s(mode)),
            ("light".into(), light),
            ("reason".into(), reason),
            (
                "status_lights".into(),
                Value::Map(vec![
                    ("keychron".into(), Value::Bool(keychron)),
                    ("switches".into(), Value::Map(switches)),
                    ("flash_gap".into(), Value::Int(cfg.flash_gap)),
                ]),
            ),
            ("theme".into(), s(&name)),
            ("accent".into(), s(&accent)),
            ("hue".into(), Value::Int(h)),
            ("saturation".into(), Value::Int(sat)),
            (
                "watcher".into(),
                Value::Map(vec![
                    ("running".into(), Value::Bool(pid.is_some_and(|p| p != 0))),
                    (
                        "pid".into(),
                        pid.filter(|p| *p > 0)
                            .map(Value::Int)
                            .unwrap_or(Value::Null),
                    ),
                ]),
            ),
            (
                "rule".into(),
                Value::Map(vec![
                    ("installed".into(), Value::Bool(rule_installed())),
                    ("path".into(), s(&e.rule)),
                ]),
            ),
            (
                "config".into(),
                Value::Map(vec![
                    ("path".into(), s(&e.config)),
                    (
                        "problems".into(),
                        Value::List(cfg.problems.iter().map(|p| s(p)).collect()),
                    ),
                ]),
            ),
            (
                "devices".into(),
                Value::List(devices.into_iter().map(|(_, en)| Value::Map(en)).collect()),
            ),
        ]);
        out(&to_json(&doc, Some(2), false));
        return Ok(0);
    }
    let state = if paused {
        "off (nirux keyboard theme turns it back on)".to_string()
    } else if cfg.enabled {
        "on, following NIRUX".to_string()
    } else {
        format!("disabled in {}", e.config)
    };
    let mut lines = vec![format!("Keyboard lighting: {state}")];
    if cfg.enabled {
        lines.push(match cfg.idle_off_minutes {
            0 => "Idle off: never (idle_off_minutes = 0)".to_string(),
            m => format!("Idle off: dark after {m} min without input or with the display off"),
        });
    }
    lines.push(format!(
        "Mode: {mode}{}",
        if cfg.follow_modes {
            ""
        } else {
            " (follow_modes = false)"
        }
    ));
    if light.truthy() {
        lines.push(format!("Light: {} ({})", light.py_str(), reason.py_str()));
    } else if cfg.enabled && !keychron {
        lines.push("Status lights: only with a Keychron keyboard (none connected)".into());
    }
    lines.push(format!(
        "Theme: {name}, accent #{accent}, keyboard hue {h} saturation {sat}"
    ));
    lines.push(format!(
        "Watcher: {}",
        match pid {
            Some(p) if p > 0 => format!("running (pid {p})"),
            Some(p) if p != 0 => "running".into(),
            _ => "not running".into(),
        }
    ));
    lines.push(format!(
        "Rule: {}",
        if rule_installed() {
            "installed"
        } else {
            "missing (run nirux update)"
        }
    ));
    for p in &cfg.problems {
        lines.push(format!("Config: {p}"));
    }
    if devices.is_empty() {
        lines.push("No VIA keyboard found.".into());
    }
    for (dev, en) in &devices {
        lines.push(String::new());
        lines.push(dev.label());
        if let Value::Int(p) = entry(en, "protocol") {
            let l = entry(en, "lighting");
            lines.push(format!(
                "  VIA protocol {p}, lighting {}",
                if l.truthy() {
                    l.py_str()
                } else {
                    "none".into()
                }
            ));
        }
        let v = entry(en, "values");
        if v.truthy() {
            let n = |k: &str| v.get(k).map(Value::py_str).unwrap_or_default();
            let mut line = format!(
                "  brightness {}, effect {} {}",
                n("brightness"),
                n("effect"),
                n("effect_name")
            );
            if v.get("speed").is_some() {
                line += &format!(
                    ", speed {}, hue {}, saturation {}",
                    n("speed"),
                    n("hue"),
                    n("saturation")
                );
            }
            lines.push(line);
        }
        let note = entry(en, "note");
        if note.truthy() {
            lines.push(format!("  {}", note.py_str()));
        }
    }
    out(&lines.join("\n"));
    Ok(0)
}

/// Run ACTION on every VIA keyboard with lighting; returns how many.
fn each_device(mut action: impl FnMut(&mut Device) -> Result<(), DevErr>) -> usize {
    let mut done = 0;
    for mut dev in find_devices() {
        let r = (|| -> Result<bool, DevErr> {
            dev.probe()?;
            if dev.kind.is_none() {
                say(&format!("{}: no lighting that VIA can set", dev.label()));
                return Ok(false);
            }
            action(&mut dev)?;
            Ok(true)
        })();
        match r {
            Ok(true) => done += 1,
            Ok(false) | Err(DevErr::Silent) => {}
            Err(err) => say(&format!("{}: {}", dev.label(), open_hint(&dev, &err))),
        }
        dev.close();
    }
    done
}

fn cmd_theme() -> Result<u8, String> {
    let cfg = Config::load();
    if !cfg.enabled {
        say(&format!(
            "Keyboard lighting is disabled in {}.",
            env().config
        ));
        return Ok(0);
    }
    let _ = fs::remove_file(&env().paused);
    let (_, accent) = theme_accent();
    let n = each_device(|dev| {
        let arrival = dev.read()?;
        let (_, saved) = apply_theme(dev, &cfg, &accent, Some(arrival))?;
        say(&format!(
            "{}: theme look{}",
            dev.label(),
            if saved { ", saved" } else { "" }
        ));
        Ok(())
    });
    if !poke_watcher() {
        start_watcher()?;
    }
    if n == 0 {
        say("No VIA keyboard answered.");
    }
    Ok(0)
}

fn cmd_off() -> Result<u8, String> {
    let e = env();
    fs::create_dir_all(&e.state).map_err(|x| x.to_string())?;
    fs::write(&e.paused, "off\n").map_err(|x| x.to_string())?;
    each_device(|dev| {
        dev.write(&OFF, None)?;
        say(&format!("{}: off", dev.label()));
        Ok(())
    });
    poke_watcher();
    Ok(0)
}

const SET_USAGE: &str = "usage: nirux keyboard set [--color RRGGBB|theme] [--effect NAME|N] [--brightness 0-255] [--speed 0-255] [--save]";

fn cmd_set(args: &[String]) -> Result<u8, String> {
    let mut spec = looks::Spec::default();
    let mut any = false;
    let mut save = false;
    let mut i = 0;
    while i < args.len() {
        let a = args[i].as_str();
        if a == "--save" {
            save = true;
        } else if ["--color", "--colour", "--effect", "--brightness", "--speed"].contains(&a)
            && i + 1 < args.len()
        {
            let v = args[i + 1].as_str();
            i += 1;
            any = true;
            match a {
                "--brightness" | "--speed" => {
                    let n: Option<i64> = if !v.is_empty() && v.bytes().all(|c| c.is_ascii_digit()) {
                        Some(v.parse().unwrap_or(i64::MAX))
                    } else {
                        None
                    };
                    match n {
                        Some(n) if n <= 255 => {
                            if a == "--brightness" {
                                spec.brightness = Some(n);
                            } else {
                                spec.speed = Some(n);
                            }
                        }
                        _ => return Ok(die(&format!("{a} takes 0 to 255"), 2)),
                    }
                }
                "--effect" => spec.effect = Some(s(v)),
                _ => {
                    if v != "theme" && v != "accent" && looks::parse_hex(v).is_none() {
                        return Ok(die("--color takes a hex colour (RRGGBB) or theme", 2));
                    }
                    spec.color = Some(if v == "accent" {
                        "theme".into()
                    } else {
                        v.to_string()
                    });
                }
            }
        } else {
            return Ok(die(SET_USAGE, 2));
        }
        i += 1;
    }
    if !any {
        return Ok(die(
            "nirux keyboard set needs at least one of --color, --effect, --brightness, --speed",
            2,
        ));
    }
    if spec.color.is_none() {
        spec.color = Some("keep".into());
    }
    let (_, accent) = theme_accent();
    let n = each_device(|dev| {
        let (look, notes) = resolve(dev, &spec, &accent);
        for note in notes {
            say(&format!("{}: {note}", dev.label()));
        }
        dev.write(&look, None)?;
        if save {
            dev.save()?;
        }
        say(&format!(
            "{}: set{}",
            dev.label(),
            if save { " and saved" } else { "" }
        ));
        Ok(())
    });
    if n == 0 {
        say("No VIA keyboard answered.");
        return Ok(1);
    }
    Ok(0)
}

fn cmd_mode(args: &[String]) -> Result<u8, String> {
    if args.len() != 1 || !LOOKS.contains(&args[0].as_str()) {
        return Ok(die(
            &format!("usage: nirux keyboard mode {}", LOOKS.join("|")),
            2,
        ));
    }
    let cfg = Config::load();
    let (_, accent) = theme_accent();
    let name = args[0].as_str();
    let status_or_flash = looks::STATUS.contains(&name) || looks::FLASHES.contains(&name);
    each_device(|dev| {
        if status_or_flash && !dev.keychron() {
            say(&format!(
                "{}: the {name} light is for Keychron keyboards only",
                dev.label()
            ));
            return Ok(());
        }
        if looks::FLASHES.contains(&name) {
            let before = dev.read()?;
            for (spec, seconds) in flash_frames(name, &cfg) {
                let look = resolve(dev, &spec, &accent).0;
                let last = dev.last;
                dev.write(&look, last)?;
                std::thread::sleep(std::time::Duration::from_secs_f64(seconds));
            }
            dev.write(&before, None)?;
            say(&format!("{}: {name} flash (shown once)", dev.label()));
            return Ok(());
        }
        let (look, notes) = resolve(dev, cfg.look(name), &accent);
        for note in notes {
            say(&format!("{}: {note}", dev.label()));
        }
        dev.write(&look, None)?;
        say(&format!("{}: {name} look (not saved)", dev.label()));
        Ok(())
    });
    Ok(0)
}

fn cmd_effects(args: &[String]) -> Result<u8, String> {
    let mut rows = Vec::new();
    for mut dev in find_devices() {
        if dev.probe().is_ok() {
            let effects: Vec<Value> = dev
                .effects()
                .iter()
                .enumerate()
                .map(|(i, n)| {
                    Value::Map(vec![
                        ("number".into(), Value::Int(i as i64)),
                        ("name".into(), s(n)),
                    ])
                })
                .collect();
            rows.push(Value::Map(vec![
                ("device".into(), s(&dev.node)),
                ("name".into(), s(&dev.product)),
                (
                    "lighting".into(),
                    dev.kind.map(|k| s(k.name())).unwrap_or(Value::Null),
                ),
                ("effects".into(), Value::List(effects)),
            ]));
        }
        dev.close();
    }
    if args.iter().any(|a| a == "--json") {
        out(&to_json(&Value::List(rows), Some(2), false));
        return Ok(0);
    }
    let mut lines = Vec::new();
    if rows.is_empty() {
        lines.push("No VIA keyboard answered.".to_string());
    }
    for row in &rows {
        let l = row.get("lighting").unwrap();
        lines.push(format!(
            "{} ({}, {}):",
            row.get("name").unwrap().py_str(),
            row.get("device").unwrap().py_str(),
            if l.truthy() {
                l.py_str()
            } else {
                "no lighting".into()
            }
        ));
        if let Some(Value::List(effects)) = row.get("effects") {
            for e in effects {
                lines.push(format!(
                    "  {:>3}  {}",
                    e.get("number").unwrap().py_str(),
                    e.get("name").unwrap().py_str()
                ));
            }
        }
    }
    out(&lines.join("\n"));
    Ok(0)
}

/// Start the session watcher in the background when this is a desktop
/// session (an X display) and none runs; true when one runs now.
fn start_watcher() -> Result<bool, String> {
    if watcher_pid().is_some_and(|p| p != 0) {
        return Ok(true);
    }
    let e = env();
    if nonempty("DISPLAY").is_none() || e.self_.is_empty() || xprop_command(true)?.is_none() {
        return Ok(false);
    }
    fs::create_dir_all(&e.state).map_err(|x| x.to_string())?;
    let logpath = join(&e.state, "keyboard.log");
    if fs::metadata(&logpath).is_ok_and(|m| m.len() > 256 * 1024) {
        let _ = fs::rename(&logpath, format!("{logpath}.old"));
    }
    let logfh = fs::OpenOptions::new()
        .append(true)
        .create(true)
        .open(&logpath)
        .map_err(|x| x.to_string())?;
    let logfh2 = logfh.try_clone().map_err(|x| x.to_string())?;
    let mut c = Command::new(&e.self_);
    c.args(["keyboard", "watch"])
        .stdin(Stdio::null())
        .stdout(logfh)
        .stderr(logfh2);
    // SAFETY: setsid is async-signal-safe.
    unsafe {
        use std::os::unix::process::CommandExt;
        c.pre_exec(|| {
            sys::setsid();
            Ok(())
        });
    }
    c.spawn().map_err(|x| x.to_string())?;
    Ok(true)
}

/// From the theme hook (login, theme change, NIRUX update): tell the
/// watcher, or start it, or apply the theme look once without a session.
fn cmd_hook() -> Result<u8, String> {
    let cfg = Config::load();
    if poke_watcher() || !cfg.enabled {
        return Ok(0);
    }
    if start_watcher()? {
        return Ok(0);
    }
    if fs::metadata(&env().paused).is_err() {
        QUIET.store(true, Ordering::Relaxed);
        return cmd_theme();
    }
    Ok(0)
}

fn cmd_watch() -> Result<u8, String> {
    let e = env();
    if e.uid == 0 {
        return Ok(die(
            "the keyboard watcher runs as the desktop user, not as root",
            1,
        ));
    }
    if let Some(dir) = std::path::Path::new(&e.lock).parent() {
        fs::create_dir_all(dir).map_err(|x| x.to_string())?;
    }
    let mut f = fs::OpenOptions::new()
        .read(true)
        .write(true)
        .create(true)
        .mode(0o600)
        .custom_flags(sys::O_NOFOLLOW)
        .open(&e.lock)
        .map_err(|x| format!("{}: {x}", e.lock))?;
    if !sys::flock(f.as_raw_fd(), sys::LOCK_EX | sys::LOCK_NB) {
        // Another watcher runs.
        return Ok(0);
    }
    let _ = f.set_len(0);
    let _ = f.write_all(format!("{}\n", std::process::id()).as_bytes());
    sys::set_comm("nirux-keyboard");
    let code = watch::Watcher::new().run();
    drop(f);
    Ok(code)
}

const USAGE: &str =
    "usage: nirux keyboard [status|theme|on|off|set ...|mode MODE|effects|greeter] [--json]";

/// `nirux-core keyboard ARGS`: the exit status.
pub fn main(argv: Vec<String>) -> u8 {
    sys::reap_inherited();
    let mut argv = argv;
    if argv.iter().any(|a| a == "--quiet") {
        QUIET.store(true, Ordering::Relaxed);
        argv.retain(|a| a != "--quiet");
    }
    let mut cmd = argv.first().cloned().unwrap_or_else(|| "status".into());
    let mut args: Vec<String> = argv.iter().skip(1).cloned().collect();
    if cmd == "--json" {
        cmd = "status".into();
        args.insert(0, "--json".into());
    }
    let r = match cmd.as_str() {
        "status" => cmd_status(&args),
        "theme" | "on" => cmd_theme(),
        "off" => cmd_off(),
        "set" => cmd_set(&args),
        "mode" => cmd_mode(&args),
        "effects" => cmd_effects(&args),
        "hook" => cmd_hook(),
        "watch" => cmd_watch(),
        "greeter" => Ok(greeter::run(&args)),
        _ => return die(USAGE, 2),
    };
    match r {
        Ok(code) => code,
        Err(msg) => die(&msg, 1),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn vals_key_and_overlay() {
        let mut v = Vals {
            effect: Some(1),
            brightness: Some(9),
            ..Vals::default()
        };
        v.overlay(&OFF);
        assert_eq!(v.brightness, Some(0));
        assert_eq!(
            value::to_json(&v.key(), None, false),
            "[1, null, null, null, 0]"
        );
    }

    fn scratch(name: &str) -> String {
        let d = std::env::temp_dir().join(format!("nirux-kb-test-{}-{name}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d.to_string_lossy().into_owned()
    }

    #[test]
    fn runtime_directory() {
        // XDG_RUNTIME_DIR wins; else /run/user/UID when it is the user's
        // own 0700 directory (a shell over SSH), else /tmp.
        let base = scratch("rtu");
        let uid = sys::getuid();
        let mine = join(&base, &uid.to_string());
        assert_eq!(
            runtime_dir(Some("/x".into()), Some(base.clone()), uid),
            "/x"
        );
        assert_eq!(runtime_dir(None, Some(base.clone()), uid), "/tmp");
        fs::create_dir(&mine).unwrap();
        fs::set_permissions(&mine, fs::Permissions::from_mode(0o755)).unwrap();
        assert_eq!(
            runtime_dir(Some(String::new()), Some(base.clone()), uid),
            "/tmp",
            "others can read it"
        );
        fs::set_permissions(&mine, fs::Permissions::from_mode(0o700)).unwrap();
        assert_eq!(runtime_dir(None, Some(base.clone()), uid), mine);
        fs::remove_dir(&mine).unwrap();
        fs::create_dir(join(&base, "real")).unwrap();
        fs::set_permissions(join(&base, "real"), fs::Permissions::from_mode(0o700)).unwrap();
        std::os::unix::fs::symlink(join(&base, "real"), &mine).unwrap();
        assert_eq!(
            runtime_dir(None, Some(base.clone()), uid),
            "/tmp",
            "a symlink is not followed"
        );
        fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn reaper() {
        // The REAPER state: only with a live REAPER process of ours.
        let base = scratch("reaper");
        let uid = sys::getuid();
        let state = join(&base, "state");
        let proc_ = join(&base, "proc");
        fs::create_dir(&proc_).unwrap();
        fs::write(&state, "recording 777\n").unwrap();
        assert_eq!(
            reaper_state_in(&state, &proc_, uid),
            (None, Some(777)),
            "no such process: off"
        );
        fs::create_dir(join(&proc_, "777")).unwrap();
        fs::write(join(&proc_, "777/comm"), "reaper\n").unwrap();
        assert_eq!(
            reaper_state_in(&state, &proc_, uid),
            (Some("recording"), Some(777))
        );
        fs::write(join(&proc_, "777/stat"), "777 (reaper) Z 1 2 3\n").unwrap();
        assert_eq!(
            reaper_state_in(&state, &proc_, uid),
            (None, Some(777)),
            "a zombie is gone"
        );
        fs::remove_file(join(&proc_, "777/stat")).unwrap();
        fs::write(&state, "armed 0777\n").unwrap();
        assert_eq!(
            reaper_state_in(&state, &proc_, uid),
            (Some("armed"), Some(777))
        );
        fs::write(join(&proc_, "777/comm"), "bash\n").unwrap();
        assert_eq!(
            reaper_state_in(&state, &proc_, uid),
            (None, Some(777)),
            "a reused pid is not REAPER"
        );
        fs::write(&state, "idle 777\n").unwrap();
        assert_eq!(reaper_state_in(&state, &proc_, uid), (None, Some(777)));
        fs::write(&state, "garbage\n").unwrap();
        assert_eq!(reaper_state_in(&state, &proc_, uid), (None, None));
        fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn do_not_disturb() {
        // Asked on NIRUNOTIFY's socket; critical_ignore_dnd lets them through.
        let base = scratch("dnd");
        let sock = join(&base, "nirunotify.sock");
        let cfg = join(&base, "config.toml");
        assert!(!notify_dnd_at(&sock, &cfg));
        let srv = std::os::unix::net::UnixListener::bind(&sock).unwrap();
        let t = std::thread::spawn(move || {
            for _ in 0..2 {
                let (mut c, _) = srv.accept().unwrap();
                let mut b = [0u8; 64];
                let _ = c.read(&mut b);
                c.write_all(b"dnd on\n").unwrap();
            }
        });
        assert!(notify_dnd_at(&sock, &cfg));
        fs::write(&cfg, "critical_ignore_dnd = true\n").unwrap();
        assert!(!notify_dnd_at(&sock, &cfg));
        t.join().unwrap();
        fs::remove_file(&sock).unwrap();
        assert!(!notify_dnd_at(&sock, &cfg));
        fs::remove_dir_all(&base).unwrap();
    }

    #[test]
    fn paths() {
        assert_eq!(join("/a", "b"), "/a/b");
        assert_eq!(join("/a/", "b"), "/a/b");
        assert_eq!(join("/a", "/b"), "/b");
    }
}
