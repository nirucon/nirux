//! The content-addressed store: `$STATE/store/<sha256>`, one read-only file
//! per distinct content. Program generations are trees of hard links into
//! it, so a file that did not change between releases costs its bytes once,
//! and "do I already have this file?" is a `stat` of its checksum's name.
//!
//! A blob is never written in place: it is created by a rename or a link
//! and loses every write bit, as does each generation file linked to it. A
//! blob that only the store holds (link count 1) is garbage.

use crate::util::{self, sha256_file};
use std::collections::HashSet;
use std::fs;
use std::io;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

pub const STAMP: &str = ".nirux-store";

pub struct Store {
    pub root: PathBuf,
    pub state: PathBuf,
}

#[derive(Default, Debug, Clone, Copy)]
pub struct Adopted {
    pub files: u64,
    pub linked: u64,
    pub inserted: u64,
    pub kept: u64,
    pub saved: u64,
}

impl Adopted {
    fn add(&mut self, o: Adopted) {
        self.files += o.files;
        self.linked += o.linked;
        self.inserted += o.inserted;
        self.kept += o.kept;
        self.saved += o.saved;
    }
}

impl Store {
    pub fn new(state: &Path) -> Store {
        Store {
            root: state.join("store"),
            state: state.to_path_buf(),
        }
    }

    pub fn ensure(&self) -> io::Result<()> {
        fs::create_dir_all(self.root.join(".partial"))?;
        fs::create_dir_all(self.root.join(".tmp"))
    }

    pub fn blob(&self, sha: &str) -> PathBuf {
        self.root.join(sha)
    }

    /// The blob of SHA when the store has it: one `stat`.
    pub fn has(&self, sha: &str) -> Option<PathBuf> {
        if !util::is_sha256(sha) {
            return None;
        }
        let p = self.blob(sha);
        match fs::symlink_metadata(&p) {
            Ok(m) if m.is_file() => Some(p),
            _ => None,
        }
    }

    /// The blob of SHA, checked against its name. A damaged blob is moved
    /// out of the store, so it is fetched again instead.
    pub fn has_verified(&self, sha: &str) -> bool {
        let Some(p) = self.has(sha) else { return false };
        if sha256_file(&p).map(|h| h == sha).unwrap_or(false) {
            return true;
        }
        let _ = fs::create_dir_all(self.root.join(".tmp"));
        let _ = fs::rename(&p, self.root.join(".tmp").join(format!("damaged-{sha}")));
        let cache = self.state.join("cache/assets").join(sha);
        if fs::symlink_metadata(&cache).is_ok() {
            let _ = fs::remove_file(cache);
        }
        false
    }

    /// Where a download of content SHA is kept while it is incomplete, so a
    /// later attempt, or the next update, resumes it.
    pub fn partial(&self, sha: &str) -> PathBuf {
        self.root.join(".partial").join(sha)
    }

    pub fn temp(&self, name: &str) -> PathBuf {
        self.root
            .join(".tmp")
            .join(format!("{name}.{}", std::process::id()))
    }

    /// Move a verified file into the store as the blob of SHA. The file is
    /// consumed; the blob's path is returned.
    pub fn insert(&self, file: &Path, sha: &str) -> io::Result<PathBuf> {
        let blob = self.blob(sha);
        if self.has(sha).is_some() {
            let _ = fs::remove_file(file);
            return Ok(blob);
        }
        let exec = util::looks_executable(file);
        set_mode(file, if exec { 0o555 } else { 0o444 })?;
        match fs::rename(file, &blob) {
            Ok(()) => Ok(blob),
            Err(e) if e.raw_os_error() == Some(18) => {
                // Another file system: copy, then rename inside the store.
                let tmp = self.temp(sha);
                fs::copy(file, &tmp)?;
                set_mode(&tmp, if exec { 0o555 } else { 0o444 })?;
                fs::rename(&tmp, &blob)?;
                let _ = fs::remove_file(file);
                Ok(blob)
            }
            Err(e) => Err(e),
        }
    }

    /// Put the blob of SHA at DEST: a hard link, or a copy where links are
    /// not possible. DEST is replaced.
    pub fn link_out(&self, sha: &str, dest: &Path) -> io::Result<()> {
        let blob = self.blob(sha);
        let tmp = util::tmp_beside(dest);
        let _ = fs::remove_file(&tmp);
        if fs::hard_link(&blob, &tmp).is_err() {
            fs::copy(&blob, &tmp)?;
        }
        fs::rename(&tmp, dest).inspect_err(|_| {
            let _ = fs::remove_file(&tmp);
        })
    }

    /// Replace every regular file of DIR by a link to its blob. Files that a
    /// running program executes are never replaced (the program would then
    /// show as running a deleted file); a new blob is made from the file
    /// itself, so the first generation adopted is never rewritten.
    pub fn adopt(&self, dir: &Path, running: &HashSet<PathBuf>) -> io::Result<Adopted> {
        self.ensure()?;
        let mut out = Adopted::default();
        let mut stack = vec![dir.to_path_buf()];
        while let Some(d) = stack.pop() {
            let Ok(rd) = fs::read_dir(&d) else { continue };
            for e in rd.flatten() {
                let p = e.path();
                let Ok(m) = fs::symlink_metadata(&p) else {
                    continue;
                };
                if m.is_dir() {
                    stack.push(p);
                    continue;
                }
                if !m.is_file() || m.len() == 0 {
                    continue;
                }
                if p.file_name().map(|n| n == STAMP).unwrap_or(false) {
                    continue;
                }
                out.files += 1;
                out.add(self.adopt_file(&p, &m, running)?);
            }
        }
        Ok(out)
    }

    fn adopt_file(
        &self,
        p: &Path,
        m: &fs::Metadata,
        running: &HashSet<PathBuf>,
    ) -> io::Result<Adopted> {
        let mut o = Adopted::default();
        let sha = sha256_file(p)?;
        let blob = self.blob(&sha);
        let exec = m.mode() & 0o111 != 0;
        match fs::symlink_metadata(&blob) {
            Ok(b) if b.is_file() => {
                if b.ino() == m.ino() && b.dev() == m.dev() {
                    return Ok(o);
                }
                if (b.mode() & 0o111 != 0) != exec || running.contains(p) {
                    o.kept += 1;
                    return Ok(o);
                }
                let tmp = util::tmp_beside(p);
                let _ = fs::remove_file(&tmp);
                if fs::hard_link(&blob, &tmp).is_err() {
                    o.kept += 1;
                    return Ok(o);
                }
                fs::rename(&tmp, p).inspect_err(|_| {
                    let _ = fs::remove_file(&tmp);
                })?;
                o.linked += 1;
                if m.nlink() == 1 {
                    o.saved += m.len();
                }
            }
            _ => {
                util::make_read_only(p)?;
                match fs::hard_link(p, &blob) {
                    Ok(()) => o.inserted += 1,
                    Err(e) if e.kind() == io::ErrorKind::AlreadyExists => {
                        // Made at the same moment by another adopt: link to it.
                        return self.adopt_file(p, &fs::symlink_metadata(p)?, running);
                    }
                    Err(_) => o.kept += 1,
                }
            }
        }
        Ok(o)
    }

    /// Adopt every generation not adopted yet (the current one first, then
    /// the previous, then newest first) and the asset cache. Cheap once done:
    /// a stamped generation is skipped, a cache entry already linked costs
    /// one `stat`.
    pub fn migrate(&self) -> io::Result<Adopted> {
        let mut total = Adopted::default();
        let gens = self.state.join("generations");
        let mut order: Vec<PathBuf> = Vec::new();
        for link in ["current", "previous"] {
            if let Ok(t) = fs::canonicalize(self.state.join(link)) {
                if !order.contains(&t) {
                    order.push(t);
                }
            }
        }
        let mut rest: Vec<(i64, PathBuf)> = Vec::new();
        if let Ok(rd) = fs::read_dir(&gens) {
            for e in rd.flatten() {
                let p = e.path();
                let Ok(m) = fs::symlink_metadata(&p) else {
                    continue;
                };
                if !m.is_dir()
                    || p.file_name()
                        .map(|n| n.to_string_lossy().starts_with('.'))
                        .unwrap_or(true)
                {
                    continue;
                }
                let canon = fs::canonicalize(&p).unwrap_or(p.clone());
                if !order.contains(&canon) {
                    rest.push((m.mtime(), canon));
                }
            }
        }
        rest.sort_by_key(|g| std::cmp::Reverse(g.0));
        order.extend(rest.into_iter().map(|(_, p)| p));
        let running = running_exes();
        for g in order {
            if !g.starts_with(fs::canonicalize(&gens).unwrap_or(gens.clone()))
                || g.join(STAMP).exists()
            {
                continue;
            }
            total.add(self.adopt(&g, &running)?);
            let _ = fs::write(g.join(STAMP), "1\n");
        }
        total.add(self.adopt_cache()?);
        Ok(total)
    }

    /// The asset cache (`$STATE/cache/assets/<sha256>`) shares the store's
    /// blobs: an entry is a link to its blob.
    fn adopt_cache(&self) -> io::Result<Adopted> {
        let mut o = Adopted::default();
        let dir = self.state.join("cache/assets");
        let Ok(rd) = fs::read_dir(&dir) else {
            return Ok(o);
        };
        self.ensure()?;
        for e in rd.flatten() {
            let p = e.path();
            let name = e.file_name().to_string_lossy().into_owned();
            if !util::is_sha256(&name) {
                continue;
            }
            let Ok(m) = fs::symlink_metadata(&p) else {
                continue;
            };
            if !m.is_file() {
                continue;
            }
            o.files += 1;
            if let Ok(b) = fs::symlink_metadata(self.blob(&name)) {
                if b.ino() == m.ino() && b.dev() == m.dev() {
                    continue;
                }
                let tmp = util::tmp_beside(&p);
                let _ = fs::remove_file(&tmp);
                if fs::hard_link(self.blob(&name), &tmp).is_ok() && fs::rename(&tmp, &p).is_ok() {
                    o.linked += 1;
                    o.saved += m.len();
                }
                continue;
            }
            // A cache entry is trusted only when its content matches its name.
            if sha256_file(&p)? != name {
                let _ = fs::remove_file(&p);
                continue;
            }
            util::make_read_only(&p)?;
            if fs::hard_link(&p, self.blob(&name)).is_ok() {
                o.inserted += 1;
            }
        }
        Ok(o)
    }

    /// Link a verified blob into the asset cache too, so the shell fallback
    /// and an older installer find it there.
    pub fn keep_in_cache(&self, sha: &str) {
        let dir = self.state.join("cache/assets");
        if fs::create_dir_all(&dir).is_ok() {
            let dest = dir.join(sha);
            if !dest.exists() {
                let _ = self.link_out(sha, &dest);
            }
        }
    }

    /// Remove blobs no generation, cache entry or work directory links to,
    /// and partial downloads older than two weeks. (count, bytes)
    pub fn gc(&self, dry: bool) -> (u64, u64) {
        let (mut n, mut bytes) = (0, 0);
        // Asset cache entries unused for 60 days go, as in the shell.
        let stale = util::now_secs().saturating_sub(60 * 86400) as i64;
        if let Ok(rd) = fs::read_dir(self.state.join("cache/assets")) {
            for e in rd.flatten() {
                if let Ok(m) = fs::symlink_metadata(e.path()) {
                    if m.is_file() && m.mtime() < stale && !dry {
                        let _ = fs::remove_file(e.path());
                    }
                }
            }
        }
        let Ok(rd) = fs::read_dir(&self.root) else {
            return (0, 0);
        };
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            if !util::is_sha256(&name) {
                continue;
            }
            let Ok(m) = fs::symlink_metadata(e.path()) else {
                continue;
            };
            if m.is_file() && m.nlink() == 1 {
                n += 1;
                bytes += m.len();
                if !dry {
                    let _ = fs::remove_file(e.path());
                }
            }
        }
        let old = util::now_secs().saturating_sub(14 * 86400) as i64;
        for sub in [".partial", ".tmp"] {
            if let Ok(rd) = fs::read_dir(self.root.join(sub)) {
                for e in rd.flatten() {
                    if let Ok(m) = e.metadata() {
                        if m.mtime() < old && !dry {
                            let _ = fs::remove_file(e.path());
                        }
                    }
                }
            }
        }
        (n, bytes)
    }

    /// Check every blob against its name. A damaged blob is moved out of the
    /// store (its generations keep the damaged bytes until they are replaced;
    /// `nirux update` fetches a good copy). Returns the damaged names.
    pub fn verify(&self) -> io::Result<(u64, Vec<String>)> {
        let mut bad = Vec::new();
        let mut n = 0;
        let Ok(rd) = fs::read_dir(&self.root) else {
            return Ok((0, bad));
        };
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            if !util::is_sha256(&name) {
                continue;
            }
            n += 1;
            if sha256_file(&e.path())? != name {
                let aside = self.root.join(".tmp").join(format!("damaged-{name}"));
                let _ = fs::create_dir_all(self.root.join(".tmp"));
                let _ = fs::rename(e.path(), aside);
                bad.push(name);
            }
        }
        Ok((n, bad))
    }
}

pub fn set_mode(p: &Path, mode: u32) -> io::Result<()> {
    use std::os::unix::fs::PermissionsExt;
    fs::set_permissions(p, fs::Permissions::from_mode(mode))
}

/// The files running programs execute (`/proc/PID/exe`), resolved.
pub fn running_exes() -> HashSet<PathBuf> {
    let proc_root = std::env::var("NIRUX_PROC").unwrap_or_else(|_| "/proc".into());
    let mut set = HashSet::new();
    if let Ok(rd) = fs::read_dir(&proc_root) {
        for e in rd.flatten() {
            let name = e.file_name();
            if !name.to_string_lossy().bytes().all(|c| c.is_ascii_digit()) {
                continue;
            }
            if let Ok(t) = fs::read_link(e.path().join("exe")) {
                let s = t.to_string_lossy();
                let s = s.strip_suffix(" (deleted)").unwrap_or(&s);
                set.insert(PathBuf::from(s));
            }
        }
    }
    set
}

/// Disk use of TREES: bytes as `du --apparent-size` would add them per path,
/// and the bytes on disk with every inode counted once.
pub fn usage(trees: &[PathBuf]) -> (u64, u64, u64) {
    let mut seen = HashSet::new();
    let (mut apparent, mut unique, mut files) = (0u64, 0u64, 0u64);
    let mut stack: Vec<PathBuf> = trees.to_vec();
    while let Some(d) = stack.pop() {
        let Ok(m) = fs::symlink_metadata(&d) else {
            continue;
        };
        if m.is_dir() {
            if let Ok(rd) = fs::read_dir(&d) {
                stack.extend(rd.flatten().map(|e| e.path()));
            }
            continue;
        }
        if !m.is_file() {
            continue;
        }
        files += 1;
        apparent += m.len();
        if seen.insert((m.dev(), m.ino())) {
            unique += m.blocks() * 512;
        }
    }
    (apparent, unique, files)
}
