//! Fetching release files: the checksum list (signed, or pinned by the
//! manifest), then each file from the cheapest place it is in: already in
//! the work directory, in the store (one `stat`), rebuilt from a zstd
//! `--patch-from` delta against a blob the store has, the zstd copy, or the
//! whole file. Files of all releases of one call download in parallel; every
//! download resumes a partial copy and lands in the store only after its
//! checksum matched. The rules and messages are those of `release_files`,
//! `release_optional_file` and `app_fetch_sums` in the shell.

use crate::net::Net;
use crate::report::{n, s, Report};
use crate::sig::{self, Check, Policy};
use crate::store::Store;
use crate::util::{self, fail, sha256_file, Fail, Res, Sums};
use std::collections::{HashSet, VecDeque};
use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::Mutex;
use std::time::{Duration, Instant};

/// The work directory stamp the shell reads: `file VERSION NAME` per file
/// this program put in place.
pub const DONE: &str = ".nirux-core-files";

#[derive(Clone, Debug)]
pub struct Want {
    pub name: String,
    pub optional: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Mode {
    /// `release_files`: the checksum list is fetched fresh.
    Fresh,
    /// `release_optional_file`: the list already in the directory, if any.
    Existing,
}

#[derive(Clone, Debug)]
pub struct Release {
    pub repo: String,
    pub version: String,
    /// Apps: the manifest pins the checksum list; no signature is needed.
    pub pin: Option<String>,
    pub dir: PathBuf,
    pub out: PathBuf,
    pub wants: Vec<Want>,
    pub mode: Mode,
    pub say_already: bool,
}

pub struct Ctx<'a> {
    pub net: Net,
    pub store: Store,
    pub report: &'a Report,
    pub key: String,
    pub policy: Policy,
    pub deltas: bool,
    pub jobs: usize,
}

#[derive(Default, Debug, Clone)]
pub struct Summary {
    pub files: u64,
    pub from_store: u64,
    pub downloaded: u64,
    pub bytes: u64,
    pub seconds: f64,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Source {
    Peer,
    Delta,
    Zst,
    Full,
}

impl Source {
    fn name(self) -> &'static str {
        match self {
            Source::Peer => "peer",
            Source::Delta => "delta",
            Source::Zst => "zst",
            Source::Full => "full",
        }
    }
}

struct Job {
    rel: usize,
    name: String,
    sum: String,
    out: PathBuf,
}

enum Got {
    Ok(PathBuf, u64),
    Failed,
    Mismatch,
}

pub fn zstd_available() -> bool {
    Command::new("zstd")
        .arg("--version")
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

pub fn run(ctx: &Ctx, rels: &[Release]) -> Res<Summary> {
    let started = Instant::now();
    ctx.store
        .ensure()
        .map_err(|e| Fail::new(format!("could not create the store: {e}")))?;
    // Programs installed before the store existed become its first blobs, so
    // an update finds them with a stat.
    match ctx.store.migrate() {
        Ok(m) if m.saved > 0 => ctx.report.say(&format!(
            "Moved the installed programs into the content store: {} files, {} saved.",
            m.linked + m.inserted,
            util::human(m.saved)
        )),
        Ok(_) => {}
        Err(e) => eprintln!(
            "nirux: warning: the content store could not take the installed programs: {e}"
        ),
    }

    // 1. The checksum lists, in parallel.
    let lists: Vec<Res<Option<Sums>>> = std::thread::scope(|sc| {
        let hs: Vec<_> = rels
            .iter()
            .map(|r| sc.spawn(move || checksum_list(ctx, r)))
            .collect();
        hs.into_iter()
            .map(|h| h.join().unwrap_or_else(|_| fail("a worker failed")))
            .collect()
    });
    let mut sums: Vec<Option<Sums>> = Vec::with_capacity(rels.len());
    for l in lists {
        sums.push(l?);
    }

    // 2. What each release still needs; everything else comes from the work
    //    directory or the store.
    let mut summary = Summary::default();
    let mut jobs: Vec<Job> = Vec::new();
    // A second file with the content of one already queued is linked from
    // the store once that one is in: one download, never two writers.
    let mut queued: HashSet<String> = HashSet::new();
    let mut later: Vec<Job> = Vec::new();
    let mut placed: Vec<Vec<String>> = vec![Vec::new(); rels.len()];
    for (i, r) in rels.iter().enumerate() {
        let Some(list) = &sums[i] else { continue };
        for w in &r.wants {
            let sum = match &r.pin {
                Some(_) => match list.app(&w.name) {
                    Some(v) if v.len() == 64 => v.to_string(),
                    _ if w.optional => continue,
                    _ => {
                        return fail(format!(
                            "{} {} lists no checksum for {}",
                            r.repo, r.version, w.name
                        ))
                    }
                },
                None => match list.exact(&w.name) {
                    Some(v) => v.to_ascii_lowercase(),
                    None if w.optional && list.first(&w.name).is_none() => continue,
                    None => return fail(format!("missing or ambiguous checksum for {}", w.name)),
                },
            };
            summary.files += 1;
            let out = r.out.join(&w.name);
            if let Some(parent) = out.parent() {
                fs::create_dir_all(parent)?;
            }
            if fs::symlink_metadata(&out)
                .map(|m| m.is_file())
                .unwrap_or(false)
                && sha256_file(&out).map(|h| h == sum).unwrap_or(false)
            {
                placed[i].push(w.name.clone());
                event_file(ctx, r, &w.name, "present", 0);
                continue;
            }
            // Found with a stat, and still checked: a copy on this computer is
            // trusted exactly as much as a download.
            if ctx.store.has_verified(&sum) && ctx.store.link_out(&sum, &out).is_ok() {
                summary.from_store += 1;
                placed[i].push(w.name.clone());
                touch_cache(ctx, &sum);
                event_file(ctx, r, &w.name, "store", 0);
                continue;
            }
            let job = Job {
                rel: i,
                name: w.name.clone(),
                sum,
                out,
            };
            if queued.insert(job.sum.clone()) {
                jobs.push(job);
            } else {
                later.push(job);
            }
        }
    }

    // 3. Signatures of the releases that download something, in parallel,
    //    before the first byte of them is fetched.
    let need: Vec<usize> = {
        let mut v: Vec<usize> = jobs.iter().map(|j| j.rel).collect();
        v.dedup();
        v
    };
    let checks: Vec<Res<()>> = std::thread::scope(|sc| {
        let hs: Vec<_> = need
            .iter()
            .map(|&i| {
                let r = &rels[i];
                sc.spawn(move || {
                    if r.pin.is_none() {
                        signature(ctx, r)
                    } else {
                        Ok(())
                    }
                })
            })
            .collect();
        hs.into_iter()
            .map(|h| h.join().unwrap_or_else(|_| fail("a worker failed")))
            .collect()
    });
    for c in checks {
        c?;
    }
    for &i in &need {
        ctx.report.say(&format!(
            "Downloading {} {}...",
            rels[i].repo, rels[i].version
        ));
    }
    ctx.report.event(
        "plan",
        &[
            ("releases", n(rels.len() as u64)),
            ("files", n(summary.files)),
            ("from_store", n(summary.from_store)),
            ("downloads", n(jobs.len() as u64)),
        ],
    );

    // 4. The downloads, on a few workers.
    let total_jobs = jobs.len() as u64;
    let queue = Mutex::new(jobs.into_iter().collect::<VecDeque<Job>>());
    let failed: Mutex<Option<(usize, Fail)>> = Mutex::new(None);
    let abort = AtomicBool::new(false);
    let done_bytes = AtomicU64::new(0);
    let done_files = AtomicU64::new(0);
    let inflight: Mutex<HashSet<PathBuf>> = Mutex::new(HashSet::new());
    let finished = AtomicBool::new(false);
    let results: Mutex<Vec<(usize, String)>> = Mutex::new(Vec::new());
    let workers = ctx.jobs.clamp(1, 16).min(total_jobs.max(1) as usize);
    std::thread::scope(|sc| {
        if ctx.report.wants_events() && total_jobs > 0 {
            let (inflight, done_bytes, done_files, finished) =
                (&inflight, &done_bytes, &done_files, &finished);
            sc.spawn(move || {
                let mut last = u64::MAX;
                while !finished.load(Ordering::Relaxed) {
                    std::thread::sleep(Duration::from_millis(250));
                    let partial: u64 = inflight
                        .lock()
                        .map(|s| {
                            s.iter()
                                .filter_map(|p| fs::metadata(p).ok())
                                .map(|m| m.len())
                                .sum()
                        })
                        .unwrap_or(0);
                    let now = done_bytes.load(Ordering::Relaxed) + partial;
                    if now != last {
                        last = now;
                        ctx.report.event(
                            "progress",
                            &[
                                ("bytes", n(now)),
                                ("files_done", n(done_files.load(Ordering::Relaxed))),
                                ("files_total", n(total_jobs)),
                            ],
                        );
                    }
                }
            });
        }
        let hs: Vec<_> = (0..workers)
            .map(|_| {
                let (queue, failed, abort, done_bytes, done_files, inflight, results, sums) = (
                    &queue,
                    &failed,
                    &abort,
                    &done_bytes,
                    &done_files,
                    &inflight,
                    &results,
                    &sums,
                );
                sc.spawn(move || loop {
                    if abort.load(Ordering::Relaxed) {
                        return;
                    }
                    let Some(job) = queue.lock().ok().and_then(|mut q| q.pop_front()) else {
                        return;
                    };
                    let r = &rels[job.rel];
                    let list = sums[job.rel].as_ref().expect("list");
                    match get(ctx, r, list, &job, inflight) {
                        Ok((src, bytes)) => {
                            done_bytes.fetch_add(bytes, Ordering::Relaxed);
                            done_files.fetch_add(1, Ordering::Relaxed);
                            event_file(ctx, r, &job.name, src.name(), bytes);
                            if let Ok(mut v) = results.lock() {
                                v.push((job.rel, job.name.clone()));
                            }
                        }
                        Err(e) => {
                            abort.store(true, Ordering::Relaxed);
                            if let Ok(mut f) = failed.lock() {
                                if f.as_ref().map(|(i, _)| job.rel < *i).unwrap_or(true) {
                                    *f = Some((job.rel, e));
                                }
                            }
                            return;
                        }
                    }
                })
            })
            .collect();
        for h in hs {
            let _ = h.join();
        }
        finished.store(true, Ordering::Relaxed);
    });
    if let Some((_, e)) = failed.into_inner().unwrap_or(None) {
        ctx.report.event("error", &[("message", s(&e.0))]);
        return Err(e);
    }
    for (i, name) in results.into_inner().unwrap_or_default() {
        placed[i].push(name);
    }
    for job in later {
        ctx.store.link_out(&job.sum, &job.out)?;
        event_file(ctx, &rels[job.rel], &job.name, "store", 0);
        placed[job.rel].push(job.name);
    }
    summary.downloaded = total_jobs;
    summary.bytes = done_bytes.load(Ordering::Relaxed);

    // 5. What the shell needs to know, and the messages it would print.
    for (i, r) in rels.iter().enumerate() {
        if !placed[i].is_empty() {
            let mut f = fs::OpenOptions::new()
                .create(true)
                .append(true)
                .open(r.dir.join(DONE))?;
            for name in &placed[i] {
                writeln!(f, "file {} {}", r.version, name)?;
            }
        }
        if r.say_already && sums[i].is_some() && !need.contains(&i) {
            ctx.report.say(&format!(
                "{} {} is already on this computer.",
                r.repo, r.version
            ));
        }
    }
    summary.seconds = started.elapsed().as_secs_f64();
    ctx.report.event(
        "done",
        &[
            ("files", n(summary.files)),
            ("from_store", n(summary.from_store)),
            ("downloaded", n(summary.downloaded)),
            ("bytes", n(summary.bytes)),
            ("seconds", format!("{:.3}", summary.seconds)),
        ],
    );
    Ok(summary)
}

fn event_file(ctx: &Ctx, r: &Release, name: &str, source: &str, bytes: u64) {
    ctx.report.event(
        "file",
        &[
            ("repo", s(&r.repo)),
            ("version", s(&r.version)),
            ("file", s(name)),
            ("source", s(source)),
            ("bytes", n(bytes)),
        ],
    );
}

fn touch_cache(ctx: &Ctx, sum: &str) {
    let p = ctx.store.state.join("cache/assets").join(sum);
    if p.exists() {
        let _ = fs::File::options()
            .append(true)
            .open(&p)
            .and_then(|f| f.set_modified(std::time::SystemTime::now()));
    }
}

fn checksum_list(ctx: &Ctx, r: &Release) -> Res<Option<Sums>> {
    fs::create_dir_all(&r.dir)?;
    let path = r.dir.join("SHA256SUMS");
    if let Some(pin) = &r.pin {
        let have = path.exists() && sha256_file(&path).map(|h| &h == pin).unwrap_or(false);
        if !have {
            let tmp = r.dir.join(".SHA256SUMS.part");
            let _ = fs::remove_file(&tmp);
            if !ctx.net.fetch(
                &ctx.net.release_url(&r.repo, &r.version, "SHA256SUMS"),
                &tmp,
            ) {
                return fail(format!(
                    "could not download the checksums of {} {}",
                    r.repo, r.version
                ));
            }
            fs::rename(&tmp, &path)?;
            if sha256_file(&path)? != *pin {
                return fail(format!(
                    "the checksums of {} {} do not match the NIRUX pin; nothing changed",
                    r.repo, r.version
                ));
            }
        }
        return Ok(Some(Sums::read(&path)?));
    }
    match r.mode {
        Mode::Existing => {
            if !path.exists() {
                return Ok(None);
            }
        }
        Mode::Fresh => {
            let tmp = r.dir.join(".SHA256SUMS.part");
            let _ = fs::remove_file(&tmp);
            if !ctx.net.fetch(
                &ctx.net.release_url(&r.repo, &r.version, "SHA256SUMS"),
                &tmp,
            ) {
                return fail(format!(
                    "could not download the checksum list of {} {}",
                    r.repo, r.version
                ));
            }
            fs::rename(&tmp, &path)?;
        }
    }
    Ok(Some(Sums::read(&path)?))
}

/// `release_signature`: once per checksum list, before its first download.
fn signature(ctx: &Ctx, r: &Release) -> Res<()> {
    if ctx.key.is_empty() {
        return Ok(());
    }
    let list = fs::read(r.dir.join("SHA256SUMS"))?;
    let sum = util::sha256_bytes(&list);
    let checked = r.dir.join(".signature-checked");
    if fs::read_to_string(&checked)
        .map(|c| c.trim() == sum)
        .unwrap_or(false)
    {
        return Ok(());
    }
    let sig_path = r.dir.join("SHA256SUMS.minisig");
    let _ = fs::remove_file(&sig_path);
    let url = ctx
        .net
        .release_url(&r.repo, &r.version, "SHA256SUMS.minisig");
    // One quiet try: an unsigned release must not cost minutes of retries.
    if !ctx.net.try_once(&url, &sig_path) {
        if ctx.policy == Policy::Require {
            if !ctx.net.fetch(&url, &sig_path) {
                return fail(format!(
                    "{} {} is not signed (no SHA256SUMS.minisig); current installation kept",
                    r.repo, r.version
                ));
            }
        } else {
            eprintln!(
                "nirux: warning: {} {} is not signed; accepted (NIRUX_SIGNATURES=warn)",
                r.repo, r.version
            );
            fs::write(&checked, format!("{sum}\n"))?;
            return Ok(());
        }
    }
    let text = fs::read_to_string(&sig_path).unwrap_or_default();
    match sig::verify(&ctx.key, &list, &text, &r.repo, &r.version) {
        Check::Valid => {}
        Check::OtherRelease => {
            return fail(format!(
                "the signature of {} {} belongs to another release; current installation kept",
                r.repo, r.version
            ))
        }
        Check::Invalid => {
            return fail(format!(
                "the signature of {} {} is not valid; current installation kept",
                r.repo, r.version
            ))
        }
    }
    fs::write(&checked, format!("{sum}\n"))?;
    Ok(())
}

/// Download URL as content SUM into the store's partial file; a partial copy
/// left by an earlier attempt or update is resumed, and when the result does
/// not match, the file is fetched once more from the start.
fn download(
    ctx: &Ctx,
    url: &str,
    sum: &str,
    quiet: bool,
    inflight: &Mutex<HashSet<PathBuf>>,
) -> Got {
    let part = ctx.store.partial(sum);
    let resumed = fs::metadata(&part).map(|m| m.len() > 0).unwrap_or(false);
    if let Ok(mut s) = inflight.lock() {
        s.insert(part.clone());
    }
    let fetch = |p: &Path| {
        if quiet {
            ctx.net.attempts(url, p, ctx.net.attempts, true)
                || ctx
                    .net
                    .mirror_url(url)
                    .map(|m| ctx.net.attempts(&m, p, ctx.net.mirror_attempts, true))
                    .unwrap_or(false)
        } else {
            ctx.net.fetch(url, p)
        }
    };
    let mut result = Got::Failed;
    for round in 0..2 {
        if !fetch(&part) {
            result = Got::Failed;
            break;
        }
        if sha256_file(&part).map(|h| h == sum).unwrap_or(false) {
            let len = fs::metadata(&part).map(|m| m.len()).unwrap_or(0);
            result = Got::Ok(part.clone(), len);
            break;
        }
        let _ = fs::remove_file(&part);
        result = Got::Mismatch;
        if round == 0 && !resumed {
            break;
        }
    }
    if let Ok(mut s) = inflight.lock() {
        s.remove(&part);
    }
    result
}

fn unzstd(input: &Path, base: Option<&Path>, out: &Path) -> bool {
    let mut c = Command::new("zstd");
    c.args(["-q", "-d", "-f", "--long=31"]);
    if let Some(b) = base {
        c.arg(format!("--patch-from={}", b.display()));
    }
    c.arg("-o")
        .arg(out)
        .arg(input)
        .stdin(Stdio::null())
        .stderr(Stdio::null());
    c.status().map(|s| s.success()).unwrap_or(false)
}

/// One file the cheapest way the release offers (`release_fetch`).
fn get(
    ctx: &Ctx,
    r: &Release,
    list: &Sums,
    job: &Job,
    inflight: &Mutex<HashSet<PathBuf>>,
) -> Res<(Source, u64)> {
    let url = |f: &str| ctx.net.release_url(&r.repo, &r.version, f);
    // A NIRUX host on the tailnet that has the file already
    // (NIRUX_MIRROR=peer:HOST); only its checksum makes it count.
    if let Some(peer) = crate::peer::global() {
        let tmp = ctx.store.temp(&job.sum);
        if let Ok(len) = peer.fetch(&job.sum, &tmp) {
            place(ctx, &tmp, job)?;
            return Ok((Source::Peer, len));
        }
    }
    if ctx.deltas {
        // A delta against a blob the store has.
        if let Some((dname, base)) = list
            .deltas(&job.name)
            .into_iter()
            .find(|(_, b)| ctx.store.has_verified(b))
        {
            let base_path = ctx.store.blob(&base);
            let dsum = list.first(&dname).unwrap_or("").to_ascii_lowercase();
            let tmp = ctx.store.temp(&job.sum);
            let mut ok = None;
            if util::is_sha256(&dsum) {
                if let Got::Ok(delta, len) = download(ctx, &url(&dname), &dsum, true, inflight) {
                    if unzstd(&delta, Some(&base_path), &tmp)
                        && sha256_file(&tmp).map(|h| h == job.sum).unwrap_or(false)
                    {
                        ok = Some(len);
                    }
                    let _ = fs::remove_file(&delta);
                }
            }
            if let Some(len) = ok {
                place(ctx, &tmp, job)?;
                return Ok((Source::Delta, len));
            }
            let _ = fs::remove_file(&tmp);
            eprintln!(
                "nirux: the update delta for {} did not apply; downloading the whole file",
                job.name
            );
        }
        // The zstd copy.
        let zname = format!("{}.zst", job.name);
        if let Some(zsum) = list
            .first(&zname)
            .filter(|z| z.len() == 64)
            .map(|z| z.to_ascii_lowercase())
        {
            if let Got::Ok(z, len) = download(ctx, &url(&zname), &zsum, true, inflight) {
                let tmp = ctx.store.temp(&job.sum);
                let good = unzstd(&z, None, &tmp)
                    && sha256_file(&tmp).map(|h| h == job.sum).unwrap_or(false);
                let _ = fs::remove_file(&z);
                if good {
                    place(ctx, &tmp, job)?;
                    return Ok((Source::Zst, len));
                }
                let _ = fs::remove_file(&tmp);
            }
        }
    }
    match download(ctx, &url(&job.name), &job.sum, false, inflight) {
        Got::Ok(p, len) => {
            place(ctx, &p, job)?;
            Ok((Source::Full, len))
        }
        Got::Failed if r.pin.is_some() => fail(format!(
            "could not download {} of {} {}",
            job.name, r.repo, r.version
        )),
        Got::Failed => fail(format!(
            "could not download {} of {} {}; current installation kept",
            job.name, r.repo, r.version
        )),
        Got::Mismatch if r.pin.is_some() => fail(format!(
            "checksum mismatch for {} of {}; nothing changed",
            job.name, r.repo
        )),
        Got::Mismatch => fail(format!(
            "checksum mismatch for {}; current installation kept",
            job.name
        )),
    }
}

/// A verified file: into the store, then linked where the shell expects it.
fn place(ctx: &Ctx, file: &Path, job: &Job) -> Res<()> {
    ctx.store.insert(file, &job.sum)?;
    ctx.store.link_out(&job.sum, &job.out)?;
    if job.name.ends_with(".tar") || job.name.contains(".tar.") {
        ctx.store.keep_in_cache(&job.sum);
    }
    Ok(())
}
