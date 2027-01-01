# Keeping NIRUX up to date

How to update NIRUX, undo an update, protect and restore your configuration, and
keep several machines in step.

## How an update works

NIRUX installs a *generation*: every core program at the versions pinned in the
release's `manifest`, downloaded as release assets and checked against their
SHA-256 sums before anything changes.

| Path | What it is |
|---|---|
| `~/.local/share/nirux/generations/` | The installed generations, one directory per release |
| `~/.local/share/nirux/current` | Link to the active generation |
| `~/.local/share/nirux/previous` | Link to the generation `nirux rollback` returns to |
| `~/.local/share/nirux/current/manual` | This manual, as shipped with the active release |
| `~/.local/share/nirux/store/` | The content store: every program file once, named by its SHA-256 |
| `~/.local/bin/` | Links to the programs of the active generation |

A failed download, a checksum mismatch or a rejected configuration stops the update
and keeps the current installation. Your settings are kept: an update only adds new
keys with their defaults.

**Vendor extras come along.** From 0.15.61 `nirux update` also brings the selected
vendor extras (NIRUX AUDIO, reaper-suite and the others you chose) to the versions
the release pins, so one command updates everything; a failed extras round does not
undo the update and says to run `nirux extras update`. The nightly update leaves
them (their installers may need sudo) and says what to run. `NIRUX_UPDATE_EXTRAS=0`
skips the step.

**Services restart cleanly.** From 0.15.61 the session services an update restarts
(the bar, NIRUNANOK2 and the others) start without the update's open files and with
the session's own environment. An older update could leave NIRUNANOK2 holding the
wallpaper lock, so that changing the wallpaper said "another wallpaper operation is
running"; NIRUX now notices that, takes a new lock and starts NIRUNANOK2 again.

**Small downloads.** An update downloads only what changed. A program already in a
generation is copied from there; an archive (wallpapers, sounds, the NIRUDEMO music)
whose content did not change is taken from the cache in
`~/.local/share/nirux/cache/assets/`. A program that changed usually comes as a
*delta*: the release lists `PROGRAM.from-SHA.zst`, made with `zstd --patch-from`
against the version you have, and NIRUX rebuilds the new program from your old one.
The result must match the release's checksum; if it does not, or the delta is
missing, NIRUX downloads the compressed copy (`PROGRAM.zst`) or the whole program
instead. A typical update with three changed programs costs about 1 MB instead of
43 MB.

**Signed releases.** Every release's `SHA256SUMS` is signed with minisign
(Ed25519) when it is published, and NIRUX carries the public key. Before it
downloads anything from a release, NIRUX checks `SHA256SUMS.minisig` with
`minisign` (or OpenSSL 3 when minisign is missing; `nirux update` installs
`minisign` and `zstd` with the other OS packages). An invalid signature, a
signature by another key, or one made for another release stops the update and
keeps the current installation. Since 0.13.0 a release without a signature is
refused as well (`niruwm 0.38.2 is not signed (no SHA256SUMS.minisig); current
installation kept`); `NIRUX_SIGNATURES=warn` accepts it with a warning instead.

**The update core.** From 0.13.0 on, every release carries `nirux-core`, a
small static program in the generation's `bin/` that does the heavy part of an
update for `nirux`: it downloads the files of all components at once (four at a
time, `NIRUX_JOBS`), resumes a download that broke off, applies the deltas,
checks every checksum and signature with the same key and rules, and switches
the generation. `nirux` keeps its commands and does the rest (OS packages, the
configuration, the session). Without `nirux-core`, or with `NIRUX_CORE=off`,
`nirux` does everything itself as before, so the first update from an older
NIRUX works the usual way and brings the core along.

**A missing core.** The installer of NIRUX 0.13.2 left `nirux-core` out of the
generation (the download was not made executable), so `nirux keyboard`,
`nirux fleet` and `nirux extras` stopped with "needs nirux-core". From 0.13.3
on, the update installs it, and whenever the active generation has no working
core, the first command that needs it fetches the core of that same release,
checks it exactly as an update does (the signed `SHA256SUMS`, then the file's
checksum) and adds it to the generation; a check that fails changes nothing.
Its message says what was checked: "signature and checksum checked" only
when the signature was verified; under `NIRUX_SIGNATURES=warn` an unsigned
release (or one no tool here can verify) says "checksum checked" and why the
signature was not. `NIRUX_CORE_HEAL=0` turns this off.

**The content store.** With the core, every program file is kept once in
`~/.local/share/nirux/store/`, named by its SHA-256, and each generation
links to it. A program that did not change between two generations takes no
extra space, and a delta finds its base there with one look. The first update
moves the installed generations into the store without changing a byte.
Store files are read-only; `nirux gc` removes the ones no generation uses.
`nirux-core status` shows the generations, the store and the disk they take;
`nirux-core store verify` checks every file against its name.

## Update

```sh
nirux update                     # the newest release
nirux update --release 0.12.245  # a specific release
nirux update --no-packages       # do not install missing OS packages
nirux status                     # what is installed and active
```

The bar's update indicator (the `niruxupdate` module) tells you when a newer core
release exists; `updates` counts the system packages that can be upgraded.
The extra [NIRUSTORE](12-extras.md#nirustore-updates-and-app-store) shows all of
it in one window (`nirustore --updates`) and runs the same commands for you.

**What's new.** After an update that installs a new NIRUX version, the first
graphical login shows one notice, *NIRUX X.Y.Z: what's new*, with the highlights
of every release since the version you had (at most six lines). *Open the manual*
opens this manual. The notice is shown once; `nirux whats-new` prints it again.

**Apps follow upstream.** Helium, LocalSend and OpenCode are not distribution
packages. `nirux update` installs each app's newest stable upstream release when
that release publishes a SHA-256 for its archive (the GitHub release digest; for
OpenCode 2, the sha512 of the npm package `@opencode/cli-linux-x64`, the same
binary opencode.ai serves). The archive is verified before it is unpacked, the
program is started once to check its version, and only then is it switched in. The
upstream answer is cached for an hour. The versions pinned in NIRUX are the
minimum: if the lookup, the checksum or the download fails, the installed version
is kept, and nothing is ever installed below the pin. Prereleases are never used.
An app that is open while it is updated keeps running from its old version: the
old files stay until nothing runs from them, and a later update removes them
(NIRUX 0.12.301 and later; before, they were removed at once, so a long-running
Helium could no longer start its camera helper and Teams showed no camera).
The update says `Keeping helium-... while it runs`, and a notice asks you to
restart the app; close all its windows and open it again to use the new version.
`nirux update --apps pinned` (or `NIRUX_APPS=pinned`) keeps the pins; `nirux
status` lists each app's installed and newest version.

A Helium that NIRUX did not install, such as a distribution package on your
`PATH`, is used as it is: `nirux update` says `Using the existing Helium at ...`
and never updates or overwrites it. Set `NIRUX_SYSTEM_BROWSER=none` to ignore
such a Helium, so NIRUX installs and manages its own in `~/.local` beside it.
The NIRUX tests set it, so they give the same result on a computer with Helium
installed.

Such a Helium does not get NIRUX's flags (hardware video with VA-API, Vulkan on
a verified graphics card), launcher or desktop entry, so it can behave
differently than on your other NIRUX computers. Since NIRUX 0.15.89 `nirux
update` and `nirux doctor` warn about it, name the package that owns it and its
package source (Debian's `helium-bin` from pkg.helium.computer, an Arch
`[helium]` repository, a Void repository file) and say how to switch. NIRUX
removes nothing itself: remove the package (`sudo apt remove helium-bin`) and its
package source, then run `nirux update --browser helium`; or keep it and run
`NIRUX_SYSTEM_BROWSER=none nirux update --browser helium` to put the NIRUX
Helium in front of it. Once NIRUX manages its own Helium, a Helium on `PATH` no
longer takes its place, also in the nightly update, which runs without the
session's `PATH`.

**No logout after an update.** When `nirux update` runs inside a NIRU session, it
restarts NIRUWM in place (`niructl restart-wm`): the window manager, the bars and the
session helpers whose program changed (notifications, idle daemon, clipboard and
gesture daemons, NIRUSHARE, the display and night-light watchers) are replaced, and
every window keeps its screen, workspace, layout, floating state and focus. A locked
screen stays locked: the restart waits until you unlock. An update over SSH, from a
rollout or from the nightly update is loaded by the session itself (next section).

A session that is still running NIRUWM 0.22.x or older cannot restart in place. The
update then restarts the bar only and says so: log out and back in once, and from then
on updates apply without logging out. `nirux status` says when the running WM is
still the old generation, and whether `niructl restart-wm` can activate it.

### The desktop reloads by itself after an update

An update that runs without the session's display (`nirux update` over SSH, the
pending rollout, `nirux fleet update`, the nightly update) cannot restart the
running NIRUWM itself. It leaves a note instead
(`~/.local/share/nirux/reload-pending`), and the session reloads at a safe moment:
by default a few seconds after you next unlock the screen. It is the same restart in
place as above, so every window, workspace and layout stays, and a notification
says *NIRUX updated to 0.15.44: desktop reloaded*. It happens once: the note is
taken before the restart, and a note older than the running session (you logged in
again since) is simply removed.

It never interrupts you. It waits while the screen is locked, a fullscreen window is
shown, the desktop is in a mode other than the default or evening one (meeting, also
the automatic one, focus, strict, studio, presenting, game), studio mode or a
presentation keeps the screen awake, REAPER runs (recording or not) or NIRUCLIP or
OBS records, and tries again at the next unlock. When the restart fails, the
notification says so and names the fix: `niructl restart-wm`, or log out and back in.

When it happens is set in `~/.config/nirux/update.toml`, or in NIRUSETTINGS under
System > Updates:

```toml
[update]
auto_reload = "unlock"         # unlock (default), idle or off
auto_reload_idle_minutes = 10  # with idle: minutes without input, 1 to 240
```

| `auto_reload` | The waiting update is loaded |
|---|---|
| `unlock` | a few seconds after the next unlock |
| `idle` | after the next unlock, or after `auto_reload_idle_minutes` without keyboard or mouse input while the screen is unlocked (a playing video counts as activity) |
| `off` | never by itself; `niructl restart-wm` loads it when it suits you |

A change of the setting takes effect at the next unlock. `niructl auto-reload status`
shows the setting, what is waiting and why it waits:

```text
auto_reload: unlock (/home/you/.config/nirux/update.toml)
waiting: NIRUX 0.15.44 installed 12 min ago
now: would wait (the desktop is in meeting mode)
last: NIRUX 0.15.43 2 h ago: ok
```

This came with NIRUWM 0.52 (NIRUX 0.15.44). The first update to it is loaded the
same way: an older NIRUWM runs `niructl tip --auto` after each unlock, and the new
niructl applies the waiting reload there.

## Teams and Microsoft 365 in Helium

Helium blocks third-party cookies and pop-ups. Teams, Outlook and the other
Microsoft 365 web apps renew their sign-in in a hidden frame from
`login.microsoftonline.com`; when that is blocked they show a "sign in again"
banner, and its button opens a pop-up that is blocked too, so nothing happens.

```sh
nirux browser-m365 on       # allow Microsoft 365 sign-in in Helium
nirux browser-m365 status
nirux browser-m365 off
```

`on` installs a managed policy (`/etc/chromium/policies/managed/nirux-m365.json`,
sudo) that lets only Microsoft's sign-in and Microsoft 365 sites keep their
cookies and open pop-ups, keeps the storage of Teams and Outlook in one piece,
and lets Teams use the microphone, camera and notifications without asking
every time. Every other site keeps Helium's defaults. Quit Helium once, every
window, so it reads the policy; `helium://policy` lists it. The choice is kept
across updates.

## Hardware video in Helium

Video in Helium, and the video in Teams calls, is decoded by the graphics card
instead of the processor when the card can do it. `nirux install` and `nirux
update` set it up for the managed Helium:

1. Find the graphics card that drives the display. On a computer with two
   cards (a laptop with Intel and NVIDIA, a desktop with an idle Intel chip and
   an AMD card) this is the one the screen is connected to, else the integrated
   one.
2. Install the video driver and the tools to check it, through the normal
   package step (sudo):

   | Distribution | AMD | Intel | Always |
   |---|---|---|---|
   | Debian | `mesa-va-drivers` | `intel-media-va-driver` | `vainfo`, `vulkan-tools`, `mesa-vulkan-drivers` |
   | Arch | `mesa`, `vulkan-radeon` | `intel-media-driver`, `vulkan-intel` | `libva-utils`, `vulkan-tools`, `vulkan-mesa-implicit-layers` |
   | Void | `mesa-vaapi`, `mesa-vulkan-radeon` | `intel-media-driver`, `mesa-vulkan-intel` | `libva-utils`, `Vulkan-Tools`, `mesa-vulkan-overlay-layer` |

3. Check the card: `vainfo` must list decoding (H264, VP9, AV1 or HEVC) on its
   render node, and Vulkan must see the same card. Only then does Helium get
   the flags `--use-angle=vulkan` and
   `--enable-features=Vulkan,VulkanFromANGLE,DefaultANGLEVulkan,VaapiIgnoreDriverChecks`.
   On a computer with two cards NIRUX also keeps the video decoder and Vulkan on
   the chosen card.

The nightly update never turns it on by itself: the first time happens when
you run `nirux update` or `nirux doctor --fix`, so a change in how Helium draws
is something you see and can try straight away. Once it is on, the nightly
update keeps it current, and turns it off if the check stops passing.

Restart Helium after an update that turns it on. A video in a format the card
cannot decode still plays: Helium decodes it in software, as before. Hardware
video encoding is not turned on; it failed in tests.

`~/.local/bin/helium` is a small NIRUX launcher. It reads
the flags from `~/.local/share/nirux/helium-flags` and starts Helium with them
in front of your own arguments, so a flag you give yourself wins. When the card
the flags were made for is gone (an unplugged external GPU), Helium starts
without them. A Helium that NIRUX did not install is not changed.

**The setting** lives in `~/.config/nirux/browser.toml`. It is a NIRUX file, not
part of `config.toml`, because NIRUWM and NIRUBAR refuse keys they do not know:

```toml
[browser]
# auto: AMD and Intel on, NVIDIA off (the default, also without this file)
# on:   NVIDIA too (needs the proprietary driver and nvidia-vaapi-driver;
#       experimental, Chromium does not support it)
# off:  never; Helium starts as upstream ships it
hardware_video = "auto"
```

Run `nirux update` after a change. The open-source nouveau driver and the old
`radeon` kernel driver are not supported.

**Check it** with `nirux doctor`:

```text
hardware video: GPU AMD 0x150e (amdgpu, 0000:c4:00.0, /dev/dri/renderD128), setting auto
hardware video: VA-API ok, decodes H264 HEVC VP9 AV1; Vulkan sees the GPU
hardware video: Helium flags enabled (--use-angle=vulkan --enable-features=Vulkan,VulkanFromANGLE,DefaultANGLEVulkan,VaapiIgnoreDriverChecks)
```

When it is off, doctor says why (no supported card, NVIDIA, a package missing,
no decoding on the card). When only packages are missing, `nirux doctor --fix`
installs them and turns it on. In Helium, `chrome://gpu` shows *Video Decode:
Hardware accelerated* and, under *Video Acceleration Information*, the formats;
`chrome://media-internals` names `VaapiVideoDecoder` for a playing video.

The nightly update installs these packages too. It asks for them in the
nightly run, and installs them when the list of packages it may install (written
by `nirux update`) names them, so the first `nirux update` after 0.12.271 adds
them to that list.

## Netflix and other protected video in Helium

Netflix, Disney+, Max, Prime Video, Spotify on the web and other services that
protect their video need Google's Widevine module. Helium does not include it,
so NIRUX adds it: `nirux update` downloads the module from Google, checks it
against the checksum Mozilla publishes for Firefox, and points Helium at it.
Helium itself is not changed, and it works for a Helium NIRUX did not install
too. It is on by default.

```sh
nirux widevine            # is it on, and which version
nirux widevine off        # remove it; nirux update leaves it off
nirux widevine on         # download it now and turn it back on
```

Quit Helium (every window) and start it again after it is installed. A newer
module comes with the next `nirux update` or the nightly update; the previous
one is kept until then, because a running Helium may still use it.

- The module lives in `~/.local/share/nirux/widevine/VERSION`, and Helium finds
  it through `~/.config/net.imput.helium/WidevineCdm/latest-component-updated-widevine-cdm`.
- If that file names another module that exists (one you set up yourself),
  NIRUX leaves it alone, and `nirux doctor` says so.
- On Linux, Netflix and most services play at most 720p in a browser, the same
  as in Chrome. That is the services' limit, not Helium's.
- Google does not allow the module to be passed on, so every computer downloads
  its own copy, and no NIRUX release contains it.
- When Helium ships its own Widevine support, NIRUX will stop adding it.

`nirux doctor` shows `widevine: 4.10.3050.0 on, Netflix and other protected
video play in Helium`, or offers to install it (`nirux doctor --fix`).

## Update everything, then power off or restart

```sh
nirux update-shutdown            # system packages, NIRUX, extras, then power off
nirux update-reboot              # ... then restart
nirux update-reboot --dry-run    # print the plan, change nothing
nirux update-reboot --no-power   # run the updates, keep the machine running
```

These run in a terminal so the sudo and package prompts stay visible. They update
the distribution (`apt-get full-upgrade`, `pacman -Syu` or `xbps-install -Suy`),
then run `nirux update` (which brings the selected apps), then `nirux extras update`
when extras are selected (vendor extras), and
only power off or restart when every step succeeded. They never force a shutdown.
`--yes` skips the final confirmation. The same actions are in NIRU Actions and Quick
Settings (*Update and restart*, *Update and shut down*), and `niructl update-reboot`
or `niructl update-shutdown` opens them in a terminal.

Not included: AUR helpers, Flatpak, Snap, Docker images and firmware. The log is
`~/.local/state/nirux/update-power.log`.

## Programs that need a restart: nirux stale

An update installs new versions, but a program that already runs keeps the
version it started with. Usually that is fine; sometimes it is not, as when an
old Helium could no longer start its camera in Teams. `nirux stale` names what
still runs an old version:

```sh
nirux stale            # the list, and what to do for each
nirux stale --json     # the same for NIRUBAR's restart module
nirux stale restart    # restart what can restart in place, and say what needs you
```

NIRUWM and NIRUBAR restart in place (your windows stay). Session helpers such
as NIRUIDLE need you to log out and in once; apps (Helium, LocalSend,
OpenCode) need all their windows closed and opened again. The lock screen that
is up is never counted: the next lock starts the new version. NIRUBAR's
`restart` module shows `↻` and the name in the bar while something waits;
click it to run `nirux stale restart`.

## Undo an update: rollback

```sh
nirux rollback
```

This switches `current` back to the previous generation (and back again if you run
it twice). Log out and in afterwards. A rollback restores **programs only**: not OS
packages, not PAM configuration and not your configuration files. For those, use a
snapshot.

Old generations are removed after every update. Kept are the current one, the
previous one, any generation a running program still uses, and the five newest:

```sh
nirux gc --dry-run      # what would be removed
nirux gc --keep 3       # keep the three newest (plus current and previous)
```

### Automatic rollback

When the new programs cannot start your session, NIRUX goes back by itself.
NIRUWM's session counts every login; a session that runs for 30 seconds (or
ends normally) counts as healthy. After **two logins in a row** on a new
generation that never got that far, the third login switches to the previous
generation, restores the configuration snapshot that the update took before it
changed anything (after a safety snapshot of what is there now), and starts
the old programs. A notice at that login says what happened (it stays
until you close it; **What happened…** opens this section), and
`~/.local/share/nirux/session/log` keeps the details.

It never goes back without that snapshot: programs from before an update must
not run with a configuration it migrated. Then it only leaves a notice, and
`nirux rollback` with `nirux restore` is up to you. The nightly update does not
install the release it went back from again; a `nirux update` you run yourself
does. Set `NIRUX_AUTO_ROLLBACK=0` in the session's environment to turn it off.

## Configuration snapshots

Every `nirux update` first saves your suite configuration; so do
`nirux extras update` (when it installs something) and `nirux reset-config`.

```sh
nirux snapshot --note "before trying a new theme"   # save one now
nirux snapshot list                                   # what is there
nirux restore latest --dry-run                        # what a restore would change
nirux restore 20261109-153000-0.12.243-to-0.12.244    # restore one, after y/N
```

Snapshots are in `~/.local/state/nirux/snapshots/<time>-<from>-to-<to>.tar.gz`; the
newest three are kept. Each has a `MANIFEST` with the time, the reason, the NIRUX
version and every file with its size and SHA-256.

A snapshot holds `~/.config/niruwm` (themes and display profiles included),
`niruui`, `nirubar`, `nirulauncher`, `nirunotify`, `nirulock`, `niruscreensaver`,
`niruclip`, `nirushot`, `niruwallpaper`, `nirudisplay`, `niruthemeselector`,
`nirux`, `niru` (quotes and keys), `NIRU` and the extras' config directories,
`picom.conf`, `kitty/kitty.conf`, `fish/config.fish`, the registered keys in
`~/.local/share/niru/keys.d` and the launcher favourites. It leaves out
`~/.config/nirushare` (it holds an upload token), anything that looks like a token,
password or key, files over 16 MiB, caches, other state and your music.

`nirux restore` lists each file it would bring back, with added and removed lines,
and keeps files that are newer than the snapshot. After you answer `y` it first takes
a safety snapshot, so a restore can itself be undone. It then tells you what to
reload: most changes need `niructl reload`; lock settings apply at the next lock.

`~/.config/nirux/snapshots.toml`:

```toml
[snapshots]
keep = 3          # how many snapshots to keep
strict = false    # true: an update stops when its snapshot fails
```

A failed snapshot (a full disk, for example) only warns, unless `strict = true` or
`NIRUX_SNAPSHOT_STRICT=1`.

### System snapshots on btrfs

On a computer installed with NIRUBOOT on btrfs (root on `@`, snapshots in the
`@snapshots` subvolume at `/.snapshots`), NIRUX takes a read-only snapshot of
`/` before it installs, upgrades or removes OS packages:
`/.snapshots/nirux-<time>-<reason>`. It takes one per run, keeps the newest
three of its own and never touches other snapshots. Elsewhere (ext4, btrfs
without `@snapshots`, or a system where snapper manages snapshots) it does
nothing. A snapshot that fails only warns. `NIRUX_SYSTEM_SNAPSHOT=0` turns it
off. To go back, boot a snapshot from GRUB or roll `@` back by hand; NIRUX does
not do that for you.

## Backup and moving to a new computer

`nirux backup` keeps encrypted copies of your settings, keys and mail settings in a folder that
Nextcloud carries off the computer. A computer takes part only when you switch it
on; nothing is copied before that.

```sh
nirux backup setup                 # once per computer: key, then on
nirux backup                       # on or off, the last copy, the copies kept
nirux backup now                   # a copy now (paused while studio mode is on; --anyway runs it)
nirux backup list                  # the copies of every computer
nirux backup restore niruxwork --to ~/old-files   # unpack the newest copy
nirux backup off                   # this computer takes no more copies
nirux migrate from niruxwork       # a new computer takes the old one's settings
```

**A copy** is one file, `~/Nextcloud/Backup/nirux/<computer>/<computer>-<date>-<time>.tar.zst.age`:
your settings (or your whole home directory) as tar, compressed with zstd and encrypted with
[age](https://age-encryption.org). The two newest copies of each computer are kept.
It is written as a `.part` file that Nextcloud does not upload, and renamed when it
is complete. The nightly update makes it while you are away (the screen locked or
the computer idle at night), at the lowest processor and disk priority, when one is
due: weekly by default.

**What is kept** (`what = "settings"`, the default): what makes the computer
yours, not your data. That is `~/.config`, `~/.local/bin`, Thunderbird (its
settings and local folders, not its copy of IMAP mail: the server keeps that),
your keys (`~/.ssh`, `~/.gnupg`, the keyring, `~/.password-store`), NIRUX and the
NIRU apps (`~/.local/share/nirux` and `~/.local/share/niru*`), your own launcher
entries, and the shell and X files in your home (`.bashrc`, `.profile`,
`.xinitrc`, `.gitconfig` and the like). Documents, pictures, projects, fonts and
other data are not copied: keep them in Nextcloud.

Even inside those folders some things are left out: caches, browsers and chat
apps (Helium, Chromium, Firefox, Discord, Signal: they sync or need a new login),
downloaded programs, models and game assets (RetroArch's assets, databases,
shaders and cores; its settings and playlists are kept), log files, backup files
(`*.bak`, `*.bak-*`, `*.old`, `*.orig`, `*~` and the like, files or folders), and
every file larger than 1 GB. Files you cannot read (owned by root, for example) are
counted and skipped.

**More or less.** `include = [ "Pictures", "Games/Saves" ]` adds paths;
`exclude = [ ".config/retroarch" ]` leaves more out. `what = "home"` copies the whole
home directory instead, except Nextcloud, caches, games and launchers (Steam,
Proton, Lutris, Heroic, Bottles, Wine), `~/Music`, `~/Videos`, `~/Movies`,
`~/Downloads`, Docker and ISO images.

**The key.** `nirux backup setup` on the first computer creates a key and asks for a
passphrase. The secret key is saved in `~/Nextcloud/Vault/nirux-backup-key.age`,
encrypted with that passphrase, and the public key next to it (`.pub`). The other
computers find both through Nextcloud and only need the public key to write a copy.
The passphrase is asked only to restore or to move. Keep it safe: without it no copy
can be opened.

`~/.config/nirux/backup.toml` (written by `nirux backup setup`):

```toml
[backup]
enabled = true                 # false: this computer takes no copies
every = "weekly"               # or "daily"
keep = 2                       # copies kept for this computer
destination = "~/Nextcloud/Backup/nirux"
key = "~/Nextcloud/Vault/nirux-backup-key.age"
recipient = "age1..."          # the public key
what = "settings"              # or "home": the whole home directory
max_file_mb = 1024             # larger files are left out
exclude = [ ]                  # more paths to leave out, relative to your home
include = [ "Games/Saves" ]    # more paths to keep, even inside a left-out folder
```

**Restore** unpacks a copy into a new directory (`~/nirux-restore-...` unless you
give `--to`) and never changes your home directory: copy back what you need.

**Moving to a new computer.** Install it (niruboot and NIRUX), sign in to Nextcloud
and let it sync `Backup` and `Vault`, then run `nirux migrate from OLD-COMPUTER`.
It unpacks the old computer's newest copy, shows how many files it brings and how
many would replace a file here (`--dry-run` lists them and stops), and copies them
into your home after a `y`. Before that it takes a configuration snapshot, and every
file it replaces is kept in `~/.local/state/nirux/migrate-<time>/`. It never copies
the old computer's display settings (`displays.toml`), sound state, backup choice or
NIRUX installation state: the new computer keeps its own. It then offers to install
the extras the old computer had, and lists what is left: log out and in once, sign
in to Nextcloud, Teams and the browser again, and link Signal from your phone. If
your login password on the new computer differs from the old one, the keyring asks
for the old password once; change it to the new one in Passwords and Keys.

## Several machines: fleet

```sh
nirux fleet setup            # once: SSH key login from this machine to the others
nirux fleet                  # status of every NIRUX machine
nirux fleet status --json    # the same, machine-readable
nirux fleet update othala    # update named hosts, one at a time
nirux fleet update --behind  # every host older than the latest release
nirux fleet update --all     # every online host
```

The machines are the Linux peers on your Tailscale network that have
`~/.local/bin/nirux`. The table shows each host's NIRUX version, whether it is
behind, whether a **relogin** is needed (the running WM or bar is not from the active
generation), whether the screen is locked, the distribution, the uptime and the time
of the last update. Offline hosts show the version they had when last seen.

The **HEALTH** column says `ok`, or lists what needs a look:

| Shown | Meaning |
|---|---|
| `disk 93%` | The home file system is at least 90% full, or has less than 5 GiB free |
| `2 failed units` | Failed systemd units, system and user (`systemctl --failed`, `systemctl --user --failed`). Not checked on runit (Void) |
| `1 stale session` | Another graphical session of yours on seat0 beside the one that runs NIRUWM, usually left over from an earlier login. `loginctl list-sessions` shows it |
| `lock: no PAM file` | `/etc/pam.d/nirulock` is missing, so the lock screen cannot check a password. `nirux update` writes it again |
| `lock: niruidle not running` | The session has no idle locker: neither `niruidle` nor the idle task of `niru-sessiond` runs (unless `START_IDLE=0` in `~/.config/niruwm/session.conf`) |
| `lock: nirulock missing` | No `nirulock` in the active generation |

`--json` has the same under `health` for each online host. `NIRUX_FLEET_DISK_WARN`
changes the disk threshold (percent).

For each online host `--json` (also `nirux fleet --json`) adds `session_seconds`
(how long the running NIRUWM has run), `session_ok_seconds_ago` (when a login on the
active generation last came up healthy, from the session-ok record in
`~/.local/share/nirux/session/good`; `null` when there is none), `lan` (an opaque name
for the host's local network: hosts with the same name share a LAN; it is a hash,
not an address) and `playing` (what NPLAY plays, `null` when nothing plays).
`nirurel rollout`, NIRUSTORE's fleet view and the kitchen panel read them.

`nirux fleet update` runs `nirux update` (apps included), and `nirux extras update`
where extras are selected, over `ssh -t`, so each host's sudo prompt appears in your terminal. It never
logs anyone out or locks a session.

`nirux fleet setup` creates `~/.ssh/id_ed25519` if you have none, runs `ssh-copy-id`
to each host without access (it asks for that host's password once) and checks the
key login. It does not change Tailscale, sshd or PAM.

Without Tailscale, or to choose the hosts, use `~/.config/nirux/fleet.toml`:

```toml
[fleet]
hosts = ["othala", "niruxwork"]   # replaces Tailscale discovery
exclude = ["proxmox"]             # never listed
```

`NIRUX_FLEET_TIMEOUT` sets the SSH connect timeout in seconds (default 5).

### Download once: the peer cache

```sh
nirux peer-cache serve                        # on the machine that has the update (30 minutes)
NIRUX_MIRROR=peer:othala nirux update         # on the others
```

A machine that is up to date can hand the release files it already has to the
other NIRUX machines on your tailnet, so an update is downloaded from GitHub once
and the rest comes over the local network. `nirux peer-cache serve` listens only on
this machine's Tailscale address (port 47833, `--port` changes it), read-only, and
gives out only release files: the programs of its installed generations and the
asset cache, each only by its SHA-256. It stops after `--for SECONDS` (default 1800).
The server is part of nirux-core, so it needs nothing else. The NIRUX programs and
apps come from the peer; extras are still downloaded from GitHub.

The peer is only a transport, never trusted for content. The checksum list and its
signature still come from the release, and a file from the peer is used only when its
checksum is the one that signed list names. When the peer is offline, does not have a
file or sends something else, that file comes from GitHub (and the GitLab mirror after
that) as usual; a peer that failed is not asked again in the same run.
`nirurel rollout` starts the server and sets `NIRUX_MIRROR=peer:HOST` itself for hosts
on the same LAN.

### The fleet, live: nirux fleet top

```sh
nirux fleet top                 # refreshes every 5 seconds; q quits
nirux fleet top --interval 10
nirux fleet top --once          # one table, for scripts or a quick look
```

Every NIRUX machine on one screen: state, version (`behind` when older than
the latest release), the 1-minute load with a small graph of the last 20 rounds
(load per core), memory and disk in use, whether the screen is locked, and
what waits for a restart (`nirux stale` on that machine; NIRUX 0.12.302 and
later). It uses the same SSH access as the rest of `nirux fleet` and asks
GitHub for the latest release once, not every round.

### One setting on every machine

```sh
nirux fleet set idle.screensaver_timeout 5          # every NIRUX machine
nirux fleet set idle.lock_after_screensaver 5 othala void
nirux fleet set screensaver.scene ascii              # the screensaver's own file
nirux fleet set lock.layout ascii-cava               # the lock screen (lock.toml)
nirux fleet pending                                  # what waits for an offline machine
nirux fleet pending clear [HOST]
```

`nirux fleet set KEY VALUE` changes one setting on this machine and every other
NIRUX machine, or only on the hosts you name. A key like `idle.screensaver_timeout`
goes to `~/.config/niruwm/config.toml` through `niructl config set` on each host:
comments are kept, the file must still load, and a key NIRUWM does not know is
refused there with the reason. The running session reloads at once, also over SSH.
A key that starts with `screensaver.` goes to `~/.config/niruui/screensaver.toml`
through `niruscreensaver --set`. A key that starts with `lock.` is a top-level key
of `~/.config/niruui/lock.toml` (`lock.layout`, `lock.visual`, `lock.show_hostname`):
it is replaced or added above the first `[table]`, and when NIRULOCK then complains
about the file, the old file comes back and the host reports the reason.

A machine that is offline gets the setting later. It is kept in
`~/.local/share/nirux/fleet-pending` on this machine and sent when this machine
next runs a `nirux fleet` command, logs in or wakes from sleep while the other one
is online (the login and wake-up delivery is logged to
`~/.local/share/nirux/fleet-pending.log`). A newer value for the same key replaces
the waiting one. `nirux fleet status` says when something is waiting.

The value is read as TOML when it can be (`5`, `true`, `["a", "b"]`) and as text
otherwise, so `nirux fleet set theme niru-nord` needs no quotes. On one machine,
`niructl config set KEY VALUE` does the same, and `niructl config get KEY` shows
the current value.

### Put machines to sleep: nirux sleep

```sh
nirux sleep                  # list the online NIRUX machines, pick, confirm once
nirux sleep void3 othala     # these machines, without the list
nirux sleep --idle           # every machine that is free
nirux sleep --dry-run        # show the list and what would happen; suspend nothing
nirux sleep othala --force   # also when it is busy
```

`nirux sleep` suspends your other NIRUX machines from the command line. It
looks for the Linux peers that are online on your Tailscale network (or the
`[fleet] hosts` of `fleet.toml`; `exclude` is honoured), asks each of them over
SSH in parallel (3 second connect timeout, `NIRUX_SLEEP_TIMEOUT` changes it) and
shows those that have NIRUX:

```text
#  host       distro     NIRUX    state
1  othala     debian 13  0.15.42  busy: cargo running
2  void3      void       0.15.42  free (idle 2 h)
3  niruxwork  debian 13  0.15.42  free (idle 25 min)
Put which to sleep? Numbers or names, a = all free, Enter for none: a
Put void3, niruxwork to sleep now? [y/N] y
void3: going to sleep (suspend)
niruxwork: going to sleep (suspend)
Waiting up to 30 s for them to leave Tailscale...
niruxwork: asleep (left Tailscale after 6 s)
void3: asleep (left Tailscale after 8 s)
```

This machine is never listed, nor phones or machines without NIRUX;
`--verbose` also names the machines without NIRUX or without SSH access, and
notes the SSH sessions open on each machine. An open SSH session never makes a
machine busy: you decide. Pick
by number (`1 3`, `1-3`), by name, or `a` for every free machine. There is one
question for all of them; `--yes` skips it, and it is needed when standard input
is not a terminal. After the suspend, `nirux sleep` watches each machine leave
Tailscale for up to 30 seconds and reports it per machine; a machine Tailscale
still lists but that no longer answers SSH counts as asleep too.

Each machine decides for itself. It runs `nirux sleep --here`, which checks
whether it is busy and refuses with the reason when it is:

| Busy when | Shown |
|---|---|
| Someone used the keyboard or mouse of the NIRU session in the last 10 minutes | `in use (input 3 min ago)` |
| REAPER runs, or an application plays audio (a running PipeWire output stream) | `REAPER running`, `audio playing (Helium)` |
| cargo, rustc or nirurel runs | `cargo running` |
| A NIRUX update runs, or a package manager (pacman, apt, dpkg, xbps) runs or holds its lock | `NIRUX update running`, `package manager running (apt)` |
| A program blocks sleep (a logind or elogind inhibitor in block mode) | `Backup blocks sleep: Copying` |

`--force` puts a busy machine to sleep anyway, except when a program blocks
sleep: NIRUX never ignores an inhibitor. The machine checks again just before
it suspends, so one that became busy in the meantime still says no.

The machine suspends itself two seconds after the SSH session has returned:
`systemctl suspend` on systemd (Arch, Debian), `loginctl suspend` on Void
(elogind). It is always a plain suspend and never hibernates, also where
sleep that saves to disk is on (`nirux hibernate on`, chapter 10: that changes
what closing the lid does, not a plain suspend). The session locks
before it sleeps, as always. Each request is logged in
`~/.local/share/nirux/sleep.log` on that machine.

Suspending without a password needs a polkit rule that `nirux update` installs
with sudo, in the same file as the power menu's rule
(`/etc/polkit-1/rules.d/49-nirux-power.rules`): your account may suspend from
another session such as SSH. Nothing else: no hibernate, power-off or reboot
over SSH, and no ignoring inhibitors. A machine whose NIRUX
is too old shows *needs a newer NIRUX*, and one where the rule is missing shows
*not allowed yet: run nirux update with sudo there*. `nirux sleep` came with
NIRUX 0.15.42: every machine needs one `nirux update` with sudo on 0.15.42 or
newer (the step that installs the rule) before it can be put to sleep.
`nirux uninstall` removes the rule with the rest.

There is no wake-up over the network: start a sleeping machine with its power
button, keyboard or lid. Nothing is put to sleep automatically.

### Wake machines: nirux wake

```sh
nirux wake othala            # wake it, wait until it answers (up to 120 s)
nirux wake urdr --timeout 60 # wait at most 60 s
nirux wake --list            # the machines that can be woken
nirux wake --setup           # on this machine: Wake-on-LAN on, and add it to the list
```

`nirux wake` is the counterpart of `nirux sleep` (NIRUX 0.15.92). A machine
that sleeps or is off hears only a Wake-on-LAN magic packet on its own wired
LAN, so the packet comes from a machine that is always on there: the relay,
`nifelheim` (`NIRUX_WAKE_RELAY` names another). `nirux wake HOST` asks the relay
over SSH to send it (`ssh nifelheim wake HOST`, which looks the MAC address up
in the relay's `/etc/wake-hosts`), then waits for HOST to answer on SSH, with a
progress line every 15 seconds, and says how long it took. A machine that
answers already is left alone ("othala is awake already"). It works from any
NIRUX machine that reaches the relay, at home or away over Tailscale, and from a
control host.

A machine that is not in the relay's list is not woken, and one line says why:
a laptop on WiFi only, a machine without Wake-on-LAN set up, or one that is not
on the home LAN. `niruxwork` is never woken (it is woken by hand). When the
machine does not answer in time, check its BIOS settings below or press its
power button.

To make a machine wakeable, run `nirux wake --setup` on it once, while it is
awake (it asks for the password). It finds the wired network card (not WiFi,
bridges or VPNs; a card with a cable first), turns on Wake-on-LAN for magic
packets (`ethtool -s CARD wol g`), keeps it on after every restart with a udev
rule (`/etc/udev/rules.d/71-nirux-wake-on-lan.rules`, the same on systemd and
runit), and adds the machine's name and MAC address to the relay's
`/etc/wake-hosts` (root's file there: `sudo` on the relay asks for its password,
or reads the fleet's sudo file through standard input when this machine has
one). It needs `ethtool`. Then set this once in the BIOS or UEFI setup:

- Wake on LAN (also called "Power on by PCI-E" or "Resume by LAN"): on;
- ErP, EuP or deep sleep (S5 deep sleep): off, or the card has no power while the machine is off.

`nirux uninstall` removes the udev rule; the line in the relay's list stays.

### Steer the fleet from a machine without NIRUX: control host

`nirux sleep` and `nirux fleet` also run on a machine that is not a NIRUX desktop,
such as a home server that steers the others. `nirux control install` puts only
what they need there: the `nirux` script and the static `nirux-core` of one NIRUX
release, checked like an update checks them (the release's signed `SHA256SUMS`,
then each file's checksum). No desktop programs, no packages, no system change, no
sudo and nothing that starts by itself.

```sh
curl -fsSLO https://github.com/nirucon/nirux/releases/latest/download/nirux
sh nirux control install     # the release of this nirux, into ~/.local
nirux control status         # the installed version
nirux control update         # the latest release, when it is newer
nirux control remove         # take it away again
```

The files go to `~/.local/share/nirux-control/vVERSION/`, with
`~/.local/bin/nirux` and `~/.local/bin/nirux-core` pointing at the current one;
the version before it stays for one update. `nirux control update --auto` asks
GitHub at most every six hours and is quiet when nothing changed, for a timer or a
rollout script on that machine. `nirux control install --from FOLDER` installs a
local build (a folder with `nirux`, `nirux-core` and their `SHA256SUMS`), checked by
checksum only; the next `nirux control update` replaces it with the signed release.

On a control host `nirux sleep` lists the NIRUX machines as on a desktop (the
control host itself is never listed), and `nirux fleet` works the same. Every other
command says it needs the NIRUX desktop. The other machines see no NIRUX on a
control host: their `nirux sleep` never offers to put it to sleep, and its own
`nirux sleep --here` always answers *blocked*. `nirux control install` refuses on a
NIRUX desktop, which has these commands already, and never replaces a
`~/.local/bin/nirux` it did not put there. Control hosts came with NIRUX 0.15.44.

## Share settings between machines: sync

```sh
nirux sync status                  # what differs from every fleet host
nirux sync status othala --files   # one host, every differing file
nirux sync push othala quotes      # copy this machine's quotes to othala
nirux sync push --all theme lock   # ... to every online host
nirux sync pull othala sid         # copy othala's SID tunes here
nirux sync items                   # the items and their paths
```

`sync` uses the SSH access of `nirux fleet`. `push` and `pull` show what they will copy
and ask y/N (`--yes` for scripts, `--dry-run` for the preview only). The receiving
machine takes a snapshot first. Nothing is deleted on the receiving side.

| Item | What |
|---|---|
| `quotes` | `~/.config/niru/quotes.txt` and `~/.config/niru/quotes/` |
| `keys.d` | Registered keys for the cheat sheet |
| `theme` | The `theme` key of `config.toml`, `~/.config/niruwm/themes/`, `theme-preferences.toml` |
| `lock` | `~/.config/niruui/lock.toml`, `screensaver.toml`, `~/.config/nirulock`, `~/.config/niruscreensaver` |
| `launcher` | `~/.config/nirulauncher` and the launcher favourites |
| `sounds` | `~/.config/nirux/sounds.toml` and `~/.config/nirux/sounds/` |
| `sid` | `~/Music/SID` with `Songlengths.md5` |
| `nanok2` | NIRUNANOK2's settings and presets: `~/.config/nirux/nanokontrol2.toml` and `~/.config/nirux/nanokontrol2/` |

`config.toml` is never copied as a whole, since it holds each machine's monitors,
display profiles, brightness device and autostart; only its `theme` key travels.
Display profiles, secrets, state and caches are never synced.
`~/.config/nirux/sync.toml` changes the default set:

```toml
[sync]
items = ["quotes", "theme", "lock"]          # default: all items
exclude = ["sid", "~/.config/niru/quotes/"]  # item names, or paths under your home
```

## Take over another machine's session: handoff

```sh
nirux handoff                       # your paired machines and whether they are online
nirux handoff void3                 # open void3's windows and workspaces here
nirux handoff void3 --dry-run       # what would start where; nothing changes
nirux handoff void3 --workspace 5   # everything on workspace 5
nirux handoff void3 --only music,terminal   # only these kinds of programs
nirux handoff void3 --except clipboard      # everything but these
nirux handoff void3 --keep          # leave void3's music playing
nirux handoff void3 --detach-remote # terminals with tmux: the folder only
nirux handoff void3 --max-size 500  # allow up to 500 MB of files (default 200)
nirux handoff trust void3           # pair with void3 (once, on both machines)
```

You sit at one machine and want the session of another: the same programs on the
same workspaces and screens, floating windows where they were, the shown workspaces
and the focused window as on the other machine. `nirux handoff HOST` asks HOST for
its session and starts it here. Nothing has to happen on HOST first, it only has to
be online in your tailnet with a NIRUX session. HOST is left as it is: no window is
closed there.

Each program is started again from its command line and NIRUWM puts its window
directly in place (no flicker, no move after it opens). A program that is not
installed here, or whose command line HOST could not read, is skipped and listed:

```
skipped: nirusid (not installed)
2 of 3 window(s) restored from void3 in 64 ms.
```

The exit status is 0 when everything came back, 2 when something was skipped and 1
when nothing was restored (HOST offline, not paired, no session). `--json` prints the
progress as JSON lines for the bar and the launcher. Screens are matched by number,
so a session from a machine with two screens folds onto one here; workspaces beyond
the ones you have land on the last.

### What comes over

- **The layout:** every window on the same workspace and screen, floating windows
  where they were, the shown workspaces and the focused window.
- **NPLAY and NIRUAMP:** the song at the same second, playing or paused, the queue,
  the album or playlist it plays from, shuffle, repeat and the volume. Local files
  are found by their place in your home folder (`~/Music/...`); a song whose file
  is not on this machine is reported. When the handoff is done the music on HOST
  pauses; `--keep` leaves it playing. Spotify moves with Spotify Connect: this
  machine's NIRUSPOT takes the live Spotify session over mid-track, without
  starting the song again (it falls back to starting the song at the same second
  when Spotify is not on it or the move is not confirmed within 4 seconds). Both
  machines need Spotify set up in NPLAY; `nplay --share-spotify-login` saves
  authorizing on each.
- **NIRUTERM:** each terminal opens in the folder it was in. A terminal that ran
  tmux attaches to the same tmux session on HOST, live, with
  `ssh -t HOST tmux attach -t NAME` (so SSH to HOST must work); with
  `--detach-remote` it opens the folder only. What was on the screen and the
  scrollback are never sent.
- **NIRUNOTE:** the open note at the same line, column and scroll, in the preview if
  it was shown. Text not yet saved is not sent (autosave is on by default, so the
  note on disk is current within seconds).
- **The clipboard:** its text, or a picture up to 4 MB, unless it looks secret. HOST
  checks it before anything is sent: a clipboard a password manager marked
  (KeePassXC and others), private keys, tokens (GitHub, GitLab, Slack, AWS, API
  keys), `password=...` lines and random-looking words (generated passwords) stay
  on HOST, and the handoff says so. In `~/.config/nirulink/config` on HOST:
  `clipboard = off` sends nothing, `clipboard_image = off` no pictures,
  `clipboard_max_kib = 1024` the size limit, `clipboard_entropy = off` turns the
  random-word test off and `clipboard_deny = word, word` holds back text with
  these words.
- **Files** the programs name (the song, the note, a document): before any program
  starts, each is compared with the file at the same place in your home folder
  here. The same file (as with Nextcloud or Syncthing) does not move. A missing
  one is fetched to its own place, unless a part of its path is hidden
  (`~/.config/...`, `~/.ssh/...`): those go to the handoff folder. A different
  version is fetched to `~/Downloads/handoff/HOST/` under the same path, and your
  own file stays as it is (a name taken by yet another version gets ` (2)`, ` (3)`
  and so on). Nothing here is ever overwritten. The program then opens the copy
  that came over. Together the files may be at most 200 MB; a file over the limit
  is skipped and the message names `--max-size MB`, which raises it for one
  handoff.
- **Helium:** its windows come back with their tabs, pinned tabs, tab groups and
  the active tab, each window on its workspace and screen. When Helium runs here
  it opens them itself; when it does not, it is started with the first window.
  Only web and file addresses travel (without user names or passwords); browser
  pages, private windows and their titles stay on HOST. This needs the NIRULINK
  extension in Helium, which NIRUX installs (see below); without it each window
  opens as a new window with its addresses, and pinned tabs, groups and the
  active tab are lost (the handoff says so).
- **Other programs** start again in their place, without their content.

The kinds for `--only` and `--except`: `music`, `terminal`, `notes`, `files`,
`browser`, `documents`, `presentations`, `clipboard` and `other`. The NIRUFM
folders follow in a later version. `--lock-source`, `--back` and `--allow-locked`
are not there yet and say so.

### The NIRULINK extension in Helium

NIRUX installs it for you, for your account and without sudo or the browser's
developer mode. `nirux install` and every `nirux update` (and `nirux rollback`)
run, once the new program generation is active:

```sh
nirulink-browser install --host ~/.local/bin/nirulink-browser \
  --crx ~/.local/share/nirux/current/share/nirulink/nirulink-extension.crx
```

It writes two small files in Helium's user data directory,
`~/.config/net.imput.helium`: `NativeMessagingHosts/net.nirucon.nirulink.json`
(the helper Helium starts for the extension) and `External Extensions/` with the
packed extension and its version. A file that is already right is left alone, so
an update that changes nothing costs nothing. When the files are new or the
version changed, the update says so once, and what's new reminds you: **restart
Helium once** and it installs (or updates) the extension, enabled, without a
prompt. The extension may only read your tabs and talk to its helper: no access
to page content, no network. You can remove it in Helium like any extension, and
then it stays removed. Without Helium nothing is written; the first update after
Helium is installed registers it. A program generation without the browser part
(a rollback to an older NIRUX) and `nirux uninstall` remove the two files with
`nirulink-browser install --remove`.

The extension also keeps Helium's pinned tabs the same on every paired machine
(NIRULINK 0.3.0 and later): see [NIRULINK: pinned tabs on every
machine](12-extras.md#nirulink-pinned-tabs-on-every-machine).

### Pairing

Pair each machine once, on both sides:

```sh
nirux handoff trust void3      # on othala
nirux handoff trust othala     # on void3
```

Each side shows both machines' Tailscale IDs and a 6-digit code made from both
machines' keys. When the two codes match, type `yes`. `nirux handoff trust --list`
shows the paired machines and `nirux handoff trust --remove void3` ends a pairing.
The pairings are kept in `~/.config/nirulink/trusted`.

**All your machines at once** (NIRULINK 0.4.0): `nirulink trust --fleet` pairs this
machine with every other machine of yours in the tailnet that runs NIRULINK, both
ways, with one `yes`, instead of a code per pair:

```sh
nirulink trust --fleet           # list the machines, ask once, pair both ways
nirulink trust --fleet --list    # only show what it would pair
nirulink trust --fleet --yes     # the same without the question (scripts)
```

A machine takes part when Tailscale says it is logged in as you: the same Tailscale
user, no tags (servers and kiosks are tagged), not shared in from another tailnet,
online and with `nirulink serve` answering. Each side checks the other with its own
Tailscale `whois` before anything is read, and a machine is trusted only once the
other side said it trusts it too. Tagged, shared and other users' nodes are never
paired. Pairings made with a code are kept; fleet pairings carry `fleet` in
`~/.config/nirulink/trusted` and in `nirux handoff trust --list`, and `--remove`
ends one like any other. A machine that shows `no nirulink serve answers there` has
nothing paired yet: run `nirulink trust --fleet` on it once. `refused` means its own
check said no, it has `fleet = off` in `~/.config/nirulink/config`, or it runs a
NIRULINK older than 0.4. The 6-digit code also guards against a coordination
server that lies about keys; fleet pairing takes Tailscale's word that a machine is
yours, which is meant for a tailnet with only your own devices on your login.

### Security

The handoff service (`nirulink serve`, started with the session) listens on port
47832 of the machine's Tailscale addresses only, never on the local network or the
internet, and only once a machine is paired. Each connection is checked with
Tailscale before anything is sent: the other machine must be logged in to Tailscale
as you, must not be a tagged node (servers and kiosks are tagged), and must be
paired. The name a machine gives itself is never trusted. Tailscale encrypts the
connection.

What is sent: the window layout, that is the screens and workspaces and for each
window its program, command line, title, workspace and place; what the programs
above hand over (song, queue, folders, the note's name and cursor, a tmux session's
name); and the clipboard after the secret check. Window titles, command lines and
these states can contain file or page names; Helium's tab addresses and titles; and
the files the programs name, each checked against its size and checksum. What is
never sent: terminal scrollback, unsaved note text, clipboard contents that look
secret, private browser windows, passwords or keys. Only regular files under your
home folder that a program names can ever be offered, and the target never writes
one over its own file or to a hidden path such as `~/.ssh/authorized_keys`. A paired machine can
start programs that are installed here, as you, which is why you only pair machines
you own. For defence in depth, the tailnet policy can allow port 47832 only between
your own machines (`autogroup:member` to `autogroup:self:47832`).

## Weekly checkup

Every NIRUX computer checks itself every Monday at 07:00 and cleans up. A computer that was off, or asleep, runs the checkup when it starts, if a Monday 07:00 has passed since the last one. It runs at the lowest priority and takes a few seconds; on battery below 30 % it only checks and leaves the clean-up for later.

**What it checks:** disk use of `/`, `/home`, `/boot`, the EFI partition and mounted data disks (a warning at 85 %), inodes, SMART and NVMe health (wear, media errors, bad sectors), failed services, whether a reboot is needed for a new kernel, waiting package updates (security updates are a warning), whether NIRUX is behind the latest release, the age of the newest `nirux snapshot`, out-of-memory kills and errors in the log this week, time sync, Tailscale, the firewall, battery health and whether the addresses of your web apps still answer (a site that turns scripts away counts; one that is gone, answers 404 or now leads to another site is a warning; `nirux webapps check` shows them one by one).

**What it cleans:** the package cache (`apt clean`, `paccache` keeping two versions, `xbps-remove -O`), unused packages and old kernels (`apt autoremove`, orphaned packages on Arch, `xbps-remove -o` and `vkpurge` on Void), the journal down to 200 MB or four weeks, coredumps older than a week, your own files in `/tmp` and `/var/tmp` older than ten days, thumbnails older than 90 days and unused Flatpak runtimes. It never follows links and never touches your files otherwise.

```sh
nirux checkup               # run it now
nirux checkup --dry-run     # show what it would do, change nothing
nirux checkup last          # the latest report (the last three are kept)
nirux checkup status        # on or off, last and next run
nirux checkup disable       # or enable
nirux checkup discord set   # paste a Discord webhook URL; empty removes it
nirux checkup discord test
```

With a webhook set, each computer posts its report to Discord: its name, OK or the number of warnings, and one line per check. Settings are in `/etc/nirux/checkup.conf` (edit with sudo): `enabled`, `discord` (`always`, `warnings` or `off`), `clean` (`full`, `safe` without unused packages and old kernels, or `off`) and `disk_warn`. Reports are in `/var/lib/nirux/checkup/`. The checkup is a root-owned program, `/usr/libexec/nirux-checkup`, started by a systemd timer (`nirux-checkup.timer`) or, on Void, the runit service `nirux-checkup`; `smartmontools` (and `pacman-contrib` on Arch) are installed with NIRUX.

## The weekly report

Every Monday morning each NIRUX computer sums up its week (Monday to Sunday) and shows it as a notification; **Open the report** shows the whole report in NIRUNOTE. `nirux report week` shows the last seven days at any time.

```sh
nirux report week           # the last seven days, up to now
nirux report week --last    # the week before this one (Monday to Monday)
nirux report week --json    # the same as JSON
nirux report status         # on or off, the data it has, the next run
```

**What is in it:**

- **Battery:** health (full capacity against design capacity, all packs together), the change since last week and the charge cycles.
- **Power hogs:** the programs that used the most CPU time while on battery, from NIRUBAR's power-hog sampler (it only samples on battery, so a computer on mains power has nothing here).
- **Modes:** time in meeting, focus and other desktop modes, without time asleep or switched off.
- **Session:** logins, the time from boot to the desktop, WM restarts, WM crashes and bar crashes.
- **Disk:** use and free space of `/` (and of your home when it is on another disk).
- **Updates:** whether NIRUX is behind the latest release (from the last update check, no extra download), extras waiting, system changes waiting and the package updates the weekly checkup found.

**Privacy:** the report keeps only numbers, mode names and program names. It never records window titles, file names, web addresses or meeting names. NIRUWM writes the session events (one line each, on the event only) to `~/.local/state/nirux/events.log`, kept under 128 KiB; NIRUBAR writes its battery samples per day to `~/.local/state/nirux/power/`. The reports are kept in `~/.local/state/nirux/report/` for twelve weeks.

The events are recorded from NIRUWM 0.51.1 (NIRUX 0.15.34) on, so the first complete week is the one reported on Monday 2026-12-28 at the earliest; earlier reports say since when they have data.

**When it runs:** a systemd user timer, `nirux-report.timer`, Monday at 08:00 and 09:30 with a few minutes of random delay; a computer that was off or asleep catches up when it starts. On Void, and on any computer, NIRUWM's login and wake-up hooks run the same check, so a laptop that sleeps through Monday morning shows the report when it wakes.

**Settings:** `~/.config/nirux/report.toml` (also in NIRUSETTINGS, System > Weekly report):

```toml
[report]
enabled = true   # the report on this computer at all
notify = true    # the Monday notification
discord = true   # include this computer in the Discord post
```

### The weekly report on Discord

yggdrasil, the control plane, collects the report of every NIRUX computer that is online over Tailscale SSH (`nirux report week --last --json`) on Monday at 08:00 and posts **one** combined message to the owner's Discord. A computer that is off or asleep is listed as "offline since ..." from Tailscale; nothing is ever woken. A computer with `discord = false` is left out. After a successful post yggdrasil writes `~/.local/state/nirux/weekly-posted-YYYY-Www`.

**Fallback:** the report does not depend on yggdrasil alone. A computer that has the webhook file `~/.config/nirux/weekly-report-webhook` (mode 600, installed from yggdrasil during a rollout, never in a release or a repository) checks from Monday 09:30 whether yggdrasil posted this week. When yggdrasil cannot be reached or did not post, the computer posts its own report, titled "fallback from HOST: yggdrasil unreachable" (or "did not post"), at most once a week; while yggdrasil posted, it stays silent. The webhook address is only read from that file and handed to curl on standard input, never on a command line, in a log or in a report.

## Nightly update

Every NIRUX computer updates itself at night, on by default: the system packages
(`apt-get full-upgrade`, `pacman -Syu`, `xbps-install -Su`), NIRUX, the selected
extras and the apps above. It starts at 03:00 (a random delay of up to half an
hour on systemd; every quarter hour between 03:00 and 05:00 on Void) and only
when **nobody is using the computer**. A desktop session left **locked** counts
as away (the lock screen is up: NIRULOCK runs, or logind's locked hint), so a
computer that stays logged in overnight is still updated. An unlocked desktop,
an SSH login or a text console login makes it wait; the login screen does not
count. Without `loginctl`, anyone in `who` makes it wait. On battery it waits for the charger
or at least 50 %. A computer that is off at night simply updates the next night.
It never restarts the computer and never logs you out. A session that was left
locked reloads the new programs a few seconds after you unlock (see *The desktop
reloads by itself after an update* above), and Helium uses a new version after
you restart it. `nirux autoupdate` shows whether the computer counts as
in use right now.

A run checks with `nirux doctor`, runs `nirux update --auto` (which saves a
configuration snapshot before it changes anything, like every update), `nirux
extras update` and `nirux doctor` again. When the second doctor finds a problem
the first did not, the run goes back: `nirux rollback` to the previous program
generation and `nirux restore` of that snapshot, and it posts a warning. A night
with nothing new installs nothing and takes no snapshot, so your own snapshots
stay among the kept ones.

```sh
nirux autoupdate            # status: on or off, user, window, last run
nirux autoupdate last       # the latest report (the last seven are kept)
nirux autoupdate run-now    # run it now (also while you are logged in)
nirux autoupdate disable    # or enable
```

**A computer that sleeps at night.** A laptop that is asleep or off between
03:00 and 05:00 misses the nightly update, every night. At login and after a
wake-up NIRUX checks for a newer release (at most every six hours) and for
selected extras that are behind their pins. When the same thing has been waiting
for more than 30 hours, a notice says so once, with **Update now**, which runs
the nightly update straight away (`nirux autoupdate run-now`), while you keep
working. `nirux update-check` shows the same answer in a terminal.

**Waiting system changes.** The nightly update runs your NIRUX as you, without a
password. Whatever needs root and would change something (a new rule, a changed
helper, a package NIRUX now needs) is left for later and listed in `nirux
status`, `nirux autoupdate status` and the what's-new notice, as *Run nirux
update once to finish*. The bar does not show it. Packages a release needs are
installed by the nightly run itself, from your distribution's repositories,
before it runs the update once more, but only names in
`/etc/nirux/autoupdate-packages`: the complete list of packages this NIRUX
version may install on your distribution, root-owned and written by every
interactive `nirux update` (never by the nightly one). Any other name waits for
your next `nirux update`.

Settings are in `/etc/nirux/autoupdate.conf` (edit with sudo): `enabled`, `user`,
`window` (`03:00-05:00`) and `discord` (`warnings`, `always` or `off`; it uses the
webhook of `nirux checkup discord set`). Reports are in `/var/lib/nirux/autoupdate/`.
The nightly update is a root-owned program, `/usr/libexec/nirux-autoupdate`,
started by `nirux-autoupdate.timer` or, on Void, the runit service
`nirux-autoupdate`. It runs only the distribution's package manager as root; your
NIRUX in `~/.local` always runs as you.

## When GitHub is down: the GitLab mirror

NIRUX downloads its releases from GitHub. When a download or the latest-release lookup
fails there after its retries, NIRUX tries the public backup mirror on GitLab.com
(`gitlab.com/rudolfsson`) for the same file and prints
`nirux: GitHub failed; trying the GitLab mirror`. The checksums in the release's
`SHA256SUMS` still have to match, so the mirror cannot change what is installed.

| Variable | Effect |
|---|---|
| `NIRUX_MIRROR=none` | Never use the mirror |
| `NIRUX_MIRROR=peer:HOST[:PORT]` | Ask another NIRUX machine on the tailnet first (`nirux peer-cache serve` there); the GitLab mirror stays the fallback |
| `NIRUX_MIRROR_GITLAB=NAME` | Another GitLab namespace (default `rudolfsson`) |
| `NIRUX_FETCH_ATTEMPTS`, `NIRUX_MIRROR_ATTEMPTS` | Download attempts on GitHub (8) and on the mirror (3) |

## Signatures and deltas: settings

| Variable | Effect |
|---|---|
| `NIRUX_SIGNATURES=require` | Refuse a release without a valid signature (the default since 0.13.0) |
| `NIRUX_SIGNATURES=warn` | Accept an unsigned release with a warning (an invalid signature is still refused) |
| `NIRUX_DELTAS=0` | Always download whole programs, never deltas or compressed copies |
| `NIRUX_CORE=off` | Do every update step in `nirux` itself, without `nirux-core` (`NIRUX_CORE=PATH` uses another core) |
| `NIRUX_CORE_HEAL=0` | Never fetch a missing `nirux-core` for the active generation |
| `NIRUX_JOBS=N` | Downloads at a time in the core (4) |
| `NIRUX_PROGRESS=FILE` | The core appends its progress to FILE as JSON lines (one event per line), for programs such as NIRUSTORE |
| `NIRUX_AUTO_ROLLBACK=0` | No automatic rollback after two failed logins |
| `NIRUX_SYSTEM_SNAPSHOT=0` | No btrfs snapshot before OS package changes |

An invalid signature is refused in both modes. Apps (extras that live in a
generation) need no signature of their own: the signed NIRUX release pins the
checksum of their `SHA256SUMS`.

## Extras

Extras have their own release cadence and are not part of a `nirux update`:

```sh
nirux extras list      # pinned, installed and selected
nirux extras update    # update the selected extras to the versions this release pins
```

See [Extras](12-extras.md).

On a computer that records (REAPER, reaper-suite or NIRUX AUDIO), both `nirux update` and `nirux extras update` end with the REAPER tuning step: `reaper-suite --tune --yes`, once per tuning version, with the password the update already holds. It never touches the bootloader and never fails the update; the nightly update leaves it for the next update in a terminal. See [Realtime audio](10-sound-notifications-studio.md#realtime-audio-reaper-suite).

## Uninstall

```sh
nirux uninstall          # remove NIRUX-owned programs, links and integration
nirux uninstall --purge  # also its configuration and state, including user themes
```

Uninstall extras first with `nirux extras uninstall NAME`. OS packages and the chosen
display manager are kept. Purge is not a lossless undo of every change; see
[INSTALL.md](https://github.com/nirucon/nirux/blob/main/docs/INSTALL.md#uninstall).

## See also

- [Command reference](16-commands.md)
- [Troubleshooting](13-troubleshooting.md)
- [Extras](12-extras.md)
