# nirux-core: the update core in Rust

Status: implemented on branch `p6-core` (nirux, niruwm). Roadmap phase 6,
the first two bullets, automatic rollback and btrfs snapshots.

## 1. What it is

`nirux-core` is one small static program (Rust, musl) that does the part of
an update that has to be fast and exact:

- **fetch**: the checksum list of a release, its minisign signature (same
  key, same rules as the shell), then every file from the cheapest place:
  already in the work directory, in the content store, rebuilt from a zstd
  `--patch-from` delta against a file the store has, the zstd copy, or the
  whole file. All files of all components download in parallel (4 at a
  time, `NIRUX_JOBS`), retry like the shell (a fresh query per GitHub
  attempt, then the GitLab mirror) and resume a partial download.
- **store**: `$STATE/store/<sha256>`, one read-only file per distinct
  content. Generations are trees of hard links into it.
- **activate**: link a staged generation into the store, point the front
  links at it and swap `previous` and `current`, one rename each.
- **gc**: the generations `nirux gc` keeps (current, previous, running, the
  N newest), then the store files nothing links to any more.
- **session**: the login health check behind automatic rollback (section 5).
- **fleet**: `nirux fleet` (status, `--json`, update, setup, set, pending,
  top), the probes of all hosts in parallel threads, and the online rows
  `nirux sync` uses (`fleet rows`, `fleet self`). Same output, `--json` shape,
  fleet.toml, fleet-known and fleet-pending as the shell version.
- **peer-cache**: the peer cache server and client (docs/design/peer-cache.md).
- **status**: generations, store and disk use, session health, as text or
  JSON (`--json`) for NIRUSTORE.
- **keyboard**: `nirux keyboard`, the QMK/VIA keyboard lighting and its
  session watcher (section 9).
- **extras**: the logic of `nirux extras` (section 10): manifest rows,
  selection, installed versions, the pinned archives of vendor extras
  (fetched in parallel through the store), their installers and
  uninstallers, and the extras that left the suite.

The shell `nirux` keeps its command line, its messages and the distribution
glue (packages, PAM, greeters, system files, apps' integration). It calls
nirux-core when it is installed and speaks the protocol the script knows
(`nirux-core protocol`; 2 since `keyboard`, `fleet`, `peer-cache` and
`extras`), and otherwise does the same work itself, exactly as before.
`nirux keyboard`, `nirux fleet`, `nirux peer-cache`, the fleet-wide part of
`nirux sync` and `nirux extras` are the exceptions: they have no shell
version and stop with a clear message when the core is missing or too old.

### Why a crate in the nirux repository

`core/` in this repository, built by this repository's CI and shipped as the
release asset `nirux-core` beside `nirux`, instead of a new repository:

- The shell and the core change together. One tag, one `SHA256SUMS`, one
  signature cover both, so a host never runs a core with a shell that
  expects another protocol, and no manifest line or pin has to move.
- No new component in the manifest, no new release cadence, no extra Actions
  minutes or GitLab mirror project.
- The release workflow already makes `nirux.zst` and deltas of `nirux`; it
  makes them for `nirux-core` the same way.

### Why curl and the zstd tool, not Rust crates

Every NIRUX host already has curl (the installer needs it) and zstd (since
the update pipeline). Using them keeps TLS, CA certificates and proxy
settings exactly as the shell path has them, keeps the binary small (no TLS
stack, no zstd library) and makes deltas byte-compatible with what `nirurel
seal` makes by construction. minisign and SHA-256 are in the binary
(`minisign-verify`, `sha2`): no minisign or OpenSSL needed on the host.

## 2. How an update uses it

1. The running installer (any version) downloads the target's `nirux` and
   hands staging to it (`_stage 1`), as before.
2. The target installer fetches `nirux-core` from its own release
   (`release_optional_file`, checked against the signed list), checks that
   it runs here, and puts it into the new generation's `bin/`. From then on
   it uses that core.
3. `stage_prefetch` writes one plan (`REPO VERSION FILE...` per component)
   and runs one `nirux-core fetch --plan`: every component's files come at
   once. The per-component staging that follows finds them in place
   (`.nirux-core-files` in each download directory).
4. Apps with a pinned list (`sums=`) go through `nirux-core fetch --pin`.
5. `activate` calls `nirux-core activate`; `gc_generations` calls
   `nirux-core gc`.

So the first update from an installation without nirux-core already uses
the new core for everything after the target installer's own download.
Without curl, or with `NIRUX_CORE=off`, or when the core cannot run (exit
status 2, 3, 126, 127), the shell does each step itself.

## 3. The store

- A blob is named by its checksum and never written in place: created by a
  rename or a link, every write bit removed. Programs (ELF or `#!`) are
  0555, other files 0444. A generation file linked to it shares that.
- **Lookup is a stat**: `store/<sha>` exists or not. The shell looked
  through every generation and hashed each candidate (`local_release_file`,
  `local_file_with_sum`). The blob is still hashed before it is used (about
  1 GB/s with SHA-NI), so a copy on this computer is trusted exactly as much
  as a download, as before; a damaged blob is moved aside and fetched again.
- **Migration**: the first fetch or activation adopts every existing
  generation (current first, then previous, then the newest) and the asset
  cache. A file is linked to an existing blob, or becomes the blob itself
  (a link, no copy), so the current generation's files are never replaced.
  A file a running program executes is never replaced either (it would show
  as "(deleted)" in `nirux stale`). Each generation gets a `.nirux-store`
  stamp; later runs skip it.
- **Asset cache**: `cache/assets/<sha>` entries are links to blobs, so the
  shell fallback and older installers still find them; unused for 60 days,
  they go.
- **Partial downloads** live in `store/.partial/<sha>` and resume, also in
  the next update; they are removed after 14 days.
- **gc**: a blob with link count 1 is referenced by nothing and is removed.

## 4. JSON progress

`--json` prints one JSON object per line on standard output (human lines go
to standard error); `--progress FILE` or `NIRUX_PROGRESS=FILE` appends the
same lines to FILE while the shell keeps its output, so NIRUSTORE can run
`NIRUX_PROGRESS=... nirux update` and follow it.

```
{"event":"plan","releases":12,"files":61,"from_store":55,"downloads":6}
{"event":"progress","bytes":412331,"files_done":2,"files_total":6}
{"event":"file","repo":"nirubar","version":"0.38.0","file":"nirubar","source":"delta","bytes":376112}
{"event":"done","files":61,"from_store":55,"downloaded":6,"bytes":1903114,"seconds":2.315}
{"event":"error","message":"checksum mismatch for nirubar; current installation kept"}
```

`source` is `present`, `store`, `delta`, `zst` or `full`.
`nirux-core status --json` describes the generations, the store, disk use
and the session health.

## 5. Automatic rollback

NIRUWM's session script (0.32.0) runs `nirux-core session begin` early at
every login (not on a restart in place) and `nirux-core session ok` once
NIRUWM has run for `SESSION_OK_AFTER` seconds (30), or when the session ends
on purpose (quit or logout). State in `$STATE/session/`:

| File | Holds |
|---|---|
| `health` | the generation of the last login and its count of logins without `ok` |
| `good` | generations that had a healthy login |
| `bad` | versions rolled back from |
| `notice` | the message the next healthy login shows (notify-send), once |
| `log` | what was decided, and why |

When `begin` finds two logins in a row without `ok` on the current
generation, it goes back to the previous one, unless that one's version was
itself rolled back from, a nirux operation holds the lock, or
`NIRUX_AUTO_ROLLBACK=0`:

1. **The configuration first.** `nirux update` takes a snapshot of the
   configuration before it changes anything (`reason update`, `from`, `to`).
   The newest snapshot from the previous version to the current one is
   restored (`nirux restore ID --yes`, which takes a safety snapshot
   first). Without such a snapshot, and with different versions, nothing is
   rolled back: the programs would run with a configuration migrated for the
   newer release. The notice says so.
2. **Then the programs**: `nirux rollback` (with `NIRUX_AUTO=1`, so nothing
   asks for a password). If it fails, the restore is undone.
3. The version rolled back from goes into `bad`: the nightly update skips
   it (both the running and the target installer check), `nirux update` in
   a terminal installs it on request.
4. The session script sees that its own generation changed and starts again
   from the restored generation's script.

The niruwm change is listed in its CHANGELOG (0.41.0): two calls and one
background timer in `session/niruwm-session`, all skipped without
nirux-core. Either side works without the other.

## 6. btrfs snapshots before package changes

On a root file system niruboot made (btrfs, `@snapshots` mounted at
`/.snapshots`, no snapper configuration for `/`), `nirux` takes a read-only
snapshot of `/` once per run before it installs, removes or upgrades
distribution packages (`install_packages`, `retire_packages`, the sidplayfp
AUR build, Tailscale, `nirux update-shutdown`), and the nightly root script
before its system upgrade. The newest three `/.snapshots/nirux-*` are kept.
Anywhere else it does nothing. A failed snapshot warns and the package change
goes on. `NIRUX_SYSTEM_SNAPSHOT=0` turns it off.

## 7. Tests

- `core/tests/core.rs` (cargo test, a local HTTP server, no network):
  download, JSON events, store links and modes, reuse with only the list
  fetched, retries, a transfer cut in the middle resumed with a range
  request, wrong bytes, missing and optional names, a pin that does not
  match, a damaged blob, a delta against the store and a damaged delta,
  four components in parallel, signatures (valid, another release, another
  list, missing, required), activation, front links, gc of generations and
  blobs, status, and the rollback after two failed logins (with and without
  the update's snapshot, no rollback back to a version rolled back from).
- `tests/update-pipeline.sh`, `tests/asset-cache.sh`,
  `tests/app-generations.sh` and `tests/integration.sh` run twice in CI: with the shell, and with
  `NIRUX_CORE` set to the built core. The signature, delta, cache and app
  generation cases are the same for both.
- `tests/fleet.sh`, `tests/peer-cache.sh` and the fleet-wide part of
  `tests/sync.sh` need `NIRUX_CORE` (they skip without it): the shell's
  command line on fake hosts (an ssh shim), with the core doing the work.
  Rust unit tests cover the parsers, the table and JSON, the peer cache's
  address rules and requests, and a loopback server and client.
- `tests/auto-rollback.sh`: the real `nirux` script and the core, two
  crashed logins, a configuration migrated by the update restored with the
  programs.
- `tests/fetch-retry.sh` is shell only: it replaces the shell's `fetch`
  function, which the core does not use. The core's retries are tested in
  Rust.
- `tests/core-upgrade.sh CORE [STATE]`: a copy of a real installed state directory
  in a temporary HOME, adopted into the store; every file of every
  generation keeps its bytes, and disk use is measured.
- `tests/system-snapshot.sh`: the btrfs rules with fake `findmnt` and
  `btrfs`.
- `tests/keyboard.sh [CORE]`: `nirux keyboard` end to end through the shell
  wrapper and the core, with fake keyboards (a pseudo-terminal per
  `/dev/hidrawN` and a responder that answers like QMK), fake sysfs, proc,
  udev, xprop, pactl and dbus-monitor. The parsers (descriptor, TOML, JSON,
  D-Bus) and the colour and look rules are Rust tests in
  `core/src/keyboard/`.

## 8. Measurements (othala, 2026-12-07)

- **Binary**: `nirux-core` static (musl, x86_64): 820 KB, 357 KB as
  `nirux-core.zst`.
- **A typical update** (0.12.430 to 0.12.431: six components changed, nine
  programs), measured with `tools/update-budget.sh` against a fake server:

  | Run | Downloaded | Requests | Time, no latency | Time, 0.3 s per request |
  |---|---|---|---|---|
  | Installer before the update pipeline | 55.93 MB | 51 | 1.1 s | 16.5 s |
  | Shell with the update pipeline | 2.42 MB | 47 | 1.3 s | 16.5 s |
  | Shell with nirux-core | 2.42 MB | 47 | 0.8 s | 5.9 s |

  The bytes were already small with the shell's deltas; the core saves the
  waiting, since the round trips of the 23 components run four at a time.
- **Disk** (a copy of othala's real `~/.local/share/nirux`, 8 generations
  from 0.12.418 to 0.12.431 and the asset cache):

  | | Shell layout | Content store |
  |---|---|---|
  | Everything | 805 MB | 426 MB |
  | gc keeping current and previous (with the asset cache) | 432 MB | 341 MB |

  The adoption took 3.3 s (release build) and changed no file's bytes. The
  roadmap's estimate of about 70 MB assumed that most programs stay the same
  between releases; on othala two neighbouring releases differ in most
  programs, so two generations share less.

## 9. nirux keyboard

Until 0.13.1 `nirux keyboard` was a Python program inside the shell script
(about 2300 lines, run with `python3 -I -`). It is now `nirux-core
keyboard` (`core/src/keyboard/`): the same subcommands, options, text and
JSON output, exit codes, state files (`keyboard-saved.json`,
`keyboard-off`, the watcher's lock and state in the runtime directory) and
VIA packets. The shell keeps the udev rule and its probe helper, the hook
that pokes the watcher after an update, and a wrapper that execs the core
with `NIRUX_KB_SELF` (the script the watcher restarts into after an
update), `NIRUX_KB_VERSION` and `NIRUX_KB_RULE`. Before the old program
was removed, both ran the same 78 commands on the same fake keyboards and
configurations: the output, exit codes, the 1236 packets sent and the
keyboards' state were identical, and so was the watcher's log over the
whole end-to-end test.

The only new dependency is `libc` (system call bindings, already in the
build through `sha2`). Measured on othala:

| | Python | nirux-core |
|---|---|---|
| `nirux keyboard status` (shell included) | 53 ms | 12 ms |
| the program alone | about 43 ms | 0.4 ms |
| the watcher's memory (RSS) | 19.5 MB | 1.0 MB |
| `nirux-core` binary | 820 KB (357 KB zst) | 1156 KB (505 KB zst) |

The shell itself takes about 10 ms to read the script; the watcher wakes up
as before (every two seconds while a keyboard is connected, otherwise on
events).

Idle off (`idle_off_minutes`, 5 by default) needs to know when the last
input was and whether the display is off. `core/src/keyboard/xidle.rs` is
a small X11 client of its own on the local socket of `$DISPLAY` (the setup
with the MIT-MAGIC-COOKIE-1 from the Xauthority file, then three
extensions), so the core still needs no X library: XInput 2 raw key,
button, motion and touch events on the root window (niruidle's clock: a
program cannot reset it, and grabs do not hide it), the MIT-SCREEN-SAVER
idle time (input before the clock started, and the clock without XInput 2)
and DPMS. While the keyboard is dark the socket is in the watcher's poll,
so the first input lights it again in about 20 ms; while it is lit, input
events are read at most once a second. Every request has a one second
deadline; a lost connection leaves the keyboard lit. The connection exists
only while a keyboard is connected and the setting is not 0. Under Xvfb a
thousand mouse movements and ten seconds of idling each cost
less than one 10 ms clock tick. `nirux-core keyboard greeter` (greeter.rs)
runs the same clock at the login screen: NIRULOGIN starts it from the copy
`/usr/local/libexec/nirux-core` that the shell installs with NIRULOGIN, and
it only lowers the brightness in RAM and gives it back.

## 10. nirux extras

`nirux-core extras [--state DIR] [--manifest FILE] [--selected FILE]
[--sudo-path DIRS] COMMAND` holds what `src/32-extras.sh` did in awk and
shell: the rows of the manifest (`table`, `row`, `class`, `classify`), the
selection file (`select`, `unselect`, sorted like `LC_ALL=C sort -u`), the
installed version (the active generation's `apps/NAME` for an app, else the
last field of the first line of `NAME --version`), `list`, `pending`, and
the vendor work: `install`, `update`, `uninstall [--purge]` and `retire`.
Output, messages and exit status are the shell's (a failure prints
`nirux: MESSAGE` and exits 1, like `die`); the state files are the same.

**Boundary.** The shell keeps what needs the shell or the distribution:

- the sudo shim for vendor installers (`extras_sudo_shim`): it needs the
  password NIRUX may hold in a shell variable, so the shell makes one shim
  directory per command and passes its PATH prefix as `--sudo-path`;
- apps in program generations: selecting the apps an app needs
  (`app_spec_builtin`) and `apps_rebuild`; `uninstall --apps-only`
  validates the arguments, unselects the apps and names them, the shell
  rebuilds the generation, then `uninstall` runs the vendor uninstallers
  (and an app's own uninstaller with `--purge`);
- the safety snapshot before an update that installs (`pending` tells),
  `studio_tune` and `studio_defaults` after it;
- `extras_selected`, a one-line read of the selection file that the REAPER
  steps of `nirux update` also use.

The installers run as before: `bash ./install.sh` in the unpacked tree,
with the shim and `~/.local/bin` first on PATH and `NIRUX_ASSUME_YES=1`
when standard input is not a terminal. Work directories are
`$TMPDIR/nirux-extra.XXXXXX` (0700) and are removed on every path.

**Downloads.** A vendor extra comes from GitHub's source archive of its tag
or, on x86_64 with glibc and a `bundle=` pin, from its prebuilt bundle
(the glibc floor in its `MANIFEST`, `NIRUX_EXTRAS_FROM_SOURCE=1`,
`NIRUX_EXTRAS_ARCH`; every fallback to the source as before). Both are
checked against the SHA-256 the signed manifest pins, so no signature is
fetched for them under any `NIRUX_SIGNATURES` policy: GitHub makes the
source archives, which therefore carry none (nirusid and reaper-suite are
built from source, nirudictate and niruprodrive install from their source,
the nirux-audio bundle is pinned the same way). The archive goes through
the content store: a partial download resumes, a verified archive is
unpacked straight from its blob, and one the store still has (until the
next `gc`) costs one checksum instead of a download.

`install` and `update` first fetch every archive they will need (the
first choice of each: bundle or source) on `NIRUX_JOBS` workers, then run
the installers one after the other, in the order and with the messages of
the shell (the "Downloading" line is printed where the shell printed it).
A failed or mismatching download is reported when its extra's turn comes,
so the extras before it are installed exactly as they were. A fallback to
the source after a failing bundle is fetched at that point.

**Measurements** (othala, 2026-12-08; 8 vendor extras with 1 MB source
archives and trivial installers on a local HTTP server, median of 5 runs, 3
with latency; the installer of 0.13.1 against this branch, both through the
same curl):

| `nirux extras update` | Shell (0.13.1) | nirux-core |
|---|---|---|
| nothing to do | 0.104 s | 0.021 s |
| all 8 changed, no latency | 0.452 s | 0.126 s |
| all 8 changed, 0.3 s per request | 2.865 s | 0.725 s |

The binary grows from 820,008 to 901,992 bytes (357 KB to 390 KB as
`nirux-core.zst`) for the extras logic; no crate was added.

**Tests.** Rust unit tests in `core/src/extras.rs` (manifest parsing on
the real manifest, selection, versions, work directories, arguments) and
`extras_fetch_together_then_install_in_order` in `core/tests/core.rs`;
`tests/extras-core.sh` runs `nirux extras` end to end against a local HTTP
server (install, list, update unchanged and changed, failures, uninstall,
retire); `tests/extras-prebuilt.sh`, `tests/integration.sh` and
`tests/snapshot.sh` use a fake `curl` (`tests/fake-release.sh`). Without
`NIRUX_CORE` they skip the extras cases (and check the message that
`nirux extras` needs the core).
