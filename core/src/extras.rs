//! `nirux extras`: the optional programs the manifest pins after the core
//! components (docs/design/gui-generations.md), one line each:
//!
//! ```text
//! NAME VERSION app repo=REPO (sums=SHA256|bundle=SHA256) source=SHA256
//! NAME VERSION vendor repo=REPO source=SHA256 [bundle=SHA256]
//! ```
//!
//! This module is the logic of the extras commands: the rows of the
//! manifest, the selection (`$STATE/extras-selected`), the installed
//! versions, the pinned downloads, the vendor installers and uninstallers,
//! and the extras that left the suite. The shell keeps what needs the
//! distribution glue and passes it in: the sudo shim for vendor installers
//! (`--sudo-path`), apps in program generations (`apps_rebuild`), the safety
//! snapshot and the REAPER steps after an update.
//!
//! Vendor extras come from a source archive (or a prebuilt bundle) whose
//! SHA-256 the signed manifest pins: GitHub makes the source archives, so
//! they carry no signature of their own, and the pin is the check, whatever
//! the signature policy (`NIRUX_SIGNATURES`). This holds for every vendor
//! extra: the nirusid and reaper-suite sources, the nirudictate source and
//! the nirux-audio bundle among them. The downloads go through the content
//! store (a partial download resumes, a pinned archive the store has costs
//! one check), and the archives of several extras download in parallel; the
//! installers then run one after the other, in the order and with the
//! messages of the shell commands they replace.

use crate::net::Net;
use crate::store::Store;
use crate::util::{self, env_num, sha256_file, Fail, Res};
use std::collections::HashMap;
use std::fs;
use std::io::IsTerminal;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};

/// Extras that left the suite. Each is removed once with the uninstaller of
/// its last pinned source: NIRUORG was replaced by NIRUFM (0.12.317).
const RETIRED: &str =
    "niruorg niruorg 0.6.1 d012b5802fdf1253bb887c50395a2d611cd4958c43cad57650a0752bdefd1138\n";

const USAGE: &str = "usage: nirux-core extras [--state DIR] [--manifest FILE] [--selected FILE] [--sudo-path DIRS]
         list | table | row NAME | class NAME | classify NAME... | selected NAME | select NAME | unselect NAME
         | version NAME | pending | install NAME... | update | uninstall [--apps-only] NAME... [--purge] | retire [--check]";

/// `NAME REPO VERSION SOURCE_SHA256 [BUNDLE_SHA256]`: the row the extras
/// commands use. Only vendor extras carry a bundle: an app never runs an
/// installer.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Row {
    pub name: String,
    pub repo: String,
    pub version: String,
    pub source: String,
    pub bundle: Option<String>,
}

impl Row {
    fn line(&self) -> String {
        match &self.bundle {
            Some(b) => format!(
                "{} {} {} {} {b}",
                self.name, self.repo, self.version, self.source
            ),
            None => format!(
                "{} {} {} {}",
                self.name, self.repo, self.version, self.source
            ),
        }
    }

    fn parse(line: &str) -> Option<Row> {
        let f: Vec<&str> = line.split_whitespace().collect();
        if f.len() < 4 {
            return None;
        }
        Some(Row {
            name: f[0].into(),
            repo: f[1].into(),
            version: f[2].into(),
            source: f[3].into(),
            bundle: f.get(4).map(|b| b.to_string()),
        })
    }
}

#[derive(Default, Debug)]
pub struct Manifest {
    pub rows: Vec<Row>,
    /// NAME and the third field of its first line with more than two fields.
    classes: Vec<(String, String)>,
}

impl Manifest {
    pub fn parse(text: &str) -> Manifest {
        let mut m = Manifest::default();
        for line in text.lines() {
            let f: Vec<&str> = line.split_whitespace().collect();
            if f.len() <= 2 {
                continue;
            }
            if !m.classes.iter().any(|(n, _)| n == f[0]) {
                m.classes.push((f[0].into(), f[2].into()));
            }
            if f[2] != "app" && f[2] != "vendor" {
                continue;
            }
            let (mut repo, mut source, mut bundle) = (f[0].to_string(), "-".to_string(), None);
            for kv in &f[3..] {
                let Some((k, v)) = kv.split_once('=') else {
                    continue;
                };
                match k {
                    "repo" => repo = v.into(),
                    "source" => source = v.into(),
                    "bundle" if f[2] == "vendor" => bundle = Some(v.to_string()),
                    _ => {}
                }
            }
            m.rows.push(Row {
                name: f[0].into(),
                repo,
                version: f[1].into(),
                source,
                bundle: bundle.filter(|b| !b.is_empty()),
            });
        }
        m
    }

    pub fn row(&self, name: &str) -> Option<&Row> {
        self.rows.iter().find(|r| r.name == name)
    }

    /// app or vendor; empty for a name the manifest does not class.
    pub fn class(&self, name: &str) -> &str {
        self.classes
            .iter()
            .find(|(n, _)| n == name)
            .map(|(_, c)| c.as_str())
            .unwrap_or("")
    }
}

/// The last field of the first non-empty line of `--version` output
/// ("NIRUSID 0.1.1"; later lines may describe libraries).
pub fn version_of_output(out: &str) -> String {
    out.lines()
        .find_map(|l| l.split_whitespace().last())
        .unwrap_or("")
        .to_string()
}

/// `version_at_least A B`: A >= B, comparing dotted numbers.
pub fn version_at_least(a: &str, b: &str) -> bool {
    let num = |s: &str| -> u64 {
        let d: String = s
            .trim_start()
            .chars()
            .take_while(|c| c.is_ascii_digit())
            .collect();
        d.parse().unwrap_or(0)
    };
    let x: Vec<&str> = a.split('.').collect();
    let y: Vec<&str> = b.split('.').collect();
    for i in 0..x.len().max(y.len()) {
        let (p, q) = (
            x.get(i).map(|s| num(s)).unwrap_or(0),
            y.get(i).map(|s| num(s)).unwrap_or(0),
        );
        if p != q {
            return p > q;
        }
    }
    true
}

/// The selection file: names, one per line, kept sorted (`LC_ALL=C sort -u`).
pub fn selection_add(text: &str, name: &str) -> String {
    let mut lines: Vec<&str> = text.lines().collect();
    if !lines.contains(&name) {
        lines.push(name);
    }
    lines.sort_unstable();
    lines.dedup();
    let mut out = String::new();
    for l in lines {
        out.push_str(l);
        out.push('\n');
    }
    out
}

/// Every line whose first field is not NAME.
pub fn selection_remove(text: &str, name: &str) -> String {
    let mut out = String::new();
    for l in text.lines() {
        if l.split_whitespace().next() != Some(name) {
            out.push_str(l);
            out.push('\n');
        }
    }
    out
}

fn selection_has(text: &str, name: &str) -> bool {
    text.lines()
        .any(|l| l.split_whitespace().next() == Some(name))
}

/// Why a pinned archive is not here.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Miss {
    Download,
    Mismatch,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Kind {
    Bundle,
    Source,
}

/// A pinned archive fetched ahead of its installer.
struct Pre {
    kind: Kind,
    got: Result<PathBuf, Miss>,
}

/// A private work directory (`mktemp -d $TMPDIR/nirux-extra.XXXXXX`),
/// removed with everything in it when it goes out of scope.
struct Work(PathBuf);

impl Work {
    fn new() -> Option<Work> {
        Work::under(Path::new(&util::env_or("TMPDIR", "/tmp")))
    }

    fn under(base: &Path) -> Option<Work> {
        static SEQ: AtomicU64 = AtomicU64::new(0);
        const C: &[u8] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";
        for _ in 0..100 {
            let mut x = std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_nanos() as u64)
                .unwrap_or(0)
                ^ ((std::process::id() as u64) << 32)
                ^ SEQ.fetch_add(0x9e37_79b9, Ordering::Relaxed);
            let mut name = String::from("nirux-extra.");
            for _ in 0..6 {
                name.push(C[(x % C.len() as u64) as usize] as char);
                x = (x / C.len() as u64) ^ x.rotate_left(17);
            }
            let p = base.join(name);
            match fs::create_dir(&p) {
                Ok(()) => {
                    let _ = fs::set_permissions(&p, fs::Permissions::from_mode(0o700));
                    return Some(Work(p));
                }
                Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
                Err(_) => return None,
            }
        }
        None
    }
}

impl Drop for Work {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

fn say(line: &str) {
    println!("{line}");
}

pub struct Extras {
    state: PathBuf,
    selected: PathBuf,
    sudo_path: String,
    home: PathBuf,
    m: Manifest,
    net: Net,
    store: Store,
    jobs: usize,
    glibc: OnceLock<Option<String>>,
}

impl Extras {
    fn new(
        state: PathBuf,
        manifest: Option<PathBuf>,
        selected: Option<PathBuf>,
        sudo_path: String,
    ) -> Extras {
        let m = manifest
            .and_then(|p| fs::read_to_string(p).ok())
            .map(|t| Manifest::parse(&t))
            .unwrap_or_default();
        Extras {
            selected: selected.unwrap_or_else(|| state.join("extras-selected")),
            store: Store::new(&state),
            state,
            sudo_path,
            home: PathBuf::from(util::env_or("HOME", "/")),
            m,
            net: Net::from_env(),
            jobs: env_num("NIRUX_JOBS", 4).clamp(1, 16) as usize,
            glibc: OnceLock::new(),
        }
    }

    fn row(&self, name: &str) -> Res<Row> {
        self.m
            .row(name)
            .cloned()
            .ok_or_else(|| Fail::new(format!("unknown extra: {name}")))
    }

    fn is_app(&self, name: &str) -> bool {
        self.m.class(name) == "app"
    }

    fn retired(&self) -> Vec<Row> {
        // Tests give their own table; production has the one above.
        let text = std::env::var("NIRUX_EXTRAS_RETIRED")
            .ok()
            .filter(|p| !p.is_empty())
            .and_then(|p| fs::read_to_string(p).ok())
            .unwrap_or_else(|| RETIRED.to_string());
        text.lines().filter_map(Row::parse).collect()
    }

    // ── The selection ───────────────────────────────────────────────────

    fn selection(&self) -> Option<String> {
        fs::read_to_string(&self.selected).ok()
    }

    fn selected_names(&self) -> Vec<String> {
        // `while read -r name`: one name per line, blanks trimmed.
        self.selection()
            .unwrap_or_default()
            .lines()
            .map(|l| l.trim().to_string())
            .collect()
    }

    pub fn is_selected(&self, name: &str) -> bool {
        self.selection()
            .map(|t| selection_has(&t, name))
            .unwrap_or(false)
    }

    pub fn select(&self, name: &str) -> Res<()> {
        self.row(name)?;
        let fail = |_| Fail::new("could not update extras selection");
        if let Some(dir) = self.selected.parent() {
            fs::create_dir_all(dir).map_err(fail)?;
        }
        let text = self.selection().unwrap_or_default();
        let new = selection_add(&text, name);
        if new != text || !self.selected.exists() {
            util::write_atomic(&self.selected, new.as_bytes()).map_err(fail)?;
        }
        Ok(())
    }

    pub fn unselect(&self, name: &str) -> Res<()> {
        let Some(text) = self.selection() else {
            return Ok(());
        };
        let new = selection_remove(&text, name);
        if new != text {
            util::write_atomic(&self.selected, new.as_bytes())
                .map_err(|_| Fail::new("could not update extras selection"))?;
        }
        Ok(())
    }

    // ── Installed versions ──────────────────────────────────────────────

    /// The installed version: what the active generation holds for an app,
    /// else what the program says. None when there is no such program; an
    /// empty version when it says nothing.
    pub fn version(&self, name: &str) -> Option<String> {
        // Once apps live in generations, a plain file of the same name is
        // not the app.
        if self.state.join("current/apps").is_dir() && self.is_app(name) {
            let text = fs::read_to_string(self.state.join("current/apps").join(name)).ok()?;
            let first = text.lines().next().unwrap_or("");
            return Some(first.split_whitespace().nth(1).unwrap_or("").to_string());
        }
        let local = self.home.join(".local/bin").join(name);
        let bin = if executable(&local) {
            local
        } else {
            which(name)?
        };
        // The whole output is read so the program never sees a closed pipe.
        let out = Command::new(&bin)
            .arg("--version")
            .stderr(Stdio::null())
            .output()
            .map(|o| String::from_utf8_lossy(&o.stdout).into_owned())
            .unwrap_or_default();
        Some(version_of_output(&out))
    }

    fn installed(&self, name: &str) -> String {
        self.version(name).unwrap_or_default()
    }

    pub fn list(&self) {
        say(&format!(
            "{:<12} {:<9} {:<12} {}",
            "NAME", "PINNED", "INSTALLED", "SELECTED"
        ));
        let text = self.selection();
        for r in &self.m.rows {
            let installed = self.installed(&r.name);
            let selected = text
                .as_deref()
                .map(|t| selection_has(t, &r.name))
                .unwrap_or(false);
            say(&format!(
                "{:<12} {:<9} {:<12} {}",
                r.name,
                r.version,
                if installed.is_empty() {
                    "-"
                } else {
                    &installed
                },
                if selected { "yes" } else { "no" }
            ));
        }
    }

    /// `NAME PINNED` for each selected extra whose installed version is not
    /// the pin, apps included.
    pub fn pending(&self) -> Vec<(String, String)> {
        let mut out = Vec::new();
        for name in self.selected_names() {
            let Some(r) = self.m.row(&name) else { continue };
            if self.installed(&name) != r.version {
                out.push((name, r.version.clone()));
            }
        }
        out
    }

    // ── Downloads ───────────────────────────────────────────────────────

    fn source_url(&self, r: &Row) -> String {
        format!(
            "{}/nirucon/{}/archive/refs/tags/v{}.tar.gz",
            self.net.github, r.repo, r.version
        )
    }

    fn bundle_name(r: &Row) -> String {
        format!("{}-{}-x86_64-linux", r.repo, r.version)
    }

    /// The archive with checksum SHA, as a blob of the content store: the
    /// store's copy when it has one, else a download (resumed from a partial
    /// one, and fetched once more from the start when a resumed copy does
    /// not match).
    fn fetch_pinned(&self, url: &str, sha: &str) -> Result<PathBuf, Miss> {
        if !util::is_sha256(sha) {
            // A pin that is no checksum matches nothing that can be fetched.
            let tmp = Work::new().ok_or(Miss::Download)?;
            let p = tmp.0.join("archive");
            return if self.net.fetch(url, &p) {
                Err(Miss::Mismatch)
            } else {
                Err(Miss::Download)
            };
        }
        if self.store.has_verified(sha) {
            return Ok(self.store.blob(sha));
        }
        self.store.ensure().map_err(|_| Miss::Download)?;
        let part = self.store.partial(sha);
        let resumed = fs::metadata(&part).map(|m| m.len() > 0).unwrap_or(false);
        for round in 0..2 {
            if !self.net.fetch(url, &part) {
                return Err(Miss::Download);
            }
            if sha256_file(&part).map(|h| h == sha).unwrap_or(false) {
                return self.store.insert(&part, sha).map_err(|_| Miss::Download);
            }
            let _ = fs::remove_file(&part);
            if round == 0 && !resumed {
                break;
            }
        }
        Err(Miss::Mismatch)
    }

    /// The glibc of this computer, when a prebuilt bundle may be used for R:
    /// the pin carries the bundle's checksum, this is x86_64 with glibc, and
    /// NIRUX_EXTRAS_FROM_SOURCE is not 1.
    fn prebuilt_glibc(&self, r: &Row) -> Option<String> {
        if std::env::var("NIRUX_EXTRAS_FROM_SOURCE").as_deref() == Ok("1") {
            return None;
        }
        let pin = r.bundle.as_deref()?;
        if !util::is_sha256(pin) {
            return None;
        }
        let arch = std::env::var("NIRUX_EXTRAS_ARCH")
            .ok()
            .filter(|a| !a.is_empty())
            .unwrap_or_else(|| std::env::consts::ARCH.to_string());
        if arch != "x86_64" {
            return None;
        }
        self.glibc
            .get_or_init(|| {
                let out = Command::new("getconf")
                    .arg("GNU_LIBC_VERSION")
                    .stdin(Stdio::null())
                    .stderr(Stdio::null())
                    .output()
                    .ok()?;
                let s = String::from_utf8_lossy(&out.stdout).into_owned();
                s.split_whitespace().nth(1).map(str::to_string)
            })
            .clone()
    }

    fn first_choice(&self, r: &Row) -> Kind {
        if self.prebuilt_glibc(r).is_some() {
            Kind::Bundle
        } else {
            Kind::Source
        }
    }

    fn fetch_kind(&self, r: &Row, kind: Kind) -> Result<PathBuf, Miss> {
        match kind {
            Kind::Bundle => self.fetch_pinned(
                &self.net.release_url(
                    &r.repo,
                    &r.version,
                    &format!("{}.tar.gz", Self::bundle_name(r)),
                ),
                r.bundle.as_deref().unwrap_or(""),
            ),
            Kind::Source => self.fetch_pinned(&self.source_url(r), &r.source),
        }
    }

    /// The archives of WANT, a few at a time, before any installer runs.
    fn prefetch(&self, want: Vec<(Row, Kind)>) -> HashMap<String, Pre> {
        let mut out = HashMap::new();
        if want.is_empty() {
            return out;
        }
        let queue = Mutex::new(want.into_iter().collect::<std::collections::VecDeque<_>>());
        let done: Mutex<Vec<(String, Pre)>> = Mutex::new(Vec::new());
        let workers = self
            .jobs
            .min(queue.lock().map(|q| q.len()).unwrap_or(1))
            .max(1);
        std::thread::scope(|sc| {
            for _ in 0..workers {
                let (queue, done) = (&queue, &done);
                sc.spawn(move || loop {
                    let Some((r, kind)) = queue.lock().ok().and_then(|mut q| q.pop_front()) else {
                        return;
                    };
                    let got = self.fetch_kind(&r, kind);
                    if let Ok(mut d) = done.lock() {
                        d.push((r.name.clone(), Pre { kind, got }));
                    }
                });
            }
        });
        for (name, pre) in done.into_inner().unwrap_or_default() {
            out.entry(name).or_insert(pre);
        }
        out
    }

    /// The archive of R as KIND: the prefetched one, else fetched now.
    fn take(&self, r: &Row, kind: Kind, pre: &mut Option<Pre>) -> Result<PathBuf, Miss> {
        match pre.take() {
            Some(p) if p.kind == kind => p.got,
            _ => self.fetch_kind(r, kind),
        }
    }

    // ── Installers ──────────────────────────────────────────────────────

    /// `bash ./SCRIPT ARGS` in DIR, with the sudo shim and ~/.local/bin on
    /// PATH. Asking for an extra is the consent to install its packages:
    /// with a terminal the vendor installer still asks as usual; without
    /// one (a deployment, a graphical update) it is told that the answer is
    /// yes.
    fn run_script(&self, dir: &Path, script: &str, args: &[&str]) -> bool {
        let path = format!(
            "{}{}:{}",
            self.sudo_path,
            self.home.join(".local/bin").display(),
            std::env::var("PATH").unwrap_or_default()
        );
        let mut c = Command::new("bash");
        c.arg(format!("./{script}"))
            .args(args)
            .current_dir(dir)
            .env("PATH", path);
        if std::io::stdin().is_terminal() {
            c.env_remove("NIRUX_ASSUME_YES");
        } else {
            c.env("NIRUX_ASSUME_YES", "1");
        }
        c.status().map(|s| s.success()).unwrap_or(false)
    }

    /// Unpack ARCHIVE into WORK; the first directory in it.
    fn unpack(archive: &Path, work: &Path) -> Option<Option<PathBuf>> {
        let ok = Command::new("tar")
            .arg("-xzf")
            .arg(archive)
            .arg("-C")
            .arg(work)
            .stdin(Stdio::null())
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !ok {
            return None;
        }
        Some(first_dir(work))
    }

    /// Download the pinned source of R and unpack it (`extras_fetch`): the
    /// work directory and the unpacked tree.
    fn source(&self, r: &Row, pre: &mut Option<Pre>) -> Res<(Work, PathBuf)> {
        let work =
            Work::new().ok_or_else(|| Fail::new("could not create extras work directory"))?;
        say(&format!("Downloading {} {} ...", r.repo, r.version));
        let archive = match self.take(r, Kind::Source, pre) {
            Ok(a) => a,
            Err(Miss::Download) => {
                return Err(Fail::new(format!(
                    "could not download {} {}",
                    r.repo, r.version
                )))
            }
            Err(Miss::Mismatch) => {
                return Err(Fail::new(format!(
                    "checksum mismatch for {} {}; nothing changed",
                    r.repo, r.version
                )))
            }
        };
        match Self::unpack(&archive, &work.0) {
            None => Err(Fail::new(format!(
                "could not unpack {} {}",
                r.repo, r.version
            ))),
            Some(None) => Err(Fail::new(format!("{} {} is empty", r.repo, r.version))),
            Some(Some(src)) => Ok((work, src)),
        }
    }

    /// Install R from its prebuilt release bundle: the program is built once
    /// by the extra's release workflow (Debian 12, glibc 2.36) instead of by
    /// cargo on every computer. A bundle that cannot be fetched, does not
    /// match, needs a newer glibc or whose installer fails returns None, and
    /// the caller builds from the pinned source. An unverified bundle is
    /// never unpacked.
    fn prebuilt(&self, r: &Row, pre: &mut Option<Pre>) -> Option<Work> {
        let host = self.prebuilt_glibc(r)?;
        let bundle = Self::bundle_name(r);
        let work = Work::new()?;
        say(&format!(
            "Downloading {} {} (prebuilt) ...",
            r.repo, r.version
        ));
        let archive = match self.take(r, Kind::Bundle, pre) {
            Ok(a) => a,
            Err(Miss::Download) => {
                say(&format!(
                    "{} {}: the prebuilt bundle could not be downloaded; building from source.",
                    r.repo, r.version
                ));
                return None;
            }
            Err(Miss::Mismatch) => {
                say(&format!(
                    "{} {}: the prebuilt bundle does not match its pin; building from source.",
                    r.repo, r.version
                ));
                return None;
            }
        };
        let dir = work.0.join(&bundle);
        if Self::unpack(&archive, &work.0).is_none()
            || !dir.join("install.sh").is_file()
            || !dir.join("MANIFEST").is_file()
        {
            say(&format!(
                "{} {}: the prebuilt bundle is incomplete; building from source.",
                r.repo, r.version
            ));
            return None;
        }
        let floor = fs::read_to_string(dir.join("MANIFEST"))
            .unwrap_or_default()
            .lines()
            .find_map(|l| {
                let mut f = l.split_whitespace();
                (f.next() == Some("glibc")).then(|| f.next().unwrap_or("").to_string())
            })
            .unwrap_or_default();
        if floor.is_empty() || !version_at_least(&host, &floor) {
            say(&format!(
                "{} {}: the prebuilt programs need glibc {} (this computer has {host}); building from source.",
                r.repo,
                r.version,
                if floor.is_empty() { "?" } else { &floor }
            ));
            return None;
        }
        say(&format!("Installing {} {} (prebuilt).", r.repo, r.version));
        let at = dir.display().to_string();
        if !self.run_script(&dir, "install.sh", &["--prebuilt", &at]) {
            say(&format!(
                "the prebuilt {} installer failed; building from source.",
                r.repo
            ));
            return None;
        }
        Some(work)
    }

    /// Install one vendor extra: the prebuilt bundle when it may be used,
    /// else the pinned source with its own installer; then select it.
    fn install_one(&self, name: &str, mut pre: Option<Pre>) -> Res<()> {
        let r = self.row(name)?;
        let _work = match self.prebuilt(&r, &mut pre) {
            Some(w) => w,
            None => {
                let (work, src) = self.source(&r, &mut pre)?;
                if !src.join("install.sh").is_file() {
                    return Err(Fail::new(format!(
                        "{} {} has no installer",
                        r.repo, r.version
                    )));
                }
                say(&format!(
                    "Installing {} {} (the vendor installer may ask for confirmation).",
                    r.repo, r.version
                ));
                if !self.run_script(&src, "install.sh", &[]) {
                    return Err(Fail::new(format!(
                        "{} installer failed; existing data was not intentionally removed",
                        r.repo
                    )));
                }
                work
            }
        };
        let installed = self.installed(name);
        if installed.is_empty() {
            return Err(Fail::new(format!(
                "{} installed without a working {name} command",
                r.repo
            )));
        }
        self.select(name)?;
        say(&format!("Installed {name} {installed}"));
        Ok(())
    }

    /// The archives NAMES will need first, fetched together.
    fn prefetch_install(&self, names: &[String]) -> HashMap<String, Pre> {
        let mut want: Vec<(Row, Kind)> = Vec::new();
        for n in names {
            if let Some(r) = self.m.row(n) {
                if !want.iter().any(|(w, _)| w.name == r.name) {
                    want.push((r.clone(), self.first_choice(r)));
                }
            }
        }
        self.prefetch(want)
    }

    /// `nirux extras install` for vendor extras (apps go into a generation,
    /// which the shell builds).
    pub fn install(&self, names: &[String]) -> Res<()> {
        for n in names {
            self.row(n)?;
        }
        let mut pre = self.prefetch_install(names);
        for n in names {
            self.install_one(n, pre.remove(n))?;
        }
        Ok(())
    }

    /// The vendor part of `nirux extras update`: every selected vendor extra
    /// that is not at its pin is installed; the archives of all of them
    /// download first, together.
    pub fn update(&self) -> Res<()> {
        if !self.selected.is_file() {
            return Err(Fail::new("no extras selected"));
        }
        let names = self.selected_names();
        let todo: Vec<String> = names
            .iter()
            .filter(|n| !n.is_empty() && !self.is_app(n))
            .filter(|n| {
                self.m
                    .row(n)
                    .map(|r| self.installed(n) != r.version)
                    .unwrap_or(false)
            })
            .cloned()
            .collect();
        let mut pre = self.prefetch_install(&todo);
        for name in &names {
            if name.is_empty() || self.is_app(name) {
                continue;
            }
            let Some(r) = self.m.row(name) else { continue };
            let installed = self.installed(name);
            if installed == r.version {
                say(&format!("{name} {installed} is current"));
            } else {
                self.install_one(name, pre.remove(name))?;
            }
        }
        Ok(())
    }

    /// Remove extras with their own uninstaller from the pinned source, then
    /// forget the selection. `--purge` is passed on; an uninstaller without
    /// purge support keeps its data, as its README describes. Apps leave
    /// with a new generation the shell builds (after `--apps-only`, which
    /// unselects them and names them); their data stays unless --purge runs
    /// the app's own uninstaller for it.
    pub fn uninstall(&self, args: &[String], apps_only: bool) -> Res<()> {
        let mut purge = false;
        let mut names: Vec<String> = Vec::new();
        for a in args {
            match a.as_str() {
                "--purge" => purge = true,
                s if s.starts_with('-') => return Err(Fail::new(format!("unknown option: {s}"))),
                _ => names.push(a.clone()),
            }
        }
        if names.is_empty() {
            return Err(Fail::new("usage: nirux extras uninstall NAME... [--purge]"));
        }
        for n in &names {
            self.row(n)?;
        }
        if apps_only {
            for n in &names {
                if self.is_app(n) {
                    self.unselect(n)?;
                    say(n);
                }
            }
            return Ok(());
        }
        let want: Vec<(Row, Kind)> = names
            .iter()
            .filter(|n| purge || !self.is_app(n))
            .filter_map(|n| self.m.row(n).cloned())
            .map(|r| (r, Kind::Source))
            .collect();
        let mut pre = self.prefetch(want);
        for name in &names {
            let r = self.row(name)?;
            let mut p = pre.remove(name);
            if self.is_app(name) {
                if !purge {
                    continue;
                }
                let (_work, src) = self.source(&r, &mut p)?;
                if src.join("uninstall.sh").is_file()
                    && !self.run_script(&src, "uninstall.sh", &["--purge"])
                {
                    say(&format!(
                        "the {name} uninstaller could not remove all of its data"
                    ));
                }
                continue;
            }
            let (_work, src) = self.source(&r, &mut p)?;
            if !src.join("uninstall.sh").is_file() {
                return Err(Fail::new(format!(
                    "{} {} has no uninstaller; see its README",
                    r.repo, r.version
                )));
            }
            say(&format!(
                "Removing {name} with its {} uninstaller{}.",
                r.version,
                if purge { " (purge)" } else { "" }
            ));
            let args: &[&str] = if purge { &["--purge"] } else { &[] };
            if !self.run_script(&src, "uninstall.sh", args) {
                return Err(Fail::new(format!("{name} uninstaller failed")));
            }
            self.unselect(name)?;
            say(&format!(
                "Removed {name}; it is no longer selected for updates."
            ));
        }
        Ok(())
    }

    /// Retired extras that are still installed here.
    pub fn retire_due(&self) -> Vec<Row> {
        self.retired()
            .into_iter()
            .filter(|r| !self.installed(&r.name).is_empty())
            .collect()
    }

    /// Remove each retired extra that is installed with the uninstaller of
    /// its last pinned source; forget the selection of one that is not. A
    /// failure only leaves it installed.
    pub fn retire(&self) {
        for r in self.retired() {
            if self.installed(&r.name).is_empty() {
                let _ = self.unselect(&r.name);
                continue;
            }
            say(&format!(
                "{} left the suite (NIRUFM replaces it); removing it with its {} uninstaller.",
                r.name, r.version
            ));
            let Some(work) = Work::new() else { continue };
            let src = match self.fetch_pinned(&self.source_url(&r), &r.source) {
                Ok(a) => Self::unpack(&a, &work.0),
                Err(_) => None,
            };
            let Some(src) = src else {
                say(&format!(
                    "could not fetch the {} uninstaller; it stays installed",
                    r.name
                ));
                continue;
            };
            let ok = src
                .filter(|s| s.join("uninstall.sh").is_file())
                .map(|s| self.run_script(&s, "uninstall.sh", &[]))
                .unwrap_or(false);
            if ok {
                let _ = self.unselect(&r.name);
                say(&format!("Removed {}.", r.name));
            } else {
                say(&format!(
                    "the {} uninstaller failed; it stays installed",
                    r.name
                ));
            }
        }
    }
}

fn executable(p: &Path) -> bool {
    fs::metadata(p)
        .map(|m| m.permissions().mode() & 0o111 != 0)
        .unwrap_or(false)
}

/// `command -v NAME` for a program.
fn which(name: &str) -> Option<PathBuf> {
    let path = std::env::var("PATH").unwrap_or_default();
    for dir in path.split(':') {
        let dir = if dir.is_empty() { "." } else { dir };
        let p = Path::new(dir).join(name);
        if fs::metadata(&p)
            .map(|m| m.is_file() && m.permissions().mode() & 0o111 != 0)
            .unwrap_or(false)
        {
            return Some(p);
        }
    }
    None
}

fn first_dir(dir: &Path) -> Option<PathBuf> {
    fs::read_dir(dir)
        .ok()?
        .flatten()
        .find(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false))
        .map(|e| e.path())
}

fn usage() -> Res<u8> {
    eprintln!("{USAGE}");
    Ok(2)
}

/// `nirux-core extras [OPTIONS] COMMAND ARGS...`: the options come before
/// the command; everything after it belongs to the command.
pub fn main(argv: &[String], default_state: PathBuf) -> Res<u8> {
    let mut state = default_state;
    let mut manifest: Option<PathBuf> = None;
    let mut selected: Option<PathBuf> = None;
    let mut sudo_path = String::new();
    let mut i = 0;
    let value = |i: usize, flag: &str| -> Res<String> {
        argv.get(i + 1)
            .cloned()
            .ok_or_else(|| Fail::new(format!("missing value for {flag}")))
    };
    while i < argv.len() {
        match argv[i].as_str() {
            "--state" => state = PathBuf::from(value(i, "--state")?),
            "--manifest" => {
                let v = value(i, "--manifest")?;
                manifest = (!v.is_empty()).then(|| PathBuf::from(v));
            }
            "--selected" => {
                let v = value(i, "--selected")?;
                selected = (!v.is_empty()).then(|| PathBuf::from(v));
            }
            "--sudo-path" => sudo_path = value(i, "--sudo-path")?,
            _ => break,
        }
        i += 2;
    }
    let Some(cmd) = argv.get(i) else {
        return usage();
    };
    let rest = &argv[i + 1..];
    let x = Extras::new(state, manifest, selected, sudo_path);
    let one = || rest.first().filter(|_| rest.len() == 1).cloned();
    match cmd.as_str() {
        "table" => {
            for r in &x.m.rows {
                say(&r.line());
            }
            Ok(0)
        }
        "row" => {
            let Some(n) = one() else { return usage() };
            Ok(match x.m.row(&n) {
                Some(r) => {
                    say(&r.line());
                    0
                }
                None => 1,
            })
        }
        "class" => {
            let Some(n) = one() else { return usage() };
            let c = x.m.class(&n);
            if !c.is_empty() {
                say(c);
            }
            Ok(0)
        }
        "classify" => {
            for n in rest {
                x.row(n)?;
            }
            for n in rest {
                say(&format!("{n} {}", x.m.class(n)));
            }
            Ok(0)
        }
        "selected" => {
            let Some(n) = one() else { return usage() };
            Ok(if x.is_selected(&n) { 0 } else { 1 })
        }
        "select" => {
            let Some(n) = one() else { return usage() };
            x.select(&n)?;
            Ok(0)
        }
        "unselect" => {
            let Some(n) = one() else { return usage() };
            x.unselect(&n)?;
            Ok(0)
        }
        "version" => {
            let Some(n) = one() else { return usage() };
            Ok(match x.version(&n) {
                Some(v) => {
                    say(&v);
                    0
                }
                None => 1,
            })
        }
        "list" | "status" => {
            x.list();
            Ok(0)
        }
        "pending" => {
            for (n, v) in x.pending() {
                say(&format!("{n} {v}"));
            }
            Ok(0)
        }
        "install" => {
            x.install(rest)?;
            Ok(0)
        }
        "update" => {
            x.update()?;
            Ok(0)
        }
        "uninstall" | "remove" => {
            let apps_only = rest.iter().any(|a| a == "--apps-only");
            let args: Vec<String> = rest
                .iter()
                .filter(|a| *a != "--apps-only")
                .cloned()
                .collect();
            x.uninstall(&args, apps_only)?;
            Ok(0)
        }
        "retire" => {
            if rest.iter().any(|a| a == "--check") {
                for r in x.retire_due() {
                    say(&r.name);
                }
            } else {
                x.retire();
            }
            Ok(0)
        }
        _ => usage(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const M: &str = "suite 0.13.1
niruwm 0.41.0 core sums=x
nirunote 1.2.0 app repo=nirunote sums=aa source=bb
nirudictate 99.0.0 vendor repo=nirudictate source=cc
nirux-audio 0.15.0 vendor repo=nirux-audio source=dd bundle=ee
reaper-suite 1.5.0 vendor repo=reaper source=ff
odd 1.0.0 app bundle=zz junk
";

    #[test]
    fn manifest_rows_and_classes() {
        let m = Manifest::parse(M);
        let lines: Vec<String> = m.rows.iter().map(Row::line).collect();
        assert_eq!(
            lines,
            vec![
                "nirunote nirunote 1.2.0 bb",
                "nirudictate nirudictate 99.0.0 cc",
                "nirux-audio nirux-audio 0.15.0 dd ee",
                "reaper-suite reaper 1.5.0 ff",
                // An app never carries a bundle; a missing source is "-".
                "odd odd 1.0.0 -",
            ]
        );
        assert_eq!(m.class("nirunote"), "app");
        assert_eq!(m.class("reaper-suite"), "vendor");
        assert_eq!(m.class("niruwm"), "core");
        assert_eq!(m.class("suite"), "");
        assert_eq!(m.class("nothing"), "");
        assert!(m.row("niruwm").is_none());
        assert_eq!(Row::parse(&lines[2]).as_ref(), m.row("nirux-audio"));
    }

    #[test]
    fn the_real_manifest_parses() {
        let text = include_str!("../../manifest");
        let m = Manifest::parse(text);
        for vendor in ["nirusid", "reaper-suite", "nirudictate", "nirux-audio"] {
            let r = m.row(vendor).expect(vendor);
            assert!(util::is_sha256(&r.source), "{vendor} has a source pin");
            assert_eq!(m.class(vendor), "vendor");
        }
        assert!(m.row("nirux-audio").unwrap().bundle.is_some());
        assert_eq!(m.row("reaper-suite").unwrap().repo, "reaper");
        assert!(
            m.row("niruorg").is_none(),
            "the retired NIRUORG is not pinned"
        );
        assert!(m.rows.iter().any(|r| m.class(&r.name) == "app"));
    }

    #[test]
    fn retired_table() {
        let r: Vec<Row> = RETIRED.lines().filter_map(Row::parse).collect();
        assert_eq!(r.len(), 1);
        assert_eq!(r[0].name, "niruorg");
        assert!(util::is_sha256(&r[0].source));
    }

    #[test]
    fn versions() {
        assert_eq!(
            version_of_output("NIRUSID 0.1.1\nlibsidplayfp 2.12.0\n"),
            "0.1.1"
        );
        assert_eq!(version_of_output("\n  \nnirugame 3.0.0  \n"), "3.0.0");
        assert_eq!(version_of_output(""), "");
        assert!(version_at_least("2.36", "2.34"));
        assert!(version_at_least("2.34", "2.34"));
        assert!(version_at_least("2.34.1", "2.34"));
        assert!(!version_at_least("2.31", "2.34"));
        assert!(!version_at_least("2.36", "99.0"));
        assert!(version_at_least("10.0", "9.9"));
    }

    #[test]
    fn selection_file() {
        assert_eq!(selection_add("", "b"), "b\n");
        assert_eq!(selection_add("c\na\n", "b"), "a\nb\nc\n");
        assert_eq!(selection_add("a\nb\n", "b"), "a\nb\n");
        assert_eq!(selection_add("b\nb\nB\n", "a"), "B\na\nb\n");
        assert_eq!(selection_remove("a\nb\nb extra\n\nc\n", "b"), "a\n\nc\n");
        assert_eq!(selection_remove("", "b"), "");
        assert!(selection_has("a\n b \n", "b"));
        assert!(!selection_has("ab\n", "b"));
    }

    fn scratch(tag: &str) -> PathBuf {
        let d =
            std::env::temp_dir().join(format!("nirux-extras-test-{tag}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn state_operations() {
        let d = scratch("state");
        let mf = d.join("manifest");
        fs::write(&mf, M).unwrap();
        let state = d.join("state");
        let x = Extras::new(state.clone(), Some(mf), None, String::new());
        assert!(x.select("nobody").is_err(), "an unknown extra is refused");
        x.select("reaper-suite").unwrap();
        x.select("nirudictate").unwrap();
        x.select("nirudictate").unwrap();
        assert_eq!(
            fs::read_to_string(state.join("extras-selected")).unwrap(),
            "nirudictate\nreaper-suite\n"
        );
        assert!(x.is_selected("reaper-suite"));
        x.unselect("reaper-suite").unwrap();
        assert!(!x.is_selected("reaper-suite"));
        // An app is what the active generation holds.
        fs::create_dir_all(state.join("current/apps")).unwrap();
        assert_eq!(x.version("nirunote"), None);
        fs::write(
            state.join("current/apps/nirunote"),
            "nirunote 1.2.0\nbin x\n",
        )
        .unwrap();
        assert_eq!(x.version("nirunote").as_deref(), Some("1.2.0"));
        x.select("nirunote").unwrap();
        let p = x.pending();
        assert_eq!(p, vec![("nirudictate".to_string(), "99.0.0".to_string())]);
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn work_directories_are_private_and_removed() {
        let d = scratch("work");
        let p = {
            let w = Work::under(&d).unwrap();
            let m = fs::metadata(&w.0).unwrap();
            assert_eq!(m.permissions().mode() & 0o777, 0o700);
            assert!(w
                .0
                .file_name()
                .unwrap()
                .to_string_lossy()
                .starts_with("nirux-extra."));
            fs::write(w.0.join("f"), "x").unwrap();
            w.0.clone()
        };
        assert!(!p.exists());
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn uninstall_arguments() {
        let d = scratch("args");
        let mf = d.join("manifest");
        fs::write(&mf, M).unwrap();
        let x = Extras::new(d.join("state"), Some(mf), None, String::new());
        let err = |a: &[&str]| {
            let v: Vec<String> = a.iter().map(|s| s.to_string()).collect();
            x.uninstall(&v, true).err().map(|f| f.0)
        };
        assert_eq!(err(&["-x"]).as_deref(), Some("unknown option: -x"));
        assert_eq!(
            err(&["--purge"]).as_deref(),
            Some("usage: nirux extras uninstall NAME... [--purge]")
        );
        assert_eq!(err(&["nobody"]).as_deref(), Some("unknown extra: nobody"));
        assert_eq!(err(&["nirunote", "--purge"]), None);
        let _ = fs::remove_dir_all(&d);
    }
}
