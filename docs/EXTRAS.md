# Optional suite extras

NIRUX keeps its core manifest small. Applications in this document are optional
suite members: they are maintained in their own repositories, installed only on
explicit request, and never pulled in by a core `nirux update`.

| Extra | Release | Role |
|---|---|---|
| nirunote | 0.6.1 | Markdown editor |
| nirupres | 2.2.1 | Presentation studio |
| nplay | 1.8.2 | Terminal music, radio and podcast player; standalone |
| niruamp | 0.5.2 | Graphical frontend for NPLAY with themed fullscreen visual mode; requires NPLAY 1.7.3+ (1.8.0+ recommended for the visualization stream) |
| niruflow | 0.6.1 | Local maintenance and automation |
| nirusec | 0.2.0 | Firewall, ports, updates, firmware and security overview GUI |
| nirugame | 0.1.4 | Steam, RetroArch, native games and optional user-supplied SID music |
| niruremote | 0.2.0 | Graphical remote desktop over Tailscale and SSH (no open port); Linux/X11 host, Windows/macOS clients |
| nirudictate | 0.2.1 | Local speech-to-text dictation: Ctrl+Alt+Space, Swedish (KB-Whisper) by default, English; whisper.cpp on the CPU, nothing leaves the computer. Agent mode: Shift+Alt+Space sends what you say to opencode (scratchpad 9) |
| nirunanok2 | 0.1.3 | The KORG nanoKONTROL2 for the desktop and REAPER: a service that starts with the session, a REAPER layer while REAPER has the focus (with reaper-suite's layout), soft takeover, status lights, and a settings app with a live picture of the box |
| niruvault | 0.1.0 | DAW projects and sample libraries the same on every computer through your own server over SSH: whole projects at once, every version kept, conflicts keep both, "open on HOST" warnings in REAPER and NIRUDAW, a window and a bar module |
| niruchess | 1.0.1 | Retro pixel-art chess: the computer on five levels, two players at one computer, or the local network and Tailscale; opens TCP 7464 and UDP 7465 for the LAN when ufw is on |
| nirutank | 1.0.0 | Retro hidden-grid artillery on land: a campaign of fifteen missions in five theatres, the computer on three levels, two players at one computer, or the local network and Tailscale with placements verified at the end; opens TCP 7466 and UDP 7467 for the LAN when ufw is on |

## Commands

```sh
nirux extras list
nirux extras select niruflow
nirux extras install niruflow
nirux extras update
nirux extras unselect niruflow
nirux extras uninstall niruflow          # the extra's own uninstaller; keeps its data
nirux extras uninstall niruflow --purge  # also its data, where the extra supports it
```

`select` records a preference in
`~/.local/share/nirux/extras-selected` without installing anything. Use
`nirux extras status` to see pinned, installed and selected versions.

Every extra is pinned in the NIRUX `manifest`, one line after the core
components:

```
nirunote 1.0.0 app repo=nirunote sums=<SHA-256 of SHA256SUMS> source=<SHA-256>
nirusys 0.1.2 app repo=nirusys bundle=<SHA-256 of the bundle> source=<SHA-256>
nirusid 0.1.2 vendor repo=nirusid source=<SHA-256>
```

An **app** lives in the program generations: `install` builds a new
generation of the installed release with it, `nirux update` stages the
selected apps of each release, and `nirux rollback` takes them back with
their desktop entries, icons, data folders and system files. Its files come
from its release and are checked against the pin (the pinned `SHA256SUMS`,
or the pinned prebuilt bundle and its `MANIFEST`); no installer script is
run. A **vendor** extra keeps its own installer, run from the pinned source
(NIRUX AUDIO from its pinned prebuilt bundle when it can). The design is in
[docs/design/gui-generations.md](design/gui-generations.md). Change a pin with
`nirurel pin REPO --apply`.

Vendor installers can ask for sudo and may install runtime packages; review their
output. In a terminal they ask before installing packages as usual. Without a
terminal (a deployment script, a graphical update) nobody can answer, so NIRUX
sets `NIRUX_ASSUME_YES=1` for the installer: asking NIRUX for the extra is the
consent. When there is no terminal and NIRUX holds no password either, an
extra that needs `sudo` fails at once with a clear message instead of trying
sudo (each failed attempt counts toward `pam_faillock`, and three lock the
account, screen lock included, for ten minutes). NIRUX never deletes an
extra's user data as part of unselecting it.

`uninstall` removes an app with a new generation without it (its data stays;
`--purge` runs the app's own `uninstall.sh --purge` from the pinned source),
and runs a vendor extra's own `uninstall.sh`. Uninstall vendor extras before
`nirux uninstall`, which removes the `nirux` command itself.

NIRUAMP depends on NPLAY and is a frontend only. `nirux extras install niruamp`
selects NPLAY too, and both join the generation together. NPLAY remains usable
alone and NIRUAMP cannot run without it.

NIRUDICTATE starts its background service in the running session when it is
installed (also over SSH, from the session's environment), and the NIRUX
session (NIRUWM 0.17.3+) starts it at every login. Models are downloaded from
its own settings panel (`nirudictate settings`), not by NIRUX. NIRUBAR's
`dictation` module shows a red dot while it records (`● AI` in agent mode);
the `dictation` sound category belongs to `nirux sounds`.

NIRUDICTATE 0.2's agent mode (Shift+Alt+Space) needs opencode, which NIRUX
does not install; without it the agent shortcut is simply not taken. The
opencode window it opens lives in NIRUWM scratchpad 9 (Super+Alt+9, NIRUWM
0.17.9+), so keep slot 9 free for it.

## ddc: external monitor brightness (DDC/CI)

`ddc` is the one extra that is not a NIRUX release: `nirux extras install ddc`
installs the distribution's `ddcutil`, loads `i2c-dev` now and at boot
(`/etc/modules-load.d/nirux-i2c-dev.conf`), and gives the user i2c access (the
`i2c` group and `/etc/udev/rules.d/60-nirux-i2c.rules`, or the rule ddcutil
ships). The manifest pins nothing for it, `select` and `update` do not apply,
and `nirux extras uninstall ddc` undoes only what NIRUX added (recorded in
`~/.local/share/nirux/ddc`). It is opt-in: `nirux doctor` only hints at it when
an external monitor is connected. See the manual, chapter Extras.

## Why in the manifest, but not in every generation

The manifest pins one coherent set: the core components, which every
installation has, and the extras, which only the computers that select them
get. Extras have their own release cadence and larger optional dependency
trees, so a desktop install never carries an editor, a presentation
application or a media player it did not ask for.
