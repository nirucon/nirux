//! One measured boot: login screen, sign-in, session, idle, launcher, panel.

use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use serde_json::{json, Map, Value};

use crate::procs::{self, XServer};
use crate::x::{Target, X};
use crate::{boot_ms, opt};

type R<T> = Result<T, String>;

const SUPER_L: u32 = 0xffeb;
const SHIFT_L: u32 = 0xffe1;
const RETURN: u32 = 0xff0d;
const ESCAPE: u32 = 0xff1b;

fn log(msg: &str) {
    println!("[{:9.1} ms] {msg}", boot_ms());
}

/// Wait for an X server that is not SKIP and accepts the probe.
fn wait_server(skip: Option<u32>, limit: Duration) -> R<(XServer, X)> {
    let until = Instant::now() + limit;
    loop {
        for s in procs::x_servers() {
            if Some(s.pid) == skip {
                continue;
            }
            if let Ok(x) = X::connect(s.display, s.auth.as_deref()) {
                return Ok((s, x));
            }
        }
        if Instant::now() > until {
            return Err(format!("no X server within {} s", limit.as_secs()));
        }
        std::thread::sleep(Duration::from_millis(20));
    }
}

fn median(mut v: Vec<f64>) -> Option<f64> {
    if v.is_empty() {
        return None;
    }
    v.sort_by(f64::total_cmp);
    let n = v.len();
    Some(if n % 2 == 1 {
        v[n / 2]
    } else {
        (v[n / 2 - 1] + v[n / 2]) / 2.0
    })
}

/// Open a window with a key chord, time its first frame, close it with Escape.
fn open_latency(
    x: &mut X,
    keys: &[u32],
    class: &'static str,
    repeat: usize,
) -> R<(Vec<f64>, bool)> {
    let mut times = Vec::new();
    let mut frames = true;
    for _ in 0..repeat {
        x.unmapped.clear();
        let mut t = [Target::new(class)];
        let start = boot_ms();
        x.chord(keys)?;
        x.pump(&mut t, Instant::now() + Duration::from_secs(10), &|_, t| {
            t[0].frame.is_some()
        })?;
        match (t[0].mapped, t[0].frame) {
            (_, Some(f)) => times.push(f - start),
            (Some(m), None) => {
                frames = false;
                times.push(m - start)
            }
            _ => return Err(format!("{class} did not open within 10 s")),
        }
        std::thread::sleep(Duration::from_millis(400));
        x.chord(&[ESCAPE])?;
        let w = t[0].window;
        x.pump(&mut [], Instant::now() + Duration::from_secs(3), &|x, _| {
            w.is_some_and(|w| x.unmapped.contains(&w))
        })?;
        std::thread::sleep(Duration::from_millis(1200));
    }
    Ok((times, frames))
}

pub fn run(args: &[String]) -> R<u8> {
    let pw_file = opt(args, "--password-file").ok_or("--password-file is needed")?;
    let out = PathBuf::from(opt(args, "--out").ok_or("--out is needed")?);
    let settle: u64 = opt(args, "--settle")
        .and_then(|v| v.parse().ok())
        .unwrap_or(30);
    let idle: u64 = opt(args, "--idle")
        .and_then(|v| v.parse().ok())
        .unwrap_or(60);
    let repeat: usize = opt(args, "--repeat")
        .and_then(|v| v.parse().ok())
        .unwrap_or(3);
    let password = std::fs::read_to_string(pw_file)
        .map_err(|e| format!("{pw_file}: {e}"))?
        .trim()
        .to_owned();
    let shots = out.with_extension("ppm");
    let mut m = Map::new();
    let mut ev = Map::new();
    let mut notes: Vec<String> = Vec::new();
    log("probe started");

    // 1. The login screen.
    let (greeter_srv, mut gx) = wait_server(None, Duration::from_secs(120))?;
    let t_x = boot_ms();
    log(&format!(
        "greeter X server pid {} :{}",
        greeter_srv.pid, greeter_srv.display
    ));
    ev.insert("greeter_x_ms".into(), json!(t_x));
    let mut g = [Target::new("nirulogin")];
    gx.scan(&mut g);
    gx.pump(&mut g, Instant::now() + Duration::from_secs(60), &|_, t| {
        t[0].frame.is_some()
    })?;
    let Some(t_greeter) = g[0].frame.or(g[0].mapped) else {
        let _ = gx.screenshot(&shots);
        return Err("no NIRU Login window within 60 s of the X server".into());
    };
    if g[0].frame.is_none() {
        notes.push("greeter: map time, no damage".into());
    }
    log("login screen drawn");
    m.insert("boot_to_greeter_ms".into(), json!(t_greeter.round()));

    // 2. Sign in: the user name is filled in, the password field has focus.
    std::thread::sleep(Duration::from_millis(1500));
    gx.type_text(&password)?;
    gx.chord(&[RETURN])?;
    let t_login = boot_ms();
    log("password sent");
    ev.insert("login_ms".into(), json!(t_login));
    drop(gx);

    // 3. The session: a new X server, the WM, the wallpaper and the bar.
    let (srv, mut sx) = match wait_server(Some(greeter_srv.pid), Duration::from_secs(60)) {
        Ok(v) => v,
        Err(e) => {
            if let Ok(x) = X::connect(greeter_srv.display, greeter_srv.auth.as_deref()) {
                let _ = x.screenshot(&shots);
            }
            return Err(format!("the sign-in did not start a session: {e}"));
        }
    };
    log(&format!(
        "session X server pid {} :{}",
        srv.pid, srv.display
    ));
    ev.insert("session_x_ms".into(), json!(boot_ms() - t_login));
    let user_uid = srv
        .auth
        .as_deref()
        .and_then(|p| std::fs::metadata(p).ok())
        .map(|md| std::os::unix::fs::MetadataExt::uid(&md))
        .unwrap_or(1000);
    sx.watch_prop("_NET_SUPPORTING_WM_CHECK")?;
    sx.watch_prop("_NIRUWM_WALLPAPER_STATE")?;
    sx.watch_prop("_XROOTPMAP_ID")?;
    let mut s = [Target::dock("nirubar")];
    sx.scan(&mut s);
    sx.pump(&mut s, Instant::now() + Duration::from_secs(90), &|x, t| {
        t[0].frame.is_some()
            && x.prop_time("_NET_SUPPORTING_WM_CHECK").is_some()
            && (x.prop_time("_NIRUWM_WALLPAPER_STATE").is_some()
                || x.prop_time("_XROOTPMAP_ID").is_some())
    })?;
    if let Some(w) = sx.prop_time("_NET_SUPPORTING_WM_CHECK") {
        m.insert("login_to_wm_ms".into(), json!((w - t_login).round()));
    }
    let wall = [
        sx.prop_time("_NIRUWM_WALLPAPER_STATE"),
        sx.prop_time("_XROOTPMAP_ID"),
    ]
    .into_iter()
    .flatten()
    .reduce(f64::min);
    if let Some(w) = wall {
        m.insert("login_to_wallpaper_ms".into(), json!((w - t_login).round()));
    }
    match (s[0].frame, s[0].mapped) {
        (Some(f), _) => {
            m.insert("login_to_bar_ms".into(), json!((f - t_login).round()));
        }
        (None, Some(mp)) => {
            notes.push("bar: map time, no damage".into());
            m.insert("login_to_bar_ms".into(), json!((mp - t_login).round()));
        }
        _ => {
            let _ = sx.screenshot(&shots);
            notes.push("bar: no NIRUBAR window within 90 s".into());
        }
    }
    log("session drawn");
    let first = [s[0].frame, wall]
        .into_iter()
        .flatten()
        .reduce(f64::max)
        .unwrap_or_else(boot_ms);

    ev.insert(
        "session_windows".into(),
        json!(sx
            .maps
            .iter()
            .map(|(t, c)| json!({"ms_after_login": (t - t_login).round(), "class": c}))
            .collect::<Vec<_>>()),
    );

    // 4. Settle, then memory. The probe lets go of X so it adds no work.
    // The X server runs as the user (rootless Xorg) but is counted apart.
    drop(sx);
    let settle_until = first + settle as f64 * 1000.0;
    let wait = (settle_until - boot_ms()).max(0.0);
    std::thread::sleep(Duration::from_millis(wait as u64));
    let snap = procs::snapshot(true);
    let session: Vec<&procs::Proc> = snap
        .iter()
        .filter(|p| p.uid == user_uid && p.pid != srv.pid)
        .collect();
    let rss: u64 = session.iter().map(|p| p.rss_kb).sum();
    let pss: u64 = session.iter().map(|p| p.pss_kb).sum();
    m.insert(
        "session_rss_mb".into(),
        json!((rss as f64 / 1024.0 * 10.0).round() / 10.0),
    );
    m.insert(
        "session_pss_mb".into(),
        json!((pss as f64 / 1024.0 * 10.0).round() / 10.0),
    );
    let mut by_pss: Vec<&&procs::Proc> = session.iter().collect();
    by_pss.sort_by_key(|p| std::cmp::Reverse(p.pss_kb));
    let mem: Vec<Value> = by_pss
        .iter()
        .take(20)
        .map(|p| json!({"comm": p.comm, "pid": p.pid, "rss_kb": p.rss_kb, "pss_kb": p.pss_kb}))
        .collect();
    if let Some(xorg) = snap.iter().find(|p| p.pid == srv.pid) {
        m.insert(
            "xorg_rss_mb".into(),
            json!((xorg.rss_kb as f64 / 1024.0 * 10.0).round() / 10.0),
        );
    }
    log("memory measured");

    // 5. Idle wakeups over IDLE seconds, the probe asleep.
    let before = procs::snapshot(false);
    let t0 = Instant::now();
    std::thread::sleep(Duration::from_secs(idle));
    let after = procs::snapshot(false);
    let secs = t0.elapsed().as_secs_f64();
    let wk = procs::wakeups(&before, &after, secs);
    let xorg_wk: f64 = after
        .iter()
        .filter(|p| p.pid == srv.pid)
        .map(|p| {
            let b = before
                .iter()
                .find(|q| q.pid == p.pid)
                .map_or(0, |q| q.switches);
            p.switches.saturating_sub(b) as f64 / secs
        })
        .sum();
    let session_wk: f64 = wk
        .iter()
        .filter(|w| w.1 == user_uid)
        .map(|w| w.2)
        .sum::<f64>()
        - xorg_wk;
    let all_wk: f64 = wk
        .iter()
        .filter(|w| !(w.0 == "nirux-perf" && w.1 == 0))
        .map(|w| w.2)
        .sum();
    let r1 = |v: f64| (v * 10.0).round() / 10.0;
    m.insert("idle_wakeups_per_s".into(), json!(r1(session_wk)));
    m.insert("xorg_wakeups_per_s".into(), json!(r1(xorg_wk)));
    m.insert("all_wakeups_per_s".into(), json!(r1(all_wk)));
    let threads: Vec<Value> = procs::thread_wakeups(&before, &after, user_uid, secs)
        .into_iter()
        .map(|t| json!({"comm": t.0, "thread": t.1, "per_s": r1(t.2)}))
        .collect();
    let wake: Vec<Value> = wk
        .iter()
        .filter(|w| w.2 >= 0.05 && w.0 != "nirux-perf")
        .take(25)
        .map(|w| json!({"comm": w.0, "uid": w.1, "per_s": r1(w.2)}))
        .collect();
    log("idle wakeups measured");

    // 6. Launcher and panel: key to first frame, REPEAT times each.
    let mut x = X::connect(srv.display, srv.auth.as_deref())?;
    for (name, keys, class) in [
        (
            "launcher_open_ms",
            vec![SUPER_L, SHIFT_L, 'p' as u32],
            "nirulauncher",
        ),
        ("panel_open_ms", vec![SUPER_L, ' ' as u32], "nirupanel"),
    ] {
        match open_latency(&mut x, &keys, class, repeat) {
            Ok((times, frames)) => {
                if !frames {
                    notes.push(format!("{class}: map time, no damage"));
                }
                ev.insert(
                    format!("{name}_all"),
                    json!(times.iter().map(|t| t.round()).collect::<Vec<_>>()),
                );
                if let Some(md) = median(times) {
                    m.insert(name.into(), json!(md.round()));
                }
            }
            Err(e) => {
                let _ = x.screenshot(&shots);
                notes.push(e);
            }
        }
    }
    log("launcher and panel measured");

    let suite = std::fs::read_to_string(Path::new("/home").join("niru/.local/bin/nirux"))
        .ok()
        .and_then(|t| {
            t.lines().find_map(|l| {
                l.strip_prefix("VERSION=")
                    .map(|v| v.trim_matches('"').to_owned())
            })
        });
    let kernel = std::fs::read_to_string("/proc/sys/kernel/osrelease")
        .map(|s| s.trim().to_owned())
        .unwrap_or_default();
    let result = json!({
        "probe": env!("CARGO_PKG_VERSION"),
        "suite": suite,
        "kernel": kernel,
        "metrics": m,
        "events": ev,
        "notes": notes,
        "memory": mem,
        "wakeups": wake,
        "session_threads": threads,
    });
    std::fs::write(
        &out,
        serde_json::to_string_pretty(&result).map_err(|e| e.to_string())? + "\n",
    )
    .map_err(|e| format!("{}: {e}", out.display()))?;
    log("done");
    Ok(0)
}
