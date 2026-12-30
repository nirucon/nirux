//! nirux-core: the NIRUX update core behind the `nirux` command.
//!
//! The shell `nirux` keeps its command line and the distribution glue, and
//! calls this program, when it is installed, for what has to be fast and
//! exact: fetching and verifying release files, the content-addressed store,
//! activating and collecting program generations, and the login health check
//! behind automatic rollback. See docs/design/nirux-core.md.
//!
//! Exit status: 0 done, 1 failed (the message is printed), 2 usage, 3 this
//! computer cannot use the core for this (the shell then does it itself).

mod extras;
mod fetch;
mod fleet;
mod generation;
mod keyboard;
mod net;
mod peer;
mod proc;
mod report;
mod session;
mod sig;
mod sleep;
mod store;
mod theme;
mod util;

use fetch::{Ctx, Mode, Release, Want};
use std::path::PathBuf;
use std::process::ExitCode;
use util::{env_or, Fail, Res};

pub const VERSION: &str = env!("CARGO_PKG_VERSION");
/// The command-line contract with the shell; raised only when it changes
/// incompatibly or grows a command the shell relies on (2: `keyboard`, `fleet`,
/// `peer-cache` and `extras`).
/// The shell checks it before it uses this program.
pub const PROTOCOL: u32 = 2;

const USAGE: &str = "usage: nirux-core --version | protocol
       nirux-core fetch [--state DIR] (--work DIR --plan FILE | --dir DIR [--out DIR] --repo R --version V [--pin SHA256] [--optional] FILE...)
                        [--key KEY] [--signatures warn|require] [--no-deltas] [--jobs N] [--json] [--progress FILE]
       nirux-core store [--state DIR] adopt DIR... | migrate | gc [--dry-run] | verify | du [DIR...]
       nirux-core activate [--state DIR] [--bin DIR] --generation DIR [--no-adopt]
       nirux-core gc [--state DIR] [--keep N] [--dry-run]
       nirux-core status [--state DIR] [--json]
       nirux-core session [--state DIR] begin | ok [--generation NAME] [--notify] | status
       nirux-core keyboard [status|theme|on|off|set ...|mode LOOK|effects|hook|watch|greeter [--minutes N]] [--json] [--quiet]
       nirux-core fleet [--state DIR] [--config DIR] [status|--json|update|setup|set|top|pending|rows|self] ...
       nirux-core sleep [--state DIR] [--config DIR] [HOST...] [--idle] [--dry-run] [--force] [--yes] [--verbose] | --here [--check] [--force]
       nirux-core peer-cache [--state DIR] serve [--port PORT] [--for SECONDS] [--until-stdin-closes] | fetch SUM OUT
       nirux-core extras [--state DIR] [--manifest FILE] [--selected FILE] [--sudo-path DIRS] COMMAND...
       nirux-core theme-apps apply|status|css|remove [--theme NAME] [--json] [--quiet]";

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match run(args) {
        Ok(code) => ExitCode::from(code),
        Err(Fail(msg)) => {
            eprintln!("nirux: {msg}");
            ExitCode::from(1)
        }
    }
}

struct Args {
    rest: Vec<String>,
    i: usize,
}

impl Args {
    fn next(&mut self) -> Option<String> {
        let v = self.rest.get(self.i).cloned();
        self.i += 1;
        v
    }
    fn value(&mut self, flag: &str) -> Res<String> {
        self.next()
            .ok_or_else(|| Fail::new(format!("missing value for {flag}")))
    }
}

fn default_prefix() -> PathBuf {
    match std::env::var("NIRUX_PREFIX") {
        Ok(p) if !p.is_empty() => PathBuf::from(p),
        _ => PathBuf::from(env_or("HOME", "/")).join(".local"),
    }
}

fn usage() -> Res<u8> {
    eprintln!("{USAGE}");
    Ok(2)
}

fn run(argv: Vec<String>) -> Res<u8> {
    // `nirux keyboard`: its own command line, exactly the shell's.
    if argv.first().map(String::as_str) == Some("keyboard") {
        return Ok(keyboard::main(argv[1..].to_vec()));
    }
    let mut a = Args { rest: argv, i: 0 };
    let Some(cmd) = a.next() else { return usage() };
    // Commands with a command line of their own (the shell's, unchanged):
    // everything after the command is the command's
    // (`nirux extras uninstall NAME --purge`).
    match cmd.as_str() {
        "fleet" => return fleet::main(&a.rest[1..], default_prefix().join("share/nirux")),
        "peer-cache" => return peer::main(&a.rest[1..], default_prefix().join("share/nirux")),
        "extras" => return extras::main(&a.rest[1..], default_prefix().join("share/nirux")),
        "theme-apps" => return Ok(theme::main(&a.rest[1..])),
        "sleep" => return sleep::main(&a.rest[1..], default_prefix().join("share/nirux")),
        _ => {}
    }
    let mut state = default_prefix().join("share/nirux");
    let mut bin = default_prefix().join("bin");
    let mut json = false;
    let mut progress: Option<String> = None;
    let mut dry = false;
    let mut words: Vec<String> = Vec::new();
    // Options shared by every command; the rest are collected per command.
    let mut opts: Vec<(String, String)> = Vec::new();
    let mut flags: Vec<String> = Vec::new();
    while let Some(arg) = a.next() {
        match arg.as_str() {
            "--state" => state = PathBuf::from(a.value(&arg)?),
            "--bin" => bin = PathBuf::from(a.value(&arg)?),
            "--json" => json = true,
            "--progress" => progress = Some(a.value(&arg)?),
            "--dry-run" | "-n" => dry = true,
            "--work" | "--plan" | "--dir" | "--out" | "--repo" | "--version" | "--pin"
            | "--key" | "--signatures" | "--jobs" | "--generation" | "--keep" | "--threshold" => {
                let v = a.value(&arg)?;
                opts.push((arg, v));
            }
            "--optional" | "--no-deltas" | "--no-adopt" | "--notify" => flags.push(arg),
            s if s.starts_with("--") => return Err(Fail::new(format!("unknown option: {s}"))),
            _ => words.push(arg),
        }
    }
    let opt = |k: &str| {
        opts.iter()
            .rev()
            .find(|(n, _)| n == k)
            .map(|(_, v)| v.clone())
    };
    let flag = |k: &str| flags.iter().any(|f| f == k);
    match cmd.as_str() {
        "--version" | "version" => {
            println!("nirux-core {VERSION}");
            Ok(0)
        }
        "--help" | "-h" | "help" => {
            println!("{USAGE}");
            Ok(0)
        }
        "protocol" => {
            println!("{PROTOCOL}");
            Ok(0)
        }
        "fetch" => {
            // Without curl the shell downloads with wget itself.
            if !curl_works() {
                return Ok(3);
            }
            let report = report::Report::new(json, progress);
            let rels = fetch_plan(&opt, &flag, &words)?;
            let ctx = Ctx {
                net: net::Net::from_env(),
                store: store::Store::new(&state),
                report: &report,
                key: opt("--key").unwrap_or_default(),
                policy: sig::Policy::parse(
                    &opt("--signatures").unwrap_or_else(|| env_or("NIRUX_SIGNATURES", "warn")),
                ),
                deltas: !flag("--no-deltas")
                    && std::env::var("NIRUX_DELTAS").as_deref() != Ok("0")
                    && fetch::zstd_available(),
                jobs: opt("--jobs")
                    .and_then(|j| j.parse().ok())
                    .unwrap_or_else(|| util::env_num("NIRUX_JOBS", 4) as usize),
            };
            fetch::run(&ctx, &rels)?;
            Ok(0)
        }
        "store" => {
            let st = store::Store::new(&state);
            let Some(sub) = words.first().cloned() else {
                return usage();
            };
            match sub.as_str() {
                "adopt" => {
                    let running = store::running_exes();
                    for d in &words[1..] {
                        let r = st.adopt(&PathBuf::from(d), &running)?;
                        println!(
                            "{d}: {} files, {} linked, {} new in the store, {} kept apart, {} saved",
                            r.files,
                            r.linked,
                            r.inserted,
                            r.kept,
                            util::human(r.saved)
                        );
                    }
                    Ok(0)
                }
                "migrate" => {
                    let r = st.migrate()?;
                    println!(
                        "{} files: {} linked, {} new in the store, {} kept apart, {} saved",
                        r.files,
                        r.linked,
                        r.inserted,
                        r.kept,
                        util::human(r.saved)
                    );
                    Ok(0)
                }
                "gc" => {
                    let (n, b) = st.gc(dry);
                    println!(
                        "{} {n} unused files ({})",
                        if dry { "Would remove" } else { "Removed" },
                        util::human(b)
                    );
                    Ok(0)
                }
                "verify" => {
                    let (n, bad) = st.verify()?;
                    for b in &bad {
                        println!("damaged: {b}");
                    }
                    println!("{n} files checked, {} damaged", bad.len());
                    Ok(if bad.is_empty() { 0 } else { 1 })
                }
                "du" => {
                    let trees: Vec<PathBuf> = if words.len() > 1 {
                        words[1..].iter().map(PathBuf::from).collect()
                    } else {
                        vec![state.join("generations"), st.root.clone()]
                    };
                    let (apparent, unique, files) = store::usage(&trees);
                    if json {
                        println!("{{\"files\":{files},\"apparent\":{apparent},\"used\":{unique}}}");
                    } else {
                        println!(
                            "{files} files, {} as separate copies, {} on disk",
                            util::human(apparent),
                            util::human(unique)
                        );
                    }
                    Ok(0)
                }
                _ => usage(),
            }
        }
        "activate" => {
            let Some(g) = opt("--generation") else {
                return usage();
            };
            generation::activate(&state, &bin, &PathBuf::from(g), !flag("--no-adopt"))?;
            Ok(0)
        }
        "gc" => {
            let keep = match opt("--keep") {
                Some(k) => k.parse().map_err(|_| Fail::new("keep must be a number"))?,
                None => util::env_num("NIRUX_KEEP_GENERATIONS", 5) as usize,
            };
            generation::gc(&state, keep, dry)?;
            Ok(0)
        }
        "status" => {
            generation::status(&state, json)?;
            Ok(0)
        }
        "session" => {
            let s = session::Session::new(&state);
            match words.first().map(String::as_str) {
                Some("begin") => {
                    let threshold = opt("--threshold")
                        .and_then(|t| t.parse().ok())
                        .unwrap_or(2u64)
                        .max(1);
                    println!("{}", s.begin(threshold)?);
                    Ok(0)
                }
                Some("ok") => {
                    s.ok(opt("--generation").as_deref(), flag("--notify"));
                    Ok(0)
                }
                Some("status") => {
                    println!("{}", session::status_json(&state));
                    Ok(0)
                }
                _ => usage(),
            }
        }
        _ => usage(),
    }
}

/// The releases one `fetch` handles: a plan file, or one release from the
/// options. Plan lines are `REPO VERSION FILE...`; a file name starting with
/// `?` is optional.
fn fetch_plan(
    opt: &dyn Fn(&str) -> Option<String>,
    flag: &dyn Fn(&str) -> bool,
    words: &[String],
) -> Res<Vec<Release>> {
    let want = |w: &str, all_optional: bool| match w.strip_prefix('?') {
        Some(n) => Want {
            name: n.to_string(),
            optional: true,
        },
        None => Want {
            name: w.to_string(),
            optional: all_optional,
        },
    };
    let check_name = |n: &str| -> Res<()> {
        if n.is_empty()
            || n.starts_with('/')
            || n.split('/').any(|c| c == ".." || c == "." || c.is_empty())
        {
            return Err(Fail::new(format!("invalid file name: {n}")));
        }
        Ok(())
    };
    let check_version = |v: &str| -> Res<()> {
        if v.is_empty()
            || v.starts_with('.')
            || v.ends_with('.')
            || !v.bytes().all(|c| c.is_ascii_digit() || c == b'.')
        {
            return Err(Fail::new(format!("invalid version: {v}")));
        }
        Ok(())
    };
    let check_repo = |r: &str| -> Res<()> {
        if r.is_empty()
            || !r
                .bytes()
                .all(|c| c.is_ascii_alphanumeric() || c == b'-' || c == b'_' || c == b'.')
            || r.starts_with('.')
        {
            return Err(Fail::new(format!("invalid repository: {r}")));
        }
        Ok(())
    };
    let mut rels = Vec::new();
    if let Some(plan) = opt("--plan") {
        let work = PathBuf::from(opt("--work").ok_or_else(|| Fail::new("--plan needs --work"))?);
        let text = std::fs::read_to_string(&plan).map_err(|e| Fail::new(format!("{plan}: {e}")))?;
        for line in text.lines() {
            let mut it = line.split_whitespace();
            let (Some(repo), Some(version)) = (it.next(), it.next()) else {
                continue;
            };
            check_repo(repo)?;
            check_version(version)?;
            let wants: Vec<Want> = it.map(|w| want(w, false)).collect();
            for w in &wants {
                check_name(&w.name)?;
            }
            let dir = work.join("download").join(repo);
            rels.push(Release {
                repo: repo.into(),
                version: version.into(),
                pin: None,
                out: dir.clone(),
                dir,
                wants,
                mode: Mode::Fresh,
                say_already: true,
            });
        }
        return Ok(rels);
    }
    let repo = opt("--repo").ok_or_else(|| Fail::new("missing --repo"))?;
    let version = opt("--version").ok_or_else(|| Fail::new("missing --version"))?;
    check_repo(&repo)?;
    check_version(&version)?;
    let dir = PathBuf::from(opt("--dir").ok_or_else(|| Fail::new("missing --dir"))?);
    let out = opt("--out")
        .map(PathBuf::from)
        .unwrap_or_else(|| dir.clone());
    let optional = flag("--optional");
    let pin = opt("--pin");
    if let Some(p) = &pin {
        if !util::is_sha256(p) {
            return Err(Fail::new("the pin must be a sha256 checksum"));
        }
    }
    let wants: Vec<Want> = words.iter().map(|w| want(w, optional)).collect();
    for w in &wants {
        check_name(&w.name)?;
    }
    rels.push(Release {
        repo,
        version,
        mode: if optional && pin.is_none() {
            Mode::Existing
        } else {
            Mode::Fresh
        },
        say_already: !optional && pin.is_none(),
        pin,
        dir,
        out,
        wants,
    });
    Ok(rels)
}

fn curl_works() -> bool {
    std::process::Command::new("curl")
        .arg("--version")
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .status()
        .is_ok()
}
