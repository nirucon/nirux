//! The probe's view of an X server: map, property and damage events, and
//! keys typed through XTEST.

use std::os::fd::AsRawFd;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::time::{Duration, Instant};

use x11rb::connection::Connection;
use x11rb::protocol::damage::{self, ConnectionExt as _, ReportLevel};
use x11rb::protocol::xproto::{
    self, AtomEnum, ChangeWindowAttributesAux, ConnectionExt as _, EventMask, MapState, Window,
};
use x11rb::protocol::xtest::ConnectionExt as _;
use x11rb::protocol::Event;
use x11rb::rust_connection::{DefaultStream, RustConnection};

use crate::boot_ms;

type R<T> = Result<T, String>;

fn e<E: std::fmt::Display>(err: E) -> String {
    err.to_string()
}

/// The MIT cookie for DISPLAY in an Xauthority file.
fn cookie(path: &Path, display: u32) -> Option<(Vec<u8>, Vec<u8>)> {
    let data = std::fs::read(path).ok()?;
    let mut i = 0;
    let mut first = None;
    let field = |i: &mut usize| -> Option<Vec<u8>> {
        let len = u16::from_be_bytes([*data.get(*i)?, *data.get(*i + 1)?]) as usize;
        let v = data.get(*i + 2..*i + 2 + len)?.to_vec();
        *i += 2 + len;
        Some(v)
    };
    while i + 2 <= data.len() {
        i += 2; // family
        let _addr = field(&mut i)?;
        let number = field(&mut i)?;
        let name = field(&mut i)?;
        let value = field(&mut i)?;
        if name != b"MIT-MAGIC-COOKIE-1" {
            continue;
        }
        if number == display.to_string().as_bytes() {
            return Some((name, value));
        }
        first.get_or_insert((name, value));
    }
    first
}

/// A rectangle on the screen.
#[derive(Clone, Copy, Debug, Default)]
pub struct Rect {
    pub x: i32,
    pub y: i32,
    pub w: i32,
    pub h: i32,
}

impl Rect {
    fn meets(&self, o: &Rect) -> bool {
        self.x < o.x + o.w && o.x < self.x + self.w && self.y < o.y + o.h && o.y < self.y + self.h
    }
}

/// Something to wait for: a window of a WM_CLASS mapped and then drawn.
#[derive(Clone, Debug)]
pub struct Target {
    pub class: &'static str,
    /// A dock window (_NET_WM_WINDOW_TYPE_DOCK) also matches.
    pub dock: bool,
    pub mapped: Option<f64>,
    pub frame: Option<f64>,
    pub window: Option<Window>,
    pub rect: Rect,
    /// Damage counts only from this request on: the server paints a newly
    /// mapped window's background before the program draws anything, and
    /// that is not its first frame.
    armed: u16,
}

impl Target {
    pub fn new(class: &'static str) -> Self {
        Target {
            class,
            dock: false,
            mapped: None,
            frame: None,
            window: None,
            rect: Rect::default(),
            armed: 0,
        }
    }

    pub fn dock(class: &'static str) -> Self {
        Target {
            dock: true,
            ..Target::new(class)
        }
    }
}

pub struct X {
    pub c: RustConnection,
    pub root: Window,
    damage: Option<damage::Damage>,
    /// Root properties to note the first change of: (atom, name, time).
    pub props: Vec<(u32, &'static str, Option<f64>)>,
    pub unmapped: Vec<Window>,
    /// Every window mapped while the probe watched: (time, WM_CLASS).
    pub maps: Vec<(f64, String)>,
}

impl X {
    pub fn connect(display: u32, auth: Option<&Path>) -> R<X> {
        let s = UnixStream::connect(format!("/tmp/.X11-unix/X{display}")).map_err(e)?;
        let (stream, _) = DefaultStream::from_unix_stream(s).map_err(e)?;
        let (name, data) = auth.and_then(|p| cookie(p, display)).unwrap_or_default();
        let c =
            RustConnection::connect_to_stream_with_auth_info(stream, 0, name, data).map_err(e)?;
        let root = c.setup().roots[0].root;
        c.change_window_attributes(
            root,
            &ChangeWindowAttributesAux::new()
                .event_mask(EventMask::SUBSTRUCTURE_NOTIFY | EventMask::PROPERTY_CHANGE),
        )
        .map_err(e)?;
        // Root damage covers every window drawn on the screen, including the
        // compositor's overlay: the time a frame reaches the screen.
        let damage = if c
            .damage_query_version(1, 1)
            .ok()
            .and_then(|k| k.reply().ok())
            .is_some()
        {
            let id = c.generate_id().map_err(e)?;
            c.damage_create(id, root, ReportLevel::BOUNDING_BOX)
                .map_err(e)?;
            Some(id)
        } else {
            None
        };
        c.flush().map_err(e)?;
        Ok(X {
            c,
            root,
            damage,
            props: Vec::new(),
            unmapped: Vec::new(),
            maps: Vec::new(),
        })
    }

    /// Note the first time a root property is set.
    pub fn watch_prop(&mut self, name: &'static str) -> R<()> {
        let atom = self
            .c
            .intern_atom(false, name.as_bytes())
            .map_err(e)?
            .reply()
            .map_err(e)?
            .atom;
        let set = self
            .c
            .get_property(false, self.root, atom, AtomEnum::ANY, 0, 1)
            .map_err(e)?
            .reply()
            .map(|r| r.type_ != 0)
            .unwrap_or(false);
        self.props
            .push((atom, name, if set { Some(boot_ms()) } else { None }));
        Ok(())
    }

    pub fn prop_time(&self, name: &str) -> Option<f64> {
        self.props.iter().find(|p| p.1 == name).and_then(|p| p.2)
    }

    fn class(&self, w: Window) -> String {
        self.c
            .get_property(false, w, AtomEnum::WM_CLASS, AtomEnum::STRING, 0, 64)
            .ok()
            .and_then(|k| k.reply().ok())
            .map(|r| String::from_utf8_lossy(&r.value).to_lowercase())
            .unwrap_or_default()
    }

    fn is_dock(&self, w: Window) -> bool {
        let (Ok(t), Ok(d)) = (
            self.c.intern_atom(false, b"_NET_WM_WINDOW_TYPE"),
            self.c.intern_atom(false, b"_NET_WM_WINDOW_TYPE_DOCK"),
        ) else {
            return false;
        };
        let (Ok(t), Ok(d)) = (t.reply(), d.reply()) else {
            return false;
        };
        self.c
            .get_property(false, w, t.atom, AtomEnum::ATOM, 0, 16)
            .ok()
            .and_then(|k| k.reply().ok())
            .and_then(|r| r.value32().map(|mut v| v.any(|a| a == d.atom)))
            .unwrap_or(false)
    }

    /// The WM_CLASS of W or of the first window below it that has one.
    fn class_below(&self, w: Window, depth: u32) -> String {
        let c = self.class(w);
        if !c.is_empty() || depth == 0 {
            return c;
        }
        let Some(kids) = self.c.query_tree(w).ok().and_then(|k| k.reply().ok()) else {
            return c;
        };
        kids.children
            .into_iter()
            .map(|k| self.class_below(k, depth - 1))
            .find(|c| !c.is_empty())
            .unwrap_or_default()
    }

    /// W or a window below it (a frame's client) with CLASS in its WM_CLASS
    /// (or, with DOCK, of the dock type).
    fn find(&self, w: Window, class: &str, dock: bool, depth: u32) -> Option<Window> {
        if self.class(w).split('\0').any(|c| c == class) || (dock && self.is_dock(w)) {
            return Some(w);
        }
        if depth == 0 {
            return None;
        }
        let kids = self.c.query_tree(w).ok()?.reply().ok()?.children;
        kids.into_iter()
            .find_map(|k| self.find(k, class, dock, depth - 1))
    }

    fn rect(&self, w: Window) -> Rect {
        let Some(g) = self.c.get_geometry(w).ok().and_then(|k| k.reply().ok()) else {
            return Rect::default();
        };
        let (x, y) = self
            .c
            .translate_coordinates(w, self.root, 0, 0)
            .ok()
            .and_then(|k| k.reply().ok())
            .map(|t| (t.dst_x as i32, t.dst_y as i32))
            .unwrap_or((g.x as i32, g.y as i32));
        Rect {
            x,
            y,
            w: g.width as i32,
            h: g.height as i32,
        }
    }

    /// Windows already on the screen when the probe connected.
    pub fn scan(&mut self, targets: &mut [Target]) {
        let Some(tree) = self
            .c
            .query_tree(self.root)
            .ok()
            .and_then(|k| k.reply().ok())
        else {
            return;
        };
        for w in tree.children {
            let viewable = self
                .c
                .get_window_attributes(w)
                .ok()
                .and_then(|k| k.reply().ok())
                .is_some_and(|a| a.map_state == MapState::VIEWABLE);
            if viewable {
                self.mapped(w, targets, true);
            }
        }
    }

    fn mapped(&mut self, w: Window, targets: &mut [Target], drawn: bool) {
        let now = boot_ms();
        // Sent first, before any question about the window: damage the
        // server reports before this request is the background it painted
        // when the window was mapped, not a frame the program drew.
        let armed = self
            .c
            .get_input_focus()
            .map(|k| k.sequence_number() as u16)
            .unwrap_or(0);
        if self.maps.len() < 100 {
            let class = self.class_below(w, 2).replace('\0', " ");
            self.maps.push((now, class.trim().to_owned()));
        }
        for t in targets.iter_mut().filter(|t| t.mapped.is_none()) {
            if let Some(found) = self.find(w, t.class, t.dock, 2) {
                t.mapped = Some(now);
                t.window = Some(found);
                t.rect = self.rect(found);
                t.armed = armed;
                if drawn || self.damage.is_none() {
                    t.frame = Some(now);
                }
            }
        }
    }

    /// Handle events until DEADLINE or until DONE says so.
    pub fn pump(
        &mut self,
        targets: &mut [Target],
        deadline: Instant,
        done: &dyn Fn(&X, &[Target]) -> bool,
    ) -> R<()> {
        loop {
            if done(self, targets) {
                return Ok(());
            }
            let Some(ev) = self.next(deadline)? else {
                return Ok(());
            };
            match ev {
                Event::MapNotify(m) => self.mapped(m.window, targets, false),
                Event::UnmapNotify(u) => self.unmapped.push(u.window),
                Event::DestroyNotify(d) => self.unmapped.push(d.window),
                Event::PropertyNotify(p) if p.window == self.root => {
                    let now = boot_ms();
                    for prop in self.props.iter_mut().filter(|q| q.0 == p.atom) {
                        prop.2.get_or_insert(now);
                    }
                }
                Event::DamageNotify(d) => {
                    let now = boot_ms();
                    let area = Rect {
                        x: d.area.x as i32,
                        y: d.area.y as i32,
                        w: d.area.width as i32,
                        h: d.area.height as i32,
                    };
                    for t in targets.iter_mut() {
                        let after = (d.sequence.wrapping_sub(t.armed) as i16) >= 0;
                        if t.mapped.is_some() && t.frame.is_none() && after && t.rect.meets(&area) {
                            t.frame = Some(now);
                        }
                    }
                    if let Some(id) = self.damage {
                        self.c.damage_subtract(id, 0u32, 0u32).map_err(e)?;
                        self.c.flush().map_err(e)?;
                    }
                }
                _ => {}
            }
        }
    }

    fn next(&self, deadline: Instant) -> R<Option<Event>> {
        loop {
            if let Some(ev) = self.c.poll_for_event().map_err(e)? {
                return Ok(Some(ev));
            }
            let now = Instant::now();
            if now >= deadline {
                return Ok(None);
            }
            let ms = (deadline - now).as_millis().min(1000) as i32;
            let mut pfd = libc::pollfd {
                fd: self.c.stream().as_raw_fd(),
                events: libc::POLLIN,
                revents: 0,
            };
            // SAFETY: one pollfd we own.
            unsafe { libc::poll(&mut pfd, 1, ms) };
        }
    }

    fn keycode(&self, keysym: u32) -> R<u8> {
        let setup = self.c.setup();
        let (min, max) = (setup.min_keycode, setup.max_keycode);
        let map = self
            .c
            .get_keyboard_mapping(min, max - min + 1)
            .map_err(e)?
            .reply()
            .map_err(e)?;
        let per = map.keysyms_per_keycode as usize;
        for (i, chunk) in map.keysyms.chunks(per.max(1)).enumerate() {
            if chunk.first() == Some(&keysym) {
                return Ok(min + i as u8);
            }
        }
        Err(format!("no key for keysym {keysym:#x}"))
    }

    /// Press KEYSYMS in order, then release them in reverse (a chord).
    pub fn chord(&self, keysyms: &[u32]) -> R<()> {
        let codes: Vec<u8> = keysyms.iter().map(|&k| self.keycode(k)).collect::<R<_>>()?;
        for &k in &codes {
            self.c
                .xtest_fake_input(xproto::KEY_PRESS_EVENT, k, 0, self.root, 0, 0, 0)
                .map_err(e)?;
        }
        for &k in codes.iter().rev() {
            self.c
                .xtest_fake_input(xproto::KEY_RELEASE_EVENT, k, 0, self.root, 0, 0, 0)
                .map_err(e)?;
        }
        // A round trip: the server has the keys when this returns.
        self.c.get_input_focus().map_err(e)?.reply().map_err(e)?;
        Ok(())
    }

    /// Type TEXT (lower-case letters and digits) one key at a time.
    pub fn type_text(&self, text: &str) -> R<()> {
        for ch in text.chars() {
            self.chord(&[ch as u32])?;
            std::thread::sleep(Duration::from_millis(25));
        }
        Ok(())
    }

    /// The screen as a binary PPM, for a failed run.
    pub fn screenshot(&self, path: &Path) -> R<()> {
        let s = &self.c.setup().roots[0];
        let (w, h) = (s.width_in_pixels, s.height_in_pixels);
        let img = self
            .c
            .get_image(xproto::ImageFormat::Z_PIXMAP, self.root, 0, 0, w, h, !0)
            .map_err(e)?
            .reply()
            .map_err(e)?;
        let mut out = format!("P6\n{w} {h}\n255\n").into_bytes();
        for px in img.data.chunks(4) {
            if px.len() == 4 {
                out.extend_from_slice(&[px[2], px[1], px[0]]);
            }
        }
        std::fs::write(path, out).map_err(e)
    }
}
