# GUI apps in the generation model (roadmap phase 2, step 4)

Status: design, implemented on branch `gen-model`. Step 5 (zstd
`--patch-from` deltas) is not part of this step; the last section shows where
it plugs in.

## 1. Today: two installation paths

### Core components: program generations

`manifest` lists `schema 1`, `suite X` and one `NAME VERSION` line per core
component. An update stages a complete generation in a work directory:

- `stage_components` (run by the *target* installer through the `_stage 1`
  handoff) downloads each component's release assets, checks them against the
  release's `SHA256SUMS`, and installs them into `generation/bin/`. A program
  already present, byte for byte, in an older generation is copied from there
  instead of downloaded (`local_release_file`).
- Every staged program must answer `--version` with the pinned version before
  anything is activated.
- `activate` moves the work directory to `generations/RELEASE-ID`, points
  constant front links `$BIN/PROG -> $STATE/current/bin/PROG` at it, and
  swaps the single `current` link (and `previous`) atomically.
- `rollback` swaps `current` and `previous` and drops front links whose
  program the restored generation lacks (`sync_front_links`).
- Desktop entries and icons of core GUI apps (nirufm, nirueditview, niruterm,
  niruclip, niruwallpaper, nirudisplay, niruthemeselector) are copied from the
  release into `/usr/share/applications` and `/usr/share/icons` with
  `write_system`/`write_binary` (owner marker or checksum sidecar). Their
  `Exec=` points at the front link, so they stay valid across a rollback.

### Extras: per-app installers

`src/32-extras.sh` holds a hard-coded table
`NAME REPO VERSION SOURCE_SHA256 [BUNDLE_SHA256]` (23 rows). `nirux extras
install|update` either downloads the prebuilt bundle
`REPO-VERSION-x86_64-linux.tar.gz` and runs its `install.sh --prebuilt`, or
downloads the pinned source tag and runs its `install.sh` (which downloads a
release binary or builds with cargo). The result is plain files in
`~/.local/bin` and `~/.local/share`, outside any generation: no atomic
switch, no rollback, and `nirux update` does not move them (a separate
`nirux extras update` does; fleet, the nightly update and update-shutdown all
run it after `nirux update`).

## 2. What the extras' installers do on a host (survey of all 24 repos)

| Extra | Release artifact | Programs | Side effects beyond the binary |
|---|---|---|---|
| nirunote | per-file + SHA256SUMS (musl) | nirunote | desktop, svg icon; optional Swedish hunspell download |
| nirupres | per-file + SHA256SUMS (musl) | nirupres | desktop (Exec, TryExec), svg, shared-mime XML `nirupres.xml` |
| nplay | per-file + SHA256SUMS (musl) | nplay | generated Terminal=true desktop (no icon); `~/.config/nplay/config.ini` from `config.example.ini` only if missing (mode 600); packages: mpv (sudo) |
| niruamp | per-file + SHA256SUMS (musl) | niruamp | desktop and svg from the *source tree* (not release assets); needs NPLAY |
| niruflow | per-file + SHA256SUMS (musl) | niruflow | desktop (`Exec=niruflow desktop`), svg; the binary itself manages its optional timer unit |
| nirusec | per-file + SHA256SUMS (musl) | nirusec | desktop, svg; **root**: `/usr/local/libexec/nirusec-helper` (same binary, 0755), `/usr/share/polkit-1/actions/se.nirucon.nirusec.policy`; packages: ufw, pkexec/polkit |
| nirugame | per-file + SHA256SUMS (musl) | nirugame | desktop, svg |
| niruremote | per-file + SHA256SUMS (musl) | niruremote | **root**: `/usr/local/bin/niruremote` (default `--system`, so an SSH peer finds it without `~/.local/bin` on PATH) |
| docker-stacks | per-file + SHA256SUMS (musl) | docker-stacks | none |
| nirutoday | per-file + SHA256SUMS (musl) | nirutoday | desktop, svg |
| nirusys, nirustore | bundle tar.gz + .sha256 (glibc 2.36) | one each | desktop, svg |
| nirusettings | bundle | nirusettings | desktop, svg, `schema/*.toml` into `~/.local/share/nirusettings/schema` |
| nirux-thegame, -ii, -iii, -iv | bundle | one each | desktop, svg |
| nirux-reapertheme | bundle | nirux-reapertheme | if REAPER is configured: `nirux-reapertheme install --theme current` (writes into the REAPER folder) |
| nirudictate | gnu tar.gz + `SHA256SUMS-VER` (glibc 2.35) | nirudictate, `~/.local/lib/nirudictate/nirudictate-baseline` | desktop, svg, XDG autostart, starts its daemon |
| niruprodrive | per-file (musl) | niruprodrive | downloads Proton's Drive CLI (about 100 MB, SHA-512 pinned) into `~/.local/lib`; XDG autostart; starts a transient user service |
| nirusid | source only | nirusid | links the system libsidplayfp, built with cargo; `xdg-mime default` for SID types once |
| nirux-audio | bundle (38 MB) | script + nirumasterlab(+host) | 25 plugins into `~/.clap`, `~/.vst3`, `~/.lv2`; files into the REAPER folder; optional packages with sudo |
| reaper-suite | source only (Python) | wrapper script | installs REAPER, SWS, ReaPack and system tuning with sudo |

No installer writes udev rules, sudoers files, groups or keys.d drop-ins.
No installer creates a systemd unit (niruflow's and reaper-suite's timers
are created by the programs themselves, and stay theirs).

## 3. Two classes in the manifest

The pins of all 23 extras move into `manifest`. Each line keeps
`NAME VERSION` first, so every existing reader (`manifest_version`, the
manual generator, `nirux status`) works unchanged, and adds a class and
`key=value` fields:

```
nirunote 1.0.0 app repo=nirunote sums=<sha256 of the release's SHA256SUMS> source=<sha256 of the tag archive>
nirusys 0.1.2 app repo=nirusys bundle=<sha256 of REPO-VER-x86_64-linux.tar.gz> source=<sha256>
nirudictate 0.4.0 vendor repo=nirudictate source=<sha256>
nirux-audio 0.15.0 vendor repo=nirux-audio source=<sha256> bundle=<sha256>
```

- Two fields (`NAME VERSION`): a core component, always staged, exactly as
  before.
- `app`: a program that lives in a generation. It is staged only when the
  user selected it (`~/.local/share/nirux/extras-selected` stays the
  selection, so existing choices carry over). `sums=` pins the release's
  checksum list itself, and through it every per-file asset; `bundle=` pins a
  prebuilt bundle. Exactly one of the two. `source=` pins the source archive,
  used only for files a release does not publish (NIRUAMP's desktop entry and
  icon) and for `extras uninstall --purge`.
- `vendor`: an extra whose installation cannot live in a generation. It is
  still installed by its own `install.sh` from the pinned source (and, for
  nirux-audio, its pinned prebuilt bundle) as today. Five extras: nirusid
  (links a system library), reaper-suite (installs REAPER and tunes the
  system), nirux-audio (DAW plugin folders and the REAPER folder), nirudictate
  (glibc bundle with a different checksum file, starts a daemon) and
  niruprodrive (downloads a 100 MB third-party CLI). Each can become an `app`
  once its release publishes per-file assets (section 10).

`schema` stays 1. A running installer of an older release reads only
`schema`, `suite` and the required core names before it hands over to the
target installer (`_stage 1`, `_apply 2`), so the new lines never reach old
code. `manifest_components` (core staging) now skips lines with a third field.

The hard-coded `extras_table` in `src/32-extras.sh` is removed. It is now
derived from the manifest the running `nirux` belongs to (the active
generation's copy, or the checkout's `manifest`), in the same row format, so
`nirux extras list`, the nightly "extras waiting" check, the snapshot list and
the studio tuning keep working.

## 4. What an app looks like in a generation

```
generations/RELEASE-ID/
  bin/nirusys                                 program (front link $BIN/nirusys)
  share/applications/nirusys.desktop          Exec rewritten to $BIN/nirusys
  share/icons/hicolor/scalable/apps/nirusys.svg
  share/mime/packages/nirupres.xml            (nirupres)
  share/nirusettings/schema/*.toml            (nirusettings)
  root/nirusec/...                            files a root step installs
  apps/nirusys                                "nirusys 0.1.2 bundle=<sha>": what this generation holds
```

The integration facts per app (which files, of which kind) are a small
table in `src/32-extras.sh` (`app_spec`), the same way `stage_component_assets`
names the assets of core components. A release may ship a `nirux-app` file
(same line format, as a per-file asset listed in `SHA256SUMS` or at the top
of a bundle) whose file lines take precedence, so the facts can move into the
app repositories without another nirux change. `pkg` and `needs` stay in the
nirux table: they decide what is selected and provisioned before anything is
downloaded.

```
bin nirusec                       program, verified with --version
desktop nirusec.desktop           user desktop entry, Exec/TryExec -> $BIN
icon nirusec.svg                  hicolor icon (svg: scalable, png: 256x256)
mime nirupres.xml                 shared-mime package
data schema nirusettings/schema   a data directory linked as one directory
config config.example.ini nplay/config.ini   copied once if missing (0600)
root nirusec /usr/local/libexec/nirusec-helper 755
root se.nirucon.nirusec.policy /usr/share/polkit-1/actions/se.nirucon.nirusec.policy 644
pkg debian ufw pkexec             runtime packages, per distribution
needs nplay                       another app that must be selected too
gendesktop NPLAY true             a generated entry (Name, Terminal)
srcfile assets/niruamp.desktop    taken from the pinned source archive
post reapertheme                  a fixed nirux hook after activation
```

Every app is staged like a core component: downloaded or reused, checked,
`--version` must report the pin (the last field of the first line; the games
print `NIRUX II 0.2.1`), and only then is the generation activated.

## 5. Side effects: generation-relative or a global step

**Generation-relative (no root, atomic with `current`).** Desktop entries,
icons, MIME packages and data directories are files in the generation. The
user's XDG directories get one stable link per file, like the front links in
`$BIN`:

```
~/.local/share/applications/nirusys.desktop -> ~/.local/share/nirux/current/share/applications/nirusys.desktop
~/.local/share/icons/hicolor/scalable/apps/nirusys.svg -> .../current/share/icons/...
~/.local/share/nirusettings/schema -> .../current/share/nirusettings/schema
```

Switching `current` (activate or rollback) therefore switches every app's
binary, entry, icon and data at once. A link whose target the new `current`
lacks (an app that was unselected, or a rollback to a generation without it)
is removed by `sync_share_links`, which runs on activate, rollback and
`nirux doctor --fix`. Only links that point into `$STATE/current/share/` are
ever touched; a user's own file of the same name is never replaced.
`update-desktop-database` and `update-mime-database` run afterwards when they
exist (best effort).

**Global (root) side effects: an idempotent nirux step.** Files outside the
user's home (nirusec's helper and polkit action, `/usr/local/bin/niruremote`)
are copied from the generation by `apps_root_sync`, which reconciles the
system with the *current* generation: install what it declares (only when
the bytes differ, so a no-op needs no sudo), and remove what NIRUX installed
for an app the current generation no longer has. Ownership is the checksum
sidecar that `write_binary` already uses, so a file NIRUX did not write is
backed up first and put back on removal. It runs before activation in an
update (so a failed sudo leaves the old generation active), after a rollback,
and in the nightly update through the existing `as_root` deferral (it becomes
a pending system change, like every other root step).

**Packages.** `pkg` lines of the selected apps join the OS package
provisioning step of the update (missing ones only; the nightly update
defers them through `auto_want_packages` as for core packages).

**Config.** `config` copies a default only when the user has none, at apply
time; it is never part of a generation and never removed, like today's
installers.

**Hooks.** `post` names a fixed nirux function (not a command from the
release) that runs after activation when the app's version changed:
nirux-reapertheme refreshes the REAPER theme if REAPER is configured.

Not carried over on purpose: update-time cleanup of the Python 0.x
installs (every host is past them; their 1.x installers already did it),
NIRUSEC's `--check --quiet` cache warm-up (the window writes it on first
start), and NIRUNOTE's optional dictionary download (the app looks for
system dictionaries; documented in the manual).

## 6. Commands

- `nirux update` stages the selected apps of the target release into the new
  generation together with the core components. The separate `nirux extras
  update` is no longer needed for apps; it still exists (fleet, the nightly
  update and older callers run it) and updates vendor extras, then makes sure
  the active generation holds exactly the selected apps.
- `nirux extras install NAME` selects the app and builds a new generation of
  the *installed* release: the current generation is copied (hard links,
  generations are never written in place), the app is staged in, and it is
  activated. `nirux rollback` then removes it again.
- `nirux extras uninstall NAME` unselects it and activates a generation
  without it. `--purge` then runs the app's own `uninstall.sh --purge` from
  the pinned source for its data, as before.
- `nirux extras list` shows class `app`/`vendor`, pin, installed version (for
  apps: the version in the active generation) and selection.
- `nirux status` and `nirux doctor` list the apps of the active generation
  and check that every front and share link resolves.
- `nirux uninstall` removes app front links, share links and root files with
  the core ones.

## 7. Migration of existing hosts

An old host has each selected extra as plain files: `~/.local/bin/NAME`,
`~/.local/share/applications/NAME.desktop`, an icon, maybe root files.

1. The running old installer (0.12.4xx) downloads the new release and hands
   over to the new target installer (`_stage 1`, `_apply 2`); nothing in the
   old code reads the new manifest lines.
2. The target stages the selected apps into the new generation. Before the
   first activation that brings an app into generations, `apps_adopt_legacy`
   moves that app's legacy plain files (only regular files with the app's own
   names, never symlinks or files of another app) into
   `$STATE/legacy-apps/NAME/` and records where they came from. The links take
   their places. Root files NIRUX did not write are backed up by
   `write_binary` as usual (`.nirux-backup`).
3. `nirux extras update`, which old fleet code and the old nightly script run
   right after `nirux update`, is now the new code (the front link points at
   the new generation's `nirux`), so it does not run a vendor installer for an
   app.

**Rollback to a pre-migration generation.** `nirux rollback` is always run by
the active (new) `nirux`. A generation without an `apps/` directory predates
the migration; restoring it puts the saved legacy files of every app it does
not hold back in place (and the root backups come back through
`apps_root_sync`). The old `nirux` that becomes active then sees exactly the
host it left, and its `extras update` works as before. Updating forward
again migrates again. A downgrade with `nirux update --release OLD` hands the
apply to the old target; the running new installer restores the legacy files
afterwards in the same way.

## 8. nirurel

`nirurel pin REPO [VERSION] --apply` keeps its interface. It finds `REPO` in
the manifest (`repo=` field, or the name for core lines):

- core line: unchanged (binary and `SHA256SUMS` assets must exist).
- `app ... sums=`: requires `SHA256SUMS`, pins its SHA-256 and the source
  archive's.
- `app ... bundle=` or a vendor line with `bundle=`: requires the bundle and
  its published checksum, verifies the file against it (as today) and pins
  it, plus the source.
- vendor line: pins the source archive.

The extras heredoc is no longer read when it is absent. `pins()` reads all
manifest lines. Tests cover parsing and rewriting each line kind.

## 9. Download size

Unchanged app versions cost nothing: a staged app is copied from the newest
generation that holds the same pin. A changed app costs:

- per-file apps (musl, uncompressed, like core components): 1 to 11 MB
  (nirunote 5.0, nplay 10.8, niruamp 6.0, niruflow 4.4, nirusec 2.2,
  nirugame 1.9, nirutoday 1.8, docker-stacks 1.7, niruremote 1.1 MB);
- bundle apps: the compressed bundle, 0.6 to 1.2 MB.

Today's path downloads the same binary (the per-file extras' installers
fetch it themselves) plus the source archive; bundles are the same size. So
step 4 does not increase traffic and removes the source download from every
app update. A NIRUKIT change that touches every GUI app is today about
40 MB per host with all extras selected; step 5 brings that down.

## 10. How step 5 (zstd deltas) fits

Implemented as sketched here, see `update-pipeline.md` (nirurel makes the
deltas of components and apps after CI; the client also finds a base in the
asset cache and falls back to `P.zst`, then `P`).

Deltas are per file and against the active generation, which now holds
every app program. A release adds, beside each program asset `P`, a delta
`P.from-<sha256 of the old P>.zst` (made with `zstd --patch-from=OLD`) for
the previous one or two releases, listed in `SHA256SUMS` like any asset.
`release_files` (core) and the app stager then try, before a full download:
find the old `P` in a generation by checksum, fetch the matching delta,
`zstd -d --patch-from`, and verify the result against `SHA256SUMS`. Because
`sums=` pins the checksum list, a delta is trusted exactly as much as a full
file. Bundle apps move to per-file assets (with a `nirux-app` descriptor)
in their release workflow; the manifest line changes from `bundle=` to
`sums=` through `nirurel pin`, with no nirux change.
