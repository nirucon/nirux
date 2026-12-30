//! The idle clock of the keyboard lighting (`idle_off_minutes`): how long
//! nobody has touched the computer, and whether the display is off.
//!
//! A small X11 client of its own on the local socket of $DISPLAY, so
//! nirux-core needs no X library: the connection setup (with the
//! MIT-MAGIC-COOKIE-1 from $XAUTHORITY or ~/.Xauthority) and three
//! extensions:
//!
//!   - XInputExtension 2.1 or later: raw key, button, motion and touch events
//!     on the root window, the same clock as niruidle. They reach the root
//!     whatever holds a grab (the locker, the screensaver), and a program
//!     cannot reset them: `XResetScreenSaver`, which a browser calls while a
//!     video plays, is not input.
//!   - MIT-SCREEN-SAVER: the X server's own idle time, once at the start (the
//!     input before the clock ran) and as the clock when XInput 2 is missing.
//!   - DPMS: whether the display is on, in standby, suspended or off.
//!
//! The socket is read at once while the keyboard is dark, so the first key
//! or mouse movement lights it again within milliseconds; while it is lit,
//! at most once a second, so typing and moving the mouse cost next to
//! nothing. Every request has a deadline: an X server that stops answering
//! or goes away ends the clock, and the keyboard simply stays lit.
//!
//! Test hook: NIRUX_KB_DPMS names a file that holds the DPMS level (on,
//! standby, suspend or off) in place of asking the X server.

use super::sys;
use std::io::{Read, Write};
use std::os::fd::{AsRawFd, RawFd};
use std::os::unix::net::UnixStream;

/// Seconds an X request may take.
const TIMEOUT: f64 = 1.0;
/// While the keyboard is lit, input events are read at most this often.
const LIT_READ: f64 = 1.0;
/// Without XInput 2, the X idle time is asked this often while dark.
const DARK_POLL: f64 = 0.25;
/// XI2 RawKeyPress, RawButtonPress, RawMotion and RawTouchBegin.
const RAW_EVENTS: [u16; 4] = [13, 15, 17, 22];
const GENERIC_EVENT: u8 = 35;
/// XIAllMasterDevices.
const ALL_MASTER: u16 = 1;

/// Why the keyboard is dark.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Dark {
    /// No input for `idle_off_minutes`.
    Input,
    /// The display is off (DPMS standby, suspend or off).
    Display,
}

fn pad(n: usize) -> usize {
    (4 - n % 4) % 4
}

fn u16at(b: &[u8], o: usize) -> Option<u16> {
    Some(u16::from_le_bytes(b.get(o..o + 2)?.try_into().ok()?))
}

fn u32at(b: &[u8], o: usize) -> Option<u32> {
    Some(u32::from_le_bytes(b.get(o..o + 4)?.try_into().ok()?))
}

/// ":0", ":0.1" or "unix:0": (display number, screen). A display on another
/// host (TCP, SSH X forwarding) is None: its idle time is not this
/// computer's.
pub fn parse_display(text: &str) -> Option<(u32, usize)> {
    let (host, rest) = text.rsplit_once(':')?;
    if !(host.is_empty() || host == "unix") {
        return None;
    }
    let (number, screen) = match rest.split_once('.') {
        Some((n, s)) => (n, s.parse().ok()?),
        None => (rest, 0),
    };
    Some((number.parse().ok()?, screen))
}

fn auth_field<'a>(data: &'a [u8], i: &mut usize) -> Option<&'a [u8]> {
    let n = u16::from_be_bytes(data.get(*i..*i + 2)?.try_into().ok()?) as usize;
    let field = data.get(*i + 2..*i + 2 + n)?;
    *i += 2 + n;
    Some(field)
}

/// The MIT-MAGIC-COOKIE-1 for local display NUMBER in an Xauthority file:
/// a local entry for HOSTNAME or a wildcard one, as Xlib takes it, else any
/// local entry for the display (a host renamed since the login).
pub fn find_cookie(data: &[u8], hostname: &[u8], number: u32) -> Option<Vec<u8>> {
    let number = number.to_string();
    let mut fallback = None;
    let mut i = 0;
    while i + 2 <= data.len() {
        let family = u16::from_be_bytes([data[i], data[i + 1]]);
        i += 2;
        let (Some(addr), Some(num), Some(name), Some(cookie)) = (
            auth_field(data, &mut i),
            auth_field(data, &mut i),
            auth_field(data, &mut i),
            auth_field(data, &mut i),
        ) else {
            break;
        };
        if name != b"MIT-MAGIC-COOKIE-1" || !(num.is_empty() || num == number.as_bytes()) {
            continue;
        }
        match family {
            0xFFFF => return Some(cookie.to_vec()),
            256 if addr == hostname => return Some(cookie.to_vec()),
            256 => {
                fallback.get_or_insert_with(|| cookie.to_vec());
            }
            _ => {}
        }
    }
    fallback
}

/// The connection setup request (little endian, protocol 11.0).
pub fn setup_request(cookie: Option<&[u8]>) -> Vec<u8> {
    let (name, data): (&[u8], &[u8]) = match cookie {
        Some(c) => (b"MIT-MAGIC-COOKIE-1", c),
        None => (b"", b""),
    };
    let mut b = vec![b'l', 0, 11, 0, 0, 0];
    b.extend((name.len() as u16).to_le_bytes());
    b.extend((data.len() as u16).to_le_bytes());
    b.extend([0, 0]);
    b.extend(name);
    b.extend(vec![0; pad(name.len())]);
    b.extend(data);
    b.extend(vec![0; pad(data.len())]);
    b
}

/// The root window of SCREEN in the additional data of a setup reply.
pub fn setup_root(add: &[u8], screen: usize) -> Option<u32> {
    let vendor = u16at(add, 16)? as usize;
    let screens = *add.get(20)? as usize;
    let formats = *add.get(21)? as usize;
    if screen >= screens {
        return None;
    }
    let mut o = 32 + vendor + pad(vendor) + 8 * formats;
    for _ in 0..screen {
        let depths = *add.get(o + 39)?;
        o += 40;
        for _ in 0..depths {
            o += 8 + 24 * u16at(add, o + 2)? as usize;
        }
    }
    u32at(add, o)
}

fn hostname() -> Vec<u8> {
    let mut buf = [0u8; 256];
    // SAFETY: buf is valid for its length; gethostname writes at most that.
    if unsafe { libc::gethostname(buf.as_mut_ptr().cast(), buf.len()) } != 0 {
        return Vec::new();
    }
    buf.split(|&b| b == 0).next().unwrap_or(&[]).to_vec()
}

fn xauthority() -> Option<Vec<u8>> {
    let path = super::nonempty("XAUTHORITY")
        .or_else(|| super::nonempty("HOME").map(|h| super::join(&h, ".Xauthority")))?;
    std::fs::read(path).ok()
}

/// One unit the X server sent.
enum Unit {
    Reply(u16, Vec<u8>),
    Error(u16, u8),
    Event,
}

/// A connection to the X server, for the three questions above.
pub struct Client {
    sock: UnixStream,
    seq: u16,
    buf: Vec<u8>,
    root: u32,
    saver: Option<u8>,
    dpms: Option<u8>,
    /// The XInput major opcode, once raw events are selected.
    xi: Option<u8>,
    /// A raw input event was read.
    input: bool,
}

impl Client {
    /// Connect to DISPLAY (local only).
    pub fn connect(display: &str) -> Result<Client, String> {
        let (number, screen) =
            parse_display(display).ok_or_else(|| format!("{display} is not a local display"))?;
        let path = format!("/tmp/.X11-unix/X{number}");
        let sock = connect_abstract(&path)
            .or_else(|_| UnixStream::connect(&path))
            .map_err(|e| format!("cannot connect to {display}: {e}"))?;
        let t = Some(std::time::Duration::from_secs_f64(TIMEOUT));
        let _ = sock.set_write_timeout(t);
        let mut c = Client {
            sock,
            seq: 0,
            buf: Vec::new(),
            root: 0,
            saver: None,
            dpms: None,
            xi: None,
            input: false,
        };
        let cookie = xauthority().and_then(|a| find_cookie(&a, &hostname(), number));
        c.send(&setup_request(cookie.as_deref()))?;
        let deadline = sys::monotonic() + TIMEOUT;
        let need = |b: &Vec<u8>| -> Option<usize> {
            (b.len() >= 8).then(|| 8 + 4 * u16at(b, 6).unwrap_or(0) as usize)
        };
        while need(&c.buf).is_none_or(|n| c.buf.len() < n) {
            c.fill_until(deadline, "the connection setup")?;
        }
        let n = need(&c.buf).unwrap_or(8);
        let reply: Vec<u8> = c.buf.drain(..n).collect();
        if reply[0] != 1 {
            let len = (reply[1] as usize).min(reply.len().saturating_sub(8));
            return Err(format!(
                "{display} refused the connection: {}",
                String::from_utf8_lossy(&reply[8..8 + len]).trim()
            ));
        }
        c.root = setup_root(&reply[8..], screen)
            .ok_or_else(|| format!("{display} has no screen {screen}"))?;
        c.saver = c.extension("MIT-SCREEN-SAVER")?;
        c.dpms = c.extension("DPMS")?;
        if let Some(xi) = c.extension("XInputExtension")? {
            if c.select_raw(xi).is_ok() {
                c.xi = Some(xi);
            }
        }
        Ok(c)
    }

    pub fn fd(&self) -> RawFd {
        self.sock.as_raw_fd()
    }

    /// Raw XInput 2 events arrive (the clock of niruidle).
    pub fn raw_events(&self) -> bool {
        self.xi.is_some()
    }

    fn send(&mut self, bytes: &[u8]) -> Result<(), String> {
        self.sock
            .write_all(bytes)
            .map_err(|e| format!("cannot write to the X server: {e}"))
    }

    /// Read what is there now; Ok(false) when nothing is.
    fn fill_now(&mut self) -> Result<bool, String> {
        if sys::poll_read(&[self.fd()], 0.0).is_empty() {
            return Ok(false);
        }
        self.read_some()
    }

    /// Wait until DEADLINE for more to read (WHAT names it in the error).
    fn fill_until(&mut self, deadline: f64, what: &str) -> Result<(), String> {
        let left = deadline - sys::monotonic();
        if left <= 0.0 || sys::poll_read(&[self.fd()], left).is_empty() {
            return Err(format!("the X server did not answer ({what})"));
        }
        self.read_some().map(|_| ())
    }

    fn read_some(&mut self) -> Result<bool, String> {
        let mut chunk = [0u8; 16384];
        match self.sock.read(&mut chunk) {
            Ok(0) => Err("the X server closed the connection".into()),
            Ok(n) => {
                self.buf.extend_from_slice(&chunk[..n]);
                Ok(true)
            }
            Err(e)
                if matches!(
                    e.kind(),
                    std::io::ErrorKind::WouldBlock | std::io::ErrorKind::Interrupted
                ) =>
            {
                Ok(false)
            }
            Err(e) => Err(format!("cannot read from the X server: {e}")),
        }
    }

    /// The next complete unit in the buffer; raw input events set `input`.
    fn next_unit(&mut self) -> Option<Unit> {
        if self.buf.len() < 32 {
            return None;
        }
        let kind = self.buf[0] & 0x7F;
        let len = if self.buf[0] == 1 || kind == GENERIC_EVENT {
            32 + 4 * u32at(&self.buf, 4)? as usize
        } else {
            32
        };
        if self.buf.len() < len {
            return None;
        }
        let unit: Vec<u8> = self.buf.drain(..len).collect();
        let seq = u16at(&unit, 2).unwrap_or(0);
        Some(match unit[0] {
            0 => Unit::Error(seq, unit[1]),
            1 => Unit::Reply(seq, unit),
            _ => {
                if kind == GENERIC_EVENT
                    && Some(unit[1]) == self.xi
                    && u16at(&unit, 8).is_some_and(|t| RAW_EVENTS.contains(&t))
                {
                    self.input = true;
                }
                Unit::Event
            }
        })
    }

    /// Send REQUEST and wait for its reply. VOID_FIRST: the request before
    /// it had no reply; an X error for that one fails this too.
    fn request(&mut self, req: &[u8], void_first: bool) -> Result<Vec<u8>, String> {
        self.send(req)?;
        self.seq = self.seq.wrapping_add(1);
        let seq = self.seq;
        let before = seq.wrapping_sub(1);
        let deadline = sys::monotonic() + TIMEOUT;
        loop {
            while let Some(u) = self.next_unit() {
                match u {
                    Unit::Reply(s, d) if s == seq => return Ok(d),
                    Unit::Error(s, code) if s == seq || (void_first && s == before) => {
                        return Err(format!("X error {code}"));
                    }
                    _ => {}
                }
            }
            self.fill_until(deadline, "a request")?;
        }
    }

    /// The major opcode of extension NAME, or None when the server has not
    /// got it.
    fn extension(&mut self, name: &str) -> Result<Option<u8>, String> {
        let n = name.len();
        let mut r = vec![98, 0];
        r.extend((((8 + n + pad(n)) / 4) as u16).to_le_bytes());
        r.extend((n as u16).to_le_bytes());
        r.extend([0, 0]);
        r.extend(name.as_bytes());
        r.extend(vec![0; pad(n)]);
        let d = self.request(&r, false)?;
        Ok((d.get(8) == Some(&1)).then(|| d[9]))
    }

    /// XIQueryVersion 2.2, then raw events from all master devices on the
    /// root window.
    fn select_raw(&mut self, xi: u8) -> Result<(), String> {
        let mut q = vec![xi, 47, 2, 0];
        q.extend(2u16.to_le_bytes());
        q.extend(2u16.to_le_bytes());
        let d = self.request(&q, false)?;
        let version = (u16at(&d, 8).unwrap_or(0), u16at(&d, 10).unwrap_or(0));
        if version < (2, 1) {
            return Err("XInput 2.1 is missing".into());
        }
        let mask: u32 = RAW_EVENTS.iter().fold(0, |m, e| m | 1 << e);
        let mut s = vec![xi, 46, 5, 0];
        s.extend(self.root.to_le_bytes());
        s.extend(1u16.to_le_bytes());
        s.extend([0, 0]);
        s.extend(ALL_MASTER.to_le_bytes());
        s.extend(1u16.to_le_bytes());
        s.extend(mask.to_le_bytes());
        self.send(&s)?;
        self.seq = self.seq.wrapping_add(1);
        // GetInputFocus: a round trip that reports an error of the select.
        self.request(&[43, 0, 1, 0], true).map(|_| ())
    }

    /// Milliseconds since the last input, as the X server counts it.
    pub fn x_idle_ms(&mut self) -> Result<Option<u32>, String> {
        let Some(op) = self.saver else {
            return Ok(None);
        };
        let mut r = vec![op, 1, 2, 0];
        r.extend(self.root.to_le_bytes());
        Ok(u32at(&self.request(&r, false)?, 16))
    }

    /// The DPMS level: 0 on, 1 standby, 2 suspend, 3 off (0 when DPMS is
    /// disabled or missing).
    pub fn dpms_level(&mut self) -> Result<u16, String> {
        let Some(op) = self.dpms else {
            return Ok(0);
        };
        let d = self.request(&[op, 7, 1, 0], false)?;
        Ok(if d.get(10).copied().unwrap_or(0) == 0 {
            0
        } else {
            u16at(&d, 8).unwrap_or(0)
        })
    }

    /// Read every event there is now; true when raw input was among them
    /// (or read during a request since the last call).
    pub fn take_input(&mut self) -> Result<bool, String> {
        while self.fill_now()? {
            while self.next_unit().is_some() {}
        }
        while self.next_unit().is_some() {}
        Ok(std::mem::take(&mut self.input))
    }
}

fn connect_abstract(path: &str) -> std::io::Result<UnixStream> {
    use std::os::linux::net::SocketAddrExt;
    let addr = std::os::unix::net::SocketAddr::from_abstract_name(path.as_bytes())?;
    UnixStream::connect_addr(&addr)
}

/// The DPMS level from the test hook's file.
fn hook_level(path: &str) -> u16 {
    match std::fs::read_to_string(path).unwrap_or_default().trim() {
        "standby" => 1,
        "suspend" => 2,
        "off" => 3,
        _ => 0,
    }
}

/// Dark or not from the clock's readings at NOW: the display off since
/// DPMS_OFF_AT with no input after it, or no input for AFTER seconds.
pub fn dark_from(now: f64, last_input: f64, dpms_off_at: Option<f64>, after: f64) -> Option<Dark> {
    if after <= 0.0 {
        return None;
    }
    // Input read in the same look as the display off came before it.
    if dpms_off_at.is_some_and(|t| last_input <= t) {
        return Some(Dark::Display);
    }
    (now - last_input >= after).then_some(Dark::Input)
}

/// The idle clock: the X connection and what it has seen.
pub struct IdleClock {
    x: Client,
    /// Monotonic time of the last input.
    last_input: f64,
    /// When the display was first seen off (None while it is on).
    dpms_off_at: Option<f64>,
    /// While lit and the user is active: the next read of input events.
    next_read: Option<f64>,
    /// While dark without raw events: the next look at the X idle time.
    next_poll: Option<f64>,
    dpms_hook: Option<String>,
    lost: bool,
}

impl IdleClock {
    pub fn connect(display: &str) -> Result<IdleClock, String> {
        let mut x = Client::connect(display)?;
        let now = sys::monotonic();
        let idle = x.x_idle_ms()?.unwrap_or(0) as f64 / 1000.0;
        if !x.raw_events() && x.saver.is_none() {
            return Err(format!(
                "{display} has neither XInput 2 nor MIT-SCREEN-SAVER"
            ));
        }
        Ok(IdleClock {
            x,
            last_input: now - idle,
            dpms_off_at: None,
            next_read: None,
            next_poll: None,
            dpms_hook: super::nonempty("NIRUX_KB_DPMS"),
            lost: false,
        })
    }

    /// The clock broke (the X server went away or stopped answering).
    pub fn lost(&self) -> bool {
        self.lost
    }

    /// What the idle time comes from, for the log.
    pub fn source(&self) -> &'static str {
        if self.x.raw_events() {
            "XInput 2 raw events"
        } else {
            "the X server's idle time"
        }
    }

    /// The fd to wait on: always while DARK (the first input relights),
    /// while lit only between reads.
    pub fn poll_fd(&self, dark: bool) -> Option<RawFd> {
        if self.lost || !self.x.raw_events() || (!dark && self.next_read.is_some()) {
            return None;
        }
        Some(self.x.fd())
    }

    pub fn deadline(&self, dark: bool) -> Option<f64> {
        if self.lost {
            return None;
        }
        if dark {
            self.next_poll
        } else {
            self.next_read
        }
    }

    fn fail(&mut self, err: &str) {
        if !self.lost {
            super::log(&format!(
                "idle clock stopped ({err}); the keyboard stays lit"
            ));
        }
        self.lost = true;
    }

    fn read_input(&mut self, now: f64) -> bool {
        match self.x.take_input() {
            Ok(true) => {
                self.last_input = now;
                true
            }
            Ok(false) => false,
            Err(e) => {
                self.fail(&e);
                false
            }
        }
    }

    /// After a wait: read what arrived. True when the lighting should be
    /// looked at again now (input while DARK, or the idle time is due).
    pub fn service(&mut self, now: f64, ready: &[RawFd], dark: bool) -> bool {
        if self.lost {
            return false;
        }
        if !self.x.raw_events() {
            if dark && self.next_poll.is_some_and(|t| now >= t) {
                self.next_poll = None;
                return true;
            }
            return false;
        }
        let due = self.next_read.is_some_and(|t| now >= t);
        if !ready.contains(&self.x.fd()) && !due {
            return false;
        }
        let input = self.read_input(now);
        if dark {
            self.next_read = None;
            return input;
        }
        // Lit: while input keeps coming, read once a second.
        self.next_read = input.then_some(now + LIT_READ);
        false
    }

    /// Dark or not now, for AFTER seconds without input (0: never).
    pub fn state(&mut self, now: f64, after: f64) -> Option<Dark> {
        if self.lost || after <= 0.0 {
            return None;
        }
        if self.x.raw_events() {
            self.read_input(now);
        } else {
            match self.x.x_idle_ms() {
                Ok(Some(ms)) => self.last_input = self.last_input.max(now - ms as f64 / 1000.0),
                Ok(None) => {}
                Err(e) => self.fail(&e),
            }
        }
        let level = match &self.dpms_hook {
            Some(p) => hook_level(p),
            None => match self.x.dpms_level() {
                Ok(l) => l,
                Err(e) => {
                    self.fail(&e);
                    0
                }
            },
        };
        if self.lost {
            return None;
        }
        if level == 0 {
            self.dpms_off_at = None;
        } else if self.dpms_off_at.is_none() {
            self.dpms_off_at = Some(now);
        }
        let dark = dark_from(now, self.last_input, self.dpms_off_at, after);
        if dark.is_some() && !self.x.raw_events() {
            self.next_poll = Some(now + DARK_POLL);
        }
        dark
    }

    /// Seconds since the last input.
    pub fn idle_for(&self, now: f64) -> f64 {
        (now - self.last_input).max(0.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn displays() {
        assert_eq!(parse_display(":0"), Some((0, 0)));
        assert_eq!(parse_display(":1.2"), Some((1, 2)));
        assert_eq!(parse_display("unix:3"), Some((3, 0)));
        assert_eq!(parse_display("localhost:10.0"), None, "SSH X forwarding");
        assert_eq!(parse_display("::1:0"), None);
        assert_eq!(parse_display(":x"), None);
        assert_eq!(parse_display("0"), None);
    }

    fn entry(family: u16, addr: &[u8], num: &[u8], name: &[u8], data: &[u8]) -> Vec<u8> {
        let mut b = family.to_be_bytes().to_vec();
        for f in [addr, num, name, data] {
            b.extend((f.len() as u16).to_be_bytes());
            b.extend(f);
        }
        b
    }

    #[test]
    fn xauthority_cookies() {
        let m = b"MIT-MAGIC-COOKIE-1";
        let mut file = entry(256, b"other", b"0", m, b"old");
        file.extend(entry(256, b"urdr", b"1", m, b"one"));
        file.extend(entry(256, b"urdr", b"0", b"XDM-AUTHORIZATION-1", b"xdm"));
        file.extend(entry(256, b"urdr", b"0", m, b"zero"));
        assert_eq!(
            find_cookie(&file, b"urdr", 0).as_deref(),
            Some(&b"zero"[..])
        );
        assert_eq!(find_cookie(&file, b"urdr", 1).as_deref(), Some(&b"one"[..]));
        assert_eq!(
            find_cookie(&file, b"renamed", 0).as_deref(),
            Some(&b"old"[..]),
            "any local entry when the host name changed"
        );
        let wild = entry(0xFFFF, b"", b"", m, b"wild");
        assert_eq!(find_cookie(&wild, b"x", 7).as_deref(), Some(&b"wild"[..]));
        assert_eq!(find_cookie(&file, b"urdr", 5), None);
        assert_eq!(find_cookie(&file[..5], b"urdr", 0), None, "a cut file");
        assert_eq!(find_cookie(&[], b"urdr", 0), None);
    }

    #[test]
    fn setup() {
        let r = setup_request(Some(b"0123456789abcdef"));
        assert_eq!(&r[..12], &[b'l', 0, 11, 0, 0, 0, 18, 0, 16, 0, 0, 0]);
        assert_eq!(r.len(), 12 + 20 + 16);
        assert_eq!(&r[12..30], b"MIT-MAGIC-COOKIE-1");
        assert_eq!(setup_request(None).len(), 12);
        // Additional data: vendor "Xvfb" (4), one format, two screens; the
        // first has one depth with two visuals.
        let mut add = vec![0u8; 32];
        add[16] = 4;
        add[20] = 2;
        add[21] = 1;
        add.extend(b"Xvfb");
        add.extend([0u8; 8]);
        let mut s0 = vec![0u8; 40];
        s0[..4].copy_from_slice(&0x111u32.to_le_bytes());
        s0[39] = 1;
        add.extend(&s0);
        add.extend([24, 0, 2, 0, 0, 0, 0, 0]);
        add.extend([0u8; 48]);
        let mut s1 = vec![0u8; 40];
        s1[..4].copy_from_slice(&0x222u32.to_le_bytes());
        add.extend(&s1);
        assert_eq!(setup_root(&add, 0), Some(0x111));
        assert_eq!(setup_root(&add, 1), Some(0x222));
        assert_eq!(setup_root(&add, 2), None);
        assert_eq!(setup_root(&add[..40], 1), None, "short data");
    }

    #[test]
    fn darkness() {
        // Five minutes without input; the display off counts only when no
        // input came after it was seen off.
        assert_eq!(dark_from(1000.0, 800.0, None, 300.0), None);
        assert_eq!(dark_from(1100.0, 800.0, None, 300.0), Some(Dark::Input));
        assert_eq!(
            dark_from(1000.0, 990.0, Some(995.0), 300.0),
            Some(Dark::Display)
        );
        assert_eq!(
            dark_from(1000.0, 999.0, Some(995.0), 300.0),
            None,
            "input wakes it"
        );
        assert_eq!(
            dark_from(995.0, 995.0, Some(995.0), 300.0),
            Some(Dark::Display)
        );
        assert_eq!(
            dark_from(1400.0, 999.0, Some(995.0), 300.0),
            Some(Dark::Input)
        );
        assert_eq!(dark_from(9999.0, 0.0, Some(1.0), 0.0), None, "0: never");
    }

    #[test]
    fn units() {
        // Raw input events count, other events and replies do not; a reply
        // with extra data is read whole.
        let (a, _b) = UnixStream::pair().unwrap();
        let mut c = Client {
            sock: a,
            seq: 0,
            buf: Vec::new(),
            root: 1,
            saver: None,
            dpms: None,
            xi: Some(131),
            input: false,
        };
        let mut generic = vec![0u8; 32 + 8];
        generic[0] = GENERIC_EVENT;
        generic[1] = 131;
        generic[4] = 2;
        generic[8] = 17;
        let mut other = generic.clone();
        other[8] = 11; // XI_Enter: not input
        let mut reply = vec![0u8; 36];
        reply[0] = 1;
        reply[2] = 5;
        reply[4] = 1;
        let mut key = vec![0u8; 32];
        key[0] = 2; // a core KeyPress (not selected, never counted)
        c.buf.extend(&other);
        c.buf.extend(&reply);
        c.buf.extend(&key);
        assert!(matches!(c.next_unit(), Some(Unit::Event)));
        assert!(matches!(c.next_unit(), Some(Unit::Reply(5, d)) if d.len() == 36));
        assert!(matches!(c.next_unit(), Some(Unit::Event)));
        assert!(!c.input);
        c.buf.extend(&generic[..20]);
        assert!(c.next_unit().is_none(), "half an event waits");
        c.buf.extend(&generic[20..]);
        assert!(matches!(c.next_unit(), Some(Unit::Event)));
        assert!(c.input);
        let mut err = vec![0u8; 32];
        err[1] = 2;
        err[2] = 9;
        c.buf.extend(&err);
        assert!(matches!(c.next_unit(), Some(Unit::Error(9, 2))));
    }
}
