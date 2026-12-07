//! Output: the shell's human lines, and JSON progress for NIRUSTORE.
//!
//! With `--json` every event is one JSON object per line on standard output
//! and the human lines move to standard error. `--progress FILE` (or
//! NIRUX_PROGRESS) appends the same events to FILE, so a program that runs
//! `nirux update` can follow the download while the shell keeps its output.

use crate::util::json_str;
use std::fs::{File, OpenOptions};
use std::io::Write;
use std::sync::Mutex;

pub struct Report {
    json: bool,
    file: Mutex<Option<File>>,
    out: Mutex<()>,
}

impl Report {
    pub fn new(json: bool, progress: Option<String>) -> Report {
        let path = progress.or_else(|| {
            std::env::var("NIRUX_PROGRESS")
                .ok()
                .filter(|v| !v.is_empty())
        });
        let file = path.and_then(|p| OpenOptions::new().create(true).append(true).open(p).ok());
        Report {
            json,
            file: Mutex::new(file),
            out: Mutex::new(()),
        }
    }

    pub fn wants_events(&self) -> bool {
        self.json || self.file.lock().map(|f| f.is_some()).unwrap_or(false)
    }

    /// A line the shell would `say` on standard output.
    pub fn say(&self, line: &str) {
        let _g = self.out.lock();
        if self.json {
            eprintln!("{line}");
        } else {
            println!("{line}");
        }
    }

    /// One event; FIELDS are already JSON values.
    pub fn event(&self, kind: &str, fields: &[(&str, String)]) {
        if !self.wants_events() {
            return;
        }
        let mut s = format!("{{\"event\":{}", json_str(kind));
        for (k, v) in fields {
            s.push(',');
            s.push_str(&json_str(k));
            s.push(':');
            s.push_str(v);
        }
        s.push('}');
        let _g = self.out.lock();
        if self.json {
            let mut o = std::io::stdout().lock();
            let _ = writeln!(o, "{s}");
            let _ = o.flush();
        }
        if let Ok(mut f) = self.file.lock() {
            if let Some(f) = f.as_mut() {
                let _ = writeln!(f, "{s}");
            }
        }
    }
}

pub fn s(v: &str) -> String {
    json_str(v)
}

pub fn n(v: u64) -> String {
    v.to_string()
}
