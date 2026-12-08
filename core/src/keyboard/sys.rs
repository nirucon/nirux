//! The few system calls `nirux keyboard` needs beyond std: clocks, poll,
//! flock, inotify, signals, kill, access and the local time for the log.

use std::ffi::CString;
use std::io;
use std::os::fd::RawFd;
use std::sync::atomic::{AtomicBool, AtomicI32, Ordering};

fn clock(id: libc::clockid_t) -> Option<f64> {
    let mut ts = libc::timespec {
        tv_sec: 0,
        tv_nsec: 0,
    };
    // SAFETY: ts is a valid timespec for the call to fill.
    if unsafe { libc::clock_gettime(id, &mut ts) } != 0 {
        return None;
    }
    Some(ts.tv_sec as f64 + ts.tv_nsec as f64 / 1e9)
}

/// time.monotonic(): seconds on CLOCK_MONOTONIC.
pub fn monotonic() -> f64 {
    clock(libc::CLOCK_MONOTONIC).unwrap_or(0.0)
}

/// CLOCK_BOOTTIME minus CLOCK_MONOTONIC: grows by the time spent asleep.
pub fn clock_gap() -> f64 {
    match (clock(libc::CLOCK_BOOTTIME), clock(libc::CLOCK_MONOTONIC)) {
        (Some(b), Some(m)) => b - m,
        _ => 0.0,
    }
}

pub fn getuid() -> u32 {
    // SAFETY: getuid cannot fail.
    unsafe { libc::getuid() }
}

/// Poll FDS for reading for up to TIMEOUT seconds (negative: forever).
/// Returns the fds that are readable (data, end of file or an error).
pub fn poll_read(fds: &[RawFd], timeout: f64) -> Vec<RawFd> {
    let mut p: Vec<libc::pollfd> = fds
        .iter()
        .map(|&fd| libc::pollfd {
            fd,
            events: libc::POLLIN,
            revents: 0,
        })
        .collect();
    let ms = if timeout < 0.0 {
        -1
    } else {
        (timeout * 1000.0).ceil().min(i32::MAX as f64) as i32
    };
    // SAFETY: p is a valid array of pollfd of the given length.
    let n = unsafe { libc::poll(p.as_mut_ptr(), p.len() as libc::nfds_t, ms) };
    if n <= 0 {
        return Vec::new();
    }
    p.iter()
        .filter(|x| x.revents & (libc::POLLIN | libc::POLLHUP | libc::POLLERR) != 0)
        .map(|x| x.fd)
        .collect()
}

/// Is FD readable right now?
pub fn readable(fd: RawFd) -> bool {
    !poll_read(&[fd], 0.0).is_empty()
}

/// read(2) into BUF: Ok(n), or the error (EAGAIN included).
pub fn read_fd(fd: RawFd, buf: &mut [u8]) -> io::Result<usize> {
    loop {
        // SAFETY: buf is valid for buf.len() bytes.
        let n = unsafe { libc::read(fd, buf.as_mut_ptr().cast(), buf.len()) };
        if n >= 0 {
            return Ok(n as usize);
        }
        let e = io::Error::last_os_error();
        if e.kind() != io::ErrorKind::Interrupted {
            return Err(e);
        }
    }
}

pub fn set_nonblocking(fd: RawFd) {
    // SAFETY: fcntl on a descriptor we own.
    unsafe {
        let fl = libc::fcntl(fd, libc::F_GETFL);
        if fl >= 0 {
            libc::fcntl(fd, libc::F_SETFL, fl | libc::O_NONBLOCK);
        }
    }
}

pub fn flock(fd: RawFd, op: libc::c_int) -> bool {
    // SAFETY: flock on a descriptor we own.
    unsafe { libc::flock(fd, op) == 0 }
}

pub const LOCK_SH: libc::c_int = libc::LOCK_SH;
pub const LOCK_EX: libc::c_int = libc::LOCK_EX;
pub const LOCK_NB: libc::c_int = libc::LOCK_NB;
pub const LOCK_UN: libc::c_int = libc::LOCK_UN;
pub const O_NOFOLLOW: libc::c_int = libc::O_NOFOLLOW;
pub const O_NONBLOCK: libc::c_int = libc::O_NONBLOCK;
pub const O_NOCTTY: libc::c_int = libc::O_NOCTTY;

pub fn kill(pid: i32, sig: libc::c_int) -> bool {
    // SAFETY: kill has no memory effects.
    unsafe { libc::kill(pid, sig) == 0 }
}

pub const SIGUSR1: libc::c_int = libc::SIGUSR1;

/// os.access(path, R_OK | W_OK).
pub fn access_rw(path: &str) -> bool {
    let Ok(c) = CString::new(path) else {
        return false;
    };
    // SAFETY: c is a valid C string.
    unsafe { libc::access(c.as_ptr(), libc::R_OK | libc::W_OK) == 0 }
}

/// os.access(path, X_OK).
pub fn access_x(path: &str) -> bool {
    let Ok(c) = CString::new(path) else {
        return false;
    };
    // SAFETY: c is a valid C string.
    unsafe { libc::access(c.as_ptr(), libc::X_OK) == 0 }
}

/// The local time as `%Y-%m-%d %H:%M:%S`.
pub fn local_stamp() -> String {
    // SAFETY: time, localtime_r with valid pointers.
    unsafe {
        let t = libc::time(std::ptr::null_mut());
        let mut tm: libc::tm = std::mem::zeroed();
        if libc::localtime_r(&t, &mut tm).is_null() {
            return String::from("0000-00-00 00:00:00");
        }
        format!(
            "{:04}-{:02}-{:02} {:02}:{:02}:{:02}",
            tm.tm_year + 1900,
            tm.tm_mon + 1,
            tm.tm_mday,
            tm.tm_hour,
            tm.tm_min,
            tm.tm_sec
        )
    }
}

/// A non-blocking, close-on-exec pipe: (read end, write end).
pub fn pipe() -> io::Result<(RawFd, RawFd)> {
    let mut fds = [0 as libc::c_int; 2];
    // SAFETY: fds is a valid array of two ints.
    if unsafe { libc::pipe2(fds.as_mut_ptr(), libc::O_CLOEXEC | libc::O_NONBLOCK) } != 0 {
        return Err(io::Error::last_os_error());
    }
    Ok((fds[0], fds[1]))
}

pub fn close(fd: RawFd) {
    // SAFETY: closing a descriptor we own.
    unsafe {
        libc::close(fd);
    }
}

// ── Signals: a flag per kind and a self-pipe that wakes the main loop ───────
static SIG_FD: AtomicI32 = AtomicI32::new(-1);
pub static SIG_REFRESH: AtomicBool = AtomicBool::new(false);
pub static SIG_STOP: AtomicBool = AtomicBool::new(false);

extern "C" fn on_signal(num: libc::c_int) {
    if num == libc::SIGUSR1 {
        SIG_REFRESH.store(true, Ordering::SeqCst);
    } else {
        SIG_STOP.store(true, Ordering::SeqCst);
    }
    let fd = SIG_FD.load(Ordering::SeqCst);
    if fd >= 0 {
        let b = [num as u8];
        // SAFETY: write is async-signal-safe; b is valid.
        unsafe {
            libc::write(fd, b.as_ptr().cast(), 1);
        }
    }
}

/// SIGUSR1 (refresh) and SIGTERM, SIGINT, SIGHUP (stop) set their flag and
/// write a byte to WAKE.
pub fn catch_signals(wake: RawFd) {
    SIG_FD.store(wake, Ordering::SeqCst);
    for num in [libc::SIGUSR1, libc::SIGTERM, libc::SIGINT, libc::SIGHUP] {
        // SAFETY: installs a handler that only touches atomics and write(2).
        unsafe {
            let mut sa: libc::sigaction = std::mem::zeroed();
            sa.sa_sigaction = on_signal as *const () as libc::sighandler_t;
            sa.sa_flags = libc::SA_RESTART;
            libc::sigemptyset(&mut sa.sa_mask);
            libc::sigaction(num, &sa, std::ptr::null_mut());
        }
    }
}

// ── inotify ──────────────────────────────────────────────────────────────────
pub const IN_CLOSE_WRITE: u32 = 0x8;
pub const IN_CLOSE_NOWRITE: u32 = 0x10;
pub const IN_OPEN: u32 = 0x20;
pub const IN_MOVED_TO: u32 = 0x80;
pub const IN_CREATE: u32 = 0x100;
pub const IN_DELETE: u32 = 0x200;
pub const IN_IGNORED: u32 = 0x8000;

pub struct Inotify {
    pub fd: RawFd,
}

impl Inotify {
    pub fn new() -> io::Result<Inotify> {
        // SAFETY: plain system call.
        let fd = unsafe { libc::inotify_init1(libc::IN_NONBLOCK | libc::IN_CLOEXEC) };
        if fd < 0 {
            return Err(io::Error::last_os_error());
        }
        Ok(Inotify { fd })
    }

    pub fn add(&self, path: &str, mask: u32) -> Option<i32> {
        let c = CString::new(path).ok()?;
        // SAFETY: c is a valid C string.
        let wd = unsafe { libc::inotify_add_watch(self.fd, c.as_ptr(), mask) };
        (wd >= 0).then_some(wd)
    }

    pub fn remove(&self, wd: i32) {
        // SAFETY: plain system call.
        unsafe {
            libc::inotify_rm_watch(self.fd, wd);
        }
    }

    /// [(wd, mask, name)] of what happened.
    pub fn read(&self) -> Vec<(i32, u32, String)> {
        let mut out = Vec::new();
        let mut buf = vec![0u8; 65536];
        loop {
            let n = match read_fd(self.fd, &mut buf) {
                Ok(0) | Err(_) => return out,
                Ok(n) => n,
            };
            let data = &buf[..n];
            let mut i = 0;
            while i + 16 <= data.len() {
                let wd = i32::from_ne_bytes(data[i..i + 4].try_into().unwrap());
                let mask = u32::from_ne_bytes(data[i + 4..i + 8].try_into().unwrap());
                let size = u32::from_ne_bytes(data[i + 12..i + 16].try_into().unwrap()) as usize;
                let end = (i + 16 + size).min(data.len());
                let raw = &data[i + 16..end];
                let raw = raw.split(|&b| b == 0).next().unwrap_or(&[]);
                out.push((wd, mask, String::from_utf8_lossy(raw).into_owned()));
                i += 16 + size;
            }
        }
    }
}

impl Drop for Inotify {
    fn drop(&mut self) {
        close(self.fd);
    }
}

/// Name this process `nirux-keyboard` (what `pgrep -x` and ps show).
pub fn set_comm(name: &str) {
    let _ = std::fs::write("/proc/self/comm", name);
}

/// Wait for the children this process inherited with the exec (a shell's
/// here-document writer, for one): those that have ended now, the others in
/// the background, never at startup.
pub fn reap_inherited() {
    // SAFETY: getpid cannot fail.
    let me = unsafe { libc::getpid() };
    let Ok(text) = std::fs::read_to_string(format!("/proc/self/task/{me}/children")) else {
        return;
    };
    let pids: Vec<i32> = match text.split_whitespace().map(str::parse).collect() {
        Ok(p) => p,
        Err(_) => return,
    };
    for pid in pids {
        // SAFETY: waitpid on a child of ours.
        let r = unsafe { libc::waitpid(pid, std::ptr::null_mut(), libc::WNOHANG) };
        if r == 0 {
            std::thread::spawn(move || {
                // SAFETY: waitpid on a child of ours.
                unsafe { libc::waitpid(pid, std::ptr::null_mut(), 0) };
            });
        }
    }
}

pub fn setsid() {
    // SAFETY: plain system call.
    unsafe {
        libc::setsid();
    }
}
