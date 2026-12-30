//! Colours, the configuration (~/.config/nirux/keyboard.toml), the looks of
//! the modes and status lights, and what the keyboard should show.

use super::device::{Device, Kind};
use super::value::{key, py_int16, py_strip, read_toml, section, Toml, Value};
use super::{env, Vals};

pub const LOCKERS: &[&str] = &["nirulock", "slock", "i3lock", "xsecurelock", "xlock"];
pub const SAVERS: &[&str] = &["niruscreensaver"];
pub const GAMES: &[&str] = &["nirux-thegame", "nirux-ii", "nirux-iii", "nirux-iv"];
#[cfg(test)]
pub const MODES: &[&str] = &["normal", "screensaver", "lock", "studio", "game"];
/// The status lights, only on a Keychron: persistent ones in priority order
/// (below the lock, above the screensaver) and the short flashes.
pub const STATUS: &[&str] = &["recording", "armed", "mic", "camera"];
pub const FLASHES: &[&str] = &["critical", "vma"];
pub const LOOKS: &[&str] = &[
    "normal",
    "screensaver",
    "lock",
    "studio",
    "game",
    "recording",
    "armed",
    "mic",
    "camera",
    "critical",
    "vma",
];
/// Highest first. A flash is a short overlay over all of them. "idle" is
/// the keyboard gone dark after `idle_off_minutes` without input or with the
/// display off: below the lock (dark already) and the REAPER lamps, above
/// everything else.
#[cfg(test)]
pub const PRIORITY: &[&str] = &[
    "flash",
    "lock",
    "recording",
    "armed",
    "idle",
    "mic",
    "camera",
    "screensaver",
    "studio",
    "game",
    "normal",
];
/// [keyboard] switches of the status lights, all on by default.
pub const SWITCHES: &[&str] = &[
    "recording_lamp",
    "notification_flash",
    "mic_lamp",
    "mic_glow",
    "camera_lamp",
];
pub const FLASH_GAP: i64 = 10;
/// Minutes without input before the keyboard goes dark (0: never).
pub const IDLE_OFF_MINUTES: i64 = 5;
pub const VMA_GAP: f64 = 20.0;
pub const MIC_GAP: f64 = 2.0;
/// A camera opened for less than this is a probe.
pub const CAMERA_SETTLE: f64 = 0.5;

/// The NIRUX themes and their focus colour (the same table as NIRUWM and the
/// NIRUX AUDIO kit). A grey accent gets the NIRUX amber, as in the plugins.
pub const BUILTIN: &[(&str, &str)] = &[
    ("niru-noir", "5a5a60"),
    ("niru-nord", "88c0d0"),
    ("niru-satie", "b08d7d"),
    ("niru-carl-larsson", "a63d2f"),
    ("niru-forest-vigil", "8aa87e"),
    ("niru-blood-of-urdr", "c96050"),
    ("niru-root-and-stone", "c19768"),
    ("niru-blue-horizon", "86aec8"),
    ("niru-the-norns", "c9c2b9"),
    ("niru-winter-nights", "d8c4aa"),
];
pub const AMBER: &str = "e8a848";

pub fn mode_reason(name: &str) -> Option<&'static str> {
    Some(match name {
        "lock" => "the screen is locked",
        "screensaver" => "the screensaver runs",
        "studio" => "studio mode is on",
        "game" => "a NIRUX game runs",
        "normal" => "the theme look",
        "off" => "nirux keyboard off",
        "idle" => "no input",
        _ => return None,
    })
}

// ── Colours ──────────────────────────────────────────────────────────────────
pub fn parse_hex(text: &str) -> Option<(i64, i64, i64)> {
    let t = py_strip(text).trim_start_matches('#');
    let c: Vec<char> = t.chars().collect();
    if c.len() != 6 {
        return None;
    }
    let pair = |i: usize| py_int16(&c[i..i + 2].iter().collect::<String>());
    Some((pair(0)?, pair(2)?, pair(4)?))
}

/// Python's round(): halves to even.
fn pyround(x: f64) -> i64 {
    x.round_ties_even() as i64
}

/// QMK HSV: hue, saturation and value each 0..255.
pub fn rgb_to_hsv(rgb: (i64, i64, i64)) -> (i64, i64, i64) {
    let (r, g, b) = (
        rgb.0 as f64 / 255.0,
        rgb.1 as f64 / 255.0,
        rgb.2 as f64 / 255.0,
    );
    let mx = r.max(g).max(b);
    let mn = r.min(g).min(b);
    let d = mx - mn;
    let h = if d == 0.0 {
        0.0
    } else if mx == r {
        ((g - b) / d).rem_euclid(6.0)
    } else if mx == g {
        (b - r) / d + 2.0
    } else {
        (r - g) / d + 4.0
    };
    let s = if mx == 0.0 { 0.0 } else { d / mx };
    (
        pyround(h * 256.0 / 6.0).rem_euclid(256),
        pyround(s * 255.0),
        pyround(mx * 255.0),
    )
}

/// The theme accent as LED hue and saturation. LEDs wash a pale colour out
/// to white, so a grey accent becomes the NIRUX amber and the saturation of
/// every accent is lifted halfway to full.
pub fn led_color(hexrgb: &str) -> (i64, i64) {
    let amber = parse_hex(AMBER).unwrap();
    let rgb = parse_hex(hexrgb).unwrap_or(amber);
    let (mut h, mut s, _) = rgb_to_hsv(rgb);
    if (s as f64) < 0.18 * 255.0 {
        (h, s, _) = rgb_to_hsv(amber);
    }
    (h, 255.min(pyround(127.5 + s as f64 / 2.0)))
}

fn builtin(name: &str) -> Option<&'static str> {
    BUILTIN.iter().find(|(n, _)| *n == name).map(|(_, a)| *a)
}

/// (theme name, accent hex) the way the NIRUX components resolve it.
pub fn theme_accent() -> (String, String) {
    let niruwm = &env().niruwm;
    let cfg = read_toml(&format!("{niruwm}/config.toml"))
        .unwrap_or_else(|| vec![(String::new(), Vec::new())]);
    let theme = key(section(&cfg, ""), "theme");
    let mut name = match theme {
        Some(v) if v.truthy() => v.py_str(),
        _ => "niru-noir".to_string(),
    };
    if name.is_empty()
        || name
            .chars()
            .any(|c| !(c.is_alphanumeric() || c == '-' || c == '_'))
    {
        name = "niru-noir".into();
    }
    let mut accent: Option<String> = None;
    if let Some(user) = read_toml(&format!("{niruwm}/themes/{name}.toml")) {
        if let Some(focus) = key(section(&user, ""), "focus") {
            let f = focus.py_str();
            if parse_hex(&f).is_some() {
                accent = Some(f.trim_start_matches('#').to_string());
            }
        }
    }
    let mut accent = accent
        .filter(|a| !a.is_empty())
        .unwrap_or_else(|| builtin(&name).unwrap_or("5a5a60").to_string());
    if let Some(app) = read_toml(&format!("{niruwm}/appearance.toml")) {
        if key(section(&app, ""), "schema")
            .map(Value::py_str)
            .as_deref()
            == Some("1")
        {
            let colors = section(&app, "colors");
            for k in ["accent", "focus"] {
                if let Some(v) = key(colors, k) {
                    let s = v.py_str();
                    if parse_hex(&s).is_some() {
                        accent = s.trim_start_matches('#').to_string();
                        break;
                    }
                }
            }
        }
    }
    (name, accent.to_lowercase())
}

// ── Looks ────────────────────────────────────────────────────────────────────
/// A configured look: colour ("theme", "keep" or hex), effect (a name or a
/// number), brightness and speed.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Spec {
    pub color: Option<String>,
    pub effect: Option<Value>,
    pub brightness: Option<i64>,
    pub speed: Option<i64>,
}

impl Spec {
    pub fn update(&mut self, o: &Spec) {
        if o.color.is_some() {
            self.color.clone_from(&o.color);
        }
        if o.effect.is_some() {
            self.effect.clone_from(&o.effect);
        }
        if o.brightness.is_some() {
            self.brightness = o.brightness;
        }
        if o.speed.is_some() {
            self.speed = o.speed;
        }
    }

    fn of(
        color: Option<&str>,
        effect: Option<&str>,
        brightness: Option<i64>,
        speed: Option<i64>,
    ) -> Spec {
        Spec {
            color: color.map(String::from),
            effect: effect.map(|e| Value::Str(e.into())),
            brightness,
            speed,
        }
    }
}

pub fn default_spec(name: &str) -> Option<Spec> {
    Some(match name {
        "theme" => Spec::of(Some("theme"), Some("solid"), Some(180), Some(64)),
        "screensaver" => Spec::of(None, Some("breathing"), Some(160), Some(40)),
        "lock" => Spec::of(None, None, Some(0), None),
        "studio" => Spec::of(None, Some("solid"), Some(40), None),
        "game" => Spec::of(None, Some("cycle-left-right"), Some(255), Some(150)),
        "recording" => Spec::of(Some("ff0000"), Some("solid"), Some(255), None),
        "armed" => Spec::of(Some("ff0000"), Some("breathing"), Some(90), Some(24)),
        "mic" => Spec::of(Some("ff0000"), Some("solid"), Some(45), None),
        "camera" => Spec::of(Some("ff00ff"), Some("solid"), Some(70), None),
        "critical" => Spec::of(Some("theme"), Some("solid"), Some(255), None),
        "vma" => Spec::of(Some("ff0000"), Some("solid"), Some(255), None),
        _ => return None,
    })
}

pub struct Config {
    pub problems: Vec<String>,
    pub enabled: bool,
    pub follow_modes: bool,
    pub games: Vec<String>,
    /// The SWITCHES, in order.
    pub switch: Vec<bool>,
    pub flash_gap: i64,
    /// `idle_off_minutes`: dark after this long without input (0: never).
    pub idle_off_minutes: i64,
    /// 'normal' and every other look, in LOOKS order.
    pub looks: Vec<(&'static str, Spec)>,
}

impl Config {
    pub fn load() -> Config {
        let data = read_toml(&env().config).unwrap_or_else(|| vec![(String::new(), Vec::new())]);
        Config::from_toml(&data)
    }

    pub fn from_toml(data: &Toml) -> Config {
        let mut problems = Vec::new();
        let empty = Vec::new();
        let top = section(data, "keyboard").unwrap_or(&empty);
        for (k, _) in section(data, "").unwrap_or(&empty) {
            problems.push(format!("{k} belongs in [keyboard]"));
        }
        let get = |k: &str| key(Some(top), k);
        let enabled = !matches!(get("enabled"), Some(Value::Bool(false)));
        let follow_modes = !matches!(get("follow_modes"), Some(Value::Bool(false)));
        let games = match get("games") {
            Some(Value::List(l)) => l.iter().map(Value::py_str).collect(),
            Some(_) => GAMES.iter().map(|s| s.to_string()).collect(),
            None => GAMES.iter().map(|s| s.to_string()).collect(),
        };
        let mut switch = Vec::new();
        for k in SWITCHES {
            let v = match get(k) {
                None => true,
                Some(Value::Bool(b)) => *b,
                Some(_) => {
                    problems.push(format!("{k} must be true or false"));
                    true
                }
            };
            switch.push(v);
        }
        let flash_gap = match get("flash_gap") {
            None => FLASH_GAP,
            Some(Value::Int(g)) if (2..=600).contains(g) => *g,
            Some(_) => {
                problems.push("flash_gap must be 2 to 600 seconds".into());
                FLASH_GAP
            }
        };
        let idle_off_minutes = match get("idle_off_minutes") {
            None => IDLE_OFF_MINUTES,
            Some(Value::Int(m)) if (0..=1440).contains(m) => *m,
            Some(_) => {
                problems.push("idle_off_minutes must be 0 (never) to 1440 minutes".into());
                IDLE_OFF_MINUTES
            }
        };
        for (k, _) in top {
            if ![
                "enabled",
                "follow_modes",
                "games",
                "flash_gap",
                "idle_off_minutes",
            ]
            .contains(&k.as_str())
                && !SWITCHES.contains(&k.as_str())
            {
                problems.push(format!("unknown key {k}"));
            }
        }
        let mut theme = default_spec("theme").unwrap();
        theme.update(&section_spec(data, "keyboard.theme", &mut problems));
        let mut looks = vec![("normal", theme.clone())];
        for mode in &LOOKS[1..] {
            let mut look = theme.clone();
            look.update(&default_spec(mode).unwrap());
            look.update(&section_spec(
                data,
                &format!("keyboard.{mode}"),
                &mut problems,
            ));
            looks.push((mode, look));
        }
        for (s, _) in data {
            let tail: String = s.chars().skip(9).collect();
            if !s.is_empty() && s != "keyboard" && default_spec(&tail).is_none() {
                problems.push(format!("unknown section [{s}]"));
            }
        }
        Config {
            problems,
            enabled,
            follow_modes,
            games,
            switch,
            flash_gap,
            idle_off_minutes,
            looks,
        }
    }

    pub fn switch(&self, name: &str) -> bool {
        SWITCHES
            .iter()
            .position(|s| *s == name)
            .map(|i| self.switch[i])
            .unwrap_or(true)
    }

    pub fn look(&self, name: &str) -> &Spec {
        &self
            .looks
            .iter()
            .find(|(n, _)| *n == name)
            .unwrap_or(&self.looks[0])
            .1
    }

    /// Is the status light LIGHT (or a flash kind) switched on?
    pub fn lamp(&self, light: &str) -> bool {
        match light {
            "recording" | "armed" => self.switch("recording_lamp"),
            "mic" => self.switch("mic_lamp") && self.switch("mic_glow"),
            "mic-flash" => self.switch("mic_lamp"),
            "camera" => self.switch("camera_lamp"),
            l if FLASHES.contains(&l) => self.switch("notification_flash"),
            _ => true,
        }
    }
}

fn section_spec(data: &Toml, name: &str, problems: &mut Vec<String>) -> Spec {
    let mut out = Spec::default();
    let Some(sec) = section(data, name) else {
        return out;
    };
    for (k, v) in sec {
        match k.as_str() {
            "brightness" | "speed" => match v {
                Value::Int(n) if (0..=255).contains(n) => {
                    if k == "brightness" {
                        out.brightness = Some(*n);
                    } else {
                        out.speed = Some(*n);
                    }
                }
                _ => problems.push(format!("{k} in [{name}] must be 0 to 255")),
            },
            "color" => {
                let s = v.py_str();
                if s == "theme" || s == "keep" || parse_hex(&s).is_some() {
                    out.color = Some(s);
                } else {
                    problems.push(format!(
                        "color in [{name}] must be \"theme\" or a hex colour"
                    ));
                }
            }
            "effect" => out.effect = Some(v.clone()),
            _ => problems.push(format!("unknown key {k} in [{name}]")),
        }
    }
    out
}

/// A configured look as numbers for DEV, plus notes.
pub fn resolve(dev: &Device, spec: &Spec, accent: &str) -> (Vals, Vec<String>) {
    let mut look = Vals::default();
    let mut notes = Vec::new();
    let color = spec.color.as_deref().unwrap_or("theme");
    if color == "theme" {
        let (h, s) = led_color(accent);
        look.hue = Some(h);
        look.saturation = Some(s);
    } else if color != "keep" {
        let (h, s, _) = rgb_to_hsv(parse_hex(color).unwrap_or((0, 0, 0)));
        look.hue = Some(h);
        look.saturation = Some(s);
    }
    if let Some(e) = &spec.effect {
        let (n, note) = dev.effect_number(e);
        look.effect = Some(n);
        notes.extend(note);
    }
    look.brightness = spec.brightness;
    look.speed = spec.speed;
    if dev.kind == Some(Kind::Backlight) {
        look.hue = None;
        look.saturation = None;
        look.speed = None;
    }
    (look, notes)
}

/// Do the VALUES a keyboard shows already make LOOK?
pub fn same(values: &Vals, look: &Vals) -> bool {
    for (v, l) in [
        (values.effect, look.effect),
        (values.hue, look.hue),
        (values.saturation, look.saturation),
        (values.speed, look.speed),
    ] {
        if l.is_some() && v != l {
            return false;
        }
    }
    if let Some(b) = look.brightness {
        if (values.brightness.unwrap_or(-9) - b).abs() > 2 {
            return false;
        }
    }
    true
}

pub fn mode_from(names: &[String], studio: bool, cfg: &Config) -> &'static str {
    if !cfg.follow_modes {
        return "normal";
    }
    let has = |set: &[&str]| names.iter().any(|n| set.contains(&n.as_str()));
    if has(LOCKERS) {
        return "lock";
    }
    if has(SAVERS) {
        return "screensaver";
    }
    if studio {
        return "studio";
    }
    if cfg.games.iter().any(|g| {
        names
            .iter()
            .any(|n| *n == g.chars().take(15).collect::<String>())
    }) {
        return "game";
    }
    "normal"
}

pub fn watched_names(cfg: &Config) -> Vec<String> {
    let mut out: Vec<String> = LOCKERS
        .iter()
        .chain(SAVERS)
        .map(|s| s.to_string())
        .collect();
    out.extend(
        cfg.games
            .iter()
            .map(|g| g.chars().take(15).collect::<String>()),
    );
    out
}

pub fn studio_from(line: &str) -> bool {
    line.contains("\"on\"")
}

/// The persistent light of a Keychron: the lock first, then the REAPER
/// lamps (recording, armed), then dark when IDLE (no input for
/// `idle_off_minutes`, or the display off), then the other status lights
/// that are on and switched on (mic, camera), then the mode (screensaver,
/// studio, game, normal). STATUS maps a light to the reason it is on.
pub fn light_from(mode: &str, status: &[(String, String)], cfg: &Config, idle: bool) -> String {
    if mode == "lock" {
        return "lock".into();
    }
    for light in STATUS {
        if idle && !["recording", "armed"].contains(light) {
            return "idle".into();
        }
        let on = status.iter().any(|(k, v)| k == light && !v.is_empty());
        if on && cfg.lamp(light) {
            return light.to_string();
        }
    }
    if idle {
        return "idle".into();
    }
    mode.to_string()
}

/// The look of a keyboard that is not a Keychron (no status lights).
pub fn plain_from(mode: &str, idle: bool) -> &str {
    if idle && mode != "lock" {
        "idle"
    } else {
        mode
    }
}

/// While recording or locked only a VMA flash shows.
pub fn flash_allowed(kind: &str, light: &str) -> bool {
    kind == "vma" || !["recording", "lock", "off"].contains(&light)
}

/// A flash as [(look spec, seconds)]: a short pulse in the accent for a
/// critical notification, three red and white flashes for a VMA, and a short
/// red flash when the microphone is muted.
pub fn flash_frames(kind: &str, cfg: &Config) -> Vec<(Spec, f64)> {
    match kind {
        "critical" => {
            let look = cfg.look("critical");
            let peak = look.brightness.unwrap_or(255);
            [
                (0.3, 0.06),
                (0.65, 0.06),
                (1.0, 0.25),
                (0.65, 0.06),
                (0.3, 0.06),
            ]
            .iter()
            .map(|(f, t)| {
                let mut s = look.clone();
                s.brightness = Some((peak as f64 * f) as i64);
                (s, *t)
            })
            .collect()
        }
        "vma" => {
            let red = cfg.look("vma").clone();
            let mut white = red.clone();
            white.color = Some("ffffff".into());
            let mut out = Vec::new();
            for _ in 0..3 {
                out.push((red.clone(), 0.3));
                out.push((white.clone(), 0.3));
            }
            out
        }
        "mic" => {
            let mut s = cfg.look("mic").clone();
            s.effect = Some(Value::Str("solid".into()));
            s.brightness = Some(255);
            vec![(s, 0.35)]
        }
        _ => Vec::new(),
    }
}

#[cfg(test)]
mod tests {
    use super::super::value::parse_toml;
    use super::*;

    #[test]
    fn hsv() {
        assert_eq!(rgb_to_hsv((255, 0, 0)), (0, 255, 255));
        assert_eq!(rgb_to_hsv((0, 255, 0)), (85, 255, 255));
        assert_eq!(rgb_to_hsv((0, 0, 255)), (171, 255, 255));
        assert_eq!(rgb_to_hsv((255, 255, 255)), (0, 0, 255));
        assert_eq!(rgb_to_hsv((0, 0, 0)), (0, 0, 0));
        assert_eq!(rgb_to_hsv((128, 64, 0)).0, 21);
        assert_eq!(rgb_to_hsv((255, 0, 255)).0, 213);
        // Theme accents: grey becomes the NIRUX amber, pale ones are lifted.
        assert_eq!(led_color("5a5a60"), (26, 216));
        assert_eq!(led_color("e8a848"), (26, 216));
        assert_eq!(led_color("88c0d0"), (137, 172));
        assert_eq!(led_color("a63d2f"), (5, 219));
        assert_eq!(led_color("ff0000"), (0, 255));
        assert_eq!(led_color("nonsense"), (26, 216));
        assert_eq!(parse_hex("#FF00aa"), Some((255, 0, 170)));
        assert_eq!(parse_hex("ff00a"), None);
    }

    fn cfg(text: &str) -> Config {
        Config::from_toml(&parse_toml(text))
    }

    #[test]
    fn config() {
        let c = cfg("[keyboard]\nfollow_modes = true # c\n[keyboard.theme]\neffect = \"breathing\"\nbrightness = 90\n[keyboard.lock]\nbrightness = 12\n[keyboard.game]\nspeed = 300\nwobble = 1\n[colour]\n");
        assert_eq!(c.look("normal").brightness, Some(90));
        assert_eq!(
            c.look("normal").effect,
            Some(Value::Str("breathing".into()))
        );
        assert_eq!(
            c.look("lock"),
            &Spec {
                color: Some("theme".into()),
                effect: Some(Value::Str("breathing".into())),
                brightness: Some(12),
                speed: Some(64)
            }
        );
        assert_eq!(c.look("studio").effect, Some(Value::Str("solid".into())));
        assert!(c
            .problems
            .iter()
            .any(|p| p.contains("speed in [keyboard.game]")));
        assert!(c.problems.iter().any(|p| p.contains("wobble")));
        assert!(c.problems.iter().any(|p| p.contains("[colour]")));
        assert_eq!(
            c.problems,
            vec![
                "speed in [keyboard.game] must be 0 to 255",
                "unknown key wobble in [keyboard.game]",
                "unknown section [colour]"
            ]
        );
        let top = cfg("x = 1\n[keyboard]\nbogus = 2\nenabled = 0\n");
        assert_eq!(
            top.problems,
            vec!["x belongs in [keyboard]", "unknown key bogus"]
        );
        assert!(top.enabled, "only false disables");
        assert!(!cfg("[keyboard]\nenabled = false\n").enabled);
        // The example file: valid, and the same as having no file.
        let example = cfg(include_str!("../../../keyboard.example.toml"));
        assert!(example.problems.is_empty(), "{:?}", example.problems);
        let none = cfg("");
        assert_eq!(
            (
                example.enabled,
                example.follow_modes,
                &example.games,
                &example.looks
            ),
            (none.enabled, none.follow_modes, &none.games, &none.looks)
        );
    }

    #[test]
    fn modes_and_lights() {
        let c = cfg("");
        let n = |v: &[&str]| v.iter().map(|s| s.to_string()).collect::<Vec<_>>();
        assert_eq!(
            mode_from(&n(&["nirulock", "niruscreensaver"]), true, &c),
            "lock"
        );
        assert_eq!(
            mode_from(&n(&["niruscreensaver", "nirux-ii"]), true, &c),
            "screensaver"
        );
        assert_eq!(mode_from(&n(&["nirux-ii"]), true, &c), "studio");
        assert_eq!(mode_from(&n(&["nirux-ii"]), false, &c), "game");
        assert_eq!(mode_from(&n(&[]), false, &c), "normal");
        assert!(studio_from("_NIRUWM_STUDIO(UTF8_STRING) = \"on\""));
        assert!(!studio_from("_NIRUWM_STUDIO(UTF8_STRING) = \"off\""));
        let st = |v: &[(&str, &str)]| {
            v.iter()
                .map(|(a, b)| (a.to_string(), b.to_string()))
                .collect::<Vec<_>>()
        };
        let all = st(&[
            ("recording", "r"),
            ("armed", "a"),
            ("mic", "m"),
            ("camera", "c"),
        ]);
        assert_eq!(light_from("lock", &all, &c, false), "lock");
        assert_eq!(light_from("screensaver", &all, &c, false), "recording");
        assert_eq!(light_from("studio", &all[1..], &c, false), "armed");
        assert_eq!(light_from("game", &all[2..], &c, false), "mic");
        assert_eq!(light_from("screensaver", &all[3..], &c, false), "camera");
        assert_eq!(light_from("studio", &[], &c, false), "studio");
        assert_eq!(
            light_from("normal", &st(&[("camera", "")]), &c, false),
            "normal"
        );
        assert_eq!(
            &PRIORITY[..8],
            &[
                "flash",
                "lock",
                "recording",
                "armed",
                "idle",
                "mic",
                "camera",
                "screensaver"
            ]
        );
        // Idle: dark over the mic, the camera and every mode, never over the
        // lock or the REAPER lamps.
        assert_eq!(light_from("lock", &all, &c, true), "lock");
        assert_eq!(light_from("screensaver", &all, &c, true), "recording");
        assert_eq!(light_from("studio", &all[1..], &c, true), "armed");
        assert_eq!(light_from("game", &all[2..], &c, true), "idle");
        assert_eq!(light_from("normal", &all[3..], &c, true), "idle");
        assert_eq!(light_from("studio", &[], &c, true), "idle");
        assert_eq!(plain_from("normal", true), "idle");
        assert_eq!(plain_from("lock", true), "lock");
        assert_eq!(plain_from("studio", false), "studio");
        assert!(flash_allowed("critical", "idle") && flash_allowed("mic", "idle"));
        assert_eq!(c.idle_off_minutes, 5);
        assert_eq!(
            cfg("[keyboard]\nidle_off_minutes = 0\n").idle_off_minutes,
            0
        );
        let bad = cfg("[keyboard]\nidle_off_minutes = -1\n");
        assert_eq!(
            (bad.idle_off_minutes, bad.problems.as_slice()),
            (
                5,
                &["idle_off_minutes must be 0 (never) to 1440 minutes".to_string()][..]
            )
        );
        assert_eq!([MODES, STATUS, FLASHES].concat(), LOOKS);
        assert!(flash_allowed("vma", "recording") && flash_allowed("vma", "lock"));
        assert!(!flash_allowed("critical", "recording") && !flash_allowed("mic", "lock"));
        assert!(flash_allowed("critical", "armed") && flash_allowed("critical", "screensaver"));
        let frames = flash_frames("vma", &c);
        assert_eq!(frames.len(), 6);
        assert_eq!(
            frames
                .iter()
                .map(|f| f.0.color.clone().unwrap())
                .collect::<Vec<_>>(),
            ["ff0000", "ffffff", "ff0000", "ffffff", "ff0000", "ffffff"]
        );
        assert!(frames.iter().map(|f| f.1).sum::<f64>() < 2.5);
        let pulse = flash_frames("critical", &c);
        assert_eq!(pulse[0].0.color.as_deref(), Some("theme"));
        assert_eq!(
            pulse.iter().map(|f| f.0.brightness.unwrap()).max(),
            Some(255)
        );
        assert_eq!(
            pulse
                .iter()
                .map(|f| f.0.brightness.unwrap())
                .collect::<Vec<_>>(),
            [76, 165, 255, 165, 76]
        );
        assert!(pulse.iter().map(|f| f.1).sum::<f64>() < 1.0);
        assert_eq!(flash_frames("mic", &c)[0].0.brightness, Some(255));
        // Switches: mic_glow off keeps the flash but not the glow.
        let c2 = cfg("[keyboard]\nmic_glow = false\ncamera_lamp = false\nflash_gap = 1\nrecording_lamp = 3\n[keyboard.camera]\ncolor = \"00ff00\"\n");
        assert!(
            !c2.lamp("mic") && c2.lamp("mic-flash") && !c2.lamp("camera") && c2.lamp("recording")
        );
        assert_eq!(c2.flash_gap, 10);
        assert!(c2.problems.iter().any(|p| p.contains("flash_gap")));
        assert!(c2
            .problems
            .iter()
            .any(|p| p.contains("recording_lamp must be true or false")));
        assert_eq!(c2.look("camera").color.as_deref(), Some("00ff00"));
        assert_eq!(c2.look("camera").brightness, Some(70));
        assert_eq!(
            light_from("normal", &st(&[("mic", "m"), ("camera", "c")]), &c2, false),
            "normal"
        );
    }
}
