//! Small helpers shared by every command: hashing, checksum lists, messages
//! and file operations that must not leave half-written files behind.

use sha2::{Digest, Sha256};
use std::fs::{self, File};
use std::io::{self, Read, Write};
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};

/// The error every command ends with: the message is printed as
/// `nirux: MESSAGE` on standard error, like the shell's `die`.
#[derive(Debug)]
pub struct Fail(pub String);

impl Fail {
    pub fn new(msg: impl Into<String>) -> Self {
        Fail(msg.into())
    }
}

impl From<io::Error> for Fail {
    fn from(e: io::Error) -> Self {
        Fail(e.to_string())
    }
}

pub type Res<T> = Result<T, Fail>;

pub fn fail<T>(msg: impl Into<String>) -> Res<T> {
    Err(Fail::new(msg))
}

/// SHA-256 of a file as lower-case hex.
pub fn sha256_file(path: &Path) -> io::Result<String> {
    let mut f = File::open(path)?;
    let mut h = Sha256::new();
    let mut buf = vec![0u8; 256 * 1024];
    loop {
        let n = f.read(&mut buf)?;
        if n == 0 {
            break;
        }
        h.update(&buf[..n]);
    }
    Ok(hex(&h.finalize()))
}

pub fn sha256_bytes(data: &[u8]) -> String {
    hex(&Sha256::digest(data))
}

pub fn hex(bytes: &[u8]) -> String {
    const D: &[u8; 16] = b"0123456789abcdef";
    let mut s = String::with_capacity(bytes.len() * 2);
    for b in bytes {
        s.push(D[(b >> 4) as usize] as char);
        s.push(D[(b & 15) as usize] as char);
    }
    s
}

pub fn is_sha256(s: &str) -> bool {
    s.len() == 64
        && s.bytes()
            .all(|c| c.is_ascii_digit() || (b'a'..=b'f').contains(&c))
}

/// A release's checksum list, `SUM  NAME` or `SUM *NAME` per line.
#[derive(Clone, Debug, Default)]
pub struct Sums {
    pub entries: Vec<(String, String)>,
}

impl Sums {
    pub fn parse(text: &str) -> Sums {
        let mut entries = Vec::new();
        for line in text.lines() {
            let mut it = line.split_whitespace();
            let (Some(sum), Some(name)) = (it.next(), it.next()) else {
                continue;
            };
            let name = name.strip_prefix('*').unwrap_or(name);
            entries.push((sum.to_string(), name.to_string()));
        }
        Sums { entries }
    }

    pub fn read(path: &Path) -> io::Result<Sums> {
        Ok(Sums::parse(&fs::read_to_string(path)?))
    }

    /// The first checksum listed for NAME (`sums_lookup`).
    pub fn first(&self, name: &str) -> Option<&str> {
        self.entries
            .iter()
            .find(|(_, n)| n == name)
            .map(|(s, _)| s.as_str())
    }

    /// The checksum of NAME when it is listed exactly once with a valid
    /// checksum, as `verify` demands.
    pub fn exact(&self, name: &str) -> Option<&str> {
        let mut found = self.entries.iter().filter(|(_, n)| n == name);
        let first = found.next()?;
        if found.next().is_some() {
            return None;
        }
        let s = first.0.as_str();
        if s.len() == 64 && s.bytes().all(|c| c.is_ascii_hexdigit()) {
            Some(s)
        } else {
            None
        }
    }

    /// NAME, or the same file listed as `assets/NAME` (apps).
    pub fn app(&self, name: &str) -> Option<&str> {
        let alias = format!("assets/{name}");
        self.entries
            .iter()
            .find(|(_, n)| n == name || *n == alias)
            .map(|(s, _)| s.as_str())
    }

    /// Deltas of NAME the list offers: (delta file name, base checksum).
    pub fn deltas(&self, name: &str) -> Vec<(String, String)> {
        let prefix = format!("{name}.from-");
        let mut out = Vec::new();
        for (_, n) in &self.entries {
            let Some(rest) = n.strip_prefix(&prefix) else {
                continue;
            };
            let Some(base) = rest.strip_suffix(".zst") else {
                continue;
            };
            if is_sha256(base) {
                out.push((n.clone(), base.to_string()));
            }
        }
        out
    }
}

/// A JSON string literal.
pub fn json_str(s: &str) -> String {
    let mut o = String::with_capacity(s.len() + 2);
    o.push('"');
    for c in s.chars() {
        match c {
            '"' => o.push_str("\\\""),
            '\\' => o.push_str("\\\\"),
            '\n' => o.push_str("\\n"),
            '\r' => o.push_str("\\r"),
            '\t' => o.push_str("\\t"),
            c if (c as u32) < 0x20 => o.push_str(&format!("\\u{:04x}", c as u32)),
            c => o.push(c),
        }
    }
    o.push('"');
    o
}

/// Write DATA to PATH through a temporary file and a rename.
pub fn write_atomic(path: &Path, data: &[u8]) -> io::Result<()> {
    let tmp = tmp_beside(path);
    {
        let mut f = File::create(&tmp)?;
        f.write_all(data)?;
        f.sync_all()?;
    }
    fs::rename(&tmp, path).inspect_err(|_| {
        let _ = fs::remove_file(&tmp);
    })
}

pub fn tmp_beside(path: &Path) -> PathBuf {
    let name = path
        .file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .unwrap_or_default();
    path.with_file_name(format!(".{name}.{}.tmp", std::process::id()))
}

/// Point the symlink PATH at TARGET atomically (`switch_link`).
pub fn switch_link(path: &Path, target: &Path) -> io::Result<()> {
    let tmp = tmp_beside(path);
    let _ = fs::remove_file(&tmp);
    std::os::unix::fs::symlink(target, &tmp)?;
    fs::rename(&tmp, path).inspect_err(|_| {
        let _ = fs::remove_file(&tmp);
    })
}

pub fn sync_dir(dir: &Path) {
    if let Ok(f) = File::open(dir) {
        let _ = f.sync_all();
    }
}

/// Drop every write bit: store blobs and the files linked to them are
/// shared by several generations and must never be changed in place.
pub fn make_read_only(path: &Path) -> io::Result<()> {
    let meta = fs::metadata(path)?;
    let mode = meta.permissions().mode() & 0o7777;
    let want = mode & !0o222;
    if want != mode {
        fs::set_permissions(path, fs::Permissions::from_mode(want))?;
    }
    Ok(())
}

/// Does this file content look like a program (ELF or a script)?
pub fn looks_executable(path: &Path) -> bool {
    let mut head = [0u8; 4];
    match File::open(path).and_then(|mut f| f.read(&mut head)) {
        Ok(n) if n >= 4 => &head == b"\x7fELF" || head.starts_with(b"#!"),
        Ok(n) if n >= 2 => head.starts_with(b"#!"),
        _ => false,
    }
}

pub fn env_or(name: &str, default: &str) -> String {
    std::env::var(name)
        .ok()
        .filter(|v| !v.is_empty())
        .unwrap_or_else(|| default.to_string())
}

pub fn env_num(name: &str, default: u64) -> u64 {
    std::env::var(name)
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(default)
}

/// Human size like the shell's snapshot_human: 1.2 MB, 340 KB, 12 B.
pub fn human(bytes: u64) -> String {
    if bytes >= 1_000_000_000 {
        format!("{:.1} GB", bytes as f64 / 1e9)
    } else if bytes >= 1_000_000 {
        format!("{:.1} MB", bytes as f64 / 1e6)
    } else if bytes >= 1_000 {
        format!("{} KB", bytes / 1_000)
    } else {
        format!("{bytes} B")
    }
}

/// The version of a generation: the `suite` line of its manifest, else the
/// directory name up to its first dash.
pub fn generation_version(gen: &Path) -> String {
    if let Ok(m) = fs::read_to_string(gen.join("manifest")) {
        for line in m.lines() {
            let mut it = line.split_whitespace();
            if it.next() == Some("suite") {
                if let Some(v) = it.next() {
                    return v.to_string();
                }
            }
        }
    }
    let name = gen
        .file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .unwrap_or_default();
    name.split('-').next().unwrap_or("").to_string()
}

pub fn now_secs() -> u64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sums_lookup_rules() {
        let a = "a".repeat(64);
        let b = "b".repeat(64);
        let s = Sums::parse(&format!(
            "{a}  niruwm\n{b} *niructl\n{a}  dup\n{b}  dup\nshort  bad\n{a}  niruwm.from-{b}.zst\n{a}  niruwm.from-xyz.zst\n{b}  assets/icon.svg\n"
        ));
        assert_eq!(s.exact("niruwm"), Some(a.as_str()));
        assert_eq!(s.exact("niructl"), Some(b.as_str()));
        assert_eq!(s.exact("dup"), None, "ambiguous");
        assert_eq!(s.first("dup"), Some(a.as_str()));
        assert_eq!(s.exact("bad"), None, "invalid checksum");
        assert_eq!(s.exact("missing"), None);
        assert_eq!(
            s.deltas("niruwm"),
            vec![(format!("niruwm.from-{b}.zst"), b.clone())]
        );
        assert_eq!(s.app("icon.svg"), Some(b.as_str()));
    }

    #[test]
    fn json_escapes() {
        assert_eq!(json_str("a\"b\\c\n\u{1}"), "\"a\\\"b\\\\c\\n\\u0001\"");
    }

    #[test]
    fn hashes() {
        assert_eq!(
            sha256_bytes(b"abc"),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        );
    }
}
