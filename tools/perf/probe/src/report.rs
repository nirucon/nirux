//! Host side: the median of several runs, the check against the baseline and
//! a new baseline.

use serde_json::{json, Map, Value};

use crate::opt;

type R<T> = Result<T, String>;

fn read(path: &str) -> R<Value> {
    let text = std::fs::read_to_string(path).map_err(|e| format!("{path}: {e}"))?;
    serde_json::from_str(&text).map_err(|e| format!("{path}: {e}"))
}

/// The tolerance a metric gets when the baseline has none: (percent, slack).
/// A run may exceed the baseline by the larger of the two.
fn default_tolerance(metric: &str) -> (f64, f64) {
    match metric {
        "boot_to_greeter_ms" => (15.0, 500.0),
        m if m.starts_with("login_to_") => (15.0, 400.0),
        m if m.ends_with("_open_ms") => (20.0, 50.0),
        m if m.ends_with("_mb") => (10.0, 8.0),
        m if m.ends_with("_wakeups_per_s") => (25.0, 2.0),
        _ => (15.0, 0.0),
    }
}

/// The highest value that still passes: the baseline plus the larger of
/// its percentage and its absolute slack.
fn limit(base: f64, pct: f64, slack: f64) -> f64 {
    base + (base * pct / 100.0).max(slack)
}

/// Metrics that are shown but never stop a release.
fn informative(metric: &str) -> bool {
    matches!(
        metric,
        "all_wakeups_per_s" | "xorg_rss_mb" | "session_rss_mb"
    )
}

pub fn summarize(args: &[String]) -> R<u8> {
    if args.is_empty() {
        return Err("summarize needs run files".into());
    }
    let runs: Vec<Value> = args.iter().map(|a| read(a)).collect::<R<_>>()?;
    let mut names: Vec<String> = Vec::new();
    for r in &runs {
        if let Some(m) = r["metrics"].as_object() {
            for k in m.keys() {
                if !names.contains(k) {
                    names.push(k.clone());
                }
            }
        }
    }
    let mut med = Map::new();
    let mut spread = Map::new();
    for n in &names {
        let mut v: Vec<f64> = runs
            .iter()
            .filter_map(|r| r["metrics"][n].as_f64())
            .collect();
        if v.is_empty() {
            continue;
        }
        v.sort_by(f64::total_cmp);
        let k = v.len();
        let m = if k % 2 == 1 {
            v[k / 2]
        } else {
            (v[k / 2 - 1] + v[k / 2]) / 2.0
        };
        med.insert(n.clone(), json!((m * 10.0).round() / 10.0));
        spread.insert(n.clone(), json!(v));
    }
    let last = runs.last().cloned().unwrap_or(Value::Null);
    let out = json!({
        "suite": last["suite"],
        "kernel": last["kernel"],
        "runs": runs.len(),
        "metrics": med,
        "all_runs": spread,
        "notes": runs.iter().flat_map(|r| r["notes"].as_array().cloned().unwrap_or_default()).collect::<Vec<_>>(),
        "memory": last["memory"],
        "wakeups": last["wakeups"],
        "session_threads": last["session_threads"],
    });
    println!(
        "{}",
        serde_json::to_string_pretty(&out).map_err(|e| e.to_string())?
    );
    Ok(0)
}

pub fn compare(args: &[String]) -> R<u8> {
    let [base, result] = args else {
        return Err("usage: compare BASELINE.json RESULT.json".into());
    };
    let base = read(base)?;
    let now = read(result)?;
    let metrics = base["metrics"]
        .as_object()
        .ok_or("the baseline has no metrics")?;
    println!(
        "NIRUX performance: {} against the baseline of {} ({} runs)",
        now["suite"].as_str().unwrap_or("?"),
        base["suite"].as_str().unwrap_or("?"),
        now["runs"]
    );
    println!(
        "{:<24} {:>10} {:>10} {:>10}  result",
        "metric", "baseline", "now", "limit"
    );
    let mut failed = Vec::new();
    for (name, b) in metrics {
        let Some(bv) = b["value"].as_f64() else {
            continue;
        };
        let (dp, ds) = default_tolerance(name);
        let pct = b["tolerance_pct"].as_f64().unwrap_or(dp);
        let slack = b["slack"].as_f64().unwrap_or(ds);
        let limit = limit(bv, pct, slack);
        let info = informative(name) || b["gate"].as_bool() == Some(false);
        let (shown, verdict) = match now["metrics"][name].as_f64() {
            None if info => ("-".to_owned(), "not measured".to_owned()),
            None => {
                failed.push(format!("{name} was not measured"));
                ("-".to_owned(), "NOT MEASURED".to_owned())
            }
            Some(v) if v > limit && !info => {
                failed.push(format!("{name} {v} > {limit:.1}"));
                (
                    format!("{v}"),
                    format!("REGRESSED (+{:.0} %)", (v - bv) / bv.max(1e-9) * 100.0),
                )
            }
            Some(v) => {
                let d = (v - bv) / bv.max(1e-9) * 100.0;
                let tag = if info { "info" } else { "ok" };
                (format!("{v}"), format!("{tag} ({d:+.0} %)"))
            }
        };
        println!("{name:<24} {bv:>10} {shown:>10} {limit:>10.1}  {verdict}");
    }
    if let Some(notes) = now["notes"].as_array().filter(|n| !n.is_empty()) {
        println!(
            "notes: {}",
            notes
                .iter()
                .filter_map(Value::as_str)
                .collect::<Vec<_>>()
                .join("; ")
        );
    }
    if failed.is_empty() {
        println!("performance gate: passed");
        Ok(0)
    } else {
        println!("performance gate: FAILED: {}", failed.join(", "));
        Ok(1)
    }
}

pub fn baseline(args: &[String]) -> R<u8> {
    let result = args
        .first()
        .ok_or("usage: baseline RESULT.json --suite X.Y.Z [--old BASELINE.json]")?;
    let suite = opt(args, "--suite").ok_or("--suite is needed")?;
    let now = read(result)?;
    let old = opt(args, "--old").and_then(|p| read(p).ok());
    let mut metrics = Map::new();
    for (name, v) in now["metrics"]
        .as_object()
        .ok_or("the result has no metrics")?
    {
        let kept = old
            .as_ref()
            .map(|o| o["metrics"][name].clone())
            .unwrap_or(Value::Null);
        let (dp, ds) = default_tolerance(name);
        let mut entry = Map::new();
        entry.insert("value".into(), v.clone());
        entry.insert(
            "tolerance_pct".into(),
            kept.get("tolerance_pct").cloned().unwrap_or(json!(dp)),
        );
        entry.insert(
            "slack".into(),
            kept.get("slack").cloned().unwrap_or(json!(ds)),
        );
        if informative(name) || kept.get("gate") == Some(&json!(false)) {
            entry.insert("gate".into(), json!(false));
        }
        metrics.insert(name.clone(), Value::Object(entry));
    }
    let date = std::process::Command::new("date")
        .arg("-u")
        .arg("+%Y-%m-%d")
        .output()
        .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_owned())
        .unwrap_or_default();
    let out = json!({
        "suite": suite,
        "measured": date,
        "vm": "x240 class: 2 vCPUs sharing 1.2 othala cores, 4 GiB, 1366x768, Void (niruboot laptop, unencrypted), no network",
        "runs": now["runs"],
        "kernel": now["kernel"],
        "metrics": metrics,
    });
    println!(
        "{}",
        serde_json::to_string_pretty(&out).map_err(|e| e.to_string())?
    );
    Ok(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn limits() {
        // A large number gets its percentage, a small one its slack.
        assert_eq!(limit(4000.0, 15.0, 500.0), 4600.0);
        assert_eq!(limit(1000.0, 15.0, 400.0), 1400.0);
        assert_eq!(limit(3.5, 25.0, 2.0), 5.5);
    }

    #[test]
    fn tolerances() {
        assert_eq!(default_tolerance("boot_to_greeter_ms"), (15.0, 500.0));
        assert_eq!(default_tolerance("login_to_bar_ms"), (15.0, 400.0));
        assert_eq!(default_tolerance("panel_open_ms"), (20.0, 50.0));
        assert_eq!(default_tolerance("session_pss_mb"), (10.0, 8.0));
        assert_eq!(default_tolerance("idle_wakeups_per_s"), (25.0, 2.0));
        assert!(informative("session_rss_mb"));
        assert!(!informative("session_pss_mb"));
    }
}
