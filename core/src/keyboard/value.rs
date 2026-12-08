//! Values as the Python program had them: the small TOML subset NIRUX writes,
//! JSON (written byte for byte as Python's json module writes it), and the
//! Python string conversions the configuration checks depend on.

use std::fmt::Write as _;

#[derive(Clone, Debug)]
pub enum Value {
    Null,
    Bool(bool),
    Int(i64),
    Float(f64),
    Str(String),
    List(Vec<Value>),
    /// An object; keys in insertion order.
    Map(Vec<(String, Value)>),
}

impl PartialEq for Value {
    /// Python's ==: True == 1, 1 == 1.0.
    fn eq(&self, other: &Value) -> bool {
        use Value::*;
        match (self.num(), other.num()) {
            (Some(a), Some(b)) => return a == b,
            (Some(_), None) | (None, Some(_)) => return false,
            _ => {}
        }
        match (self, other) {
            (Null, Null) => true,
            (Str(a), Str(b)) => a == b,
            (List(a), List(b)) => a == b,
            (Map(a), Map(b)) => {
                a.len() == b.len()
                    && a.iter()
                        .all(|(k, v)| b.iter().any(|(k2, v2)| k == k2 && v == v2))
            }
            _ => false,
        }
    }
}

impl Value {
    fn num(&self) -> Option<f64> {
        match self {
            Value::Bool(b) => Some(*b as i64 as f64),
            Value::Int(i) => Some(*i as f64),
            Value::Float(f) => Some(*f),
            _ => None,
        }
    }

    /// isinstance(v, int) and not isinstance(v, bool)
    pub fn as_int(&self) -> Option<i64> {
        match self {
            Value::Int(i) => Some(*i),
            _ => None,
        }
    }

    pub fn get(&self, key: &str) -> Option<&Value> {
        match self {
            Value::Map(m) => m.iter().rev().find(|(k, _)| k == key).map(|(_, v)| v),
            _ => None,
        }
    }

    /// Python truthiness.
    pub fn truthy(&self) -> bool {
        match self {
            Value::Null => false,
            Value::Bool(b) => *b,
            Value::Int(i) => *i != 0,
            Value::Float(f) => *f != 0.0,
            Value::Str(s) => !s.is_empty(),
            Value::List(l) => !l.is_empty(),
            Value::Map(m) => !m.is_empty(),
        }
    }

    /// Python's str().
    pub fn py_str(&self) -> String {
        match self {
            Value::Str(s) => s.clone(),
            _ => self.py_repr(),
        }
    }

    /// Python's repr().
    pub fn py_repr(&self) -> String {
        match self {
            Value::Null => "None".into(),
            Value::Bool(true) => "True".into(),
            Value::Bool(false) => "False".into(),
            Value::Int(i) => i.to_string(),
            Value::Float(f) => float_repr(*f),
            Value::Str(s) => {
                let q = if s.contains('\'') && !s.contains('"') {
                    '"'
                } else {
                    '\''
                };
                let mut out = String::new();
                out.push(q);
                for c in s.chars() {
                    match c {
                        '\\' => out.push_str("\\\\"),
                        '\n' => out.push_str("\\n"),
                        '\r' => out.push_str("\\r"),
                        '\t' => out.push_str("\\t"),
                        c if c == q => {
                            out.push('\\');
                            out.push(c);
                        }
                        c if (c as u32) < 0x20 || c as u32 == 0x7f => {
                            let _ = write!(out, "\\x{:02x}", c as u32);
                        }
                        c => out.push(c),
                    }
                }
                out.push(q);
                out
            }
            Value::List(l) => {
                let items: Vec<String> = l.iter().map(Value::py_repr).collect();
                format!("[{}]", items.join(", "))
            }
            Value::Map(m) => {
                let items: Vec<String> = m
                    .iter()
                    .map(|(k, v)| format!("{}: {}", Value::Str(k.clone()).py_repr(), v.py_repr()))
                    .collect();
                format!("{{{}}}", items.join(", "))
            }
        }
    }
}

/// Python's repr() of a float.
pub fn float_repr(f: f64) -> String {
    if f.is_nan() {
        return "nan".into();
    }
    if f.is_infinite() {
        return if f > 0.0 { "inf".into() } else { "-inf".into() };
    }
    // Shortest round-trip digits and the decimal exponent.
    let e = format!("{f:e}");
    let (mant, exp) = e.split_once('e').unwrap_or((&e, "0"));
    let exp: i32 = exp.parse().unwrap_or(0);
    let neg = mant.starts_with('-');
    let digits: String = mant.chars().filter(|c| c.is_ascii_digit()).collect();
    let sign = if neg { "-" } else { "" };
    if (-4..16).contains(&exp) {
        let point = exp + 1;
        let s = if point <= 0 {
            format!("0.{}{}", "0".repeat((-point) as usize), digits)
        } else if point as usize >= digits.len() {
            format!("{}{}.0", digits, "0".repeat(point as usize - digits.len()))
        } else {
            format!(
                "{}.{}",
                &digits[..point as usize],
                &digits[point as usize..]
            )
        };
        format!("{sign}{s}")
    } else {
        let m = if digits.len() > 1 {
            format!("{}.{}", &digits[..1], &digits[1..])
        } else {
            digits.clone()
        };
        format!(
            "{sign}{m}e{}{:02}",
            if exp < 0 { '-' } else { '+' },
            exp.abs()
        )
    }
}

/// Python's str.splitlines().
pub fn splitlines(text: &str) -> Vec<&str> {
    let mut out = Vec::new();
    let mut start = 0;
    let mut it = text.char_indices().peekable();
    while let Some((i, c)) = it.next() {
        let brk = matches!(
            c,
            '\n' | '\r'
                | '\x0b'
                | '\x0c'
                | '\x1c'
                | '\x1d'
                | '\x1e'
                | '\u{85}'
                | '\u{2028}'
                | '\u{2029}'
        );
        if !brk {
            continue;
        }
        out.push(&text[start..i]);
        let mut end = i + c.len_utf8();
        if c == '\r' {
            if let Some(&(j, '\n')) = it.peek() {
                it.next();
                end = j + 1;
            }
        }
        start = end;
    }
    if start < text.len() {
        out.push(&text[start..]);
    }
    out
}

/// Python's str.strip() with no arguments.
pub fn py_strip(s: &str) -> &str {
    s.trim_matches(|c: char| c.is_whitespace() || ('\x1c'..='\x1f').contains(&c))
}

/// Digits with Python's underscore rule: single underscores between digits.
fn underscored(s: &str, ok: impl Fn(char) -> bool, lead_ok: bool) -> Option<String> {
    let mut out = String::new();
    let mut prev_us = !lead_ok;
    let mut first = true;
    for c in s.chars() {
        if c == '_' {
            if prev_us {
                return None;
            }
            prev_us = true;
        } else if ok(c) {
            out.push(c);
            prev_us = false;
        } else {
            return None;
        }
        first = false;
    }
    if first || prev_us || out.is_empty() {
        return None;
    }
    Some(out)
}

/// Python's int(text, 0), saturated to i64.
pub fn py_int0(text: &str) -> Option<i64> {
    let t = py_strip(text);
    let (neg, rest) = match t.as_bytes().first() {
        Some(b'-') => (true, &t[1..]),
        Some(b'+') => (false, &t[1..]),
        _ => (false, t),
    };
    let lower = rest.to_ascii_lowercase();
    let (radix, body, lead_us) = if let Some(b) = lower.strip_prefix("0x") {
        (16, b.to_string(), true)
    } else if let Some(b) = lower.strip_prefix("0o") {
        (8, b.to_string(), true)
    } else if let Some(b) = lower.strip_prefix("0b") {
        (2, b.to_string(), true)
    } else {
        (10, lower.clone(), false)
    };
    let digits = underscored(&body, |c| c.is_digit(radix), lead_us)?;
    if radix == 10
        && digits.len() > 1
        && digits.starts_with('0')
        && digits.chars().any(|c| c != '0')
    {
        return None;
    }
    let mut v: i64 = 0;
    for c in digits.chars() {
        let d = c.to_digit(radix)? as i64;
        v = v.saturating_mul(radix as i64).saturating_add(d);
    }
    Some(if neg { v.saturating_neg() } else { v })
}

/// Python's int(text, 16).
pub fn py_int16(text: &str) -> Option<i64> {
    let t = py_strip(text);
    let (neg, rest) = match t.as_bytes().first() {
        Some(b'-') => (true, &t[1..]),
        Some(b'+') => (false, &t[1..]),
        _ => (false, t),
    };
    let lower = rest.to_ascii_lowercase();
    let (body, lead) = match lower.strip_prefix("0x") {
        Some(b) => (b.to_string(), true),
        None => (lower.clone(), false),
    };
    let digits = underscored(&body, |c| c.is_ascii_hexdigit(), lead)?;
    let v = i64::from_str_radix(&digits, 16).ok()?;
    Some(if neg { -v } else { v })
}

/// Python's float(text).
pub fn py_float(text: &str) -> Option<f64> {
    let t = py_strip(text);
    let lower = t.to_ascii_lowercase();
    let unsigned = lower.trim_start_matches(['+', '-']);
    if matches!(unsigned, "inf" | "infinity" | "nan") {
        return lower.parse().ok().or(Some(if lower.starts_with('-') {
            f64::NEG_INFINITY
        } else if unsigned == "nan" {
            f64::NAN
        } else {
            f64::INFINITY
        }));
    }
    if t.contains('_') {
        // Underscores only between two digits.
        let b = t.as_bytes();
        for (i, &c) in b.iter().enumerate() {
            if c == b'_'
                && !(i > 0
                    && b[i - 1].is_ascii_digit()
                    && i + 1 < b.len()
                    && b[i + 1].is_ascii_digit())
            {
                return None;
            }
        }
    }
    let clean: String = t.chars().filter(|&c| c != '_').collect();
    if clean.is_empty()
        || !clean
            .chars()
            .all(|c| c.is_ascii_digit() || "+-.eE".contains(c))
    {
        return None;
    }
    clean.parse().ok()
}

// ── TOML ─────────────────────────────────────────────────────────────────────
/// Sections in order, each with its keys in order; top-level keys are in
/// section "".
pub type Toml = Vec<(String, Vec<(String, Value)>)>;

pub fn section<'a>(data: &'a Toml, name: &str) -> Option<&'a Vec<(String, Value)>> {
    data.iter().find(|(n, _)| n == name).map(|(_, v)| v)
}

pub fn key<'a>(sec: Option<&'a Vec<(String, Value)>>, name: &str) -> Option<&'a Value> {
    sec?.iter().find(|(k, _)| k == name).map(|(_, v)| v)
}

fn strip_comment(line: &str) -> &str {
    let mut quote: Option<char> = None;
    let mut end = line.len();
    for (i, ch) in line.char_indices() {
        if let Some(q) = quote {
            if ch == q {
                quote = None;
            }
        } else if ch == '"' || ch == '\'' {
            quote = Some(ch);
        } else if ch == '#' {
            end = i;
            break;
        }
    }
    py_strip(&line[..end])
}

fn split_list(text: &str) -> Vec<String> {
    let mut parts = Vec::new();
    let mut cur = String::new();
    let mut quote: Option<char> = None;
    for ch in text.chars() {
        if let Some(q) = quote {
            cur.push(ch);
            if ch == q {
                quote = None;
            }
        } else if ch == '"' || ch == '\'' {
            quote = Some(ch);
            cur.push(ch);
        } else if ch == ',' {
            parts.push(std::mem::take(&mut cur));
        } else {
            cur.push(ch);
        }
    }
    if !py_strip(&cur).is_empty() {
        parts.push(cur);
    }
    parts
        .iter()
        .map(|p| py_strip(p).to_string())
        .filter(|p| !p.is_empty())
        .collect()
}

pub fn toml_value(text: &str) -> Value {
    let text = py_strip(text);
    let chars: Vec<char> = text.chars().collect();
    if chars.len() >= 2
        && chars[0] == chars[chars.len() - 1]
        && (chars[0] == '"' || chars[0] == '\'')
    {
        return Value::Str(chars[1..chars.len() - 1].iter().collect());
    }
    if text == "true" || text == "false" {
        return Value::Bool(text == "true");
    }
    if text.starts_with('[') && text.ends_with(']') {
        let inner = py_strip(&text[1..text.len() - 1]);
        if inner.is_empty() {
            return Value::List(Vec::new());
        }
        return Value::List(split_list(inner).iter().map(|p| toml_value(p)).collect());
    }
    if let Some(i) = py_int0(text) {
        return Value::Int(i);
    }
    if let Some(f) = py_float(text) {
        return Value::Float(f);
    }
    Value::Str(text.to_string())
}

fn set_key(sec: &mut Vec<(String, Value)>, k: String, v: Value) {
    match sec.iter_mut().find(|(n, _)| *n == k) {
        Some(slot) => slot.1 = v,
        None => sec.push((k, v)),
    }
}

/// The TOML subset NIRUX writes, None when the file cannot be read.
pub fn read_toml(path: &str) -> Option<Toml> {
    let bytes = std::fs::read(path).ok()?;
    Some(parse_toml(&String::from_utf8_lossy(&bytes)))
}

pub fn parse_toml(text: &str) -> Toml {
    let mut data: Toml = vec![(String::new(), Vec::new())];
    let mut current = String::new();
    for raw in splitlines(text) {
        let line = strip_comment(raw);
        if line.is_empty() {
            continue;
        }
        if line.starts_with('[') && line.ends_with(']') {
            current = py_strip(line.trim_matches(['[', ']'])).to_string();
            if section(&data, &current).is_none() {
                data.push((current.clone(), Vec::new()));
            }
            continue;
        }
        let Some((k, v)) = line.split_once('=') else {
            continue;
        };
        let k = py_strip(k).trim_matches('"').to_string();
        let v = toml_value(v);
        if section(&data, &current).is_none() {
            data.push((current.clone(), Vec::new()));
        }
        let sec = data.iter_mut().find(|(n, _)| *n == current).unwrap();
        set_key(&mut sec.1, k, v);
    }
    data
}

// ── JSON ─────────────────────────────────────────────────────────────────────
fn json_string(out: &mut String, s: &str) {
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            '\x08' => out.push_str("\\b"),
            '\x0c' => out.push_str("\\f"),
            ' '..='~' => out.push(c),
            c => {
                let mut buf = [0u16; 2];
                for u in c.encode_utf16(&mut buf) {
                    let _ = write!(out, "\\u{u:04x}");
                }
            }
        }
    }
    out.push('"');
}

/// json.dumps(v, indent=INDENT, sort_keys=SORT); INDENT None is the compact
/// one-line form with ", " and ": ".
pub fn to_json(v: &Value, indent: Option<usize>, sort: bool) -> String {
    let mut out = String::new();
    write_json(&mut out, v, indent, sort, 0);
    out
}

fn write_json(out: &mut String, v: &Value, indent: Option<usize>, sort: bool, level: usize) {
    let nl = |out: &mut String, level: usize| {
        if let Some(n) = indent {
            out.push('\n');
            out.push_str(&" ".repeat(n * level));
        }
    };
    let sep = if indent.is_some() { "," } else { ", " };
    match v {
        Value::Null => out.push_str("null"),
        Value::Bool(b) => out.push_str(if *b { "true" } else { "false" }),
        Value::Int(i) => {
            let _ = write!(out, "{i}");
        }
        Value::Float(f) => {
            if f.is_nan() {
                out.push_str("NaN");
            } else if f.is_infinite() {
                out.push_str(if *f > 0.0 { "Infinity" } else { "-Infinity" });
            } else {
                out.push_str(&float_repr(*f));
            }
        }
        Value::Str(s) => json_string(out, s),
        Value::List(l) => {
            if l.is_empty() {
                out.push_str("[]");
                return;
            }
            out.push('[');
            for (i, item) in l.iter().enumerate() {
                if i > 0 {
                    out.push_str(sep);
                }
                nl(out, level + 1);
                write_json(out, item, indent, sort, level + 1);
            }
            nl(out, level);
            out.push(']');
        }
        Value::Map(m) => {
            if m.is_empty() {
                out.push_str("{}");
                return;
            }
            let mut items: Vec<&(String, Value)> = m.iter().collect();
            if sort {
                items.sort_by(|a, b| a.0.cmp(&b.0));
            }
            out.push('{');
            for (i, (k, item)) in items.iter().enumerate() {
                if i > 0 {
                    out.push_str(sep);
                }
                nl(out, level + 1);
                json_string(out, k);
                out.push_str(": ");
                write_json(out, item, indent, sort, level + 1);
            }
            nl(out, level);
            out.push('}');
        }
    }
}

/// json.loads: None for anything that is not one whole JSON document.
pub fn parse_json(text: &str) -> Option<Value> {
    let mut p = JsonParser {
        s: text.as_bytes(),
        i: 0,
        depth: 0,
    };
    p.ws();
    let v = p.value()?;
    p.ws();
    (p.i == p.s.len()).then_some(v)
}

struct JsonParser<'a> {
    s: &'a [u8],
    i: usize,
    depth: usize,
}

impl JsonParser<'_> {
    fn ws(&mut self) {
        while self.i < self.s.len() && matches!(self.s[self.i], b' ' | b'\t' | b'\n' | b'\r') {
            self.i += 1;
        }
    }

    fn eat(&mut self, lit: &str) -> bool {
        if self.s[self.i..].starts_with(lit.as_bytes()) {
            self.i += lit.len();
            true
        } else {
            false
        }
    }

    fn value(&mut self) -> Option<Value> {
        self.depth += 1;
        if self.depth > 500 {
            return None;
        }
        let v = self.value_inner();
        self.depth -= 1;
        v
    }

    fn value_inner(&mut self) -> Option<Value> {
        match *self.s.get(self.i)? {
            b'{' => {
                self.i += 1;
                let mut m: Vec<(String, Value)> = Vec::new();
                self.ws();
                if self.eat("}") {
                    return Some(Value::Map(m));
                }
                loop {
                    self.ws();
                    let k = self.string()?;
                    self.ws();
                    if !self.eat(":") {
                        return None;
                    }
                    self.ws();
                    let v = self.value()?;
                    set_key(&mut m, k, v);
                    self.ws();
                    if self.eat("}") {
                        return Some(Value::Map(m));
                    }
                    if !self.eat(",") {
                        return None;
                    }
                }
            }
            b'[' => {
                self.i += 1;
                let mut l = Vec::new();
                self.ws();
                if self.eat("]") {
                    return Some(Value::List(l));
                }
                loop {
                    self.ws();
                    l.push(self.value()?);
                    self.ws();
                    if self.eat("]") {
                        return Some(Value::List(l));
                    }
                    if !self.eat(",") {
                        return None;
                    }
                }
            }
            b'"' => self.string().map(Value::Str),
            b't' if self.eat("true") => Some(Value::Bool(true)),
            b'f' if self.eat("false") => Some(Value::Bool(false)),
            b'n' if self.eat("null") => Some(Value::Null),
            b'N' if self.eat("NaN") => Some(Value::Float(f64::NAN)),
            b'I' if self.eat("Infinity") => Some(Value::Float(f64::INFINITY)),
            b'-' if self.eat("-Infinity") => Some(Value::Float(f64::NEG_INFINITY)),
            _ => self.number(),
        }
    }

    fn number(&mut self) -> Option<Value> {
        let start = self.i;
        if self.s.get(self.i) == Some(&b'-') {
            self.i += 1;
        }
        let int_start = self.i;
        while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
            self.i += 1;
        }
        let int_part = &self.s[int_start..self.i];
        if int_part.is_empty() || (int_part.len() > 1 && int_part[0] == b'0') {
            return None;
        }
        let mut float = false;
        if self.s.get(self.i) == Some(&b'.') {
            float = true;
            self.i += 1;
            let f = self.i;
            while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
                self.i += 1;
            }
            if f == self.i {
                return None;
            }
        }
        if matches!(self.s.get(self.i), Some(b'e' | b'E')) {
            float = true;
            self.i += 1;
            if matches!(self.s.get(self.i), Some(b'+' | b'-')) {
                self.i += 1;
            }
            let f = self.i;
            while self.s.get(self.i).is_some_and(u8::is_ascii_digit) {
                self.i += 1;
            }
            if f == self.i {
                return None;
            }
        }
        let text = std::str::from_utf8(&self.s[start..self.i]).ok()?;
        if float {
            text.parse().ok().map(Value::Float)
        } else {
            // Saturate the integers Python would keep exactly.
            Some(Value::Int(text.parse().unwrap_or(
                if text.starts_with('-') {
                    i64::MIN
                } else {
                    i64::MAX
                },
            )))
        }
    }

    fn hex4(&mut self) -> Option<u32> {
        let h = self.s.get(self.i..self.i + 4)?;
        let v = u32::from_str_radix(std::str::from_utf8(h).ok()?, 16).ok()?;
        self.i += 4;
        Some(v)
    }

    fn string(&mut self) -> Option<String> {
        if !self.eat("\"") {
            return None;
        }
        let mut out: Vec<u8> = Vec::new();
        loop {
            let c = *self.s.get(self.i)?;
            self.i += 1;
            match c {
                b'"' => return String::from_utf8(out).ok(),
                b'\\' => {
                    let e = *self.s.get(self.i)?;
                    self.i += 1;
                    let ch = match e {
                        b'"' => '"',
                        b'\\' => '\\',
                        b'/' => '/',
                        b'b' => '\x08',
                        b'f' => '\x0c',
                        b'n' => '\n',
                        b'r' => '\r',
                        b't' => '\t',
                        b'u' => {
                            let u = self.hex4()?;
                            if (0xD800..0xDC00).contains(&u) && self.s[self.i..].starts_with(b"\\u")
                            {
                                let save = self.i;
                                self.i += 2;
                                let lo = self.hex4()?;
                                if (0xDC00..0xE000).contains(&lo) {
                                    char::from_u32(0x10000 + ((u - 0xD800) << 10) + (lo - 0xDC00))?
                                } else {
                                    self.i = save;
                                    '\u{fffd}'
                                }
                            } else {
                                char::from_u32(u).unwrap_or('\u{fffd}')
                            }
                        }
                        _ => return None,
                    };
                    let mut b = [0u8; 4];
                    out.extend_from_slice(ch.encode_utf8(&mut b).as_bytes());
                }
                c if c < 0x20 => return None,
                c => out.push(c),
            }
        }
    }
}

// ── shlex.split (POSIX mode, no comments) ────────────────────────────────────
pub fn shlex_split(s: &str) -> Result<Vec<String>, &'static str> {
    let mut out = Vec::new();
    let mut tok = String::new();
    let mut in_tok = false;
    let mut it = s.chars();
    while let Some(c) = it.next() {
        match c {
            c if c.is_whitespace() => {
                if in_tok {
                    out.push(std::mem::take(&mut tok));
                    in_tok = false;
                }
            }
            '\\' => {
                let n = it.next().ok_or("No escaped character")?;
                tok.push(n);
                in_tok = true;
            }
            '\'' => {
                in_tok = true;
                loop {
                    match it.next().ok_or("No closing quotation")? {
                        '\'' => break,
                        c => tok.push(c),
                    }
                }
            }
            '"' => {
                in_tok = true;
                loop {
                    match it.next().ok_or("No closing quotation")? {
                        '"' => break,
                        '\\' => {
                            let n = it.next().ok_or("No closing quotation")?;
                            if n != '"' && n != '\\' {
                                tok.push('\\');
                            }
                            tok.push(n);
                        }
                        c => tok.push(c),
                    }
                }
            }
            c => {
                tok.push(c);
                in_tok = true;
            }
        }
    }
    if in_tok {
        out.push(tok);
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn toml_subset() {
        let t = parse_toml(
            "top = 1\n[keyboard]\nfollow_modes = true # c\ngames = [\"a\", 'b',]\n\"x\" = 0x10\n[ [colour] ]\ny = 1_000\nz = 2.5\nw = 010\nv = \"a # b\"\n",
        );
        assert_eq!(key(section(&t, ""), "top"), Some(&Value::Int(1)));
        let kb = section(&t, "keyboard");
        assert_eq!(key(kb, "follow_modes"), Some(&Value::Bool(true)));
        assert_eq!(
            key(kb, "games"),
            Some(&Value::List(vec![
                Value::Str("a".into()),
                Value::Str("b".into())
            ]))
        );
        assert_eq!(key(kb, "x"), Some(&Value::Int(16)));
        // strip("[]") takes only the outer brackets.
        let c = section(&t, "[colour]");
        assert_eq!(key(c, "y"), Some(&Value::Int(1000)));
        assert_eq!(key(c, "z"), Some(&Value::Float(2.5)));
        // int('010', 0) is refused; float('010') is 10.0.
        assert!(matches!(key(c, "w"), Some(Value::Float(f)) if *f == 10.0));
        assert_eq!(key(c, "v"), Some(&Value::Str("a # b".into())));
    }

    #[test]
    fn python_numbers() {
        assert_eq!(py_int0("0b101"), Some(5));
        assert_eq!(py_int0("-0o17"), Some(-15));
        assert_eq!(py_int0("0x_1f"), Some(31));
        assert_eq!(py_int0("1__0"), None);
        assert_eq!(py_int0("00"), Some(0));
        assert_eq!(py_int16("+f"), Some(15));
        assert_eq!(py_int16("1 "), Some(1));
        assert_eq!(py_int16("g0"), None);
        assert_eq!(float_repr(1.0), "1.0");
        assert_eq!(float_repr(0.1), "0.1");
        assert_eq!(float_repr(1e20), "1e+20");
        assert_eq!(float_repr(1.5e-7), "1.5e-07");
        assert_eq!(float_repr(123.456), "123.456");
    }

    #[test]
    fn json_like_python() {
        let v = Value::Map(vec![
            ("b".into(), Value::List(vec![Value::Int(1), Value::Null])),
            ("a".into(), Value::Str("\u{e9}\u{1f600}\"".into())),
            ("c".into(), Value::Map(vec![])),
            ("d".into(), Value::List(vec![])),
        ]);
        assert_eq!(
            to_json(&v, None, true),
            "{\"a\": \"\\u00e9\\ud83d\\ude00\\\"\", \"b\": [1, null], \"c\": {}, \"d\": []}"
        );
        assert_eq!(
            to_json(&v, Some(2), false),
            "{\n  \"b\": [\n    1,\n    null\n  ],\n  \"a\": \"\\u00e9\\ud83d\\ude00\\\"\",\n  \"c\": {},\n  \"d\": []\n}"
        );
        assert_eq!(parse_json(&to_json(&v, None, true)), Some(v));
        assert_eq!(parse_json("[1, 2"), None);
        assert_eq!(parse_json("{\"a\": 1} x"), None);
    }

    #[test]
    fn shlex() {
        assert_eq!(
            shlex_split("cat '/a b'/c \"d\\\"e\" f\\ g").unwrap(),
            vec!["cat", "/a b/c", "d\"e", "f g"]
        );
        assert!(shlex_split("a 'b").is_err());
        assert_eq!(shlex_split("a ''").unwrap(), vec!["a", ""]);
    }

    #[test]
    fn python_strings() {
        assert_eq!(Value::Bool(true).py_str(), "True");
        assert_eq!(Value::Float(2.5).py_str(), "2.5");
        assert_eq!(
            Value::List(vec![Value::Str("a".into()), Value::Int(1)]).py_str(),
            "['a', 1]"
        );
        assert_eq!(splitlines("a\r\nb\rc\n\nd"), vec!["a", "b", "c", "", "d"]);
    }
}
