//! D-Bus messages from `dbus-monitor --binary`: just enough of the wire
//! format to see org.freedesktop.Notifications.Notify calls and their
//! urgency.

#[derive(Debug)]
pub struct DBusError(pub String);

fn err<T>(m: &str) -> Result<T, DBusError> {
    Err(DBusError(m.into()))
}

#[derive(Clone, Debug, PartialEq)]
pub enum D {
    Int(i64),
    Float(f64),
    Str(String),
    Bytes(Vec<u8>),
    List(Vec<D>),
    Tuple(Vec<D>),
}

fn align_of(c: u8) -> Option<usize> {
    Some(match c {
        b'y' | b'g' | b'v' => 1,
        b'n' | b'q' => 2,
        b'b' | b'i' | b'u' | b'h' | b's' | b'o' | b'a' => 4,
        b'x' | b't' | b'd' | b'(' | b'{' => 8,
        _ => return None,
    })
}

/// The index just after the single complete type at SIG[i].
fn type_end(sig: &[u8], i: usize, depth: usize) -> Result<usize, DBusError> {
    if depth > 64 {
        return err("signature nested too deep");
    }
    let Some(&c) = sig.get(i) else {
        return err("signature ends early");
    };
    if c == b'a' {
        return type_end(sig, i + 1, depth + 1);
    }
    if c == b'(' || c == b'{' {
        let close = if c == b'(' { b')' } else { b'}' };
        let mut j = i + 1;
        while j < sig.len() && sig[j] != close {
            j = type_end(sig, j, depth + 1)?;
        }
        if j >= sig.len() {
            return err("unbalanced signature");
        }
        return Ok(j + 1);
    }
    if align_of(c).is_none() {
        return Err(DBusError(format!("unknown type {:?}", c as char)));
    }
    Ok(i + 1)
}

pub struct Unmarshal<'a> {
    d: &'a [u8],
    p: usize,
    little: bool,
    depth: usize,
}

impl<'a> Unmarshal<'a> {
    pub fn new(d: &'a [u8], little: bool, pos: usize) -> Self {
        Unmarshal {
            d,
            p: pos,
            little,
            depth: 0,
        }
    }

    fn align(&mut self, n: usize) -> Result<(), DBusError> {
        self.p = self.p.div_ceil(n) * n;
        if self.p > self.d.len() {
            return err("message too short");
        }
        Ok(())
    }

    fn raw(&mut self, size: usize) -> Result<u64, DBusError> {
        self.align(size)?;
        if self.p + size > self.d.len() {
            return err("message too short");
        }
        let b = &self.d[self.p..self.p + size];
        self.p += size;
        let mut v: u64 = 0;
        for k in 0..size {
            let byte = if self.little { b[k] } else { b[size - 1 - k] };
            v |= (byte as u64) << (8 * k);
        }
        Ok(v)
    }

    fn text(&mut self, size: usize) -> Result<String, DBusError> {
        if self.p + size + 1 > self.d.len() {
            return err("message too short");
        }
        let v = String::from_utf8_lossy(&self.d[self.p..self.p + size]).into_owned();
        self.p += size + 1;
        Ok(v)
    }

    /// One value of the type at SIG[i]: (value, index after its type).
    pub fn value(&mut self, sig: &[u8], i: usize) -> Result<(D, usize), DBusError> {
        self.depth += 1;
        if self.depth > 64 {
            return err("message nested too deep");
        }
        let r = self.value_inner(sig, i);
        self.depth -= 1;
        r
    }

    fn value_inner(&mut self, sig: &[u8], i: usize) -> Result<(D, usize), DBusError> {
        let Some(&c) = sig.get(i) else {
            return err("signature ends early");
        };
        let v = match c {
            b'y' => {
                if self.p >= self.d.len() {
                    return err("message too short");
                }
                self.p += 1;
                D::Int(self.d[self.p - 1] as i64)
            }
            b'n' => D::Int(self.raw(2)? as u16 as i16 as i64),
            b'q' => D::Int(self.raw(2)? as i64),
            b'b' | b'u' | b'h' => D::Int(self.raw(4)? as i64),
            b'i' => D::Int(self.raw(4)? as u32 as i32 as i64),
            b'x' => D::Int(self.raw(8)? as i64),
            b't' => {
                let v = self.raw(8)?;
                D::Int(v.min(i64::MAX as u64) as i64)
            }
            b'd' => D::Float(f64::from_bits(self.raw(8)?)),
            b's' | b'o' => {
                let n = self.raw(4)? as usize;
                D::Str(self.text(n)?)
            }
            b'g' => {
                let (D::Int(n), _) = self.value(b"y", 0)? else {
                    unreachable!()
                };
                D::Str(self.text(n as usize)?)
            }
            b'v' => {
                let (D::Str(inner), _) = self.value(b"g", 0)? else {
                    unreachable!()
                };
                let inner = inner.into_bytes();
                if inner.is_empty() || type_end(&inner, 0, 0)? != inner.len() {
                    return err("bad variant");
                }
                self.value(&inner, 0)?.0
            }
            b'a' => {
                let size = self.raw(4)? as usize;
                let end = type_end(sig, i + 1, 0)?;
                let elem = sig[i + 1];
                self.align(align_of(elem).unwrap_or(1))?;
                let stop = self.p + size;
                if stop > self.d.len() {
                    return err("array too long");
                }
                if elem == b'y' {
                    // Bytes (an icon): no loop over them.
                    self.p = stop;
                    return Ok((D::Bytes(self.d[stop - size..stop].to_vec()), end));
                }
                let mut items = Vec::new();
                while self.p < stop {
                    items.push(self.value(sig, i + 1)?.0);
                }
                return Ok((D::List(items), end));
            }
            b'(' | b'{' => {
                self.align(8)?;
                let close = if c == b'(' { b')' } else { b'}' };
                let mut j = i + 1;
                let mut items = Vec::new();
                loop {
                    match sig.get(j) {
                        None => return err("signature ends early"),
                        Some(&x) if x == close => break,
                        Some(_) => {
                            let (v, nj) = self.value(sig, j)?;
                            items.push(v);
                            j = nj;
                        }
                    }
                }
                return Ok((D::Tuple(items), j + 1));
            }
            _ => return Err(DBusError(format!("unknown type {:?}", c as char))),
        };
        Ok((v, i + 1))
    }
}

/// A message's header fields (code, value), last one of a code wins.
pub type Fields = Vec<(i64, D)>;

pub struct Message {
    pub kind: u8,
    pub fields: Fields,
    pub body: Vec<u8>,
    pub little: bool,
}

fn u32_at(buf: &[u8], at: usize, little: bool) -> u64 {
    let b: [u8; 4] = buf[at..at + 4].try_into().unwrap();
    (if little {
        u32::from_le_bytes(b)
    } else {
        u32::from_be_bytes(b)
    }) as u64
}

/// Split whole messages off BUF: (messages, the rest).
pub fn split(mut buf: &[u8]) -> Result<(Vec<Message>, Vec<u8>), DBusError> {
    let mut out = Vec::new();
    while buf.len() >= 16 {
        if buf[0] != b'l' && buf[0] != b'B' {
            return err("not a D-Bus message stream");
        }
        let little = buf[0] == b'l';
        let body_len = u32_at(buf, 4, little);
        let fields_len = u32_at(buf, 12, little);
        let head = (16 + fields_len).div_ceil(8) * 8;
        let total = head + body_len;
        if total > 64 * 1024 * 1024 {
            return err("message too large");
        }
        let (head, total) = (head as usize, total as usize);
        if buf.len() < total {
            break;
        }
        let fields = match Unmarshal::new(&buf[..head], little, 12).value(b"a(yv)", 0) {
            Ok((D::List(items), _)) => items
                .into_iter()
                .filter_map(|t| match t {
                    D::Tuple(mut v) if v.len() == 2 => {
                        let val = v.pop().unwrap();
                        match v.pop().unwrap() {
                            D::Int(code) => Some((code, val)),
                            _ => None,
                        }
                    }
                    _ => None,
                })
                .collect(),
            _ => Vec::new(),
        };
        out.push(Message {
            kind: buf[1],
            fields,
            body: buf[head..total].to_vec(),
            little,
        });
        buf = &buf[total..];
    }
    Ok((out, buf.to_vec()))
}

fn field(fields: &Fields, code: i64) -> Option<&D> {
    fields
        .iter()
        .rev()
        .find(|(c, _)| *c == code)
        .map(|(_, v)| v)
}

fn is_str(d: Option<&D>, s: &str) -> bool {
    matches!(d, Some(D::Str(x)) if x == s)
}

/// (app, summary, urgency) of an org.freedesktop.Notifications.Notify call,
/// or None for anything else.
pub fn notify_call(m: &Message) -> Option<(String, String, i64)> {
    if m.kind != 1
        || !is_str(field(&m.fields, 3), "Notify")
        || !is_str(field(&m.fields, 2), "org.freedesktop.Notifications")
        || !is_str(field(&m.fields, 8), "susssasa{sv}i")
    {
        return None;
    }
    let mut r = Unmarshal::new(&m.body, m.little, 0);
    let (D::Str(app), _) = r.value(b"s", 0).ok()? else {
        return None;
    };
    r.value(b"u", 0).ok()?;
    r.value(b"s", 0).ok()?;
    let (D::Str(summary), _) = r.value(b"s", 0).ok()? else {
        return None;
    };
    r.value(b"s", 0).ok()?;
    r.value(b"as", 0).ok()?;
    let (D::List(hints), _) = r.value(b"a{sv}", 0).ok()? else {
        return None;
    };
    let mut urgency = D::Int(1);
    for h in hints {
        if let D::Tuple(v) = h {
            if v.len() == 2 && v[0] == D::Str("urgency".into()) {
                urgency = v[1].clone();
            }
        }
    }
    let urgency = match urgency {
        D::Int(u) => u,
        _ => 1,
    };
    Some((app, summary, urgency))
}

/// 'vma' for a VMA from NIRUTODAY (it fetches only your county's),
/// 'critical' for another critical notification, None for the rest.
pub fn flash_kind(app: &str, summary: &str, urgency: i64) -> Option<&'static str> {
    if urgency != 2 {
        return None;
    }
    if app == "NIRUTODAY" && summary.starts_with("VMA") {
        return Some("vma");
    }
    Some("critical")
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A Notify call as dbus-monitor --binary writes it (little endian).
    struct W(Vec<u8>);
    impl W {
        fn pad(&mut self, n: usize) {
            while !self.0.len().is_multiple_of(n) {
                self.0.push(0);
            }
        }
        fn u(&mut self, v: u32) {
            self.pad(4);
            self.0.extend_from_slice(&v.to_le_bytes());
        }
        fn i(&mut self, v: i32) {
            self.pad(4);
            self.0.extend_from_slice(&v.to_le_bytes());
        }
        fn y(&mut self, v: u8) {
            self.0.push(v);
        }
        fn s(&mut self, t: &str) {
            self.u(t.len() as u32);
            self.0.extend_from_slice(t.as_bytes());
            self.0.push(0);
        }
        fn g(&mut self, t: &str) {
            self.y(t.len() as u8);
            self.0.extend_from_slice(t.as_bytes());
            self.0.push(0);
        }
    }

    pub fn message(app: &str, summary: &str, urgency: Option<u8>) -> Vec<u8> {
        let mut body = W(Vec::new());
        body.s(app);
        body.u(0);
        body.s("");
        body.s(summary);
        body.s("body\nline");
        body.u(0);
        body.u(0);
        let at = body.0.len() - 4;
        body.pad(8);
        let start = body.0.len();
        if let Some(u) = urgency {
            body.pad(8);
            body.s("urgency");
            body.g("y");
            body.y(u);
        }
        body.pad(8);
        body.s("desktop-entry");
        body.g("s");
        body.s("x");
        let n = (body.0.len() - start) as u32;
        body.0[at..at + 4].copy_from_slice(&n.to_le_bytes());
        body.i(-1);
        let mut f = W(b"l\x01\x00\x01".to_vec());
        f.u(body.0.len() as u32);
        f.u(7);
        f.u(0);
        let fstart = f.0.len();
        for (code, sig, val) in [
            (1u8, "o", "/org/freedesktop/Notifications"),
            (2, "s", "org.freedesktop.Notifications"),
            (3, "s", "Notify"),
            (8, "g", "susssasa{sv}i"),
        ] {
            f.pad(8);
            f.y(code);
            f.g(sig);
            if sig == "g" {
                f.g(val);
            } else {
                f.s(val);
            }
        }
        let n = (f.0.len() - fstart) as u32;
        f.0[12..16].copy_from_slice(&n.to_le_bytes());
        f.pad(8);
        let mut out = f.0;
        out.extend_from_slice(&body.0);
        out
    }

    #[test]
    fn notifications() {
        assert_eq!(
            flash_kind("NIRUTODAY", "VMA \u{b7} Uddevalla", 2),
            Some("vma")
        );
        assert_eq!(flash_kind("NIRUTODAY", "SMHI: Storm", 2), Some("critical"));
        assert_eq!(flash_kind("Battery", "Low", 2), Some("critical"));
        assert_eq!(flash_kind("NIRUTODAY", "VMA \u{b7} x", 1), None);
        let first = message("NIRUTODAY", "VMA \u{b7} Uddevalla", Some(2));
        let mut blob = first.clone();
        blob.extend(message("App", "Hi", None));
        let (msgs, rest) = split(&blob[..blob.len() - 3]).unwrap();
        assert_eq!(msgs.len(), 1);
        assert_eq!(rest.len(), blob.len() - 3 - first.len());
        let (msgs, rest) = split(&blob).unwrap();
        assert!(rest.is_empty());
        let calls: Vec<_> = msgs.iter().map(notify_call).collect();
        assert_eq!(
            calls,
            vec![
                Some(("NIRUTODAY".into(), "VMA \u{b7} Uddevalla".into(), 2)),
                Some(("App".into(), "Hi".into(), 1))
            ]
        );
        assert!(split(b"garbage that is not d-bus").is_err());
    }
}
