//! The session watcher, `nirux keyboard watch`, started by the theme hook at
//! login. It listens to udev (`udevadm monitor`) for keyboards that are
//! plugged in, to the X root window (`xprop -spy`) for studio mode, looks for
//! the screensaver, the locker and the games among the user's processes
//! every tick while a keyboard is there, and notices a wake-up from the
//! clocks. With a Keychron connected it also runs the status lights: the
//! REAPER recording lamp (inotify on its state file), critical notification
//! and VMA flashes (`dbus-monitor --binary`, read only), the mic lamp
//! (`pactl subscribe`) and the camera glow (inotify on /dev/video*). None of
//! them runs without a Keychron.
//!
//! The idle clock (xidle.rs) turns every keyboard dark after
//! `idle_off_minutes` without input, and at once when the display goes off;
//! the first key press or mouse movement lights it again. It talks to the X
//! server only while a keyboard is connected and the setting is on.

use super::dbus;
use super::device::{device_at, hidraw_names, DevErr, Device};
use super::looks::{
    flash_allowed, flash_frames, light_from, mode_from, mode_reason, plain_from, resolve,
    studio_from, theme_accent, watched_names, Config, Spec, CAMERA_SETTLE, MIC_GAP, VMA_GAP,
};
use super::sys::{self, Inotify};
use super::value::{shlex_split, to_json, Value};
use super::xidle::{Dark, IdleClock};
use super::{
    apply_theme, camera_users, env, holds, log, mic_muted, reaper_state, reaper_state_path,
    running_names, status_reasons, tool, video_nodes, watcher_state_path, xprop_command, Reaper,
    Vals, OFF,
};
use std::fs;
use std::os::fd::{AsRawFd, RawFd};
use std::os::unix::fs::MetadataExt;
use std::process::{Child, ChildStdout, Command, Stdio};

/// Python's '%g'.
pub fn fmt_g(x: f64) -> String {
    if x == 0.0 || !x.is_finite() {
        return super::value::float_repr(x)
            .trim_end_matches(".0")
            .to_string();
    }
    let exp = x.abs().log10().floor() as i32;
    let strip = |s: String| -> String {
        if s.contains('.') {
            s.trim_end_matches('0').trim_end_matches('.').to_string()
        } else {
            s
        }
    };
    if (-4..6).contains(&exp) {
        strip(format!("{:.*}", (5 - exp).max(0) as usize, x))
    } else {
        let m = x / 10f64.powi(exp);
        format!(
            "{}e{}{:02}",
            strip(format!("{m:.5}")),
            if exp < 0 { '-' } else { '+' },
            exp.abs()
        )
    }
}

// ── Child processes read without blocking ────────────────────────────────────
pub struct Reader {
    child: Child,
    out: Option<ChildStdout>,
    fd: RawFd,
    buf: Vec<u8>,
}

impl Reader {
    /// New complete lines, or None at end of file.
    fn lines(&mut self) -> Option<Vec<String>> {
        let mut chunk = [0u8; 4096];
        match sys::read_fd(self.fd, &mut chunk) {
            Ok(0) => None,
            Ok(n) => {
                self.buf.extend_from_slice(&chunk[..n]);
                let mut out = Vec::new();
                while let Some(i) = self.buf.iter().position(|&b| b == b'\n') {
                    let line: Vec<u8> = self.buf.drain(..=i).collect();
                    out.push(String::from_utf8_lossy(&line[..i]).into_owned());
                }
                Some(out)
            }
            Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => Some(Vec::new()),
            Err(_) => None,
        }
    }

    /// New bytes (maybe none), or None at end of file.
    fn bytes(&mut self) -> Option<Vec<u8>> {
        let mut chunk = vec![0u8; 65536];
        match sys::read_fd(self.fd, &mut chunk) {
            Ok(0) => None,
            Ok(n) => {
                chunk.truncate(n);
                Some(chunk)
            }
            Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => Some(Vec::new()),
            Err(_) => None,
        }
    }
}

fn spawn(cmd: Option<&[String]>, bus: Option<&str>) -> Option<Reader> {
    let cmd = cmd?;
    if cmd.is_empty() {
        return None;
    }
    let mut c = Command::new(&cmd[0]);
    c.args(&cmd[1..])
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .stdin(Stdio::null());
    if let Some(addr) = bus {
        c.env("DBUS_SESSION_BUS_ADDRESS", addr);
    }
    match c.spawn() {
        Ok(mut child) => {
            let out = child.stdout.take()?;
            let fd = out.as_raw_fd();
            sys::set_nonblocking(fd);
            Some(Reader {
                child,
                out: Some(out),
                fd,
                buf: Vec::new(),
            })
        }
        Err(e) => {
            let text = super::device::os_err(&e);
            let (code, msg) = match text {
                DevErr::Os(c, m) => (c, m),
                DevErr::Silent => (0, String::new()),
            };
            log(&format!(
                "cannot start {}: [Errno {code}] {msg}: '{}'",
                cmd[0], cmd[0]
            ));
            None
        }
    }
}

/// Wait up to SECS for CHILD; true when it ended (and was reaped).
/// Seconds between ticks while no keyboard is connected and udev events
/// arrive (see the run loop).
const IDLE_TICK: f64 = 60.0;

fn wait_for(child: &mut Child, secs: f64) -> bool {
    let deadline = sys::monotonic() + secs;
    loop {
        match child.try_wait() {
            Ok(Some(_)) | Err(_) => return true,
            Ok(None) if sys::monotonic() >= deadline => return false,
            Ok(None) => std::thread::sleep(std::time::Duration::from_millis(5)),
        }
    }
}

fn stop_reader(reader: Option<Reader>) {
    let Some(mut r) = reader else {
        return;
    };
    sys::kill(r.child.id() as i32, libc::SIGTERM);
    if !wait_for(&mut r.child, 1.0) {
        let _ = r.child.kill();
        let _ = r.child.wait();
    }
    r.out = None;
}

// ── Status lights (Keychron only) ────────────────────────────────────────────
#[derive(Clone, PartialEq)]
enum Watch {
    Runtime,
    Dev,
    Node,
}

/// The inputs of the status lights. They run only while a Keychron is
/// connected and the keyboard lighting is on; without one, none of this
/// starts and nothing costs anything.
#[derive(Default)]
struct Sensors {
    /// The switches they run with, or None.
    running: Option<Vec<bool>>,
    ino: Option<Inotify>,
    wds: Vec<(i32, Watch)>,
    reaper: Reaper,
    pactl: Option<String>,
    /// `pactl subscribe`
    mic: Option<Reader>,
    mic_retry: f64,
    mic_due: Option<f64>,
    mic_first: bool,
    mic_event: bool,
    muted: Option<bool>,
    /// `dbus-monitor --binary`
    bus: Option<Reader>,
    bus_buf: Vec<u8>,
    bus_retry: Option<f64>,
    nodes: Vec<String>,
    cam_due: Option<f64>,
    cam_poll: bool,
    cameras: Vec<(i64, String)>,
    /// Flashes asked for, for the watcher to start: (kind, why).
    pending: Vec<(&'static str, String)>,
}

impl Sensors {
    fn new() -> Sensors {
        Sensors {
            mic_first: true,
            ..Sensors::default()
        }
    }

    /// {light: why it is on} for the status lights that are on now.
    fn status(&self) -> Vec<(String, String)> {
        status_reasons(self.reaper, self.muted, &self.cameras)
    }

    fn sync(&mut self, want: bool, cfg: &Config, now: f64) {
        let key = want.then(|| cfg.switch.clone());
        if key == self.running {
            return;
        }
        self.stop();
        if key.is_some() {
            self.start(cfg, now);
            self.running = key;
        }
    }

    fn set_wd(&mut self, wd: i32, what: Watch) {
        match self.wds.iter_mut().find(|(w, _)| *w == wd) {
            Some(slot) => slot.1 = what,
            None => self.wds.push((wd, what)),
        }
    }

    fn start(&mut self, cfg: &Config, now: f64) {
        match Inotify::new() {
            Ok(i) => self.ino = Some(i),
            Err(e) => {
                self.ino = None;
                log(&format!(
                    "no inotify ([Errno {}] inotify_init1); the REAPER state and the cameras are looked at every {} s",
                    e.raw_os_error().unwrap_or(0),
                    fmt_g(env().tick)
                ));
            }
        }
        let mut parts: Vec<&str> = Vec::new();
        if cfg.switch("recording_lamp") {
            if let Some(ino) = &self.ino {
                if let Some(wd) = ino.add(
                    &env().runtime,
                    sys::IN_CLOSE_WRITE | sys::IN_MOVED_TO | sys::IN_DELETE,
                ) {
                    self.set_wd(wd, Watch::Runtime);
                }
            }
            self.reaper = reaper_state();
            parts.push("REAPER");
        }
        if cfg.switch("mic_lamp") {
            self.pactl = tool("pactl");
            self.mic_retry = now;
            parts.push(if self.pactl.is_some() {
                "mic"
            } else {
                "mic (no pactl)"
            });
        }
        if cfg.switch("notification_flash") {
            self.bus_retry = Some(now);
            parts.push("notifications");
        }
        if cfg.switch("camera_lamp") {
            self.watch_cameras();
            self.cam_due = Some(now);
            parts.push("camera");
        }
        log(&format!(
            "status lights on: {}",
            if parts.is_empty() {
                "all switched off".to_string()
            } else {
                parts.join(", ")
            }
        ));
    }

    fn stop(&mut self) {
        if self.running.is_none() {
            return;
        }
        stop_reader(self.mic.take());
        stop_reader(self.bus.take());
        let mut was: Vec<String> = self.status().into_iter().map(|(k, _)| k).collect();
        was.sort();
        *self = Sensors::new();
        log(&format!(
            "status lights off{}",
            if was.is_empty() {
                String::new()
            } else {
                format!(" ({})", was.join(", "))
            }
        ));
    }

    fn watch_cameras(&mut self) {
        let old: Vec<i32> = self
            .wds
            .iter()
            .filter(|(_, w)| *w != Watch::Runtime)
            .map(|(wd, _)| *wd)
            .collect();
        for wd in &old {
            if let Some(ino) = &self.ino {
                ino.remove(*wd);
            }
        }
        self.wds.retain(|(_, w)| *w == Watch::Runtime);
        self.nodes = video_nodes();
        self.cam_poll = self.ino.is_none();
        let Some(ino) = &self.ino else {
            return;
        };
        let mut add: Vec<(i32, Watch)> = Vec::new();
        if let Some(wd) = ino.add(&env().dev, sys::IN_CREATE | sys::IN_DELETE) {
            add.push((wd, Watch::Dev));
        }
        for node in &self.nodes {
            match ino.add(
                node,
                sys::IN_OPEN | sys::IN_CLOSE_WRITE | sys::IN_CLOSE_NOWRITE,
            ) {
                // No read access to watch it: look every tick.
                None => self.cam_poll = true,
                Some(wd) => add.push((wd, Watch::Node)),
            }
        }
        for (wd, w) in add {
            self.set_wd(wd, w);
        }
    }

    fn fds(&self) -> Vec<RawFd> {
        [
            self.ino.as_ref().map(|i| i.fd),
            self.mic.as_ref().map(|r| r.fd),
            self.bus.as_ref().map(|r| r.fd),
        ]
        .into_iter()
        .flatten()
        .collect()
    }

    fn deadlines(&self) -> Vec<f64> {
        let mut out: Vec<f64> = [self.mic_due, self.cam_due].into_iter().flatten().collect();
        if self.running.is_some() {
            if self.pactl.is_some() && self.mic.is_none() {
                out.push(self.mic_retry);
            }
            if let (Some(r), None) = (self.bus_retry, &self.bus) {
                out.push(r);
            }
        }
        out
    }

    /// Read what is ready; true when a light may have changed.
    fn handle(&mut self, ready: &[RawFd], now: f64) -> bool {
        let mut changed = false;
        let events = match &self.ino {
            Some(ino) if ready.contains(&ino.fd) => Some(ino.read()),
            _ => None,
        };
        if let Some(events) = events {
            {
                let mut rescan = false;
                let mut camera = false;
                let state_path = reaper_state_path();
                let state_name = state_path.rsplit('/').next().unwrap_or("").to_string();
                for (wd, mask, name) in events {
                    let what = self
                        .wds
                        .iter()
                        .find(|(w, _)| *w == wd)
                        .map(|(_, x)| x.clone());
                    match what {
                        Some(Watch::Runtime) => {
                            if name == state_name {
                                let new = reaper_state();
                                if new != self.reaper {
                                    self.reaper = new;
                                    changed = true;
                                }
                            }
                        }
                        Some(Watch::Dev) => {
                            if name.starts_with("video") {
                                rescan = true;
                            }
                        }
                        Some(Watch::Node) => {
                            if mask & sys::IN_IGNORED != 0 {
                                self.wds.retain(|(w, _)| *w != wd);
                            } else {
                                camera = true;
                            }
                        }
                        None => {}
                    }
                }
                if rescan {
                    self.watch_cameras();
                    camera = true;
                }
                if camera && self.cam_due.is_none() {
                    self.cam_due = Some(now + CAMERA_SETTLE);
                }
            }
        }
        let mic_lines = match self.mic.as_mut() {
            Some(m) if ready.contains(&m.fd) => Some(m.lines()),
            _ => None,
        };
        if let Some(mic_lines) = mic_lines {
            match mic_lines {
                None => {
                    stop_reader(self.mic.take());
                    self.mic_retry = now + 5.0;
                    log("pactl subscribe ended; starting it again in 5 s");
                }
                Some(lines) => {
                    let mut due = false;
                    for line in lines {
                        if line.contains(" on source #") {
                            self.mic_event = true;
                            due = true;
                        } else if line.contains(" on server") {
                            due = true;
                        }
                    }
                    if due && self.mic_due.is_none() {
                        self.mic_due = Some(now + 0.1);
                    }
                }
            }
        }
        let bus_bytes = match self.bus.as_mut() {
            Some(b) if ready.contains(&b.fd) => Some(b.bytes()),
            _ => None,
        };
        if let Some(bus_bytes) = bus_bytes {
            match bus_bytes {
                None => {
                    stop_reader(self.bus.take());
                    self.bus_buf.clear();
                    self.bus_retry = Some(now + 10.0);
                    log("dbus-monitor ended; starting it again in 10 s");
                }
                Some(chunk) if !chunk.is_empty() => {
                    self.bus_buf.extend_from_slice(&chunk);
                    let messages = match dbus::split(&self.bus_buf) {
                        Ok((m, rest)) => {
                            self.bus_buf = rest;
                            m
                        }
                        Err(e) => {
                            log(&format!("dbus-monitor: {}; starting it again", e.0));
                            stop_reader(self.bus.take());
                            self.bus_buf.clear();
                            self.bus_retry = Some(now + 1.0);
                            Vec::new()
                        }
                    };
                    for m in &messages {
                        let Some((app, summary, urgency)) = dbus::notify_call(m) else {
                            continue;
                        };
                        match dbus::flash_kind(&app, &summary, urgency) {
                            Some("vma") => self.pending.push(("vma", "a VMA alert".into())),
                            Some(_) => self.pending.push((
                                "critical",
                                format!(
                                    "a critical notification from {}",
                                    if app.is_empty() { "an app" } else { &app }
                                ),
                            )),
                            None => {}
                        }
                    }
                }
                Some(_) => {}
            }
        }
        changed
    }

    /// The session bus for dbus-monitor: None when there is none; Some(None)
    /// when the environment names it already.
    fn bus_env(&self) -> Option<Option<String>> {
        if super::nonempty("DBUS_SESSION_BUS_ADDRESS").is_some() {
            return Some(None);
        }
        let bus = super::join(&env().runtime, "bus");
        if fs::metadata(&bus).is_ok() {
            return Some(Some(format!("unix:path={bus}")));
        }
        None
    }

    /// Start what is due and ask what is due; true when a light may have
    /// changed.
    fn poll(&mut self, now: f64) -> bool {
        if self.running.is_none() {
            return false;
        }
        let mut changed = false;
        if let (Some(pactl), true) = (self.pactl.clone(), self.mic.is_none()) {
            if now >= self.mic_retry {
                self.mic = spawn(Some(&[pactl, "subscribe".into()]), None);
                if self.mic.is_some() {
                    self.mic_due = Some(now);
                    self.mic_first = true;
                } else {
                    self.mic_retry = now + 30.0;
                }
            }
        }
        if let (Some(retry), true) = (self.bus_retry, self.bus.is_none()) {
            if now >= retry {
                let monitor = tool("dbus-monitor");
                let benv = self.bus_env();
                match (monitor, benv) {
                    (Some(monitor), Some(addr)) => {
                        let cmd = [
                            monitor,
                            "--session".into(),
                            "--binary".into(),
                            "type='method_call',interface='org.freedesktop.Notifications',member='Notify'".into(),
                        ];
                        self.bus = spawn(Some(&cmd), addr.as_deref());
                        self.bus_retry = if self.bus.is_some() {
                            None
                        } else {
                            Some(now + 30.0)
                        };
                    }
                    (monitor, _) => {
                        log(&format!(
                            "no {}: no notification flashes",
                            if monitor.is_none() {
                                "dbus-monitor"
                            } else {
                                "session bus"
                            }
                        ));
                        self.bus_retry = None;
                    }
                }
            }
        }
        if self.mic_due.is_some_and(|d| now >= d) {
            self.mic_due = None;
            let muted = mic_muted(self.pactl.as_deref());
            if muted.is_some() && muted != self.muted {
                if muted == Some(true) && !self.mic_first && self.mic_event {
                    self.pending
                        .push(("mic", "the microphone was muted".into()));
                }
                self.muted = muted;
                changed = true;
            }
            self.mic_first = false;
            self.mic_event = false;
        }
        if self.cam_due.is_some_and(|d| now >= d) {
            self.cam_due = None;
            let users = camera_users(&self.nodes);
            if users != self.cameras {
                log(&format!(
                    "camera {}",
                    if users.is_empty() {
                        "free".to_string()
                    } else {
                        let who: Vec<String> = users
                            .iter()
                            .map(|(p, c)| format!("{c} (pid {p})"))
                            .collect();
                        format!("in use: {}", who.join(", "))
                    }
                ));
                self.cameras = users;
                changed = true;
            }
        }
        changed
    }

    /// Every few seconds: is REAPER still there, is the camera still held.
    fn tick(&mut self, now: f64, cfg: &Config) -> bool {
        if self.running.is_none() {
            return false;
        }
        let mut changed = false;
        if cfg.switch("recording_lamp") {
            let new = reaper_state();
            if new != self.reaper {
                self.reaper = new;
                changed = true;
            }
        }
        if self.cam_poll {
            if self.cam_due.is_none() {
                self.cam_due = Some(now);
            }
        } else if !self.cameras.is_empty() && self.cam_due.is_none() {
            // A close the inotify watch missed: check only the holders.
            if !self
                .cameras
                .iter()
                .any(|(pid, _)| holds(&pid.to_string(), &self.nodes))
            {
                self.cam_due = Some(now);
            }
        }
        changed
    }
}

// ── The watcher ──────────────────────────────────────────────────────────────
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum State {
    New,
    Ok,
    Silent,
    Denied,
    NoLight,
}

struct Slot {
    dev: Device,
    state: State,
    /// The look last put on it: (name, accent, values).
    applied: Option<(String, String, Vals)>,
    /// The values it showed when first seen.
    arrival: Option<Vals>,
    retry: f64,
    tries: u32,
}

struct Flash {
    kind: &'static str,
    why: String,
    frames: Vec<(Spec, f64)>,
    i: usize,
    next: f64,
}

type Stamp = Vec<(String, Option<(i128, u64, u64)>)>;

fn stamp(paths: &[String]) -> Stamp {
    paths
        .iter()
        .map(|p| {
            let s = fs::metadata(p).ok().map(|m| {
                (
                    m.mtime() as i128 * 1_000_000_000 + m.mtime_nsec() as i128,
                    m.size(),
                    m.ino(),
                )
            });
            (p.clone(), s)
        })
        .collect()
}

fn config_stamp() -> Stamp {
    let e = env();
    let name = theme_accent().0;
    stamp(&[
        e.config.clone(),
        e.paused.clone(),
        format!("{}/config.toml", e.niruwm),
        format!("{}/appearance.toml", e.niruwm),
        format!("{}/themes/{name}.toml", e.niruwm),
    ])
}

fn self_stamp() -> Option<(std::path::PathBuf, i128, u64)> {
    let s = &env().self_;
    if s.is_empty() {
        return None;
    }
    let real = fs::canonicalize(s).ok()?;
    let m = fs::metadata(&real).ok()?;
    Some((
        real,
        m.mtime() as i128 * 1_000_000_000 + m.mtime_nsec() as i128,
        m.size(),
    ))
}

pub struct Watcher {
    cfg: Config,
    accent: String,
    stamp: Stamp,
    slots: Vec<(String, Slot)>,
    ignored: Vec<String>,
    studio: bool,
    /// Until xprop has said whether studio mode is on (it answers at once),
    /// no look is put on: a session in studio mode would otherwise flash the
    /// theme look first.
    studio_wait: f64,
    stop: bool,
    refresh: bool,
    mode: String,
    light: String,
    reason: String,
    flash: Option<Flash>,
    last_flash: Vec<(&'static str, f64)>,
    published: Option<Value>,
    next_tick: f64,
    sensors: Sensors,
    paused: bool,
    clock: f64,
    self_stamp: Option<(std::path::PathBuf, i128, u64)>,
    /// The idle clock, while a keyboard is connected and idle_off_minutes
    /// is not 0.
    xidle: Option<IdleClock>,
    /// When to try to connect it again after it failed.
    xidle_retry: f64,
    /// Dark because of no input or the display off.
    idle: Option<Dark>,
    /// The wall clock time of the last input, while idle.
    idle_since: Option<i64>,
}

/// Wall clock seconds since the epoch.
pub fn wall() -> i64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

/// Why the keyboard is dark, for `nirux keyboard status`: SINCE is the wall
/// clock time of the last input.
pub fn idle_reason(dark: Dark, since: Option<i64>, now: i64) -> String {
    match dark {
        Dark::Display => "the display is off".into(),
        Dark::Input => format!(
            "no input for {} min",
            since.map(|t| (now - t) / 60).unwrap_or(0).max(1)
        ),
    }
}

/// What a keyboard should show now: (look name, values).
fn target(w: &Watcher, dev: &Device) -> (String, Vals) {
    if w.paused {
        return ("off".into(), OFF);
    }
    let mut name = plain_from(&w.mode, w.idle.is_some()).to_string();
    if dev.keychron() {
        if let Some(f) = &w.flash {
            let (look, _) = resolve(dev, &f.frames[f.i].0, &w.accent);
            return (format!("flash-{}-{}", f.kind, f.i), look);
        }
        name.clone_from(&w.light);
    }
    if name == "idle" {
        // Dark, in RAM only: never saved in the keyboard.
        return (name, OFF);
    }
    let (look, _) = resolve(dev, w.cfg.look(&name), &w.accent);
    (name, look)
}

impl Watcher {
    pub fn new() -> Watcher {
        // Stamped before reading, as in reload().
        let stamp = config_stamp();
        let (_, accent) = theme_accent();
        Watcher {
            cfg: Config::load(),
            accent,
            stamp,
            slots: Vec::new(),
            ignored: Vec::new(),
            studio: false,
            studio_wait: 0.0,
            stop: false,
            refresh: false,
            mode: "normal".into(),
            light: "normal".into(),
            reason: mode_reason("normal").unwrap().into(),
            flash: None,
            last_flash: Vec::new(),
            published: None,
            next_tick: 0.0,
            sensors: Sensors::new(),
            paused: fs::metadata(&env().paused).is_ok(),
            clock: sys::clock_gap(),
            self_stamp: self_stamp(),
            xidle: None,
            xidle_retry: 0.0,
            idle: None,
            idle_since: None,
        }
    }

    fn slot(&mut self, name: &str) -> Option<&mut Slot> {
        self.slots
            .iter_mut()
            .find(|(n, _)| n == name)
            .map(|(_, s)| s)
    }

    fn names(&self) -> Vec<String> {
        self.slots.iter().map(|(n, _)| n.clone()).collect()
    }

    fn remove(&mut self, name: &str) -> Option<Slot> {
        let i = self.slots.iter().position(|(n, _)| n == name)?;
        Some(self.slots.remove(i).1)
    }

    // Devices
    fn scan(&mut self) {
        let names = hidraw_names();
        self.ignored.retain(|n| names.contains(n));
        for name in self.names() {
            if !names.contains(&name) {
                self.drop_slot(&name);
            }
        }
        for name in &names {
            if self.slot(name).is_none() && !self.ignored.contains(name) {
                self.add(name, 0.0);
            }
        }
    }

    fn add(&mut self, name: &str, delay: f64) {
        let Some(dev) = device_at(name) else {
            if !self.ignored.iter().any(|n| n == name) {
                self.ignored.push(name.to_string());
            }
            return;
        };
        self.ignored.retain(|n| n != name);
        let slot = Slot {
            dev,
            state: State::New,
            applied: None,
            arrival: None,
            retry: sys::monotonic() + delay,
            tries: 0,
        };
        match self.slot(name) {
            Some(old) => {
                old.dev.close();
                *old = slot;
            }
            None => self.slots.push((name.to_string(), slot)),
        }
    }

    fn drop_slot(&mut self, name: &str) {
        if let Some(mut slot) = self.remove(name) {
            slot.dev.close();
            if slot.state == State::Ok {
                log(&format!("{} went away", slot.dev.label()));
            }
            // A keyboard that leaves its cable may come back through its
            // receiver: ask the silent ones again soon.
            let now = sys::monotonic();
            for (_, other) in &mut self.slots {
                if other.state == State::Silent {
                    other.retry = now + 1.5;
                    other.tries = 0;
                }
            }
        }
    }

    /// Probe a new or silent device when it is due; true when usable.
    fn service(&mut self, name: &str, now: f64) -> bool {
        let Some(slot) = self.slot(name) else {
            return false;
        };
        if slot.state == State::Ok {
            return true;
        }
        if slot.state == State::NoLight || now < slot.retry {
            return false;
        }
        match slot.dev.probe() {
            Ok(()) => {}
            Err(DevErr::Silent) => {
                slot.dev.close();
                slot.state = State::Silent;
                slot.tries += 1;
                slot.retry = now + (3.0 * slot.tries as f64).min(60.0);
                return false;
            }
            Err(e) if e.permission() => {
                slot.dev.close();
                slot.state = State::Denied;
                slot.tries += 1;
                slot.retry = now + if slot.tries < 10 { 2.0 } else { 60.0 };
                if slot.tries == 1 {
                    log(&format!(
                        "{}: no access (is the NIRUX keyboard rule installed?)",
                        slot.dev.label()
                    ));
                }
                return false;
            }
            Err(_) => {
                slot.dev.close();
                self.remove(name);
                return false;
            }
        }
        if slot.dev.kind.is_none() {
            slot.state = State::NoLight;
            log(&format!(
                "{}: VIA {}, no lighting that VIA can set",
                slot.dev.label(),
                slot.dev.protocol.unwrap_or(0)
            ));
            slot.dev.close();
            return false;
        }
        match slot.dev.read() {
            Ok(v) => slot.arrival = Some(v),
            Err(_) => {
                slot.dev.close();
                slot.state = State::Silent;
                slot.retry = now + 3.0;
                return false;
            }
        }
        slot.state = State::Ok;
        slot.applied = None;
        log(&format!(
            "{}: VIA {}, {}{}",
            slot.dev.label(),
            slot.dev.protocol.unwrap_or(0),
            slot.dev.kind.map(|k| k.name()).unwrap_or(""),
            if slot.dev.keychron() {
                ", status lights"
            } else {
                ""
            }
        ));
        true
    }

    fn keychron(&self) -> bool {
        self.slots
            .iter()
            .any(|(_, s)| s.state == State::Ok && s.dev.keychron())
    }

    // Looks
    fn apply(&mut self, name: &str) {
        let Some(i) = self.slots.iter().position(|(n, _)| n == name) else {
            return;
        };
        let (look_name, look) = target(self, &self.slots[i].1.dev);
        let key = (look_name.clone(), self.accent.clone(), look);
        let slot = &mut self.slots[i].1;
        if slot.applied.as_ref() == Some(&key) {
            return;
        }
        let dev = &mut slot.dev;
        let r = if look_name == "normal" {
            let arrival = slot.arrival.take();
            apply_theme(dev, &self.cfg, &self.accent, arrival).map(|(sent, saved)| {
                log(&format!(
                    "{}: theme look ({sent} changes{})",
                    dev.label(),
                    if saved { ", saved" } else { "" }
                ));
            })
        } else if look_name.starts_with("flash-") {
            // Quick: the values are known.
            let last = dev.last;
            dev.write(&look, last).map(|_| ())
        } else {
            dev.write(&look, None).map(|sent| {
                log(&format!(
                    "{}: {look_name} look ({sent} changes)",
                    dev.label()
                ))
            })
        };
        match r {
            Ok(()) => slot.applied = Some(key),
            Err(DevErr::Silent) => {
                slot.state = State::Silent;
                slot.retry = sys::monotonic() + 3.0;
                slot.dev.close();
            }
            Err(_) => {
                slot.dev.close();
                self.remove(name);
            }
        }
    }

    fn relight(&mut self) {
        if !self.cfg.enabled || sys::monotonic() < self.studio_wait {
            return;
        }
        for name in self.names() {
            if self.slot(&name).is_some_and(|s| s.state == State::Ok) {
                self.apply(&name);
            }
        }
    }

    fn update_light(&mut self) {
        let status = if self.sensors.running.is_some() {
            self.sensors.status()
        } else {
            Vec::new()
        };
        let light = light_from(&self.mode, &status, &self.cfg, self.idle.is_some());
        self.reason = match self.idle {
            Some(dark) if light == "idle" => idle_reason(dark, self.idle_since, wall()),
            _ => status
                .iter()
                .find(|(k, v)| *k == light && !v.is_empty())
                .map(|(_, v)| v.clone())
                .or_else(|| mode_reason(&light).map(String::from))
                .unwrap_or_else(|| light.clone()),
        };
        self.light = light;
        self.publish();
    }

    /// What the Keychron shows, for `nirux keyboard status`.
    fn publish(&mut self) {
        let (mut light, mut reason) = (self.light.clone(), self.reason.clone());
        if self.paused {
            light = "off".into();
            reason = mode_reason("off").unwrap().into();
        }
        if let Some(f) = &self.flash {
            light = "flash".into();
            reason = format!("{} flash: {}", f.kind, f.why);
        }
        let status: Vec<(String, Value)> = self
            .sensors
            .status()
            .into_iter()
            .map(|(k, v)| (k, Value::Str(v)))
            .collect();
        let idle = match self.idle {
            Some(Dark::Input) => Value::Str("input".into()),
            Some(Dark::Display) => Value::Str("display".into()),
            None => Value::Null,
        };
        let data = Value::Map(vec![
            ("light".into(), Value::Str(light)),
            ("reason".into(), Value::Str(reason)),
            ("mode".into(), Value::Str(self.mode.clone())),
            ("idle".into(), idle),
            (
                "idle_since".into(),
                self.idle_since.map(Value::Int).unwrap_or(Value::Null),
            ),
            (
                "keychron".into(),
                Value::Bool(self.sensors.running.is_some()),
            ),
            ("status".into(), Value::Map(status)),
            ("pid".into(), Value::Int(std::process::id() as i64)),
        ]);
        if self.published.as_ref() == Some(&data) {
            return;
        }
        let path = watcher_state_path();
        let tmp = format!("{path}.{}", std::process::id());
        if fs::write(&tmp, to_json(&data, None, true)).is_ok() {
            let _ = fs::rename(&tmp, &path);
        }
        self.published = Some(data);
    }

    fn take_flash_requests(&mut self) {
        let pending = std::mem::take(&mut self.sensors.pending);
        for (kind, why) in pending {
            self.flash_request(kind, &why);
        }
    }

    /// Start a flash on the Keychron, unless held back or too soon.
    fn flash_request(&mut self, kind: &'static str, why: &str) {
        let now = sys::monotonic();
        if !self.cfg.enabled || self.paused || self.sensors.running.is_none() {
            return;
        }
        if !self
            .cfg
            .lamp(if kind == "mic" { "mic-flash" } else { kind })
        {
            return;
        }
        if !flash_allowed(kind, &self.light) {
            log(&format!("{kind} flash held back ({}): {why}", self.light));
            return;
        }
        if kind == "critical" && super::notify_dnd() {
            log(&format!("critical flash held back (do not disturb): {why}"));
            return;
        }
        let gap = match kind {
            "vma" => VMA_GAP,
            "critical" => self.cfg.flash_gap as f64,
            _ => MIC_GAP,
        };
        let get = |k: &str| {
            self.last_flash
                .iter()
                .find(|(n, _)| *n == k)
                .map(|(_, t)| *t)
        };
        let mut last: Vec<f64> = get(kind).into_iter().collect();
        if kind == "critical" {
            last.extend(get("vma"));
        }
        if let Some(m) = last.iter().cloned().reduce(f64::max) {
            if now - m < gap {
                log(&format!("{kind} flash skipped (rate limit): {why}"));
                return;
            }
        }
        if let Some(f) = &self.flash {
            if kind != "vma" || f.kind == "vma" {
                log(&format!("{kind} flash skipped (another flash runs): {why}"));
                return;
            }
        }
        let frames = flash_frames(kind, &self.cfg);
        match self.last_flash.iter_mut().find(|(n, _)| *n == kind) {
            Some(slot) => slot.1 = now,
            None => self.last_flash.push((kind, now)),
        }
        let next = now + frames[0].1;
        self.flash = Some(Flash {
            kind,
            why: why.to_string(),
            frames,
            i: 0,
            next,
        });
        log(&format!("{kind} flash: {why}"));
        self.publish();
        self.relight();
    }

    fn step_flash(&mut self, now: f64) {
        let Some(f) = &mut self.flash else {
            return;
        };
        if now < f.next {
            return;
        }
        f.i += 1;
        if f.i >= f.frames.len() {
            self.flash = None;
        } else {
            f.next = now + f.frames[f.i].1;
        }
        self.publish();
        self.relight();
    }

    fn reload(&mut self) {
        // The stamp first, then the files: a file written between the two
        // (a shell redirection truncates it first, an editor saves in
        // steps) then differs from the stamp and is read again at the next
        // tick. Read first and stamped after, a half-written file could be
        // taken for good.
        self.stamp = config_stamp();
        self.cfg = Config::load();
        self.accent = theme_accent().1;
        self.paused = fs::metadata(&env().paused).is_ok();
    }

    /// Seconds without input before dark (0: never).
    fn idle_after(&self) -> f64 {
        if !self.cfg.enabled || self.cfg.idle_off_minutes == 0 {
            return 0.0;
        }
        env()
            .idle_off
            .unwrap_or(self.cfg.idle_off_minutes as f64 * 60.0)
    }

    /// Ask the idle clock (connecting it when needed); true when the
    /// keyboard goes dark or lights again.
    fn update_idle(&mut self, now: f64) -> bool {
        let after = self.idle_after();
        let want = after > 0.0 && self.slots.iter().any(|(_, s)| s.state == State::Ok);
        if !want {
            // Off, or no keyboard: no X connection at all.
            self.xidle = None;
            self.xidle_retry = 0.0;
        } else if self.xidle.is_none() && now >= self.xidle_retry {
            self.xidle_retry = now + 60.0;
            match super::nonempty("DISPLAY").map(|d| IdleClock::connect(&d)) {
                Some(Ok(c)) => {
                    self.xidle_retry = 0.0;
                    log(&format!(
                        "idle clock: {}, dark after {} min without input",
                        c.source(),
                        fmt_g(after / 60.0)
                    ));
                    self.xidle = Some(c);
                }
                Some(Err(e)) => log(&format!("no idle clock ({e}); the keyboard stays lit")),
                None => {}
            }
        }
        let new = match self.xidle.as_mut() {
            Some(c) => {
                let dark = c.state(now, after);
                if c.lost() {
                    self.xidle = None;
                }
                dark
            }
            None => None,
        };
        if new == self.idle {
            return false;
        }
        match (new, &self.xidle) {
            (Some(Dark::Display), _) => log("dark: the display is off"),
            (Some(Dark::Input), Some(c)) => log(&format!(
                "dark: no input for {} min",
                fmt_g((c.idle_for(now) / 60.0 * 10.0).floor() / 10.0)
            )),
            (None, _) if self.idle.is_some() => log("lit again: input"),
            _ => {}
        }
        self.idle_since = match (new, &self.xidle) {
            (Some(_), Some(c)) => Some(wall() - c.idle_for(now) as i64),
            _ => None,
        };
        self.idle = new;
        true
    }

    fn check_self(&self) -> bool {
        let now = self_stamp();
        matches!((&self.self_stamp, &now), (Some(a), Some(b)) if a != b)
    }

    pub fn run(&mut self) -> u8 {
        let e = env();
        let (sig_r, sig_w) = match sys::pipe() {
            Ok(p) => p,
            Err(err) => {
                log(&format!("cannot make a pipe: {err}"));
                return 1;
            }
        };
        sys::catch_signals(sig_w);
        let monitor_cmd: Vec<String> = match super::nonempty("NIRUX_KB_MONITOR") {
            Some(m) => shlex_split(&m).unwrap_or_default(),
            None => ["udevadm", "monitor", "--udev", "--subsystem-match=hidraw"]
                .iter()
                .map(|s| s.to_string())
                .collect(),
        };
        let mut monitor = spawn(Some(&monitor_cmd), None);
        let xcmd = xprop_command(true).unwrap_or_else(|err| {
            log(&err);
            None
        });
        let mut xprop = spawn(xcmd.as_deref(), None);
        if xprop.is_some() {
            self.studio_wait = sys::monotonic() + 1.5;
        }
        log(&format!(
            "watching (NIRUX {}, {})",
            if e.version.is_empty() {
                "?"
            } else {
                &e.version
            },
            if monitor.is_some() {
                "udev events"
            } else {
                "polling"
            }
        ));
        self.scan();
        let mut reexec = false;
        let mut ended: Vec<Child> = Vec::new();
        while !self.stop {
            let sensor_fds = self.sensors.fds();
            let mut fds = vec![sig_r];
            fds.extend(monitor.as_ref().map(|r| r.fd));
            fds.extend(xprop.as_ref().map(|r| r.fd));
            fds.extend(&sensor_fds);
            let dark = self.idle.is_some();
            let idle_fd = self.xidle.as_ref().and_then(|c| c.poll_fd(dark));
            fds.extend(idle_fd);
            let now = sys::monotonic();
            let retries: Vec<f64> = self
                .slots
                .iter()
                .filter(|(_, s)| matches!(s.state, State::New | State::Silent | State::Denied))
                .map(|(_, s)| s.retry)
                .collect();
            let mut deadlines = vec![self.next_tick];
            deadlines.extend(&retries);
            deadlines.extend(self.sensors.deadlines());
            if let Some(f) = &self.flash {
                deadlines.push(f.next);
            }
            deadlines.extend(self.xidle.as_ref().and_then(|c| c.deadline(dark)));
            let soonest = deadlines.iter().cloned().fold(f64::INFINITY, f64::min);
            let wait = (soonest - now).max(0.01);
            let ready = sys::poll_read(&fds, wait);
            if sys::SIG_STOP.load(std::sync::atomic::Ordering::SeqCst) {
                self.stop = true;
            }
            if sys::SIG_REFRESH.swap(false, std::sync::atomic::Ordering::SeqCst) {
                self.refresh = true;
            }
            let mut heavy = false;
            if ready.contains(&sig_r) {
                heavy = true;
                let mut b = [0u8; 64];
                let _ = sys::read_fd(sig_r, &mut b);
            }
            let mon_lines = match monitor.as_mut() {
                Some(m) if ready.contains(&m.fd) => Some(m.lines()),
                _ => None,
            };
            if let Some(mon_lines) = mon_lines {
                heavy = true;
                match mon_lines {
                    None => {
                        log("udev monitor ended; polling instead");
                        let r = monitor.take().unwrap();
                        ended.push(r.child);
                    }
                    Some(lines) => {
                        for line in lines {
                            self.udev_line(&line);
                        }
                    }
                }
            }
            let x_lines = match xprop.as_mut() {
                Some(x) if ready.contains(&x.fd) => Some(x.lines()),
                _ => None,
            };
            if let Some(x_lines) = x_lines {
                heavy = true;
                match x_lines {
                    None => {
                        log("the X display is gone; stopping");
                        let r = xprop.take().unwrap();
                        ended.push(r.child);
                        break;
                    }
                    Some(lines) => {
                        for line in lines {
                            self.studio = studio_from(&line);
                            self.studio_wait = 0.0;
                        }
                    }
                }
            }
            ended.retain_mut(|c| !matches!(c.try_wait(), Ok(Some(_)) | Err(_)));
            let now = sys::monotonic();
            let changed = if sensor_fds.iter().any(|fd| ready.contains(fd)) {
                self.sensors.handle(&ready, now)
            } else {
                false
            };
            self.take_flash_requests();
            // Input while dark: light again at once, not at the next tick.
            let recheck = match self.xidle.as_mut() {
                Some(c) => c.service(now, &ready, dark),
                None => false,
            };
            if recheck && self.update_idle(now) {
                self.update_light();
                self.relight();
            }
            if heavy || now >= self.next_tick || retries.iter().any(|r| *r <= now) {
                self.tick();
                // Without a keyboard to serve, udev events (a keyboard
                // plugged in) and signals wake the watcher; the tick only
                // has to notice a missed event, so it can be rare. Most
                // computers never have a VIA keyboard: this keeps an idle
                // laptop from waking every tick for nothing.
                let idle = monitor.is_some() && self.slots.is_empty() && self.flash.is_none();
                self.next_tick =
                    sys::monotonic() + if idle { e.tick.max(IDLE_TICK) } else { e.tick };
            } else {
                let polled = self.sensors.poll(now);
                self.take_flash_requests();
                if polled || changed {
                    self.update_light();
                    self.relight();
                }
            }
            self.step_flash(sys::monotonic());
            if self.refresh {
                self.refresh = false;
                self.reload();
                if self.check_self() {
                    reexec = true;
                    break;
                }
            }
        }
        stop_reader(monitor);
        stop_reader(xprop);
        self.sensors.stop();
        self.flash = None;
        let _ = fs::remove_file(watcher_state_path());
        if reexec && !e.self_.is_empty() {
            log("NIRUX was updated; restarting the watcher");
            for (_, slot) in &mut self.slots {
                slot.dev.close();
            }
            use std::os::unix::process::CommandExt;
            let err = Command::new(&e.self_).args(["keyboard", "watch"]).exec();
            log(&format!("cannot restart the watcher: {err}"));
            return 1;
        }
        // Leave the keyboard in the theme look, never dark.
        self.mode = "normal".into();
        self.light = "normal".into();
        self.idle = None;
        self.xidle = None;
        for name in self.names() {
            let ok = self.slot(&name).is_some_and(|s| s.state == State::Ok);
            if ok && self.cfg.enabled {
                self.apply(&name);
            }
            if let Some(s) = self.slot(&name) {
                s.dev.close();
            }
        }
        log("stopped");
        0
    }

    fn udev_line(&mut self, line: &str) {
        let parts: Vec<&str> = line.split_whitespace().collect();
        if parts.len() < 4 || parts[0] != "UDEV" {
            return;
        }
        let (action, path) = (parts[2], parts[3]);
        let name = path.rsplit('/').next().unwrap_or(path);
        if !name.starts_with("hidraw") {
            return;
        }
        self.ignored.retain(|n| n != name);
        if action == "remove" {
            self.drop_slot(name);
        } else if ["add", "change", "bind"].contains(&action) {
            let ok = self.slot(name).is_some_and(|s| s.state == State::Ok);
            if action == "add" || !ok {
                self.add(name, 0.2);
            }
        }
    }

    fn tick(&mut self) {
        let now = sys::monotonic();
        self.scan();
        let gap = sys::clock_gap();
        if gap - self.clock > 3.0 {
            log("the computer woke up; applying the look again");
            for name in self.names() {
                self.add(&name, 1.0);
            }
        }
        self.clock = gap;
        if config_stamp() != self.stamp {
            self.reload();
        }
        if !self.cfg.enabled {
            self.sensors.sync(false, &self.cfg, now);
            self.flash = None;
            self.xidle = None;
            self.idle = None;
            return;
        }
        if now < self.studio_wait {
            return;
        }
        let usable: Vec<String> = self
            .names()
            .into_iter()
            .filter(|n| self.service(n, now))
            .collect();
        let want = !self.paused && self.keychron();
        self.sensors.sync(want, &self.cfg, now);
        if usable.is_empty() {
            self.flash = None;
            self.update_idle(now);
            return;
        }
        self.sensors.tick(now, &self.cfg);
        self.sensors.poll(now);
        self.take_flash_requests();
        self.mode = mode_from(
            &running_names(&watched_names(&self.cfg)),
            self.studio,
            &self.cfg,
        )
        .into();
        self.update_idle(now);
        self.update_light();
        for name in usable {
            if self.slot(&name).is_some_and(|s| s.state == State::Ok) {
                self.apply(&name);
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn percent_g() {
        assert_eq!(fmt_g(2.0), "2");
        assert_eq!(fmt_g(0.2), "0.2");
        assert_eq!(fmt_g(0.25), "0.25");
        assert_eq!(fmt_g(1e-5), "1e-05");
        assert_eq!(fmt_g(1234567.0), "1.23457e+06");
    }
}
