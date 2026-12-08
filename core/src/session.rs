//! Automatic rollback after failed logins.
//!
//! NIRUWM's session script runs `nirux-core session begin` early at every
//! login and `nirux-core session ok` once the window manager has run for a
//! while (or was quit on purpose). Each begin without an ok on the same
//! generation is a login that died. When two logins in a row died, the next
//! begin restores the previous generation, together with the configuration
//! snapshot `nirux update` took before it installed the failing one, so the
//! programs never run with a configuration migrated for a newer release.
//!
//! State: `$STATE/session/` holds `health` (the generation and its count of
//! unconfirmed logins), `good` (generations that had a healthy login), `bad`
//! (versions rolled back from; the nightly update skips them), `notice`
//! (shown once by the next healthy login) and `log`.

use crate::util::{self, json_str, Res};
use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

pub struct Session {
    state: PathBuf,
    dir: PathBuf,
}

#[derive(Default, Debug, PartialEq, Eq)]
pub struct Health {
    pub generation: String,
    pub pending: u64,
}

impl Session {
    pub fn new(state: &Path) -> Session {
        Session {
            state: state.to_path_buf(),
            dir: state.join("session"),
        }
    }

    pub fn health(&self) -> Health {
        let mut h = Health::default();
        if let Ok(t) = fs::read_to_string(self.dir.join("health")) {
            for line in t.lines() {
                match line.split_once(' ') {
                    Some(("generation", v)) => h.generation = v.trim().to_string(),
                    Some(("pending", v)) => h.pending = v.trim().parse().unwrap_or(0),
                    _ => {}
                }
            }
        }
        h
    }

    fn write_health(&self, h: &Health) {
        let _ = fs::create_dir_all(&self.dir);
        let _ = util::write_atomic(
            &self.dir.join("health"),
            format!("generation {}\npending {}\n", h.generation, h.pending).as_bytes(),
        );
    }

    fn lines(&self, name: &str) -> Vec<String> {
        fs::read_to_string(self.dir.join(name))
            .map(|t| {
                t.lines()
                    .map(str::to_string)
                    .filter(|l| !l.is_empty())
                    .collect()
            })
            .unwrap_or_default()
    }

    fn add_line(&self, name: &str, line: &str, keep: usize) {
        let mut v = self.lines(name);
        if v.iter().any(|l| l == line) {
            return;
        }
        v.push(line.to_string());
        let start = v.len().saturating_sub(keep);
        let _ = fs::create_dir_all(&self.dir);
        let _ = util::write_atomic(
            &self.dir.join(name),
            (v[start..].join("\n") + "\n").as_bytes(),
        );
    }

    pub fn log(&self, msg: &str) {
        eprintln!("[nirux] {msg}");
        let _ = fs::create_dir_all(&self.dir);
        let path = self.dir.join("log");
        if fs::metadata(&path)
            .map(|m| m.len() > 65536)
            .unwrap_or(false)
        {
            let _ = fs::rename(&path, self.dir.join("log.1"));
        }
        if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(path) {
            let _ = writeln!(f, "{} {msg}", util::now_secs());
        }
    }

    fn current(&self) -> Option<PathBuf> {
        fs::canonicalize(self.state.join("current"))
            .ok()
            .filter(|p| p.is_dir())
    }

    /// At login: count this login, and roll back first when the two before
    /// it on the same generation never reached `ok`. Prints the name of the
    /// generation the session runs.
    pub fn begin(&self, threshold: u64) -> Res<String> {
        let Some(cur) = self.current() else {
            return Ok(String::new());
        };
        let mut name = file_name(&cur);
        let mut h = self.health();
        if h.generation != name {
            h = Health {
                generation: name.clone(),
                pending: 0,
            };
        }
        if h.pending >= threshold {
            match self.rollback(&cur) {
                Ok(new_name) => {
                    name = new_name;
                    h = Health {
                        generation: name.clone(),
                        pending: 0,
                    };
                }
                Err(why) => {
                    self.log(&format!("no automatic rollback: {why}"));
                }
            }
        }
        h.pending += 1;
        self.write_health(&h);
        Ok(name)
    }

    /// The login reached a healthy state (or ended on purpose).
    pub fn ok(&self, generation: Option<&str>, notify: bool) {
        let name = match generation {
            Some(g) if !g.is_empty() => g.to_string(),
            _ => match self.current() {
                Some(c) => file_name(&c),
                None => return,
            },
        };
        let mut h = self.health();
        if h.generation == name && h.pending > 0 {
            h.pending = 0;
            self.write_health(&h);
        }
        self.add_line("good", &name, 20);
        if notify {
            let notice = self.dir.join("notice");
            if let Ok(text) = fs::read_to_string(&notice) {
                let _ = Command::new("notify-send")
                    .args(rollback_notice_args(text.trim()))
                    .stdin(Stdio::null())
                    .stdout(Stdio::null())
                    .stderr(Stdio::null())
                    .status();
                let _ = fs::remove_file(notice);
            }
        }
    }

    fn rollback(&self, cur: &Path) -> Result<String, String> {
        if std::env::var("NIRUX_AUTO_ROLLBACK").as_deref() == Ok("0") {
            return Err("turned off (NIRUX_AUTO_ROLLBACK=0)".into());
        }
        if self.state.join(".lock").exists() {
            return Err("another nirux operation is running".into());
        }
        let prev = fs::canonicalize(self.state.join("previous"))
            .ok()
            .filter(|p| p.is_dir() && p != cur)
            .ok_or("there is no previous generation")?;
        if !is_exec(&prev.join("bin/niruwm")) {
            return Err(format!(
                "the previous generation {} is incomplete",
                file_name(&prev)
            ));
        }
        let to = util::generation_version(cur);
        let from = util::generation_version(&prev);
        if self.lines("bad").contains(&from) {
            return Err(format!("{from} was rolled back from before"));
        }
        let snapshot = update_snapshot(&from, &to);
        if snapshot.is_none() && from != to {
            let why = format!(
                "no configuration snapshot of the update from {from} to {to}; a rollback could leave the configuration migrated for {to} (run nirux rollback and nirux restore by hand)"
            );
            let _ = fs::write(
                self.dir.join("notice"),
                format!("Two logins in a row failed with NIRUX {to}, and it could not go back to {from} by itself: {why}."),
            );
            return Err(why);
        }
        self.log(&format!(
            "two logins in a row failed with {} ({to}); going back to {} ({from})",
            file_name(cur),
            file_name(&prev)
        ));
        let nirux = cur.join("bin/nirux");
        let run = |args: &[&str]| -> bool {
            Command::new(&nirux)
                .args(args)
                .env("NIRUX_AUTO", "1")
                .stdin(Stdio::null())
                .stdout(std::io::stderr())
                .status()
                .map(|s| s.success())
                .unwrap_or(false)
        };
        if let Some(id) = &snapshot {
            if !run(&["restore", id, "--yes"]) {
                return Err(format!(
                    "the configuration snapshot {id} could not be restored; nothing was changed"
                ));
            }
        }
        if !run(&["rollback"]) {
            if snapshot.is_some() {
                // Undo the restore: its safety snapshot is the newest one.
                run(&["restore", "latest", "--yes"]);
            }
            return Err("nirux rollback failed; the configuration was put back".into());
        }
        let now = self.current().map(|p| file_name(&p)).unwrap_or_default();
        self.add_line("bad", &to, 10);
        let restored = match &snapshot {
            Some(id) => format!(" The configuration from before that update was restored (snapshot {id}; the state before is in nirux snapshot list)."),
            None => String::new(),
        };
        let _ = fs::write(
            self.dir.join("notice"),
            format!(
                "Two logins in a row failed with NIRUX {to}, so NIRUX {from} is back.{restored} The nightly update skips {to}; nirux update installs it again on request."
            ),
        );
        self.log(&format!("rolled back to {now}"));
        Ok(now)
    }
}

/// The notification after an automatic rollback: an automatic change like
/// frugal mode (category `x-nirux.auto`), but it stays until it is closed
/// and is never switched off by `[notices] auto_changes`. Its action opens
/// the manual's section on updates and rollback.
pub fn rollback_notice_args(text: &str) -> Vec<String> {
    [
        "-a",
        "NIRUX",
        "-c",
        "x-nirux.auto",
        "-t",
        "0",
        "-h",
        "string:x-nirux-open:nirux manual rollback",
        "-h",
        "string:x-nirux-open-label:What happened…",
        "NIRUX went back to the previous version",
    ]
    .iter()
    .map(|a| a.to_string())
    .chain(std::iter::once(format!(
        "{text}\nTo turn the automatic rollback off, set NIRUX_AUTO_ROLLBACK=0 in the session's environment."
    )))
    .collect()
}

fn file_name(p: &Path) -> String {
    p.file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .unwrap_or_default()
}

fn is_exec(p: &Path) -> bool {
    use std::os::unix::fs::PermissionsExt;
    fs::metadata(p)
        .map(|m| m.is_file() && m.permissions().mode() & 0o111 != 0)
        .unwrap_or(false)
}

/// The newest snapshot `nirux update` took before it installed TO over FROM
/// (`snapshot_create update FROM TO`), by its manifest.
pub fn update_snapshot(from: &str, to: &str) -> Option<String> {
    let dir = snapshot_dir();
    let mut best: Option<(u64, String)> = None;
    for e in fs::read_dir(&dir).ok()?.flatten() {
        let name = e.file_name().to_string_lossy().into_owned();
        let Some(id) = name.strip_suffix(".manifest") else {
            continue;
        };
        if !dir.join(format!("{id}.tar.gz")).is_file() {
            continue;
        }
        let Ok(text) = fs::read_to_string(e.path()) else {
            continue;
        };
        let (mut reason, mut f, mut t, mut seq) = ("", "", "", 0u64);
        for line in text.lines() {
            match line.split_once(' ') {
                Some(("reason", v)) => reason = v,
                Some(("from", v)) => f = v,
                Some(("to", v)) => t = v,
                Some(("seq", v)) => seq = v.parse().unwrap_or(0),
                _ => {}
            }
        }
        if reason == "update"
            && f == from
            && t == to
            && best.as_ref().map(|b| seq >= b.0).unwrap_or(true)
        {
            best = Some((seq, id.to_string()));
        }
    }
    best.map(|b| b.1)
}

fn snapshot_dir() -> PathBuf {
    let base = std::env::var("XDG_STATE_HOME")
        .ok()
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| {
            PathBuf::from(std::env::var("HOME").unwrap_or_default()).join(".local/state")
        });
    base.join("nirux/snapshots")
}

pub fn status_json(state: &Path) -> String {
    let s = Session::new(state);
    let h = s.health();
    let list = |v: Vec<String>| {
        format!(
            "[{}]",
            v.iter().map(|x| json_str(x)).collect::<Vec<_>>().join(",")
        )
    };
    format!(
        "{{\"generation\":{},\"pending\":{},\"good\":{},\"rolled_back\":{}}}",
        json_str(&h.generation),
        h.pending,
        list(s.lines("good")),
        list(s.lines("bad"))
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tmp(name: &str) -> PathBuf {
        let d =
            std::env::temp_dir().join(format!("nirux-core-session-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn counts_and_resets() {
        let st = tmp("count");
        let g = st.join("generations/1.0.0-a");
        fs::create_dir_all(g.join("bin")).unwrap();
        std::os::unix::fs::symlink(&g, st.join("current")).unwrap();
        let s = Session::new(&st);
        assert_eq!(s.begin(2).unwrap(), "1.0.0-a");
        assert_eq!(s.health().pending, 1);
        s.ok(Some("1.0.0-a"), false);
        assert_eq!(s.health().pending, 0);
        // An ok for another generation does not clear this one.
        s.begin(2).unwrap();
        s.ok(Some("0.9.0-z"), false);
        assert_eq!(s.health().pending, 1);
        // Without a previous generation nothing rolls back; counting goes on.
        s.begin(2).unwrap();
        s.begin(2).unwrap();
        assert_eq!(s.health().pending, 3);
        let _ = fs::remove_dir_all(&st);
    }

    #[test]
    fn the_rollback_notice_names_the_manual_and_how_to_turn_it_off() {
        let args = rollback_notice_args("NIRUX 1.0.0 is back.");
        assert!(args.windows(2).any(|w| w == ["-c", "x-nirux.auto"]));
        assert!(args.contains(&"string:x-nirux-open:nirux manual rollback".to_string()));
        let body = args.last().unwrap();
        assert!(body.starts_with("NIRUX 1.0.0 is back.\n"));
        assert!(body.contains("NIRUX_AUTO_ROLLBACK=0"));
    }
}
