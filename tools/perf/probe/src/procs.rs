//! /proc: X servers, memory and wakeups.

use std::collections::BTreeMap;
use std::path::PathBuf;

/// A running X server, as its command line shows it.
#[derive(Clone, Debug)]
pub struct XServer {
    pub pid: u32,
    pub display: u32,
    pub auth: Option<PathBuf>,
}

fn pids() -> Vec<u32> {
    let Ok(dir) = std::fs::read_dir("/proc") else {
        return Vec::new();
    };
    dir.filter_map(|e| e.ok()?.file_name().to_str()?.parse().ok())
        .collect()
}

pub fn x_servers() -> Vec<XServer> {
    let mut out = Vec::new();
    for pid in pids() {
        let Ok(raw) = std::fs::read(format!("/proc/{pid}/cmdline")) else {
            continue;
        };
        let args: Vec<String> = raw
            .split(|&b| b == 0)
            .map(|s| String::from_utf8_lossy(s).into_owned())
            .collect();
        let Some(argv0) = args.first() else { continue };
        let name = argv0.rsplit('/').next().unwrap_or("");
        if !matches!(name, "Xorg" | "X" | "Xorg.bin" | "Xorg.wrap") {
            continue;
        }
        let display = args
            .iter()
            .skip(1)
            .find_map(|a| a.strip_prefix(':').and_then(|d| d.parse().ok()))
            .unwrap_or(0);
        let auth = args
            .iter()
            .position(|a| a == "-auth")
            .and_then(|i| args.get(i + 1))
            .map(PathBuf::from);
        out.push(XServer { pid, display, auth });
    }
    out
}

fn status_field(text: &str, key: &str) -> Option<u64> {
    text.lines()
        .find_map(|l| l.strip_prefix(key))
        .and_then(|v| v.split_whitespace().next())
        .and_then(|v| v.parse().ok())
}

fn uid_of(status: &str) -> Option<u32> {
    status
        .lines()
        .find_map(|l| l.strip_prefix("Uid:"))
        .and_then(|v| v.split_whitespace().next())
        .and_then(|v| v.parse().ok())
}

/// One user-space process: name, owner, memory and context switches.
#[derive(Clone, Debug)]
pub struct Proc {
    pub pid: u32,
    pub comm: String,
    pub uid: u32,
    pub rss_kb: u64,
    pub pss_kb: u64,
    pub switches: u64,
    /// Per thread: (tid, thread name, switches).
    pub threads: Vec<(u32, String, u64)>,
}

/// Every user-space process (kernel threads have no memory map and are left out).
pub fn snapshot(with_pss: bool) -> Vec<Proc> {
    let mut out = Vec::new();
    for pid in pids() {
        let Ok(status) = std::fs::read_to_string(format!("/proc/{pid}/status")) else {
            continue;
        };
        let Some(rss_kb) = status_field(&status, "VmRSS:") else {
            continue;
        };
        let comm = std::fs::read_to_string(format!("/proc/{pid}/comm"))
            .map(|s| s.trim().to_owned())
            .unwrap_or_default();
        let uid = uid_of(&status).unwrap_or(0);
        let pss_kb = if with_pss {
            std::fs::read_to_string(format!("/proc/{pid}/smaps_rollup"))
                .ok()
                .and_then(|t| status_field(&t, "Pss:"))
                .unwrap_or(0)
        } else {
            0
        };
        // Every thread's voluntary and involuntary switches: each is a time
        // the thread was woken or preempted.
        let mut switches = 0;
        let mut threads = Vec::new();
        if let Ok(tasks) = std::fs::read_dir(format!("/proc/{pid}/task")) {
            for t in tasks.flatten() {
                if let Ok(s) = std::fs::read_to_string(t.path().join("status")) {
                    let n = status_field(&s, "voluntary_ctxt_switches:").unwrap_or(0)
                        + status_field(&s, "nonvoluntary_ctxt_switches:").unwrap_or(0);
                    switches += n;
                    let tid = t
                        .file_name()
                        .to_str()
                        .and_then(|v| v.parse().ok())
                        .unwrap_or(0);
                    let name = s
                        .lines()
                        .find_map(|l| l.strip_prefix("Name:"))
                        .map(|v| v.trim().to_owned())
                        .unwrap_or_default();
                    threads.push((tid, name, n));
                }
            }
        }
        out.push(Proc {
            pid,
            comm,
            uid,
            rss_kb,
            pss_kb,
            switches,
            threads,
        });
    }
    out
}

/// Wakeups per second per process name between two snapshots. A process that
/// started in between counts from zero.
pub fn wakeups(before: &[Proc], after: &[Proc], seconds: f64) -> Vec<(String, u32, f64)> {
    let old: BTreeMap<u32, u64> = before.iter().map(|p| (p.pid, p.switches)).collect();
    let mut by: BTreeMap<(String, u32), u64> = BTreeMap::new();
    for p in after {
        let d = p
            .switches
            .saturating_sub(old.get(&p.pid).copied().unwrap_or(0));
        *by.entry((p.comm.clone(), p.uid)).or_default() += d;
    }
    let mut v: Vec<(String, u32, f64)> = by
        .into_iter()
        .map(|((c, u), d)| (c, u, d as f64 / seconds))
        .collect();
    v.sort_by(|a, b| b.2.total_cmp(&a.2));
    v
}

/// Wakeups per second per thread of the processes of UID, the busiest first:
/// (process name, thread name, per second).
pub fn thread_wakeups(
    before: &[Proc],
    after: &[Proc],
    uid: u32,
    seconds: f64,
) -> Vec<(String, String, f64)> {
    let old: BTreeMap<u32, u64> = before
        .iter()
        .flat_map(|p| p.threads.iter().map(|t| (t.0, t.2)))
        .collect();
    let mut v: Vec<(String, String, f64)> = after
        .iter()
        .filter(|p| p.uid == uid)
        .flat_map(|p| {
            p.threads.iter().map(|t| {
                let d = t.2.saturating_sub(old.get(&t.0).copied().unwrap_or(0));
                (p.comm.clone(), t.1.clone(), d as f64 / seconds)
            })
        })
        .filter(|t| t.2 >= 0.05)
        .collect();
    v.sort_by(|a, b| b.2.total_cmp(&a.2));
    v.truncate(25);
    v
}
