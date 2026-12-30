//! `nirux-core keyboard greeter [--minutes N]`: the keyboard lighting at the
//! login screen.
//!
//! NIRULOGIN starts it as the greeter user, on the greeter's X display (NIRUX
//! installs a copy of nirux-core as /usr/local/libexec/nirux-core for it).
//! The udev rule tags the VIA interface with uaccess, so the person at the
//! login screen may use it. After N minutes without input (5 by default, the
//! same as `idle_off_minutes` in a session), and at once when the display
//! goes off, every VIA keyboard goes dark; the first key press or mouse
//! movement lights it again with the brightness it had. Only the brightness
//! is changed, in RAM: nothing is saved in the keyboard, and nothing is
//! written on disk.
//!
//! It is a process of its own, so a keyboard that hangs or goes away can
//! never stop the login screen. It ends with the greeter (SIGTERM, the
//! parent's death or the X display closing) and leaves every keyboard lit,
//! so the session's watcher takes over from the keyboard as it was.

use super::device::{device_at, hidraw_names, DevErr, Device};
use super::xidle::IdleClock;
use super::{env, log, nonempty, sys, Vals, OFF};

/// A keyboard at the login screen.
struct Slot {
    name: String,
    dev: Device,
    /// The brightness to give back, while it is dark.
    lit: Option<i64>,
}

/// Minutes from the arguments: `--minutes N` (0 to 1440).
pub fn minutes(args: &[String]) -> Result<i64, String> {
    let mut m = super::looks::IDLE_OFF_MINUTES;
    let mut it = args.iter();
    while let Some(a) = it.next() {
        match a.as_str() {
            "--minutes" => {
                m = it
                    .next()
                    .and_then(|v| v.parse::<i64>().ok())
                    .filter(|v| (0..=1440).contains(v))
                    .ok_or("--minutes takes 0 to 1440")?;
            }
            _ => {
                return Err(format!(
                    "usage: nirux-core keyboard greeter [--minutes N] ({a}?)"
                ))
            }
        }
    }
    Ok(m)
}

/// Darken or light SLOT; Err when the keyboard cannot be used any more.
fn set_dark(slot: &mut Slot, dark: bool) -> Result<(), DevErr> {
    if dark == slot.lit.is_some() {
        return Ok(());
    }
    if dark {
        let now = slot.dev.read()?;
        let b = now.brightness.unwrap_or(0);
        slot.dev.write(&OFF, Some(now))?;
        slot.lit = Some(b);
    } else {
        let b = slot.lit.take().unwrap_or(0);
        let look = Vals {
            brightness: Some(b),
            ..Vals::default()
        };
        slot.dev.write(&look, None)?;
    }
    Ok(())
}

pub fn run(args: &[String]) -> u8 {
    let minutes = match minutes(args) {
        Ok(m) => m,
        Err(e) => {
            log(&e);
            return 2;
        }
    };
    let after = env().idle_off.unwrap_or(minutes as f64 * 60.0);
    if minutes == 0 || after <= 0.0 {
        return 0;
    }
    // End with the greeter, even when it is killed.
    // SAFETY: prctl with integer arguments.
    unsafe {
        libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM);
    }
    // SAFETY: getppid cannot fail.
    if unsafe { libc::getppid() } == 1 {
        return 0;
    }
    let (sig_r, sig_w) = match sys::pipe() {
        Ok(p) => p,
        Err(e) => {
            log(&format!("login screen: cannot make a pipe: {e}"));
            return 1;
        }
    };
    sys::catch_signals(sig_w);
    let Some(display) = nonempty("DISPLAY") else {
        log("login screen: no DISPLAY");
        return 0;
    };
    let mut clock = match IdleClock::connect(&display) {
        Ok(c) => c,
        Err(e) => {
            log(&format!("login screen: no idle clock ({e})"));
            return 0;
        }
    };
    log(&format!(
        "login screen: dark after {} min without input ({})",
        super::watch::fmt_g(after / 60.0),
        clock.source()
    ));
    let mut slots: Vec<Slot> = Vec::new();
    // Not a usable VIA keyboard, or one that failed: (name, until when).
    let mut ignored: Vec<(String, f64)> = Vec::new();
    let mut dark = false;
    let mut next_tick: f64 = 0.0;
    loop {
        let now = sys::monotonic();
        let mut fds = vec![sig_r];
        fds.extend(clock.poll_fd(dark));
        let mut soonest = next_tick;
        if let Some(d) = clock.deadline(dark) {
            soonest = soonest.min(d);
        }
        let ready = sys::poll_read(&fds, (soonest - now).max(0.01));
        if sys::SIG_STOP.load(std::sync::atomic::Ordering::SeqCst) {
            break;
        }
        if ready.contains(&sig_r) {
            let mut b = [0u8; 64];
            let _ = sys::read_fd(sig_r, &mut b);
        }
        let now = sys::monotonic();
        let mut look = clock.service(now, &ready, dark);
        if clock.lost() {
            break;
        }
        if now >= next_tick {
            next_tick = now + env().tick;
            look = true;
            // Keyboards plugged in or out.
            let names = hidraw_names();
            slots.retain_mut(|s| {
                let keep = names.contains(&s.name);
                if !keep {
                    s.dev.close();
                }
                keep
            });
            ignored.retain(|(n, until)| names.contains(n) && *until > now);
            for name in names {
                if slots.iter().any(|s| s.name == name) || ignored.iter().any(|(n, _)| *n == name) {
                    continue;
                }
                let Some(mut dev) = device_at(&name) else {
                    ignored.push((name, f64::INFINITY));
                    continue;
                };
                match dev.probe() {
                    Ok(()) if dev.kind.is_some() => {
                        log(&format!("login screen: {}", dev.label()));
                        slots.push(Slot {
                            name,
                            dev,
                            lit: None,
                        });
                    }
                    Ok(()) => {
                        dev.close();
                        ignored.push((name, f64::INFINITY));
                    }
                    // A silent receiver or no access yet: ask again later.
                    Err(_) => {
                        dev.close();
                        ignored.push((name, now + 10.0));
                    }
                }
            }
        }
        if look {
            let new = clock.state(now, after).is_some();
            if clock.lost() {
                break;
            }
            if new != dark {
                log(if new {
                    "login screen: dark"
                } else {
                    "login screen: lit again"
                });
            }
            dark = new;
        }
        slots.retain_mut(|s| match set_dark(s, dark) {
            Ok(()) => true,
            Err(e) => {
                log(&format!("login screen: {}: {e:?}", s.dev.label()));
                s.dev.close();
                ignored.push((s.name.clone(), now + 10.0));
                false
            }
        });
    }
    // Leave every keyboard lit for the session.
    for s in &mut slots {
        let _ = set_dark(s, false);
        s.dev.close();
    }
    0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn arguments() {
        let a = |v: &[&str]| minutes(&v.iter().map(|s| s.to_string()).collect::<Vec<_>>());
        assert_eq!(a(&[]), Ok(5));
        assert_eq!(a(&["--minutes", "0"]), Ok(0));
        assert_eq!(a(&["--minutes", "12"]), Ok(12));
        assert!(a(&["--minutes", "1441"]).is_err());
        assert!(a(&["--minutes"]).is_err());
        assert!(a(&["--bogus"]).is_err());
    }
}
