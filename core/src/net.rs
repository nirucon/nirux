//! Downloads through curl, with the shell's rules: GitHub URLs get a fresh
//! query on every attempt (its CDN caches failures per URL), a NIRUX release
//! asset falls back to the GitLab mirror, and every attempt resumes the
//! partial file the last one left.
//!
//! curl is the transport on purpose: every NIRUX host has it (the shell
//! installer needs it), it uses the system's CA certificates and proxy
//! settings exactly like the shell path, and it keeps TLS out of this binary.

use crate::util::env_num;
use std::fs;
use std::path::Path;
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicU64, Ordering};

static SEQ: AtomicU64 = AtomicU64::new(0);

#[derive(Clone, Debug)]
pub struct Net {
    pub attempts: u64,
    pub mirror_attempts: u64,
    pub mirror_owner: Option<String>,
    pub backoff: bool,
    pub github: String,
}

impl Net {
    pub fn from_env() -> Net {
        let mirror = std::env::var("NIRUX_MIRROR").unwrap_or_default();
        Net {
            attempts: env_num("NIRUX_FETCH_ATTEMPTS", 8).max(1),
            mirror_attempts: env_num("NIRUX_MIRROR_ATTEMPTS", 3).max(1),
            mirror_owner: if mirror == "none" {
                None
            } else {
                Some(crate::util::env_or("NIRUX_MIRROR_GITLAB", "rudolfsson"))
            },
            backoff: std::env::var("NIRUX_FETCH_BACKOFF").as_deref() != Ok("0"),
            // Tests point this at a local server; production never sets it.
            github: crate::util::env_or("NIRUX_CORE_GITHUB", "https://github.com"),
        }
    }

    pub fn release_url(&self, repo: &str, version: &str, file: &str) -> String {
        format!(
            "{}/nirucon/{repo}/releases/download/v{version}/{file}",
            self.github
        )
    }

    /// The same release asset on the GitLab mirror (`fetch_mirror_url`).
    pub fn mirror_url(&self, url: &str) -> Option<String> {
        let owner = self.mirror_owner.as_ref()?;
        let rest = url.strip_prefix("https://github.com/nirucon/")?;
        let (repo, rest) = rest.split_once('/')?;
        let rest = rest.strip_prefix("releases/download/")?;
        let (tag, file) = rest.split_once('/')?;
        if file.is_empty() {
            return None;
        }
        let version = match tag.strip_prefix('v') {
            Some(v) if v.starts_with(|c: char| c.is_ascii_digit()) => v,
            _ => tag,
        };
        Some(format!(
            "https://gitlab.com/api/v4/projects/{owner}%2F{repo}/packages/generic/{repo}/{version}/{file}"
        ))
    }

    /// Download URL to OUT: the attempts, then the mirror (`fetch`).
    pub fn fetch(&self, url: &str, out: &Path) -> bool {
        if self.attempts(url, out, self.attempts, false) {
            return true;
        }
        let Some(m) = self.mirror_url(url) else {
            return false;
        };
        eprintln!(
            "nirux: GitHub failed; trying the GitLab mirror: {}",
            base_name(url)
        );
        self.attempts(&m, out, self.mirror_attempts, false)
    }

    /// One quiet try, no mirror: for a file that may not exist (a signature).
    pub fn try_once(&self, url: &str, out: &Path) -> bool {
        self.attempts(url, out, 1, true)
    }

    /// `fetch_attempts`: up to N tries of one URL. OUT is also the partial
    /// file: a try resumes what the one before left, and a failure the server
    /// will not resume from (no ranges, an HTTP error) starts over.
    pub fn attempts(&self, url: &str, out: &Path, n: u64, quiet: bool) -> bool {
        let mut attempt = 1;
        loop {
            let busted = cache_busted(url);
            let try_url = if busted {
                format!(
                    "{url}?nirux={}-{}-{attempt}",
                    crate::util::now_secs(),
                    std::process::id() as u64 * 1000 + SEQ.fetch_add(1, Ordering::Relaxed) % 1000
                )
            } else {
                url.to_string()
            };
            let resume = fs::metadata(out).map(|m| m.len() > 0).unwrap_or(false);
            let mut cmd = Command::new("curl");
            cmd.args(["-fsSL", "--connect-timeout", "20", "--max-time", "300"]);
            if resume {
                cmd.args(["-C", "-"]);
            }
            cmd.arg("-o").arg(out).arg(&try_url).stdin(Stdio::null());
            if quiet {
                cmd.stderr(Stdio::null());
            }
            let status = cmd.status();
            let code = match status {
                Ok(s) if s.success() => return true,
                Ok(s) => s.code().unwrap_or(-1),
                Err(_) => {
                    if !quiet {
                        eprintln!("nirux: curl is missing; cannot download {}", base_name(url));
                    }
                    return false;
                }
            };
            // A transfer that broke off (18 partial, 28 timeout, 56 receive
            // error...) leaves what it got for the next attempt to resume.
            // 22 (an HTTP error, such as 416 for a partial file that is no
            // longer valid), 33 and 36 (the server cannot resume) start over.
            if code == 22 || code == 33 || code == 36 {
                let _ = fs::remove_file(out);
            }
            if attempt >= n {
                if !quiet {
                    eprintln!("nirux: download failed after {attempt} attempts: {url}");
                }
                let _ = fs::remove_file(out);
                return false;
            }
            if !quiet {
                eprintln!(
                    "nirux: download failed (attempt {attempt}), retrying: {}",
                    base_name(url)
                );
            }
            if self.backoff {
                let secs = if attempt < 5 { attempt * 2 } else { 10 };
                std::thread::sleep(std::time::Duration::from_secs(secs));
            }
            attempt += 1;
        }
    }
}

fn base_name(url: &str) -> &str {
    url.rsplit('/').next().unwrap_or(url)
}

/// GitHub's API and CDN cache a response per URL (`fetch_attempts`).
pub fn cache_busted(url: &str) -> bool {
    url.contains("api.github.com")
        || (url.contains("github.com/")
            && (url.contains("/releases/download/") || url.contains("/archive/")))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mirror_urls() {
        let mut n = Net::from_env();
        n.mirror_owner = Some("rudolfsson".into());
        assert_eq!(
            n.mirror_url("https://github.com/nirucon/niruwm/releases/download/v0.40.0/niruwm.zst").as_deref(),
            Some("https://gitlab.com/api/v4/projects/rudolfsson%2Fniruwm/packages/generic/niruwm/0.40.0/niruwm.zst")
        );
        assert_eq!(
            n.mirror_url("https://github.com/nirucon/nirudictate/releases/download/models-sv-1/m.bin").as_deref(),
            Some("https://gitlab.com/api/v4/projects/rudolfsson%2Fnirudictate/packages/generic/nirudictate/models-sv-1/m.bin")
        );
        assert_eq!(n.mirror_url("https://example.com/x"), None);
        n.mirror_owner = None;
        assert_eq!(
            n.mirror_url("https://github.com/nirucon/niruwm/releases/download/v1/x"),
            None
        );
    }

    #[test]
    fn busting() {
        assert!(cache_busted(
            "https://github.com/nirucon/a/releases/download/v1/a"
        ));
        assert!(cache_busted(
            "https://api.github.com/repos/nirucon/nirux/releases/latest"
        ));
        assert!(!cache_busted(
            "http://127.0.0.1:1/nirucon/a/releases/download/v1/a"
        ));
        assert!(!cache_busted("https://opencode.ai/x"));
    }
}
