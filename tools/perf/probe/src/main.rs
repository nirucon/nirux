//! nirux-perf: the probe and the bookkeeping of the NIRUX performance gate.
//!
//! `probe` runs inside the gate's VM as root (tools/perf/guest.sh): it waits
//! for the login screen, signs in through XTEST, waits for the session's first
//! frames, lets the session settle, measures memory and idle wakeups, opens
//! the launcher and the panel, and writes one JSON result. The other commands
//! run on the host: `summarize` takes the median of several runs, `compare`
//! checks a result against the stored baseline and `baseline` writes a new one.

mod probe;
mod procs;
mod report;
mod x;

use std::process::ExitCode;

const USAGE: &str = "\
nirux-perf: probe and bookkeeping of the NIRUX performance gate

  nirux-perf probe --password-file FILE --out FILE [--settle S] [--idle S] [--repeat N]
  nirux-perf summarize RUN.json... > RESULT.json      median of each metric
  nirux-perf compare BASELINE.json RESULT.json        exit 1 when a metric regressed
  nirux-perf baseline RESULT.json --suite X.Y.Z [--old BASELINE.json] > BASELINE.json
";

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let rest = args.get(1..).unwrap_or(&[]);
    let result = match args.first().map(String::as_str) {
        Some("probe") => probe::run(rest),
        Some("summarize") => report::summarize(rest),
        Some("compare") => report::compare(rest),
        Some("baseline") => report::baseline(rest),
        _ => {
            eprint!("{USAGE}");
            return ExitCode::from(2);
        }
    };
    match result {
        Ok(code) => ExitCode::from(code),
        Err(e) => {
            eprintln!("nirux-perf: {e}");
            ExitCode::FAILURE
        }
    }
}

/// Milliseconds since the kernel started (CLOCK_BOOTTIME).
pub fn boot_ms() -> f64 {
    let mut ts = libc::timespec {
        tv_sec: 0,
        tv_nsec: 0,
    };
    // SAFETY: clock_gettime writes into the timespec we own.
    unsafe { libc::clock_gettime(libc::CLOCK_BOOTTIME, &mut ts) };
    ts.tv_sec as f64 * 1000.0 + ts.tv_nsec as f64 / 1e6
}

/// The value after `flag` in `args`.
pub fn opt<'a>(args: &'a [String], flag: &str) -> Option<&'a str> {
    args.iter()
        .position(|a| a == flag)
        .and_then(|i| args.get(i + 1))
        .map(String::as_str)
}
