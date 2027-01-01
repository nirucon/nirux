# Command reference

The two command-line tools of the desktop: `nirux` installs and maintains NIRUX,
`niructl` controls the running session. Every program also answers `--help` or
`--version`.

## nirux

`nirux --help` prints the usage of the installed release. Run `nirux` as your
normal user, never in a root shell; it asks for sudo itself when it needs it.

### Install and update

| Command | What it does |
|---|---|
| `nirux install [OPTIONS]` | Install NIRUX: packages, the program generation, session, login and integration |
| `nirux update [OPTIONS]` | Update to the newest release, or to `--release VERSION` |
| `nirux update-shutdown [--yes] [--dry-run] [--no-power]` | Update the distribution, NIRUX and the selected extras, then power off |
| `nirux update-reboot [--yes] [--dry-run] [--no-power]` | The same, then restart |
| `nirux rollback` | Switch back to the previous program generation |
| `nirux gc [--keep N] [--dry-run]` | Remove old program generations (also done after every update) |
| `nirux snapshot [--note TEXT]` | Save a snapshot of your configuration |
| `nirux snapshot list` | List the snapshots |
| `nirux restore [ID\|latest] [--dry-run]` | Restore a configuration snapshot, after a preview and a y/N question |
| `nirux backup [status]` | This computer's backup: on or off, the last copy, the copies kept |
| `nirux backup setup` | Create or connect the backup key, then switch this computer on |
| `nirux backup now [--anyway]` | Make a backup copy now (paused while studio mode is on; `--anyway` runs it at once) |
| `nirux backup list [HOST]` | The backup copies of every computer, or of HOST |
| `nirux backup restore [HOST\|FILE] [--to DIR]` | Unpack a backup copy into a new directory |
| `nirux backup off` | This computer takes no more backup copies |
| `nirux migrate from HOST [--dry-run\|--yes]` | Bring HOST's settings, keys and files to this computer from its newest backup copy |
| `nirux checkup [--dry-run]` | Run the weekly checkup now (or show what it would do) |
| `nirux checkup last\|status\|enable\|disable` | The latest report, the schedule, or turn it on or off |
| `nirux checkup discord set\|test` | Set the Discord webhook for the checkup report, or test it |
| `nirux autoupdate [status]` | The nightly update: on or off, user, window, last run, waiting system changes |
| `nirux autoupdate last` | The report of the last nightly update (the last seven are kept) |
| `nirux autoupdate enable\|disable\|run-now` | Turn the nightly update on or off, or run it now (sudo, fixed rule) |
| `nirux whats-new [--notify]` | The highlights of the NIRUX releases the last update installed; `--notify` shows them once as a notice |
| `nirux resume-check [--notify]` | After sleep: check and repair the network, Wi-Fi, sound, screens and Tailscale, and start programs that died with the sleep |
| `nirux update-check [--notify]` | Is NIRUX or a selected extra behind? With `--notify` (login and wake-up), a notice with Update now after a missed night |
| `nirux clean [--yes] [--dry-run]` | Show what can be freed (package cache, journal, thumbnails, old generations, old trash), ask once, clean |
| `nirux fleet [status [--json]]` | Status of your other NIRUX machines |
| `nirux fleet update HOST...\|--all\|--behind` | Update other machines over SSH, one at a time |
| `nirux fleet setup [HOST...]` | Let this machine log in to the others with an SSH key |
| `nirux fleet set KEY VALUE [HOST...]` | Change one setting on every machine; offline ones get it later |
| `nirux fleet top [--interval S] [--once]` | Every machine live: load graph, memory, disk, lock, restarts |
| `nirux sleep [HOST...\|--idle] [--dry-run] [--force] [--yes] [--verbose]` | Put other NIRUX machines to sleep after a busy check on each; confirms once (chapter 11) |
| `nirux wake HOST [--timeout SECONDS]\|--list\|--setup` | Wake a sleeping machine with Wake-on-LAN through the home relay (nifelheim); `--setup` makes this machine wakeable (chapter 11) |
| `nirux control install [--version X\|--from DIR]\|update [--auto]\|status\|remove` | A control host: `nirux sleep` and `nirux fleet` on a machine without the NIRUX desktop (chapter 11) |
| `nirux stale [--json] \| stale restart` | Programs still running an old version after an update, and restarting them |
| `nirux meet-check [--notify]` | Ready for a call: camera, microphone, speakers, stale apps, network (`Super+Alt+M`) |
| `nirux spell [status]` | The spell checking dictionaries NIRUNOTE finds, Swedish and English (chapter 12) |
| `nirux spell install [sv\|en] [--user]` | Install a spelling dictionary: the distribution's package (on Arch the pinned Swedish download into `/usr/share/hunspell`); `--user` downloads it into your home folder without sudo (chapter 12) |
| `nirux media [status]` | The home media share: the server in `~/.config/nirux/media.toml`, whether it is mounted now and whether it answers (chapter 1) |
| `nirux media set SERVER [--mount PATH]` / `nirux media off` | Turn the read-only NFS share of a home server on (photos in NIRUFM, music in NPLAY) or off; asks for sudo (chapter 1) |
| `nirux boot [status\|on\|off\|apply\|style [haxxrain-calm\|ascii]\|doctor]` | The NIRUX boot look: the GRUB menu and the boot splash with the disk password, haxxrain-calm by default (chapter 8) |
| `nirux webapps [list [SET...]]` | The web app catalogue by set; `*` marks the ones you have (chapter 12) |
| `nirux webapps add SET\|KEY... [--url URL] [--dry-run]` | Add catalogue web apps (`work`, `ai`, `google`, `proton`, `media`, `other`, `nextcloud`, or single apps) |
| `nirux webapps check` | Whether the address of each of your web apps still works |
| `nirux demo [N\|KEY]` | Play a NIRUX demo (`Super+Alt+D`; any key ends it); `nirux demo list` and `nirux demo songs` list the demos and the NIRUX music (chapter 6) |
| `nirux retromode [PROFILE\|list\|toggle]` | RETROMODE: NIRUTERM on the whole screen as an 8-bit home computer (`Super+Ctrl+R` opens and closes it; the profile used last, C64 at first; chapter 1) |
| `nirux hibernate [status\|on\|off\|apply\|delay MINUTES\|doctor]` | Sleep that saves to disk: suspend, then hibernate to an encrypted swap file after `[battery] hibernate_after_minutes` (chapter 10) |
| `nirux fleet pending [apply\|clear [HOST]]` | Settings waiting for an offline machine |
| `nirux peer-cache serve [--port PORT] [--for SECONDS]` | Hand this machine's release files to the other NIRUX machines on the tailnet (`NIRUX_MIRROR=peer:HOST` there; chapter 11) |
| `nirux sync status [HOST...] [--files]` | What differs between this machine and the others |
| `nirux sync push HOST...\|--all [ITEM...]` | Copy settings from this machine (`--yes`, `--dry-run`) |
| `nirux sync pull HOST [ITEM...]` | Copy settings from another machine to this one |
| `nirux sync items` | The items `sync` knows, with their paths |
| `nirux kvm [list]` | The monitors with a built-in KVM switch in `~/.config/niruwm/kvm.toml`: connected or not, their inputs and keys (`Super+Ctrl+Alt+N`) |
| `nirux kvm switch N\|HOST` | Switch the monitor to input N, or to the input of HOST, over DDC/CI |
| `nirux kvm setup [--monitor CONNECTOR] [--input N=VALUE[:HOST[:LABEL]]] [--dry-run]` | Learn the input this computer is on from the monitor and write `kvm.toml`; run it on each computer on the monitor |
| `nirux samples [status]` | The sample library shared through the server: the setting, the last sync and what a sync would do now (chapter 12) |
| `nirux samples sync [--now] [--dry-run] [--anyway]` | Sync now; only adds, never deletes or replaces; `--now` sends changed packs without waiting 10 minutes; paused while studio mode is on unless `--anyway` |
| `nirux samples add PATH [--collection NAME] [--name NAME]` | Put a pack folder or `.zip` into a collection and send it right away; never over an existing pack |
| `nirux samples on` / `nirux samples off` | The sample sync on this machine (`enabled` in `~/.config/nirux/samples.toml`) |
| `nirux handoff [HOST]` | Open HOST's windows and workspaces on this machine; without HOST the paired machines with their content and the clipboard (`--dry-run`, `--json`, `--workspace N`, `--only LIST`, `--except LIST`, `--keep`, `--detach-remote`, `--max-size MB`, `--timeout SECONDS`; chapter 11) |
| `nirux handoff trust HOST\|--list\|--remove HOST` | Pair with HOST for handoff (once, on both machines), list or end pairings |
| `nirulink trust --fleet [--list] [--yes]` | Pair this machine with all your own machines in the tailnet at once, both ways, on Tailscale identity (NIRULINK 0.4.0, chapter 11) |
| `nirux uninstall [--purge]` | Remove NIRUX; `--purge` also removes its configuration and state |

Options of `install` and `update`:

| Option | Meaning |
|---|---|
| `--minimal`, `--no-packages` | Binaries and integration only; the OS packages must already exist |
| `--display-manager auto\|startx\|nirulogin\|sddm\|lightdm` | Login method (install only; an update keeps the current one) |
| `--browser helium\|none\|keep` | The managed Helium browser, a persistent opt-out, or the current policy |
| `--browser-addon bonjourr\|none\|keep` | The optional Bonjourr start page (update) |
| `--wallpapers all\|default` | All ten theme wallpapers, or only the default one |
| `--localsend yes\|no`, `--opencode yes\|no` | Optional apps; without a flag an install asks and an update keeps the choice |
| `--icons none\|papirus` (update also `keep`) | Papirus-Dark icons with grey folders |
| `--release VERSION` | Install or update to that release instead of the newest |
| `--apps latest\|pinned` | Helium, LocalSend and OpenCode follow their newest verified upstream release (`latest`, the default) or keep the NIRUX pins (`pinned`, also `NIRUX_APPS=pinned`) |
| `--auto` | The nightly update (update only): no questions and no sudo; root steps wait for the next `nirux update` |

### Desktop pieces

| Command | What it does |
|---|---|
| `nirux status` | Programs, session file, PAM, polkit rule, browser, generation and manual |
| `nirux doctor` | `status`, plus tools, audio, capture, the configuration checks and, in a session, the live WM, bar and services |
| `nirux doctor --fix [--yes]` | `doctor`, then repairs what it safely can (packages, udev rules, bar and session helpers, audio services) after one question |
| `nirux report week [--last] [--json]` | The weekly report: battery health, power hogs, mode time, crashes, boot to desktop, disk, updates ([chapter 11](11-updates.md#the-weekly-report)) |
| `nirux report status` | The weekly report on or off, its data and the next run |
| `nirux report tick`, `report fallback [--test]` | What the Monday timer and the login and wake-up hooks run; the fallback Discord post when yggdrasil did not post |
| `nirux manual [TOPIC]` | Open this manual, see [Reading this manual](#reading-this-manual) |
| `nirux extras [list\|status]` | Pinned, installed and selected extras |
| `nirux extras install [NAME...]` | Download the pinned extra, verify it and run its installer |
| `nirux extras update` | Update the selected extras to their pins |
| `nirux extras select NAME`, `unselect NAME` | Remember an extra for updates, or forget it |
| `nirux extras uninstall NAME... [--purge]` | Run the extra's own uninstaller; `--purge` also removes its data |
| `nirux extras install ddc`, `uninstall ddc` | External monitor brightness over DDC/CI: set up ddcutil, `i2c-dev` and i2c access, or undo what NIRUX added (opt-in, sudo) |
| `nirux keyboard [status] [--json]` | Keyboard lighting: the QMK/VIA keyboards, their values, the mode, the status light of a Keychron and why, and the watcher (chapter 10) |
| `nirux keyboard theme` | Put the theme look on every keyboard now, saved in the keyboard when it changed |
| `nirux keyboard off` | Keyboard lighting dark until `nirux keyboard theme` |
| `nirux keyboard set [--color HEX\|theme] [--effect NAME\|N] [--brightness N] [--speed N] [--save]` | Set the lighting by hand; `--save` keeps it in the keyboard |
| `nirux keyboard mode normal\|screensaver\|lock\|studio\|game` | Show one look now, without saving it |
| `nirux keyboard mode recording\|armed\|mic\|camera\|critical\|vma` | Show a status look, or play a flash once, on a Keychron |
| `nirux keyboard effects [--json]` | The effects of each keyboard, by name and number |
| `nirux theme-apps [status] [--json]` | Which programs outside the suite follow the theme (GTK, Qt, Helium, btop), and any file that is yours and left alone (chapter 8) |
| `nirux theme-apps apply [--theme NAME]` | Write their colours now; the theme hook does this on every theme change |
| `nirux audio check [--fix\|--fix-undo]` | Realtime audio: whether this computer records at 128 frames without dropouts (kernel, limits, rtkit, interrupt threads, power, CPU idle states, USB audio, PipeWire, a USB network adapter on the audio interface's USB controller), with advice; read-only. `--fix` makes the built-in network port the default route with NetworkManager (route metrics 50 and 600), `--fix-undo` puts the old metrics back. See [Recording at small buffers](10-sound-notifications-studio.md#recording-at-small-buffers-nirux-audio-check) |
| `nirux audio fix`, `fixaudio` | No sound anywhere: restarts PipeWire, pipewire-pulse and WirePlumber (user services, or this session's own on Void), puts studio mode's buffer and rate back, and checks that the default output runs cycles again; prints OK or what is wrong. See [No sound anywhere: fixaudio](10-sound-notifications-studio.md#no-sound-anywhere-fixaudio) |
| `nirux audio studio-interfaces on\|off\|status` | USB studio interfaces (Focusrite, Behringer UMC, MOTU, RME and more) in WirePlumber's pro-audio profile, never suspended; on by default. See [USB studio interfaces](10-sound-notifications-studio.md#usb-studio-interfaces-the-pro-audio-profile) |
| `nirux sounds [status [--json]]` | Event sounds: on or off, per category and event |
| `nirux sounds list` | Every event and its category |
| `nirux sounds on`, `off` | All event sounds on or off |
| `nirux sounds toggle EVENT\|CATEGORY` | One event or category on or off |
| `nirux sounds test EVENT [--app NAME] [--level N]` | Play an event, even when it is off |
| `nirux sounds play EVENT [--app NAME] [--level N]` | Play an event as the desktop would (respects the off switches, a muted output and the cooldown) |
| `nirux sounds app APP [SOUND\|PATH\|default\|off\|remove]` | The notification sound of one application |
| `nirux wallpapers [status]` | Which optional wallpapers are installed |
| `nirux wallpapers download [themes\|extras\|all\|theme NAME]` | Download optional wallpapers |
| `nirux wallpapers remove` | Remove the downloaded optional wallpapers |
| `nirux login-wallpaper list\|set FILE\|reset\|sync` | The wallpaper of the login screen |
| `nirux login [status\|style [NAME]\|wallpaper on\|off\|sync [--no-password]\|preview [NAME]\|styles]` | The look of NIRU Login: haxxrain-calm (default), ascii, classic, chrome, deck or studio |
| `nirux banner [--full\|--compact] [--style retro\|runes\|text] [--colors theme\|classic]` | Show the login banner (NIRUGREET) now ([chapter 1](01-getting-started.md#the-login-banner-and-the-terminal-greeting)) |
| `nirux banner preview`, `status` | Every style full and compact; the settings of this machine |
| `nirux banner set KEY VALUE`, `sync [--no-password]` | Change `style`, `retro_colors`, `type`, `tagline`, `login_banner` or `warnings`, then write them to `/etc/nirux/greet.toml` |
| `nirux layout list\|save NAME\|apply NAME` | Display profiles (the same as `niructl display list\|save\|apply`) |
| `nirux layout rotate OUTPUT normal\|left\|right\|inverted\|auto` | Turn one screen |
| `nirux reset-config` | Replace `~/.config/niruwm/config.toml` with the current example (backup and snapshot first) |
| `nirux repair-session` | Rewrite the session files |
| `nirux repair-wallpaper` | Repair the wallpaper setup |
| `nirux browser-addon bonjourr\|none\|status` | The optional browser start page |
| `nirux browser-m365 on\|off\|status` | Let Teams and Microsoft 365 sign in inside Helium (chapter 11) |
| `nirux widevine [status\|on\|off]` | Netflix and other protected video in Helium: the Widevine module (chapter 11) |
| `nirux remove helium\|localsend\|opencode` | Remove an optional app that NIRUX installed |
| `nirux --version`, `nirux --help` | The installed release, the usage text |

### Reading this manual

```sh
nirux manual                 # the table of contents
nirux manual 06              # a chapter by number
nirux manual lock            # ... or by name
nirux manual scratchpads     # a heading
nirux manual "studio mode"   # a heading with several words
nirux manual studioläge      # a few Swedish words work too
nirux manual 05-launcher#niru-actions   # CHAPTER#ANCHOR, as in the links
nirux manual --list          # the chapters
nirux manual --path          # the directory of the installed manual
nirux manual --where lås     # FILE:LINE a topic opens, and its heading
```

A topic is matched in this order: a Swedish or English alias, a chapter number or
file name, an exact heading, a chapter title, then any heading that contains the
words. With no match, `nirux manual` lists the chapters and exits with an error.

The manual opens in NIRUNOTE when it is installed (`Ctrl+G` there goes to a
heading; `nirux manual` prints the heading it found), otherwise with `xdg-open`,
otherwise in `less` at the heading. Without a display or a terminal it prints the
file path. The installed files are read-only.

The manual is part of each release and installed in the program generation, at
`~/.local/share/nirux/current/manual`, so it always describes the installed
programs, also offline, and a rollback brings back the matching manual. The same
text is on GitHub under
[docs/manual](https://github.com/nirucon/nirux/tree/main/docs/manual).

## niructl

`niructl` talks to the running NIRUWM over X11, so most commands need a NIRUWM
session (`DISPLAY` set). `niructl keys` and `niructl` without arguments also work
outside one. The commands the key bindings run are the same ones, so anything a key
does can be scripted.

Common examples:

```sh
niructl reload                 # reread config.toml, appearance and the theme
niructl theme niru-noir        # change the theme
niructl layout set scroll      # change the layout of this workspace
niructl layout scroll width 2/3  # the focused Scroll column's width
niructl mode set focus --minutes 25  # a desktop mode; mode default ends it
niructl mode baseline save     # the current settings become this computer's default
niructl dnd meeting            # only calls and reminders pop up
niructl dnd on --until 07:00   # Do Not Disturb until tomorrow morning
niructl brightness list        # the screens with a brightness (DDC monitors after nirux extras install ddc)
niructl scratchpad 3 toggle    # show or hide scratchpad 3
niructl display list           # display profiles
niructl audio sources          # microphones
niructl lock --manual          # lock as Super+Escape does
niructl keys --markdown        # the keys in effect, as Markdown
niructl focus left             # by direction, on to the next screen at the edge
niructl mark jump a            # the window marked a
niructl tag back               # the previous workspace
niructl subscribe              # hello, then desktop events as JSON lines, for scripts
niructl window focus 0x2a00007 # focus a window by id
```

### Modes, Do Not Disturb and brightness

*(NIRUWM 0.47, NIRUNOTIFY 0.15, NIRUX 0.15.24)*

| Command | What it does |
|---|---|
| `niructl mode list [--json]` | The desktop modes: default, meeting, focus, strict, studio, evening, present, game and your own; the active one has a `*` |
| `niructl mode set NAME [--minutes N]` | Switch to a mode, from this computer's baseline; with minutes it ends by itself |
| `niructl mode default` | Back to this computer's default (also `mode clear`, `mode stop`; the key `Super+Ctrl+Escape`) |
| `niructl mode status [--json]` | The active mode, where it came from, the minutes left and its `bar` |
| `niructl mode baseline show [--json]` | What default means on this computer |
| `niructl mode baseline save` | Take the current settings as this computer's default |
| `niructl mode baseline reset` | Forget the baseline; it is taken again at the next mode change |
| `niructl dnd on\|off\|toggle\|status` | Do Not Disturb |
| `niructl dnd meeting` | Only calls, reminders, urgent notifications and `dnd_allow` apps pop up |
| `niructl dnd hold` | Everything held, only urgent ones break through; one summary card afterwards |
| `niructl dnd on\|meeting\|hold --minutes N` or `--until HH:MM` | A level that ends by itself |
| `nirunotify --dnd WORD [--minutes N\|--until HH:MM]` | The same, straight to NIRUNOTIFY; `--dnd status` prints `dnd off`, `dnd on`, `dnd meeting` or `dnd hold`, plus ` until HH:MM` |
| `niructl brightness list [--json]` | Every screen with a brightness: the built-in panel, and DDC/CI monitors after `nirux extras install ddc` |
| `niructl brightness set N [--display NAME\|all]` | Set a screen, or all, to N percent; without `--display` the built-in panel |
| `niructl brightness up\|down [--display NAME]` | One step on a screen |

See [Desktop modes](10-sound-notifications-studio.md#desktop-modes), [Do Not Disturb](10-sound-notifications-studio.md#do-not-disturb) and [External monitors (DDC/CI)](09-displays.md#external-monitors-ddcci).

| Command | What it does |
|---|---|
| `niructl restart-wm` | Load the installed NIRUWM, bars and changed session helpers now; every window stays |
| `niructl auto-reload status` | The automatic reload after an update: `auto_reload`, what waits and why ([chapter 11](11-updates.md#the-desktop-reloads-by-itself-after-an-update)) |

*(NIRUWM 0.57)*

| Command | What it does |
|---|---|
| `niructl idle ignore COOKIE\|APP` | Stop counting one program's request to keep the screen awake until that program ends it; its next request counts again ([chapter 6](06-lock-and-screensaver.md#see-who-keeps-the-screen-awake-and-ignore-one-request)) |
| `niructl studio xruns [dismiss]` | The bar's xrun warning while studio mode is on, or dismiss it ([chapter 10](10-sound-notifications-studio.md#xruns-audio-dropouts-in-the-bar)) |
| `niructl display doctor --fix` | Upgrade display profiles saved before NIRUWM 0.17 with the monitors' identities and flag ones for another monitor, after a backup ([chapter 9](09-displays.md#profiles-saved-before-screen-identities)) |
| `niructl kvm list [--json]`, `niructl kvm switch N\|HOST [--quiet]`, `niructl kvm setup` | A monitor's built-in KVM switch over DDC/CI, also `Super+Ctrl+Alt+1` to `9` ([chapter 9](09-displays.md#a-monitor-with-a-built-in-kvm-switch)) |

### All niructl commands

<!-- generated: niructl (tools/manual-gen.sh; do not edit by hand) -->

Every form `niructl` accepts, from its usage text (NIRUWM 0.60.0). Run `niructl`
without arguments to print it.

- `niructl status`
- `niructl tag N`
- `niructl movetotag N`
- `niructl theme NAME`
- `niructl themes`
- `niructl theme-catalog`
- `niructl theme-import`
- `niructl theme-remove`
- `niructl theme-hide`
- `niructl theme-show`
- `niructl keys`
- `niructl monitors`
- `niructl reload`
- `niructl restart-bar`
- `niructl restart-wm [--check]`
- `niructl debug windows`
- `niructl session-dump`
- `niructl handoff-place [FILE|-]`
- `niructl autostart [list|snapshot|revive [--keep]]`
- `niructl bar top|bottom|hide|show|toggle|cycle|status`
- `niructl bar workspaces [show [all|occupied|active|none|next|prev]|style [numbers|retro|icons|words|roman|next|prev]]`
- `niructl quit`
- `niructl save`
- `niructl save-session`
- `niructl layout NAME|columns 1|2|toggle`
- `niructl layout set NAME|next|prev`
- `niructl layout ratio set R`
- `niructl layout master set N`
- `niructl layout cfact F`
- `niructl layout scroll width 1/3|1/2|2/3|full|next|prev`
- `niructl layouts [--json]`
- `niructl window focus|close ID`
- `niructl clear-session`
- `niructl kvm [list [--json]]|switch N|HOST [--quiet]|setup [--monitor CONNECTOR] [--input N=VALUE[:HOST]] [--dry-run]`
- `niructl brightness list [--json]|up|down [--display NAME]|set N [--display NAME|all]|status|info`
- `niructl nightlight on|off|toggle|status|temperature K|apply|watch`
- `niructl compositor on|off|toggle|status`
- `niructl notifications`
- `niructl session [run] [--quiet] [--no-sleep-lock] [--only PARTS]|status`
- `niructl frugal [status]`
- `niructl timing show|set KEY MINUTES`
- `niructl wallpaper list|status|apply [--json]|set PATH|mode VALUE|rotation MINUTES|scale VALUE|follow-theme on|off|style art|signature|toggle`
- `niructl wallpaper output list|set NAME KEY VALUE|reset NAME`
- `niructl autostart`
- `niructl recipe list|run NAME`
- `niructl mode list [--json]|set NAME [--minutes N]|default|status [--json]|baseline show [--json]|save|reset`
- `niructl mode focus|presentation|clear|stop [MINUTES]`
- `niructl display list [--json]|save NAME|save-json NAME|preview NAME [SECONDS]|preview-json [SECONDS]|apply NAME|keep|revert|status [--json]|delete NAME|rename OLD NEW|startup show|set NAME|off|apply|rotate OUTPUT normal|left|right|inverted|auto|automatic on|off|status [--json]|run|doctor [--fix] [--json]|watch [--once] [--quiet]`
- `niructl action list [--json]|save NAME -- CMD [ARG...]|run NAME|delete NAME|rename OLD NEW|pin NAME|unpin NAME`
- `niructl layout show|save`
- `niructl scratchpad [N] [toggle|show|hide]|send N|unscratch|list [--json]`
- `niructl urgent [list|--json|focus]`
- `niructl swallow on|off|toggle|status`
- `niructl studio on|off|toggle|status|reapply|xruns [dismiss]`
- `niructl present on [--pid PID]|off|status`
- `niructl powerprofile status|list|set NAME|next|auto|watch`
- `niructl do ACTION [ARG...]|do goto MONITOR TAG [WINDOW]|do --list [--json]`
- `niructl focus left|right|up|down`
- `niructl swap left|right|up|down`
- `niructl resize left|right|up|down`
- `niructl tag back`
- `niructl mark set|jump|goto|swap [X]|clear [X]|list [--json]`
- `niructl keymode NAME|default|status`
- `niructl subscribe [--events LIST]`
- `niructl reopen-closed`
- `niructl closed [--json]`
- `niructl tip [next|--list|on|off|status]`
- `niructl auto-reload [status]`
- `niructl pip toggle|corner`
- `niructl lock [--manual|--silent|--reason NAME]`
- `niructl screensaver`
- `niructl logout`
- `niructl suspend`
- `niructl reboot`
- `niructl shutdown`
- `niructl update-shutdown`
- `niructl update-reboot`
- `niructl dnd on|off|toggle|status|meeting|hold [--minutes N|--until HH:MM]`
- `niructl audio status [--json]|outputs|sources [--json]|output ID|next|source ID|next|input ID|next|mute|mic-status [--json]|mic-mute [on|off|toggle]|mic-level up|down|set N|mic-test [SECONDS] [--json] [--keep]|volume up|down`
- `niructl bluetooth status|list|power on|off|toggle|connect MAC|disconnect MAC|scan [SECONDS]|pair MAC|forget MAC`
- `niructl proximity status|devices|set MAC|off|test [MAC]`
- `niructl place status [--json]|list|save NAME|set NAME KEY VALUE|delete NAME|rename OLD NEW|apply|watch [--quiet]`
- `niructl explain [--launcher]`
- `niructl idle on|off|toggle|status [MINUTES]|ignore COOKIE|APP`
- `niructl storage review [--json]|clean cache --yes`
- `niructl agent [--dry-run] TASK`
- `niructl task list [--json]|clear`
- `niructl windows rescue [--dry-run]`
- `niructl battery status [--json]|apply|full|limit`
- `niructl config get KEY|set KEY VALUE [--yes]|history|diff [N|--all]|undo [STEPS] [--yes]|restore N [--yes]|reset SECTION|KEY|all [--yes]`
- `niructl input status [--json]|apply|set-keyboard LAYOUT [VARIANT]|set-repeat DELAY RATE|set-pointer natural|tap on|off|toggle natural|tap|set-speed VALUE|cycle-speed|reset`

<!-- end generated: niructl -->

## Other programs

| Program | Most useful commands |
|---|---|
| `niruwm` | `--check-config`, `--version` |
| `nirubar` | `--check-config`, `--version`, `--modules [all\|add\|remove\|toggle\|move\|default]`, `--settings`, `--set KEY VALUE` (see [Arranging the bar](04-bar-and-quick-settings.md#arranging-the-bar)), `--timer status\|start\|pause\|toggle\|reset\|set N` (see [The timer](04-bar-and-quick-settings.md#the-timer)), `--drives list\|open\|eject`, `--menu memo\|copy\|copy-dictation\|mic-test\|display\|weather-place` (the small jobs the panel rows start) |
| `nirulauncher` | `--apps`, `--actions`, `--modes`, `--help` for every view; see [The launcher](05-launcher.md) |
| `nirulauncher --find QUERY [--json] [--kinds K,...] [--limit N]` | The search of NIRUPANEL without a window: the best answers across apps, settings, actions, commands, key bindings, clipboard and manual (`--kinds` adds `window`, `computer`, `notification`, `file`) |
| `nirunotify` | `--center` (the notification centre, a toggle), `--history`, `--open ID`, `--forget ID`, `--clear`, `--dnd on\|off\|toggle\|status\|meeting\|hold [--minutes N\|--until HH:MM]`, `--check-config`; see [The notification centre](10-sound-notifications-studio.md#the-notification-centre) |
| `niru-sessiond` | `status [--json]`, `restart TASK`, `tasks`, `--version`; the session helpers in one process (started with the session), see [The session helpers in one process](13-troubleshooting.md#the-session-helpers-in-one-process-niru-sessiond) |
| `nirugreet` | `show [--full\|--compact] [--style S] [--colors C] [--ascii] [--no-color] [--width N] [--time]`, `preview`, `info` (what it found: type, sensors, disks, warnings), `refresh` (the background checks), `--version`; see [The login banner and the terminal greeting](01-getting-started.md#the-login-banner-and-the-terminal-greeting) |
| `nirulock` | `--config`; see [Lock screen and screensaver](06-lock-and-screensaver.md) |
| `niruscreensaver` | `--config`, `--preview [SCENE]`, `--list`, `--settings`, `--set KEY VALUE`, `--shuffle add\|remove\|toggle SCENE`; see [Choose a scene](06-lock-and-screensaver.md#choose-a-scene) |
| `niruio` | `status [--json]`, `doctor [--brief\|--json] [--fix]`, `saved [--json]`, `reset KEY\|--silencing`, `heal [--login\|--force]`, `--window [TAB]`; see [NIRUIO](10-sound-notifications-studio.md#niruio-devices-programs-cameras-and-the-sound-doctor) |
| `nirushot`, `niruclip` | See [Screenshots and recording](07-screenshots-and-recording.md) |
| `nirulink` | `serve` (started with the session), `trust HOST\|--fleet\|--list\|--remove HOST`, `handoff [HOST]`, `pins [status\|list\|sync\|on\|off]` (pinned tabs on every paired machine, see [NIRULINK](12-extras.md#nirulink-pinned-tabs-on-every-machine)), `--version`; see [handoff](11-updates.md#take-over-another-machines-session-handoff) |
| `nirulayout` | Graphical layout picker (a second start closes it), `--list [--json]` (the layouts: name, label, key, description), `--version`; see [Pick a layout with NIRULAYOUT](02-windows-and-layouts.md#pick-a-layout-with-nirulayout) |
| `nirudisplay`, `niruwallpaper`, `niruthemeselector` | Graphical; see [Displays](09-displays.md) and [Themes and wallpapers](08-themes-and-wallpapers.md) |
| `nirusettings` | `[SECTION]`, `--show ID` (the window at one setting, selected), `--list [SECTION] [--json]`, `--get ID`, `--set ID VALUE` (a switch such as `nirux:autoupdate` takes `on` or `off`), `--reset ID`; see [NIRUSETTINGS](12-extras.md#nirusettings-settings) |

## See also

- [Key bindings](15-key-bindings.md)
- [Configuration reference](14-configuration-reference.md)
- [Keeping NIRUX up to date](11-updates.md)
