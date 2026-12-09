//! `nirux-core theme-apps`: the NIRU theme colours for programs outside the
//! suite. Called by the theme hook (`nirux-theme-hook`) after every theme
//! change and at login, and by `nirux doctor` for its report.
//!
//! Targets, each with its own switch in ~/.config/nirux/theme-apps.toml:
//! - gtk3: ~/.config/gtk-3.0/gtk.css (colour rules over Adwaita) and the dark
//!   preference in gtk-3.0/settings.ini;
//! - gtk4: ~/.config/gtk-4.0/gtk.css (libadwaita colour variables and the
//!   older named colours), the dark preference in gtk-4.0/settings.ini, and
//!   the desktop colour scheme and nearest accent through gsettings (what
//!   the portal hands to libadwaita);
//! - qt: qt5ct and qt6ct colour schemes, and their configuration files;
//! - browser: Helium's `BrowserThemeColor` policy, written by the root-owned
//!   helper /usr/libexec/nirux-browser-theme through its sudo grant;
//! - btop: a btop theme, selected only where btop.conf names no theme of
//!   the user's own.
//!
//! A generated file carries MARK in its first lines. A file without it is the
//! user's and is never written; the report calls it "not managed (user file)".
//! Everything here is plain file writes: a theme change costs a few
//! milliseconds, and the programs that need a process (gsettings, sudo) run
//! detached so the hook never waits for them.

use crate::keyboard::value::{key, parse_json, parse_toml, section, Toml, Value};
use std::fs;
use std::io::Write as _;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

pub const MARK: &str = "NIRUX generated (managed)";
pub const BROWSER_HELPER: &str = "/usr/libexec/nirux-browser-theme";
pub const BROWSER_POLICY: &str = "/etc/chromium/policies/managed/nirux-theme.json";

/// The built-in NIRU themes as NIRUWM defines them (`niructl theme-catalog`):
/// background, foreground, muted, border, focus. A theme not listed here is
/// read from ~/.config/niruwm/themes/NAME.toml, then asked of niructl.
const BUILTIN: &[(&str, [&str; 5])] = &[
    (
        "niru-noir",
        ["0f0f10", "e5e5e5", "a8a8a8", "2a2a2d", "5a5a60"],
    ),
    (
        "niru-nord",
        ["2e3440", "eceff4", "9aa5b1", "3b4252", "88c0d0"],
    ),
    (
        "niru-satie",
        ["141414", "dedad4", "8f8b86", "2a2724", "b08d7d"],
    ),
    (
        "niru-carl-larsson",
        ["f3ece0", "3b3228", "7d6f5f", "d8cdbb", "a63d2f"],
    ),
    (
        "niru-forest-vigil",
        ["0b100c", "d8ded2", "96a292", "2b362c", "8aa87e"],
    ),
    (
        "niru-blood-of-urdr",
        ["120808", "e8d6cf", "b09a92", "3a1d1b", "c96050"],
    ),
    (
        "niru-root-and-stone",
        ["17100b", "eadfd2", "b5a08c", "3a2a1e", "c19768"],
    ),
    (
        "niru-blue-horizon",
        ["0b1821", "dce6eb", "93a6b2", "243846", "86aec8"],
    ),
    (
        "niru-the-norns",
        ["111110", "ece9e4", "a6a19b", "3b3936", "c9c2b9"],
    ),
    (
        "niru-winter-nights",
        ["1f232b", "ead9c3", "b9aa9a", "4e5157", "d8c4aa"],
    ),
];

pub const TARGETS: &[&str] = &["gtk3", "gtk4", "qt", "browser", "btop"];

// ── Colours ──────────────────────────────────────────────────────────────────
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Rgb(pub u8, pub u8, pub u8);

impl Rgb {
    pub fn parse(text: &str) -> Option<Rgb> {
        let t = text.trim().trim_start_matches('#');
        if t.len() != 6 || !t.bytes().all(|b| b.is_ascii_hexdigit()) {
            return None;
        }
        let p = |i: usize| u8::from_str_radix(&t[i..i + 2], 16).ok();
        Some(Rgb(p(0)?, p(2)?, p(4)?))
    }
    pub fn hex(self) -> String {
        format!("{:02x}{:02x}{:02x}", self.0, self.1, self.2)
    }
    pub fn css(self) -> String {
        format!("#{}", self.hex())
    }
    /// SELF moved toward OTHER by T (0..1).
    pub fn mix(self, other: Rgb, t: f64) -> Rgb {
        let m = |a: u8, b: u8| {
            (a as f64 + (b as f64 - a as f64) * t)
                .round()
                .clamp(0.0, 255.0) as u8
        };
        Rgb(m(self.0, other.0), m(self.1, other.1), m(self.2, other.2))
    }
    /// WCAG relative luminance.
    pub fn luminance(self) -> f64 {
        let ch = |c: u8| {
            let c = c as f64 / 255.0;
            if c <= 0.03928 {
                c / 12.92
            } else {
                ((c + 0.055) / 1.055).powf(2.4)
            }
        };
        0.2126 * ch(self.0) + 0.7152 * ch(self.1) + 0.0722 * ch(self.2)
    }
    pub fn contrast(self, other: Rgb) -> f64 {
        let (a, b) = (self.luminance(), other.luminance());
        (a.max(b) + 0.05) / (a.min(b) + 0.05)
    }
    /// Hue in degrees and HSL saturation (0..1).
    pub fn hue_sat(self) -> (f64, f64) {
        let (r, g, b) = (
            self.0 as f64 / 255.0,
            self.1 as f64 / 255.0,
            self.2 as f64 / 255.0,
        );
        let mx = r.max(g).max(b);
        let mn = r.min(g).min(b);
        let d = mx - mn;
        if d == 0.0 {
            return (0.0, 0.0);
        }
        let l = (mx + mn) / 2.0;
        let s = d / (1.0 - (2.0 * l - 1.0).abs());
        let h = if mx == r {
            60.0 * ((g - b) / d).rem_euclid(6.0)
        } else if mx == g {
            60.0 * ((b - r) / d + 2.0)
        } else {
            60.0 * ((r - g) / d + 4.0)
        };
        (h, s)
    }
}

const BLACK: Rgb = Rgb(0, 0, 0);
const WHITE: Rgb = Rgb(255, 255, 255);

/// Every colour the targets use, derived from the five theme colours (and
/// the optional overrides in appearance.toml).
#[derive(Clone, Debug)]
pub struct Palette {
    pub theme: String,
    pub dark: bool,
    pub bg: Rgb,
    pub fg: Rgb,
    pub muted: Rgb,
    pub border: Rgb,
    pub accent: Rgb,
    pub accent_fg: Rgb,
    pub surface: Rgb,
    pub view: Rgb,
    pub selected: Rgb,
    pub button: Rgb,
    pub hover: Rgb,
    pub active: Rgb,
    pub disabled: Rgb,
    pub link: Rgb,
    pub success: Rgb,
    pub warning: Rgb,
    pub error: Rgb,
}

impl Palette {
    pub fn from_colors(theme: &str, c: [Rgb; 5], over: &[(String, Rgb)]) -> Palette {
        let get = |k: &str| over.iter().find(|(n, _)| n == k).map(|(_, v)| *v);
        let bg = get("background").unwrap_or(c[0]);
        let fg = get("foreground").unwrap_or(c[1]);
        let muted = get("muted").unwrap_or(c[2]);
        let border = get("border").unwrap_or(c[3]);
        let focus = get("focus").unwrap_or(c[4]);
        let accent = get("accent").unwrap_or(focus);
        let dark = bg.luminance() < 0.35;
        // The text on the accent: whichever of the theme's own background and
        // foreground reads better, so it stays in the theme's family.
        let accent_fg = if accent.contrast(bg) >= accent.contrast(fg) {
            bg
        } else {
            fg
        };
        let accent_fg = if accent.contrast(accent_fg) < 3.0 {
            if accent.contrast(BLACK) > accent.contrast(WHITE) {
                BLACK
            } else {
                WHITE
            }
        } else {
            accent_fg
        };
        let surface = get("surface").unwrap_or(bg.mix(fg, 0.06));
        let view = if dark {
            bg.mix(BLACK, 0.18)
        } else {
            bg.mix(WHITE, 0.6)
        };
        let selected = get("selected").unwrap_or(bg.mix(accent, 0.35));
        let (success, warning, error) = if dark {
            (
                Rgb(0x8f, 0xbf, 0x7f),
                Rgb(0xd7, 0xb3, 0x6a),
                Rgb(0xd7, 0x7a, 0x7a),
            )
        } else {
            (
                Rgb(0x2e, 0x7d, 0x32),
                Rgb(0x9a, 0x67, 0x00),
                Rgb(0xb3, 0x26, 0x1e),
            )
        };
        // A link must read on the background: a grey accent (Noir) gets the
        // foreground's blue-free tint, a pale one is darkened on light themes.
        let mut link = accent.mix(fg, 0.25);
        if link.contrast(bg) < 4.5 {
            link = accent.mix(fg, 0.6);
        }
        Palette {
            theme: theme.to_string(),
            dark,
            bg,
            fg,
            muted,
            border,
            accent,
            accent_fg,
            surface,
            view,
            selected,
            button: bg.mix(fg, 0.09),
            hover: bg.mix(fg, 0.14),
            active: bg.mix(fg, 0.2),
            disabled: get("disabled").unwrap_or(fg.mix(bg, 0.5)),
            link,
            success: get("success").unwrap_or(success),
            warning: get("warning").unwrap_or(warning),
            error: get("error").unwrap_or(error),
        }
    }
}

// ── Where things are ─────────────────────────────────────────────────────────
pub struct Env {
    pub home: PathBuf,
    pub config: PathBuf,
    /// Root for system paths (tests): "" in real use.
    pub root: PathBuf,
    /// Start gsettings and sudo (off in tests).
    pub spawn: bool,
    /// The desktop session's D-Bus address for gsettings: this process's
    /// own, or found for a run without one (an update over SSH, see
    /// `session_bus`). None: gsettings waits for the session.
    pub bus: Option<String>,
}

impl Env {
    pub fn from_process() -> Env {
        let home = PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/".into()));
        let config = match std::env::var("XDG_CONFIG_HOME") {
            Ok(v) if v.starts_with('/') => PathBuf::from(v),
            _ => home.join(".config"),
        };
        // The installer's test root (tests set NIRUX_SYSTEM_ROOT).
        let root = PathBuf::from(std::env::var("NIRUX_SYSTEM_ROOT").unwrap_or_default());
        // gsettings and the browser helper change this user's desktop and the
        // computer's browser policy: never from a test, which runs with a
        // system root or a HOME of its own.
        // NIRUX_THEME_APPS_SPAWN=1 lets a test run its own fake gsettings and
        // sudo from PATH with a HOME of its own (never with a system root).
        let forced = std::env::var("NIRUX_THEME_APPS_SPAWN").as_deref() == Ok("1");
        let spawn = std::env::var_os("NIRUX_THEME_APPS_NO_SPAWN").is_none()
            && root.as_os_str().is_empty()
            && (forced || passwd_home().is_some_and(|h| h == home));
        // SAFETY: getuid has no failure mode.
        let uid = unsafe { libc::getuid() };
        let runtime = match std::env::var("NIRUX_THEME_APPS_RUNTIME")
            .or_else(|_| std::env::var("XDG_RUNTIME_DIR"))
        {
            Ok(v) if v.starts_with('/') => PathBuf::from(v),
            _ => PathBuf::from(format!("/run/user/{uid}")),
        };
        let proc_root = PathBuf::from(
            std::env::var("NIRUX_THEME_APPS_PROC").unwrap_or_else(|_| "/proc".into()),
        );
        let own = std::env::var("DBUS_SESSION_BUS_ADDRESS").ok();
        let bus = session_bus(own.as_deref(), &proc_root, &runtime, uid);
        Env {
            home,
            config,
            root,
            spawn,
            bus,
        }
    }
    fn sys(&self, path: &str) -> PathBuf {
        if self.root.as_os_str().is_empty() {
            PathBuf::from(path)
        } else {
            self.root.join(path.trim_start_matches('/'))
        }
    }
    fn short(&self, p: &Path) -> String {
        match p.strip_prefix(&self.home) {
            Ok(rest) => format!("~/{}", rest.display()),
            Err(_) => p.display().to_string(),
        }
    }
}

/// The session bus gsettings must talk to. The process's own address when it
/// has one (the theme hook in the session). Without one (`nirux update` over
/// SSH, a rollout) the bus of this user's running NIRUWM, read from its
/// environment, then the user bus socket in the runtime directory. Only a
/// process and a socket owned by UID count. None: no desktop session to
/// tell, so the colour scheme waits for the next login.
pub fn session_bus(
    own: Option<&str>,
    proc_root: &Path,
    runtime: &Path,
    uid: u32,
) -> Option<String> {
    use std::os::unix::fs::{FileTypeExt, MetadataExt};
    if let Some(a) = own.filter(|a| !a.is_empty() && !a.starts_with("disabled:")) {
        return Some(a.to_string());
    }
    if let Ok(dir) = fs::read_dir(proc_root) {
        for e in dir.flatten() {
            let name = e.file_name();
            if !name.to_string_lossy().bytes().all(|b| b.is_ascii_digit()) {
                continue;
            }
            let d = e.path();
            if fs::read_to_string(d.join("comm"))
                .ok()
                .as_deref()
                .map(str::trim)
                != Some("niruwm")
            {
                continue;
            }
            if fs::metadata(&d).map(|m| m.uid()).ok() != Some(uid) {
                continue;
            }
            let Ok(environ) = fs::read(d.join("environ")) else {
                continue;
            };
            let found = environ
                .split(|&b| b == 0)
                .filter_map(|v| v.strip_prefix(b"DBUS_SESSION_BUS_ADDRESS="))
                .map(|v| String::from_utf8_lossy(v).into_owned())
                .find(|v| !v.is_empty() && !v.starts_with("disabled:"));
            if found.is_some() {
                return found;
            }
        }
    }
    let sock = runtime.join("bus");
    match fs::metadata(&sock) {
        Ok(m) if m.file_type().is_socket() && m.uid() == uid => {
            Some(format!("unix:path={}", sock.display()))
        }
        _ => None,
    }
}

/// This user's home directory from the password database.
fn passwd_home() -> Option<PathBuf> {
    use std::ffi::CStr;
    use std::os::unix::ffi::OsStrExt;
    // SAFETY: getpwuid returns a pointer into static storage or null; the
    // directory string is copied before any other call can reuse it.
    unsafe {
        let pw = libc::getpwuid(libc::getuid());
        if pw.is_null() || (*pw).pw_dir.is_null() {
            return None;
        }
        let dir = CStr::from_ptr((*pw).pw_dir);
        Some(PathBuf::from(std::ffi::OsStr::from_bytes(dir.to_bytes())))
    }
}

fn read_toml_at(path: &Path) -> Option<Toml> {
    let bytes = fs::read(path).ok()?;
    Some(parse_toml(&String::from_utf8_lossy(&bytes)))
}

/// The configured theme name, the way the theme hook validates it.
pub fn configured_theme(env: &Env) -> String {
    let name = read_toml_at(&env.config.join("niruwm/config.toml"))
        .and_then(|t| key(section(&t, ""), "theme").map(Value::py_str))
        .unwrap_or_default();
    clean_theme(&name)
}

fn clean_theme(name: &str) -> String {
    if name.is_empty()
        || !name
            .chars()
            .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
    {
        "niru-noir".into()
    } else {
        name.to_string()
    }
}

fn colors_from_table(t: &Toml) -> Option<[Rgb; 5]> {
    let top = section(t, "");
    let c = |k: &str| key(top, k).and_then(|v| Rgb::parse(&v.py_str()));
    Some([
        c("background")?,
        c("foreground")?,
        c("muted")?,
        c("border")?,
        c("focus")?,
    ])
}

fn colors_from_niructl(theme: &str) -> Option<[Rgb; 5]> {
    let out = Command::new("niructl")
        .args(["theme-catalog", "--json"])
        .stdin(Stdio::null())
        .stderr(Stdio::null())
        .output()
        .ok()?;
    let v = parse_json(&String::from_utf8_lossy(&out.stdout))?;
    let Some(Value::List(themes)) = v.get("themes") else {
        return None;
    };
    let t = themes
        .iter()
        .find(|t| t.get("id").map(Value::py_str).as_deref() == Some(theme))?;
    let colors = t.get("colors")?;
    let c = |k: &str| colors.get(k).and_then(|v| Rgb::parse(&v.py_str()));
    Some([
        c("background")?,
        c("foreground")?,
        c("muted")?,
        c("border")?,
        c("focus")?,
    ])
}

/// The palette of THEME: the user's theme file first (it may override a
/// built-in), then the built-in table, then niructl, then Noir.
pub fn palette(env: &Env, theme: &str) -> Palette {
    let theme = clean_theme(theme);
    let user = read_toml_at(&env.config.join(format!("niruwm/themes/{theme}.toml")))
        .and_then(|t| colors_from_table(&t));
    let builtin = || {
        BUILTIN.iter().find(|(n, _)| *n == theme).map(|(_, c)| {
            let p = |s: &str| Rgb::parse(s).unwrap();
            [p(c[0]), p(c[1]), p(c[2]), p(c[3]), p(c[4])]
        })
    };
    let colors = user
        .or_else(builtin)
        .or_else(|| colors_from_niructl(&theme))
        .unwrap_or_else(|| {
            let c = BUILTIN[0].1;
            let p = |s: &str| Rgb::parse(s).unwrap();
            [p(c[0]), p(c[1]), p(c[2]), p(c[3]), p(c[4])]
        });
    // appearance.toml [colors] overrides every component (schema 1).
    let mut over = Vec::new();
    if let Some(app) = read_toml_at(&env.config.join("niruwm/appearance.toml")) {
        if key(section(&app, ""), "schema")
            .map(Value::py_str)
            .as_deref()
            == Some("1")
        {
            if let Some(sec) = section(&app, "colors") {
                for (k, v) in sec {
                    if let Some(c) = Rgb::parse(&v.py_str()) {
                        over.push((k.clone(), c));
                    }
                }
            }
        }
    }
    Palette::from_colors(&theme, colors, &over)
}

/// Which targets are on: ~/.config/nirux/theme-apps.toml, every one on by
/// default. A value other than false keeps the target on.
pub fn enabled(env: &Env) -> Vec<(&'static str, bool)> {
    let cfg = read_toml_at(&env.config.join("nirux/theme-apps.toml"));
    TARGETS
        .iter()
        .map(|t| {
            let on = cfg
                .as_ref()
                .and_then(|c| key(section(c, ""), t).cloned())
                .map(|v| !matches!(v, Value::Bool(false)))
                .unwrap_or(true);
            (*t, on)
        })
        .collect()
}

// ── Managed files ────────────────────────────────────────────────────────────
#[derive(Debug, PartialEq)]
pub enum Owner {
    Missing,
    Managed,
    User,
}

/// Whose PATH is: NIRUX's when MARK is in its first three lines. A symbolic
/// link is always the user's (it is never followed or replaced).
pub fn owner(path: &Path) -> Owner {
    match fs::symlink_metadata(path) {
        Err(_) => Owner::Missing,
        Ok(m) if !m.is_file() => Owner::User,
        Ok(_) => {
            let head = fs::read(path).unwrap_or_default();
            let head = String::from_utf8_lossy(&head[..head.len().min(512)]).to_string();
            if head.lines().take(3).any(|l| l.contains(MARK)) {
                Owner::Managed
            } else {
                Owner::User
            }
        }
    }
}

#[derive(Debug, PartialEq)]
pub enum Wrote {
    Written,
    Unchanged,
    UserFile,
    Stale,
    Failed(String),
}

fn write_file(path: &Path, data: &str) -> std::io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let tmp = path.with_file_name(format!(
        ".{}.nirux.{}",
        path.file_name().and_then(|n| n.to_str()).unwrap_or("file"),
        std::process::id()
    ));
    let mut f = fs::OpenOptions::new()
        .write(true)
        .create(true)
        .truncate(true)
        .mode(0o644)
        .open(&tmp)?;
    f.write_all(data.as_bytes())?;
    drop(f);
    fs::rename(&tmp, path).inspect_err(|_| {
        let _ = fs::remove_file(&tmp);
    })
}

/// Write DATA (which carries MARK) to PATH unless PATH is the user's.
pub fn write_managed(path: &Path, data: &str) -> Wrote {
    match owner(path) {
        Owner::User => return Wrote::UserFile,
        Owner::Managed => {
            if fs::read_to_string(path)
                .map(|old| old == data)
                .unwrap_or(false)
            {
                return Wrote::Unchanged;
            }
        }
        Owner::Missing => {}
    }
    match write_file(path, data) {
        Ok(()) => Wrote::Written,
        Err(e) => Wrote::Failed(format!("{}: {e}", path.display())),
    }
}

/// Remove PATH when it is NIRUX's.
pub fn remove_managed(path: &Path) -> bool {
    owner(path) == Owner::Managed && fs::remove_file(path).is_ok()
}

/// Set KEY=VALUE in [SECTION] of an ini/keyfile, keeping every other line.
/// Returns the new text, or None when nothing changes.
pub fn ini_set(text: &str, sect: &str, k: &str, value: &str) -> Option<String> {
    let mut out: Vec<String> = Vec::new();
    let mut in_sect = false;
    let mut seen_sect = false;
    let mut done = false;
    let want = format!("{k}={value}");
    for line in text.lines() {
        let t = line.trim();
        if t.starts_with('[') && t.ends_with(']') {
            if in_sect && !done {
                out.push(want.clone());
                done = true;
            }
            in_sect = &t[1..t.len() - 1] == sect;
            seen_sect |= in_sect;
        } else if in_sect && !done {
            if let Some((name, old)) = t.split_once('=') {
                if name.trim() == k {
                    if old.trim() == value {
                        return None;
                    }
                    out.push(want.clone());
                    done = true;
                    continue;
                }
            }
        }
        out.push(line.to_string());
    }
    if !done {
        if !seen_sect {
            out.push(format!("[{sect}]"));
        }
        out.push(want);
    }
    let mut s = out.join("\n");
    s.push('\n');
    Some(s)
}

fn ini_get(text: &str, sect: &str, k: &str) -> Option<String> {
    let mut in_sect = false;
    for line in text.lines() {
        let t = line.trim();
        if t.starts_with('[') && t.ends_with(']') {
            in_sect = &t[1..t.len() - 1] == sect;
        } else if in_sect {
            if let Some((name, v)) = t.split_once('=') {
                if name.trim() == k {
                    return Some(v.trim().to_string());
                }
            }
        }
    }
    None
}

/// The dark preference in a GTK settings.ini. Only two keys are touched:
/// gtk-application-prefer-dark-theme, and gtk-theme-name when it names
/// Adwaita (Adwaita-dark would keep a light theme dark). Another theme name
/// is the user's choice and stays.
fn gtk_settings(path: &Path, dark: bool) -> Wrote {
    if fs::symlink_metadata(path)
        .map(|m| !m.is_file())
        .unwrap_or(false)
    {
        return Wrote::UserFile;
    }
    let old = fs::read_to_string(path).unwrap_or_default();
    let mut text = old.clone();
    if let Some(t) = ini_set(
        &text,
        "Settings",
        "gtk-application-prefer-dark-theme",
        if dark { "1" } else { "0" },
    ) {
        text = t;
    }
    if matches!(
        ini_get(&text, "Settings", "gtk-theme-name").as_deref(),
        Some("Adwaita-dark")
    ) {
        if let Some(t) = ini_set(&text, "Settings", "gtk-theme-name", "Adwaita") {
            text = t;
        }
    }
    if text == old {
        return Wrote::Unchanged;
    }
    match write_file(path, &text) {
        Ok(()) => Wrote::Written,
        Err(e) => Wrote::Failed(format!("{}: {e}", path.display())),
    }
}

// ── Generated files ──────────────────────────────────────────────────────────
fn header(comment: &str, end: &str, p: &Palette, what: &str) -> String {
    format!(
        "{comment} {MARK}: NIRU theme {} for {what}.{end}\n{comment} Rewritten on every theme change. Remove the first line to keep your own edits{end}\n{comment} (NIRUX then leaves the file alone), or turn it off in ~/.config/nirux/theme-apps.toml.{end}\n",
        p.theme
    )
}

pub fn gtk3_css(p: &Palette) -> String {
    let c = |r: Rgb| r.css();
    let mut s = header("/*", " */", p, "GTK 3 applications");
    s.push_str(&format!(
        "@define-color theme_bg_color {bg};\n@define-color theme_fg_color {fg};\n\
@define-color theme_base_color {view};\n@define-color theme_text_color {fg};\n\
@define-color theme_selected_bg_color {acc};\n@define-color theme_selected_fg_color {accfg};\n\
@define-color theme_unfocused_bg_color {bg};\n@define-color theme_unfocused_fg_color {fg};\n\
@define-color theme_unfocused_base_color {view};\n@define-color theme_unfocused_text_color {fg};\n\
@define-color theme_unfocused_selected_bg_color {sel};\n@define-color theme_unfocused_selected_fg_color {fg};\n\
@define-color insensitive_bg_color {bg};\n@define-color insensitive_fg_color {dis};\n\
@define-color insensitive_base_color {view};\n@define-color borders {bd};\n@define-color unfocused_borders {bd};\n\
@define-color warning_color {warn};\n@define-color error_color {err};\n@define-color success_color {ok};\n\
@define-color content_view_bg {view};\n\n",
        bg = c(p.bg), fg = c(p.fg), view = c(p.view), acc = c(p.accent), accfg = c(p.accent_fg),
        sel = c(p.selected), dis = c(p.disabled), bd = c(p.border), warn = c(p.warning),
        err = c(p.error), ok = c(p.success),
    ));
    s.push_str(&format!(
        "window, .background, dialog, messagedialog, assistant {{ background-color: {bg}; color: {fg}; }}
headerbar, .titlebar, toolbar, .toolbar, menubar, .menubar, actionbar, searchbar, .inline-toolbar,
notebook > header, .sidebar, stacksidebar, placessidebar, paned > separator {{
  background-color: {surface}; background-image: none; color: {fg}; border-color: {bd}; }}
headerbar:backdrop, .titlebar:backdrop {{ background-color: {bg}; color: {muted}; }}
.view, iconview, textview text, treeview.view, list, row, scrolledwindow > viewport, .sidebar list,
placessidebar list, stacksidebar list {{ background-color: {view}; color: {fg}; }}
treeview.view header button {{ background-color: {surface}; background-image: none; color: {muted}; border-color: {bd}; }}
entry, spinbutton:not(.vertical), textview, combobox entry {{
  background-color: {view}; background-image: none; color: {fg}; border-color: {bd}; box-shadow: none; }}
entry:focus, spinbutton:focus {{ border-color: {acc}; box-shadow: inset 0 0 0 1px {acc}; }}
button {{ background-color: {button}; background-image: none; color: {fg}; border-color: {bd};
  box-shadow: none; text-shadow: none; -gtk-icon-shadow: none; }}
button:hover {{ background-color: {hover}; background-image: none; }}
button:active, button:checked {{ background-color: {active}; background-image: none; }}
button:disabled, entry:disabled {{ background-color: {bg}; background-image: none; color: {dis}; }}
button.flat, headerbar button.titlebutton, .titlebar button.titlebutton {{ background-color: transparent; border-color: transparent; }}
button.flat:hover, headerbar button.titlebutton:hover {{ background-color: {hover}; }}
button.suggested-action {{ background-color: {acc}; color: {accfg}; border-color: {acc}; }}
button.destructive-action {{ background-color: {err}; color: {bg}; border-color: {err}; }}
*:selected, *:selected:focus, .view:selected, row:selected, treeview.view:selected, iconview:selected,
flowbox flowboxchild:selected, textview text selection, entry selection, label selection, calendar:selected {{
  background-color: {acc}; color: {accfg}; }}
menu, .menu, .context-menu, popover, popover.background, .csd popover.background, combobox window menu,
tooltip.background, tooltip {{ background-color: {surface}; background-image: none; color: {fg}; border-color: {bd}; }}
tooltip * {{ background-color: transparent; color: {fg}; }}
menu menuitem:hover, .menu menuitem:hover, popover modelbutton:hover, row:hover:not(:selected) {{ background-color: {selected}; color: {fg}; }}
notebook > stack:not(:only-child) {{ background-color: {view}; }}
notebook > header tab:checked {{ color: {fg}; box-shadow: inset 0 -3px {acc}; }}
notebook > header tab {{ color: {muted}; }}
check:checked, radio:checked, check:indeterminate, radio:indeterminate {{
  background-color: {acc}; background-image: none; color: {accfg}; border-color: {acc}; }}
check, radio {{ background-color: {view}; background-image: none; border-color: {muted}; }}
switch {{ background-color: {button}; background-image: none; border-color: {bd}; }}
switch:checked {{ background-color: {acc}; border-color: {acc}; }}
switch slider {{ background-color: {fg}; background-image: none; border-color: {bd}; }}
scale trough, progressbar trough, levelbar trough {{ background-color: {bd}; background-image: none; border-color: {bd}; }}
scale highlight, progressbar progress, levelbar block.filled {{ background-color: {acc}; background-image: none; border-color: {acc}; }}
scale slider {{ background-color: {fg}; background-image: none; border-color: {bd}; }}
scrollbar {{ background-color: transparent; border-color: transparent; }}
scrollbar slider {{ background-color: {muted}; }}
scrollbar slider:hover {{ background-color: {fg}; }}
separator {{ background-color: {bd}; }}
frame > border, .frame {{ border-color: {bd}; }}
*:link, link, button.link, button:link > label, button:visited > label, *:link > label {{ color: {link}; }}
*:visited {{ color: {muted}; }}
.dim-label, label.dim-label {{ color: {muted}; }}
",
        bg = c(p.bg), fg = c(p.fg), surface = c(p.surface), bd = c(p.border), muted = c(p.muted),
        view = c(p.view), acc = c(p.accent), accfg = c(p.accent_fg), button = c(p.button),
        hover = c(p.hover), active = c(p.active), dis = c(p.disabled), err = c(p.error),
        selected = c(p.selected), link = c(p.link),
    ));
    s
}

pub fn gtk4_css(p: &Palette) -> String {
    let c = |r: Rgb| r.css();
    let mut s = header("/*", " */", p, "GTK 4 and libadwaita applications");
    // libadwaita 1.6 and newer: CSS variables.
    let vars: Vec<(&str, Rgb)> = vec![
        ("accent-bg-color", p.accent),
        ("accent-fg-color", p.accent_fg),
        ("accent-color", p.link),
        ("destructive-bg-color", p.error),
        ("destructive-fg-color", p.bg),
        ("destructive-color", p.error),
        ("success-bg-color", p.success),
        ("success-fg-color", p.bg),
        ("success-color", p.success),
        ("warning-bg-color", p.warning),
        ("warning-fg-color", p.bg),
        ("warning-color", p.warning),
        ("error-bg-color", p.error),
        ("error-fg-color", p.bg),
        ("error-color", p.error),
        ("window-bg-color", p.bg),
        ("window-fg-color", p.fg),
        ("view-bg-color", p.view),
        ("view-fg-color", p.fg),
        ("headerbar-bg-color", p.surface),
        ("headerbar-fg-color", p.fg),
        ("headerbar-border-color", p.border),
        ("headerbar-backdrop-color", p.bg),
        ("sidebar-bg-color", p.surface),
        ("sidebar-fg-color", p.fg),
        ("sidebar-backdrop-color", p.bg),
        ("sidebar-border-color", p.border),
        ("secondary-sidebar-bg-color", p.bg),
        ("secondary-sidebar-fg-color", p.fg),
        ("secondary-sidebar-backdrop-color", p.bg),
        ("secondary-sidebar-border-color", p.border),
        ("card-bg-color", p.surface),
        ("card-fg-color", p.fg),
        ("dialog-bg-color", p.surface),
        ("dialog-fg-color", p.fg),
        ("popover-bg-color", p.surface),
        ("popover-fg-color", p.fg),
        ("thumbnail-bg-color", p.surface),
        ("thumbnail-fg-color", p.fg),
    ];
    s.push_str(":root {\n");
    for (n, v) in &vars {
        s.push_str(&format!("  --{n}: {};\n", c(*v)));
    }
    s.push_str(
        "}\n\n/* libadwaita before 1.6 and GTK 4 applications that use the named colours. */\n",
    );
    for (n, v) in &vars {
        s.push_str(&format!(
            "@define-color {} {};\n",
            n.replace('-', "_"),
            c(*v)
        ));
    }
    s
}

/// The 21 palette roles qt5ct reads, in QPalette order; qt6ct reads a 22nd,
/// Accent.
fn qt_roles(p: &Palette, state: &str, accent: bool) -> String {
    let (text, hl, hl_text) = match state {
        "disabled" => (
            p.disabled,
            p.accent.mix(p.bg, 0.5),
            p.accent_fg.mix(p.bg, 0.3),
        ),
        "inactive" => (p.fg, p.selected, p.fg),
        _ => (p.fg, p.accent, p.accent_fg),
    };
    let shadow = if p.dark { BLACK } else { p.fg.mix(BLACK, 0.5) };
    let bright = if p.dark { WHITE } else { BLACK };
    let mut roles = vec![
        text,                     // WindowText
        p.button,                 // Button
        p.button.mix(p.fg, 0.25), // Light
        p.button.mix(p.fg, 0.12), // Midlight
        p.bg.mix(BLACK, 0.4),     // Dark
        p.button.mix(p.bg, 0.5),  // Mid
        text,                     // Text
        bright,                   // BrightText
        text,                     // ButtonText
        p.view,                   // Base
        p.bg,                     // Window
        shadow,                   // Shadow
        hl,                       // Highlight
        hl_text,                  // HighlightedText
        p.link,                   // Link
        p.link.mix(p.muted, 0.5), // LinkVisited
        p.view.mix(p.fg, 0.04),   // AlternateBase
        BLACK,                    // NoRole
        p.surface,                // ToolTipBase
        p.fg,                     // ToolTipText
        p.muted,                  // PlaceholderText
    ];
    if accent {
        roles.push(if state == "disabled" { hl } else { p.accent });
    }
    roles
        .iter()
        .map(|r| format!("#ff{}", r.hex()))
        .collect::<Vec<_>>()
        .join(", ")
}

pub fn qt_colors(p: &Palette, accent: bool) -> String {
    let mut s = header(
        ";",
        "",
        p,
        if accent {
            "qt6ct (Qt 6)"
        } else {
            "qt5ct (Qt 5)"
        },
    );
    s.push_str("[ColorScheme]\n");
    for state in ["active", "disabled", "inactive"] {
        s.push_str(&format!("{state}_colors={}\n", qt_roles(p, state, accent)));
    }
    s
}

pub fn qt_conf(p: &Palette, scheme: &Path, icons: Option<&str>, which: &str) -> String {
    let mut s = header(";", "", p, which);
    s.push_str("; Saving in the qt5ct or qt6ct window rewrites this file without these lines:\n");
    s.push_str("; it is then yours, and NIRUX only keeps the colour scheme up to date.\n");
    s.push_str("[Appearance]\n");
    s.push_str(&format!(
        "color_scheme_path={}\ncustom_palette=true\n",
        scheme.display()
    ));
    if let Some(i) = icons {
        s.push_str(&format!("icon_theme={i}\n"));
    }
    s.push_str("standard_dialogs=default\nstyle=Fusion\n");
    s
}

pub fn btop_theme(p: &Palette) -> String {
    let c = |r: Rgb| format!("\"{}\"", r.css());
    let mut s = header("#", "", p, "btop");
    let rows: Vec<(&str, String)> = vec![
        // Empty: the terminal's own background, which the theme hook sets.
        ("main_bg", "\"\"".into()),
        ("main_fg", c(p.fg)),
        ("title", c(p.fg)),
        ("hi_fg", c(p.link)),
        ("selected_bg", c(p.selected)),
        ("selected_fg", c(p.fg)),
        ("inactive_fg", c(p.muted.mix(p.bg, 0.35))),
        ("graph_text", c(p.muted)),
        ("meter_bg", c(p.border)),
        ("proc_misc", c(p.link)),
        ("cpu_box", c(p.border)),
        ("mem_box", c(p.border)),
        ("net_box", c(p.border)),
        ("proc_box", c(p.border)),
        ("div_line", c(p.border)),
        ("temp_start", c(p.success)),
        ("temp_mid", c(p.warning)),
        ("temp_end", c(p.error)),
        ("cpu_start", c(p.success)),
        ("cpu_mid", c(p.warning)),
        ("cpu_end", c(p.error)),
        ("free_start", c(p.success.mix(p.bg, 0.4))),
        ("free_mid", c(p.success.mix(p.bg, 0.2))),
        ("free_end", c(p.success)),
        ("cached_start", c(p.link.mix(p.bg, 0.4))),
        ("cached_mid", c(p.link.mix(p.bg, 0.2))),
        ("cached_end", c(p.link)),
        ("available_start", c(p.warning.mix(p.bg, 0.4))),
        ("available_mid", c(p.warning.mix(p.bg, 0.2))),
        ("available_end", c(p.warning)),
        ("used_start", c(p.error.mix(p.bg, 0.4))),
        ("used_mid", c(p.error.mix(p.bg, 0.2))),
        ("used_end", c(p.error)),
        ("download_start", c(p.link.mix(p.bg, 0.5))),
        ("download_mid", c(p.link.mix(p.bg, 0.25))),
        ("download_end", c(p.link)),
        ("upload_start", c(p.accent.mix(p.bg, 0.5))),
        ("upload_mid", c(p.accent.mix(p.bg, 0.25))),
        ("upload_end", c(p.accent)),
        ("process_start", c(p.success)),
        ("process_mid", c(p.warning)),
        ("process_end", c(p.error)),
    ];
    for (k, v) in rows {
        s.push_str(&format!("theme[{k}]={v}\n"));
    }
    s
}

/// The GNOME accent name nearest to C: what libadwaita 1.6+ takes from the
/// portal. Greys (Noir, The Norns) are slate.
pub fn gnome_accent(c: Rgb) -> &'static str {
    let (h, s) = c.hue_sat();
    if s < 0.18 {
        return "slate";
    }
    const NAMED: &[(&str, f64)] = &[
        ("red", 353.0),
        ("orange", 23.0),
        ("yellow", 41.0),
        ("green", 131.0),
        ("teal", 189.0),
        ("blue", 214.0),
        ("purple", 285.0),
        ("pink", 331.0),
    ];
    let dist = |a: f64| {
        let d = (h - a).abs() % 360.0;
        d.min(360.0 - d)
    };
    NAMED
        .iter()
        .min_by(|a, b| dist(a.1).partial_cmp(&dist(b.1)).unwrap())
        .map(|(n, _)| *n)
        .unwrap()
}

fn browser_json(p: &Palette) -> String {
    format!("{{\n  \"BrowserThemeColor\": \"{}\"\n}}\n", p.accent.css())
}

// ── Targets ──────────────────────────────────────────────────────────────────
pub struct Report {
    pub target: &'static str,
    pub state: String,
    pub detail: String,
}

fn say(rep: &mut Vec<Report>, target: &'static str, state: &str, detail: String) {
    rep.push(Report {
        target,
        state: state.into(),
        detail,
    });
}

fn wrote_word(w: &Wrote) -> &'static str {
    match w {
        Wrote::Written => "updated",
        Wrote::Unchanged => "managed",
        Wrote::UserFile => "not managed (user file)",
        Wrote::Stale => "not up to date (nirux theme-apps apply)",
        Wrote::Failed(_) => "failed",
    }
}

fn file_report(env: &Env, rep: &mut Vec<Report>, target: &'static str, path: &Path, w: Wrote) {
    let detail = match &w {
        Wrote::Failed(e) => e.clone(),
        _ => env.short(path),
    };
    say(rep, target, wrote_word(&w), detail);
}

fn has(program: &str) -> bool {
    crate::proc::which(program).is_some()
}

/// Start a program detached: the hook does not wait for it.
fn detach(env: &Env, program: &str, args: &[&str]) {
    detach_env(env, program, args, &[]);
}

fn detach_env(env: &Env, program: &str, args: &[&str], vars: &[(&str, &str)]) {
    if !env.spawn {
        return;
    }
    let _ = Command::new(program)
        .args(args)
        .envs(vars.iter().copied())
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn();
}

fn gsettings_apply(env: &Env, p: &Palette, rep: &mut Vec<Report>, check_only: bool) {
    let scheme = if p.dark {
        "prefer-dark"
    } else {
        "prefer-light"
    };
    let accent = gnome_accent(p.accent);
    if !has("gsettings") {
        say(
            rep,
            "gtk4",
            "partly",
            "gsettings missing: no desktop colour scheme for libadwaita".into(),
        );
        return;
    }
    // Only on a change: a colour scheme chosen by hand in between stays
    // until the next theme change. The stamp records what was handed to the
    // session; without a session bus (an update over SSH) nothing is run and
    // no stamp written, so the theme hook at the next login applies it.
    let stamp = env.config.join("nirux/theme/apps-gsettings");
    let want = format!("{scheme} {accent}\n");
    let applied = || fs::read_to_string(&stamp).ok().as_deref() == Some(want.as_str());
    if !check_only && !applied() {
        let script = format!(
            "gsettings set org.gnome.desktop.interface color-scheme {scheme} && \
             {{ gsettings range org.gnome.desktop.interface accent-color >/dev/null 2>&1 && \
             gsettings set org.gnome.desktop.interface accent-color {accent} || :; }}"
        );
        if !env.spawn {
            let _ = write_file(&stamp, &want);
        } else if let Some(bus) = &env.bus {
            detach_env(
                env,
                "sh",
                &["-c", &script],
                &[("DBUS_SESSION_BUS_ADDRESS", bus.as_str())],
            );
            let _ = write_file(&stamp, &want);
        }
    }
    let what = format!("color-scheme {scheme}, accent-color {accent} (gsettings)");
    if applied() {
        say(rep, "gtk4", "managed", what);
    } else {
        say(
            rep,
            "gtk4",
            "pending",
            format!("{what} at the next login (no desktop session now)"),
        );
    }
}

fn browser_target(env: &Env, p: Option<&Palette>, rep: &mut Vec<Report>, check_only: bool) {
    let policy = env.sys(BROWSER_POLICY);
    let helper = env.sys(BROWSER_HELPER);
    let browser = ["helium", "chromium", "chromium-browser"]
        .iter()
        .any(|b| has(b))
        || env.home.join(".local/bin/helium").exists();
    let current = fs::read_to_string(&policy).ok();
    let Some(p) = p else {
        // Off: take NIRUX's policy away again.
        if current.is_some() && !check_only {
            detach(env, "sudo", &["-n", &helper.to_string_lossy(), "clear"]);
        }
        say(rep, "browser", "off", "theme-apps.toml".into());
        return;
    };
    if !browser {
        say(
            rep,
            "browser",
            "skipped",
            "no Helium or Chromium here".into(),
        );
        return;
    }
    let want = browser_json(p);
    if current.as_deref() == Some(want.as_str()) {
        say(
            rep,
            "browser",
            "managed",
            format!(
                "BrowserThemeColor {} ({})",
                p.accent.css(),
                policy.display()
            ),
        );
        return;
    }
    if !helper.exists() {
        say(
            rep,
            "browser",
            "waiting",
            "the browser helper arrives with the next nirux update".into(),
        );
        return;
    }
    if !check_only {
        detach(
            env,
            "sudo",
            &["-n", &helper.to_string_lossy(), "set", &p.accent.hex()],
        );
    }
    say(
        rep,
        "browser",
        if check_only { "stale" } else { "updated" },
        format!(
            "BrowserThemeColor {} (Helium applies it within seconds or at its next start)",
            p.accent.css()
        ),
    );
}

fn btop_target(env: &Env, p: &Palette, rep: &mut Vec<Report>, check_only: bool) {
    let dir = env.config.join("btop");
    let theme = dir.join("themes/nirux.theme");
    let w = if check_only {
        check(&theme, &btop_theme(p))
    } else {
        write_managed(&theme, &btop_theme(p))
    };
    file_report(env, rep, "btop", &theme, w);
    // Select it only where btop.conf names no theme of the user's own.
    let conf = dir.join("btop.conf");
    let text = fs::read_to_string(&conf).unwrap_or_default();
    let mut lines: Vec<String> = text.lines().map(str::to_string).collect();
    let pos = lines
        .iter()
        .position(|l| l.trim_start().starts_with("color_theme"));
    let chosen = pos
        .and_then(|i| lines[i].split_once('='))
        .map(|(_, v)| v.trim().trim_matches('"').to_string())
        .unwrap_or_default();
    let ours = matches!(chosen.as_str(), "" | "Default" | "default" | "nirux")
        || chosen.ends_with("/nirux.theme");
    if !ours {
        say(
            rep,
            "btop",
            "not managed (user file)",
            format!("btop.conf uses the theme {chosen}"),
        );
        return;
    }
    if chosen != "nirux" && !check_only && owner(&theme) == Owner::Managed {
        let line = "color_theme = \"nirux\"".to_string();
        match pos {
            Some(i) => lines[i] = line,
            None => lines.push(line),
        }
        let mut out = lines.join("\n");
        out.push('\n');
        if let Err(e) = write_file(&conf, &out) {
            say(rep, "btop", "failed", format!("{}: {e}", conf.display()));
        }
    }
    // btop has no reload signal (SIGUSR2 ends it): the theme shows at its
    // next start.
}

fn check(path: &Path, data: &str) -> Wrote {
    match owner(path) {
        Owner::User => Wrote::UserFile,
        Owner::Managed if fs::read_to_string(path).map(|o| o == data).unwrap_or(false) => {
            Wrote::Unchanged
        }
        Owner::Managed | Owner::Missing => Wrote::Stale,
    }
}

fn icon_theme(env: &Env) -> Option<String> {
    let text = fs::read_to_string(env.config.join("gtk-3.0/settings.ini")).ok()?;
    ini_get(&text, "Settings", "gtk-icon-theme-name").filter(|v| !v.is_empty())
}

fn qt_target(env: &Env, p: &Palette, rep: &mut Vec<Report>, check_only: bool) {
    let mut any = false;
    for (tool, accent) in [("qt5ct", false), ("qt6ct", true)] {
        let dir = env.config.join(tool);
        let scheme = dir.join("colors/nirux.conf");
        let conf = dir.join(format!("{tool}.conf"));
        let colors = qt_colors(p, accent);
        let data = qt_conf(p, &scheme, icon_theme(env).as_deref(), tool);
        let installed = has(tool);
        any |= installed;
        let w = if check_only {
            check(&scheme, &colors)
        } else {
            write_managed(&scheme, &colors)
        };
        file_report(env, rep, "qt", &scheme, w);
        let w = if check_only {
            check(&conf, &data)
        } else {
            write_managed(&conf, &data)
        };
        if w == Wrote::UserFile {
            // A qt5ct.conf of the user's own still follows the theme when it
            // points at NIRUX's colour scheme.
            let follows = fs::read_to_string(&conf)
                .map(|t| t.contains(&*scheme.to_string_lossy()))
                .unwrap_or(false);
            let note = if follows {
                "uses the NIRUX colours"
            } else {
                "colour scheme not selected"
            };
            say(
                rep,
                "qt",
                "not managed (user file)",
                format!("{} ({note})", env.short(&conf)),
            );
        } else {
            file_report(env, rep, "qt", &conf, w);
        }
        if !installed {
            say(
                rep,
                "qt",
                "partly",
                format!(
                    "{tool} is not installed: Qt {} programs keep their own look",
                    if accent { 6 } else { 5 }
                ),
            );
        }
    }
    if !any {
        return;
    }
    match std::env::var("QT_QPA_PLATFORMTHEME").ok().as_deref() {
        Some("qt5ct") | Some("qt6ct") | None => {}
        Some(other) => say(
            rep,
            "qt",
            "partly",
            format!("QT_QPA_PLATFORMTHEME is {other}, so Qt programs ignore qt5ct/qt6ct"),
        ),
    }
}

fn gtk_targets(
    env: &Env,
    p: &Palette,
    on3: bool,
    on4: bool,
    rep: &mut Vec<Report>,
    check_only: bool,
) {
    for (target, on, dir, css) in [
        ("gtk3", on3, "gtk-3.0", gtk3_css(p)),
        ("gtk4", on4, "gtk-4.0", gtk4_css(p)),
    ] {
        let path = env.config.join(dir).join("gtk.css");
        if !on {
            if !check_only {
                remove_managed(&path);
            }
            say(rep, target, "off", "theme-apps.toml".into());
            continue;
        }
        let w = if check_only {
            check(&path, &css)
        } else {
            write_managed(&path, &css)
        };
        file_report(env, rep, target, &path, w);
        let ini = env.config.join(dir).join("settings.ini");
        if !check_only {
            if let Wrote::Failed(e) = gtk_settings(&ini, p.dark) {
                say(rep, target, "failed", e);
            }
        }
    }
    // The session leaves GTK_THEME unset when NIRUX keeps GTK in step, so the
    // dark preference above decides (niruwm-session reads this file).
    let env_file = env.config.join("nirux/theme/apps.env");
    if !check_only {
        let data = format!(
            "# {MARK}: read by niruwm-session at login.\nNIRUX_THEME_APPS_GTK={}\n",
            if on3 || on4 { 1 } else { 0 }
        );
        let _ = write_managed(&env_file, &data);
    }
}

/// Apply (or, with CHECK_ONLY, only report) every target for THEME.
pub fn run(env: &Env, theme: &str, check_only: bool) -> Vec<Report> {
    let p = palette(env, theme);
    let on = enabled(env);
    let is = |t: &str| on.iter().any(|(n, v)| *n == t && *v);
    let mut rep = Vec::new();
    gtk_targets(env, &p, is("gtk3"), is("gtk4"), &mut rep, check_only);
    if is("gtk4") {
        gsettings_apply(env, &p, &mut rep, check_only);
    }
    if is("qt") {
        qt_target(env, &p, &mut rep, check_only);
    } else {
        for tool in ["qt5ct", "qt6ct"] {
            let dir = env.config.join(tool);
            if !check_only {
                remove_managed(&dir.join(format!("{tool}.conf")));
                remove_managed(&dir.join("colors/nirux.conf"));
            }
        }
        say(&mut rep, "qt", "off", "theme-apps.toml".into());
    }
    browser_target(
        env,
        if is("browser") { Some(&p) } else { None },
        &mut rep,
        check_only,
    );
    if is("btop") {
        btop_target(env, &p, &mut rep, check_only);
    } else {
        if !check_only {
            remove_managed(&env.config.join("btop/themes/nirux.theme"));
        }
        say(&mut rep, "btop", "off", "theme-apps.toml".into());
    }
    rep
}

/// Remove every file NIRUX generated (uninstall). User files stay.
pub fn remove_all(env: &Env) {
    for rel in [
        "gtk-3.0/gtk.css",
        "gtk-4.0/gtk.css",
        "qt5ct/qt5ct.conf",
        "qt5ct/colors/nirux.conf",
        "qt6ct/qt6ct.conf",
        "qt6ct/colors/nirux.conf",
        "btop/themes/nirux.theme",
        "nirux/theme/apps.env",
    ] {
        remove_managed(&env.config.join(rel));
    }
    let _ = fs::remove_file(env.config.join("nirux/theme/apps-gsettings"));
    if fs::metadata(env.sys(BROWSER_POLICY)).is_ok() {
        detach(
            env,
            "sudo",
            &["-n", &env.sys(BROWSER_HELPER).to_string_lossy(), "clear"],
        );
    }
}

const USAGE: &str = "usage: nirux-core theme-apps apply [--theme NAME] [--quiet]
       nirux-core theme-apps status [--theme NAME] [--json]
       nirux-core theme-apps css gtk3|gtk4|qt5|qt6|btop [--theme NAME]
       nirux-core theme-apps remove";

pub fn main(args: &[String]) -> u8 {
    let env = Env::from_process();
    let mut theme: Option<String> = None;
    let mut json = false;
    let mut quiet = false;
    let mut words = Vec::new();
    let mut it = args.iter();
    while let Some(a) = it.next() {
        match a.as_str() {
            "--theme" => theme = it.next().cloned(),
            "--json" => json = true,
            "--quiet" | "-q" => quiet = true,
            "-h" | "--help" => {
                println!("{USAGE}");
                return 0;
            }
            _ => words.push(a.clone()),
        }
    }
    let theme = theme
        .filter(|t| !t.is_empty())
        .unwrap_or_else(|| configured_theme(&env));
    match words.first().map(String::as_str) {
        Some("apply") | None => {
            let rep = run(&env, &theme, false);
            let failed = rep.iter().any(|r| r.state == "failed");
            if !quiet {
                print_report(&rep, json, &theme);
            } else {
                for r in rep.iter().filter(|r| r.state == "failed") {
                    eprintln!("nirux theme-apps: {}: {}", r.target, r.detail);
                }
            }
            u8::from(failed)
        }
        Some("status") => {
            let rep = run(&env, &theme, true);
            print_report(&rep, json, &theme);
            0
        }
        Some("css") => {
            let p = palette(&env, &theme);
            let out = match words.get(1).map(String::as_str) {
                Some("gtk3") => gtk3_css(&p),
                Some("gtk4") => gtk4_css(&p),
                Some("qt5") => qt_colors(&p, false),
                Some("qt6") => qt_colors(&p, true),
                Some("btop") => btop_theme(&p),
                _ => {
                    eprintln!("{USAGE}");
                    return 2;
                }
            };
            print!("{out}");
            0
        }
        Some("remove") => {
            remove_all(&env);
            0
        }
        _ => {
            eprintln!("{USAGE}");
            2
        }
    }
}

fn print_report(rep: &[Report], json: bool, theme: &str) {
    if json {
        let items: Vec<Value> = rep
            .iter()
            .map(|r| {
                Value::Map(vec![
                    ("target".into(), Value::Str(r.target.into())),
                    ("state".into(), Value::Str(r.state.clone())),
                    ("detail".into(), Value::Str(r.detail.clone())),
                ])
            })
            .collect();
        let v = Value::Map(vec![
            ("theme".into(), Value::Str(theme.into())),
            ("targets".into(), Value::List(items)),
        ]);
        println!("{}", crate::keyboard::value::to_json(&v, Some(2), false));
        return;
    }
    for r in rep {
        println!("{}: {} {}", r.target, r.state, r.detail);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tmp_env(name: &str) -> Env {
        let base =
            std::env::temp_dir().join(format!("nirux-theme-apps-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&base);
        fs::create_dir_all(base.join("home/.config")).unwrap();
        Env {
            home: base.join("home"),
            config: base.join("home/.config"),
            root: base.join("root"),
            spawn: false,
            bus: None,
        }
    }

    #[test]
    fn colours() {
        let c = Rgb::parse("#0f0f10").unwrap();
        assert_eq!(c.hex(), "0f0f10");
        assert!(Rgb::parse("0f0f1").is_none());
        assert_eq!(BLACK.mix(WHITE, 0.5).hex(), "808080");
        assert_eq!(gnome_accent(Rgb::parse("5a5a60").unwrap()), "slate");
        assert_eq!(gnome_accent(Rgb::parse("88c0d0").unwrap()), "teal");
        assert_eq!(gnome_accent(Rgb::parse("a63d2f").unwrap()), "red");
        assert_eq!(gnome_accent(Rgb::parse("8aa87e").unwrap()), "green");
    }

    #[test]
    fn every_builtin_palette_is_readable() {
        let env = tmp_env("builtin");
        for (name, _) in BUILTIN {
            let p = palette(&env, name);
            assert!(p.fg.contrast(p.bg) >= 4.5, "{name} text");
            assert!(p.accent_fg.contrast(p.accent) >= 3.0, "{name} accent text");
            assert!(p.link.contrast(p.bg) >= 3.0, "{name} link");
            assert_eq!(p.dark, *name != "niru-carl-larsson", "{name} dark");
        }
    }

    #[test]
    fn user_files_are_left_alone() {
        let env = tmp_env("user");
        let css = env.config.join("gtk-3.0/gtk.css");
        fs::create_dir_all(css.parent().unwrap()).unwrap();
        fs::write(&css, "/* mine */\nwindow { color: red; }\n").unwrap();
        let rep = run(&env, "niru-nord", false);
        assert_eq!(
            fs::read_to_string(&css).unwrap(),
            "/* mine */\nwindow { color: red; }\n"
        );
        assert!(rep
            .iter()
            .any(|r| r.target == "gtk3" && r.state == "not managed (user file)"));
        // GTK 4 was free: written, and rewritten for the next theme.
        let css4 = env.config.join("gtk-4.0/gtk.css");
        assert_eq!(owner(&css4), Owner::Managed);
        assert!(fs::read_to_string(&css4).unwrap().contains("#2e3440"));
        run(&env, "niru-carl-larsson", false);
        assert!(fs::read_to_string(&css4).unwrap().contains("#f3ece0"));
        let ini = fs::read_to_string(env.config.join("gtk-4.0/settings.ini")).unwrap();
        assert!(ini.contains("gtk-application-prefer-dark-theme=0"));
    }

    #[test]
    fn settings_ini_keeps_other_keys() {
        let t = "[Settings]\ngtk-theme-name=Adwaita-dark\ngtk-icon-theme-name=Papirus-Dark\n";
        let out = ini_set(t, "Settings", "gtk-application-prefer-dark-theme", "1").unwrap();
        assert_eq!(out, "[Settings]\ngtk-theme-name=Adwaita-dark\ngtk-icon-theme-name=Papirus-Dark\ngtk-application-prefer-dark-theme=1\n");
        assert!(ini_set(&out, "Settings", "gtk-application-prefer-dark-theme", "1").is_none());
        assert_eq!(
            ini_set("", "Settings", "a", "b").unwrap(),
            "[Settings]\na=b\n"
        );
        let env = tmp_env("ini");
        let path = env.config.join("gtk-3.0/settings.ini");
        fs::create_dir_all(path.parent().unwrap()).unwrap();
        fs::write(&path, t).unwrap();
        gtk_settings(&path, false);
        let s = fs::read_to_string(&path).unwrap();
        assert!(
            s.contains("gtk-theme-name=Adwaita\n")
                && s.contains("Papirus-Dark")
                && s.contains("dark-theme=0")
        );
    }

    #[test]
    fn btop_respects_a_chosen_theme() {
        let env = tmp_env("btop");
        let conf = env.config.join("btop/btop.conf");
        fs::create_dir_all(conf.parent().unwrap()).unwrap();
        fs::write(&conf, "color_theme = \"gruvbox_dark\"\nupdate_ms = 2000\n").unwrap();
        run(&env, "niru-noir", false);
        assert!(fs::read_to_string(&conf).unwrap().contains("gruvbox_dark"));
        fs::write(&conf, "color_theme = \"Default\"\nupdate_ms = 2000\n").unwrap();
        run(&env, "niru-noir", false);
        assert_eq!(
            fs::read_to_string(&conf).unwrap(),
            "color_theme = \"nirux\"\nupdate_ms = 2000\n"
        );
    }

    #[test]
    fn opt_out_removes_only_generated_files() {
        let env = tmp_env("off");
        run(&env, "niru-satie", false);
        assert_eq!(
            owner(&env.config.join("qt6ct/colors/nirux.conf")),
            Owner::Managed
        );
        let n = fs::read_to_string(env.config.join("qt6ct/colors/nirux.conf")).unwrap();
        let active = n.lines().find(|l| l.starts_with("active_colors=")).unwrap();
        assert_eq!(active.split(", ").count(), 22);
        fs::create_dir_all(env.config.join("nirux")).unwrap();
        fs::write(
            env.config.join("nirux/theme-apps.toml"),
            "qt = false\ngtk3 = false\n",
        )
        .unwrap();
        run(&env, "niru-satie", false);
        assert_eq!(
            owner(&env.config.join("qt6ct/colors/nirux.conf")),
            Owner::Missing
        );
        assert_eq!(owner(&env.config.join("gtk-3.0/gtk.css")), Owner::Missing);
        assert_eq!(owner(&env.config.join("gtk-4.0/gtk.css")), Owner::Managed);
    }

    #[test]
    fn custom_theme_and_appearance_override() {
        let env = tmp_env("custom");
        fs::create_dir_all(env.config.join("niruwm/themes")).unwrap();
        fs::write(
            env.config.join("niruwm/themes/mine.toml"),
            "name = \"Mine\"\nbackground = \"101820\"\nforeground = \"eeeeee\"\nmuted = \"999999\"\nborder = \"333333\"\nfocus = \"e0a84e\"\n",
        )
        .unwrap();
        let p = palette(&env, "mine");
        assert_eq!(p.bg.hex(), "101820");
        assert_eq!(p.accent.hex(), "e0a84e");
        fs::write(
            env.config.join("niruwm/appearance.toml"),
            "schema = 1\n[colors]\naccent = \"3584e4\"\n",
        )
        .unwrap();
        assert_eq!(palette(&env, "mine").accent.hex(), "3584e4");
    }
    #[test]
    fn session_bus_is_found_without_a_session_environment() {
        let env = tmp_env("bus");
        let base = env.home.parent().unwrap().to_path_buf();
        let (proc_root, run) = (base.join("proc"), base.join("run"));
        fs::create_dir_all(&run).unwrap();
        // SAFETY: getuid has no failure mode.
        let uid = unsafe { libc::getuid() };
        // Nothing: no own address, no NIRUWM, no socket.
        assert_eq!(session_bus(None, &proc_root, &run, uid), None);
        assert_eq!(session_bus(Some("disabled:"), &proc_root, &run, uid), None);
        assert_eq!(
            session_bus(Some("unix:path=/x"), &proc_root, &run, uid).as_deref(),
            Some("unix:path=/x")
        );
        // The user bus socket in the runtime directory.
        let _sock = std::os::unix::net::UnixListener::bind(run.join("bus")).unwrap();
        let want = format!("unix:path={}", run.join("bus").display());
        assert_eq!(session_bus(None, &proc_root, &run, uid), Some(want.clone()));
        // A running NIRUWM's own bus wins; another program's does not count.
        for (pid, comm, bus) in [
            ("41", "bash", "unix:path=/bash"),
            ("42", "niruwm", "unix:path=/wm"),
        ] {
            let d = proc_root.join(pid);
            fs::create_dir_all(&d).unwrap();
            fs::write(d.join("comm"), format!("{comm}\n")).unwrap();
            fs::write(
                d.join("environ"),
                format!("HOME=/h\0DBUS_SESSION_BUS_ADDRESS={bus}\0"),
            )
            .unwrap();
        }
        assert_eq!(
            session_bus(None, &proc_root, &run, uid).as_deref(),
            Some("unix:path=/wm")
        );
        // Someone else's process is never read.
        assert_eq!(session_bus(None, &proc_root, &run, uid + 1), None);
    }

    #[test]
    fn gsettings_waits_for_a_session_bus() {
        let mut env = tmp_env("gsettings");
        env.spawn = true;
        let p = palette(&env, "niru-noir");
        let stamp = env.config.join("nirux/theme/apps-gsettings");
        if !has("gsettings") {
            return;
        }
        let mut rep = Vec::new();
        gsettings_apply(&env, &p, &mut rep, false);
        assert_eq!(rep[0].state, "pending");
        assert!(!stamp.exists());
        // Status says the same until the session applies it.
        let mut rep = Vec::new();
        gsettings_apply(&env, &p, &mut rep, true);
        assert_eq!(rep[0].state, "pending");
    }
}
