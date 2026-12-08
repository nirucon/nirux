//! VIA keyboards: finding their raw HID interface in sysfs and talking the
//! VIA protocol to it.
//!
//! A 32-byte report per command (written with a leading report id 0), and
//! the keyboard answers each with a report that starts with the same bytes:
//!
//!   0x01                          protocol version
//!   0x07 CHANNEL VALUE DATA...    set a lighting value (RAM only)
//!   0x08 CHANNEL VALUE            get a lighting value
//!   0x09 CHANNEL                  save the channel to EEPROM
//!
//! Channels: 3 rgb_matrix, 2 rgblight, 1 backlight. Values: 1 brightness,
//! 2 effect, 3 effect speed, 4 colour (hue, saturation). A keyboard answers
//! 0xFF in the first byte for a channel it does not have.

use super::sys;
use super::value::{py_strip, splitlines};
use super::{env, Vals};
use std::fs::{File, OpenOptions};
use std::io::{self, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::OpenOptionsExt;

pub const CMD_PROTOCOL: u8 = 0x01;
pub const CMD_SET: u8 = 0x07;
pub const CMD_GET: u8 = 0x08;
pub const CMD_SAVE: u8 = 0x09;
pub const UNHANDLED: u8 = 0xFF;
pub const V_BRIGHTNESS: u8 = 1;
pub const V_EFFECT: u8 = 2;
pub const V_SPEED: u8 = 3;
pub const V_COLOR: u8 = 4;
pub const KEYCHRON_VID: u32 = 0x3434;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Kind {
    RgbMatrix,
    Rgblight,
    Backlight,
}

impl Kind {
    pub fn name(self) -> &'static str {
        match self {
            Kind::RgbMatrix => "rgb_matrix",
            Kind::Rgblight => "rgblight",
            Kind::Backlight => "backlight",
        }
    }
}

pub const CHANNELS: [(u8, Kind); 3] = [
    (3, Kind::RgbMatrix),
    (2, Kind::Rgblight),
    (1, Kind::Backlight),
];

/// Keychron's rgb_matrix effects, as its VIA definitions list them (the same
/// list on the K, Q, V and C boards with RGB, the Ultra 8K boards included).
pub const KEYCHRON: &[&str] = &[
    "off",
    "solid",
    "breathing",
    "band-spiral-val",
    "cycle-all",
    "cycle-left-right",
    "cycle-up-down",
    "rainbow-moving-chevron",
    "cycle-out-in",
    "cycle-out-in-dual",
    "cycle-pinwheel",
    "cycle-spiral",
    "dual-beacon",
    "rainbow-beacon",
    "jellybean-raindrops",
    "pixel-rain",
    "typing-heatmap",
    "digital-rain",
    "reactive-simple",
    "reactive-multiwide",
    "reactive-multinexus",
    "splash",
    "solid-splash",
    "per-key-rgb",
    "mix-rgb",
];
/// Other QMK boards number their effects by what the firmware enables; only
/// these two are the same everywhere.
pub const GENERIC_MATRIX: &[&str] = &["off", "solid"];
pub const RGBLIGHT: &[&str] = &["off", "solid", "breathing"];
pub const BACKLIGHT: &[&str] = &["solid", "breathing"];

fn alias(text: &str) -> &str {
    match text {
        "none" => "off",
        "solid-color" | "static" => "solid",
        "rainbow" | "wave" => "cycle-left-right",
        t => t,
    }
}

/// What went wrong talking to a device.
#[derive(Debug, Clone)]
pub enum DevErr {
    /// The device did not answer in time.
    Silent,
    /// An OS error: errno and its text.
    Os(i32, String),
}

impl DevErr {
    pub fn permission(&self) -> bool {
        matches!(self, DevErr::Os(e, _) if *e == libc::EACCES || *e == libc::EPERM)
    }
}

/// An io::Error as Python's OSError: errno and strerror.
pub fn os_err(e: &io::Error) -> DevErr {
    let code = e.raw_os_error().unwrap_or(0);
    let text = e.to_string();
    let text = match text.rfind(" (os error ") {
        Some(i) => text[..i].to_string(),
        None => text,
    };
    DevErr::Os(code, text)
}

impl From<io::Error> for DevErr {
    fn from(e: io::Error) -> Self {
        os_err(&e)
    }
}

/// Does a HID report descriptor have the QMK raw HID collection?
pub fn is_via(data: &[u8]) -> bool {
    let mut i = 0usize;
    let mut page: u64 = 0;
    while i < data.len() {
        let b = data[i];
        if b == 0xFE {
            // A long item.
            if i + 1 >= data.len() {
                break;
            }
            i += 3 + data[i + 1] as usize;
            continue;
        }
        let size = [0usize, 1, 2, 4][(b & 3) as usize];
        let tag = b & 0xFC;
        let end = (i + 1 + size).min(data.len());
        let mut value: u64 = 0;
        for (k, &byte) in data[(i + 1).min(end)..end].iter().enumerate() {
            value |= (byte as u64) << (8 * k);
        }
        i += 1 + size;
        if tag == 0x04 {
            page = value;
        } else if tag == 0x08 {
            if size == 4 && (value >> 16) == 0xFF60 && (value & 0xFFFF) == 0x61 {
                return true;
            }
            if page == 0xFF60 && value == 0x61 {
                return true;
            }
        }
    }
    false
}

pub struct Device {
    pub name: String,
    pub vid: u32,
    pub pid: u32,
    pub uniq: String,
    pub product: String,
    pub node: String,
    fd: Option<File>,
    buf: Vec<u8>,
    pub protocol: Option<u32>,
    pub channel: Option<u8>,
    pub kind: Option<Kind>,
    /// The values last read or written.
    pub last: Option<Vals>,
}

impl Device {
    pub fn new(name: &str, vid: u32, pid: u32, uniq: &str, product: &str) -> Device {
        Device {
            name: name.into(),
            vid,
            pid,
            uniq: uniq.into(),
            product: product.into(),
            node: format!("{}/{}", env().dev, name),
            fd: None,
            buf: Vec::new(),
            protocol: None,
            channel: None,
            kind: None,
            last: None,
        }
    }

    pub fn keychron(&self) -> bool {
        self.vid == KEYCHRON_VID
    }

    pub fn key(&self) -> String {
        let base = format!("{:04x}:{:04x}", self.vid, self.pid);
        if self.uniq.is_empty() {
            base
        } else {
            format!("{base}:{}", self.uniq)
        }
    }

    pub fn label(&self) -> String {
        let product = if self.product.is_empty() {
            "keyboard"
        } else {
            &self.product
        };
        format!(
            "{product} ({:04x}:{:04x}, {})",
            self.vid, self.pid, self.node
        )
    }

    pub fn effects(&self) -> &'static [&'static str] {
        match self.kind {
            Some(Kind::RgbMatrix) if self.vid == KEYCHRON_VID => KEYCHRON,
            Some(Kind::RgbMatrix) => GENERIC_MATRIX,
            Some(Kind::Rgblight) => RGBLIGHT,
            Some(Kind::Backlight) => BACKLIGHT,
            None => &[],
        }
    }

    pub fn effects_are_keychron(&self) -> bool {
        self.kind == Some(Kind::RgbMatrix) && self.vid == KEYCHRON_VID
    }

    pub fn effect_name(&self, number: i64) -> String {
        let table = self.effects();
        if self.kind == Some(Kind::Backlight) {
            return table[if number != 0 { 1 } else { 0 }].to_string();
        }
        if number >= 0 && (number as usize) < table.len() {
            table[number as usize].to_string()
        } else {
            format!("effect-{number}")
        }
    }

    /// (number, note); an effect this keyboard has not got falls back to solid.
    pub fn effect_number(&self, name: &super::value::Value) -> (i64, Option<String>) {
        if let Some(n) = name.as_int() {
            return (n.clamp(0, 255), None);
        }
        let text = py_strip(&name.py_str())
            .to_lowercase()
            .replace([' ', '_'], "-");
        if !text.is_empty() && text.bytes().all(|c| c.is_ascii_digit()) {
            let n: i64 = text.parse().unwrap_or(i64::MAX);
            return (n.min(255), None);
        }
        let text = alias(&text);
        let table = self.effects();
        if self.kind == Some(Kind::Backlight) {
            return (if text == "breathing" { 1 } else { 0 }, None);
        }
        if let Some(i) = table.iter().position(|e| *e == text) {
            return (i as i64, None);
        }
        (
            1,
            Some(format!(
                "effect {text} is not known for this keyboard; using solid"
            )),
        )
    }

    pub fn open(&mut self) -> Result<(), DevErr> {
        if self.fd.is_none() {
            let f = OpenOptions::new()
                .read(true)
                .write(true)
                .custom_flags(sys::O_NONBLOCK | sys::O_NOCTTY)
                .open(&self.node)?;
            self.fd = Some(f);
            self.buf.clear();
        }
        Ok(())
    }

    pub fn close(&mut self) {
        self.fd = None;
    }

    fn drain(&mut self) -> Result<(), DevErr> {
        let fd = self.fd.as_ref().map(|f| f.as_raw_fd()).unwrap_or(-1);
        let mut chunk = [0u8; 64];
        while sys::readable(fd) {
            match sys::read_fd(fd, &mut chunk) {
                Ok(0) => break,
                Ok(_) => {}
                Err(e) if e.kind() == io::ErrorKind::WouldBlock => break,
                Err(e) => return Err(os_err(&e)),
            }
        }
        self.buf.clear();
        Ok(())
    }

    /// Send one command and return the keyboard's 32-byte answer.
    pub fn tx(&mut self, payload: &[u8], timeout: Option<f64>) -> Result<[u8; 32], DevErr> {
        self.open()?;
        self.drain()?;
        let mut pkt = [0u8; 33];
        for (i, b) in payload.iter().take(32).enumerate() {
            pkt[i + 1] = *b;
        }
        let file = self.fd.as_mut().expect("open");
        file.write_all(&pkt)?;
        let fd = file.as_raw_fd();
        let matchlen = match payload[0] {
            CMD_PROTOCOL => 1,
            CMD_SAVE => 2,
            _ => 3,
        };
        let echo: Vec<u8> = payload[1..matchlen.min(payload.len())].to_vec();
        let deadline = sys::monotonic() + timeout.unwrap_or(env().timeout);
        let mut chunk = [0u8; 64];
        loop {
            let left = deadline - sys::monotonic();
            if left <= 0.0 {
                return Err(DevErr::Silent);
            }
            if sys::poll_read(&[fd], left).is_empty() {
                continue;
            }
            let n = match sys::read_fd(fd, &mut chunk) {
                Ok(n) => n,
                Err(e) if e.kind() == io::ErrorKind::WouldBlock => continue,
                Err(e) => return Err(os_err(&e)),
            };
            if n == 0 {
                return Err(DevErr::Os(libc::ENODEV, "device went away".into()));
            }
            self.buf.extend_from_slice(&chunk[..n]);
            while self.buf.len() >= 32 {
                let report: [u8; 32] = self.buf[..32].try_into().unwrap();
                self.buf.drain(..32);
                if (report[0] == payload[0] || report[0] == UNHANDLED)
                    && report[1..matchlen] == echo[..]
                {
                    return Ok(report);
                }
            }
        }
    }

    /// Protocol version and the lighting channel.
    pub fn probe(&mut self) -> Result<(), DevErr> {
        let answer = self.tx(&[CMD_PROTOCOL], None)?;
        self.protocol = Some(((answer[1] as u32) << 8) | answer[2] as u32);
        self.channel = None;
        self.kind = None;
        for (channel, kind) in CHANNELS {
            let answer = self.tx(&[CMD_GET, channel, V_BRIGHTNESS], None)?;
            if answer[0] != UNHANDLED {
                self.channel = Some(channel);
                self.kind = Some(kind);
                break;
            }
        }
        Ok(())
    }

    pub fn read(&mut self) -> Result<Vals, DevErr> {
        let Some(ch) = self.channel else {
            return Ok(Vals::default());
        };
        let mut out = Vals {
            brightness: Some(self.tx(&[CMD_GET, ch, V_BRIGHTNESS], None)?[3] as i64),
            effect: Some(self.tx(&[CMD_GET, ch, V_EFFECT], None)?[3] as i64),
            ..Vals::default()
        };
        if self.kind != Some(Kind::Backlight) {
            out.speed = Some(self.tx(&[CMD_GET, ch, V_SPEED], None)?[3] as i64);
            let color = self.tx(&[CMD_GET, ch, V_COLOR], None)?;
            out.hue = Some(color[3] as i64);
            out.saturation = Some(color[4] as i64);
        }
        self.last = Some(out);
        Ok(out)
    }

    /// Set the values of LOOK that differ; returns how many were sent.
    pub fn write(&mut self, look: &Vals, current: Option<Vals>) -> Result<usize, DevErr> {
        let Some(ch) = self.channel else {
            return Ok(0);
        };
        let mut cur = match current {
            Some(c) => c,
            None => self.read()?,
        };
        let mut sent = 0;
        // Unknown until every value below is through.
        self.last = None;
        let b = |v: i64| v.clamp(0, 255) as u8;
        if let Some(e) = look.effect {
            if cur.effect != Some(e) {
                self.tx(&[CMD_SET, ch, V_EFFECT, b(e)], None)?;
                sent += 1;
            }
        }
        if self.kind != Some(Kind::Backlight) {
            if let Some(h) = look.hue {
                if (cur.hue, cur.saturation) != (Some(h), look.saturation) {
                    let s = look.saturation.unwrap_or(0);
                    self.tx(&[CMD_SET, ch, V_COLOR, b(h), b(s)], None)?;
                    sent += 1;
                }
            }
            if let Some(s) = look.speed {
                if cur.speed != Some(s) {
                    self.tx(&[CMD_SET, ch, V_SPEED, b(s)], None)?;
                    sent += 1;
                }
            }
        }
        if let Some(br) = look.brightness {
            if (cur.brightness.unwrap_or(-9) - br).abs() > 2 {
                self.tx(&[CMD_SET, ch, V_BRIGHTNESS, b(br)], None)?;
                sent += 1;
            }
        }
        cur.overlay(look);
        self.last = Some(cur);
        Ok(sent)
    }

    pub fn save(&mut self) -> Result<(), DevErr> {
        if let Some(ch) = self.channel {
            self.tx(&[CMD_SAVE, ch], None)?;
        }
        Ok(())
    }
}

fn read_text(path: &str) -> String {
    std::fs::read(path)
        .map(|b| String::from_utf8_lossy(&b).into_owned())
        .unwrap_or_default()
}

pub fn device_at(name: &str) -> Option<Device> {
    let base = format!("{}/class/hidraw/{}/device", env().sys, name);
    let descriptor = std::fs::read(format!("{base}/report_descriptor")).ok()?;
    if !is_via(&descriptor) {
        return None;
    }
    let uevent = read_text(&format!("{base}/uevent"));
    let mut info: Vec<(&str, &str)> = Vec::new();
    for line in splitlines(&uevent) {
        if let Some((k, v)) = line.split_once('=') {
            match info.iter_mut().find(|(n, _)| *n == k) {
                Some(slot) => slot.1 = v,
                None => info.push((k, v)),
            }
        }
    }
    let get = |k: &str| {
        info.iter()
            .find(|(n, _)| *n == k)
            .map(|(_, v)| *v)
            .unwrap_or("")
    };
    let (mut vid, mut pid) = (0, 0);
    let parts: Vec<&str> = get("HID_ID").split(':').collect();
    if parts.len() == 3 {
        if let (Some(v), Some(p)) = (
            super::value::py_int16(parts[1]),
            super::value::py_int16(parts[2]),
        ) {
            vid = v.clamp(0, u32::MAX as i64) as u32;
            pid = p.clamp(0, u32::MAX as i64) as u32;
        }
    }
    let mut product = py_strip(get("HID_NAME")).to_string();
    // "Keychron Keychron K1 Ultra 8K": the vendor is repeated in the name.
    if let Some((first, rest)) = product.split_once(' ') {
        if rest.starts_with(&format!("{first} ")) {
            product = rest.to_string();
        }
    }
    Some(Device::new(
        name,
        vid,
        pid,
        py_strip(get("HID_UNIQ")),
        &product,
    ))
}

pub fn hidraw_names() -> Vec<String> {
    let Ok(rd) = std::fs::read_dir(format!("{}/class/hidraw", env().sys)) else {
        return Vec::new();
    };
    let mut names: Vec<String> = rd
        .filter_map(|e| e.ok())
        .map(|e| e.file_name().to_string_lossy().into_owned())
        .filter(|n| n.starts_with("hidraw"))
        .collect();
    let num = |n: &String| -> u64 {
        let d = &n[6..];
        if !d.is_empty() && d.bytes().all(|c| c.is_ascii_digit()) {
            d.parse().unwrap_or(u64::MAX)
        } else {
            0
        }
    };
    names.sort_by_key(num);
    names
}

pub fn find_devices() -> Vec<Device> {
    hidraw_names().iter().filter_map(|n| device_at(n)).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn hex(s: &str) -> Vec<u8> {
        (0..s.len())
            .step_by(2)
            .map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap())
            .collect()
    }

    #[test]
    fn via_descriptor() {
        // QMK raw HID: Usage Page (0xFF60), Usage (0x61), Collection, ...
        assert!(is_via(&hex(
            "0660ff0961a101097515002600ff95208102096215002600ff95209102c0"
        )));
        assert!(!is_via(&hex(
            "05010906a101050719e029e71500250175019508810295017508810305081901290595057501910295017503910395067508150025650507190029658100c0"
        )));
        assert!(is_via(&hex("0b610060ffa101c0")), "extended usage");
        assert!(!is_via(&hex("0660ff0962a101c0")), "other vendor usage");
        assert!(!is_via(&hex("fe")));
        assert!(!is_via(&hex("06")));
    }

    #[test]
    fn effect_names() {
        use super::super::value::Value;
        let mut d = Device::new("hidraw1", 0x3434, 0x1611, "", "K1");
        d.kind = Some(Kind::RgbMatrix);
        let s = |t: &str| Value::Str(t.into());
        assert_eq!(d.effect_number(&s("breathing")), (2, None));
        assert_eq!(d.effect_number(&s("Cycle Left Right")), (5, None));
        assert_eq!(d.effect_number(&s("rainbow")), (5, None));
        assert_eq!(d.effect_number(&Value::Int(7)), (7, None));
        assert_eq!(d.effect_number(&Value::Int(700)), (255, None));
        assert_eq!(d.effect_number(&s("300")), (255, None));
        assert_eq!(d.effect_name(5), "cycle-left-right");
        assert_eq!(d.effect_name(99), "effect-99");
        let mut g = Device::new("hidraw2", 0xfeed, 1, "", "Other");
        g.kind = Some(Kind::RgbMatrix);
        let (n, note) = g.effect_number(&s("breathing"));
        assert!(
            n == 1 && note.is_some(),
            "unknown effects fall back to solid"
        );
        assert_eq!(
            g.effect_number(&Value::Bool(true)).1.as_deref(),
            Some("effect true is not known for this keyboard; using solid")
        );
        g.kind = Some(Kind::Backlight);
        assert_eq!(g.effect_number(&s("breathing")), (1, None));
        assert_eq!(g.effect_name(0), "solid");
        assert_eq!(g.effect_name(3), "breathing");
    }
}
