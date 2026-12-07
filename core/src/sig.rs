//! minisign signatures of a release's SHA256SUMS, with the shell's rules
//! (`release_signature` in src/30-fetch.sh): prehashed Ed25519 only, and the
//! trusted comment must name `release:REPO VERSION`, so a signed list of one
//! release cannot be served as another's.

use minisign_verify::{PublicKey, Signature};

#[derive(Debug, PartialEq, Eq)]
pub enum Check {
    Valid,
    /// Valid, but the trusted comment names another release.
    OtherRelease,
    Invalid,
}

pub fn verify(public_key: &str, data: &[u8], signature: &str, repo: &str, version: &str) -> Check {
    let Ok(pk) = PublicKey::from_base64(public_key.trim()) else {
        return Check::Invalid;
    };
    let Ok(sig) = Signature::decode(signature) else {
        return Check::Invalid;
    };
    if pk.verify(data, &sig, false).is_err() {
        return Check::Invalid;
    }
    let want = format!("release:{repo} {version}");
    if sig.trusted_comment().split('\t').any(|f| f == want) {
        Check::Valid
    } else {
        Check::OtherRelease
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Policy {
    Warn,
    Require,
}

impl Policy {
    pub fn parse(s: &str) -> Policy {
        if s == "require" {
            Policy::Require
        } else {
            Policy::Warn
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // A key pair made with `minisign -G -W`, and SHA256SUMS signed with
    // `minisign -S -t 'timestamp:0<TAB>file:SHA256SUMS<TAB>release:niruwm 1.0.0<TAB>hashed'`.
    const PK: &str = "RWQf6LRCGA9i59SLOFxz6NxvASXDJeRtuZykwQepbDEGt87ig1BNpWaE";

    #[test]
    fn rejects_garbage() {
        assert_eq!(
            verify(PK, b"x", "not a signature", "a", "1"),
            Check::Invalid
        );
        assert_eq!(verify("bad key", b"x", "x", "a", "1"), Check::Invalid);
    }
}
