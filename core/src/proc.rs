//! Running helper programs for `fleet` and `peer-cache`: with a script on
//! standard input, output captured, and an optional time limit (the shell's
//! `timeout`, exit status 124), without an async runtime.

use std::io::{self, Read, Write};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::process::ExitStatusExt;
use std::path::PathBuf;
use std::process::{Command, ExitStatus, Stdio};
use std::thread;
use std::time::{Duration, Instant};

/// What a program printed and how it ended: 127 when it could not start,
/// 124 when the time limit ended it, 128 + N for signal N.
#[derive(Debug, Default, Clone)]
pub struct Output {
    pub out: String,
    pub err: String,
    pub rc: i32,
}

impl Output {
    fn failed() -> Output {
        Output {
            rc: 127,
            ..Output::default()
        }
    }
}

pub fn code(s: ExitStatus) -> i32 {
    s.code().unwrap_or_else(|| 128 + s.signal().unwrap_or(0))
}

fn reader(mut r: Box<dyn Read + Send>) -> thread::JoinHandle<Vec<u8>> {
    thread::spawn(move || {
        let mut buf = Vec::new();
        let _ = r.read_to_end(&mut buf);
        buf
    })
}

/// Run CMD with INPUT on its standard input. MERGE puts standard error into
/// the same stream as standard output (the shell's `2>&1`), in order.
pub fn capture(mut cmd: Command, input: Vec<u8>, limit: Option<Duration>, merge: bool) -> Output {
    cmd.stdin(Stdio::piped());
    let mut merged = None;
    if merge {
        let Ok((r, w)) = io::pipe() else {
            return Output::failed();
        };
        let Ok(w2) = w.try_clone() else {
            return Output::failed();
        };
        cmd.stdout(w).stderr(w2);
        merged = Some(r);
    } else {
        cmd.stdout(Stdio::piped()).stderr(Stdio::piped());
    }
    let spawned = cmd.spawn();
    // The command holds this process's copies of the pipe's write end; the
    // reader sees the end of the output only once they are closed.
    drop(cmd);
    let Ok(mut child) = spawned else {
        return Output::failed();
    };
    if let Some(mut stdin) = child.stdin.take() {
        thread::spawn(move || {
            let _ = stdin.write_all(&input);
        });
    }
    let out_rx = match merged {
        Some(r) => Some(reader(Box::new(r))),
        None => child
            .stdout
            .take()
            .map(|o| reader(Box::new(o) as Box<dyn Read + Send>)),
    };
    let err_rx = child
        .stderr
        .take()
        .map(|e| reader(Box::new(e) as Box<dyn Read + Send>));
    let start = Instant::now();
    let mut nap = Duration::from_millis(1);
    let rc = loop {
        match child.try_wait() {
            Ok(Some(s)) => break code(s),
            Ok(None) => {}
            Err(_) => break 1,
        }
        if let Some(l) = limit {
            if start.elapsed() >= l {
                let _ = child.kill();
                let _ = child.wait();
                break 124;
            }
        }
        thread::sleep(nap);
        nap = (nap * 2).min(Duration::from_millis(20));
    };
    // A program that left a child behind holding the output open: what it
    // printed so far is not waited for longer than this.
    let joined = |h: Option<thread::JoinHandle<Vec<u8>>>| {
        let h = h?;
        let until = Instant::now() + Duration::from_secs(2);
        while !h.is_finished() && Instant::now() < until {
            thread::sleep(Duration::from_millis(5));
        }
        h.is_finished()
            .then(|| h.join().ok())
            .flatten()
            .map(|b| String::from_utf8_lossy(&b).into_owned())
    };
    let take = |h| joined(h).unwrap_or_default();
    Output {
        out: take(out_rx),
        err: take(err_rx),
        rc,
    }
}

/// `command -v NAME` for a program name.
pub fn which(name: &str) -> Option<PathBuf> {
    let path = std::env::var_os("PATH")?;
    std::env::split_paths(&path)
        .map(|d| d.join(name))
        .find(|p| {
            std::fs::metadata(p)
                .map(|m| m.is_file() && m.permissions().mode() & 0o111 != 0)
                .unwrap_or(false)
        })
}

/// The first line a program prints, or "" (`$(cmd | head -n 1)`).
pub fn first_line(program: &str, args: &[&str], limit: Option<Duration>) -> String {
    let mut c = Command::new(program);
    c.args(args);
    let o = capture(c, Vec::new(), limit, false);
    o.out.lines().next().unwrap_or("").to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn captures_and_limits() {
        let mut c = Command::new("sh");
        c.arg("-s");
        let o = capture(c, b"echo out; echo err >&2; exit 3\n".to_vec(), None, false);
        assert_eq!(
            (o.out.as_str(), o.err.as_str(), o.rc),
            ("out\n", "err\n", 3)
        );
        let mut c = Command::new("sh");
        c.arg("-s");
        let o = capture(c, b"echo a; echo b >&2; echo c\n".to_vec(), None, true);
        assert_eq!(o.out, "a\nb\nc\n");
        let mut c = Command::new("sleep");
        c.arg("5");
        let t = Instant::now();
        let o = capture(c, Vec::new(), Some(Duration::from_millis(100)), false);
        assert_eq!(o.rc, 124);
        assert!(t.elapsed() < Duration::from_secs(3));
        let o = capture(Command::new("/nonexistent/x"), Vec::new(), None, false);
        assert_eq!(o.rc, 127);
        assert!(which("sh").is_some() && which("no-such-program-here").is_none());
    }
}
