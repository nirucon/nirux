# The update pipeline: small downloads, deltas, signatures

Status: implemented on branch `pipeline` (nirux) and `pipeline` (niru-devhost,
nirurel). Roadmap phase 1 (download diet, minisign) and phase 2 step 5
(`zstd --patch-from` deltas).

## 1. What an update downloaded

Measured with `tools/update-budget.sh 0.12.425 0.12.426` (a fake release
server, real asset sizes, the real programs of the three components that
changed: NIRUSCREENSAVER, NIRUFM, NIRUEDITVIEW, 9.7 MB of programs):

| | Downloaded |
|---|---|
| Before (installer 0.12.426) | 42.8 MB |
| After (this pipeline) | 0.94 MB |

Before, almost all of it was archives whose content had not changed:
`nirux-wallpapers.tar.xz` (26.8 MB), `nirux-integration.tar.xz` (7.1 MB) and
`nirux-sounds.tar.xz` (0.3 MB). The asset cache of 0.12.421 keeps archives by
checksum, but the release workflow packed them with the checkout's file times,
so every release had new bytes and the cache never hit. The changed programs
came whole (9.7 MB).

## 2. Download diet (phase 1)

- **Reproducible archives.** The release workflow packs with `--sort=name`,
  a fixed time, owner 0, GNU format, normalised modes and single-threaded
  `xz -6`: the same content gives the same bytes.
- **Previous bytes kept.** An archive whose extracted content equals the
  previous release's keeps that release's file. The first update after this
  change therefore already hits the cache of every host (their cache holds
  the previous release's bytes).
- **No second wallpaper.** `nirux-integration.tar.xz` carried a copy of the
  default wallpaper as the login picture fallback (7 MB of its 7.1 MB). The
  fallback now comes from `nirux-wallpapers.tar.xz`, which every update
  downloads anyway (`install_greeters`); an archive that still has
  `background.png` (an older release) is used as before.
- **Optional assets once, the music tar cached:** done in 0.12.421 (the
  target apply finds what staging put in the work directory; `*.tar` assets
  are cached by checksum). NIRUDEMO packs its music tar with file times
  (`tar --sort=name` without `--mtime`), so its checksum changes with every
  NIRUDEMO release; nirurel makes a delta of it against the previous tar,
  which the host has in its asset cache (section 3): 0.3.0 against 0.2.0 is
  3.6 MB instead of 27.6 MB (0.3.0 added songs). Adding a fixed `--mtime` to
  NIRUDEMO's release workflow would make an unchanged music tar free
  (recommended, not part of this change).
- **zstd copies.** Programs are published uncompressed; nirurel adds `P.zst`
  (2.2 to 2.7 times smaller). Old installers keep downloading `P`, which
  stays, so nothing changes for them. The xz archives stay xz: their content
  is PNG and OGG, which zstd does not shrink further, and keeping the names
  keeps every older installer working.

Goal "an update where 4 MB changed downloads under 20 MB": the measured update
changed 9.7 MB of programs and downloads 0.94 MB.

## 3. Deltas (phase 2 step 5)

**Naming.** Beside a program `P`, a release lists
`P.from-<sha256 of the old P>.zst`, made with
`zstd -19 --single-thread --patch-from=OLD`, in `SHA256SUMS` like any asset.
The base is named by its checksum, not its version, so a host picks a delta by
what it actually has.

**Who makes them.**

- Components and apps: `nirurel seal` (run by `nirurel tag` after the release
  workflow passed and the assets were verified, before mirror and prune), on
  the release machine. It downloads the release and the (up to) two older
  releases still on GitHub, makes `P.zst` and one delta per distinct older
  `P`, checks each by decompressing it, keeps a delta only when it is smaller
  than 90 % of `P.zst`, appends them to `SHA256SUMS` and uploads. Chosen over
  per-repo workflow steps because it needs no change and no Actions minutes
  in 45 repositories, and no token or secret on GitHub. It takes about 7 s
  for NIRUFM and 26 s for NIRUDEMO with its 27 MB music tar. Files it treats:
  ELF programs and uncompressed tar archives of at least 64 KiB. `P.zst` is
  published only when it is at most 90 % of `P` (not for the music).
- nirux itself: its release workflow makes `nirux.zst` and deltas of `nirux`
  and `CHANGELOG.md` against the two previous releases.
- A release the manifest already pins by its `SHA256SUMS` checksum (`sums=`)
  is never changed afterwards: nirurel only signs it.

**Client** (`release_fetch` in `src/30-fetch.sh`, used by `release_files`,
`release_optional_file` and `app_fetch_sums`). For a file that is not already
in a generation or in the asset cache:

1. For each `FILE.from-SHA.zst` the list names, look for a local file with
   checksum `SHA`: the asset cache, then `FILE` in the active generation
   (`bin/FILE` or `FILE`), then the other generations. With one, download the
   delta, check it against `SHA256SUMS`, `zstd -d --patch-from`, and check the
   result against `FILE`'s checksum.
2. Otherwise, or when anything in 1 fails: `FILE.zst`, checked the same way.
3. Otherwise the whole file, as before.

Nothing half-done is left in place (`OUT.part`, removed on failure), and the
caller still checks the final file against `SHA256SUMS`. A failed delta says
`the update delta for FILE did not apply; downloading the whole file`.
Without `zstd`, or with `NIRUX_DELTAS=0`, steps 1 and 2 are skipped. Because
the checksum list is signed (section 4) or pinned (apps), a delta is trusted
exactly as much as a full download.

**Measured** (real releases, `zstd -19`):

| App | Program | `P.zst` | Delta, adjacent releases | Delta, a one-line NIRUKIT fix |
|---|---|---|---|---|
| nirufm 0.7.0 to 0.8.0 | 3.18 MB | 1.32 MB | 264 KB | 140 KB |
| nirueditview 0.2.0 to 0.3.0 | 4.22 MB | 1.63 MB | 348 KB | 185 KB |
| nirusec 0.3.2 to 0.3.3 | 2.16 MB | 0.87 MB | 214 KB | 105 KB |
| nirugame 0.3.1 to 0.3.2 | 1.90 MB | 0.78 MB | 77 KB | 81 KB |
| nirutoday 0.1.1 to 0.2.0 | 1.83 MB | 0.78 MB | 185 KB | 72 KB |
| niruflow 1.0.0 to 1.1.0 | 4.41 MB | 1.88 MB | 337 KB | 94 KB |
| niruprodrive 0.2.0 | 1.57 MB | 0.66 MB | | 71 KB |
| niruwm 0.38.1 to 0.38.2 | 2.45 MB | 0.97 MB | 96 KB | |
| nirubar 0.34.3 to 0.35.0 | 5.92 MB | 2.17 MB | 376 KB | |
| nirulauncher 0.22.3 to 0.23.0 | 6.84 MB | 2.52 MB | 492 KB | |

The NIRUKIT fix column rebuilds each app at its release tag twice, as CI
builds it (musl, release, LTO, one codegen unit, stripped), against its
NIRUKIT tag and the same tag with `Rect::inset` clamped at zero. A small kit
change moves code in an LTO build, so a delta is 70 to 190 KB (mean
107 KB over these seven), not a few bytes. The builds are reproducible: the
unpatched builds have exactly the published sizes.

**"A NIRUKIT fix reaching every GUI app costs a host under 5 MB."** The
seven NIRUKIT apps today cost 0.75 MB together. All per-file GUI programs
(about 23: 15 core, 8 app extras) at the measured mean come to about 2.5 MB. The prebuilt-bundle apps (NIRUSYS, NIRUSETTINGS, NIRUSTORE, the
four games, NIRUX-REAPERTHEME: 0.6 to 1.2 MB each, 5.3 MB together) are
compressed tarballs, which deltas cannot shrink; they are the remaining part.
They reach the budget when their release workflows publish per-file assets
with `SHA256SUMS` (section 10 of `gui-generations.md`; the manifest line moves
from `bundle=` to `sums=` with `nirurel pin`, and `nirurel tag` then makes
their deltas with no nirux change).

## 4. Signatures (phase 1)

**Format.** minisign (Ed25519, prehashed with BLAKE2b-512) over
`SHA256SUMS`, published as `SHA256SUMS.minisig`. The trusted comment is
`timestamp:T<TAB>file:SHA256SUMS<TAB>release:REPO VERSION<TAB>hashed`; the
client requires the `release:` field to name the release it is installing, so
a signed list of one release cannot be served as another's (a rollback to an
old, vulnerable list).

**Signing: on the release machine only.** `nirurel` signs after it has
verified a release (CI passed, every asset matches `SHA256SUMS`): `nirurel
tag` through `seal`, `nirurel suite` for nirux. The secret key is
`~/.config/nirurel/minisign.key` on yggdrasil (`NIRUREL_SIGN_KEY` to move it),
mode 600, read from the file only: never in argv, the environment, a log or
on GitHub. It is unencrypted because signing runs unattended; the file mode
and the machine are its protection. `nirurel keygen` makes it (refuses to
overwrite, prints only the public key); `tag` and `suite` refuse to start
without it, and `suite` refuses when nirux does not embed the matching public
key. A compromised GitHub token can still publish files, but no host takes a
file whose checksum list is not signed by this key (once signatures are
required).

**Verification: in nirux.** `NIRUX_SIGN_KEY` in `src/30-fetch.sh` holds the
public key. `release_signature` runs once per checksum list, before the first
file of that release is downloaded (a release whose files are all on the
computer already costs no request; NIRUX's own release always downloads its
installer, so it is always checked before the target installer runs). A file
taken from a generation or the asset cache is bytes this computer verified
before; a forged list could at most point at an older copy, and a program
must still report the pinned version before it is activated. It tries the signature once, quietly (an
unsigned release must not cost minutes of retries), then checks it with
`minisign -V` or, when minisign is missing, with OpenSSL 3 (`pkeyutl -rawin`
for Ed25519, `dgst -blake2b512`): both the signature over the list and the
global signature over the trusted comment.

| Result | `warn` (this release) | `require` (later) |
|---|---|---|
| valid, names this release | go on | go on |
| missing | warning, go on | refused, nothing changed |
| invalid, another key, another release | refused | refused |
| no tool to check (no minisign, no OpenSSL 3) | warning, go on | refused |

`minisign` and `zstd` join the OS packages on Arch, Debian and Void (all three
package them under these names; Debian since bookworm). Apps with `sums=` need
no signature of their own: the signed nirux release pins their list.

**Rollout.**

1. The coordinator runs `nirurel keygen` on yggdrasil and puts the printed
   public key into `NIRUX_SIGN_KEY` (src/30-fetch.sh), then runs
   `nirurel seal --pinned --apply` so the releases the next suite pins are
   signed (and core programs get deltas).
2. Release N ships the key, `warn` and the new packages. Hosts updating *to* N
   are not checked yet (the running installer is N-1); from N on, every
   update is checked, and releases without a signature warn.
3. A later release, once every pinned release has been sealed and N is on
   every host, sets `NIRUX_SIGNATURES_DEFAULT=require`.

With an empty `NIRUX_SIGN_KEY` nothing is checked and no signature is asked
for, so this branch can be merged before the key exists.

## 5. Tests

- `tests/update-pipeline.sh` (CI): signatures valid, missing (warned and
  refused when required), invalid, another key, another release, no
  verifier, the OpenSSL verifier against minisign, checked once and only when
  something downloads, no key; deltas chosen from the active and an older
  generation, a bad delta and a changed delta falling back to the zstd copy,
  a bad zstd copy falling back to the whole file, no base, `NIRUX_DELTAS=0`,
  an app program, an archive in the asset cache as the base, the changelog;
  the login picture from the wallpaper archive.
- nirurel: key generation (mode, no overwrite), signing and verification
  (other release, other bytes, other key; the `minisign` tool accepts it),
  delta production (checked, against two bases, none against an identical
  base, a program that does not match its list is refused), `sums=` pins.
- `tools/update-budget.sh FROM TO` (network): section 1.
