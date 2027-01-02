# Extras

Extras are optional NIRU applications with their own repositories and release cadence. This chapter explains how to install, update and remove them with `nirux extras`, then gives a short practical tour of each one, and ends with the small core tools NIRUWEBAPP, NIRUFETCH and NIRUSHARE.

## How extras work

All extras are native programs drawn directly on X11, like the core suite: NIRUNOTE, NIRUPRES and NIRUFLOW are no longer Python and Qt, NPLAY is no longer Python, and NIRUAMP, NIRUSEC, NIRUGAME and NIRUDICTATE no longer use a GPU toolkit. They open in a few hundredths of a second and use about 8 to 20 MB. Updating an extra from an older version replaces the old install and keeps your files and settings.

A normal `nirux install` never installs an extra: you ask for each one by name. Every NIRUX release pins one version of each extra in its `manifest`, beside the core components, together with the SHA-256 of what is downloaded. Most extras are *apps*: once selected, they live in the program generations like the core suite, so `nirux update` brings them to their pins and `nirux rollback` takes them back. A few are *vendor* extras that keep their own installer (see [Apps and vendor extras](#apps-and-vendor-extras)).

| Extra | Pinned | What it is | Status |
|---|---|---|---|
| [nirunote](#nirunote-markdown-editor-and-notes) | 1.4.0 | Markdown editor and notes: notes folder, links, search, spell checking, export | beta |
| [nirupres](#nirupres-presentations) | 3.1.1 | Presentation studio | beta |
| [nplay](#nplay-terminal-music-player) | 2.5.0 | Terminal music, radio and podcast player; also fully standalone | beta |
| [niruspot](#niruspot-spotify-engine-for-nplay) | 0.3.0 | NPLAY's local Spotify engine: a lean Spotify Connect receiver on the librespot crates (Premium); installed with NPLAY | alpha |
| [niruamp](#niruamp-graphical-frontend-for-nplay) | 0.12.0 | Graphical frontend for NPLAY with three retro skins (Classic, Phosphor, Hi-Fi Deck), a ten-band equalizer, a levelled spectrum and stereo VU meters (requires NPLAY) | alpha |
| [niruauvi](#niruauvi-audio-visualiser) | 0.4.0 | Audio visualiser (bars, mirror, scope, radial, Noir) in a window or a terminal, and the shared analysis service behind NIRUAMP's spectrum and meters and the lock screen's spectrum; installed with NIRUAMP | alpha |
| [niruflow](#niruflow-maintenance-and-cleanup) | 1.3.0 | Local maintenance and automation | alpha |
| [nirusec](#nirusec-firewall-and-security-overview) | 0.5.0 | Firewall, ports, updates, firmware and security overview | alpha |
| [nirugame](#nirugame-game-launcher) | 0.5.0 | Steam games, ROMs from your folders and RetroArch, and native games, with box art and optional SID music | alpha |
| [niruremote](#niruremote-remote-desktop) | 0.4.0 | Remote desktop over Tailscale and SSH: native viewer with sound, clipboard and files, own desktops, saved RDP, VNC and SSH connections | alpha |
| [nirudictate](#nirudictate-local-dictation) | 0.7.0 | Local speech-to-text dictation, voice commands, and voice messages to opencode | alpha |
| [docker-stacks](#docker-stacks-docker-in-the-terminal) | 1.0.1 | Docker Compose stacks, containers, images, volumes and networks in the terminal | beta |
| [niruprodrive](#niruprodrive-proton-drive-backup-and-sharing) | 0.5.0 | Proton Drive backups per computer, sending, fetching and links, with a tray cloud | alpha |
| [nirutoday](#nirutoday-today-at-a-glance) | 0.4.1 | Today at a glance in a teletext look: SMHI weather, Sveriges Radio news, VMA, electricity price, name day and calendar | alpha |
| [nirusid](#nirusid-sid-music-player) | 0.3.0 | SID music player with HVSC lengths and STIL, raster bars and a chip view; the default player for .sid files | alpha |
| [nirusys](#nirusys-system-monitor) | 0.3.0 | Retro system monitor: CPU, memory, disks, network, GPU, sensors, battery, processes and system panels with phosphor graphs, 24-hour history and alerts; full window, desktop widget or mini strip | alpha |
| [nirusettings](#nirusettings-settings) | 0.27.0 | The NIRUX settings in one retro window: theme, window manager, bar, lock screen, screensaver, sounds, key bindings, extras and updates, checked before they are written | alpha |
| [nirustore](#nirustore-updates-and-app-store) | 0.3.0 | Updates and app store in one retro window: system packages, NIRUX, the extras and Flatpak, with search across all of them as you type | alpha |
| [nirux-thegame](#nirux-the-game) | 0.3.2 | NIRUX, the game: an original C64-style shooter in eight sectors, starring the silent guardian NIRUX, with SID-style music, three play modes, gamepad support and crisp scaling on any screen | alpha |
| [nirux-ii](#nirux-ii-night-of-the-daemons) | 0.2.2 | NIRUX II - Night of the Daemons: the second NIRUX game, a gothic C64-style action platformer in seven stages where NIRUX follows NULL into the Undercroft | alpha |
| [nirux-iii](#nirux-iii-chambers-of-doom) | 0.1.2 | NIRUX III - Chambers of Doom: the third NIRUX game, a C64-style digging and falling-block puzzle game in ten growing chambers where NIRUX gathers the shards of ECHO, with a chamber editor | alpha |
| [nirux-iv](#nirux-iv-the-firewall) | 0.1.2 | NIRUX IV - The Firewall: the fourth NIRUX game, an original C64-style paddle and ball game in five zones of seven walls with a guardian each, where NIRUX and ECHO break the walls of the Static | alpha |
| [niruchess](#niruchess-retro-chess) | 1.0.1 | NIRUCHESS: retro pixel-art chess against the computer on five levels, two players at one computer, or over the local network and Tailscale, with chip sounds, a CRT look and the NIRUX theme | beta |
| [nirutank](#nirutank-retro-artillery) | 1.0.0 | NIRUTANK: retro hidden-grid artillery on land with terrain that hides and protects, a campaign of fifteen missions that unlocks new vehicles, the computer on three levels, two players at one computer, or the local network and Tailscale, with chip sounds, a radar look and the NIRUX theme | beta |
| [nirux-audio](#nirux-audio-audio-plugins) | 0.70.0 | NIRUX AUDIO: forty-two audio plugins for REAPER and every Linux DAW (CLAP, VST3, LV2) with the NIRUX look: tape, reverb, convolution, delay, EQ, modulation, distortion, lo-fi, vocal chain, pitch correction, NAM amp modeler, gate, compressor, mastering, mix assistant, console channel strip, dark effects, utility and meters, audio repair, drawn shapes and trance gate, reference tracks, two synthesizers, choirs and strings, keyboard instruments, a drone generator, a sampler, a drum machine, sampled acoustic drums, a dark ambient scene console, a four-track composing instrument, eroding tape loops, a slow generative MIDI composer, big ambient percussion, a dark modal instrument where the room is the instrument and a tuner, plus NIRUDAW, a lean DAW with every plugin inside it, the NIRUMASTERLAB mastering app, the NIRUDAMB live app, the NIRU 4T DARKNESS app, the NIRUPULSE app, the NIRUDRONE app and the NIRUSVARTSYNTH app, which keep one tempo together with NIRU SYNC | alpha |
| [nirunanok2](#nirunanok2-korg-nanokontrol2) | 0.2.1 | NIRUNANOK2: the KORG nanoKONTROL2 for the desktop (volumes, per-program volume, NPLAY, NIRUAMP's equalizer, brightness, night light, workspaces, Do not disturb, NIRUDICTATE) and for REAPER or NIRUDAW while one of them has the focus, with soft takeover, status lights and a settings app with a live picture of the box | beta |
| [niruvault](#niruvault-daw-projects-on-every-computer) | 0.3.2 | NIRUVAULT: REAPER and NIRUDAW projects and sample libraries the same on every computer through your own server over SSH: whole projects swapped in at once, every version kept, conflicts keep both, "open on HOST" warnings in REAPER and NIRUDAW, a window, the command line and a bar module | beta |
| [reaper-suite](#reaper-suite-reaper-and-realtime-audio) | 1.9.0 | Installs and updates REAPER, SWS and ReaPack, sets recording defaults, studio keys, an FCB1010 pedal layout, NIRUVAULT project sync in REAPER and NIRUX Auto Color (tracks coloured by name prefix), and tunes the computer for realtime audio: realtime group and limits, rtkit, PipeWire profile, USB audio kept awake | beta |
| [nirux-reapertheme](#nirux-reapertheme-reaper-theme) | 0.5.0 | REAPER themes in the colours of the NIRUX theme: NIRUX and NIRUX Vintage (drawn like the NIRUX AUDIO plugins, Vintage with backlit cream meters) NIRUX Studio (flat and modern) and NIRUX Studio Wood (Studio with the plugins' walnut or ebony cheeks), NIRUVU needle VU meters per channel, and menus and dialogs in the theme colours; keeps an installed Reapertips layout | alpha |
| [ddc](#ddc-external-monitor-brightness-ddcci) | distribution package | External monitor brightness over DDC/CI: ddcutil, the `i2c-dev` module and i2c access, so `niructl brightness` and the bar dim an external monitor; opt-in | beta |

### Install, update and remove

```sh
nirux extras list                      # NAME, PINNED, INSTALLED, SELECTED
nirux extras status                    # the same table
nirux extras install niruflow          # install one (or several: install nplay niruamp)
nirux extras install                   # install every selected extra
nirux extras update                    # bring selected extras to the pinned versions
nirux extras select niruflow           # remember a choice; an app arrives with the next update
nirux extras unselect niruflow         # stop updating it; nothing is removed
nirux extras uninstall niruflow        # remove it; keeps its data
nirux extras uninstall niruflow --purge
```

`nirux extras` is run by nirux-core, the update core every NIRUX generation carries. When several vendor extras need an update, their archives download together (four at a time) before the installers run one after the other; an archive checked once stays in the content store until the next update cleans it, so installing the same version again needs no download. Without nirux-core (`NIRUX_CORE=off`, or a NIRUX older than 0.13.0) `nirux extras` stops with "nirux extras needs nirux-core"; run `nirux update` first.

What happens on `install` for an app:

1. It is selected (with the apps it needs: NIRUAMP brings NPLAY) in `~/.local/share/nirux/extras-selected`.
2. NIRUX builds a new program generation of the installed release: the active one plus the app. The app's files come from its GitHub release, checked against the pin before anything is used: the release's `SHA256SUMS` (pinned itself) for apps that publish single files, or the prebuilt bundle `NAME-VERSION-x86_64-linux.tar.gz` and the checksum of every file in its `MANIFEST`. No installer script is run. Every program must report the pinned version.
3. The new generation is activated with the one switch every update uses. The app's desktop entry, icon, MIME type or data folder are links in `~/.local/share` that point into the active generation, so they change together with the program.

`nirux update` stages the selected apps of the new release in the same way, and an app whose version did not change is copied from the installed generation instead of downloaded. `nirux rollback` takes the apps back to the previous generation, desktop entries included. `uninstall` (also spelled `remove`) activates a generation without the app and unselects it; its data stays, and `--purge` also runs the app's own `uninstall.sh --purge` from the pinned source for its data (NPLAY, NIRUAMP, NIRUPRES, NIRUFLOW, NIRUREMOTE, docker-stacks and NIRUTODAY support it).

A few apps need more than files in your home:

- **NIRUSEC** installs its privileged helper (`/usr/local/libexec/nirusec-helper`) and PolicyKit action, and **NIRUREMOTE** copies of `niruremote` and `niruremote-desktop` in `/usr/local/bin` (for SSH peers; the viewer `niruremote-viewer` stays in your home), with sudo. These system files follow the active generation too: a rollback puts the earlier ones back.
- **NPLAY** needs mpv and **NIRUSEC** ufw and PolicyKit: the update installs them with the other runtime packages (the nightly update leaves them for the next `nirux update`, as it does with every root step).
- **NPLAY** gets `~/.config/nplay/config.ini` from its example once, when you have none.
- **NIRUCHESS** and **NIRUTANK** ask for sudo once when the firewall (NIRUSEC, ufw) is on, to allow network games from the local network (see [NIRUCHESS](#niruchess-retro-chess) and [NIRUTANK](#nirutank-retro-artillery)).

An app whose release cannot be used (a checksum that does not match its pin, a download that fails) never stops a NIRUX update: the installed version stays, and the update says so.

The bar's update module tracks the NIRUX release; the apps come with it. `nirux extras update` is still there for vendor extras and makes the active generation match the selection.

### Apps and vendor extras

Apps (in program generations): nirunote, nirupres, nplay, niruspot, niruamp, niruauvi, niruflow, nirusec, nirugame, niruremote, docker-stacks, nirutoday, nirusys, nirusettings, nirustore, nirux-thegame, nirux-ii, nirux-iii, nirux-iv, nirux-reapertheme, niruchess, nirutank, nirunanok2 and niruvault. The first twelve, NIRUCHESS, NIRUTANK, NIRUNANOK2 and NIRUVAULT publish their programs as single files (NIRUREMOTE 0.3 has three: `niruremote`, `niruremote-viewer` and `niruremote-desktop`, built against glibc on Ubuntu 22.04 and need glibc 2.34 or newer and libstdc++); the others prebuilt bundles built on Debian 12, which need x86_64 and glibc 2.34 or newer.

Vendor extras keep their own installer, run from the pinned source as before, because what they install cannot live in a program generation:

- **NIRUSID** is built on the computer because it links the system's libsidplayfp.
- **reaper-suite** installs REAPER and tunes the system for realtime audio.
- **NIRUX AUDIO** installs plugins into `~/.clap`, `~/.vst3` and `~/.lv2` and files into the REAPER folder. It installs its prebuilt bundle (checked against the pin) when the computer is x86_64 with glibc, and builds from the pinned source otherwise or with `NIRUX_EXTRAS_FROM_SOURCE=1`.
- **NIRUDICTATE** starts its background service and is published as a glibc bundle with its own checksum file.
- **niruprodrive** downloads Proton's Drive command-line program (about 100 MB) and starts its tray service.

Each can become an app once its release publishes single files.

One extra is neither: **ddc** sets up the computer for external monitor brightness with the distribution's own `ddcutil` package, so the manifest pins nothing for it and `nirux extras update` leaves it alone (see [ddc](#ddc-external-monitor-brightness-ddcci)).

### Consent and sudo

Vendor installers may install runtime packages and ask for `sudo`; read their output.

- **In a terminal** the installer asks before installing packages, as usual.
- **Without a terminal** (a deployment script, a graphical update) nobody can answer, so NIRUX sets `NIRUX_ASSUME_YES=1`: asking NIRUX for the extra is the consent.
- **Without a terminal and without a password held by NIRUX**, an extra that needs `sudo` fails at once with "this extra needs sudo, and there is no terminal to ask for the password". It does not try, because each failed sudo counts toward `pam_faillock`, and three failures lock the account (screen lock included) for ten minutes. Run `nirux extras install NAME` in a terminal instead.

NIRUX never deletes an extra's user data when you unselect it. The full description is in [docs/EXTRAS.md](https://github.com/nirucon/nirux/blob/main/docs/EXTRAS.md).

## NIRUORG left the suite

NIRUORG was replaced by NIRUFM, the file manager that ships with NIRUX
(`Super+Shift+F`, see [Getting started](01-getting-started.md#files-and-folders)).
`nirux extras update`, which the nightly update runs, removes an installed
NIRUORG with its own uninstaller. Its settings in `~/.config/NIRU` and
`~/.config/niruorg` are left in place.

## NIRUNOTE: Markdown editor and notes

A small, quiet editor and viewer for plain Markdown files with a styled preview, and from 1.4 a notes app: a notes folder with today's note, `[[links]]` between notes, backlinks, tags, templates and search over every note, built-in Swedish and English spell checking, table editing, pasted pictures and export to PDF, HTML and Word. Find and replace, an outline and crash recovery as before. No accounts, no cloud. Status: beta.

The preview renders CommonMark and GitHub Markdown: nested lists and quotes, task lists, aligned tables, strikethrough, footnotes, reference links, bare URLs, GitHub alerts (`> [!NOTE]`, `[!TIP]`, `[!IMPORTANT]`, `[!WARNING]`, `[!CAUTION]`) and fenced code highlighted in the theme colours (skipped above 300k characters). Long lines and wide tables wrap. Local images are scaled to the page; remote images load in the background while visible (turn them off with **Remote images in Preview** in Preferences). Raw HTML is not run: a small formatting subset such as `kbd`, `sub`, `sup` and `mark` is kept. Relative Markdown links and `[[wiki links]]` open in the same window, `#anchor` links scroll, and `Alt+Left` goes back. The manual (`nirux manual`) opens in NIRUNOTE as a read-only viewer at the chosen heading.

```sh
nirux extras install nirunote
nirunote                 # reopen the last document (if enabled in Preferences)
nirunote notes.md
nirunote --new
nirunote --focus         # start in focus mode
nirunote --scratchpad    # a separate scratch note
nirunote --daily         # today's note in the notes folder
nirunote --search "kitchen"              # search every note
nirunote README.md --read-only           # viewer: no editing, saving or recovery data
nirunote notes.md --heading "Next steps" # open at a heading (title, part of it, or #slug)
nirunote notes.md --preview              # start in Preview
nirunote --export pdf notes.md           # notes.pdf; also html and docx, -o OUT
nirunote --check-spelling notes.md       # list the unknown words
```

### Spell checking (Swedish and English)

NIRUNOTE checks spelling itself; it needs only a Hunspell dictionary, not the `hunspell` program. NIRUX installs the Swedish and English dictionaries with the desktop packages (`hunspell-sv` and the English one on Debian and Void; on Arch, which has no Swedish package, `nirux update` puts the pinned LibreOffice dictionary, checked by SHA-256, in `/usr/share/hunspell`).

The language is chosen per note: automatically from the words in it (Swedish or English), or by hand in the spelling menu, and remembered for that file. Click the spelling text in the status line (or **Edit → Spelling…**) for the menu: spell checking on or off, Automatic, each installed dictionary, and Install Swedish or English when one is missing.

When a dictionary is missing the status line says **Spelling: Swedish not installed, click to install**. One click offers:

- **Install**: the distribution's package with a graphical password prompt (pkexec). On Arch the dictionary is downloaded and checked instead, without a password.
- **For me only**: the same pinned, checked download into `~/.local/share/nirunote/dictionaries`, no password.

From a terminal:

```sh
nirux spell                      # what NIRUNOTE finds
nirux spell install sv           # the package (sudo); Arch: the pinned download
nirux spell install sv --user    # into your home folder, no sudo
nirunote --install-spelling sv   # the same without NIRUX (also --user)
nirunote --spell-status
```

Wrong words get a wavy underline; the context menu (`Shift+F10` or right click) has suggestions, **Add to dictionary** and **Ignore**. Your words are in `~/.local/share/nirunote/dictionaries/personal.txt`.

### The notes folder

Notes live in `~/Notes` (change it in **Preferences**, Notes folder). The first time it is used, NIRUNOTE makes it with `Templates/Daily.md` and `Templates/Meeting.md`.

The launcher (`Super+P`) has two entries of its own for the notes folder: **Today's note** and **Search notes**.

- **Today's note** (`Ctrl+D`, `nirunote --daily`): `Daily/YYYY-MM-DD.md` from the Daily template, with links to yesterday and tomorrow.
- **Links**: type `[[` for a list of the notes and pick one, or type a new name. `[[Note#Heading]]` links to a heading and `[[Note|text]]` shows other text. `Ctrl+Enter` or `Ctrl`+click follows the link under the cursor (also Markdown links and web addresses); a link to a note that does not exist yet makes it. Renaming a note offers to update the links to it.
- **Backlinks** (`Ctrl+Shift+B`): the notes that link to this one; `Enter` opens one at the line.
- **Tags**: `#tags` anywhere in a note; **Notes → Tags…** lists them with counts, and `Enter` searches for one.
- **Search** (`Ctrl+Alt+F`): words or `"a phrase"` in every note, names first, results as you type; `Enter` opens the note at the line with the word selected.
- **Templates** (`Ctrl+Alt+N`, or **Notes → Insert template…**): any note in `Templates/`. `{{title}}`, `{{date}}`, `{{time}}`, `{{weekday}}`, `{{yesterday}}`, `{{tomorrow}}` are filled in and `{{cursor}}` is where the cursor starts.

### Tables, pictures and export

- **Tables**: `Ctrl+Alt+T` inserts a table, or aligns the columns of the table under the cursor. `Tab` and `Shift+Tab` move between cells and select the cell's text; `Tab` after the last cell adds a row, and so does `Ctrl+Alt+Enter`. **Edit → Table** adds and deletes rows and columns.
- **Pictures**: paste a picture with `Ctrl+V` (a screenshot from NIRUSHOT, say) into a saved note: it is stored beside the note in `NOTE.assets/` and linked at the cursor. Picture files dropped on the window are copied there too.
- **Export**: **File → Export** to PDF, HTML or Word (DOCX), or `nirunote --export pdf|html|docx FILE`. No LibreOffice or other program is used. The PDF looks like the Preview (A4, Nirufont, clickable links, an outline of the headings, page numbers); the HTML is one file with the pictures inside; the DOCX uses Word's heading, list, code, quote and table styles.

| Keys | Action |
|---|---|
| `Ctrl+N` / `Ctrl+O` / `Ctrl+P` | New / open / Quick Open |
| `Ctrl+S` / `Ctrl+Shift+S` | Save / Save As |
| `Ctrl+Shift+E` | Toggle Edit and Preview |
| `Ctrl+F` / `Ctrl+H` | Find (in the Preview when it is shown) / replace |
| `F3` / `Shift+F3` | Find next / previous (`Esc` closes the find bar) |
| `Alt+Left` | Back, after following a link |
| `Ctrl++` / `Ctrl+-` / `Ctrl+0`, `Ctrl`+wheel | Zoom in / out / reset |
| `Ctrl+B` / `Ctrl+I` / `Ctrl+K` | Bold / italic / link |
| `Ctrl+Shift+X` | Toggle a checkbox |
| `Ctrl+G` / `Ctrl+Shift+O` | Go to heading / outline (also in the Preview) |
| `Ctrl+D` | Today's note |
| `Ctrl+Alt+F` | Search notes |
| `Ctrl+Shift+B` | Backlinks |
| `Ctrl+Alt+N` | New note from a template |
| `[[` | Link to a note |
| `Ctrl+Enter`, `Ctrl`+click | Follow the link under the cursor |
| `Ctrl+Alt+T` / `Ctrl+Alt+Enter` | Insert or align a table / add a table row |
| `Tab` / `Shift+Tab` | Next / previous table cell; indent / outdent a list item |
| `Ctrl+Shift+P` | Command palette (every command above is there too) |
| `F11` | Focus mode |
| `Ctrl+Shift+F` | Toggle floating window |
| `F1` | Show every key (`?` too, in the Preview) |
| `/` | Find, in the Preview |
| `Ctrl+Q`, `Ctrl+W` | Quit |

With **Follow NIRUX** the colours come from the window manager's theme and change with it at once; `kitty.conf` is only read when no NIRU theme can be found.

Settings are in **View** and **View → Preferences…**; the default save folder is `~/Documents` and the notes folder `~/Notes`.

- Preferences: `~/.config/NIRU/NIRUNOTE.conf`
- Scratch note and recovery: `~/.local/state/nirunote/`
- Your dictionaries and words: `~/.local/share/nirunote/dictionaries/`

Full documentation: [github.com/nirucon/nirunote](https://github.com/nirucon/nirunote).

## NIRUPRES: presentations

A keyboard-oriented presentation studio: 25 slide layouts, 17 slide themes, speaker notes, a presenter window and an audience window on the screen you choose, PDF and image-based PPTX export, and Talk mode, which records the slides, your voice and a small camera picture with NIRUCLIP and writes a chapter per slide. Every deck is one `.nirupres` file with its images inside. Status: beta.

```sh
nirux extras install nirupres
nirupres                                  # the editor
nirupres --present deck.nirupres          # present from the start
nirupres --talk deck.nirupres             # present and record (slides-camera, slides, camera or auto)
nirupres --export-pdf deck.nirupres out.pdf
nirupres --check-config
```

| Keys | Action |
|---|---|
| `Ctrl+Enter` | Add a slide |
| Arrows, `Page Up` / `Page Down`, `Home` / `End`, `Enter` | Move the highlight and choose in the grid dialogs (*Choose layout* and the presentation overview; the overview starts on the current slide) |
| `Ctrl+D` | Duplicate the slide |
| `Alt+Up` / `Alt+Down` | Move the slide |
| `Ctrl+K` | Command palette |
| `Ctrl+Shift+E` | Export to PDF |
| `F5` / `Shift+F5` | Present from the current slide / from the start |
| `Right`, `Space` / `Left` | Next / previous slide while presenting |
| `B` / `W` | Black / white screen |
| `S` / `F` / `Z` | Spotlight / focus reveal / zoom; `[` `]` size them. Aim with the mouse over CURRENT in the presenter view (a click pins) |
| `C` / `P` | Curtain / pause |
| `Esc` | End the presentation |
| `Ctrl+-` / `Ctrl++` | Smaller / larger speaker notes in the presenter view |

### Presenting in Teams, Meet or Zoom

Share the **window**, never the entire screen. In the browser's share dialog
choose the **Window** tab and the window named `AUDIENCE · share this ·
NIRUPRES`. The presenter view is called `PRIVATE presenter · do not share` and
has a red "PRIVATE · NOT FOR SHARING" bar, also in the dialog's thumbnail.

- **One screen (laptop):** F5 asks for *Laptop presenter* (the presenter view
  fills the screen and the 16:9 audience window waits behind it, still shared
  live) or *Slides only*. "Remember my choice" keeps the answer.
- **Docked:** the audience window goes full screen on the other screen and the
  presenter view stays on yours.
- **Share check:** before an online presentation NIRUPRES says which window to
  pick and flashes a green "SHARED WINDOW · AUDIENCE" frame on it for 5 s.
  The timer starts when you press Start.
- **Switch workspaces freely.** NIRUWM keeps the audience window live for the
  share while you look at other workspaces (`_NIRUWM_KEEP_MAPPED`); nothing
  from them reaches the audience. Come back to NIRUPRES to change slides; the
  presenter view has the keyboard at once.
- **Presenting mode:** NIRUPRES runs `niructl present on`, which turns on Do
  Not Disturb and hides the private bar modules (`[bar] presenting_hide`);
  both come back when the presentation ends, also if NIRUPRES crashes.
- **Fades:** the show fades in from black when it starts (online: after
  *Start presenting*) and out to black at the end; `Esc` again closes at once.
  Next on the last slide fades to black; Next or `Esc` ends, Previous goes
  back. CURRENT in the presenter view shows the fades, transitions and the
  spotlight exactly as the audience sees them.
- The presenter view shows the current and next slide, a large timer with
  pace, the clock, `x / y` and the speaker notes (at least a third of the
  height; `A−`/`A+` sizes are remembered).

### Talk mode: record a talk

*(NIRUPRES 3.1, NIRUCLIP 0.14)* **TALK** in the toolbar (or `Ctrl+K`, *Talk · record a talk…*) asks what to record and then presents from the first slide while NIRUCLIP records:

- **Slides + microphone + small camera** (the default when a camera is connected): the camera sits in the bottom-right corner, 16 % of the picture height, rounded with a thin accent border, so it stays clear of the slide content.
- **Slides + microphone.**
- **Camera + microphone (no slides).**
- **Include the sound of videos in the slides** also records the computer's sound (all of it; Do Not Disturb is on while you present).

Only the slides are recorded, never the presenter view with your notes, timer and next slide. NIRUCLIP records the audience window by its window id, not the screen. On one screen your presenter view fills the screen and the slides go to an off-screen recording stage of 1080 lines in the deck's aspect, so the video is a clean 1080p whatever the laptop's resolution; with two screens the projector window is recorded. The presenter view shows a red **● REC** badge with the recording time (amber **NOT RECORDING** with the reason if it stops) and your live camera picture in CURRENT, where and as large as it is in the video. The presenter clock starts with the recording.

**■ END AND SAVE TALK** or `Esc` ends the talk. The recording is `~/Videos/NIRUPRES-DECK-TIMESTAMP.mkv`, with a chapter per slide change (from 0:00) in `.chapters.json` and `.srt` beside it. Talk mode needs NIRUCLIP 0.14 or newer and refuses to record with an older one instead of recording the screen. From a terminal: `nirupres --talk deck.nirupres [slides-camera|slides|camera|auto] [--video-sound]` (the old names `screen-camera`, `screen-mic` and `camera-mic` still work).

Text in a layout shrinks until it fits and is never drawn outside its box;
when it still does not fit it ends with "…", and lists say "+N more". Deck
health marks such slides with an orange **FIT** badge. New layouts: CODE,
IMAGE + CAPTION and THREE COLUMN (columns separated by `|||`); TABLE wraps its
cells.

There is no config file to edit; choices are stored as small JSON files in `~/.local/share/nirupres/`. Talk recordings go to `~/Videos/` (`NIRUPRES_TALK_DIR` changes that). Talk mode needs NIRUCLIP, which is alpha. Video slides play through mpv (web videos through yt-dlp); without mpv the poster frame is shown. Full documentation: [github.com/nirucon/nirupres](https://github.com/nirucon/nirupres).

## NPLAY: terminal music player

A keyboard-first terminal player built around mpv: your local library, Navidrome/Subsonic, Spotify (Premium, optional), YouTube audio and Sveriges Radio, with a queue, playlists, a CAVA visualizer, MPRIS media keys and local listening statistics. It is completely standalone: it needs no NIRUX, no X11 and runs over SSH. Status: beta.

```sh
nirux extras install nplay
nplay                    # start the player in a terminal
nplay "search terms"     # start and search
nplay --doctor           # check dependencies, configuration and privacy
nplay --scan             # rescan the local library
```

| Keys | Action |
|---|---|
| `b` / `/` / `Ctrl+P` | Browse / search / Universal Quick Find |
| `Ctrl+N` | Now Playing |
| `Space` | Pause or resume |
| `n` / `p` | Next / previous track |
| `+` / `-` / `m` | Volume up / down / mute |
| `a` | Add to the queue |
| `s` / `x` | Cycle shuffle / repeat |
| `t` | Theme chooser |
| `?` | Help for the current view |
| `Q` | Quit |

The media keys (`XF86AudioPlay`, `XF86AudioNext`, ...) control NPLAY through MPRIS.

- Settings: `~/.config/nplay/config.ini` (music folders in `music_dirs`, default `~/Music`); most can be changed live under **Browse → Settings**
- Credentials: `~/.config/nplay/secrets.ini` (0600)
- Icons: `icons = auto` in `config.ini` (the default) uses Nirufont icons when Nirufont Mono is installed and NPLAY does not run over SSH; `nirufont` always, `unicode` never (set it if your terminal shows boxes)
- Library, playlists, statistics: `~/.local/share/nplay/`

Full documentation, all keys and the configuration reference: [github.com/nirucon/nplay](https://github.com/nirucon/nplay).

## NIRUSPOT: Spotify engine for NPLAY

NPLAY plays Spotify on this computer through NIRUSPOT, a small Spotify Connect receiver built on the librespot crates. It comes with NPLAY: `nirux extras install nplay` (or NIRUAMP) selects it too, and `nirux update` keeps it at its pin on Arch, Debian and Void alike. It needs Spotify Premium, has no window and opens no network port; NPLAY starts and stops it.

Once per computer: in NPLAY open **Spotify → Local playback → AUTHORIZE** (NIRUAMP: **Settings → Sources → Spotify**) and accept in the browser. The reusable login is stored in `~/.local/share/nplay/spotify-local/system-cache/credentials.json` (0600) and reused at every start, so reboots, suspend, network loss and updates need no new sign-in. `nplay --doctor` shows the engine in use and whether the login is stored (never its content).

```sh
niruspot --version
niruspot --test-tone 2          # is the audio output working? (no Spotify login)
nplay --doctor                  # "local engine niruspot ...", "spotify login ...", "spotify tune ..."
```

Each computer is its own Spotify Connect device, named after it (`NPLAY othala`; `spotify_local_name_host = false` in `~/.config/nplay/config.ini` keeps the bare name), so `nirux handoff` can move Spotify playback between computers with Spotify Connect, mid-track.

**Authorize once for all your computers.** After AUTHORIZE on one computer, copy that login to your other NIRUX computers over SSH:

```sh
nplay --share-spotify-login void3 niruxwork     # checked there before it is kept
nplay --unshare-spotify-login void3             # remove it there again
```

The login is as sensitive as your Spotify password: it is only copied when you run the command, only to the hosts you name, only inside SSH (never in process arguments or logs), written 0600, and kept on the other computer only after NIRUSPOT signed in with it there under that computer's own device id (a refused login is deleted again). Spotify's reusable login is not tied to one device id (checked 2026-12-10 with `niruspot --check-login` on another device name), so a shared login works on every computer and renaming a device needs no new authorization. A computer that has its own login keeps it unless you add `--force`. `nirux sync` and snapshots never copy it; a NIRUX backup with `what = "home"` holds it only inside the age-encrypted copy. To invalidate every copy at once, choose **Sign out everywhere** on Spotify's account page (and change the password if a computer was lost), then authorize again on one computer.

**Volume normalization** is on by default, as for local files: NPLAY's `normalization` and `normalization_mode` (auto: album gain while an album plays in order, track gain otherwise) also apply to Spotify, and `spotify_normalization_pregain` (dB, default 0) adds gain. Each track's gain is capped by its peak, so loud masters never clip.

**Sleep when nothing plays.** After `spotify_local_sleep_after` minutes without playback (default 10, `0` = never) NIRUSPOT leaves Spotify and closes its connection: no network traffic and no wakeups. NPLAY wakes it when you press play; it reconnects in about a second and plays on where it was. While it sleeps the computer is not in other Spotify apps' device lists. While paused NIRUSPOT also closes the audio output, so the sound card can suspend.

**The time you see is the time you hear.** While this computer's receiver plays, NPLAY (2.3 and later) takes the position from NIRUSPOT (0.3 and later) itself: the position that reaches the speakers, corrected for the sound server's buffer, also right after a seek, a pause, a resume or a new track. NPLAY's and NIRUAMP's clocks then match the music within a few milliseconds, and a pause on the receiver shows at once. When Spotify plays on another device (a phone, a speaker), the position comes from Spotify's Web API as before. NIRUSPOT asks for a 40 ms output buffer instead of the sound server's default (about 145 ms, played in 105 ms blocks), so the visualisers also follow the music closely; `spotify_local_output_buffer` (ms, 10 to 500, `0` = the server's default) in `~/.config/nplay/config.ini` changes it. Raise it only if Spotify crackles on a very busy computer. `nplay --doctor` shows where the position comes from.

Audio goes to PipeWire or PulseAudio, with ALSA as the fallback. NPLAY prefers `niruspot` and uses a distribution `librespot` only when NIRUSPOT is missing; `spotify_local_engine = librespot` in `~/.config/nplay/config.ini` forces librespot. NIRUSPOT is an unofficial client, like librespot. Source and details: [github.com/nirucon/niruspot](https://github.com/nirucon/niruspot).

## NIRUAMP: graphical frontend for NPLAY

A compact, Winamp-inspired window with an LED clock, a spectrum display, a playlist and a fullscreen visual mode. It is not a second player: NPLAY does the playback, and NIRUAMP talks to its local control service. `nirux extras install niruamp` installs or updates the pinned NPLAY first. Status: alpha.

```sh
nirux extras install niruamp
niruamp                  # or NIRUAMP in the launcher
```

NIRUAMP connects to a running `nplay --serve`, or starts one itself. A second launch brings the existing window forward.

| Keys | Action |
|---|---|
| `Space` | Play or pause |
| `N` / `P` | Next / previous |
| `S` | Stop |
| `Left` / `Right` | Seek 5 s (`Shift`: 30 s) |
| `+` / `-` / `M` | Volume / mute |
| `/` or `Ctrl+F` | Search |
| `1` to `5` | Playlist, queue, browse, settings, about |
| `W` / `T` | Windowshade / always on top |
| `F11` | Fullscreen visual mode (`Esc` leaves it) |
| `K` | Next skin |
| `V` | Spectrum on or off |
| `E` | Equalizer tab |

The theme follows NIRUX live; **Settings → Theme → NIRUAMP Classic** is the standalone look.

**Skins.** NIRUAMP has three skins, all taking their colours from your NIRUX theme (the accent lights the LEDs, lamps and highlights, the foreground colours the text):

- **Classic**: the hardware panel with an LED clock, a spectrum with peak caps, and shuffle and repeat lamps.
- **Phosphor**: a green CRT operator console with scanlines, a glowing seven-segment clock and a monospaced readout. A colourful theme accent tints the phosphor; a grey accent leaves it green.
- **Hi-Fi Deck**: a brushed-metal cassette deck. The cassette label shows the track, the reels follow the position, the display shows the time and a 16-band analyser, and two VU meters show the left and right levels (from NIRUAUVI; without it, the low and high halves of the spectrum).

`K`, the skin button in the deck or **Settings → Appearance → Skin** switches; the choice is saved as `skin` (`classic`, `phosphor` or `hifi`) in `~/.config/niruamp/config.toml`.

**Welcome sound.** A short welcome sound plays the first time NIRUAMP starts after you log in, at 35 % by default; later starts in the same login are silent. **Settings → Appearance → Welcome sound** sets Off, 20, 35, 50, 75 or 100 %, and **TRY** plays it. The keys are `startup_sound` and `startup_sound_volume`.

**Equalizer.** The **EQ** tab (`E`) has ten bands (31 Hz to 16 kHz, -12 to +12 dB), a preamp, presets (Flat, Bass boost, Treble boost, Vocal, Loudness, Rock, Electronic, Classical), AUTO GAIN against clipping and a live response curve. It works for everything NPLAY plays, Spotify through NIRUSPOT included: a small helper runs a PipeWire filter ("NIRUAMP EQ") and sends only NPLAY's streams through it, so other programs are not affected. Off or flat, nothing runs. NPLAY marks every stream it plays (mpv, NIRUSPOT) with `nplay.stream = true`, and mpv's stream is named NPLAY in mixers, so the EQ finds NPLAY's music whatever started the player (NPLAY 2.2.1 with NIRUAMP 0.9.1). It needs PipeWire with WirePlumber 0.5. Saved under `[eq]` in `~/.config/niruamp/config.toml`; `niruamp eq-apply` applies it from a script.

**Visualiser.** With NIRUAUVI installed (it comes with NIRUAMP), the spectrum and the VU meters come from NIRUAUVI's shared analysis service: the same capture serves the lock screen and NIRUAUVI's own window, and nothing wakes in silence. Without it, the spectrum comes from CAVA through NPLAY (`visualization_source = "nplay"` keeps that path). NIRUAMP shows the spectrum on a decibel scale around a level that adapts slowly to the music, so quiet and loud recordings both fill the display without sticking at the top; bars fall back smoothly and leave small peak caps. With NIRUAUVI every analysis frame is placed by the time its audio was captured and the bars are drawn on an even clock, gliding between frames, so they keep pace with what you hear instead of stepping when audio arrives in bursts. **Settings → Visualization** sets the frame rate (60, 30, 20 or 15 fps; CAVA through NPLAY stays at most 30), **Smoothing** (`visualization_smoothing`: `calm`, the default, `balanced` or `direct`) and whether the spectrum pauses while the window is hidden. The LED clock runs from the moment NPLAY measured the position and glides over small corrections instead of jumping; seeks, pauses and new tracks show at once. Nothing is drawn while paused, silent or hidden. Preferences are in `~/.config/niruamp/`, window state in `~/.local/state/niruamp/`. Full documentation: [github.com/nirucon/niruamp](https://github.com/nirucon/niruamp).

## NIRUAUVI: audio visualiser

A smooth audio visualiser for whatever the computer plays, drawn on X11 or in a terminal, and the shared analysis service that NIRUAMP, NIRULOCK and NIRUSCREENSAVER read their spectrum from. `nirux extras install niruamp` brings it along; `nirux extras install niruauvi` installs it alone. Status: alpha.

```sh
niruauvi                  # a window (or NIRUAUVI in the launcher)
niruauvi --terminal       # in the terminal: kitty graphics where available, else text
niruauvi --style noir     # bars, mirror, scope, radial or noir
niruauvi --smoothing balanced  # calm (the default), balanced or direct
niruauvi levels           # one line per frame: left and right level and peak
```

| Keys | Action |
|---|---|
| `S` / `Tab` / `Right` | Next style (`Shift` or `Left`: previous) |
| `1` to `5` | Bars, mirror, scope, radial, Noir |
| `C` | Peak caps on or off |
| `F` / `F11` | Fullscreen |
| `?` / `F1` | Help |
| `Esc` / `Ctrl+Q` | Quit |

**Styles.** *Bars* are stereo bars with peak caps and a soft reflection; *mirror* puts left above and right below the middle line; *scope* is the waveform with a phosphor trail; *radial* is a ring of bars around a disc that breathes with the bass; *Noir* is a calm, slow line made for the lock screen. All take their colours from the NIRUX theme, and the last style is remembered.

**The service.** The first program that asks starts `niruauvi daemon`, which captures the default output's monitor (PulseAudio or `pipewire-pulse`), analyses it once and sends every program its own frames over a socket in `$XDG_RUNTIME_DIR/niruauvi/`. It exits a few seconds after the last program leaves. In silence it sends nothing, so nobody wakes up, and the capture slows down after a few seconds. It never records or stores sound. Measured against CAVA on the same machine it is smoother, about 60 ms quicker and uses half the CPU and memory (docs/BENCHMARKS.md in the repository).

**Motion and cost (0.2).** The window moves like the lock screen's spectrum: frames are placed on the audio's own time line and drawn on an even 60 fps clock, so beats show at once and small flicker settles (`smoothing`: `calm`, `balanced` or `direct`). Only what changed is redrawn. At full HD and 60 pictures a second bars, mirror and Noir use under a tenth of one core (0.1 used about two thirds); scope and radial, which change most of the picture every frame, about a third. In silence nothing is drawn.

**In a terminal (0.4).** `niruauvi --terminal` in NIRUTERM 0.8.0 or kitty fills the whole window, also right after a resize, and is as sharp as the window: the picture has the terminal's own pixel size up to about full HD (a larger terminal gets a full HD picture of the same shape that the terminal enlarges); before it was half the cell resolution and at most 640x400. It runs at the configured `fps` (60 by default; it was held to 30), draws only what moved and sends nothing while nothing moves. The frames go through four files in `$XDG_RUNTIME_DIR` that are written over in place and removed when NIRUAUVI ends, instead of a new file in /dev/shm per frame. NIRUTERM 0.8.0 stretches a picture to the columns and rows a program asks for, as kitty does, and replaces a picture placed again under the same placement id; before, every frame of an animation added one, and NIRUAUVI in NIRUTERM ended up using a whole core. At 3440x1440 and 60 frames a second NIRUTERM draws every frame. `NIRUTERM_TIMING=1` prints the frames per second and the drawing time every five seconds.

Settings are in `~/.config/niruauvi/config.toml` (`style`, `fps`, `bands`, `low_hz`, `high_hz`, `peaks`, `smoothing`, `terminal`). `NIRUAUVI_SOURCE` picks another capture source. Full documentation: [github.com/nirucon/niruauvi](https://github.com/nirucon/niruauvi).

## NIRUFLOW: maintenance and cleanup

A local maintenance cockpit: cleanup rules for old downloads and screenshots, large, duplicate and forgotten files, project artifacts and Docker leftovers. Scans are read-only, removals need confirmation, and cleanup moves files to a quarantine you can restore from. Synced folders (Nextcloud and similar) are protected. Status: alpha.

```sh
nirux extras install niruflow
niruflow                         # the window
niruflow rules                   # configured rules
niruflow scan RULE               # dry run: what a rule would move
niruflow run RULE --apply        # quarantine the candidates (rule must be enabled)
niruflow history
niruflow restore ID              # restore a quarantined item
niruflow large-files
niruflow forgotten --months 12
niruflow docker-cleanup-preview
niruflow doctor
```

The command line prints JSON, so it pipes into `jq`. Rules are disabled by default; enable them in the window. An optional hourly systemd user timer (`bash ./install-scheduler.sh` from a checkout of the repository) runs rules marked automatic; on Void, schedule `niruflow run-enabled` yourself.

- Configuration: `~/.config/niruflow/config.json`
- History and quarantine: `~/.local/state/niruflow/` (quarantine kept 30 days by default)

Keys in the window: `?` or `F1` shows every key (in a text field `?` types, `F1` always works). `/` or `Ctrl+F` goes to the page's filter field, also from a table. `Ctrl+Q` or `Ctrl+W` closes NIRUFLOW. `Esc` closes the menu, then the dialog, then leaves a field or table. The other keys are unchanged: `Ctrl+1` to `Ctrl+9` and `Alt+1` to `Alt+9` switch pages, `Ctrl+PgUp`/`Ctrl+PgDn` the page before or after, `F5` refreshes, `Tab`/`Shift+Tab` move between fields, `Menu` or `Shift+F10` opens the storage menu, and `Ctrl+H` shows hidden folders in a folder choice.

Full documentation: [github.com/nirucon/niruflow](https://github.com/nirucon/niruflow).

## NIRUSEC: firewall and security overview

A desktop tool for the parts of a machine that are easy to forget: the UFW firewall in plain language, listening services, blocked traffic, package updates, CPU microcode, firmware and running Docker containers. It is a working core, not a security audit. Status: alpha.

```sh
nirux extras install nirusec
nirusec                         # the window
nirusec --open firewall         # overview, firewall, ports, logs, updates, firmware, docker
nirusec --status                # the last check, from the shared cache
nirusec --profile-rules soft    # the exact UFW rules of a profile
```

- **Keys:** `Ctrl+1` to `Ctrl+7` switch views, `Tab` moves between controls, `F5` or `Ctrl+R` checks again. `?` or `F1` shows every key (in a text field `?` types, `F1` always works). `Esc` closes the help, an open list or a confirmation, or leaves a text field; it never quits. `Ctrl+Q` or `Ctrl+W` quits. NIRUSEC has nothing to search, so `/` and `Ctrl+F` do nothing.
- **Profiles:** Soft (home and office), Medium (public Wi-Fi), Hard (Tailscale only), Gaming and Off. **Preview** shows the exact UFW commands and warns when a change would cut the SSH session you are using.
- **Safe undo:** any change that could cut access is tried for 120 seconds. Press **Keep**, or the previous settings return by themselves, even if NIRUSEC crashes or you log out.
- **Passwords:** the window runs as you; changes go through a small PolicyKit helper and ask for the administrator password every time.
- **Bar:** a shield icon in NIRUBAR shows the state.

Installing NIRUSEC installs UFW but does not enable it, and never flashes firmware. Docker's published ports bypass UFW.

If you lock yourself out, from the local console:

```sh
sudo /usr/local/libexec/nirusec-helper safe-mode
sudo /usr/local/libexec/nirusec-helper restore-ufw
```

State is in `/var/lib/nirusec`, firewall backups in `/var/backups/nirusec`, local exceptions in `/etc/nirusec/local-exceptions.toml`. Uninstalling keeps firewall rules, preferences, cache and backups. Full documentation: [github.com/nirucon/nirusec](https://github.com/nirucon/nirusec).

## NIRUGAME: game launcher

A retro launcher for games you already have: Steam games, your ROMs and RetroArch playlists, and native games with a `Categories=Game` desktop entry. It never installs, downloads or bundles games, ROMs, cores or music. Status: alpha.

```sh
nirux extras install nirugame
nirugame                         # or nirugame --open steam|retroarch|native|favourites|recent|music|SYSTEM
nirugame --list                  # --list --rescan ignores the cache
nirugame --cores                 # which core or emulator each system uses
nirugame --setup-plan all        # print a package plan for Steam and RetroArch; installs nothing
nirugame --music-status
```

It finds ROMs in `~/Games/roms`, `~/Games/ROMs`, `~/ROMs`, `~/roms`, system folders in `~/Games` such as `PS1`, RetroArch's file browser folder, the folders of your playlists and `[roms] dirs` in `~/.config/nirugame/config.toml`. The system comes from the extension or the folder name (a `.zip` in `snes/` is a SNES game), and each game starts with an installed libretro core (`retroarch -L CORE ROM`, or the Flatpak). Choose a core per system under `[cores]` (`snes = "snes9x"`) or a stand-alone emulator under `[emulators]` (`c64 = "x64sc"`; `Shift+Enter` then uses RetroArch). A game without a core is greyed out with the core to install. The list is kept in `~/.cache/nirugame/roms.json`, so the window opens with the library at once; `F5` scans again.

The window has tabs for All, Favourites, Recent, Steam, RetroArch, Native, each system (with its count) and Music, RetroArch box art where you have it and a details pane. Arrows move, `Enter` launches (`Shift+Enter` with the other launcher), `/` or `Ctrl+F` searches, `Tab`/`Shift+Tab` switch tabs, `F` marks a favourite, `G` switches between list and grid and `F5` scans again. `?` or `F1` shows every key (in the search field `?` types). `Esc` leaves the search field, then clears the search, then closes the window; `Ctrl+Q` or `Ctrl+W` quits.

**SID music:** put your own `.sid` files in `~/.local/share/nirugame/music/` and pick a track (or **Off**) in the Music tab; it plays in the background with `sidplayfp`. `N` or **Open in NIRUSID** hands the track to [NIRUSID](#nirusid-sid-music-player), the full SID player.

Full documentation: [github.com/nirucon/nirugame](https://github.com/nirucon/nirugame).

## NIRUREMOTE: remote desktop

Lists the machines in your Tailscale tailnet, says whether remote desktop is really ready on each, and opens a graphical session in its own window. Between NIRUX machines it uses its own protocol inside one SSH connection, so no port is opened anywhere. Windows and GNOME or KDE Wayland hosts open over RDP and macOS hosts over VNC when those are enabled on the target; any host can open a terminal over SSH. Status: alpha.

Since 0.3.0 the native viewer `niruremote-viewer` replaces x11vnc and the external VNC viewer between NIRUX machines: H.264 video (on the GPU with VA-API when there is one), sharp text once the picture stands still, and a picture that adapts to slow links. A host that still runs 0.2 is reached through the old x11vnc path automatically. Install NIRUREMOTE on every machine, host and client alike.

```sh
nirux extras install niruremote
niruremote setup --run              # Xorg dummy driver, PipeWire tools, libopus, FreeRDP, TigerVNC (asks for sudo)
niruremote peers --refresh          # tailnet machines and their state
niruremote connect desktop          # the screen of the machine "desktop"
niruremote connect desktop --kind desktop   # an own desktop there (below)
niruremote connect desktop --monitor 1      # only its second monitor (--monitor all: every monitor)
niruremote connect desktop --print  # show the plan, start nothing
niruremote send desktop report.pdf  # into ~/Downloads/niruremote/ on desktop
niruremote doctor
```

`connect TARGET` also takes `--protocol nirux|rdp|vnc|ssh` (by default NIRUX for Linux, RDP for Windows, VNC for macOS), `--audio on|off` and `--view-only`. `TARGET` is a Tailscale name or IP, or a saved connection.

Before the first connection, set up SSH key login from the client to each Linux host against the Tailscale name that `niruremote peers` shows, and verify the host key once in a terminal: `ssh HOST niruremote probe --json` must work without a prompt. NIRUREMOTE never accepts a new host key by itself.

### The viewer

While the viewer has focus it grabs the keyboard, so `Super+Enter`, `Alt+Tab` and the other shortcuts act on the remote desktop. The viewer's own keys use `Ctrl+Alt+Shift`, which no NIRUX binding uses:

| Key | Action |
|---|---|
| `Ctrl+Alt+Shift+Escape` | Release the keyboard to the local desktop (press again to grab it) |
| `Ctrl+Alt+Shift+S` | Link overlay: round trip, frames per second, kbit/s, codec |
| `Ctrl+Alt+Shift+F` | Full screen |
| `Ctrl+Alt+Shift+A` | Sound on or off |
| `Ctrl+Alt+Shift+X` | Cancel file transfers |
| `Ctrl+Alt+Shift+Q` | Disconnect |
| `Super+Escape` | Locks **this** machine, as always; it is never sent to the host |

Keys are sent as key positions, not characters, so both machines should use the same keyboard layout (they do across a NIRUX fleet).

- **Sound** comes from the host's default output: on by default for own desktops, `Ctrl+Alt+Shift+A` or `--audio on` for screens.
- **Clipboard** text and images go both ways, but only while the viewer has focus (a copy you make on this machine while the viewer has focus goes over at once; since NIRUREMOTE 0.3.2), and content that a password manager marks as secret is never sent.
- **Files:** drop files on the viewer, or run `niruremote send HOST FILE...`. They land in `~/Downloads/niruremote/` on the host, with a notification.
- **Lock screen:** a locked host shows NIRULOCK in the viewer; type the account password there. NIRUREMOTE never unlocks it. The host gets a notification when a session starts and ends.

### Own desktops

`--kind desktop` opens a private NIRUX desktop on the host instead of its screen: NIRUWM on its own invisible X server, in the size of your viewer window (it follows when you resize). It works when nobody is logged in at the host, and like a tmux session it keeps running when you disconnect, so the next connection finds your windows as they were. It locks with NIRULOCK when you leave and stops after 24 idle hours. It needs the Xorg dummy driver on the host, which `niruremote setup --run` installs.

### Saved connections and sessions

```sh
niruremote connections                       # saved connections
niruremote connections add --name "Work PC" --target workpc --protocol rdp --password-stdin
niruremote connections edit ID --forget-password
niruremote connections remove ID
niruremote sessions                          # your open sessions
niruremote disconnect ID|all
niruremote host sessions                     # on the host: who is connected
niruremote host disconnect ID|all
```

Saved connections are in `~/.config/niruremote/connections.toml` (0600). Passwords for RDP and VNC are kept only in the login keyring (Secret Service), never in the file or on a command line (`--password-stdin` reads it from standard input), and NIRUREMOTE never causes a keyring prompt.

### Peer states

| State | Meaning |
|---|---|
| `ready` | Installed, and the X11 session is shared on request |
| `locked` | Ready, but the screen is locked (you will see NIRULOCK) |
| `no-session` | Nobody is logged in; an own desktop may still work |
| `not-installed` | SSH works but `niruremote` was not found on the host |
| `update-needed` | The host runs a NIRUREMOTE that is too old |
| `ssh-denied` | SSH failed: host key not trusted, key refused or no route |
| `offline` | Tailscale reports the machine offline |
| `unsupported-wayland` | A Wayland session; use its built-in RDP with `--protocol rdp` |
| `rdp` / `vnc` | A Windows / macOS host, opened with RDP / VNC |
| `unsupported` | A phone or other non-desktop machine |
| `unknown` | Online but not checked yet |

If the picture is choppy or blurry, open the overlay with `Ctrl+Alt+Shift+S`: a slow link lowers frame rate and quality first, and `niruremote doctor` shows whether the GPU codec is used. Wayland hosts other than GNOME and KDE with their built-in remote desktop are not supported. The peer cache is `~/.cache/niruremote/peers.json`.

Full documentation, including Windows, macOS and Wayland hosts, SSH keys and security: [github.com/nirucon/niruremote](https://github.com/nirucon/niruremote).

### Own desktop: a private desktop on the host

`niruremote connect HOST --kind desktop` does not show the host's screen. It opens your own NIRUX desktop on the host: NIRUWM, NIRUBAR and your settings on a private screen that no monitor shows, in the size of the viewer window. It works when nobody is logged in at the host, and whoever sits there sees nothing of it.

- **Detach and come back.** Closing the viewer or losing the network only detaches: the desktop keeps running with its windows, and the next `--kind desktop` connection to the same host gets it back, like tmux. One desktop per user by default.
- **Locked when you leave.** The desktop locks with NIRULOCK when the client goes, and after your idle time like any NIRUX session; unlock with your password. A detached desktop stops after 24 hours.
- **The lock is checked, and fails closed** (NIRUREMOTE 0.3.2). After you leave, the desktop checks that the lock screen is up and really holds the mouse and keyboard. An application with an open menu is asked to let go (NIRULOCK 0.39.2). If the lock still cannot be confirmed, the next connection does not show the desktop at all: the viewer shows "This desktop could not be locked when it was left" and asks for your account password. Only when PAM accepts it does the desktop appear, and only then do keys, clipboard, files and sound reach it. Five wrong passwords end the connection. The password field composes dead keys and Compose sequences like any X program (´ ¨ ~ ^ ` with the Swedish layout; NIRUREMOTE 0.3.3). `niruremote-desktop list --json` shows the state as `lock` (`locked` or `unverified`), the host gets a notification, and the desktop log says `LOCK NOT CONFIRMED`.
- **Your settings, its own session.** It shares your home, configuration, SSH agent and (when it is unlocked) your login keyring, without a password prompt. It has its own notifications, tray, sound and NIRUWM session state, so it never disturbs the session on the host's screen. Programs that already run for you on the host (a sync client, a mail bridge) are not started twice.
- **Sound** plays into the desktop's own output and comes to the client with the picture.
- **The host is told**: a notification when a desktop starts, is opened (with the client's address) and stops.

On the host, `niruremote-desktop` manages the desktops:

```sh
niruremote-desktop list          # your desktops: id, display, size, attached
niruremote-desktop stop all      # stop them (nothing is left behind)
niruremote-desktop doctor        # what the host has and lacks
```

Own desktops on the dummy driver use evdev keycodes, so AltGr, the arrows, Super and Menu work (NIRUREMOTE 0.3.3). The host needs the Xorg dummy driver for a desktop that follows the viewer size (`xserver-xorg-video-dummy` on Debian, `xf86-video-dummy` on Arch and Void); without it, Xvfb gives a fixed-size desktop. If nobody has logged in at the host since it started, the login keyring is locked and saved passwords are not available in the desktop until you log in there once; the desktop says so. On a host without a lingering user (`sudo loginctl enable-linger $USER`), the desktop stops when your last login there ends. Settings (desktop limit, idle time, lock on leave) are in `~/.config/niruremote/desktop.toml`; see [docs/DESKTOP.md](https://github.com/nirucon/niruremote/blob/main/docs/DESKTOP.md).

## NIRUDICTATE: local dictation

Speech to text on this computer: press a shortcut, speak, and the text appears in the window you type in. Swedish by default (KB-Whisper), English one click away, transcribed locally by whisper.cpp. Nothing leaves the computer except the one-time model download. Status: alpha.

```sh
nirux extras install nirudictate
nirudictate settings             # the control panel (also NIRUDICTATE in the launcher)
```

The installer starts the background service in your session, and the NIRUX session starts it at every login. On first run, open the panel, download the recommended model (KB-Whisper Small is about 260 MB) and press **Test microphone**.

| Keys | Action |
|---|---|
| `Ctrl+Alt+Space` | Dictate: tap to start (stops after 2 s of silence, or tap again), or hold while speaking and release |
| `Shift+Alt+Space` | Agent mode: the same, but the text goes to opencode |
| `Shift+Alt+Space` twice quickly | Agent mode, new conversation |
| `Enter` / `Esc` | In the agent confirmation box: send now / cancel (it sends by itself after 2 s) |
| `Super+Alt+9` | Show or hide the opencode window (scratchpad 9) |
| `Super+Alt+Space` | Voice command: the same trigger, and what you say controls NIRUX (see below) |

NIRUDICTATE listens for its shortcuts itself; they are not NIRUWM bindings, but they appear in the cheat sheet (`Super+/`; on Swedish and similar layouts `/` is `Shift+7`). The bar's `dictation` module shows a red dot while recording (`● AI` in agent mode).

In the control panel `?` or `F1` shows the panel's keys (in a text field `?` types, and while a shortcut is being recorded every key goes to the recorder). `Esc` closes the top layer: a drop-down list, a text field, or the question to delete a model or clear the history. `Ctrl+Q` or `Ctrl+W` closes the panel, `PgUp`/`PgDn` scroll.

```sh
nirudictate toggle               # start or stop a dictation
nirudictate cancel               # stop and discard
nirudictate language toggle      # sv or en
nirudictate models recommend
nirudictate agent new            # the next agent message starts a new conversation
nirudictate doctor               # shortcut, audio, models and display
```

### Voice commands: Super+Alt+Space

Say what you want, in Swedish or English, and NIRUX does it: "öppna terminalen",
"open the browser", "gå till arbetsyta tre", "lås skärmen". The overlay shows **CMD**
while it listens and then what runs ("Öppnar terminal" / "Opening terminal"). What you say
is matched against a fixed list, locally and without AI; it never runs an arbitrary shell
command. When it is not sure, it runs nothing and says "Förstod inte: …".

| Say (sv / en) | It does |
|---|---|
| öppna terminalen / open terminal | NIRUWM's terminal (your `terminal` setting) |
| öppna webbläsaren / open the browser | NIRUWM's browser (your `browser` setting) |
| öppna Spotify, starta Thunderbird / open Signal | the app that name clearly matches; otherwise the launcher with the name typed |
| gå till arbetsyta tre / go to workspace three | workspace 1 to 10; also "nästa/föregående arbetsyta", "next/previous workspace" |
| flytta fönstret till arbetsyta fyra / move the window to workspace four | moves the focused window |
| helskärm, flytande fönster, byt till monokel / fullscreen, float, switch to monocle | window and layout |
| översikt / overview; fönsterhopp / window jump; sök / search | `Super+E`, `Ctrl+Alt+W`, the launcher's search |
| lås skärmen / lock the screen | locks |
| höj volymen, volym 50 procent, ljud av / louder, volume 50 percent, mute | sound; "stäng av mikrofonen" / "mute the microphone" too |
| ljusare, mörkare / brighter, dimmer | brightness |
| spela, pausa, nästa låt / play, pause, next song | media players |
| ta en skärmbild, skärmbild av ett område / take a screenshot | NIRUSHOT |
| nattljus av, slå på stör ej / night light off, turn on do not disturb | night light and Do Not Disturb |
| anteckning köp mjölk, kom ihåg att … / note buy milk | adds the text to the quick-note inbox |
| sök efter väder i Stockholm / search for … | web search |
| stäng fönstret, viloläge, starta om datorn, stäng av datorn, logga ut / close the window, suspend, restart, shut down, log out | asks first: `Enter` runs, `Esc` cancels |

`nirudictate command list` prints every phrase it knows; `nirudictate command --dry-run "öppna terminalen"`
shows what a phrase would do without doing it. Settings are in `[command]` in
`~/.config/nirudictate/config.toml`: `enabled`, `key`, `confirm_dangerous`, `language`
(`both` by default: the dictation language listens first, and if nothing matches, the
other language's model tries, when installed) and `app_names` (installed app names help
recognition). A command takes about 3 s on a fast desktop with the Small model, longer
when the second language has to try. It needs NIRUWM 0.26 and NIRULAUNCHER 0.14 or later.

**Agent mode** needs [opencode](https://opencode.ai), which NIRUX does not install; without it the agent shortcut is simply not taken. The speech is still transcribed locally, but the text you confirm goes to the AI provider opencode uses. Keep scratchpad slot 9 free for the opencode window. opencode asks before it edits files or runs commands, as usual.

- Settings: `~/.config/nirudictate/config.toml` (shortcut, mode, language, output, vocabulary, `[agent]`, `[command]`); `nirudictate reload` after editing
- Models: `~/.local/share/nirudictate/models/`
- History: `~/.local/state/nirudictate/history.jsonl` (0600; turn it off in the panel)
- Sounds: the `dictation` category of `nirux sounds` (see [10-sound-notifications-studio.md](10-sound-notifications-studio.md#event-sounds))

Full documentation: [github.com/nirucon/nirudictate](https://github.com/nirucon/nirudictate).

## docker-stacks: Docker in the terminal

A fast terminal view of everything Docker runs: Compose stacks (wherever
their files are, running, stopped or taken down), containers, images,
volumes, networks and disk use, with live CPU and memory from Docker's own
events and stats. It works the same at the desk and over SSH on a server,
and wears the desktop's NIRU theme or a retro one (`t`). Status: beta.

```sh
nirux extras install docker-stacks
docker-stacks                    # the view; ? lists every key
docker-stacks list               # stacks, state and links
docker-stacks update NAME        # pull and up, in this terminal
```

On a stack: `u` up, `d` down, `s` stop, `r` restart, `U` update, `l` logs,
`e` a shell in a service, `o` open its link (Traefik, Caddy and published
ports; over SSH it is copied to the terminal's clipboard), `E` edit the
compose file, `B` dump its PostgreSQL or MySQL, and `x` uninstall, with a
choice to dump the databases first, delete volumes and images and move the
folder to `.trash`. Anything that deletes data asks first, and deleting
volumes wants the name typed. Stacks are also read from `~/Docker` (the
`roots` setting in `~/.config/docker-stacks/config.toml`). It needs Docker
with Compose v2 and membership of the `docker` group.

Full documentation: [github.com/nirucon/docker-stacks](https://github.com/nirucon/docker-stacks).

## niruprodrive: Proton Drive backup and sharing

A backup of the folders you choose on each computer to Proton Drive, files
sent, fetched and shared, a pixel cloud in the bar and a small window in the
NIRU theme. It is a third-party application, not made or supported by
Proton: it works through Proton's own Proton Drive CLI, which the installer
fetches from proton.me (pinned to a tested version and checked with the
SHA-512 Proton publishes). Status: alpha.

```sh
nirux extras install niruprodrive    # only on the computers that should have it
niruprodrive                         # the window: Drive, Transfers, Backup
niruprodrive upload FILE...          # to My files/NIRUX/Uploads
niruprodrive link FILE [DAYS]        # a public link on the clipboard
niruprodrive backup                  # back up now
```

- **Sign in** once per computer: Enter in the window opens Proton's sign-in
  page in the browser, with two-factor if you use it. niruprodrive never sees
  the password; the session is kept in the keyring (or `pass`, with
  `credentials = "pass"`).
- **Backup, per computer.** On the Backup tab each computer chooses its own
  folders (drop them from NIRUFM or press `A`), the schedule (`S`: hourly,
  daily or manual) and whether to back up on battery (`O`). They go to
  `My files/NIRUX/<computer>/`. Only changes are sent. Nothing is ever
  removed in the Drive: a deleted file stays there and a changed file keeps
  its old revisions. Names such as `node_modules`, `target`, `.cache` and
  `*.iso` are left out (`E` opens the settings,
  `~/.config/niruprodrive/config.toml`).
- **Drive tab:** browse My files, `D` downloads to `~/Downloads`, `C` copies
  a public link, `Shift+C` one that ends after 7 days, `X` removes a link,
  and files dropped on the window are sent to the folder shown. To restore a
  backup, open This computer and download.
- **The bar:** the cloud shows a tick when all is sent, an arrow while
  sending, bars when paused, `!` after a failure, and a dash when signed out or
  before any folder is chosen. Click for the window, right-click for back up now, pause and quit.
- **It stays up.** The service runs under a small supervisor that starts it
  again if it is killed or crashes; Quit and a logout end it. What stopped it,
  and which process sent the signal, is written to
  `~/.local/state/niruprodrive/service.log`.

Keys in the window: `?` or `F1` shows every key (in the folder field `?` types). `1`, `2`, `3`, `Tab` and `Shift+Tab` switch tabs. `Esc` closes the help or a question, then stops what runs, then closes the window. `Ctrl+W` closes the window (niruprodrive stays in the tray), `Ctrl+Q` quits and `Ctrl+O` signs out. There is nothing to search, so `/` and `Ctrl+F` do not find.

niruprodrive can only list, upload, download, make folders and add or remove
links: there is no command in it that trashes, deletes, moves or replaces
anything in the Drive.

Full documentation: [github.com/nirucon/niruprodrive](https://github.com/nirucon/niruprodrive).

## NIRUTODAY: today at a glance

One page with the day, in a retro teletext look that follows the NIRU theme:
the weather from SMHI, news from Sveriges Radio, VMA and warnings, the
electricity price, the name day and your calendar. Three columns on a wide
screen, two on a laptop, one in a narrow window or a scratchpad. Status: alpha.

```sh
nirux extras install nirutoday
nirutoday                  # the page (also NIRUTODAY in the launcher)
nirutoday --print          # today as text, for a terminal
```

- **101 Weather:** now, the next hours and the week from SMHI, with "feels
  like", wind and rain.
- **102 News:** Sveriges Radio articles, P4 Väst and Ekot by default; news
  naming a nearby place (Ljungskile, Uddevalla and around by default) is
  marked and comes first. `Tab` switches between all, local and one program,
  `Enter` opens a story. `L` (or **LIVE**) plays P4 Väst live, or Ekot's
  newest broadcast, in NIRUAMP, which is started if it is not running.
- **103 Alerts:** VMA for the county as a red banner, SMHI warnings and
  Krisinformation.se. A new VMA or an orange or red warning also comes as a
  notice, once, while NIRUTODAY runs (also hidden in a scratchpad).
- **104 Electricity:** the spot price per hour for the elområde, the price
  now and the cheapest three hours; `T` shows tomorrow after about 13:00.
- **105 Today:** name day, flag day and holiday, sunrise and sunset, and
  today's events from the calendars NIRUBAR reads.
- **106 Traffic** is off until you add a free Trafikverket key.

Keys: `?` or `F1` shows every key (`Esc`, `?`, `F1`, `q` or a click outside closes the list). `Esc` closes the list, else quits; `q`, `Ctrl+Q` and `Ctrl+W` quit. `R` or `F5` refreshes, `Up`/`Down` or `J`/`K` choose a story, `PgUp`/`PgDn`/`Home`/`End` scroll, `+`/`-`/`0` change the size, `1` to `6` jump down the page and `F` or `F11` toggles full screen. NIRUTODAY has nothing to search, so `/` and `Ctrl+F` do not find.

Dates and times are written the Swedish way (tisdag 24 november, v. 48,
24-hour clock). Settings: `~/.config/nirutoday/config.toml`, written with
the defaults at the first start: the place, county, nearby places, the news
programs and channels, the elområde, calendar, notices, and `[traffic]`
(`enabled`, `key`, `radius_km`; keep the file private with `chmod 600` when
it holds the key). Cache: `~/.cache/nirutoday/` (private; the page opens with
the last data and works offline).

Full documentation: [github.com/nirucon/nirutoday](https://github.com/nirucon/nirutoday).

## NIRUSID: SID music player

A player for Commodore 64 SID music with the libsidplayfp engine. It plays PSID and RSID tunes, takes song lengths and comments from the High Voltage SID Collection (HVSC), and shows what the SID chip does while it plays: raster bars, and per voice the note, waveform, pulse width, ADSR, gate and filter routing with an oscilloscope, plus a piano roll. It follows the theme live, can use a C64 pixel font or the C64's own colours, and also plays the NIRUX music. Status: alpha.

```sh
nirux extras install nirusid   # builds it on this computer (installs libsidplayfp's development files and cargo if missing)
nirusid                        # open the window
nirusid tune.sid               # play a file; a second call hands it to the open window
nirusid --info tune.sid        # header, HVSC length and STIL as text
```

Put your SID files, or the whole HVSC, in `~/Music/SID` (or choose another folder with `F2`). The first scan runs in the background; later starts show the library at once. The installer makes NIRUSID the player for `.sid` files once and remembers what opened them before; `nirux extras uninstall nirusid` gives them back. On Void, whose libsidplayfp has no reSIDfp, it uses the lighter SIDLite emulation; `nirusid --version` shows which.

- **Play:** `Space` plays or pauses, `v` stops, `Enter` plays the selected tune. `n` and `p` go to the next and previous tune, `]` and `[` to the next and previous subtune, and `Left`/`Right` seek. Tunes move on at their HVSC length, or after 3 minutes when it is unknown.
- **Find:** `/` searches every title, author, year and path; `Tab` switches between Library, Search, Playlist, Favourites, History, NIRUX music and your saved playlists; `o` sorts.
- **The chip:** `1` to `9` mute single voices, `0` turns them all on, `m` switches the chip model (6581/8580) and `t` the clock (PAL/NTSC).
- **Keep:** `a` adds to the playlist, `f` marks a favourite, `Ctrl+S` saves the playlist under a name. `e` exports the subtune to WAV and `E` to FLAC (with `flac` or `ffmpeg`), in `~/Music/NIRUSID`.
- `?` or `F1` shows every key (in the search and in a name prompt `?` types; `F1` always works). `Esc` closes the settings, a prompt or the search; `q`, `Ctrl+Q` or `Ctrl+W` quits; `/` or `Ctrl+F` searches. NIRUBAR's media module and the media keys control NIRUSID through MPRIS.

Settings are in `~/.config/nirusid/config.toml`; playlists, favourites and history are in `~/.local/share/nirusid`.

Full documentation: [github.com/nirucon/nirusid](https://github.com/nirucon/nirusid).

## NIRUSYS: System monitor

NIRUSYS is a retro, console-style system monitor in the NIRUX theme colours, made to stay on screen all day: one thread wakes once a second, reads a few kept-open files from /proc and /sys, redraws only what changed and draws nothing while hidden. Status: alpha.

    nirux extras install nirusys   # prebuilt; NIRUX_EXTRAS_FROM_SOURCE=1 builds it here
    nirusys                        # the full window
    nirusys --widget               # a column on the desktop, below other windows, on every workspace
    nirusys --mini                 # one strip: host, CPU, memory, network, temperature
    nirusys --text                 # one sample as text, with every install-date witness

The header shows the host, distribution, kernel, NIRUX version, window manager, uptime, load, the clock with the ISO week, and the day the system was installed with its age (hover it for the source: the root file system's birth time, the Debian installer log, the first pacman.log line or the oldest xbps package, whichever is earliest).

- **Panels:** CPU (per core, frequency, governor, temperature), memory (swap, zram, pressure), disks (usage, read and write, temperature, SMART or the weekly checkup), network (Wi-Fi, Tailscale and your computers), GPU (Intel, AMD, NVIDIA), sensors, battery, top processes, and system (pending updates from NIRUBAR, failed services, the last NIRUX update).
- **Graphs:** phosphor traces with a scale and peak marker; `h` shows the last 24 hours, kept in `~/.local/state/nirusys`.
- **Alerts:** a notification when a file system reaches 95 % or the CPU 95 °C; more thresholds in the configuration.
- `1` … `9` collapse panels, `?` or `F1` shows every key, hover shows exact values, `Ctrl+Q` or `Ctrl+W` quits.
- NIRUBAR's pulse module (**System monitor…**) and the SYSTEM card in NIRUPANEL open NIRUSYS when it is installed.

Settings are in `~/.config/nirusys/config.toml` (which panels, in which order, the widget corner, alerts).

Full documentation: [github.com/nirucon/nirusys](https://github.com/nirucon/nirusys).

## NIRUSETTINGS: settings

The settings of the NIRUX desktop in one keyboard-driven window, in the theme colours: Appearance (theme, fonts, wallpaper, colour overrides), Window manager (gaps, borders, layouts, scratchpad, picture in picture, programs, night light), Bar (modules and their order, edge, height, transparency, clock), Lock screen (layout, pause music), Screensaver (the idle and lock timers, scenes), Sound (event sounds), Studio (automatic studio mode, what it changes while it is on, and the realtime status from reaper-suite with a button that tunes the computer), System (see below), plus Key bindings and Extras. Status: alpha.

    nirux extras install nirusettings
    nirusettings            # or: nirusettings bar | lock | system | keys | extras
    nirusettings --show nirulock:battery_saver   # open at one setting, selected

The number keys open the sections: `1` Appearance to `7` Studio, `8` System, `9` Key bindings and `0` Extras (in older versions the System section was the Updates view, on `0`). `nirusettings --show ID` opens the window, or raises the one that is open, at one setting, list or switch, with it selected; the IDs are those of `nirusettings --list`. NIRUPANEL and the launcher open the settings their search finds this way.

Arrows move, Left/Right or +/- change a value, Space toggles, Return edits, `r` resets, `u` undoes, `/` or `Ctrl+F` searches everything, `?` or `F1` shows every key, `Ctrl+Q` or `Ctrl+W` quits. A `*` marks a value that differs from the default; FILE or DEFAULT says where it comes from. Each value is checked like the program itself checks it (and by `niruwm --check-config` and `nirubar --check-config`) before only that line of the file changes; comments stay, and the old file is kept once per session as `FILE.bak`. NIRUWM and NIRUBAR apply it at once with `niructl reload`; the lock screen and screensaver use it the next time they start, and the window says so. `nirusettings --set bar.position bottom` does the same from a terminal. Appearance also has the login screen (since NIRUSETTINGS 0.4.0): the NIRU Login style (haxxrain-calm, ascii, classic, chrome, deck or studio) with `p` for a preview in a window, and the login wallpaper; Apply writes the login screen's file with `nirux login sync --no-password` (see [the login screen look](08-themes-and-wallpapers.md#the-login-screen-look-niru-login)). Its settings are described by schema files (`~/.local/share/nirusettings/schema/`), so new settings need no new program. Version 0.2.0 has 273 settings and 4 lists, including every lock screen layout (`attract`, `satie`, `bbs`, `hacker` and, since 0.4.1, `jussi` too) and the `c64` and `c64-sid` screensaver scenes; a choice newer than the installed program is refused. Since NIRUSETTINGS 0.7.0 it has every setting of NIRUX 0.15: the lock layouts `hifi`, `board` and `noir` with the board's privacy switch (`[board] show_details`, off by default), `flap_sound` and the noir layout's `rain_sound`, the matching screensaver scenes, `spectrum_source` and `spectrum_smoothing` for the lock and the screensaver, the bar's `tabs` and `remote` modules, `mode_visibility` and `layout_icon`, every NIRUWM layout and the `[scroll]` settings, and the newer key binding actions (`cfact`, `nmaster`, marks, modes, scroll columns and others). Its tests compare the settings with the programs' own files at the versions NIRUX pins, so a setting a program adds cannot be missed.

- **Scratchpads 1 to 9** (Window manager, Scratchpads): each slot shows its keys (Super+Alt+N shows or hides it, Super+Alt+Shift+N sends a window there) and its program. `Return` edits a slot, `p` picks a program from the installed ones (with a filter), `Delete` clears it. The window class NIRUWM needs is filled in, and marked "guessed" when it is a guess (check it with `xprop WM_CLASS`).
- **Programs at login** (autostart) with their workspace, and **Window rules** (class, workspace counted from 1, floating, centred, on every workspace, opacity; the first match wins). `Shift+Up`/`Shift+Down` reorder.
- **Key bindings are editable:** `Return` changes one (type the keys or press them), `a` adds, `Delete` removes (a built-in one is released), `r` puts NIRUWM's own back. It asks before taking a key that is in use and marks with `!` two bindings that are the same key on your keyboard layout.
- **Screensaver preview:** `p` on a scene (also in the picker and the shuffle list) shows it with `niruscreensaver --preview`.
- **Bar:** Weather, Timer, Calendar and Panel timeouts from NIRUBAR's own `~/.config/nirubar/config.toml`.
- **Workspaces** (Bar, NIRUSETTINGS 0.12): which workspaces the bar shows and their style (`[bar.workspaces] show`, `style`, `animate`, the defaults Super+Alt+W and Super+Alt+Shift+W start from; see [the bar chapter](04-bar-and-quick-settings.md#choose-which-workspaces-show-and-their-style)), and editors for the icon and the word of each workspace: `Return` opens the list of workspaces 1 to 10, Left/Right step through the role names and Nirufont icons with a preview, `Return` picks from all of them, `e` types any icon name or one glyph, `Delete` empties an entry (the number shows), `r` puts the default back.
- **Work modes** (Window manager, NIRUWM 0.47): this computer's default (the [baseline](10-sound-notifications-studio.md#the-baseline-every-mode-starts-from-this-computers-default)) with **Save current as this computer's default**, each built-in mode's own changes (`[modes.NAME]`) and **Your own modes** (`[[modes.custom]]`). The Bar section has **Hidden in quiet modes** (`quiet_hide`), **Contextual modules** and **History graphs**; Notifications has **Apps that pop up in a meeting** (`dnd_allow`).
- **System** is the one place for NIRUX's own settings, so none of them needs a file edit any more. At the top: the installed NIRUX, the newest release, each component's version and the update actions. Then: whether NIRUX tells you when it changes something by itself (`notices.auto_changes`), display profiles (switch automatically, the profile at login), notifications (NIRUNOTIFY: corner, screen, size, how many at once, times on screen, urgent ones during do not disturb, the While you were away card), the launcher and NIRUPANEL (size, rank by use, window jump labels, quick note file, file search, the panel's modules and what its search finds), backup (how often, copies kept, settings or the whole home, largest file, folder, paths to keep or leave out), configuration snapshots, the fleet, what `nirux sync` copies and hardware video in Helium.
- **Updates** (System, NIRUSETTINGS 0.18): *Reload after an update* sets `auto_reload` in `~/.config/nirux/update.toml` (`unlock`, the default, `idle` or `off`) and *Idle minutes* sets `auto_reload_idle_minutes` (1 to 240, shown with `idle`). The desktop then loads a NIRUX update installed over SSH or at night by itself and keeps every window; see [chapter 11](11-updates.md#the-desktop-reloads-by-itself-after-an-update).
- **Switches** in System for what is a `nirux` command rather than a key in a file: **Nightly update** (`nirux autoupdate`), **Weekly checkup**, **Back up this computer** (`nirux backup setup` or `off`), **Hibernate after sleeping** (`nirux hibernate`), **NIRUX boot look** (`nirux boot`), **Protected video in Helium** (`nirux widevine`) and **Microsoft 365 sign-in in Helium**. Each shows what its status command says; `Return`, `Space` or a click runs the other command in a terminal after a question, since it may ask for your password. From a terminal: `nirusettings --get nirux:autoupdate` and `nirusettings --set nirux:autoupdate on`.
- **Appearance** also has the keyboard lighting of a QMK/VIA keyboard (`~/.config/nirux/keyboard.toml`: on or off, the looks for work, screensaver, lock, studio and games, and a Keychron's status lights; see [chapter 10](10-sound-notifications-studio.md)) and **Only these pictures** for the wallpaper. **Window manager** has frugal mode on battery (and whether it stops the compositor) and the workspace key that goes back and forth.
- In lists and forms: `Return` opens, `a` adds, `Delete` removes, `Ctrl+S` saves, `Esc` cancels, `?` shows the keys. From a terminal: `nirusettings --add niruwm:scratchpad.slot number=9 "command=sh -c 'exec nirusys' --class nirusys"`, `--remove ID WHICH`, and `--get`, `--set`, `--reset` and `--list` for `niruwm:scratchpad.slot`, `niruwm:autostart.apps`, `niruwm:rules` and `niruwm:keys`.

Full documentation: [github.com/nirucon/nirusettings](https://github.com/nirucon/nirusettings).

## NIRUSTORE: updates and app store

Every update and every extra in one keyboard-driven window, in the theme colours. **Updates** lists what can be updated: system packages (marked SECURITY, KERNEL, PHASED or KEPT BACK), a new NIRUX release with the components it changes, the extras and Flatpak apps, with sizes and one UPDATE ALL. **Store** searches the extras, the distribution's packages and Flatpak as you type. **Installed** and **History** show what you have and what was done. Status: alpha.

    nirux extras install nirustore
    nirustore               # or: nirustore --updates | store | installed | history
    nirustore --check       # in a terminal; exits 10 when updates are waiting

It opens at once from the last known state and checks again in the background. Every plan shows its commands before `Return` runs them: updates go through `nirux update-reboot --no-power --yes`, `nirux update`, `nirux extras install` and the package manager, never around them. When sudo asks, a masked line takes the password and gives it only to sudo. `t` runs the same plan in your terminal instead, `c` shows release notes, `u` updates everything, and after a run `r` offers `nirux rollback`. NIRUSTORE never runs as root.

`?` (outside the search field) or `F1` shows every key, `/` or `Ctrl+F` filters and `Ctrl+Q` or `Ctrl+W` quits.

Full documentation: [github.com/nirucon/nirustore](https://github.com/nirucon/nirustore).

## NIRUX: the game

NIRUX is an original shooter in the Commodore 64 style: a 320x200 picture in the 16 C64 colours with raster bars, parallax and explosions, and 15 original songs from its own three-voice SID-style synthesiser. The campaign has eight sectors in three kinds of play, about 30 to 60 minutes to beat: side-scrolling space (The Outer Rim, The Shipyards, The Gauntlet), isometric flight where up and down change your altitude (Glass Dunes, Ice Pylons) and on foot with eight-way fire and grenades (Iron Jungle, Burning City). Sector 8, The NIRUX Core, goes through all three before the final boss, and an ending with credits follows. Every sector has a mid-boss and a boss. Status: alpha.

You play **NIRUX**, the faceless guardian the Core woke when NULL took it. A prologue tells the story when a game starts (fire turns the pages, Esc skips it), ECHO, the voice of the Core, briefs you before every sector, and the ending tells where NULL fled: the setting of the next game, NIRUX II - NIGHT OF THE DAEMONS. The canon for the hero and the world is `docs/LORE.md` in the game's repository.

    nirux extras install nirux-thegame   # prebuilt; NIRUX_EXTRAS_FROM_SOURCE=1 builds it here
    nirux-thegame                        # fullscreen; --windowed, --level N, --demo

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | arrows or WASD | left stick or D-pad |
| Fire (hold for auto fire) | Space, Ctrl or Z | A / cross (or right trigger) |
| Special: smart bomb, altitude or grenade | X or Shift | B / circle (or left trigger) |
| Pause | Esc or P | Start |
| Back | Esc | Select |
| Fullscreen, mute | F11, M | |

The **Controls** entry in the title and pause menus shows the same table and the name of a connected pad. On foot, holding fire keeps your aim so you can strafe.

- **Gamepads:** PS3, PS4 and PS5, Xbox, 8BitDo and ordinary USB pads work through the kernel's input devices, and a pad can be plugged in at any time. The menus work with the pad too. If a pad is found but cannot be read, the Controls screen says so.
- **Any screen:** the picture is scaled by the largest whole number that fits, so pixels stay sharp on a laptop, a widescreen or a HiDPI screen, and the area around it is the C64 border in each sector's colour. The CRT scanlines can be switched off in Options. It uses about a tenth of one core, less in quiet scenes.
- **A level now and then:** progress is saved after each sector, and Level select starts any sector you have reached. Easy, Normal and Hard, and a high score table.
- Settings are in `~/.config/nirux-thegame/config.toml`, progress and scores in `~/.local/share/nirux-thegame/save.toml`.

Full documentation: [github.com/nirucon/nirux-thegame](https://github.com/nirucon/nirux-thegame).

## NIRUX II: Night of the Daemons

The second NIRUX game, and the story goes on: NULL fled into the Undercroft, where the deleted things go, and NIRUX follows. A side-view action platformer in the same C64 style, with rain, lightning, raster bars and a gothic soundtrack from the same SID-style synthesiser. The whole game has seven stages, each with its boss: The Process Graveyard, The Swap Marsh, The Archive Cathedral (a climb), The Cron Tower (clockwork ledges that come and go), The Frozen Cache (slippery ice, icicles), The Kernel Crypt (lava, and the Reaper at your side) and NULL's Keep, where NULL waits, then the ending. About 30 to 45 minutes when it goes well; every stage reached stays in Level select. Status: alpha.

    nirux extras install nirux-ii   # prebuilt; NIRUX_EXTRAS_FROM_SOURCE=1 builds it here
    nirux-ii                        # fullscreen; --windowed, --level N, --demo

| Action | Keyboard | Gamepad |
|---|---|---|
| Move, climb | arrows or WASD | left stick or D-pad |
| Jump (down and jump drops through a ledge) | Space, Z or K | A / cross |
| Fire (hold up to aim upwards) | Ctrl, X or J | square, B / circle, right trigger |
| Visor lamp | Shift, C or L | triangle / Y, left trigger |
| Pause | Esc or P | Start |
| Fullscreen, mute | F11, M | |

- **The scarf is your life:** every hit burns one of its three pieces, and you see it on the hero. Shrines mend a piece and are where you come back after losing a life; falling into water or a pit costs a piece and puts you back on firm ground.
- **The visor lamp** shows hidden ledges and holds ghosts still; it recharges when you let go. Urns hold weapons (bolt, hammer, disc, whip) and gems. When the cron bells toll three times, duck the high wraiths and jump the low ones.
- If the first game has been beaten on the same computer, NIRUX II welcomes you back with an extra life. The two games share the hero, ECHO, NULL and the canon in `docs/LORE.md`.
- Settings are in `~/.config/nirux-ii/config.toml`, progress and scores in `~/.local/share/nirux-ii/save.toml`.

Full documentation: [github.com/nirucon/nirux-ii](https://github.com/nirucon/nirux-ii).

## NIRUX III: Chambers of Doom

The third NIRUX game. When NULL vanished, ECHO was torn into shards that fell into Deep Storage, under the Undercroft, and the Static seeps into the void she left. NIRUX digs down through ten chambers, each larger than the one before, from one screen to about ten. Dig through dirt, collect the bits the chamber asks for, and take ECHO's shard at the exit before the time runs out. Dead blocks fall and roll, orphans explode, daemons leave bits, the Static spreads, and later chambers bring darkness with only the visor's light, pipes, cron bells and forks. The same C64 style and SID-style synthesiser as the first two games. Status: alpha.

    nirux extras install nirux-iii  # prebuilt; NIRUX_EXTRAS_FROM_SOURCE=1 builds it here
    nirux-iii                       # fullscreen; --windowed, --chamber N, --demo
    nirux-iii --play FILE           # play a chamber file
    nirux-iii --edit [FILE]         # open the chamber editor

| Action | Keyboard | Gamepad |
|---|---|---|
| Move and dig | arrows or WASD | left stick or D-pad |
| Take or dig in place (hold with a direction) | Ctrl, X or Space | A / B / square |
| Pause (restart costs a life) | Esc or P | Start |
| Fullscreen, mute | F11, M | |

- **The scarf is your life:** every life lost burns a piece of it. Never stand under a falling block.
- **Easy, Normal and Hard** change the bits needed, the time and how fast the creatures move. Chamber select starts any chamber you have reached, and there is a high score table.
- **The chamber editor** (Chamber editor in the main menu) makes new chambers from 12x8 to 100x60 or copies of the built-in ones. Arrows or the mouse move the cursor, fire or left click paints, right click clears, Tab, Shift or the wheel picks the next tile, 1 to 0 pick tiles directly and U undoes. F1 help, F2 save, F3 properties, F4 check, F5 try it out, F6 zoom, Esc the editor menu. Chambers are saved as text files in `~/.local/share/nirux-iii/chambers/` and played from **Your chambers** in the main menu. The format is described in the README.
- Settings are in `~/.config/nirux-iii/config.toml`, progress and scores in `~/.local/share/nirux-iii/save.toml`. `uninstall.sh --purge` also removes your saved chambers.

Full documentation: [github.com/nirucon/nirux-iii](https://github.com/nirucon/nirux-iii).

## NIRUX IV: The Firewall

The fourth NIRUX game. The Static builds walls of noise at the edge of the world and besieges the Firewall. ECHO is whole again and fights at NIRUX's side: the ball is ECHO's signal, the paddle is NIRUX's shield, and losing the signal burns a piece of the scarf. Five zones (The Outer Rim, Glass Dunes, The Undercroft, Deep Storage, The Edge) of seven walls each, every zone ending with a guardian; the last one is the Static itself. Bricks that crack, regrow, split, explode, mirror, bend the signal or open portals; dark walls, cron bells, wind and walls that sink. Weapons now and then (visor beam, charged pulse, homing bits, the Reaper's scythe), power-ups (Fork, Echo hold, Wide, Slow, Pierce, Heavy, Magnet, Shield floor, Scarf) and daemons to avoid (Shrink, Reverse, Fast, Fog). The same C64 style and SID-style synthesiser as the earlier games. Status: alpha.

    nirux extras install nirux-iv   # prebuilt; NIRUX_EXTRAS_FROM_SOURCE=1 builds it here
    nirux-iv                        # fullscreen; --windowed, --zone N, --wall N, --guardian N, --demo

| Action | Mouse | Keyboard | Gamepad |
|---|---|---|---|
| Steer the shield | move | arrows or A and D | left stick or D-pad |
| Let ECHO go | left or right button | Space, Ctrl, X, Z, J or K | A, B, X or Y |
| Fire a weapon (hold to charge a pulse) | right (or left) button | Space or Ctrl | A, B, X or Y |
| Pause | | Esc or P | Start |
| Fullscreen, mute | | F11, M | |

- **The mouse is the way to play:** while a wall is played the game holds the pointer and reads only its movement (XInput2 raw motion, else it warps the pointer back); pausing or a menu lets it go. Options sets the mouse sensitivity (1 to 10).
- Easy, Normal and Hard, zone select of the zones you reached, continue from the zone's first wall, combos and a high score table. Beating an earlier NIRUX game on the same computer gives an extra piece of scarf.
- Settings are in `~/.config/nirux-iv/`, progress and scores in `~/.local/share/nirux-iv/`.

Full documentation: [github.com/nirucon/nirux-iv](https://github.com/nirucon/nirux-iv).

## NIRUCHESS: retro chess

NIRUCHESS is chess in a retro pixel-art look: hand-made pieces and font on a 480x270 picture scaled by whole steps, so it stays crisp on any screen. Play the computer on five levels (BEGINNER, CASUAL, CLUB, ADVANCED and STRONG CLUB, about 700 to 1900 Elo, from its own engine in a background thread), two players at one computer, or anyone on the local network or Tailscale. Pieces slide, the computer types THINKING, the last move and check are marked, and the CRT look adds scanlines and glow. Sounds are SID-style chip sounds made at run time, with a jingle on the title screen. Status: beta.

    nirux extras install niruchess
    niruchess                     # --fullscreen or --windowed

| Key | Does |
|---|---|
| Mouse | Click a piece and then a square, or drag it |
| Arrows, `Return` | Move the cursor, pick up and put down a piece |
| `Esc` | Menu: take back, turn the board, offer a draw, resign, save |
| `F`, `U`, `S` | Turn the board, take back a move, save the game as PGN |
| `M`, `C`, `P` | Sound on or off, CRT look, next palette |
| `F11` | Fullscreen |

- **Palettes:** with `palette = "auto"` (the default) NIRUCHESS follows the NIRUX theme and changes with it while it runs, checking the contrast so the pieces stay readable; C64, amber, green phosphor and Noir are built in. All settings are on the settings screen.
- **All the rules:** castling, en passant, promotion with a picker, stalemate, threefold repetition, the 50-move rule and insufficient material, and optional clocks (3+2 up to 30+0).
- **Network games:** one player hosts (TCP port 7464, only while hosting, announced on the LAN over UDP 7465), the other picks the game from the join screen, an online Tailscale peer from `tailscale status`, or types a name or address. Only local network and Tailscale addresses are accepted, never the internet. Both sides check every move, and a dropped connection resumes the game.
- **Firewall:** when the firewall (NIRUSEC, ufw) is on, installing NIRUCHESS allows TCP 7464 and UDP 7465 from the local network (10/8, 172.16/12, 192.168/16, 169.254/16, and fc00::/7 and fe80::/10 when ufw has IPv6) with the comment NIRUCHESS; Tailscale is open in every NIRUSEC profile already. The nightly update leaves this for the next `nirux extras install niruchess` in a terminal. Removing NIRUCHESS keeps the rules; delete them in NIRUSEC or with `sudo ufw status numbered` and `sudo ufw delete N`.
- **Files:** settings in `~/.config/niruchess/config.toml`, saved games (PGN) in `~/.local/share/niruchess/games`, and the game in progress in `~/.local/share/niruchess/current.pgn`, so quitting never loses a game.
- NIRUCHESS also runs on Windows and other Linux systems: see the releases on GitHub.

Full documentation: [github.com/nirucon/niruchess](https://github.com/nirucon/niruchess).

## NIRUTANK: retro artillery

NIRUTANK is hidden-grid artillery on land. Both sides hide their vehicles (jeep, truck, tank, command vehicle and an L-shaped radar truck; more on the bigger boards) on a map of forests, hills, lakes, dunes, ruins and snow, then take turns shelling the other's sector. The enemy's sector is a green radar screen with a sweeping beam that shows only what you have found; your own is a field map with your vehicles and the enemy's craters. Destroyed vehicles stay as burning wrecks. Sounds are chip sounds made at run time, with a march on the title screen. Status: beta.

    nirux extras install nirutank
    nirutank                      # --fullscreen or --windowed

| Key | Does |
|---|---|
| Arrows, mouse | Aim |
| `Return`, click | Fire; when deploying, place a vehicle (on a placed one: pick it up) |
| `1` `2` `3` `4`, `Tab`, wheel | Shell, cluster shell, drone, smoke (smoke is aimed at your own sector) |
| `5` or `B` | Artillery barrage: two targets in one turn |
| `R`, right click | Turn a vehicle when deploying; `A` places the rest, `F` is ready |
| `Esc` | Menu: resume, resign, settings, help |
| `M`, `C`, `P` | Sound on or off, CRT look, next palette |
| `F11` | Fullscreen |

- **Terrain:** forest and palm groves hide what a shell hits (UNCERTAIN until a second shell, a drone or a wreck confirms it); hills, dunes and ruins need two hits per vehicle cell, and ruins stop cluster splash; water holds no vehicles; frozen lakes carry only tracked vehicles; in winter a snowstorm drifts across the map and hides what it covers.
- **Ammunition** is limited by the board: the shell never runs out, the cluster shell hits five cells, the drone shows which of nine cells hide a vehicle, and smoke hides nine cells of your own sector for two enemy turns. Boards: 8x8 QUICK (about 5 minutes), 10x10, 12x12 and 14x14 LONG.
- **Campaign:** fifteen missions in five theatres (forest, fjord, desert, city, winter), three each, which unlock anti-air (shoots down drones next to it), artillery (two shells in one turn, then three turns to reload), the armoured carrier and the snow tracker. Unlocked vehicles can be added to skirmish and network games. The computer plays EASY, NORMAL or HARD; HARD reasons over every way the remaining vehicles can stand on the terrain, and never sees your board.
- **Network games:** one player hosts (TCP port 7466, only while hosting, announced on the LAN over UDP 7467) and picks the map and vehicles; the other picks the game from the join screen, an online Tailscale peer, or types a name or address. Only local network and Tailscale addresses are accepted. Neither side sends its board: each answers the other's shots, commits to its placement with SHA-256 before the first shot, and reveals it at the end, when every answer is checked (PLACEMENT VERIFIED). A dropped connection resumes the battle.
- **Firewall:** when the firewall (NIRUSEC, ufw) is on, installing NIRUTANK allows TCP 7466 and UDP 7467 from the local network (10/8, 172.16/12, 192.168/16, 169.254/16, and fc00::/7 and fe80::/10 when ufw has IPv6) with the comment NIRUTANK; Tailscale is open in every NIRUSEC profile already. The nightly update leaves this for the next `nirux extras install nirutank` in a terminal. Removing NIRUTANK keeps the rules; delete them in NIRUSEC or with `sudo ufw status numbered` and `sudo ufw delete N`.
- **Palettes:** with `palette = "auto"` (the default) NIRUTANK follows the NIRUX theme while it runs; FIELD MAP, RADAR, AMBER and NOIR are built in. The radar sweep, the CRT look, sound and animation speed are on the settings screen. An idle game uses no CPU.
- **Files:** settings in `~/.config/nirutank/config.toml`, campaign progress in `~/.local/share/nirutank/campaign.toml`, and the battle in progress in `~/.local/share/nirutank/battle.json`, so quitting never loses a battle.
- **Data:** vehicles, terrain, ammunition, boards, theatres and missions are TOML files built into the program; see the repository to add more.
- NIRUTANK also runs on Windows and other Linux systems: see the releases on GitHub.

Full documentation: [github.com/nirucon/nirutank](https://github.com/nirucon/nirutank).

## NIRUX AUDIO: audio plugins

Audio plugins for REAPER and every other Linux DAW, in one package. They are native CLAP, VST3 and LV2 (NIRUNAM, NIRUSYNTH, NIRUBEAT, NIRUTUNE, NIRUMIX, NIRUSAMPLE, NIRUSPACE, NIRUGATE, NIRUDRONE, NIRUCOMP, NIRUSOUNDSCAPES, NIRUMOOD, NIRUDRUMS, NIRUREPAIR, NIRUKEYS, NIRUSHAPE, NIRUREF, NIRUDAMB, NIRU 4T DARKNESS, NIRUDECAY, NIRUOMEN, NIRUPULSE and NIRUSVARTSYNTH: CLAP and VST3), light on the CPU, and share one editor with the NIRUX look: a retro LCD preset display, A/B, your own presets and VU meters, in the colours of the current NIRUX theme (or Omarchy theme). They are made for dark, heavy music (doom, death, dark ambient, death industrial, ritual percussion) and work just as well on ordinary tracks and mixes. Status: alpha.

    nirux extras install nirux-audio   # prebuilt plugins; NIRUX_EXTRAS_FROM_SOURCE=1 builds them here
    nirux-audio list                   # the installed plugins and their formats
    nirux-audio doctor                 # check that a DAW will find them
    nirux-audio presets                # open the folder with your own presets
    nirux-audio piano install          # the samples of NIRUKEYS' Grand (sampled), about 113 MB (remove, status)
    nirux-audio external list          # third-party plugins it installs (TONE3000): status, install, update, remove
    nirudamb                           # NIRUDAMB as a standalone app, also in the launcher
    niru4tdarkness                     # NIRU 4T DARKNESS as a standalone app, also in the launcher
    nirupulse                          # NIRUPULSE as a standalone app, also in the launcher
    nirudrone                          # NIRUDRONE as a standalone app, also in the launcher
    nirusvartsynth                     # NIRUSVARTSYNTH as a standalone app, also in the launcher
    nirudaw                            # NIRUDAW, the DAW of the suite, also in the launcher

The plugins go to `~/.clap`, `~/.vst3` and `~/.lv2`, the folders every Linux DAW scans. Let the DAW rescan afterwards (REAPER: Options > Preferences > Plug-ins > Re-scan); they are listed under the vendor NIRUX.

| Plugin | What it does |
|---|---|
| NIRUTAPE | Tape saturation and compression: Drive, Bias, Compression, Tape (Warm, Hot, Clean), Speed, Age, Wow, Hiss, Auto gain; 16 presets |
| NIRUVERB | Reverb with seven spaces from Room to Cathedral, Cave and Abyss, decays up to 60 s, a pitch layer (octave down or up, fifth), Freeze, Ducking and Drive; 16 presets |
| NIRUDELAY | Tape, Multi-head, BBD, Digital and Reverse echo, synced to the tempo, Feedback up to 120 %, Freeze, Ping-pong, Diffusion; 17 presets |
| NIRUEQ | Low cut, a vintage low band (Boost and Atten), two bells that can be dynamic (they move only when their band gets loud), high shelf or bell, high cut, Character (Clean, Console, Tube, Tape), Mid/Side, Auto gain, a curve over a live analyser; 27 presets |
| NIRUFX | Chorus, Ensemble, Flanger, Phaser, Vibrato, Tremolo, Rotary, Ring, Drift and Sweep (a tempo-locked auto-filter with steps, an input trigger and auto-wah), synced to the tempo; 44 presets |
| NIRUVOC | Vocal chain: resonance suppressor, de-esser with a consonant tamer for hard S and T sounds, leveller for even takes, compressor, tone; 18 presets from Death Growl to Podcast Voice (22 ms latency, 12 ms in Low latency mode) |
| NIRUNAM | Neural Amp Modeler (`.nam`) player with cabinet impulse responses and an amp-style EQ |
| NIRUMASTER | Mastering chain: EQ (minimum or linear phase), multiband, glue, saturation, stereo with mono bass, a clipper before the true-peak limiter (Clip), dither, and BS.1770 loudness meters with targets and a level-matched compare; 25 presets |
| NIRUMASTERLAB | Mastering suite, an app (`nirumasterlab`) and a plugin. A quick start (songs, style, how loud, where you release, MASTER ALBUM), a suggested preset from your mixes, reference matching, a Ready to release bar with FIX buttons, one-click deliverable bundles, before and after at equal loudness, drag and drop, and the REAPER action *NIRUX - Send to MASTERLAB*. Beyond that: an album list and a timeline (move, trim, fades with curves, crossfades, split, clip gain and repair, CD track and index markers, vinyl and tape sides, undo history); eight macros with an Advanced page; 49 presets for the dark and heavy styles and vintage tape and, since 0.15, seven general styles (Rock, Pop and Modern, Electronic, Hip Hop, Acoustic and Folk, Jazz and Classical, Spoken Word and Podcast) with 21 presets, plus your own presets, snapshots and templates; a monitor section and tonal balance per style; CLAP and VST3 plugins in insert slots (each in its own process); mix revisions and a watch folder; deliverables for WAV, FLAC, MP3, AAC, Opus, CD (DDP write and read, burning with CD-Text via cdrdao), vinyl and tape, with checks, reports and plant documents (PQ sheet, ISRC list, label copy as PDF); an error scan. New in 0.15: a style, target or variant plays the moment you click it, level matched, on a loop of the loudest 15 seconds; listen through every style, star and compare blind; hold D for the delta and O for the original; a detail layer (an ON switch on every stage, band solo, full multiband controls, M/S EQ, EQ curve, limiter character, noise shaping, Punch, Restore, live spectrum, spectrogram and vectorscope); listening through a real codec, streaming preview for eight platforms and a reference list; Ready as a main tab, a glossary, one key map and `nirumasterlab --batch`; F1 shows the shortcuts |
| NIRUDARK | Obscure dark effects in four slots (grain cloud, smear, abyss pitch, metal resonators, catacombs, rust, ritual voice, reverse swell, static, tremor, spectral freeze) with Darkness and Mutate; 31 presets |
| NIRUSYNTH | Instrument: a dark synthesizer with wavetables (incl. throat singing, bowed lyre, hurdy-gurdy, horns, tape choir, cathedral organ), FM, ladder/vowel/comb filters, a modulation matrix, drone hold, a tempo-locked Sweep stage and built-in effects; 192 presets, among them gothic sounds, Satie and lofi pianos, Retro SID and Sweeps and Pulses |
| NIRUBEAT | Instrument: a ritual drum machine with 12 synthesised voices or your own WAVs, 8 patterns locked to the DAW's position, MIDI triggering and seven extra outputs; 22 kits from ritual and industrial to old school goth and lofi noir |
| NIRUTUNE | Natural pitch correction: Live (key and scale or auto, amount, speed, humanize, vibrato, Natural/Tight/Hard) and Edit (capture a take, move and straighten notes in a piano roll, saved with the project) |
| NIRUMIX | Mix assistant: put it last on each track; every instance shows all tracks' spectra, masking and balance against a genre profile, with one-click fixes, Unmask and optional AI advice |
| NIRUSAMPLE | Instrument and sample studio: sampler and granular engine (classic, granular with freeze and stretch, slice); records from the track input, the desktop or one application; loads WAV, FLAC, MP3, Ogg and AIFF; edits, repairs (noise, hum, clicks) and prints 35 effects into a new sample; saves 24-bit WAV into a sample library |
| NIRUSPACE | Convolution reverb for your own impulse responses (or six built-in spaces), with CAPTURE to record a space with a speaker and a microphone |
| NIRUGATE | Gate, transient shaper and ducker with a sidechain input (track channels 3/4) and a tempo-synced pump |
| NIRUTUNER | Strobe tuner for guitar and bass with 25 tunings and a mute |
| NIRUDRONE | Instrument and app (`nirudrone`): generative drones from one key or a chord that sound finished when you hold a key. Five macros (Darkness, Texture, Motion, Distance, Decay), the Arc (a form over 3 to 30 minutes or 16 to 256 bars: Descent, Ritual Rising, Storm and Void, Ebb, Long Night), layers including grains, choir, abyss, strings and weather, Key and Scale, Freeze, repeatable with a Seed; 57 presets in twelve worlds |
| NIRUDIST | Eleven oversampled distortion circuits from overdrive and the Swedish chainsaw to octave fuzz, industrial and crush, and three gentle Mix circuits for tracks and buses; Auto Level Static (calibrated) or Riding; put it before NIRUNAM |
| NIRULOFI | Lo-fi media and devices: sampler, broken media, vinyl, shellac, radio, shortwave, codec, film, VHS and small speakers; the medium's noise follows the input and fades out in silence (Noise Mode: Follow, or Always) |
| NIRUCOMP | Compressor with Clean, FET, Opto, Tube and Smash characters, sidechain and parallel mix, Auto Makeup Off, Riding or Static (the default for a new instance), and a multiband mode (Bands); 39 presets for drums, beats, vocals, bass and buses |
| NIRUSOUNDSCAPES | Instrument: synthesized dark choirs, strings, brass and textures; 53 presets |
| NIRUMOOD | Instrument: a classic ladder-filter analog synthesizer (three oscillators, mixer overdrive, Mono, Legato, Paraphonic or Poly, arpeggiator, tempo-locked SWEEP); 93 presets |
| NIRUSTRIP | Vintage console channel strip: eight desk models with their preamps, transformers, EQ curves and compressors, Channel, Group and Bus modes; 42 presets |
| NIRUDRUMS | Instrument: sampled acoustic drums from NIRU-DS drum packs (2.0: kits that mix drums from several packs, with mic layers, MATCH LEVEL and SAVE KIT), DrumGizmo, SFZ, Hydrogen and WAV/FLAC kits, streamed from disk, a humanizing drummer and 19 stereo outputs besides the main mix; REAPER scripts build the tracks |
| NIRUUTIL | Utility and meters: trim and gain, polarity per channel, swap, Stereo, Mono, Left, Right, Mid, Side, M/S Encode and Decode, width, bass mono, balance, DC filter, mono check; EBU R 128 loudness (momentary, short-term, integrated), true peak, correlation, spectrum and vectorscope; no latency |
| NIRUREPAIR | Audio repair: spectral denoise from a learned noise profile (saved with the project), hum removal (Auto, 50 or 60 Hz, up to 12 harmonics), de-click, de-crackle, de-plosive, de-clip and Delta to hear what is removed; 48 ms latency, reported to the DAW |
| NIRUKEYS | Instrument: keyboard instruments to play, not a synthesizer to program: modelled grand and upright piano with half pedal, sostenuto and soft pedal, tine and reed electric pianos, a tonewheel organ with drawbars, percussion, key click and a rotary speaker, and synthesized tape choir, strings and flute, and Grand (sampled), the Salamander Grand Piano from an optional download; 25 presets |
| NIRUSHAPE | Drawn volume, filter and pan shapes, trance gate, stutter and envelope follower, tempo synced or restarted by hits on the input or a sidechain (track channels 3/4); 26 presets |
| NIRUREF | Reference tracks on the master bus: up to four songs played in place of your mix at the same loudness, with tonal balance, loudness, dynamics, width and plain guidance; 14 presets |
| NIRUDAMB | Instrument and app (`nirudamb`): a dark ambient scene console. Six layered channels, each a source (drone, choir, strings, brass, bowed metal, sub, a texture such as wind, cistern, distant machinery, chains, rumble or breath, an Ambience place, or your own WAV) with its own filter, drive, tape, pan, fader, two sends, mute and solo, a key range, a play mode (gate, latch or one-shot) and Evolve, slow seeded walks that keep it moving; a master bus with a tempo delay, a large dark reverb, chorus or drift, distortion, a synced sweep and tremolo, tape wow, flutter, optional hiss and the Darkness macro. Eight scenes per patch morph over a beat to 32 bars, set lists put patches in order, and program change, keyswitches, MIDI learn or the computer keyboard step through them without clicks. Each channel has an FX slot (Grain Cloud, Abyss Pitch, Metal, Ritual Voice, Reverse Swell, Spectral Freeze, Ring Mod, Wavefolder, Decay) and can take the audio input or a Resample loop as its source; the master adds Distance, Shimmer Down, Freeze, Space (convolved rooms or your own impulse response) and Breath. PULSE, a seventh strip, is a dark rhythm channel: eight drum voices (frame drum, ritual drum, taiko, bones, chains, heartbeat, industrial clank, distant thunder), each one of four sounds or a sample, a NIRUBEAT kit or your own kit, with a 16 to 64 step sequencer per voice, its own drum bus and FX. REGISTER moves every note and keeps it under a ceiling, darker by default. Main stereo out plus one stereo out per channel, no latency; 57 patches |
| NIRU 4T DARKNESS | Instrument and app (`niru4tdarkness`): a four-track composing instrument for dark ambient, noir and slow death industrial. Each track plays one source (Abyss, Choir, Bowed Metal, Felt Piano, Vibraphone, Strings, Muted Brass, Upright Bass, Wavetable, Tape Loop with your own samples or a bounce, Atmosphere) in six variants, with four macros (Darkness, Motion, Length, Texture), a filter, envelopes up to a minute, octave, tune, voices, glide and legato, two effect slots (tape, BBD chorus, lo-fi, soft drive, spring, freeze, granular) and a cassette console strip (trim, three-band EQ, reverb and delay sends, pan, fader, mute, solo, arm). The master has a huge reverb (to a minute, freeze, a tail sinking an octave), a tape delay, a cassette or reel tape machine, glue and a soft limiter. Eight snapshots morph over up to a minute, Mutate moves the sound a little, Bounce records tracks into one like a four-track. Main stereo out plus one stereo out per track, no latency; 62 presets |
| NIRUDECAY | Eroding tape loops: captures a loop (by hand or when the transport starts, 1/2 to 16 bars or up to 32 seconds) that plays on and wears a little on every pass until a ghost is left: the highs and the level go, the oxide flakes off in growing gaps, wow, flutter and sag, hiss rises, the stereo collapses, the medium grits. Four media (Ferric Loop, Worn Cassette, Wax Acetate, Steel Wire), 1 to 60 minutes or 2 to 256 passes or Decay by hand, Freeze, Rewind, Reset, Print (generation loss) and Overdub; the loop and its wear are kept in the project; 18 presets |
| NIRUOMEN | MIDI effect: a slow generative composer. Melody, voice-led chords, a bass line and a pedal tone in a key (18 scales), each on its own MIDI channel, notes in bars with rests and long silences, phrases that return and change; host or free clock, seeded (the same seed plays the same music, Lock repeats a cycle), Follow root or chord from the keys you play, Hold, and never a hanging note; DUNGEON mode (NIRUDAW 1.21) for dungeon synth: modal progressions, open or bare fifths in parallel, a fanfare, a double in parallel fifths or octaves and war drums or timpani on General MIDI keys (channel 10); 24 presets |
| NIRUPULSE | Instrument and app (`nirupulse`): big ambient percussion played from MIDI, every hit a small soundscape. Eight pads, each one of thirty original synthesized models (skins, metal, wood and bone, earth and weather, industrial, body, noir) or your own samples (WAV, FLAC, OGG, MP3; drop a file on a pad; up to four layers by velocity or round robin). Per pad pitch, decay, tone, reverse, distance, 1 to 12 players, a tempo swell that lands on the beat, pan, drive, filter sweep, choke groups and vary. Four macros (Distance, Size, Darkness, Decay); master Drive, Sweep, Tape Delay, Abyss Reverb (up to 60 s, freeze), Degrade and Glue. Hold a key to repeat every 1/4, 1/2, 1 or 2 bars in time. Main out plus eight stereo pad outputs; 41 kits in eight worlds |
| NIRUSVARTSYNTH | Instrument and app (`nirusvartsynth`): the room is the instrument. Eight impossible resonating objects (Salt Cistern, Corroded Firmament, Lamplost Shaft, Iron Sternum, Icebound Knell, Harp Over the Well, Marrow Flute, Basalt Larynx) struck, bowed, scraped or breathed into by velocity, the mod wheel and aftertouch, the bed morphing between two. VEIL, the bed (below the split, its own MIDI channel, or latched with Hold) with a PHANTOM sub, and WRAITH, the melody (glide, legato, mono), which makes the bed sing along. A SHADOW of dark noise with every note carved out of it, GHOST (old phrases come back later, worn), drive, bit rot, an analog echo that sinks, a crumbling echo and a hall to an abyss with freeze and a sinking tail, all tuned to one key. Eight macros, MIDI learn, pads; 63 presets |
| NIRUBASS | Instrument: a modelled electric bass from slow, heavy doom to clean ambient lines. Seven voices (P-Bass with fingers, pick or flatwounds, Rickenbacker with fingers or pick, Jazz Bass, Fretless) in E, B or F# standard with four or five strings, each a string model, not samples. A bassist plays the MIDI: it chooses strings and frets, plays overlaps as hammer-ons, pull-offs and slides, and keyswitches from C6 add palm mute, dead notes, harmonics, slides and a chosen string. LOW END makes F#0 read on small speakers; the output is a dry DI for NIRURIG. 20 ready sounds (FUNERAL WALL to AMBIENT SUB), also as REAPER FX chains in `FXChains/NIRUBASS` |
| NIRUTRIGGER | Effect: a drum and percussion trigger. It finds every hit on a kick, snare, tom, conga or overhead track and plays up to 8 slots on it: SUB, NOISE, TOM TONE, CLICK and BOOM synth layers, your own samples or folders (round robin), or a NIRUDRUMS kit piece. Each slot is LAYER (with the original), REPLACE or FILL (only soft hits), with level, pitch, decay, tone, pan and its own output. LEARN or AUTO splits several sounds on one mic (conga open, slap and mute, two toms). A sidechain KEY stops bleed from triggering. Each sample's attack is aligned to the hit, so layers never flam. SIMPLE and ADVANCED pages, look-ahead 0 to 30 ms |
| NIRUSMARTEQ | Effect: an EQ that listens. Pick the channel's ROLE (25, from VOCAL, SCREAM and GUITAR to KICK, FRAME DRUM, PERC, NARRATION, DRONE and MIX BUS) and STYLE (NEUTRAL, BLACK METAL, DOOM / DEATH-DOOM, POST-BLACK, DARK AMBIENT / DEATH INDUSTRIAL, AMBIENT, PAGAN / RITUAL or an OWN style), press LEARN while the track plays: after 15 seconds it proposes at most six bands, each with its reason ("mud at 250 Hz"). AMOUNT, per-band switches, level matched A/B, KEEP (a plain static EQ), SAVE STYLE, TO NIRUEQ; 15 presets |
| NIRUDDS | Instrument: a dungeon synth ROMpler. Sixteen parts on MIDI channels 1 to 16 (or KEYBOARD mode: parts marked KBD split and layered from one keyboard), each playing one of 153 voices in twelve categories (organ, choir, strings, brass, winds, plucked, keys, bells, drums, pads, atmos, heavy) from a ROM NIRUDDS renders itself from the suite's engines the first time a voice is used (cached in `~/.cache/nirux-audio/nirudds/`). Per part a layer, TVF, TVA, LFO, portamento, key range, EQ and drive, sends, an era and its own output. ERA: HOME KEYBOARD 85, ROMPLER 91, GM MODULE 95 or CLEAN. Master: HALL, CATHEDRAL, CAVERN and DUNGEON reverbs, BBD or digital chorus, tape delay, cassette, glue, limiter, and an ATMOS bed (wind, fire, rain, cave drip, deep earth). Macros DARKNESS, AGE, SPACE, MOTION. Any part plays your own SFZ, SoundFont (`file.sf2#N`), WAV, FLAC or a folder named by notes (library `~/.local/share/nirux-audio/nirudds/samples`; the NIRU CC0 dungeon pack in `~/Music/Instruments/CC0 Instruments/` shows up there by itself). Pages MAIN, PARTS (`[` `]` step parts, `,` `.` step voices, `v` the voice list), FX, ERA; the pixel scene turns off on ERA. 32 performances and 26 voice presets; INIT and the three song kits follow NIRUOMEN's DUNGEON channels (melody 1, chords 2, bass 3, drone 4, brass 5, second lead 6, drums on 10). In NIRUDAW: PART OUTPUTS (A TRACK PER PART) in the track menu |

- **The editor:** drag a knob up or down (Shift for fine steps), scroll, double click for the default, right click to type a value. Click the LCD for the presets, SAVE for your own; A/B compares two settings. The gear menu sets the size (100 to 200 %), a fixed NIRUX theme instead of the desktop's, and the reel animation.
- **Drum trigger:** put NIRUTRIGGER on a drum or percussion track (or use TRIGGER in NIRUDAW) to layer or replace hits with synth layers or your own samples; the SIMPLE page is enough for most uses, ADVANCED for bleed filters, KEY and outputs.
- **Smart EQ:** put NIRUSMARTEQ where the EQ belongs on a track (after the amp, before the compressor), choose ROLE and STYLE, play and press LEARN. Another role or style proposes again from what was heard; change a band by hand or press KEEP to make it a normal EQ. SAVE STYLE keeps how a channel you like sounds as an own style (in `~/.config/nirux-audio/nirusmarteq/styles/`) to pick under OWN on other tracks. Nothing leaves the machine.
- **Instruments:** put NIRUSYNTH, NIRUMOOD, NIRUSOUNDSCAPES, NIRUDRONE, NIRUSAMPLE, NIRUBEAT, NIRUDRUMS, NIRUKEYS, NIRUDAMB, NIRU 4T DARKNESS, NIRUPULSE, NIRUSVARTSYNTH, NIRUBASS or NIRUDDS on a track and send it MIDI. Choosing a NIRUBEAT kit changes only the sounds; its PATTERNS view loads grooves (the kits', nine genre packs, your own) and its sequencer plays them when the DAW plays. Separate outputs in REAPER: set a voice's OUT, give the track 16 channels, then right-click the track > Build multichannel routing for output of selected tracks. NIRUSAMPLE has the pages PLAY, EDIT, EFFECTS, RECORD and LIBRARY. For the track input, arm the track with record monitoring on; DESKTOP AUDIO and ONE APPLICATION record through PipeWire (`pw-record`) with no routing in REAPER. Saved samples go to `~/.local/share/nirux-audio/samples/<Category>/`, linked as `~/Music/NIRUX Samples` for the Media Explorer. **Browsing your sounds:** every file field (NIRUSAMPLE, NIRUBEAT voices and MAKE KIT FROM FOLDER, NIRUSPACE, NIRUNAM, NIRUDRUMS PLACES...) opens a file browser with places on the left (Library, Drum machines, Music, Downloads, Home and your own; right-click a place to rename, move or remove it, Ctrl+D adds the current folder), a clickable path bar, a filter (`/`), SEARCH SUBFOLDERS, Favourites and Recent. One click or an arrow previews, a second click or Enter loads the file where it is; COPY TO LIBRARY copies it instead. Places live in `~/.config/nirux-audio/places.toml`. **Sample kits:** a NIRUBEAT kit can carry a WAV for each voice. `nirux-audio kits` turns every machine folder under `~/Music/Drum-machines/<Group>/<Machine>/` into NIRUBEAT kits (up to 8 per large machine, under "Vintage: <Group>") and SFZ kits for NIRUDRUMS; it never overwrites a kit you edited (`--force` does, `--dry-run` shows). To add more: drop a new machine folder there and run the command again, or use MAKE KIT FROM FOLDER in NIRUBEAT's voice panel; kit files in `~/.local/share/nirux-audio/presets/nirubeat/` show up as soon as the menu opens. The `< n/N >` control steps a voice through the other sounds of its kind. File lists preview a sound on one click (Auto preview), and NIRUSAMPLE has PLAY/STOP and LOOP on every page. Drum note names: in the MIDI editor, File > Note names > Load note names from file > NIRUBEAT (installed into REAPER's MIDINoteNames folder), then View > Mode: Named notes.
- **NIRUKEYS:** pick an instrument and play it. Grand and Upright are modelled pianos: the strings beat and ring out in two stages, harder playing makes the hammer brighter, Felt gives the soft, muted piano of dark ambient, and the sustain pedal opens sympathetic strings. Half pedal (CC64 in between), sostenuto (CC66) and the soft pedal (CC67) work. Tine EP and Reed EP growl when played hard. Organ has nine drawbars, percussion, key click and scanner vibrato. Choir, Strings and Flute recall the old tape keyboards; they are synthesized (no tape recordings are used), and 8 s Tape stops each note after eight seconds as on the real machines. Every instrument can go through Drive, the rotary speaker (Slow, Fast or Brake; the mod wheel speeds it up), Tremolo or Autopan, and Tape (Age and Wow). Voices sets how many notes sound at once; the oldest fade out without a click. **Grand (sampled)**, the default instrument, plays a real Yamaha C5, the Salamander Grand Piano by Alexander Holm (CC BY 3.0), from a sample pack that is downloaded once with `nirux-audio piano install` (about 113 MB, checked against its SHA-256, into `~/.local/share/nirux-audio/pianos/`; `nirux-audio piano remove` takes it away, `nirux-audio doctor` says whether it is there). Until it is installed it plays the modelled grand (exactly as Grand) with a quiet hint on the screen, so a new NIRUKEYS and the Init preset play the sampled grand when the pack is there and the modelled grand otherwise. Saved projects and presets keep the instrument they name; an open NIRUKEYS finds a new install within seconds. Hammer picks a harder or softer velocity layer, Felt and the soft pedal darken, Decay below 50 % shortens the notes, Stretch at 50 % is the piano's own tuning, and the pedals, release noise, Resonance and every effect work as on the modelled pianos. The presets Salamander Hall and Salamander Night use it. It keeps about 31 MB in RAM and streams the rest of each note from disk.
- **NIRUSHAPE:** each lane (Volume, Filter, Pan) has four patterns, A to D, that automation can switch, from 1/64 to 4 bars, straight, triplet or dotted. On a curve, click to add a node and drag it, right-click a node to delete it, double-click it to make a step, and drag the small ring in the middle of a segment (or turn the wheel) to bend it; the buttons below load templates, set the snap and copy and paste patterns. GATE is a trance gate of 8, 16 or 32 steps (click toggles a step, right-click for an accent, Shift-click for a tie); STUTTER repeats short slices from a pattern or by chance. While REAPER plays the shapes follow the song position, stopped they run at the project tempo; with Restart by Input or Sidechain every hit (a kick on channels 3/4) starts them again, once or in a loop. Smooth rounds every edge and there is no latency.
- **NIRUREF:** put it last on the master bus and load up to four finished songs (WAV, FLAC, MP3, Ogg or AIFF; other formats when ffmpeg is installed). Listen switches between your mix and the reference with a smooth crossfade (a click on the guidance display does the same). The reference plays at the loudness of your mix (Match: Integrated, Short or Off), or both at a Target such as -14 LUFS. Follow: Song plays it at the project position plus Start, Free starts it at Start on play; Loop repeats a part. Side by side: tonal balance in 1/6-octave bands with the difference, LUFS momentary, short-term and integrated, true peak, PLR, crest, correlation and width. The guidance names only differences that matter ("Your mix has 3.1 dB less low end (50 to 120 Hz) than the reference"). No latency; the mix passes untouched while you hear it, and offline renders never contain the reference (use Listen on Mix for real-time renders).
- **NIRUDAMB:** in a DAW, put it on an instrument track and play it from a MIDI keyboard; the main page shows only what you play live (channels, faders, mute and solo, the scenes and Darkness), and each channel's details are on its own page. The lowest two octaves (from C-1, below any musical key) are keyswitches: scenes 1 to 8, scene and patch back and next, channel mutes and sources. A scene holds the mix and, from 0.20, the effects, Space, Breath and PULSE's bus too; while it morphs, a channel it brings in starts at once and one it takes out goes at the end. Undo (Ctrl+Z) covers PULSE steps, scenes, routing and learn as well, and the host is told the project changed. PULSE follows the host's time signature and has its own output (PULSE page, Output: Main, Main+Own or Own). The factory patches play at about the same loudness. The same instrument runs without a DAW as the app `nirudamb` (NIRUDAMB in the launcher): JACK through PipeWire or ALSA with a 256-frame default, a MIDI input picker with your keyboards' own names and All inputs (a new keyboard shows up by itself and the chosen one reconnects), a LIVE page readable at a distance (keys `[` `]` patch, 1 to 8 scene, T tap tempo, P panic, F full screen; it shows PULSE's pattern and bar, and METER sets the time signature), MIDI clock in (followed smoothly between ticks, so PULSE plays every step once and on time; Song Position Pointer and Continue resume at the right place), and a SETUP page (ADVANCED also lists raw hw: and HDMI outputs). Only one runs at a time: starting it again brings its window up. The MIDI page routes each keyboard to channels 1 to 6, PULSE and Global and sets the MIDI channel each listens to. In a small window tile it shrinks to fit. A keyboard unplugged while keys or the pedal are down lets them go, and notes played on the computer keyboard (KEYS) end when the window loses the focus. RECORD saves the master out as a 32-bit float WAV in `~/Music/NIRUDAMB/`. The session is saved every few seconds and on exit (`~/.config/nirux-audio/nirudamb/`) and comes back at the next start. Patch and set list files work in the plugin and in the app alike. `nirudamb --list-midi` lists the MIDI inputs and `--list-devices` the audio outputs; `nirudamb --no-gui --midi all --set FILE` plays a set list headless, starting on its first patch, from every MIDI input (`--midi "Client: Port"` picks one, `--record FILE.wav` records).
- **NIRUDAMB PULSE:** the PULSE page is a step grid: click or drag to set steps, the tools set velocity, chance and ratchet, and each voice has its own length (16 to 64 steps, so patterns can run against each other); a pattern has one of four step sizes, swing and humanize. Each scene picks a pattern and the change waits for the next bar; run, mute, Fill and Variation play live from keyswitches, pedals and the routing, and on the computer keyboard Shift+7 mutes PULSE, Shift+8 starts and stops it and Shift+9 plays a fill. Under a DAW it follows the host's transport and tempo sample-accurately; in the app it runs on the app's tempo, tap tempo or MIDI clock. SAMPLE loads a WAV into a voice, NIRUBEAT KIT takes a NIRUBEAT kit's sounds, and the P.FX page holds the drum bus (tape or tube saturation, an old 12 or 8-bit sampler, cassette wear, pump, a filter sweep, a short room) and the sends to the master delay and reverb.
- **NIRUDAMB live:** the Input source plays the audio input through a channel; Resample records 1 to 16 bars of the mix into a looping sample on a channel; Stretch slows a sample 2x to 50x. In the app the SETUP page routes each MIDI device to channels 1 to 6, PULSE and Global (keyswitches, learn, program change), so several keyboards can play different channels; in a DAW the MIDI page picks the MIDI channels each NIRUDAMB channel and PULSE listen to. KEYS lets the computer keyboard play when there is no MIDI keyboard (a laptop alone plays a whole set), the key map on MIX and LIVE plays with the mouse, a sound picker sits on each channel plate, Ctrl+Z and Ctrl+Shift+Z undo and redo, pedals trigger with latch and learn, and F1 shows a help sheet of every key.
- **NIRUDAMB RITUAL and KEY (0.21):** RITUAL is one switch that lets the patch evolve on its own over 10 to 40 minutes: it moves between scenes, thins and thickens the channels and fades them on the bar, along an arc you choose (Rise, Arc, Plateau, Fall, Tide), with an Activity amount and a seed, so the same seed plays the same evening again. Your own moves come first, and RITUAL leaves that control alone for a while. In a DAW it follows the transport. The LIVE page shows where in the arc you are and the next phrase. KEY sets a root and a mode (church modes and darker or exotic scales): every channel, PULSE and the computer keyboard follow it, keys outside the scale snap to it or are left alone, and Chord plays voicings, with Drift moving the harmony slowly. Both are off by default and are stored in patches and set lists; every factory patch has a RITUAL setup.
- **NIRUDAMB stems (0.21):** in the app, turn on RECORD STEMS on the SETUP page and RECORD writes a folder in `~/Music/NIRUDAMB` with the mix, each channel, PULSE and the effects return as stereo WAV files (24-bit or 32-bit float) that all start on the same bar line, so they drop straight into REAPER, and a `session.txt` with the tempo, key, patch and files. `nirudamb --stems` records from the start. CC 120 (All Sound Off) now silences everything at once, tails included, while CC 123 (All Notes Off) lets the tails ring.
- **NIRUDAMB loops, DESCENT and gestures (0.22):** every channel has a decaying memory looper on the LOOPS page. It records the channel, the audio input or the mix from the next bar line for 1 to 8 bars and plays it in step with the bars, and each pass wears the loop a little more, like tape: the highs go, wow, flutter, hiss and dust creep in and the pitch wanders (Decay sets how fast, Wear picks Tape, Dust, Drown or Ghost, Hold stops it). Use REC, PLAY, DUB, STOP and CLEAR on the page, Ctrl+1 to Ctrl+6 on any page (Ctrl+Shift clears), or right-click a row to learn a pedal or controller for it (the sustain pedal too). The loopers play on through patch changes, MIX and LIVE show them, and the app keeps the loops with its session; from 0.23 a DAW project keeps them too. DESCENT (its own page) is one knob, or an expression pedal, that takes the patch down: darker, further away, thinner and more worn. Each patch gets a mapping made from itself, or ASSIGN, turn the knobs where 100 % should take them, and DONE. At 0 the patch sounds exactly as before. Four gestures per patch record DESCENT, or a knob you pick, over 1 to 8 bars and play it back as a loop; they are saved in the patch.
- **NIRUDAMB REGISTER (0.23):** REGISTER moves every note up or down (in semitones, octaves or, with KEY on, steps of the scale): every channel, the keyboard, RITUAL's notes and PULSE's pitched voices. CEILING and FLOOR fold any note above or below back by octaves. Recorded audio (the Input source, the loopers, Resample, a Sample channel in Fixed mode) is not moved. The default is set for the whole app on the SETUP page (DEFAULT REGISTER) and the plugin follows the same setting (`~/.config/nirux-audio/nirudamb/register.conf`). It is darker than before: 3 semitones down, ceiling C4, floor C1, chosen by measuring every factory patch. **Patches, set lists and projects made before 0.23 have no register of their own, so they follow this default and now play 3 semitones lower and under C4.** For the old sound, set REGISTER to 0 and CEILING to the top in SETUP, or turn Own on in a patch to give it its own register (the REGISTER group on the RITUAL page; G and Shift+G move it, U changes the unit). RITUAL's Sink lowers the register towards the end of a Fall or Tide arc, and DESCENT Register takes the notes down a step at a time as DESCENT rises. `NIRUDAMB_DEFAULTS=builtin` ignores the settings file.
- **NIRUDAMB kits (0.23):** the KIT page builds PULSE kits from your own sounds. Pads are named after their files (F2 or a double-click renames; the name is saved in the patch). FOLDER AS KIT (F) puts a folder's WAV, AIFF, FLAC, Ogg and MP3 files on the lanes by their names (kick, snare, hat, tom, clap, percussion, shaker, cymbal, metal, noise), with a preview where you can move them and hear them first. Kits are saved and loaded on their own (Shift+K, K) in `~/.config/nirux-audio/nirudamb/kits/`. A missing sample is marked red and FIND AGAIN (G) looks for it nearby by name, size and content; COLLECT (Shift+C) copies every sample of the patch or set list into one folder with relative paths, so the set moves to another computer. Click a pad to hear it. Each pad has START, END, REVERSE and fades on a waveform, and numbered files (`kick_1`, `kick_2`) become round robin layers. CHOP TO PULSE (C) cuts a looper's loop, a file or a FIELD recording of the input at its hits into a new kit of up to 8 pads.
- **NIRUDAMB Ambience (0.23):** a new source with six synthesized places that never repeat: Iron Wind, Far Engine, Tin Rain, Shortwave, Deep Earth and Cave Drip. Their tones follow the channel's note, so KEY and REGISTER move them; Character and Motion shape each. Four new patches use them.
- **NIRUDAMB All Notes Off and All Sound Off (0.24):** CC 123 (All Notes Off) now lets every note go the way a key release does: held, sustained, latched and RITUAL notes end with their normal release and the effect tails ring out (the loopers stop, as before). CC 120 (All Sound Off) stays the hard stop: every voice and every tail fades to silence within 5 ms, without a click. Changing a channel's Pitch or its source while keys are held no longer leaves notes hanging. The Spectral Freeze FX slot spreads its work more evenly over small audio blocks, so it costs less at the worst moment and sounds exactly as before.
- **Help:** rest the mouse on any control and the LCD says what it does.
- **NIRU 4T DARKNESS:** put it on an instrument track. The DECK page is the cassette console: four strips with an LCD for the source, trim, EQ, sends, pan, fader, MUTE, SOLO and ARM, and the master on the right. Click a strip's LCD (or press 1 to 4) for the track's own page: source and variant, the four macros, filter, envelope, voices, effects and keys. ARM chooses which tracks the keyboard plays (layered, or split by each track's key range); MIDI Mode "Channel per track" gives each track its own MIDI channel instead. PLAY sets a scale (the keys snap into it), its root and the bend range. SNAPSHOTS: Shift+click (or STORE) keeps the sound in one of eight snapshots, a click recalls it over the Morph Time (F1 to F8, Shift+F1 to F8 store; program changes 0 to 7 recall). MUTATE (X) moves the macros, filters, envelopes, effects and space a little. BOUNCE records the chosen tracks for 1 to 32 bars from the next bar line into one track, which then plays the recording in step as its Tape Loop; the other tracks are muted and disarmed, free for new parts. A bounce is kept in the project (up to 32 seconds). In REAPER give the track 10 channels and build multichannel routing for the four track outputs. The same instrument runs without a DAW as the app `niru4tdarkness` (NIRU 4T DARKNESS in the launcher): JACK through PipeWire or ALSA, a MIDI input picker with your keyboards' names and AUTO (HARDWARE), the default (see [Hardware controllers](#hardware-controllers)), MIDI clock in or its own clock (Space plays and stops), a LIVE page readable at a distance (1 to 8 snapshots, `[` `]` presets, P panic, F full screen, R record), RECORD to a 32-bit float WAV in `~/Music/NIRU4TDARKNESS/`, and the session back at the next start (`~/.config/nirux-audio/niru4tdarkness/`). From 0.31 it uses about 6 to 10 % less CPU on the heaviest presets with exactly the same sound.
- **NIRUDECAY:** put it on a track or a send and press play: it captures the first two bars (Auto: When empty), then plays them on and on while they wear, by default from fresh to a ghost over eight minutes of playing. CAPTURE takes a new loop at the next bar line (or at once with a length in seconds). Erosion Minutes or Passes lets it wear on its own; Manual leaves the Decay knob to you or to automation, to wear the loop and bring it back. FREEZE holds the wear, REWIND takes back a fifth, RESET restores the loop as captured. PRINT writes every worn pass back onto the loop, so the losses compound; OVERDUB records what comes in onto the loop. The loop follows the transport (Play: Always keeps it going when stopped). With KEEP LOOP on, the captured audio (up to 32 seconds) is saved in the project, so it opens at the same wear. NIRUDECAY has a MIDI input (from 0.30), so in REAPER a knob controller on its track moves its eight main controls (see [Hardware controllers](#hardware-controllers)).
- **NIRUOMEN:** it writes MIDI for the instruments after it; the audio passes through untouched. One instrument: put NIRUOMEN first in the track's FX chain and the instrument after it. Four instruments: put NIRUOMEN on a track of its own with the master send off, add a send to each instrument track with Audio None and MIDI from the lane's channel (1 melody, 2 chords, 3 bass, 4 pedal) to All, and press play (Clock Host follows the transport; Free runs at its own tempo). To keep what it played, arm its track with Record: output (MIDI). Turn THRU off if the instrument should not get the notes coming in, or set the plugin's MIDI output to Replace MIDI bus in REAPER's pin connector. NEW SEED on the screen picks other music; LOCK repeats one cycle; FOLLOW Chord lets held keys choose the chords. In DUNGEON mode the three extra lanes play on channels 5 (fanfare), 6 (double) and 10 (drums), the layout of a NIRUDDS performance (1 melody, 2 chords, 3 bass, 4 pedal), so one NIRUOMEN before one NIRUDDS plays a whole piece.
- **NIRUPULSE:** put it on an instrument track and play C1 to G1 (notes 36 to 43; NIRUX AUDIO calls middle C, note 60, C3), or set Note Map to White keys C3 to C4, or Learned and press LEARN on a pad's page, then a key. Every pad shows its note and lights when it sounds. On KIT a click plays a pad (lower on the pad is softer), a double click opens its PAD page, a right click (or a click on an empty pad) picks its sound; drop an audio file on a pad to play your own sound. Save kit keeps the kit in a folder you choose with copies of its sounds, Load kit opens one, Find missing looks for moved files by name, size and content. The PAD page has SOUND (source, pitch, decay, tone, reverse; with a sample source, click a layer row to choose up to four files), SPACE (distance, players, swell, pan) and CHARACTER (drive, sweep, choke, velocity, vary); FX has the six master modules. Velocity sets how big and near a hit is; the mod wheel and aftertouch push hits further away, pitch bend bends them. Repeat: hold a key and the pad plays again every 1/4, 1/2, 1 or 2 bars with the song. Repeat Grid (0.31) says where the repeats fall: Beat, the default, puts them on the song's grid lines while the host plays (in the app with NIRU SYNC, always), Key counts from the moment you press the key; projects saved before 0.31 load on Key; with the sustain pedal down, a pad you let go keeps repeating until the pedal comes up. Ghosts (0.30): notes 44 to 51 on the Ghost Channel (the Ghosts knob, 10 by default, Off or 1 to 16) play pads 1 to 8 as ghosts, quieter, darker and a whole step lower, wherever no pad is set to those notes; on an AKAI MPK mini 3 that is pad bank B. For separate pad outputs give the track 18 channels in REAPER, choose the pad's Output on its page and build multichannel routing. The app `nirupulse` (NIRUPULSE in the launcher) plays through JACK (PipeWire) or ALSA with a MIDI input picker (AUTO (HARDWARE) by default) and its own tempo or MIDI clock; the keys A S D F G H J K play the pads (Shift for full velocity), RECORD on the SETUP page records to `~/Music/NIRUPULSE/`, and the session comes back at the next start.
- **NIRUDRONE (2.0):** put it on an instrument track, pick a preset and hold a key. The five macros are the main controls: Darkness, Texture (grit, grain and noise), Motion, Distance (near and dry to far in the space) and Decay (worn tape, sagging level and short gaps). The Arc gives the drone a form over 3 to 30 minutes, or 16 to 256 bars at the host's tempo: Descent, Ritual Rising, Storm and Void, Ebb or Long Night. It moves the filter and the darkness, brings layers in and out, freezes and falls silent at set moments, follows the song position while the host plays (a bounce sounds like the playback) and the Seed (the same piece every time); a timeline shows where it is. Key and Scale default to Follow (guessed from the notes you hold) or can be set; the notes you play always set the pitch, the key only steers what the drone adds itself. Freeze holds the drift. MIDI: the mod wheel adds Darkness (in 1.x it added a swell), aftertouch adds Motion, and the sustain pedal holds the notes and freezes. Bend Glide (0.30, default 4 s): pitch bend glides slowly, down to a fifth below at full bend, and the drone grows darker and lower in cutoff the further it bends. Pad Channel (Off or 1 to 16, default 10): notes 44 to 51 on that channel play the Arc's events by hand, Break, Silence, Sub drop, Fifth, Freeze (while held), Swell, Sink and Storm, with the velocity as their depth; they work with the Arc off, and the keys on channel 1 still play those notes. Arc Depth sets how strongly the Arc shapes the piece. Projects saved before 0.30 keep the quick bend and no pad channel. The editor is 900 x 600 with three pages: MAIN (meters for every layer, the key, the macros and the Arc), SOUND (layers and events) and SHAPE (life, envelope, tone, space, key). 57 presets in twelve worlds; 1.x projects and presets sound as before. The app `nirudrone` (NIRUDRONE in the launcher) plays without a DAW: PLAY plays a whole Arc from the key's root with no MIDI, HOLD keeps the notes, RECORD writes a WAV to `~/Music/NIRUDRONE/`, a MIDI input picker chooses the keyboard (AUTO (HARDWARE) by default), and the computer keys Z S X D C V G B H N J M and comma play one octave (Shift an octave up, the arrow keys move the octave). The SETUP page has the audio and MIDI settings. With [NIRU SYNC](#niru-sync-the-apps-play-together) a finished piece does not stop the other apps, and NIRUDRONE never sets the group's tempo.
- **NIRUSVARTSYNTH:** put it on an instrument track and play: keys below the split (C4 by default; NIRUX AUDIO calls middle C, note 60, C3, so the split is the C above it) play the bed (VEIL), keys above it the melody (WRAITH). Hold (or the sustain pedal) keeps the bed sounding; with Source Latch, play a chord on the melody and press Hold and it becomes the bed; with Source Channel the bed listens to its own MIDI channel. The eight macros on MAIN shape everything (Veil Depth, Shadow, Rot, Space, Wraith Body, Ghost, Drive, Darker); LEARN under a macro, then a controller's knob, ties that knob to it. VEIL and WRAITH set each part's object, how it is played (Strike, Bow, Scrape, Breath), pressure and envelope; the mod wheel and aftertouch press harder, pitch bend bends the melody. GHOST on WRAITH sets how long the ghost waits (seconds to minutes) and how much it forgets. SPACE has the shadow, the drive, the key (root and scale; Root Follow takes the bed's lowest note) and the echoes and hall (Freeze, Sink). Pads on channel 10: Hold, Strike, Freeze, Ghost (the last phrase back now), Omen (a new dark sound from the Seed), Next object, Sink and Hush, and the eight objects on bank B. The app `nirusvartsynth` (NIRUSVARTSYNTH in the launcher) plays through JACK (PipeWire) or ALSA; PLAY holds a bed on the root with no MIDI at all, the keys Z to M play, RECORD writes to `~/Music/NIRUSVARTSYNTH/`, NIRU SYNC and SETUP as in the other apps.
- **Wood cheeks (0.25):** every plugin window has a narrow wooden cheek on each side, outside the panel: the window is 26 pixels wider at 100 % (more at a larger scale), and the panel, its controls and where you click stay exactly where they were. Each plugin's grain is its own. Choose `cheeks = "walnut"` (the default), `"ebony"` or `"off"` in `~/.config/nirux-audio/config.toml`, or in NIRUSETTINGS (Studio, NIRUX AUDIO plugins); open plugin windows follow at once and tell the DAW their new width. NIRUDAMB keeps its own cheeks and NIRUMASTERLAB has none. The REAPER theme NIRUX Studio Wood ([nirux-reapertheme](#nirux-reapertheme-reaper-theme)) uses the same wood and the same setting: from NIRUSETTINGS 0.17 and nirux-reapertheme 0.5, changing the setting in NIRUSETTINGS rebuilds it in the new wood at once.
- **Presets:** large banks open by category. Search (or type `/`), Favorites (the star in the LCD), Recent and Tags (Bass, Pad, Sweep, Doom, Goth and more) find sounds across categories; the arrows step within the list you browsed (Shift for every preset).
- **NIRUDRUMS in REAPER:** select its track and run the action *NIRUDRUMS - Build multichannel tracks* (Actions > New action > Load ReaScript, from `Scripts/NIRUX` in REAPER's resource folder) for one named track per output; *NIRUDRUMS - Humanize selected MIDI items* bakes the drummer's timing into the notes. Superior Drummer and EZdrummer libraries are closed formats and cannot be loaded; DrumGizmo kits are the closest free alternative.
- **NIRUMIX and AI:** ASK AI is optional. Put your key in `~/.config/nirux-audio/ai.toml` (provider anthropic, openai, deepseek or openai-compatible; the plugin writes `ai.example.toml` to start from). Only a text summary of the mix is sent, never audio, and only after you have seen it and pressed SEND.
- **NIRUNAM and TONE3000:** download models and impulse responses from [tone3000.com](https://www.tone3000.com), then click the model or cabinet field in NIRUNAM: *Import files or a zip* adds a `.nam`, a `.wav` or a whole zip to the library, and the list picks one. The menu also opens tone3000.com and the library folder (`~/.local/share/nirux-audio/nam` and `.../ir`).
- **Rendering:** an offline render (REAPER's Render, or NIRUMASTERLAB) waits for NIRUDRUMS to load the kit (and NIRUKEYS its piano samples) before the first hit, so a render right after opening a project has every note (playback in real time never waits). NIRUDELAY's synced times reach 4 seconds, so a whole note at a slow tempo is not cut short. Every release passes an audio quality gate: every plugin and preset at 44.1 to 192 kHz and any buffer size, no clicks on switches, exact state recall and no allocation on the audio thread (see `docs/AUDIT-2026-12.md` in the nirux-audio repository).
- **External plugins (0.27.1):** NIRUX AUDIO also installs free plugins by other authors, unchanged from their own releases at a pinned version: they are third-party, not NIRUX code, keep their own name, look and license, and are not themed. The first is **TONE3000** 0.0.14 by TONE3000 (MIT license, [github.com/tone-3000/tone3000-plugin](https://github.com/tone-3000/tone3000-plugin)): NAM guitar and bass amp captures and IRs browsed and downloaded from tone3000.com, as CLAP, VST3 and LV2 (TONE3000 in the DAW's list) and the app `TONE3000` (in the launcher). `nirux extras install nirux-audio` and every update download it, check its SHA-256 and put it where TONE3000's own installer does (`~/.clap`, `~/.vst3`, `~/.lv2`, `~/.local/bin/TONE3000`, factory presets in `~/.config/TONE3000/Presets/Factory`); a copy you installed by hand is taken over. A failed download only warns and the next update tries again. `nirux-audio external status` shows its state (also in `nirux-audio list` and `doctor`, which warns when libcurl, ALSA or FreeType are missing). **To opt out:** `nirux-audio external remove tone3000` removes only what NIRUX AUDIO installed (your own TONE3000 presets, its settings and log stay) and turns it off, so updates leave it out (`tone3000 off` in `~/.config/nirux-audio/external.conf`); `nirux-audio external install tone3000` brings it back.
- Your presets are in `~/.local/share/nirux-audio/presets/`, the editor settings (shared by every plugin) in `~/.config/nirux-audio/config.toml`. `nirux extras uninstall nirux-audio --purge` also removes your presets and libraries.
- **NIRUUTIL:** put it anywhere for gain staging, polarity, M/S and width, or last on the master as a meter. Integrated loudness and the true peak maximum start again each time you press play. Mono check plays the mono sum (meters too); Bass Mono makes everything below its frequency mono and leaves the rest. For M/S work, put one NIRUUTIL on M/S Encode, your plugins after it (left is mid, right is side), and a second NIRUUTIL on M/S Decode.
- **NIRUREPAIR:** to clean noise, find a second or more with only noise, turn Learn on while it plays, then off, and turn up Reduction; without a learned profile it follows the noise floor, which can mistake a note held longer than about 2 seconds for noise. Hum Auto finds 50 or 60 Hz by itself after two seconds. De-clip lets peaks go over the clip level, so lower Output. Delta plays only what is taken away, to check that nothing of the music goes. The plugin is 2304 samples late (48 ms at 48 kHz) at every setting; REAPER compensates for it on playback, so use it on recorded tracks rather than while you play live.
- **New modes in 0.16:** NIRUCOMP *Bands: Multiband* splits low, mid and high (X low, X high) and compresses each on its own, with Low, Mid and High thr moving each band's threshold. NIRUEQ's two middle bells have *Dynamic* (how far the bell moves, cut or boost) and *Dyn thr* (where it starts): for harshness or mud that is only there when the part gets loud. NIRUMASTER's *Clip* shaves the sharpest peaks before the limiter (at 100 % it clips at the ceiling); it adds 4 samples of latency to NIRUMASTER, which the DAW compensates. NIRUDARK's *Spectral Freeze* module holds the sound's spectrum (an endless drone at full Freeze), blurs it and scatters it; its wet sound comes 43 ms late, like a short pre-delay. Old projects sound as before: every new control starts where it does nothing. In VST3 projects, automation of NIRUDARK's slot Module may point at a neighbouring module after the list grew; redraw it.
- **MIDI CC in VST3:** the instruments take MIDI CC 0 to 127 and pitch bend in VST3 too (hosts that pass CCs to VST3 plugins as parameters, such as Cubase and Bitwig, reach them).
- **NIRUMASTERLAB delivery (0.16):** Bits *32F* writes a 32-bit float WAV master (undithered; FLAC stays 24-bit). MP3s are encoded from the float master. Ready shows an invalid UPC/EAN or ISRC, duplicate ISRCs, CD-Text that a CD cannot carry and missing MP3, AAC or Opus encoders before you render. The automatic digital ceiling is -2 dBTP for targets louder than -14 LUFS.
- **NIRUMASTERLAB five steps (nirux-audio 0.60):** the Start page walks you through 1 FILES, 2 WHAT IS IT (single, EP or album; where it goes: Bandcamp, streaming, CD, 12-inch and 7-inch vinyl, cassette), 3 TRACKS AND JOINS, 4 SOUND and 5 DELIVER, with BACK and NEXT (`Alt+Left` / `Alt+Right`). On SOUND, WHAT BOTHERS YOU? has ten plain complaints (too boomy, muddy, harsh, too quiet and more) that move the macros a little, with A/B at the same loudness. Versions keep earlier masters to compare, the client package makes MP3s and a feedback sheet per song, and feedback can be imported back as notes on the Timeline.
- **NIRUMASTERLAB song starts (0.60):** one mix file that holds two songs becomes two album tracks while it is mastered as one piece. SONG START or `Shift+M` on the Timeline adds one at the playhead (BEFORE THE ATTACK and QUIETEST POINT place it for you); digital files are cut on the sample and join gaplessly, CD tracks start on a CD frame. HEAR JOIN (`J`) plays the last 5 s of a song and the first 5 s of the next.
- **NIRUMASTERLAB problem spots (0.60):** the Ready page lists the places in the mixes that need a decision (lows piling up, a harsh top, sibilance, out of phase moments, level jumps, quiet passages, clipping), with PLAY, B for before and after, FIX only at that place, FIX ALL and UNDO. Checks now say where a problem happens, and some get FIX ONLY THERE. `--fix-spots` does the same in `--render` and `--batch`.
- **NIRUMASTERLAB album batch and NIRUDAW (0.60):** `nirumasterlab --batch DIR --album [TITLE]` masters a folder as one record (`--order`, `--markers`, `--titles`, `--sides`, several `--bundle`s). File names are plain ASCII by default while the tags keep every character. IN NIRUDAW opens a track's mix in NIRUDAW, and a mix exported there comes back as the track's new mix; `nirudaw new NAME --audio FILE` and `nirudaw open DIR` do the same from a terminal.
- **NIRUMASTERLAB AI ASSIST (0.60):** an optional page (`Ctrl+Alt+A`) where an AI model of your choice proposes changes as cards (song starts, notes, macro moves, fixes) that you apply or skip one by one; it measures with the same spot finder as the Ready page. `nirumasterlab mcp` lets an MCP client do the same. It is off until you turn it on.
- Studio mode (chapter 10) turns on by itself when REAPER opens; reaper-suite (below) gives REAPER and PipeWire realtime priority.

Full documentation: [github.com/nirucon/nirux-audio](https://github.com/nirucon/nirux-audio).

### NIRUDAW: the DAW of the suite

From nirux-audio 0.33, NIRUDAW (`nirudaw`, NIRUDAW in the launcher) records, edits, mixes and plays live with the NIRUX AUDIO plugins, every one hosted inside NIRUDAW: no plugin scanning, no bridging, no third-party plugins. When you need more, export the project to REAPER with the same plugins. The full guide is `docs/NIRUDAW.md` in the nirux-audio repository.

- **First start** asks only for the audio device: the computer alone works (a safe buffer), an interface such as a UMC1820, a Focusrite or an Mbox gives every input and a headphone pair. A Bluetooth headset works for listening, with a warning that recording will not line up. Every interface keeps its own profile (rate, buffer, channel names, the latency measured with a cable), remembered by itself in `~/.config/nirudaw/devices.json`.
- **Two programs:** the engine plays the sound and the window shows it. If the window crashes, the sound goes on and the window comes back within a second.
- **Projects** are folders in `~/Music/NIRUDAW/<name>/` (`project.json`, `media/`, `versions/`, `live/`, `export/`), saved with `Ctrl+S`, autosaved a minute after a change, and every save keeps a version. Undo (`Ctrl+Z`) reaches every change. New projects start empty, with one synth and one audio track, or from ENSAMVERK: DRONE, MELODY, PULSE and TEXTURE with the ROOM, TAPE, GRID and DIRT busses and four song parts.
- **Four views** on `F1` to `F4`: RECORD (tracks, timeline, song parts, clips, automation lanes), EDIT (a piano roll made for the keyboard, with scale highlight and lock, ghost notes, quantize with strength, humanize and lanes for velocity, the mod wheel, pitch bend and the knobs K1 to K8; the audio clip editor), MIX (strips with effects, sends, pan, fader, mute, solo and phase; busses; the master with loudness and a limiter) and LIVE (the song parts on stage). `Ctrl+Shift+D` gives a view its own window, for example the mixer on a second screen.
- **Recording:** `R` arms the selected track; REAPER's keys record (from NIRUDAW 1.0.2): `E` records, and while recording throws the take away and records again from the same start; `Alt+E` stops and keeps the take; `Shift+E` keeps it and records again, a new take on the same clip. While it records the take grows on its track: the waveform as it comes in, the notes as you play them. `Ctrl+R` records or stops recording while the song goes on, `C` the click, `Shift+C` the count-in, `Ctrl+Alt+C` pre-roll, `L` the loop (a take per pass). Audio is 32-bit float WAV that survives a crash. `Shift+R` makes a clip of the last phrase you played even when nothing recorded.
- **Automation:** AUTO in the top bar writes while it plays: TOUCH while your hand is on a control, LATCH from the first move until stop. Faders on screen or on a nanoKONTROL2, a plugin's own knobs and the MPK mini 3's knobs and mod wheel are written; each play is one undo step.
- **Export** (`Ctrl+E`): the mix, a region or stems with their tails, WAV 24-bit, WAV 32-bit float or FLAC, optionally normalized to a loudness (never above -1 dB true peak), and a REAPER project (`.RPP`). From NIRUDAW 1.1 also MP3 (320 kbps or V0) for listening and sharing, with the project name and an artist in the tag; it uses the system LAME library (`libmp3lame`), which NIRUX installs on every distribution. Without it the MP3 buttons are greyed.
- **Live:** a part with HOLD repeats until you go on (`Right`, a pedal or a pad); the change comes on the bar, at the part's end or with a crossfade. The red button (or `R`) records every track and the master into `live/`. `Ctrl+Escape` is panic (also the FCB1010's pedal 9, or a learned button); from NIRUDAW 1.0.3 `F3` is the Mix view in Live too.
- **Controllers** work without setup: the MPK mini 3 plays the armed or selected instrument, its knobs move the instrument's K1 to K8 and its joystick bends and moves the mod wheel (with "MPK pads choose parts" in Settings its pads 1 to 8 choose the parts in Live); the nanoKONTROL2 (through NIRUNANOK2 while NIRUDAW has the focus, or on its own) has the volumes, pans, solo, mute and arm of eight tracks (in banks that follow the selected track) and the transport; the FCB1010 (Program Change on channel 1) has reaper-suite's studio pedals from NIRUDAW 1.0.2: record or again (0, like `E`), stop and keep (1, `Alt+E`), keep and again (2, `Shift+E`), play (3), undo (4), click (5), count-in (6), rewind (7), loop (8), marker (9), tracks (10, 11), arm, monitoring, mute and solo of the selected track (12 to 15), takes (16, 17) and panic (19). In Live it steps the parts (0 previous, 1 next), plays (2), holds (3), records Live (4), clicks (5), undoes (6), sets a marker (7), loops (8), panics (9), records (10), stops (11), counts in (12), selects tracks (13, 14), arms the selected track (15), rewinds and forwards (16, 17). Its expression pedals are the master volume (CC 27) and the click volume (CC 28). MIDI learn is in Settings. MIDI clock can go to every hardware output or one by name (an MPC One).
- **New MIDI clips** (from NIRUDAW 1.0.2): drag on an empty part of an instrument track's lane in Record; the clip follows in whole bars (Alt: the grid) and shows its length, and when you let go it opens in Edit with draw mode on. A double-click on an empty lane makes one bar, `Insert` one on the selected instrument track at the play position (or the loop). `Enter` (or a double-click, or `F2`) edits the selected clip.
- **Instruments, presets and effects** (from nirux-audio 0.36, NIRUDAW 1.0.3): each track header in Record shows the instrument (click: its window, `F`; right click: swap it), the preset `◀ name ▶` (the arrows, the mouse wheel or `Ctrl+Left` and `Ctrl+Right` step; click the name for a searchable list with favorites and recent presets, shared with the plugins' own windows) and `FX n` (`Shift+F`): a slim panel at the left with the instrument and the effects, bypass, OPEN, remove, drag to reorder and `+ ADD EFFECT`. A preset change is one undo step and is saved in the project. Plugin windows stay above NIRUDAW and open where they were on that screen setup. A new track (`N`) asks for the instrument and then its preset. PREVIOUS PRESET and NEXT PRESET can be learned on a controller.
- **Render and freeze** (the FX panel, from NIRUDAW 1.0.3): RENDER plays a track into a new audio track that takes over its fader, pan and sends, and mutes the source; FREEZE also puts the source's plugins to sleep to save CPU; UNFREEZE brings it back.
- **Checking the hardware** (from NIRUDAW 1.0.3): Settings, DEVICE, TEST plays a tone on one output at a time (-24 dBFS unless you pick another level), shows a meter on every input, reaches the cable latency measurement and lists the MIDI inputs with a lamp that blinks when they send (the MPK mini 3, nanoKONTROL2 and FCB1010 are named). The first start offers this page after the device pick.
- **More editing** (from NIRUDAW 1.0.3): drag the loop mark at a MIDI clip's top right corner to repeat it (the repeats are dimmed and follow the first copy); a right click on an empty instrument lane offers NEW MIDI CLIP; new MIDI clips are named after the track and take ("SYNTH T2") and `Shift+N` renames one. In Edit, HEAR (`A`, on at the start) plays notes as you draw and move them, STEP (`Insert`) writes notes and chords from a MIDI keyboard one grid step at a time (`0` rests), and `+`, `-` and `Shift+Z` zoom (to the selection). `W` goes to the start, like `Home`.
- **The mixer's looks** (from nirux-audio 0.37, NIRUDAW 1.1): `V` in Mix (or the buttons at its top left) steps through DEFAULT, COMPACT (narrow strips for many tracks on a laptop) and CONSOLE, a vintage desk on NIRUSTRIP with VU needles, a gain reduction needle, a larger channel on a click of its name and eight desk models with their own panel colours; NIRUSTRIP is added to a track the first time you touch its knobs. The look is kept per screen setup. The effect slots in DEFAULT have a macro knob for the plugin's main control. With the plugins' cheeks setting on, Record and Edit get wooden cheeks and the CONSOLE a wooden frame.
- **HEAT** (from NIRUDAW 1.1): the master strip's HEAT knob gives the mix an analogue desk's colour, a slightly different channel per track (DRIFT) and the bus, with TONE, NOISE and XTALK; A/B plays it without HEAT at the same loudness. Export keeps HEAT; at 0 it is off.
- **Drums, samples and colours** (from NIRUDAW 1.1): `Shift+D` (HITS) turns a drum track's clip into a grid of hits with named rows and accents; ALL DRUMS shows every drum track in one grid. `B` in Record opens the sample panel (MUSIC, DRUMS, LIBRARY): click a sound to hear it, drag it onto an audio track or anywhere else for a new NIRUSAMPLE track. Sixteen named colours for tracks, and `Ctrl` + right click gives a clip, marker or part its own.
- **Versions, undo list and templates** (from NIRUDAW 1.1): `Ctrl+Alt+O` lists the project's versions (RESTORE is one undo step and keeps the current state first), `Ctrl+Alt+Z` the last 50 undo steps by name, and SAVE AS TEMPLATE on a track's name keeps its instrument, effects and sound for the TEMPLATE tab of a new track. Settings, DEVICE, TEST has a HARDWARE CHECKLIST for the UMC1820, Scarlett, Mbox, the laptop's sound, MPK mini 3, nanoKONTROL2 and FCB1010.
- **Live sets** (from nirux-audio 0.38, NIRUDAW 1.2): a setlist of projects in Live (`S`), the next song made ready while the current one plays and changed in a moment with `Shift+Right` and `Shift+Left`, FCB1010 programs 18 and 19 or MPK pads (bank B). Show mode (`Ctrl+Shift+L`) locks deletes, new tracks, undo and opening projects, warns big when the CPU headroom gets small, and `V` in Live is a big stage view. `G` in Live or `Ctrl+M` drops a GOOD marker (also into a running Live recording); `Ctrl+Alt+M` lists them. A part can keep a snapshot of the mix (right click the part, SNAP) and glide into it over 1 to 16 bars (MORPH IN). Settings, MIDI can follow an external MIDI clock (an MPC One): start, stop, song position and tempo.
- **Arranging and takes** (from NIRUDAW 1.2): `Ctrl+Insert` and `Ctrl+Delete` insert and delete bars across every track, `Alt+D` copies the part after itself (VERSE 2); right click a part or the ruler for more. `Alt+T` opens a clip's takes as lanes to comp the best sections. `Alt+R` makes clips of the last two minutes played into the armed audio inputs, even when nothing recorded (retro capture).
- **Creative tools** (from NIRUDAW 1.2): clip effects (`Alt+X`: reverse, half speed, stretch x4 to x50, transpose) render a new take; `Shift+G` in Edit opens NIRUOMEN's GENERATE strip (`Alt+G` writes a suggestion, `Alt+Shift+G` a new seed); the VARY die on a track header (`Alt+V`) nudges the preset a little; automation lanes draw a RAMP, SINE or DRIFT over many bars in one drag; drop a finished song on Mix and `Ctrl+Alt+R` switches to it, loudness-matched, for an A/B.
- **Played notes** (from NIRUDAW 1.2): the piano keys and HEAR in Edit always play the clip's own track, and a quick tap or pad hit sounds even when it is shorter than an audio block (a NIRUSAMPLE drum on its own track was silent before). Keys from a MIDI keyboard go to the armed instrument tracks, or to the selected one; the status line says once when they play another track than the selected one.
- **The track menu and duplicating** (from nirux-audio 0.40.1, NIRUDAW 1.2.3): right click a track header in Record, or a channel name in Mix, for DUPLICATE TRACK, DUPLICATE WITHOUT CLIPS, RENAME, FREEZE or UNFREEZE, SAVE AS TEMPLATE, DELETE TRACK and the colours as swatches (arrow keys, `Return` and `Escape` work). DUPLICATE TRACK (`Ctrl+Alt+D`, or `Alt` + drag a track header) copies the sound exactly (instrument and effects as they are, levels, sends, input, colour, automation) and the clips, right below as "SNARE 2", in one undo step. A track's input shows on its meter only while it is armed or monitoring (blue, with an IN mark), the FX panel's buttons answer one click and the panel docks beside the views, and the CONSOLE closes unused room with blanking plates. A stopped, silent project now costs much less CPU.
- **A console you can hear** (from nirux-audio 0.41, NIRUDAW 1.3): in CONSOLE, turning Thresh, Ratio or an EQ band switches its DYN or EQ section in by itself (one undo step), and the knobs of a section that is out are dimmed. The top half of Drive is a clear colour now, with an AUTO cap (auto gain) and a colour LED beside it; strips made before keep their old sound until you turn their Drive. Every channel has a DESK button for an A/B without the strip, a clip LED (click the meter to clear it) and the fader's dB; a frozen track's channel is grey and says "FROZEN: unfreeze to change". The wide channel (click a name) adds Attack, Release, Makeup, Mix, the Qs, the gate's Range, an EQ curve, three sends (`Alt` + click: pre or post), ARM, MON, OUTPUT and INSERTS. Right click anywhere on a channel in every Mix look for the track menu with COPY STRIP, PASTE STRIP, RESET STRIP and CHANNEL PRESET (VOCAL, KICK, SNARE, BASS, DRUM BUS, PAD, GUITAR, WARM).
- **Tempo, parts and songs** (from NIRUDAW 1.3): the TEMPO row in Record holds tempo and meter changes (double-click adds one, drag up and down for the BPM, right click for a ramp or a meter); playback, the click, export, the REAPER export and MIDI clock follow them, and the top bar shows the tempo where you play. Parts are song sections: right click for a name (INTRO, VERSE 1, CHORUS, BRIDGE, OUTRO and more), drag a part to move its music on every track, `Alt` + drag to copy it, delete it with its bars to close the gap, and click its loop sign to loop it. The SONG strip at the top shows the whole form at any zoom (click to go there, double-click to see it all), and Live counts down to the next part ("NEXT CHORUS IN 3 BARS"). The SONGS row holds several songs in one project, each with its own name, tempo, meter and key: EXPORT ALBUM writes one numbered, tagged file per song, `Alt+1` to `Alt+9` and `Shift+Right`/`Shift+Left` in Live jump between them at once, and a setlist can hold single songs of a project (ADD ITS SONGS).
- **Menus, export of a track, lyrics and voice cues** (from NIRUDAW 1.3): right click a clip in Record (split, fades with curves, gain, normalize, takes, render, export, loop to clip, part from clip, repeat, colour, show the file) or notes in Edit (cut, copy, paste, select the same pitch, quantize strength, humanize, legato, transpose, snap to scale, velocity, glue, vary, generate, chords, insert a bar); every row shows its key. A right click on a clip no longer mutes it (MUTE CLIP is in the menu). The track menu has EXPORT TRACK... (with its effects, dry or through the master; the song, the loop or a part; WAV or MP3 320, named "Project - TRACK" in the export folder) and RENDER IN PLACE (a new audio track below, the original muted and kept). Export, Stems can leave tracks out. The LYRICS & CHORDS row under the parts takes lines and chords (double-click, `Shift` for a chord, " / " for one line per bar, `Tab` for the next bar); Live shows them as a teleprompter (`T`). With the click on, a small built-in voice says the next part a bar before it and counts in, only where the click goes, never into a recording or export (Settings, TIME, Click: VOICE CUES).
- **Drums, CPU and big projects** (from NIRUDAW 1.3): a NIRUSAMPLE drum's rows are named after its sample, a clip with hits opens on the rows it uses and the grid starts at the clip. Rest the mouse on the CPU lamp for the DSP load, the engine's and the window's CPU, the heaviest tracks and the xruns with the last time and the likely cause (a click keeps it open, with RESET XRUNS). Big projects play on several cores when one core would run short, with exactly the same sound; `"dsp_threads": 0` in settings.json keeps one. A stopped project costs about half the CPU it did. `Shift` with a letter in Edit no longer does what the letter alone does.
- **Song parts build the song** (from nirux-audio 0.42, NIRUDAW 1.4): a part is a section across every track, with all its clips, automation, tempo and meter, lyrics, chords and markers. Click a part to select it: `Ctrl+D` duplicates it (CHORUS 2), `Ctrl+C` (or `Ctrl+X` to move it) and `Ctrl+V` put it in at the play position's bar and move the rest on (`Ctrl+Shift+V` pastes over what is there), `Delete` removes it and closes the gap. The part menu adds REPEAT x2 and x4 and PASTE before, after or over a part; each is one undo step. The FORM row under the song overview shows the parts in order as tiles: drag a tile to reorder the whole song, `Alt` + drag to copy it. The tempo line between two points can be dragged, Live shows the parts of the song that plays, a song jump no longer clicks, and the REAPER export writes songs as regions.
- **Editing audio** (from NIRUDAW 1.4): right click anywhere on a clip, in Record and in Edit, for its menu. Drag in Edit (or `Ctrl` + drag in Record) to select part of an audio clip, then delete it (closing the gap or not), silence, cut, copy, paste, crop, fade, normalize, reverse or loop just that part. `S` splits at the mouse (else at the play position), `Alt` + click splits, `Alt` + drag copies a clip in Record and slips the audio inside it in Edit, the arrows nudge (by the grid, `Shift` 10 ms). Splits and trims find a zero crossing (ZERO X). The Edit waveform can grow taller, shows dB lines, left and right apart and red marks where a recording clipped. LOOP and the loop corner now really loop audio clips.
- **Audio tools** (from NIRUDAW 1.4): the clip menu's PROCESS has STRIP SILENCE, SLICE AT TRANSIENTS, STRETCH TO TEMPO (follows the tempo map), PITCH (semitones and cents), LOWER BREATHS, EVEN OUT VOCALS, MAKE AN INSTRUMENT (a NIRUSAMPLE track with a seamless loop) and BEST TAKE per phrase, each with a preview and one undo step, plus CHANNELS (mono, left, right, swap), POLARITY and the crossfade. `Shift` + click the gain line in Edit for a gain envelope point (drag it, double-click removes it). Overlapping audio clips crossfade by themselves in new projects; older projects sound as before.
- **Editing notes** (from NIRUDAW 1.4): `Shift+I` opens the note inspector (position, length, key, velocity, channel; drag a field to change every selected note, double-click to type one value) and names the chord (Am7, C/E). `Shift+M` mutes notes (outlines, not played or exported). The note menu has SELECT (by velocity, every 2nd, 3rd or 4th, from here on, invert with `Ctrl+I`), LENGTH (fixed, fix overlaps, remove duplicates) and TRANSFORM (strum, arpeggio, reverse, invert, half or double speed, fill to the clip end); the quantize strip has swing, ends and lengths, a groove from another clip (also an audio drum loop) and record quantize (also in Settings, TIME). `Shift+K` shows only the scale's rows, `Shift+V` colours notes by velocity. Notes can have a CHANCE (how often they play as the loop turns) and a RATCHET (2 to 8 repeats inside the note), in the note menu's PLAY or the inspector; every start and every export plays the same notes.
- **MIDI files and controllers** (from NIRUDAW 1.4): drop a .mid on Record (on an instrument track, or as new tracks; an empty project takes its tempo and meter), EXPORT AS MIDI FILE in the clip menu, MIDI FILE (.MID) in Export and `nirudaw export DIR --midi` write standard MIDI files with the tempo map. Right click a controller lane's name in Edit for RAMP, SINE, DRIFT, THIN POINTS and the controllers named after the instrument's knobs; a PROGRAM lane sends program changes. Settings, TIME, LOOP RECORDING: NEW CLIP OR TAKE, MERGE (overdub: loop passes build up) or REPLACE. The NIRUDAW version shows in the status line, Settings and the `?` card.
- **Punch like tape** (from nirux-audio 0.43, NIRUDAW 1.4.1): recording over an audio clip makes a new take on that clip, lined up in time, and the comp plays old, new, old; the old take stays on its lane (`Alt+T`) and it is one undo step. Each loop pass inside the punch range is a take, the newest plays. The whole pass is kept, so each punch point gets a crossfade with sound from both sides (20 ms, equal power), and SMART moves a punch point up to 80 ms to a quiet place or just before the next note. Auto punch plays a pre-roll (2 bars) and a post-roll (1 bar) and monitors like tape: playback before, your input during, playback after. `Ctrl+R` (or REC) while the song plays punches in at that moment, again punches out. Settings, TIME, Punch has PRE-ROLL, POST-ROLL, CROSSFADE and SMART. The track menu sets RECORD: NEW TAKES (the take lanes open afterwards) or REPLACE (tape, the old stays a hidden take).
- **Crossfades you can shape** (from NIRUDAW 1.4.1): in the comp lanes drag a boundary to move it and the edges of its crossfade box for 5 to 200 ms; right click it for lengths and curves. Comps and overlaps from older projects sound as before. In new projects a clip placed wholly inside another plays on top of it, with crossfades at both edges.
- **Edit groups** (from NIRUDAW 1.4.1): the track menu groups tracks (with the next track, with the armed tracks, JOIN G1 to G8, LEAVE, UNGROUP), for a guitar's mics and DI or a drum kit. Takes, comp swipes, crossfades, splits, trims, moves, nudges, range edits, fades and deletes then land on the same samples on every track of the group, in one undo step, and a punch picks one point for the whole group. `Ctrl+Alt+G` turns group editing off for a while (GROUPS OFF).
- **Recording safely** (from NIRUDAW 1.4.1): the bolt button (`Ctrl+Alt+L`) is low-latency recording: armed tracks monitor without the plugins that add delay (the header says which), and they come back when you disarm or turn it off; exports never notice. RECORD SAFE in the track menu stops a track from being armed. While a track is armed a DISK chip shows the recording time left, and a recording stops cleanly with its files finished before the disk is full. Where the input clipped the take gets red flags (`Alt+K` jumps to the next). An armed audio track shows a tuner in its header while the song stands still.
- **Take tools** (from NIRUDAW 1.4.1): `Alt+1` to `Alt+5` give the take under the mouse stars (`Alt+0` none), and the TAKES submenu gives it a colour; TAKES TO TRACKS puts each take on its own track; DELETE UNUSED TAKES removes the takes no comp uses and then offers to delete their files, showing the disk space each choice frees (files the project still plays are never offered). BEST TAKE also weighs stars, noise and clipping, and works on a selection too. `Ctrl` + drag over several clips in Record edits them all at once. Poly aftertouch is recorded and has a lane in Edit; REROLL CHANCE gives a clip new chance rolls; a copied part pastes into another project; STRETCH and PITCH work on a selection.
- **Record modes** (from nirux-audio 0.44, NIRUDAW 1.5.0): the REC MODE chip next to REC (click it or `Ctrl+Shift+R`) chooses FROM CURSOR (the default), PUNCH RANGE (the red range on the ruler) or PUNCH CLIP (the selected clips' span); the REC button and the status line say which. FROM CURSOR also records the count-in as a hidden handle, so you can drag the clip's start earlier when you came in early. Each mode has its own pre-roll, the punch modes a post-roll and an automatic stop. Drag the punch range's edges, `Alt`+click the ruler to remove it, or set it from the loop, the selected clips or a selection in the ruler menu. REHEARSE (`Ctrl+Shift+E`) plays the punch pass with tape monitoring and records nothing; AUTO REVIEW (Settings, TIME) plays a punch back once. The mode, rehearse and punch in and out can be learned to a pedal.
- **Tempo and signature changes** (from NIRUDAW 1.5.0): right-click the TEMPO row or the ruler at a bar for ADD TEMPO CHANGE, ADD TEMPO RAMP TO BAR n or ADD SIGNATURE CHANGE, type the value and press Return. The mouse wheel over a change steps it, `Alt`+click deletes it, and changes drag along the bars. Audio stays where it was played when the tempo changes; MIDI, parts, markers and the loop follow the bars. The top bar shows the tempo and signature at the play position (RAMP inside a ramp), and the click and count-in follow the signature.
- **Loopback test and reamp** (from NIRUDAW 1.5.0): connect a cable from an output to an input and run Settings, DEVICE, LOOPBACK TEST (or `nirudaw loopback-test --out 1 --in 1`). It measures the round trip and checks that recordings, punches, crossfades and grouped tracks land where they should, with PASS or FAIL for each and a report in `~/.local/share/nirudaw/loopback/`. USE THIS ROUND TRIP makes every recording line up. REAMP... in an audio track's menu plays a DI track out to an amplifier and records the return as a new track grouped with the DI, lined up with the measured round trip.
- **Linked parts, quantize and tempo from playing** (from NIRUDAW 1.5.0): DUPLICATE LINKED in the part menu makes a copy that changes with the original, in one undo step; edits that would make linked parts differ are refused, never made silently. The part clipboard survives a restart. QUANTIZE AUDIO (PROCESS, or `Q` in Edit) moves drum hits and riffs to the grid with a strength, keeping the mics of an edit group in phase. TEMPO FROM PLAYING builds the tempo map from a take played without a click; you can correct the beats before APPLY.
- **Disk and media** (from NIRUDAW 1.5.0): DISK AND MEDIA in the projects panel shows what takes space per track, take and version. COLLECT copies files from outside into the project, ARCHIVE makes a lean copy with FLAC audio and no undo history. DELETE UNUSED TAKES now forgets only autosave versions, never one you saved. Edit's comp lanes have crossfade boxes, the clip menu has CLIP MARKS, and exports use the worker threads unless a plugin in the project loads in the background (then one thread, as before).
- **Vocal tools** (from nirux-audio 0.45, NIRUDAW 1.5.1): the clip menu's PROCESS has TAME ESSES (turns down only the band where each s or sh sits), TAME PLOSIVES (p and b pops), REMOVE CLICKS (mouth and lip clicks) and CLEAN VOCAL (clicks, plosives, breaths, esses and EVEN OUT VOCALS in one go, a switch for each). Every hit is a mark with its own amount; click a mark to skip it, and LISTEN REMOVED plays only what is taken away. APPLY makes a new take in one undo step and the original stays.
- **Lining up takes** (from NIRUDAW 1.5.1): VOCAL ALIGN locks a double or harmony to the lead syllable by syllable without blurring the consonants, TIGHTEN DOUBLES pulls two rhythm guitars together and shows where they drift, and ALIGN PHASE finds the delay and polarity between mics of one source (snare top against the overheads, cab against DI, kick in against kick out) and tells you what it moved and why.
- **Tuning check and soundcheck** (from NIRUDAW 1.5.1): TUNING CHECK marks where a take is out of tune with the note and the cents (VOICE, GUITAR or BASS tolerances); BEST TAKE takes it into account. SOUNDCHECK in the track menu (`Ctrl+Alt+S`) listens 10 seconds to the armed tracks and tells you in plain words how to set the preamp gain. Live recordings also keep the dry DI of tracks that play through an amp, and SWAP AMP changes the amp on your takes afterwards.
- **Bars and real time** (from NIRUDAW 1.5.1): a TIME row under the bars shows minutes and seconds (`Ctrl+Alt+T` hides it), the counter shows bar.beat.tick and mm:ss.mmm (click to swap which is large), and GO TO (`Ctrl+G` or a click on the counter) takes a bar like 17.3 or a time like 2:35. Loop, punch, selections, parts and clips show their length in both, and the ruler tooltip gives bar, time, tempo and signature. `Ctrl+Shift+F` turns follow playhead on and off.
- **Recording and tempo fixes** (from NIRUDAW 1.5.1): a take starts at the cursor and keeps what came before as a hidden handle (a small notch says there is more to drag out); REHEARSE pressed while a take is finishing starts when it is done; TEMPO FROM PLAYING changes the map only over the take; QUANTIZE AUDIO has a PREVIEW with A/B; STRETCH TO TEMPO and PITCH no longer render 21 ms late.
- **Lyrics synced to the singing** (from nirux-audio 0.46, NIRUDAW 1.5.2): PROCESS > SYNC LYRICS on a vocal take hears it with NIRUDICTATE's local speech recognition (Swedish or English; nothing leaves the machine) and places each line and word of the LYRICS lane where it is sung. Lines you typed keep your spelling; an empty lane gets the lines as heard. Drag a single word to move only it. Synced lines stay on the singing when you change the tempo. NIRUDICTATE and a model must be installed; the dialog tells you the command when they are not.
- **Comp per lyric line** (from NIRUDAW 1.5.2): comp lanes mark L1, L2 and so on at each line. Right-click a comp lane under a line (or LYRIC LINES in the clip menu) and pick FROM TAKE n to use that take for just that line, with the normal crossfades.
- **Drums to MIDI and clean toms** (from NIRUDAW 1.5.2): PROCESS > DRUMS TO MIDI on a kick, snare or tom close mic writes the hits as NIRUDRUMS notes, sample exact, with velocity from the level and bleed from the other close mics held back; LAYER keeps the recorded drum, REPLACE mutes it. CLEAN TOMS turns the bleed between a close mic's own hits down with the clip's gain envelope and keeps every tail; click a mark in the preview to open or close a hit, and edit the envelope by hand afterwards.
- **Faster on every machine** (from NIRUDAW 1.5.2): an AVX2 build is started on processors that have it (`NIRUAUDIO_SIMD=sse2` keeps the baseline), the track workers follow the processor's cores, the UI draws a frame 2 to 3 times faster, and waveform overviews are cached in the project's `media/.peaks`. Settings > DEVICE shows the machine profile (LIGHT, STANDARD or FULL) measured at the first start, with RE-MEASURE; `nirudaw --bench` prints the numbers.
- **ASSIST, optional AI help** (from nirux-audio 0.47, NIRUDAW 1.6.0): off until you turn it on in Settings > ASSIST; while it is off nothing is sent, no program is started and NIRUDAW looks and sounds as before. `Ctrl+Alt+A` opens the ASSIST panel: ASK a question about NIRUDAW (answered from its manual and the project's numbers), run a RECIPE such as Mix check, Full mix setup or Master for a target, and go through the proposed changes as CARDS. Three levels: MANUAL (nothing is sent), STEP (one task and one change at a time) and FULL (a whole mix setup proposed, with APPLY ALL INTO AI MIX N).
- **Action cards and AI versions** (from NIRUDAW 1.6.0): each card has its reason, A/B (B is level matched to A once both were heard for a few seconds while playing), APPLY, SKIP and UNDO. Your own mix is kept as a version first, applied cards go into "AI mix 1" in VERSIONS, each card is one undo step (`Ctrl+Z` moves the cards too), and USER MIX and AI MIX N switch between the two. After APPLY the song is measured again and the card shows the change in loudness, peak and masking, and says when the meters disagree.
- **What ASSIST sends** (from NIRUDAW 1.6.0): every request first shows WHAT WILL BE SENT, with the model, the size, the cost estimate and the exact text; only SEND (or `Ctrl+Enter`) lets it go. By default only numbers go (levels, pans, sends, plugins, loudness); names, plugin settings and lyrics are opt-in in Settings > ASSIST. With a model that takes audio, WITH AUDIO EXCERPT attaches up to 15 seconds of the mix to that one request only. A monthly cost cap stops paid requests before they are sent.
- **ASSIST models and API keys** (from NIRUDAW 1.6.0): the list is `~/.config/nirudaw/assist/models.toml` (Anthropic, OpenAI, Google, DeepSeek, Mistral, any openai-compatible server, and agent programs), with TEST THIS MODEL, FETCH MODELS and FOR HELP, FOR MIX, FOR MASTER. The defaults are Claude Haiku 5.5 for help and Claude Sonnet 5.5 for mix and master. To add an API key, put it alone in a file only you can read, for example `install -m 600 /dev/null ~/.config/nirudaw/assist/anthropic.key`, then paste the key into it; the entry's `key_file` names the file. Keys never go into projects, logs or command lines.
- **Claude Code or OpenCode as the ASSIST model** (from NIRUDAW 1.6.0): install the program and log in to it yourself; it then shows up in Settings > ASSIST, and with no API key ASSIST suggests it first (USE CLAUDE CODE). Requests run on your own subscription. NIRUDAW only starts the program with its tools attached through `nirudaw mcp` and never reads the program's login files. For OpenCode the entry's `model_id` picks the model (`opencode models` lists them, for example `opencode/deepseek-v4.1-flash-free`).
- **Recipes and the terminal** (from NIRUDAW 1.6.0): RECIPES has EDIT (a built-in recipe is copied to `~/.config/nirudaw/assist/recipes/` and your copy is used from then on), NEW RECIPE and RELOAD; a project can carry its own in `PROJECT/assist/recipes/`. `nirudaw assist ask`, `recipe`, `cards`, `apply`, `undo` and `user-mix` do the same from a terminal, and `claude mcp add nirudaw -- nirudaw mcp` lets Claude Code drive a running NIRUDAW directly.
- **Cue mixes** (from nirux-audio 0.48, NIRUDAW 1.6.1): up to four headphone mixes, each with its own level and pan per track, taken before the fader so the main mix never changes them. COPY MAIN MIX and MORE ME +3 help set them up, and `Alt+Shift+C` shows a cue in Mix, where the faders and pans then set that cue. Cue mixes are never in an export. CUE 2 to 4 need JACK and are placed in Settings > Device > OUTPUTS.
- **Monitor section** (from NIRUDAW 1.6.1), at the right of the Mix header: MONO (`Alt+M`), DIM (`Alt+Shift+M`), MUTE (`Ctrl+Alt+0`), PHONE check (`Alt+Shift+P`), speaker sets A, B and C with names and level trims (`Ctrl+Alt+1` to `3`), LISTEN (from NIRUDAW 1.20: SIDE, L/R, band solo, EARBUDS, LAPTOP, CAR, CROSSFEED; `Alt+L`) and a correlation meter. It changes only what the speakers play, never the headphones or an export, and its buttons can be learned on a controller.
- **Sidechain and VCA faders** (from NIRUDAW 1.6.1): the KEY button of an effect in the FX panel lets NIRUCOMP, NIRUGATE and NIRUSHAPE listen to another track, so the bass can duck under the kick. NEW VCA FROM SELECTED in the track menu gives one fader for a group of tracks without moving their own faders; FOLLOW VCA and LEAVE VCA change who is in it.
- **Modulators** (from NIRUDAW 1.6.1): `Ctrl+Alt+W`, or MODULATE... in the track menu, opens MODULATORS. LFO, DRIFT (a slow wander), FOLLOWER (follows another track's level) and STEPS move faders, pans, sends and plugin knobs by themselves, with LEARN and a depth per target. A render comes out the same every time.
- **Snap and grid** (from nirux-audio 0.49, NIRUDAW 1.6.2): `Alt+N` switches SNAP GRID, SNAP BAR and FREE. In Record, `1` to `7` pick a grid from 1/1 to 1/64, `Shift+T` switches straight, triplet and dotted, and `0` is ADAPTIVE (the grid follows the zoom, the default). MAGNETIC SNAP in Settings > TIME makes clip edges, markers and the loop catch a moving clip; hold `Shift` for the other way for a moment.
- **Glue** (from NIRUDAW 1.6.2): `Ctrl+J` makes one clip of the selected clips on a track and keeps the gaps silent. `Ctrl` + drag on an empty lane marks a time range; its right-click menu has GLUE TO RANGE and EXTEND CLIP TO RANGE. Undo gives back the original clips.
- **Folders and hidden tracks** (from NIRUDAW 1.6.2): `Ctrl+Shift+G` puts the selected tracks in a new folder that is also their bus, with DRUMS, GUITARS and VOCALS templates. Folders open and close and can hold folders. `Ctrl+H` hides a track (it still plays), `Ctrl+Shift+H` shows every hidden track, and `Ctrl+Alt+H` opens the TRACKS panel with eyes for Record and Mix. A .RPP export keeps the folders.
- **Track sizes and views** (from NIRUDAW 1.6.2): COMPACT, MEDIUM, LARGE and XL from the SIZE chip or the track menu, `Ctrl+Alt+Up` and `Ctrl+Alt+Down` (with `Shift` for the selection) or `Ctrl+Alt` + wheel; on a folder they size all its tracks. `Ctrl+Alt+F` fits the shown tracks to the window, `Alt+F` is FOCUS, and `F5` to `F8` recall views saved with `Shift+F5` to `Shift+F8`.
- **NIRURIG** (from nirux-audio 0.49): a guitar and bass rig as CLAP, VST3 and a standalone `nirurig` app that takes the audio input (`--list-inputs`, `--input`, or `app.conf`). The chain is input with tuner and gate, four pedal slots, an amp (seven modelled amps or a NAM capture), a cab with two placed mics or your own IR, two FX loop slots, then modulation, delay, reverb and room. DUAL adds a second amp and cab.
- **NIRURIG presets** (from nirux-audio 0.49): start in SIMPLE with one of 28 presets (Metal Mara, Metal Mess, Metal Z, Metal Black, Mercy, Fields Dist, Fields Clean, Fields Ambient, ambient and bass sets, all at the same level) and turn GAIN, TONE, ROOM and MIX; RIG and POST show every part. Preset packs go in `~/.local/share/nirux-audio/packs/` and show up without a restart or a plugin update.
- **NIRURIG 1.0.1** (from nirux-audio 0.50): clicks land on the control under the mouse at every scale (1.0 picked a preset about four rows up). The amp ALBION is now THAMES, since ALBION is the NIRUDAW console model; old projects and presets open with THAMES and sound the same. NIRUTUNE, NIRUOMEN, NIRUDRONE, NIRUSVARTSYNTH and NIRUPULSE got the same click fix.
- **Standalone effect apps** (NIRURIG and others, from nirux-audio 0.50): the gear menu at the top right chooses the audio input, which input channels the plugin hears (input 1, input 2, both mixed or stereo) and the audio output, and keeps the choice.
- **Audio interfaces** (from nirux-audio 0.50): a card whose input and output use different PipeWire profiles (a Scarlett 4i4 on Analog Surround 4.0 out and 2.1 in) is one device in NIRUDAW with both inputs and outputs. Offline renders (export, render, freeze, bounce) wait for what a plugin loads in the background, so a project renders to the same file every time.
- **Record and menus** (from NIRUDAW 1.6.3): track headers shorten plugin names and show the full plugin and preset name on hover. SIZE and FOCUS sit in the toolbar beside TRACK +, and RENAME VIEW in the SIZE menu names the views on `F5` to `F8`. The clip menu's PROCESS is in groups (TIME AND PITCH, ALIGN, VOCAL, CLEAN UP, MIDI AND INSTRUMENTS, CHANNELS, CROSSFADES) and a menu taller than the window scrolls. JOIN MIDI CLIPS (`J`) merges MIDI clips without rendering; GLUE INTO ONE CLIP (`Ctrl+J`) works on any clips and renders. Zero crossings, auto crossfades and inside plays on top are in Settings, TIME, Audio editing.
- **Edit and Mix** (from NIRUDAW 1.6.3): the ADAPTIVE grid works in the piano roll and the audio editor, and the wave fills its lane by itself (WAVE AUTO; click WAVE for X1 to X8, or `Alt` + wheel; only the picture changes). The drum editor grows its rows and shows a VELOCITY lane: drag a bar to change a hit. In Mix the room after the last channel holds + TRACK and + BUS, and the console master shows its fader level in dB.
- **The click** (from NIRUDAW 1.6.4): right click the click button in the top bar for the CLICK menu: LEVEL and ACCENT sliders, six sounds (BEEP, the old click and still the default, WOOD, STICK, CLAVE, HAT and SOFT), SUB for eighths or sixteenths, and PREVIEW. The same is in Settings, TIME, and it is saved with the project. `Escape` closes the menu. The click is never in an export, a render, a bounce or a freeze.
- **Audio inputs** (from NIRUDAW 1.6.4): if your interface shows no inputs (some cards split into two devices in PipeWire), pick its inputs under Settings, DEVICE, INPUT, or set the card to Pro Audio in NIRUIO (Cards). The device list marks devices with NO INPUTS, and arming a track on such a device tells you what to do.
- **I/O** (from NIRUDAW 1.6.5): Settings, I/O shows which device the inputs and the outputs use, and you can change them there. Every channel is listed with its number: click a name to type one (GUITAR DI, PHONES; `Tab` goes to the next), link two channels as STEREO, and hide the ones you never use. Names are kept per device, the track IN menu and the output pairs show them, and a project opened on another interface finds the input with the same name. The line under the project name shows IN and OUT; click it to open the tab. HDMI shows as a screen with outputs only.
- **Tracks** (from NIRUDAW 1.6.5): `Ctrl`+click or `Shift`+click track headers (channel names in Mix) to pick several; the track menu, `Ctrl+Shift+G` and dragging then move them into a folder, colour, size or delete them at once, in one undo step. Renaming a track, `Tab` keeps the name and goes on to the next track (`Shift+Tab`: back), and clips still named after the track take the new name. Empty SONGS, PARTS and LYRICS rows stay thin until used.
- **Mix inserts** (from NIRUDAW 1.6.5): CONSOLE shows each channel's effects under DYN: click a name to open it, its light bypasses it, drag to change the order, `+` adds one, +2 MORE opens the FX panel. COMPACT has an FX chip with the count.
- **Narrow windows, menus and CPU** (from NIRUDAW 1.6.5): the top bar drops its least needed parts in a narrow window instead of overlapping, and menus open up or to the left where they fit. Hover the CPU lamp to see whether one core or several work and the heaviest plugins; below about 65 % one core is used on purpose, since it is quicker. NIRURIG 1.0.2 uses about 4 % less CPU with exactly the same sound.
- **New tracks from the empty room** (from NIRUDAW 1.6.6): in Record, double-click below the last track for a track like the selected one (its instrument or NIRURIG and effects, the next free input). Right-click there for NEW AUDIO TRACK, NEW MIDI TRACK, NEW TRACK WITH NIRURIG, NEW BUS, NEW FOLDER, FROM TEMPLATE... and, after COPY STRIP, PASTE STRIP AS A NEW TRACK. Every one is one undo step.
- **Track menu** (from NIRUDAW 1.6.6): INSERT TRACK BELOW, ADD EFFECT... (`Shift+F`), SHOW IN MIXER and ARM / DISARM come first; RENDER IN PLACE, RENDER IN PLACE DRY and EXPORT TRACK... are under RENDER / EXPORT >.
- **Inserts and sends in every Mix look** (from NIRUDAW 1.6.6): each insert is a chip with a bypass light and a colour by kind (amp and drive, EQ, dynamics, space and time). Click opens it; right-click gives OPEN, BYPASS, REPLACE..., REMOVE and COPY TO SELECTED CHANNELS. COMPACT shows up to four chips, CONSOLE up to four insert rows (three on a laptop screen), and in DEFAULT one click now opens a plugin. Sends show the bus's short name (VERB, DLY); an empty send offers NEW REVERB RETURN and NEW DELAY RETURN (a fully wet NIRUVERB or NIRUDELAY bus fed at -12 dB) and then your busses. A take recorded right after arming no longer lands one buffer early.
- **NIRURIG 1.1** (from nirux-audio 0.53): the SIMPLE preset browser has a source column (FAVORITES, RECENT, FACTORY, one entry per installed pack, USER) with counts, categories that fold, and a search over names, categories and descriptions; the chosen preset's description shows at the bottom. After a click in the browser, typing searches, `Up`/`Down`/`PgUp`/`PgDn` move, `Enter` loads and `Escape` clears; right-click or the row's star makes a favorite. Clicking a pedal's name opens a picker grouped as DRIVE, PITCH AND DYNAMICS, MODULATION, DELAY and REVERB. New delay pedals, TIME 20 ms to 10 s: Ferric (tape, AGE), Quartz (digital, TONE), Aurora (ambient, DIFFUSE), Orbit (ducking, DUCK). New reverb pedals: Coil (spring), Obsidian (dark plate), Nebula (cloud, up to 30 s) and Wraith (reverse). POST DELAY adds the AMBIENT and MODERN types, a CHARACTER knob, STEREO (MONO, STEREO, PING-PONG, WIDE) and LONG X5 for echoes up to 10 s. Older presets and sessions sound exactly the same.
- **NIRURIG 1.2** (from nirux-audio 0.54): packs can hold real NAM captures and IRs (in the pack's `nam/` and `irs/`, listed in its `captures.toml`), used by presets as the NAM Capture amp, the User IR cab or the new RELIC pedal, a NAM capture of a real pedal such as an HM-2 or a fuzz (INPUT, TONE, LEVEL, MIX) in any slot. Clicking the NAM Capture amp's name, or RELIC's capture line, steps through the pack captures. Synth pedals in a new SYNTH group: SPECTER (envelope filter: FREQ, RESO, SENSE up or down, DECAY; SENSE reaches its full range at normal playing levels), LATTICE (step filter: RATE, DEPTH, RESO, SHAPE with LFO, GLIDE and STEPS), HALO (ring modulator) and PULSAR (square wave synth with a sub octave; it follows single notes, not chords). A capture that is not on the machine yet never silences the rig: THAMES stands in for the amp, a missing pedal capture is bypassed, a missing IR plays the British 4x12, and POST says how many are missing. Older presets sound exactly the same.
- **NIRURIG 1.3** (from nirux-audio 0.55): GROTTO, a convolution reverb pedal for any slot, plays an impulse response from a pack (a real cave, tunnel, church or vintage reverb unit, up to 30 s, mono or stereo) with LENGTH, TONE, MIX and PRE; click its IR line to step through the pack's IRs. The post reverb has an IR space too. Delay pedals, LATTICE and the modulation pedals have a SYNC chip beside the footswitch that locks them to the song's tempo in note values (120 bpm without a host tempo). NAM captures no longer pass DC, so HALO and the reverbs stay quiet after a capture; presets with captures can sound a hair different in the lowest lows.
- **Selecting notes and velocities** (from nirux-audio 0.56, NIRUDAW 1.7.0): in the piano roll, `Ctrl`+drag on empty space draws a selection box, also while DRAW is on (`Ctrl+Shift`+drag, or `Shift`+drag in DRAW, adds to it); a plain click still draws, and dragging a selected note moves the whole selection. In the velocity lane, drag a selected note's stem up or down to move every selected velocity by the same amount (they keep their differences), hold `Alt` to spread or squeeze them around their average and `Shift` for fine steps; `Ctrl`+drag in the lane selects notes by time. A readout shows the change, and the lane area can be made taller by dragging the line above it.
- **Drum grid (HITS)** (from NIRUDAW 1.7.0): `Ctrl`+drag selects hits, `Ctrl`+click adds or removes one, dragging a selected hit moves the selection (`Alt` copies), and the velocity lane, copy, paste and the arrows act on the selection. The VEL chip sets the velocity of new hits. `Alt+Left`/`Right` push or pull the selected hits slightly off the grid (`Shift`: 5 ms). ALL DRUMS has a velocity lane too.
- **Drums on time** (from NIRUDAW 1.7.0): a short sample loaded into NIRUSAMPLE becomes a drum one-shot (trigger DRUM, played at its own pitch) unless you chose the trigger yourself, and the drum grid plays a one-sample NIRUSAMPLE at its own pitch. Before, a hit could play many semitones low and late. TRIM in NIRUSAMPLE starts the sample where the sound starts, and `Shift`+drag moves a marker finely. The click now lines up exactly with the mix (it was 1.5 ms early), and plugin latency that is only known after loading, such as a NAM capture's, is compensated.
- **Time offset and drum kits** (from NIRUDAW 1.7.0): TIME OFFSET in the track menu moves a track's playback -100 to +100 ms (0.1 ms steps), for a kick that should push or a late sample. MAKE KIT FROM N TRACKS (pick NIRUSAMPLE tracks, right-click a header) makes one NIRUDRUMS kit track that sounds the same, with the notes on GM keys and the old tracks muted in a folder, one undo step. NEW KIT in the sample panel (`B`) makes a kit from a folder of samples. Long takes open in Edit without a pause, as the waveform loads in the background.
- **Strip presets** (from nirux-audio 0.57, NIRUDAW 1.8): STRIP... in the track menu (or the insert chips' menu) opens the STRIPS panel: 22 factory channels for one job (VOCAL CLEAN, VOCAL DARK, VOCAL SCREAM, VOCAL BUS, GUITAR DI, GUITAR WALL L and R, GUITAR BUS, BASS DI, KICK, SNARE, DRUM BUS, PAD, DRONE, REVERB RETURN, MIX BUS and more), with your own under USER and starred ones under FAVOURITES. REPLACE swaps the track's effects (an amp stays), ADD puts the strip after them; a load is one undo step, makes a missing reverb or delay return, and `Ctrl+B` plays it against the old sound at the same loudness. SAVE STRIP AS... keeps a channel in `~/.config/nirudaw/strips/`, and NEW TRACK FROM STRIP... in an empty room's menu starts a track from one.
- **Strip kits** (from NIRUDAW 1.20): STRIP KIT... in the track menu opens STRIP KITS, strips made to work together over several tracks: the picked tracks, a folder's tracks or the whole song. Group kits (DRUMS, GUITAR PACK, VOCALS, BASS) and genre band kits (DOOM, BLACK METAL, DEATH/DOOM, POST-BLACK, DARK AMBIENT, PAGAN/RITUAL, AMBIENT) carve room for each part (guitars leave the low end to the bass, a presence pocket for the vocal) and bring their shared returns. NIRUDAW reads the track names in English and Swedish (KICK, VIRVEL, GTR L, SÅNG, KÖR, SKRIK, BAS ...) into a confirm list you can change (`PgUp`/`PgDn` a row, `Left`/`Right` its strip); unmatched tracks stay untouched. APPLY is one undo step and makes the DRUMS, GUITARS or VOCALS folder a bus part needs, `Ctrl+B` compares the whole kit at the same loudness, BALANCE suggests fader moves toward the genre's balance while the song plays (ACCEPT or not), and SAVE KIT keeps the tracks as your own kit in `~/.config/nirudaw/kits/`.
- **Master presets** (from NIRUDAW 1.8): MASTER... beside EXPORT on the master channel picks a target on NIRUMASTER (TRANSPARENT, STREAMING -14 LUFS, LOUD, DOOM LOUD, DARK AMBIENT HEADROOM, BLACK METAL, GOTH CLUB, CASSETTE RELEASE, VINYL PRE) and stacks characters on top (HEAT, SMOOTH, GLUE, SILK, IRON, TAPE 15 IPS, TAPE 7.5 IPS, CONSOLE, CASSETTE). Each character has an AMOUNT, shown and turned on its master insert row and saved in the project. A/B is level matched.
- **NIRURIG 1.4, live** (from nirux-audio 0.57): a foot controller plays the rig. The MIDI page has profiles for the BEHRINGER FCB1010 (factory and UnO), M-VAVE CHOCOLATE, MORNINGSTAR MC6 and MC8, LINE 6 FBV and generic 5 and 10 switch boards: program change picks a preset of the bank or a song, switches toggle pedals and A/B, an expression pedal moves any knob, the HOWL wah or the volume, and tap tempo and the tuner have switches. Right click a knob or switch for MIDI LEARN (global or for the loaded preset), kept in `~/.config/nirurig/midi.toml`. The LIVE page makes banks (4, 5 or 10 presets, `banks.toml`) and set lists (songs of one or several scenes, `setlists/`); the next preset is made ready on a second rig and crossfades in without a gap, and with SPILLOVER the old delays and reverbs ring out. `F11` is the STAGE view: the preset name huge, bank, next song, tempo and a big tuner. In NIRUDAW the MIDI of an armed or monitored audio track reaches NIRURIG. DUAL presets now line their two sides up in time and polarity, so a mono sum no longer cancels. The FCB1010 needs a USB MIDI interface (5-pin DIN).
- **NIRURACK** (from nirux-audio 0.58): a rack of captured analog outboard for mixing, in NIRUDAW and any CLAP, VST3 or LV2 host, and as the `nirurack` app. Four slots in a row, each a unit (CHANNEL: Neve 1073, API 512c, UA 610, Avalon, Shelford, SSL 4000G, LOMO and more; COMP COLOUR: LA-2A, 1176, CL 1B and others, marked COLOUR ONLY because a capture keeps the colour, not the compression; TAPE: Studer A807, EISEN, Zulu, Culture Vulture, Tascam 424, cassette; BUS: GSSL, SSL Fusion, 5059, Fatso, D-Box; MASTER: Neve buss, Big Six, Pultec, Massive Passive, Vitalizer) and a captured setting stepped with the arrows or the wheel, with Input, Drive, Output, Mix and On. Every capture is level calibrated, so a unit or setting change does not just get louder, and `Ctrl+B` compares with the dry signal at the same loudness. The browser has categories, search and stars and credits each capture's creator on TONE3000. The 40 units come as the pack `nirurack-outboard` on your own computers (they are never in the repository); ADD FROM TONE3000 searches for more and fetches one through your own server, and `.nam` files in `~/.local/share/nirux-audio/rack/user/` show under USER. 25 factory chains, such as Vocal Vintage, Drum Bus Fatso, Mix Bus SSL and Master Tape.
- **Outboard strips and master characters** (from NIRUDAW 1.9): 12 new strips play NIRURACK (VOCAL VINTAGE, VOCAL TUBE, GUITAR 610, BASS MOTOWN, BASS 4-710, KICK FATSO, DRUM BUS FATSO, KEYS SHELFORD, DRONE IRON, LO-FI CASSETTE, MIX BUS SSL, MIX BUS NEVE), and MASTER... has REAL TAPE, NEVE BUSS, PULTEC AIR, BIG SIX and MANLEY as characters with an AMOUNT. Without the pack they say NEEDS PACK and pass dry. NIRURIG's RELIC pedal and NAM amp can pick a NIRURACK unit too (1.4.1), for a Neve or a four-track in front of the amp.
- **Hardware inserts** (from NIRUDAW 1.9): HARDWARE INSERT in the plugin picker sends a track, bus or the master out of the interface into your own outboard or pedals and back, with OUT and IN channels, SEND, RETURN, MIX and PHASE. PING (`P` in its panel) measures the round trip and delay compensation lines it up; the chip is amber when it needs a new PING. A runaway or clipping return mutes it (REARM). PRINT renders the track through the unit into a new track and frees the unit. Exports, RENDER and FREEZE with an active hardware insert run in real time. It needs a JACK device (PipeWire's JACK works). CAPTURE records your own gear for a NAM model, and `tools/nam-train.sh` trains it on your own computer into NIRURACK's USER folder. Latency changes now apply while playing, with a short crossfade.
- **One velocity for many notes and lane sizes** (from NIRUDAW 1.9): in Edit's VELOCITY lane, double-click a selected note's stem and drag to give every selected note the same velocity; SET... in the VELOCITY menu (right click the lane, also in HITS and ALL DRUMS) takes any value from 1 to 127. Drag a lane's top edge to size that lane alone (`Alt` + drag the line over the lanes for the first one); a double-click gives it back the shared height.
- **Texture clip effects** (from NIRUDAW 1.10): CLIP EFFECTS (`Alt` + right click a clip, or `Alt+X`), the PROCESS menu's TEXTURE group and PROCESS SELECTION have REVERSE REVERB (a reverb that swells into the note, the clip starts earlier so the hit stays on its beat), TAPE STOP and TAPE START (speed and pitch ramp with a motor's inertia), VARISPEED (25 to 200 %, pitch and length together like tape; also on MIDI clips), FREEZE (a moment held as an endless spectral or grain texture, up to 5 minutes) and LOFI (bits, rate, hiss, wow and flutter, worn media, with the presets CASSETTE DUB, 8-BIT, WORN VHS, RADIO and DEMO TAPE). Each has a preview you can play before APPLY and renders a new take, one undo step.
- **DENOISE and REMOVE HUM** (from NIRUDAW 1.10): in PROCESS > CLEAN UP. DENOISE learns the noise from the quietest part of the clip, or from a selection with LEARN NOISE FROM SELECTION (kept with the project, so every take through the same amp can use it), and lowers it by AMOUNT dB. REMOVE HUM finds mains hum (50 Hz, 60 Hz or AUTO) and its harmonics, follows its drift and takes exactly that away, so bass notes beside it stay; BUZZ ON reaches up to 2 kHz for a guitar amp's buzz. LISTEN plays all or only what is removed.
- **Stem split** (from NIRUDAW 1.21): PROCESS > STEMS > STEM SPLIT... on an audio clip (or PROCESS SELECTION > STEMS for a part of it) splits a finished recording, a demo, a rehearsal or an old rough mix, into VOCALS, DRUMS, BASS and OTHER (MODEL 5 STEMS adds PIANO). APPLY adds them as audio tracks in a folder NAME STEMS under the track, each at the same place to the frame, and mutes the original clip (it is not deleted); one undo step, and the stems add up to the original exactly. It runs on its own thread at low priority with a progress bar (CANCEL stops it), never while recording (a split waits until the recording stops). The model (Spleeter by Deezer, MIT) is not part of NIRUX: the first time, APPLY fetches it once (146 MB for 4 stems, 183 MB for 5) into `~/.local/share/nirudaw/models/`, checks its checksum and then works offline; `nirudaw stems install 4` does the same from a shell, `nirudaw stems split FILE` splits a file. Expect a separation good for practising, remixing a demo or hearing the bass line, not studio multitracks: dense mixes such as black metal guitars with blast beats separate less well, and some of each part stays in the others.
- **Quantize audio and warp markers** (from NIRUDAW 1.10): QUANTIZE AUDIO has a SOURCE (DRUMS / PERCUSSION, BASS or GUITAR, picked from the track name): drums are cut just before each hit and the hit is never stretched, bass and guitar are stretched in the sustain so notes neither gap nor double. Multitrack drums (an edit group, clips selected with it, or a `Ctrl` + drag over several tracks) move by one plan from a GUIDE track, so the mics stay in phase. GRID, STRENGTH, SWING, WINDOW, SENSITIVITY and CROSSFADE, a preview of the hits and A/B before APPLY. In Edit, WARP (`Shift+W`) shows the hits as markers: drag one to move that hit (SNAP applies, `Shift` frees it), `Alt` + click adds one, `Delete` removes it, a double-click puts it back. The recording is kept under TAKES.
- **CONSOLE without limits** (from NIRUDAW 1.10): the CONSOLE look of Mix now has everything DEFAULT has: master INSERTS (add, open, drag, bypass, right click, master preset AMOUNT knobs), the master's loudness, a CEIL for the limiter and the wheel on its controls, the instrument as the first INSERTS row, a macro knob per effect, a send menu (PRE FADER, BACK TO -12 DB, REMOVE SEND), VCA and modulator marks and TRIM on the wide channel. The folder arrow is bigger, lights up under the pointer and a closed folder shows how many channels it holds. The FX panel can show the master's effects.
- **Long sessions** (from NIRUDAW 1.10.1): an imported file now comes in whole, up to three hours at 96 kHz (before, a file over 20 minutes at 48 kHz was cut short). Playback reads the audio a few seconds ahead, so long sessions do not stall on the disk. `Z` and the zoom wheel go out far enough to show a whole session of an hour or more, and the SONG row at the top scrolls through it.
- **TOOLS and COMMANDS** (from NIRUDAW 1.11): TOOLS in the top bar (or `F10`) holds every tool in categories (EDIT, RECORD, TIME AND TEMPO, AUDIO, MIDI, TRACKS, MIX, PROJECT, VIEW, LIVE), each with its key, so the bars stay small. COMMANDS (`Ctrl+K` or `Ctrl+Shift+P`) finds any action by typing a few letters and runs it; what cannot run now is greyed with the reason. `Shift+F10` opens the selected clip's or track's menu; `Alt+Shift+S`, `Alt+Shift+U` and `Alt+Shift+A` unsolo, unmute and disarm every track.
- **Zoom and scrolling for laptops** (from NIRUDAW 1.11): zoom buttons (`-`, `+`, FIT, SEL and track height) at the right end of the ruler in Record and Edit, `Alt++` and `Alt+-` for every track's height, slim scroll bars in Mix, Record, Edit and long lists, the SONG row as a navigator (drag the window to scroll, its edges to zoom) and smooth touchpad scrolling. Scrolling by hand while playing pauses follow until play starts again (or `Ctrl+Shift+F`). A whole long session zoomed out draws quickly.
- **Export ranges and QUICK MASTER** (from NIRUDAW 1.11): Export's RANGE is PROJECT, SELECTION, LOOP, SONGS or PARTS (one file each), TAIL is AUTO (until silent), OFF or a number of seconds. WAV and FLAC 16-bit with dither, 44.1 or 48 kHz, LEVEL SONGS to a loudness target under a true peak ceiling, a RELEASE CHECK (LUFS, true peak, LRA, PLR, plain warnings) and one-click bundles: BANDCAMP, STREAMING, CD and DEMO. The same from `nirudaw export` (`--range`, `--tail`, `--wav16`, `--bundle` and more).
- **Project templates, comps, buffer, drops** (from NIRUDAW 1.11): SAVE PROJECT AS TEMPLATE keeps the tracks, busses, routing, plugins and master chain without any audio; YOUR TEMPLATES under NEW PROJECT, `nirudaw new NAME --template NAME`. Several named comps per clip (COMPS in the clip menu, `Alt+Shift+T` for the next). When dropouts come from the device, the CPU popover offers RAISE BUFFER, and the buffer is remembered per audio device. Several audio files dropped at once become new tracks (names from the files), or one after another on one track.
- **Groove quantize, timing check, tempo from playing** (from NIRUDAW 1.11): QUANTIZE AUDIO has REFERENCE (GRID, LOCAL GROOVE: the section's own feel, TRACK: another track's hits), ONLY OFF BY (hits closer than that stay untouched), FLAM GUARD and PRESETS (FIX THE WORST, TIGHTEN, HAND PERCUSSION, HUMAN, ON THE GRID, and your own). TIMING CHECK (`Alt+Q` in Edit) colours each hit by how far it is off, with a report per song. TEMPO MAP FROM TRACK (`Alt+Shift+Q`) makes the tempo map follow recorded playing, so the click and the grid fit what is already there. From a shell: `nirudaw timing`, `nirudaw quantize` and `nirudaw tempo-from`.
- **NIRUBASS tracks** (from NIRUDAW 1.12): NEW TRACK has a BASS tab (voice, tuning, strings and a SOUND, one of the 20 bass channels with NIRURIG); the right click menu of Record's empty room has NEW BASS TRACK (NIRUBASS)... The piano roll of a NIRUBASS track names the strings and frets, and its note menu has ARTICULATION (PALM MUTE, DEAD, HARMONIC, HAMMER/PULL, SLIDE IN, SLIDE OUT, SLIDE, PLUCK, LET RING, STRING 1 to 5), written as keyswitches from C6. CC20 locks a string, CC21 is palm mute, CC64 lets notes ring. `nirudaw bass-sounds` lists the sounds and what plays on this machine.
- **TRIGGER** (from NIRUDAW 1.13): beef up or replace drums and percussion with samples. TRIGGER... in a drum track's menu, in TOOLS > AUDIO, in COMMANDS or on `Ctrl+Alt+Shift+T` opens the hits of the picked tracks (on a GUIDE track or THE SUM) on a waveform with the slots as pads. Drag the threshold, click a hit to move it to a slot, right click to leave it out; LEARN (`L`) and AUTO SPLIT (`N`) separate different sounds on one channel; PREVIEW (`Space`) and A/B (`A`) compare. RESULT: ADD AS PLUGIN (NIRUTRIGGER on the track), NEW AUDIO TRACK or ONE TRACK PER SLOT (rendered sample exact under the source), NEW MIDI TRACK WITH NIRUDRUMS, or REPLACE IN PLACE (a new take, the recording kept under TAKES); one undo step. Sources: the synth layers, NIRUDRUMS kit pieces and the folders in `~/Music/Drum-machines` and `~/Music/Samples`. `nirudaw trigger DIR --tracks ...` does it from the shell (a dry run lists the hits; `--apply` keeps a version first).
- **A clearer editor** (NIRUDAW 1.17): SAVED stays SAVED after a save (a plugin that only rewrites its version or used outputs no longer marks the project changed, and an older project opens and saves clean). A clip named after its track takes the new track's name when it is copied, pasted or moved there ("SAMPLE T1" on SNARE becomes "SNARE T1"). A looped clip shows its repeats in Edit, dimmed, with "LOOP 2 OF 4" over each; a click on a repeat goes back to the source, where an edit changes every repeat. The header's buttons stand in four labelled groups, VIEW, WRITE, GRID and PLAY, a toggle that is on is filled with the theme's accent, and a narrow Edit puts the groups on two rows. The hint line keeps whole parts and ends with "? all keys" (`?` lists every key). In drum mode ROWS: USED / ROWS: ALL is one button, a few rows grow to fill the height, rows say the drum (KICK, SNARE, HAT CLOSED) with the note small beside it, and new hits start on VEL HUMAN: a player's velocity by drum and place in the bar, for drawn hits and DRUMMER parts (a click on VEL gives a fixed VEL 100; hits already written never change). In the Record split a clip that opens in the Edit pane gets the keys (KEYS: EDIT over it); `Escape` gives them back to the arrange and a second `Escape` closes the pane.
- **Quitting always ends the engine** (nirux-audio 0.66.2, NIRUDAW 1.16.2): NIRUDAW 1.16.1 could hang at quit (the engine stayed at high CPU and the next window showed no project and no audio device). The audio thread now keeps off the cores the worker threads are pinned to and never waits on a worker without bound, the workers stop before the device closes, a quitting engine closes its socket first so a new window starts a fresh engine (which waits for the old one), and a watchdog ends an engine that cannot close its device within 6 seconds. NIRUDAW also names its process to studio mode, so NIRUWM 0.59.1 ends its buffer hold if it is killed.
- **Play and record buffer, drum rows that scroll** (nirux-audio 0.66.1, NIRUDAW 1.16.1): Settings > Audio has PLAY BUFFER (listening, mixing; RAISE BUFFER raises it) and RECORD (AUTO, 64 to 512), kept per device. RECORD runs while a track is armed or a take records, PLAY otherwise, switching only while the transport stands still; AUTO is studio mode's record size. The size you choose is the size that runs: it changes live under PipeWire, and while studio mode forces the buffer NIRUDAW asks it (`niructl studio buffer`, NIRUWM 0.59) and gives it back at quit. The CPU popover's BUFFER section shows what runs and who holds it. At 128 frames the worker threads now share the tracks from 28 % of the block (dropouts at 128 on othala's Scarlett went from about 10 in 100 seconds to none). In the drum editor the wheel and touchpad scroll the rows (also in the Record + Edit split pane), PgUp/PgDn page them, Up/Down step one row without selected hits, and a scroll bar shows for kits taller than the editor (MORBID, about 70 rows). NIRUDRUMS 2.0.1 saves MATCH LEVEL with the project and keeps your swaps and trims when you pick another character. See [The buffer: record and play size](10-sound-notifications-studio.md#the-buffer-record-and-play-size).
- **Recording at 128 frames** (nirux-audio 0.65, NIRUDAW 1.15): guitar and vocals through plugins at 128 frames without dropouts, as with REAPER. The DSP worker threads run real time one step under the audio thread (they were at 9, under the interrupt threads: 370 dropouts in 20 seconds of a busy project became none); while sound runs NIRUDAW keeps the CPUs within 50 us of waking (`"cpu_wake_us"` in `settings.json`, 0 turns it off; NIRUX 0.15.91 installs the udev rule that lets the `audio` group do it); delay lines are resident from the start, so NIRURIG's and NIRUDELAY's first pass no longer faults. The CPU popover shows the slowest 1 % of blocks, whether the audio thread and the workers run real time and whether the CPUs are kept awake, with what to run when not. `nirudaw rtbench` measures the engine headless (`--frames`, `--tracks`, `--armed`, `--load`, `--json`). NIRUWM 0.58 turns studio mode on for NIRUDAW; set `[studio] pipewire_quantum = 128` to record at 128. Check the computer with `nirux audio check` (see [Recording at small buffers](10-sound-notifications-studio.md#recording-at-small-buffers-nirux-audio-check)).
- **Plugins wake ahead of their clips** (nirux-audio 0.66, NIRUDAW 1.16): a plugin that sleeps through a rest used to be cold when its clip started, and several NIRURIG tracks whose clips started together could crackle at 128 frames for about 20 ms. NIRUDAW now looks 150 ms ahead on the timeline (clips and notes, also across the loop end) and wakes a sleeping plugin on the silence before its sound, one track at a time and 10 ms apart. Armed, monitored and bus tracks are left as they are, and plugins sleep as before everywhere else. `nirudaw rtbench` reports where the slow blocks fall against the clip starts and how many tracks were woken ahead.
- **FEEL: a band's performance feel** (nirux-audio 0.66, NIRUDAW 1.16): FEEL makes programmed drums, bass and keys sound played, and it is off until you start it. Click FEEL in the top bar (after CLICK) or press `Ctrl+Alt+Shift+F`: the chooser lists every MIDI track with a suggested role (KICK, SNARE, HI-HAT, RIDE, TOMS, CYMBALS, DRUM KIT, BASS, KEYS, PAD / SYNTH), none ticked. Tick the band, pick a STYLE (DOOM, FUNERAL DOOM, BLACK RAW, BLACK ATMOSPHERIC, DEATH OLD SCHOOL, DEATH TIGHT, AMBIENT / RITUAL, ROCK 8, ROCK 16) and press START FEEL. Drums get accents by the place in the bar, fatigue in long blasts and double kick, the weaker hand and foot in fast runs, soft ghosts and rising fills; the bass locks to the kick or lays back; keys roll chords and bring out the top voice. AMOUNT, ENERGY (per part or as a curve over the song), MORE (accent, push, drift, length, keys spread, top voice), NEW TAKE and an optional TEMPO BREATHING that the click follows (LOCK FEEL keeps it safe once audio is recorded). `F` while it plays switches A/B (B is the band as written). On a whole kit track each note gets the role of its drum row. Your notes never move: an export plays what playback plays, and the same take always plays the same.
- **FEEL: fine-tuning and BAKE** (NIRUDAW 1.16): the Edit view shows shadows where FEEL plays each note. PIN (FEEL) in the note menu or `Shift+P` keeps notes exactly as written; FEEL OFF FOR CLIP is in the clip menu; each band track shows a chip in its header ("HH 70%"). BAKE FEEL INTO CLIP (clip menu), BAKE FEEL INTO CLIPS (track menu) or BAKE INTO CLIPS (chooser) writes the feel into the clips as real notes; `Ctrl+Z` undoes it, and RESTORE PRE-FEEL brings the clip from before back later, even after saving, until you choose DISCARD PRE-FEEL. Projects without FEEL load and save exactly as before.
- **Drum packs** (nirux-audio 0.66): every NIRU-DS drum pack (the format is NIRU-DS drum pack v1.1, `docs/DRUMPACK.md` in nirux-audio) plays in NIRUSAMPLE, NIRUDRUMS and NIRUDAW without a sidecar file: one-sample packs, names that start with their MIDI note, group folders with common names (`Kicks/`, `Hats/`), characters (RAW, ROOM, GATED and so on: a kit switches all its drums to one), mic layers (`RoomOnly/`, `CrushedOnly/`, `FarOnly/`) at the kit map's level, and an AUTO KIT for a pack without kit maps (drums on General MIDI keys, other sounds such as bells and drones on pads from key 75). The keys follow General MIDI (kick 36, snare 38, closed hat 42, pedal 44, open 46, toms 41 to 50, crashes 49 and 57, ride 51, bell 53); other articulations have their own keys from 60: snare rim 60, edge 61, flam 62, roll 63; hi-hat tight 64, half closed 65, half open 66, foot splash 67, shank 68; cymbal and ride chokes 69 and 70, bow 71, bell 72, tom rim 73, ride crash 74. A pack's own kit map always wins. `nirudaw pack-check DIR` lists a pack's pieces, layers, round robins, articulations and kit maps, and warns about gaps, mixed sample rates or channels and names it cannot read.
- **Drum pieces in NIRUSAMPLE** (nirux-audio 0.66): on the PACKS page a layered drum pack (from `~/Music/Drum-machines/NIRU Drum Samples` or the instrument folders) opens to its pieces, and a double click loads one drum with all its velocity layers and round robins as one sound. X-FADE blends neighbouring layers, CURVE reaches the loud layers sooner or later, RR RANDOM never plays the same take twice in a row and RR IN TURN plays them in order. The hi-hat is one piece with every articulation on its key; a closing hat stops a ringing open one, and CC4 HAT lets the pedal choose how open each hit is. The ride plays bow, bell and edge by key, and aftertouch chokes a cymbal.
- **KIT TO TRACKS** (NIRUDAW 1.16): right click a NIRUDRUMS track that plays an SFZ kit, a layered pack or a NIRUDRUMS 2.0 kit (also one of several packs). KIT TO TRACKS (ONE MIDI TRACK) makes a NIRUSAMPLE track per piece in a folder named after the kit; the NIRUDRUMS track stays first as the MIDI track (renamed `... MIDI`), where you edit the beat with DRUMMER and FEEL, and every piece track plays its own keys. Pads played into the MIDI track reach the piece tracks live, and muting or soloing it mutes or solos the whole kit. KIT TO TRACKS (SPLIT CLIPS) gives each piece track its own clips and mutes the kit. The tracks keep the kit's samples, layers, chokes, levels, pans, mic layers and MATCH LEVEL. One undo step. A kit refers to its pack by name in the sample root; if the pack is missing, NIRUDAW names it and tells you to run `nirux samples sync`.
- **NIRUDRUMS 2.0** (nirux-audio 0.66): KITS lists every pack's kit maps first, and one click loads the pack, the kit map and its character. Each drum has its own level, tune, pan, velocity curve and Room, Crushed and Far levels; drag a mic level to the bottom to turn that mic off (a mic that is off is not loaded). Click a drum to hear it and swap it for one from any pack, the same kind first; a kit can mix packs at any sample rate, and each drum keeps its own layers, round robins and mic layers. MATCH LEVEL brings a swapped drum to the loudness of the one it replaces, SAVE KIT keeps kits in `~/.local/share/nirux-audio/kits`, AUDIENCE mirrors the kit and `Ctrl+Z` undoes kit changes. A project whose pack is not on this computer names the missing drums and plays the rest. NIRUDRUMS 2.0 has 19 stereo outputs besides the main mix (kick, snare, six toms, hi-hat, ride, cymbals and the overhead, room, crushed and far mics); 1.x projects load and sound as before.
- **KIT OUTPUTS** (NIRUDAW 1.16): right click a NIRUDRUMS track and choose KIT OUTPUTS (A TRACK PER DRUM) for an audio track per output the kit uses (KICK, SNARE, TOM 1, HI-HAT, ROOM and so on), in a folder with the NIRUDRUMS track first. Each output track gets its own effects, sends, fader and automation; the kit's main output stops playing those drums, so nothing is heard twice, and the outputs are lined up by latency, so close and room mics stay in phase. Muting or soloing the NIRUDRUMS track mutes or solos its outputs. One undo step. In REAPER and other CLAP hosts the same outputs are extra audio ports on NIRUDRUMS. From NIRUDAW 1.17 a NIRUDRUMS 1.x kit (the default kit, SFZ and layered kits) gets tracks only for the outputs its notes or kit map use, so a kit without toms or room makes no silent TOM and ROOM tracks; SHOW ALL OUTPUTS in the same menu adds tracks for the rest. NIRUDRUMS 2.0 packs keep their own output list.
- **BAKE TO AUDIO and UNBAKE** (NIRUDAW 1.16): when the beat is final, right click a kit output track, a piece track or the kit's folder (which bakes every track in it). BAKE TO AUDIO (WITH EFFECTS) renders through the track's effects and bypasses them; BAKE TO AUDIO (BEFORE EFFECTS) renders before them, so the effects keep working on the audio. The audio has the beat as it plays, FEEL included. A kit output track keeps its fader, sends and output; a piece track gets an audio track right under it and is itself muted and hidden. Nothing is deleted: `Ctrl+Z`, or UNBAKE (PLAY THE INSTRUMENT AGAIN) at any time later, brings the instruments back.
- **DRUMMER** (NIRUDAW 1.16): open a drum clip (HITS) and press `B`, or click DRUMMER B in the header. DRUMMER writes by role (kick, snare, hi-hat open, the second crash, the floor tom) on the keys of the kit the track plays, so a groove lands on the right drums of any kit. The rows are grouped by limb (CYMBALS, DRUMS, FEET), ghost notes are drawn hollow and HAT CC4 shows the hi-hat pedal lane. GROOVE has seven starter grooves (BLAST BEAT, D-BEAT, DOOM HALF TIME, FUNERAL DOOM, BLACK METAL TREMOLO, DEATH GALLOP, AMBIENT RITUAL); FILL AT THE PLAYHEAD BAR ends a bar with a fill and a crash on the 1 after it, and SWAP FILL tries the next one; VARY makes a part BUSIER, SPARSER, LONGER or SHORTER; SAVE PHRASE and PUT PHRASE AT THE PLAYHEAD keep parts for every project; IMPORT .MID BY ROLE plays any drum MIDI, such as a pack's demos, on your kit; CLEAN UP PADS removes double triggers and moves recorded pad hits toward the grid, keeping the dynamics. CRASH CLOSES THE HI-HAT and ACCENT AFTER A FILL can each be turned off. Every DRUMMER edit is one undo step.
- **DRUMMER follows the kit** (NIRUDAW 1.16, asked first from 1.17): when the NIRUDRUMS pack, kit map or character of a track DRUMMER writes to changes (or the piece of one of its piece tracks) and some notes have no sound in the new kit, NIRUDAW 1.17 asks instead of moving them: the status line says "3 notes have no sound in this kit: FIT TO KIT?" and shows a FIT TO KIT? chip. Click the chip to move every hit to the same role on the new kit, as one undo step of its own; right click it (or just go on) to keep the notes as they are. NIRUDAW 1.16 moved them by itself in the kit change's undo step, with the status line saying "Moved 12 hits to the new kit (Ctrl+Z undoes)". Nothing is touched when the roles the part uses keep their keys. Hits whose drum the new kit lacks keep their notes, and the status line names them ("no china in this kit: 4 hits kept on key 52"). FIT TO KIT in the DRUMMER menu does the same by hand.
- **LIMB CHECK** (NIRUDAW 1.16): orange marks show what two hands and two feet cannot play (three hands at once, an open hat while the foot closes it, strokes faster than two hands go); it only marks and never blocks anything. `Shift+B` turns it on or off for the track; the setting is kept with the track in the project, and it is on for new drum tracks and in older projects.
- **BAKE ALL DRUMS and asking before a delete** (NIRUDAW 1.17): BAKE ALL DRUMS bakes every drum track of the project at once (kit output tracks and piece tracks; a kit whose sound is on those tracks is not baked itself), with the progress in the status line and one undo step; UNBAKE ALL takes every baked track back. Both are in the track menu of a drum track when they do more than its own BAKE or UNBAKE, in TOOLS > TRACKS and in COMMANDS, and from a shell `nirudaw ctl bake-drums` (`dry` bakes before the effects) and `nirudaw ctl unbake-all`. Deleting a baked audio track whose piece track is still muted and hidden asks "Restore the source track?": DELETE, RESTORE (the default, the piece track plays and shows again) or DELETE, KEEP ... HIDDEN.
- **A shorter track menu** (NIRUDAW 1.17): rows that would do nothing are left out: DUPLICATE WITHOUT CLIPS and RENDER / EXPORT on a track without clips, KIT TO TRACKS (SPLIT CLIPS) without drum clips, and the drum rows (KIT OUTPUTS, SHOW ALL OUTPUTS, BAKE, UNBAKE, BAKE ALL DRUMS, UNBAKE ALL) where there is nothing for them. Nothing was removed: each row shows when it can act.
- **Folders, meters and MIX LEVEL in the mixer** (NIRUDAW 1.17): in DEFAULT, COMPACT and CONSOLE a folder channel has a tint and a FOLDER tag in its colour, and its name without a trailing "FOLDER" ("DRUM FOLDER" reads DRUM). Names shrink before they are cut, and the pointer on a name shows it whole. Every fader has a peak and an average meter with a peak hold: the bright column is the peak, the lighter inner column the average (the mean power of the meter readings over about 300 ms, worked out in the window from the readings the engine sends anyway, so the audio thread does no extra work). A red clip mark above the meter stays until you click the meter (`Shift` + click clears every meter); in CONSOLE the thin meter sits beside each fader and the VU's clip LED clears both. When the mix is loud before mastering (the master's LCD over -12 LUFS integrated or a true peak over -3 dBTP, with no master effect on) the Mix header says, for example, "MIX LEVEL: The mix is hot: lower the channels by about 7 dB; master later." GAIN STAGE beside it sets each channel's trim so its average sits near -18 dBFS (channels heard for at least about five seconds while the song plays with Mix on screen), as one undo step; the cross hides the hint for the project. GAIN STAGE is also in TOOLS > MIX and COMMANDS.
- **Named mix versions A, B and C** (NIRUDAW 1.17): the A, B and C buttons after the look buttons in the Mix header keep up to three mixes of the song: faders, pan, trims, mutes, solos, phase, sends, the effects' settings and bypasses, and the master fader. Click an empty letter to store the mix as it is; click a stored one to hear it (one undo step; the lit letter is the version playing). Right click for HEAR, STORE THE MIX AS (REPLACE), NAME..., NOTE..., CLEAR and EXPORT ALL VERSIONS...; the name and note are typed in the header (`Enter` keeps, `Esc` drops) and the pointer on a letter shows them. Export has THIS MIX or ALL MIX VERSIONS, which renders one file per version named after it ("Song - A FULL", "Song - MIX B"), and from a shell `nirudaw export DIR --versions all` (or `--versions A,C`). `nirudaw ctl store-mix A [NAME [NOTE]]` and `nirudaw ctl recall-mix A` do the same as the buttons. Projects from before load as they were, with no versions.
- **The SESSION line** (NIRUDAW 1.17): a small, quiet line in the status bar, left of the chips, shows what is left of the session: LEFT ARM · RECORD · COMP 2 · TUNE 1 · EDIT · MIX · MASTER. It is read from the project: ARM and RECORD go when something is recorded, COMP counts clips with several takes and no comp, TUNE counts vocal audio tracks (by name: VOX, VOC, VOICE, SING, BV, CHOIR) without NIRUTUNE or tuning marks, EDIT goes when mixing starts, and MIX and MASTER when the master has a chain. Click a step to go to its view with a word on what it means; right click marks it done for the project (`Ctrl+Z` undoes). It never blinks and goes when nothing is left. Settings > TIME: SESSION LINE hides it.
- **LOADING** (NIRUDAW 1.17): while a project opens, a thin card in the middle of the window shows the project's name, one line with what loads now ("Starting NIRUCOMP", "NIRUDRUMS (DRUMS): MORBID: Loading 812/5913 samples") and a thin bar: filled as far as it has come where the total is known (the plugins n of N, the samples of a kit), a slow light gliding along it where it is not. Play, Record and Space wait: the status line says "Plays when the project has loaded" and it starts by itself when everything is ready (press it again to change your mind). When everything is in, the card fades out; a project that loads in under a quarter second never shows it. Whatever did not load (a missing sample, a kit that cannot be read) does not stop the rest: it is listed on the card for a few seconds as READY, WITH PROBLEMS, and the project plays. It follows the theme's colours and the NIRUX fonts. The engine sends progress at most about 20 times a second and nothing of it runs on the audio thread; NIRUDRUMS and NIRUSAMPLE tell their background loads, and a plugin still loading after three minutes is left to finish on its own and named in the list.
- **Going back up in file browsers** (nirux-audio 0.66): the plugins' file browser (NIRUSAMPLE, NIRUDRUMS, NIRUTRIGGER and the rest) selects the folder you came out of when you go up (Backspace, Left, the up arrow or a path crumb), and each plugin instance reopens where it was. NIRUDAW's sample panel has a `..` row, Backspace or Left to go up, Enter or Right to open, clickable crumbs (`DRUMS > NIRU Drum Samples > ... > RIDES`) and remembers the last folder per tab, also after a restart.
- **Instrument packs: NIRUSAMPLE MULTI** (nirux-audio 0.64, NIRUDAW 1.14): play mode **Multi** plays a multisampled instrument made elsewhere (a vintage synth, a pad, an organ) across the keyboard. The PACKS page lists the packs in the instrument home, `~/Music/Instruments/NIRU Instruments` (synced by [nirux samples](#sample-packs-on-every-daw-machine-nirux-samples)), and folders you add with OTHER FOLDER... (or `~/.config/nirux-audio/instruments.toml`); LOAD or a double click switches to Multi with the pack's own release, glide, mono and sustain. A pack is a ready `.sfz`, or files named `NAME_C4_v2_rr1.flac` (or `.wav`; `v` the velocity layer, `rr` the round robin take) with an optional `pack.toml` (`name`, `source`, `description`, `tuning`, `mono`, `glide_ms`, `release_ms`, `loop`, `sustain`, `modwheel`, `loop_crossfade_ms`, `[loops]`), or any folder of note-named files. Keys between samples play the nearest one, pitched; subfolders are articulations (Articulation chooses one, WHEEL X-FADE lets the mod wheel blend them). Held notes sustain: without loops of its own a pack gets an automatic long loop in each sample's held part, cached in `~/.cache/nirux-audio/nirusample-loops/` and never written into the pack; Sustain **Loop** plays it, **Freeze** turns it into slowly scanning grains. The LOOP panel shows and adjusts each sample's loop (AUTO, OFF, crossfade, drag), saved in the project. Big packs stream from disk; projects keep the pack relative to the instrument home, and a missing pack is named on screen with its settings kept. The new parameters Articulation, Wheel X-Fade and Sustain Mode come last, and Multi is the fourth Play Mode choice, so saved projects and presets keep their mode.
- **Two saves in one second** (from NIRUDAW 1.13.1): two saves within the same second no longer overwrite each other's version in the project's `versions/` folder; the second gets a `-2` suffix.
- **Quitting asks first** (from NIRUDAW 1.12.1): Super+Q, the close button, `Ctrl+Q` and TOOLS > PROJECT > QUIT quit at once when everything is saved. With unsaved changes a dialog offers SAVE AND QUIT (`Enter`), QUIT WITHOUT SAVING (the autosave is still written) and CANCEL (`Esc`). While recording or playing live, CANCEL is the default, so one Super+Q never cuts a take. Logging out or shutting down saves the project and stops cleanly, without a dialog.
- **Bass sounds on any NIRUBASS track** (from NIRUDAW 1.12.1): the preset browser of NIRUBASS starts with SOUNDS (WHOLE CHANNEL), the 20 sounds such as FUNERAL WALL; a click sets NIRUBASS, NIRURIG, the effects and sends at once, and BASS SOUND... in the track menu does the same (DI ONLY removes the chain). Only what a sound placed is replaced; your own effects and sends stay. TIMING CHECK and `nirudaw timing` now measure the takes that play after QUANTIZE AUDIO.
- **BASS FOLLOW** (from NIRUDAW 1.12): writes a bass line as an ordinary MIDI clip from what the band plays: the rhythm of the kick, a guitar or a MIDI track, the roots of a guitar recording (distorted power chords too), a MIDI track's chords or the key, in styles such as FOLLOW KICK, DOUBLE GUITAR, DOOM HOLD, ROOT AND FIFTH, POST-ROCK MELODIC and WALKING. It plays in the track's tuning (E, B or F#) without notes below the lowest open string, palm-muted chugs as keyswitches. Open it from the track menu, TOOLS > MIDI, COMMANDS or `Ctrl+Alt+B`; `Enter` adds the clip named BASS FOLLOW in one undo step, to edit like any MIDI. From a shell: `nirudaw bass-follow`.
- **Automation lanes: show, hide, keep** (from NIRUDAW 1.12): the lanes button (the curve after M and S) shows or hides a track's lanes and glows with the number of lanes when they are closed; a closed track previews its main lane as a thin line. `Alt+A` shows or hides the selected track's lanes, `Ctrl+Shift+A` shows all automation, `Ctrl+Alt+Shift+A` hides it all. Which lanes are open, and their height, is saved with the project. Right-click a fader, pan or send in Mix for SHOW AUTOMATION LANE; ADD LANE FOR LAST TOUCHED makes a lane for the plugin knob moved last. Removing a lane asks first, clicking its name only selects it, and an OFF lane is still drawn, so nothing drawn is lost by one click. TOUCH and LATCH write from the first real move.
- **Your own keys** (from NIRUDAW 1.0.2): Settings, KEYS lists every action with search. Click a key and press the new one; a key in use offers SWAP or TAKE; RESET and RESET ALL go back to the defaults, LEARN binds the action to a pad, button or pedal. The keys are kept in `~/.config/nirudaw/keys.toml`, which can also be edited by hand.
- **Help on screen** (from nirux-audio 0.34, NIRUDAW 1.0.1): `?` in any view shows every key of that view and the keys that work everywhere; any key or click closes it. Rest the mouse on a track header button and a tooltip says what it does and its key. `F2` with no clip chosen opens the selected clip, else the selected track's clip under the play position. Starting in the middle of a clip starts the notes held there (a long drone sounds at once after a jump, a loop or a Live part change).
- **A backup laptop** (Settings, Mirror): LEAD on the main laptop, FIND LEADERS and FOLLOW on the second; it copies the project and follows every change, the play position and the parts, keeps playing if the leader goes (LEADER LOST) and TAKE OVER makes it independent. With ufw on, allow UDP 47690 on the follower and TCP 47691 on the leader; over a direct cable set both ends to Link-Local Only. There is no password: lead only on a network you trust.

#### New in NIRUDAW 1.19

NIRUDAW 1.19 (nirux-audio 0.69, NIRUX 0.15.98) brings what was missing for whole productions: the load of every plugin, a console with its returns at hand, the editing tools known from REAPER and SWS, one Export panel for every kind of file and release, and your own instruments sampled into packs. Projects saved by 1.19 open in 1.18; what 1.18 does not know it ignores.

**Mixing**

- **Plugin CPU, insert MIX, role plates, ROUTING and picked tracks**: while Mix or the CPU popover is shown, every insert chip has a thin load bar (green to red at a quarter of the audio block), and pointing at it shows its share of the block, its latency (PDC), whether its track renders AHEAD or runs LIVE, and its MIX; nothing is timed otherwise. The CPU popover lists the five heaviest plugins and suggests FREEZE for a heavy live one. Every insert has a MIX, 0 to 100 % (the chip menu's MIX row, or `Alt` + the wheel, `Ctrl` for 1 %), with the dry sound delayed by the plugin's latency; 100 % costs nothing extra, and NIRUDAW 1.18 plays such an insert at 100 %. Busses carry a plate and tint for their role in DEFAULT, COMPACT and CONSOLE: FOLDER, RETURN (with how many tracks send to it), GROUP and VCA; in CONSOLE pointing at a return lights its senders and pointing at a send lights its return. CONSOLE puts the returns in a RETURNS section right of the master; Settings > TIME, RETURNS: PLATE ONLY keeps them in track order (synced with the library by NIRUVAULT 0.3.1). ROUTING (`Ctrl+Alt+X` in Mix) shows every track against the returns, busses and cue mixes: click makes a send (-12 dB, a cue 0 dB), drag sets its level, right click PRE or POST, double-click removes, `Alt` + click sets the output. Picked tracks (`Ctrl` or `Shift` + click) move together: the fader by as many dB, pan, mute, solo and arm, `Alt` for one track only; SEND n TRACKS TO > in the track menu makes a NIRUVERB return for them all or sends them to a return there is.

**Editing and workflow**

- **Notes**: NOTES (`Ctrl+Alt+N`) keeps text with the project, the selected track and the selected clip (tabs PROJECT, TRACK, CLIP): lyrics, tuning, the gear, what is left to do. Typing one note is one undo step. A track or clip with a note shows a small note mark; the pointer on it shows the note. COMMANDS (`Ctrl+K`) finds notes by their words, and the project's note goes into the REAPER export as its Project Notes.
- **Markers**: `Shift+M` in Record drops a marker at the play position and opens its name (`Enter` keeps it), `Alt+Left` and `Alt+Right` go to the previous and next marker. MARKERS (`Ctrl+Alt+M`, formerly GOOD MOMENTS) lists markers, parts, songs and good moments in time order: click or `Enter` jumps, NAME or `F2` renames, COL changes the colour, X or `Delete` removes.
- **Ripple editing**: the RIPPLE chip in Record's toolbar (`Alt+P`) is OFF, TRACK or ALL. TRACK: deleting, moving or trimming the end of a clip moves the later clips of that track (and its edit group) along, so gaps close or open. ALL: everything later moves on every track, with the automation, markers, parts, songs, lyrics, loop, punch and tempo changes, as deleting bars does. One undo step each.
- **Razor edits**: `Ctrl` + drag makes a time range over empty lanes, MIDI clips and open automation lanes; `Ctrl+Shift` + drag adds more ranges. Drag a lit range along time to move what is in it (`Alt` copies), `Delete` removes it, and the right click menu has DELETE WHAT IS IN THE RANGE with GLUE, EXTEND, LOOP and CLEAR. Ranges move in time, not to other tracks.
- **Lock**: LOCK in the clip and track menus, or `Ctrl+L` (the selected clips, else the selected track), keeps clips where and as they are: moves, trims, nudges, splits, deletes, razor edits and ripple leave them and the status line says so. A padlock marks them; names, colours, mute and notes can still change.
- **Colour rules**: Settings > TRACKS > COLOUR RULES colours new and renamed tracks by their names: KICK, SNARE, OH, ROOM, DRUM, TOM in BLOOD, GTR, GUIT, DI in RUST, BASS in NAVY, VOC, VOX in BONE, SYNTH, DRONE, PAD in PLUM and SHAMAN, PERC, FRAME in MOSS. Add your own words, remove rules, or APPLY TO ALL NOW for the whole project (one undo step). A colour picked by hand is never changed. The rules, like RIPPLE and where CONSOLE shows the returns, follow you to every computer through NIRUVAULT 0.3.1.
- **Action chains**: Settings > KEYS > ACTION CHAINS runs several commands from one key or MIDI control: NEW ACTION CHAIN, ADD STEP (picked in COMMANDS), KEY, LEARN and TRY. CYCLE runs one step per press instead. A step that cannot run stops the chain with a word on why. NEW VOCAL TAKE (keep the take, record a new one) is built in. Chains are kept in `~/.config/nirudaw/action-chains.json`, and NIRUVAULT 0.3.1 keeps them the same on every computer.
- **Layouts**: `Shift+F5` to `Shift+F8` save a view that now also keeps the view in the main window, the Mix look, the views in their own windows and where they were, the open panel and the Edit split; `F5` to `F8` bring it all back. The SIZE menu lists them under LAYOUTS.

**Export and mastering**

- **One Export panel for every export**: `Ctrl+E` opens on what is selected (a time selection, the selected clips, the songs, else the project with TAIL AUTO), and one sentence above EXPORT says what will be written. RANGE (keys `1` to `7`): PROJECT, SELECTION, LOOP, SONGS, PARTS, MARKERS (a file from each marker to the next) and SIDES (the songs on the sides of a 12", 10" or 7" record or a C46, C60 or C90 tape, a file per side, with warnings when a side runs long). SOURCE: MIX, PICKED TRACKS (one submix), STEMS (optionally through the master), BUS STEMS and EACH CLIP; EXPORT TRACK... and EXPORT CLIP... open the same panel. LEVEL has the genre levels AMBIENT -14, PAGAN -13, INDUSTRIAL -11, DOOM -10.5 and BLACK -10 LUFS (all -1 dBTP), with master presets of the same names in the master strip. The deliverables are BANDCAMP, STREAMING (the check says how loud Spotify, YouTube, Tidal, Amazon, Deezer, Apple Music and SoundCloud play it), MP3 320, CD (at most -0.3 dBTP; the album also as one WAV with a CUE sheet with CD-TEXT and ISRCs, and a DDP image), VINYL (quieter, bass mono below 150 Hz, sibilance tamed, a file per side), TAPE (quieter, a gentle top, sides A and B) and ALL. The RELEASE INFO tab holds the album's artist, title, year, genre, UPC/EAN and cover (or `cover.jpg` in the project folder) and each song's title, ISRC and pregap; they are written into WAV (BWF), FLAC and MP3 tags. ADD TO QUEUE keeps an export as a recipe in the QUEUE tab (RUN ALL, `nirudaw export DIR --queue`). Next to NORMALIZE (the peak to -1 dBFS) the clip menu has LOUDNESS: NORMALIZE TO -14, -18 or -23 LUFS, MATCH SELECTED (every clip as loud as the first) and ANALYSE LOUDNESS; ANALYSE LOUDNESS (clips, a track in its RENDER submenu, or the mix over a range in the Export panel) shows LUFS-I, S-max, M-max, LRA and true peak.

**Sampling and sounds**

- **SAMPLE MY INSTRUMENT** (NIRUSAMPLE's INSTRUMENT page): make a NIRU-INST pack of your own drum, bowl, bass or drone. Pick PERCUSSION (zones such as CENTER, EDGE, RIM, RUB and MUTED, or your own names), PITCHED (the lowest and highest note and a step) or DRONE / TEXTURE (long takes that get a clean loop), then 1 to 5 velocity layers and 1 to 5 round robins. The grid shows every cell to play and which one is next ("Hit CENTER, MEDIUM, take 2 of 3"); press RECORD and play them in order, softest layer first. Each hit is taken by itself when it starts (a roll on a ringing drum is still separate hits), trimmed 2 ms before its attack, cut where its tail reaches the room's noise, with a short fade, and the whole pack is brought to one level that keeps the soft and loud layers apart. Pitched notes are named by the pitch they really have, drones get a loop that does not click, and DENOISE (off by default) takes a little of the room's hiss away. Click a cell and REDO to play just that one again (in NIRUSAMPLE a right click on the cell does both), NEW to start over, RESUME to go on with a session you kept. MAKE PACK writes the pack into the instrument folder (`~/Music/Instruments/NIRU Instruments`) and loads it in MULTI; in NIRUDAW it adds a NIRUSAMPLE track that plays it. In NIRUDAW it is in an audio track's menu (SAMPLE MY INSTRUMENT...), records on that track (armed when it is not) and reads the take when you stop. In NIRUSAMPLE, RECORD FROM is TRACK INPUT, DESKTOP AUDIO or any audio input (INPUTS looks for new ones). SORT BY LEVEL puts each hit in the layer its level says when a soft hit came out loud. The raw recording and the session stay on this computer, in `~/.local/share/nirux-audio/own-instruments/`; only the finished pack goes into the instrument folder.
- **Autosampling hardware** (NIRUSAMPLE's INSTRUMENT page, HARDWARE (MIDI)): NIRUSAMPLE plays a hardware synth over MIDI and records it through an audio input: choose the MIDI output (REFRESH looks again), LOWEST NOTE, HIGHEST NOTE and EVERY, the VELOCITIES, TAKES, NOTE HELD, RELEASE and the MIDI CHANNEL, then RECORD. The delay of the MIDI and the audio path is measured on each note and taken out, so every sample starts on its attack. It ends with All Notes Off.
- **The media explorer** (the sample panel, `B` in Record): a search field under the path finds sounds and folders by name anywhere below the tab (MUSIC, DRUMS, LIBRARY); click a folder it found to go there. Each sound shows its LENGTH, the BPM of a loop and its KEY (the root note, or the key its name says, such as "Am" or "F#m"), read in the background and kept in a small cache, so the panel never waits for a file. The star at the end of a row stars a sound, and STARS lists the starred ones (kept in `~/.config/nirudaw/media-stars.txt` with `~/` paths, and the same on every computer where NIRUVAULT 0.3.1 is on). VOL - and + set the preview's level (also while it plays). SYNC (on) plays a loop at the project's tempo, its pitch kept, round and round, starting on the next bar while the song plays. THRU plays the preview through the selected track's effects and fader instead of after the master. Everything else in the panel is as before.
- **SPECTRUM**: the button after WARP in Edit's audio header shows the clip as a spectrogram instead of a wave: low notes at the bottom, high at the top (marks at 100 Hz, 1 kHz and 10 kHz), brighter is louder, in the track's colour. It is made in the background (the wave shows until it is there, "Making the spectrum..."), at the detail the zoom needs, and kept in the cache folder, so a clip opens at once the next time. Only the picture changes, never the sound.

#### New in NIRUDAW 1.20

NIRUDAW 1.20 (nirux-audio 0.70, NIRUX 0.15.99) keeps every take safe, records without a click, compares your mix with up to four references, adds listening checks to the monitor section, and puts matched strips on a whole band at once with the new NIRUSMARTEQ. Projects saved by 1.20 open in 1.19; what 1.19 does not know it ignores.

**Recording**

- **Take recovery**: while you record, NIRUDAW writes a small record journal (`recjournal.json` in the project folder) saying which track, where and which file. If the engine stops in the middle of a take, or before the project was saved, the next open offers RECOVER n TAKES: RECOVER ALL, RECOVER CHOSEN, DISCARD or LATER. The takes go back where they were recorded, as one undo step, and a file the crash left short is repaired. The journal belongs to this computer and never travels with the project.
- **Second copy while recording**: Settings, the device page, SECOND COPY: type a folder on another disk (for example `/media/usbdata/rec-copy`) and USE. Every take is then also written there, byte for byte, by a thread of its own, so a slow disk never holds the recording up; a copy that fails is said once and never stops the take. Off by default, set per computer.
- **FREE TIME recording** (RECORD > FREE TIME RECORDING, or Settings, TIME, Record mode): for music played without a click, such as a shaman drum. No click and no count-in; pick the track that guides once (the selected track). After a take on it, TEMPO FROM PLAYING opens with PREVIEW (the map with a click on it, `Space`), A/B, KEEP (the tempo map, and FREE TIME off, in one undo step) and DISCARD. Later takes and edits follow the map. Off by default; the status line shows FREE TIME while it is on.

**References and listening**

- **Four references and COMPARE**: drop up to four finished songs on Mix; the REF chip says which one plays (`REF 2/3`), `Ctrl+Alt+R` switches between your mix and it (loudness-matched, as before) and `Ctrl+Alt+Shift+R` goes to the next one. A right click on REF opens its menu: the slots, FROM THE LIBRARY, ADD TO THE LIBRARY, LOOP: THE WHOLE SONG, TAKE OUT and COMPARE. COMPARE (`Ctrl+Alt+Shift+C`) shows the reference's overview (drag on it to loop a part, such as its chorus: it plays from that part's start where your song starts playing), the spectrum of the mix and the reference over each other, and width, correlation, crest, loudness range and loudness side by side. The project keeps its references. References are heard on the speakers only, never in an export, render or recording.
- **The reference library**: ADD TO THE LIBRARY copies a song into `~/.config/nirudaw/references/` with its loop region; a project then finds it on every computer the library is synced to with NIRUVAULT.
- **LISTEN** (right of PHONE in the Mix header): one chip for SIDE (L minus R), LEFT, RIGHT, L-R SWAP, the band solo LOW, MID and HIGH (split at 150 Hz and 2.5 kHz by default, set in its menu), EARBUDS, LAPTOP and CAR approximations, and headphone CROSSFEED. `Alt+L` goes to the next mode, `Alt+Shift+L` or a right click turns it off. Speakers only, never the headphones or an export.

**Strip kits and NIRUSMARTEQ**

- **Strip kits**: STRIP KIT... in the track menu puts matched strips on many tracks at once (see Strip kits above): group kits for DRUMS, GUITAR PACK, VOCALS and BASS, and band kits for DOOM, BLACK METAL, DEATH/DOOM, POST-BLACK, DARK AMBIENT, PAGAN/RITUAL and AMBIENT, with the routing and returns they need, one undo step, whole-kit A/B and BALANCE. SAVE KIT keeps your own in `~/.config/nirudaw/kits/`.
- **NIRUSMARTEQ**, an EQ that listens (new plugin, CLAP, VST3 and in NIRUDAW): pick the track's ROLE (25, such as VOCAL, SCREAM, GUITAR, BASS, KICK, TOMS, FRAME DRUM, PERC, NARRATION, DRONE, MIX BUS) and STYLE (NEUTRAL, BLACK METAL, DOOM / DEATH-DOOM, POST-BLACK, DARK AMBIENT / DEATH INDUSTRIAL, AMBIENT, PAGAN / RITUAL or your OWN), play and press LEARN. After 15 seconds it proposes at most six bands, each with its reason. AMOUNT, a switch per band, level matched A/B, KEEP (a plain EQ), SAVE STYLE and TO NIRUEQ. A strip kit puts NIRUSMARTEQ first on every part (after an amp, before the kit's EQ) with the part's role and the kit's genre; it does nothing until you press LEARN in it.
- **Your kits, styles and references on every computer**: with NIRUVAULT 0.3.2 the strip kits, NIRUSMARTEQ's own styles and the reference library (the songs and their loop regions, as a library of its own, whatever their size) are the same on every computer. The record journal and the second copy folder stay on each computer.

#### New in NIRUDAW 1.21

NIRUDAW 1.21 (nirux-audio 0.71, NIRUX 0.15.100) brings an instrument you can make a whole dungeon synth album with, MIDI takes that survive a crash, MP3 and Ogg files that come in exactly on time, and STEM SPLIT. Projects saved by 1.21 open in 1.20; what 1.20 does not know it ignores.

**Dungeon synth**

- **NIRUDDS** (new instrument, CLAP, VST3 and in NIRUDAW; see the table above): sixteen parts on MIDI channels 1 to 16, 153 dark voices of its own in twelve categories (organs, choirs, strings, brass, winds, harpsichords and lutes, keys, bells, war drums, pads, atmospheres and a HEAVY bank such as ABYSS ORGAN, SUB CHOIR, DOOM BRASS, WAR DRUMS and IRON DRONE), the ERA of an 80s home keyboard, a 91 ROMpler or a 95 GM module, dark 90s reverbs with freeze, chorus, tape delay, a cassette master and the macros DARKNESS, AGE, SPACE and MOTION. 32 performances (whole song palettes such as Classic Dungeon, Winter, Comfy and Black Metal Intro) and 26 voice presets. No vendor ROM samples: every voice is made by NIRUDDS itself the first time it is used and kept in `~/.cache/nirux-audio/nirudds/`.
- **PART OUTPUTS** (the track menu of a NIRUDDS track): an audio track per part that played, named after what it plays (ORGAN, CHOIR, STRINGS, BRASS, WAR DRUMS ...), in a folder with the NIRUDDS track, those parts off its main output. One undo step.
- **NIRUOMEN DUNGEON mode**: NIRUOMEN's new MODE switch writes dungeon synth: modal progressions, open or bare fifths moving in parallel, a fanfare, a double of the melody in fifths or octaves, and war drums or timpani on channel 10, on the channels a NIRUDDS performance listens to (melody 1, chords 2, bass 3, pedal 4, fanfare 5, double 6, drums 10). 8 new presets, such as Torchlit Procession, Frozen Keep and Abyss Throne. OMEN mode plays exactly as before.
- **DUNGEON SYNTH and DUNGEON WINTER strip kits** (STRIP KIT... in the track menu): organ, choir, strings, brass, lead, drone, drums and atmosphere into a bus with a cassette, their own dark reverb (CRYPT or FROST) and a murky delay. They know the part track names of PART OUTPUTS and Swedish names such as KÖR, FLÖJT and BORDUN.
- **Your own sounds in NIRUDDS**: any part plays an SFZ, a SoundFont 2 preset, a WAV, FLAC, AIFF or Ogg file or a folder of files named by their notes (voice USER SAMPLE, Own sample on its PARTS page). A `pack.toml` beside the sample gives its release and one gain for the pack.
- **The NIRU CC0 dungeon pack**: 51 instruments (organs, strings, brass, winds, bells, percussion, drones and solo voices) from the public domain (CC0) libraries VCSL, VSCO 2 CE and sfzinstruments, with their licences in `LICENSES/`. It is on the home server in the collection **CC0 Instruments** (`/srv/samples/CC0 Instruments/NIRU-CC0-DUNGEON`, about 1.2 GB) and is not synced by default. To have it on a DAW machine, add the collection to `~/.config/nirux/samples.toml`: `collections = ["NIRU Drum Samples", "NIRU Instruments", "CC0 Instruments"]`, then `nirux samples sync`. It lands in `~/Music/Instruments/CC0 Instruments/`, where NIRUDDS finds it by itself (its sample library, Library in the Own sample browser). There is no CC0 choir in it; the choirs are NIRUDDS' own.

**Recording and import**

- **MIDI take recovery**: the MIDI played into armed instrument tracks also goes to `recjournal/` in the project folder while you record. If the engine stops in the middle of a MIDI take, RECOVER n TAKES offers it too (`SYNTH MIDI, 24 NOTES`) and puts the clip where the stop would have: from the bar, the cursor or the punch, loop passes as takes, with RECORD QUANTIZE and MERGE or REPLACE as they were. The journal stays on this computer (NIRUVAULT 0.3.3 leaves the folder out).
- **A MIDI take from a bar line starts on that bar**: before 1.21 a take recorded from the cursor on a bar line got a clip that began one bar early (the notes were in the right place). Clips in saved projects are not changed.
- **MP3 and Ogg files**: drop MP3 and Ogg Vorbis files on tracks, on the empty room or from the media panel like WAV and FLAC. They come in gapless (the encoder's silence at the start and end is taken away, so they are on time to the sample; before, an MP3 came in about 50 ms late), named from their title tag, with a small LOSSY badge on the clip. The project keeps a WAV copy; the original is not touched. Ogg Opus and M4A (AAC) are not supported: convert them to FLAC, WAV or MP3.

**STEM SPLIT**

- **STEM SPLIT** (PROCESS > STEMS on an audio clip, see Stem split above): a demo, a rehearsal or an old rough mix into VOCALS, DRUMS, BASS and OTHER (MODEL 5 STEMS adds PIANO), new tracks in a folder, one undo step, the original muted. It runs in the background, never while recording.
- **The model is downloaded once**: the first split says so and its size, then fetches Spleeter's model (Deezer Research, MIT licence) from GitHub: 146 MB for 4 stems, 183 MB for 5, checked, into `~/.local/share/nirudaw/models/`. After that it works offline. `nirudaw stems install 4` fetches it ahead of time, `nirudaw stems` shows what is there. Each computer fetches its own copy; NIRUVAULT does not sync it.
- **What to expect**: a 4 minute song takes about half a minute on 8 cores and about 1 GB of memory. Vocals, bass and a clear drum kit come out well; dense, distorted black metal guitars and blast beats bleed into each other more, cymbals and guitar noise end up in OTHER, and there is no GUITAR stem (the guitars are in OTHER). Good for learning a part, a guide track or a remix of an old idea, not for a new master.

**Studio mode and perf tools**

- **No screensaver while recording** (NIRUWM 0.61): the animated screensaver never starts while studio mode or the real-time shield is on; where it would start the screen is simply blanked (see [No screensaver while recording](10-sound-notifications-studio.md#no-screensaver-while-recording)). `[studio] screensaver = true` brings the old behaviour back.
- **Perf tools need real time**: `nirudaw rtbench`, `nirudaw perf-gate` and `tools/reaper-compare.sh` warn loudly when the real-time priority limit is 0 (as in a Tailscale SSH login) and the gate then says INVALID instead of a verdict. reaper-compare can pass `--anticipative` to NIRUDAW's runs.

#### NIRUDAW and NIRUVAULT

With NIRUVAULT installed, NIRUDAW keeps projects in step by itself. When you open a project it first asks NIRUVAULT for the newest version; the window stays usable and the project opens as soon as the answer is there (at most 35 seconds). The status line says what happened: *Fetched the newest version from NIRUVAULT*; *Open on niruxwork in REAPER since 19:10* (a warning: the project is open on another computer, it opens here anyway, save in one place only); *Changed here and elsewhere: both kept, choose in NIRUVAULT*. Every save tells NIRUVAULT, which sends the project after a short quiet time; switching project or quitting releases it. The project NIRUDAW starts with and setlist songs open at once and are checked right after; a newer version is loaded only if nothing was changed, played or recorded yet, otherwise NIRUDAW asks you to open the project again. `NIRUDAW_NIRUVAULT=none` turns this off.

**Your library on every computer** (NIRUDAW 1.17 with NIRUVAULT 0.3, NIRUX 0.15.96): where NIRUVAULT is on, what you build up in NIRUDAW is the same on every computer: strip presets, track and project templates, DRUMMER phrases, quantize presets, saved NIRUDRUMS kits, master presets and other plugin presets, ASSIST recipes, your keys (Settings, KEYS), action chains and the media explorer's stars (from NIRUVAULT 0.3.1), strip kits, NIRUSMARTEQ's own styles and the reference songs (from NIRUVAULT 0.3.2) and the desk settings (time display, snap, the Edit split, follow, the Mix view look for each screen, and from 1.19 where CONSOLE shows the returns, RIPPLE and the colour rules). What belongs to one computer never moves: the audio device, rate, buffer, channel names and I/O, MIDI controllers and clock ports, window places, the setlist, ASSIST models and keys, recent lists. NIRUVAULT never writes these files while NIRUDAW runs; changes from another computer are put in place as NIRUDAW starts (it asks NIRUVAULT first, for at most 3 seconds) or as soon as it is closed. `nirudaw library` shows where each part is on this computer. See [the NIRUDAW library](#the-nirudaw-library-presets-phrases-kits-and-keys-everywhere) for undo and turning it off.

### NIRU SYNC: the apps play together

From nirux-audio 0.31, the standalone apps NIRUDRONE, NIRUPULSE, NIRU 4T DARKNESS and NIRUDAMB (and NIRUSVARTSYNTH from 0.32) share one tempo, one beat and one PLAY without a DAW. Start two of them and they are in time.

- **SYNC:** AUTO (the default) or OFF in each app's bottom bar and on the SETUP page. The bar shows the app's part, such as `LEAD 72 BPM` or `FOLLOW 72 BPM · BAR 3.2`.
- **Who leads:** the first app leads, and the last tempo change in any app wins. PLAY and STOP reach every app. When the leader quits, the next app carries on without a jump.
- **NIRUDRONE** follows the beat and PLAY but never sets the group's tempo, and a finished piece does not stop the other apps.
- **LAN** (SETUP, off by default) shares the group with other computers on the network over multicast (239.255.73.77, port 47677, TTL 1). Turn it on only on a network you trust. Without it, the apps talk only on this computer (UDP on 127.0.0.1).
- **CLOCK OUT** (SETUP): LEADER (the default) sends MIDI clock (24 PPQ) with Start, Stop and Continue to the hardware MIDI outputs while this app leads, ALWAYS sends it from every app, OFF never. The clock runs ahead by the audio latency, so external gear plays in time.
- **MIDI clock in** still works: an app on MIDI clock leads the whole group.
- `NIRUAPP_SYNC=off nirupulse` (or any of the apps) turns NIRU SYNC off for one run. The DAW plugins are unchanged: in a DAW the host's tempo leads, as before.

**The AKAI MPK mini 3's arpeggiator in time with the apps:** in the Akai MPK mini 3 Program Editor set Clock to External, then send the program with File, Send Program, RAM. The arpeggiator then follows the CLOCK OUT of the leading app. This has not been tried on the hardware yet.

### Hardware controllers

From nirux-audio 0.30, a controller with eight knobs plays the instruments without MIDI learn. Knobs that send CC 70 to 77, on any MIDI channel (an AKAI MPK mini 3 does so out of the box), move each instrument's eight main controls, K1 to K8:

| Instrument | K1 | K2 | K3 | K4 | K5 | K6 | K7 | K8 |
|---|---|---|---|---|---|---|---|---|
| NIRUDRONE | Darkness | Texture | Motion | Distance | Decay | Arc depth | Space | Output |
| NIRUPULSE | Distance | Size | Darkness | Decay | Reverb | Delay | Sweep | Master |
| NIRUSOUNDSCAPES | Choir | Strings | Brass | Texture | Motion | Space | Darkness | Output |
| NIRUMOOD | Cutoff | Emphasis | Contour | Flt decay | Release | Glide | Space | Output |
| NIRU 4T DARKNESS | Track 1 | Track 2 | Track 3 | Track 4 | Reverb | Delay | Tape | Master |
| NIRUDAMB | Ch 1 | Ch 2 | Ch 3 | Ch 4 | Ch 5 | Ch 6 | Darkness | Master |
| NIRUDECAY | Decay | Flaking | Wobble | Hiss | Fade | Grit | Loop | Output |
| NIRUSVARTSYNTH | Veil depth | Shadow | Rot | Space | Wraith | Ghost | Drive | Darker |

- **Soft takeover:** a knob takes a control over only once it reaches the control's value, so nothing jumps. The editor shows a tag K1 to K8 on each of these controls; it lights while the knob moves and shows an arrow up or down while the knob has to catch up.
- **Automation:** knob moves reach the DAW as parameter changes, so they are recorded as automation like a move with the mouse.
- **NIRUDAMB and NIRUSVARTSYNTH:** a CC that the instrument's own MIDI learn holds stays with its learned control.
- **NIRUDECAY** is an effect: it has a MIDI input for the knobs, so send the controller to its track in REAPER.
- **The apps:** NIRUDRONE, NIRUPULSE, NIRU 4T DARKNESS and NIRUSVARTSYNTH start with AUTO (HARDWARE) in their MIDI list, the default. AUTO connects every hardware keyboard and controller at the start and whenever one is plugged in later, and never connects other programs' ports, Midi Through or virtual ports by itself. A settings file from before 0.30 (which always listened to all inputs) moves to AUTO; a port you pick in the list stays picked. The NIRUDAMB app is unchanged: it hears every input and has its own routing table on its SETUP page (and takes the knobs too).

### AKAI MPK mini 3

With its factory program, the AKAI MPK mini 3 plays NIRUX AUDIO like this:

| Control | Sends | What it does |
|---|---|---|
| Knobs 1 to 8 | CC 70 to 77 | K1 to K8 of the instrument (table above) |
| Keys | Notes on channel 1 | Play the instrument |
| Joystick up | Mod wheel | NIRUDRONE: Darkness; NIRUSVARTSYNTH: bow and scrape pressure |
| Joystick sideways | Pitch bend | NIRUDRONE: Bend Glide, a slow, dark glide down; NIRUSVARTSYNTH: bends the melody |
| Sustain pedal | CC 64 | NIRUDRONE: hold and freeze; NIRUPULSE: hold; NIRUSVARTSYNTH: holds the bed |
| Pad bank A | Notes 36 to 43 on channel 10 | NIRUPULSE: pads 1 to 8; NIRUSVARTSYNTH: Hold, Strike, Freeze, Ghost, Omen, Next, Sink, Hush |
| Pad bank B | Notes 44 to 51 on channel 10 | NIRUPULSE: ghosts; NIRUDRONE: Arc events (Break, Silence, Sub drop, Fifth, Freeze, Swell, Sink, Storm); NIRUSVARTSYNTH: the bed's eight objects |

Tip: the pads' Full Level button makes every hit full velocity.

## NIRUNANOK2: KORG nanoKONTROL2

NIRUNANOK2 makes a KORG nanoKONTROL2 (eight faders, eight knobs, S, M and R buttons for eight strips, and a transport) a desk for NIRUX: on the desktop it sets volumes, plays NPLAY and switches workspaces, and while REAPER has the focus it is a REAPER controller. A service, `nirunanok2d`, starts with every session on every computer that has the extra, so the box can move between computers: plug it in anywhere and it works. Status: beta.

    nirux extras install nirunanok2
    nirunanok2                    # the settings app (NIRUNANOK2 in the launcher)
    nirunanok2 status             # what the service sees
    nirunanok2 layer reaper       # or desktop, or auto

**The Desktop layer** (the default preset):

| Control | What it does |
|---|---|
| Fader 1, M1 | Master volume, mute |
| Fader 2, M2 | Microphone level, mute |
| Fader 3, M3 | NPLAY (and NIRUAMP) volume, mute |
| Faders 4 to 6, M4 to M6 | The three programs that played sound most recently (a program keeps its fader while it plays), mute |
| Fader 7 | Screen brightness |
| Fader 8 | Night light: down is daylight, up is warm (6500 to 2500 K) |
| Knobs 1 to 8 | NIRUAMP's equalizer, 62 Hz to 8 kHz (the middle is 0 dB) |
| PLAY, STOP | NPLAY play/pause, stop |
| REW, FF | Previous, next track |
| MARKER <, MARKER > | Back and forward 10 seconds |
| CYCLE | NPLAY repeat mode |
| TRACK <, TRACK > | Previous, next workspace |
| MARKER SET | Do not disturb on/off |
| REC | NIRUDICTATE: dictation on/off |

**The REAPER layer.** While a REAPER window has the focus, the box talks to REAPER through the MIDI port **NIRUX nanoKONTROL2**, and reaper-suite (1.7.0 and later) gives REAPER the layout: faders are the volume of tracks 1 to 8, knobs their pan, S, M and R solo, mute and arm them, PLAY, STOP, REW, FF and REC are REAPER's transport, CYCLE turns loop recording (repeat) on and off, TRACK < > select the previous or next track, MARKER SET inserts a marker and MARKER < > go to the previous or next marker. Each update applies it while REAPER is closed (`reaper-suite --nanok2 status` tells how it stands); the input is switched on for control messages by itself once REAPER has seen the port once (or at once in REAPER: Preferences > Audio > MIDI Inputs, right-click "NIRUX nanoKONTROL2", Enable input and Enable input for control messages). REAPER must use JACK (PipeWire's) as its audio system: with ALSA it opens only raw MIDI devices and does not see the port. A notice tells when the layer changes. `reaper-suite --nanok2 off` removes the layout and `--nanok2 apply` brings it back; a MIDI shortcut of your own on the same CC is kept, and the status lists it as yours.

- **NIRUDAW (from NIRUNANOK2 0.2):** while NIRUDAW has the focus the box is in the same layer and NIRUDAW reads the same port, so the faders, knobs, S, M and R, the transport, CYCLE, the markers and TRACK < > drive NIRUDAW as they drive REAPER; nothing needs setting up. `daw_classes` in the settings file lists such programs by window class (`["nirudaw"]` by default; `[]` turns it off).
- **CYCLE + MARKER SET** together switch layer by hand, until the focus moves between REAPER and another program.
- **Notices (0.2.1):** a layer change that follows the focus is silent (the box's lights show the layer), so switching desktops or windows does not show a notice each time. Switching by hand (CYCLE + MARKER SET, `nirunanok2 layer`, the app) and the box coming or going still show one; `notify = false` in the settings turns them off.
- **Soft takeover:** a fader or knob takes over only once it reaches the current value (the volume, REAPER's track volume), so nothing jumps when you change layer or move something with the mouse.
- **Status lights:** out of the box the nanoKONTROL2 lights its buttons by itself, and in its toggle mode a light only says which half of the toggle you are in. The **Status lights** button in the app changes two settings in the box: the LEDs are driven from the computer, and the buttons send press and release. The box's setup is read first and saved (`~/.config/nirux/nanokontrol2/backups/`, the first one as `original.syx`), only those two settings change, and what the box stores is read back and compared; anything unexpected puts the backup back. Afterwards the LEDs show what is muted, what plays, Do not disturb and NIRUDICTATE on the desktop, and in REAPER the tracks' solo, mute and arm and the transport. **Restore** (or `nirunanok2 lights restore`) puts the original back.
- **The app** shows the box as a picture that moves with it. Click a control and choose what it does from the catalogue (sound, per-program volume and mute with the programs that play now, NPLAY, NIRUAMP's equalizer, screen, workspaces, system); the REAPER tab can give a control a desktop action instead. Presets are saved, renamed and switched there; Default is built in and **Restore default** goes back to it. **Test mode** shows what the box sends without doing anything.
- **Moving between computers:** `nirux sync push HOST nanok2` copies the settings and presets.
- **Files:** settings in `~/.config/nirux/nanokontrol2.toml`, presets in `~/.config/nirux/nanokontrol2/`, the service's log in `~/.local/state/nirunanok2/service.log`. The service starts from `~/.config/autostart/nirunanok2d.desktop`, which the extra writes.

## NIRUVAULT: DAW projects on every computer

NIRUVAULT keeps your REAPER and NIRUDAW projects and your sample libraries the same on every computer, through one server that each computer reaches over SSH (at home: `nifelheim`, store `/srv/vault`). It knows what a project is: a REAPER project is the folder with its `.RPP`, a NIRUDAW project the folder with `project.json`. A whole project moves at once, and nothing is ever overwritten that is not kept as a version on the server. Status: beta.

    nirux extras install niruvault
    niruvault init --enable           # turn it on for this computer
    niruvault                         # the window (NIRUVAULT in the launcher)
    niruvault status                  # every project and its state
    niruvault sync                    # now (it also happens by itself)
    niruvault log "TFO 2027"          # the versions of a project
    niruvault restore "TFO 2027" 3f2a9c
    niruvault conflicts
    niruvault resolve "TFO 2027" mine|theirs|both
    niruvault pause | resume

- **Folders:** `~/Music/Reaper-projects` and `~/Music/NIRUDAW` (one project per subfolder), `~/Music/Drum-machines` and `~/Music/Samples` (each one library). The same paths on every computer. Folders without a project file (`_Unsaved`, `Backups`) are listed and left alone; peak files, `.RPP-bak` and partial files never travel, and a `.niruvaultignore` adds your own patterns.
- **By itself:** the agent starts with the session. When a project has been quiet for a moment after a change (20 seconds; at once after a save in REAPER or NIRUDAW) it is sent, and the other computers that are on get it within seconds. A project that is open in a DAW on a computer is never replaced there; the newer version waits until you close it. Off the network, changes wait and go later.
- **Open elsewhere:** when REAPER or NIRUDAW opens a project, NIRUVAULT first fetches the newest version if nothing here is unsent, and tells you when the project is open on another computer ("open on niruxwork since 19:10"). It never stops you from opening it.
- **Changed on two computers:** both versions are kept (yours safely on the server too). Choose in the window or with `niruvault resolve`: keep mine, take theirs (yours stays in the history) or keep both (the other one appears beside it as `NAME (HOST DATE)`). Libraries combine both sides instead.
- **The first time on a computer** that already has projects, nothing is overwritten: identical projects are recognised, and a project that differs from the vault's becomes a conflict to resolve. NIRUX makes a backup of the four folders on the server before it turns NIRUVAULT on.
- **Deleting** a project folder moves it to the server's trash; `niruvault restore` brings it back. If a whole folder disappears, or many projects at once, nothing is moved to the trash until you run `niruvault confirm ROOT`.
- **Versions:** every save is a version (time and computer); compare a version with this computer, restore any of them. `niruvault prune` keeps everything of the last 30 days, then one a day to 90 days, then one a week, and frees the space; `niruvault du` shows the vault's size.
- **The bar:** the `vault` module shows a status icon (in sync, syncing, needs you, offline, paused); click it for each project's state, Sync now, Pause and NIRUVAULT.
- **Files:** settings in `~/.config/niruvault/config.toml`, the agent's log in `~/.local/state/niruvault/agent.log`. The agent starts from `~/.config/autostart/niruvault-agent.desktop`, which the extra writes.
- **The NIRUDAW library** (NIRUVAULT 0.3.0): NIRUDAW's presets, templates, phrases, saved kits, keys and desk settings travel too; see the next part.
- **Folders it does not manage** (NIRUVAULT 0.2.0): the sample packs that [nirux samples](#sample-packs-on-every-daw-machine-nirux-samples) shares are left to it. The collection folders inside a library (`~/Music/Drum-machines/NIRU Drum Samples`, and every collection in `~/.config/nirux/samples.toml`) are neither sent nor fetched, and nothing in them is ever deleted, here, on other computers or in the vault, also not when a folder first stops being managed; what the vault holds of them stays in the history. `nirux_samples = false` in `config.toml` turns that off. A library's own `exclude = ["PATH", ...]` list in its `[[roots]]` entry adds folders of your own. A folder that is managed again is merged once with the vault's copy, so nothing counts as deleted.

### The NIRUDAW library: presets, phrases, kits and keys everywhere

From 0.3.0, NIRUVAULT keeps NIRUDAW's user library the same on every computer where NIRUVAULT is on, so NIRUDAW feels the same on niruxwork, void3, othala and studio. It is on by default; nothing to set up.

    niruvault library status           # what syncs, from where, what never does
    niruvault library off | on         # this computer only (config: nirudaw_library)
    niruvault log nirudaw-library      # its versions
    niruvault diff nirudaw-library 3f2a9c
    niruvault restore nirudaw-library 3f2a9c "phrases/PHRASE 1.json"

- **What travels:** strip presets, track and project templates, ASSIST recipes (`~/.config/nirudaw/strips`, `templates`, `project-templates`, `assist/recipes`), DRUMMER phrases (`drum-phrases.json`), quantize presets, changed keys (`keys.toml`), action chains (`action-chains.json`, from NIRUVAULT 0.3.1), the media explorer's stars (`media-stars.txt`, one item per sound; a path too long for an item name stays on its computer), saved kits, master presets and other plugin presets (`~/.local/share/nirux-audio/presets`), and from `ui.json` and `settings.json` only the desk settings (time display, snap, the Edit split, follow, zero crossings, hints seen, the Mix view look per screen, and from NIRUVAULT 0.3.1 where CONSOLE shows the returns, RIPPLE and the colour rules) and the export artist and retro capture length. From NIRUVAULT 0.3.2 also the strip kits (`~/.config/nirudaw/kits`), NIRUSMARTEQ's own styles (`~/.config/nirux-audio/nirusmarteq/styles`; NIRUSMARTEQ and NIRUEQ presets are plugin presets) and, as a library of its own (`nirudaw-references`, synced as a folder so songs of any size travel), the reference songs with their loop regions (`~/.config/nirudaw/references`).
- **What never travels:** `devices.json` (audio device, rate, buffer, channel names, I/O), `controllers.json` (MIDI controllers), the setlist, ASSIST models and API keys, the other keys of `ui.json` and `settings.json` (window places, MIDI and clock ports, pads, threads, CPU wake, the machine profile, the second copy folder, recent commands), `~/.local/share/nirudaw` and a project's record journal (`recjournal.json`, never in a project's sync).
- **One item at a time:** each preset, template, phrase, key and setting is its own item. If two computers changed the same item, the newer change wins and the other is kept in the history. `niruvault restore nirudaw-library VERSION PATH` brings back one item (the path as `niruvault diff` shows it, such as `strips/LEAD.json`), the rest stays as it is.
- **Never under a running NIRUDAW:** changes from another computer are written only while NIRUDAW is closed, and NIRUDAW asks for them as it starts. Until then `niruvault status` and the bar's vault panel say "N changes wait until NIRUDAW is closed". What you save in a running NIRUDAW goes out as usual.
- **Deleting** a preset or template deletes it on the other computers too; their copy goes to the desktop trash (`~/.local/share/Trash`, NIRUFM shows it). A settings folder that is gone altogether (a new disk) deletes nothing: everything comes back from the vault.
- **The first time** on a computer, NIRUVAULT backs up its library to the server (`/srv/archive/daw-preimport/HOST-nirudaw-library-STAMP.tar`) and merges it with the vault's: everything from both sides, the newer of each item. Nothing is replaced without a copy.

## Sample packs on every DAW machine: nirux samples

`nirux samples` (NIRUX 0.15.90) keeps the sample library the same on the DAW machines through the home server (`nifelheim`, folder `/srv/samples`), with rsync over SSH, per collection: **NIRU Drum Samples** (`~/Music/Drum-machines/NIRU Drum Samples`) and **NIRU Instruments** (`~/Music/Instruments/NIRU Instruments`, the instrument home of NIRUSAMPLE), one folder per pack. It is on by default on othala, studio, void3 and niruxwork.

- **It only adds**, in both directions: a pack only this machine has goes to the server once nothing in it changed for 10 minutes (`settle_minutes`), and packs and files the server has come here. Nothing is ever deleted or replaced, here or on the server. A pack with the same name but other content is kept twice, "NAME (HOST)" on the server and "NAME (SERVER)" here, and a notification says so.
- **When:** a minute after login, every 20 minutes (`interval_minutes`) and soon after a waiting pack has settled (`nirux samples watch`, started from XDG autostart). A pack is fetched only when it fits with 1 GB to spare.
- **NIRUVAULT** leaves these folders alone (see above), so the two never fight over a pack.
- **What a drum pack holds:** `nirudaw pack-check DIR` lists a pack's pieces, velocity layers, round robins, articulations and kit maps, and warns about gaps, mixed sample rates or channels and names it cannot read. The pack format is NIRU-DS drum pack v1.1 (`docs/DRUMPACK.md` in nirux-audio). A NIRUDAW project or a NIRUDRUMS kit refers to a pack by its name in this folder; if the pack is missing on a machine, NIRUDAW and NIRUDRUMS name it and tell you to run `nirux samples sync`.

```sh
nirux samples                     # the setting, the last sync and what a sync would do now
nirux samples sync [--now] [--dry-run] [--anyway]   # --now sends changed packs without the 10 minutes
nirux samples add ~/Downloads/NIRU-INST-VESPER.zip   # into a collection, sent at once
nirux samples add PACK --collection "NIRU Drum Samples" --name NAME
nirux samples on | off            # on this machine (enabled in samples.toml)
```

A sync is gentle (NIRUX 0.15.94): it runs at the lowest CPU and disk priority (nice 19, idle I/O) and pauses while studio mode is on, so a big copy cannot make a recording crackle; it goes on by itself when studio mode ends. The watcher waits while studio mode is on and tries again 5 minutes later (`nirux samples` says "waiting (studio mode is on)"). `--anyway` runs a sync at once.

Settings are in `~/.config/nirux/samples.toml` (every key optional; see `samples.example.toml`): `enabled`, `hosts`, `server`, `remote`, `collections`, `settle_minutes`, `interval_minutes`, `exclude` and `[samples.local]` for where each collection lives here. `nirux doctor` has a line for it, and rsync is one of NIRUX's runtime packages.

## reaper-suite: REAPER and realtime audio

Installs REAPER, the SWS extension and ReaPack and keeps them up to date on Arch (packages), Debian and Void (the official tarballs in `~/.local/opt/reaper`), with backups of the REAPER configuration, machine profiles, a plugin collection and Windows plugins through yabridge. It also owns the one-time system tuning that realtime audio needs, for studio mode to build on (see [Studio mode](10-sound-notifications-studio.md#realtime-audio-reaper-suite)). Status: beta.

    nirux extras install reaper-suite
    reaper-suite                    # the status screen and its actions
    reaper-suite --tune-status      # realtime: what is in place and what is missing
    reaper-suite --tune             # apply the tuning (asks for the password)

On a computer that has REAPER, reaper-suite or NIRUX AUDIO, `nirux update` and `nirux extras update` run `reaper-suite --tune --yes` once per tuning version (never the bootloader options), and bring a reaper-suite older than the pin to the pinned release first. Log out and in once after the first tuning. They also run `reaper-suite --defaults --yes` once per defaults version: no looping of new items, projects in `~/Music/Reaper-projects` with Audio, Renders and Backups folders, 24-bit WAV, and NIRUX Auto Color (see [REAPER defaults](10-sound-notifications-studio.md#reaper-defaults-and-nirux-auto-color)).

reaper-suite 1.6.0 adds the studio keys, which `nirux update` and `nirux extras update` write into REAPER once per keys version while REAPER is closed (`reaper-kb.ini` is backed up, keys you bound yourself are kept), and a learnable layout for the Behringer FCB1010 pedal board:

| Key | What it does |
| --- | --- |
| `E` / `Alt+E` / `Shift+E` | Delete the take and record again / stop and save / save and record again |
| `C` / `Shift+C` / `Ctrl+Alt+C` | Metronome / count-in / pre-roll on and off |
| `R` / `I` | Arm / input monitoring for the selected tracks |
| `N` | New track named with an Auto Color prefix |
| `Alt+M` / `F3` | Send to MASTERLAB / panic |

    reaper-suite --keys status      # what is set, what was skipped
    reaper-suite --pedal learn      # learn the FCB1010, switch by switch
    reaper-suite --pedal show       # the learned layout
    reaper-suite --pedal reset      # remove it

Pedal steps: connect the board's MIDI OUT to a USB MIDI interface, run `reaper-suite --pedal learn`, press bank 0 switches 1 to 10, then bank 1, then rock expression pedals A (master volume) and B (metronome volume); in REAPER turn on *Enable input for control messages* for the board's MIDI input. With stock firmware the factory presets already send Program Change 0 to 19 on channel 1; only EXP A and B need a CC number each. The full key table, both banks, pre-roll versus count-in and the stock firmware steps are in [REAPER studio keys and the FCB1010](10-sound-notifications-studio.md#reaper-studio-keys-and-the-fcb1010), with a printable [cheat sheet](fcb1010-cheatsheet.svg).

Full documentation: [github.com/nirucon/reaper](https://github.com/nirucon/reaper).

### REAPER: the ALSA device is gone

REAPER on ALSA (Options > Preferences > Audio > Device, `linux_audio_mode=1` in `reaper.ini`) opens the card it was set to itself. When that card is gone, because the interface moved to another computer (othala's UMC1820 went to studio) or is unplugged, REAPER used to start with no sound and hardly a word. From reaper-suite 1.9 the REAPER launcher checks it before REAPER starts and switches REAPER to JACK, which PipeWire serves with whatever interface is connected:

- `linux_audio_mode=0` (JACK), and the input and output channel counts of the connected interface when they are known (6 in and 4 out for a Scarlett 4i4, 18 and 20 for a UMC1820);
- a backup next to it, `reaper.ini.before-jack-YYYYMMDD-HHMMSS`;
- one line that says so, in the terminal and as a notification: *REAPER: the ALSA device hw:UMC1820 is gone, switched REAPER to JACK (PipeWire) with 6 in / 4 out (Scarlett 4i4 USB); backup reaper.ini.before-jack-20270101-120000*.

It never switches while REAPER runs, while a named card is there, or for names such as `default`, and it keeps the ALSA choice in `reaper.ini`, so Preferences can switch back. The check is a marked block before the last line of `~/.local/bin/reaper-daw` (and of reaper-suite's own `reaper` launcher), put there by the suite's installer with a backup of the launcher; it takes about 0.1 s and never stops REAPER from starting.

    reaper-suite --audio-device           # ALSA or JACK, the device there or gone, the interface
    reaper-suite --audio-device apply     # the launcher check, and switch now if the card is gone
    reaper-suite --audio-device off       # never switch (on: switch again)

### REAPER and NIRUVAULT

reaper-suite 1.8.0 adds a small NIRUVAULT script to REAPER (`reaper-suite --vault`). It is installed by itself when NIRUVAULT is on the computer. While REAPER runs, it tells NIRUVAULT in the background which projects are opened, saved and closed. A newer version from another computer is opened again at once if you have not changed the project yet and REAPER is not playing or recording. Warnings such as *Open on niruxwork in NIRUDAW since 19:10* and conflicts appear as desktop notifications, never dialogs. `reaper-suite --vault off` removes it and keeps it out; `reaper-suite --vault apply` brings it back. Changes count from REAPER's next start.

## nirux-reapertheme: REAPER theme

REAPER themes in the colours of the active NIRUX theme (Noir, Nord, Satie, Carl Larsson or your own). NIRUX and NIRUX Vintage have the NIRUX AUDIO style: the same knobs, lamp buttons, meters, LCD transport and 8x8 retro font as the plugins. NIRUX Studio is flat and modern: matte surfaces, thin lines, line icons, slim gradient meters and accent-filled buttons. NIRUX Studio Wood is NIRUX Studio with a little wood, like the cheeks of the NIRUX AUDIO plugins. Status: alpha.

    nirux extras install nirux-reapertheme
    nirux-reapertheme status                      # layout, themes, NIRUVU and the menu colours
    nirux-reapertheme apply                       # make NIRUX REAPER's theme (with REAPER closed; reaper.ini is backed up)
    nirux-reapertheme apply --variant vintage     # or NIRUX Vintage
    nirux-reapertheme apply --variant studio      # or NIRUX Studio
    nirux-reapertheme apply --variant studio-wood # or NIRUX Studio Wood
    nirux-reapertheme sync-wood                   # NIRUX Studio Wood in the wood of the cheeks setting

- **Four themes:** `NIRUX`, `NIRUX Vintage`, `NIRUX Studio` and `NIRUX Studio Wood` in REAPER's ColorThemes (`~/.config/REAPER` and `~/.local/opt/reaper`). Vintage is NIRUX with backlit cream VU-style meters; Studio is a flat, modern design with the track colour as a stripe and accent-filled buttons. Choose one under Options, Themes, or with `apply`. Other themes are never changed.
- **NIRUX Studio Wood (0.4, 0.5):** Studio with narrow wood cheeks at both ends of the transport, cheeks on both sides of the master strip (the end of a console) and a thin wood rail under each mixer strip's name; no wood on buttons, knobs, meters, the toolbar, the MIDI editor, the arrange view or the track panels. The wood follows the plugins' cheeks setting (`cheeks = "walnut"`, `"ebony"` or `"off"` in `~/.config/nirux-audio/config.toml`, or NIRUSETTINGS, Studio, NIRUX AUDIO plugins); with `"off"` it looks exactly like Studio. Changing the setting in NIRUSETTINGS rebuilds the installed NIRUX Studio Wood themes at once (0.5): `nirux-reapertheme sync-wood` writes only those theme files and never touches REAPER. After a hand edit of `config.toml`, run `nirux-reapertheme sync-wood` yourself (NIRUX also rebuilds the themes on a theme change and on updates). A running REAPER shows the new wood the next time it loads the theme or restarts, and a notification says so. In a Reapertips layout the master strip has one narrow cheek, on its right side only, and the rail runs at the top of the track number field. Select it with Options, Themes, NIRUX Studio Wood, the script *NIRUX - Load NIRUX Studio Wood theme*, or `nirux-reapertheme apply --variant studio-wood` with REAPER closed.
- **NIRUVU**, a needle VU meter (JSFX, true VU ballistics, 0 VU at -18 dBFS by default, stereo or one needle, peak lamp), shown inside the mixer strip. Choose it per channel with the actions *NIRUX - Toggle NIRUVU on selected tracks*, *NIRUX - Add NIRUVU to all tracks* and *NIRUX - Remove NIRUVU from all tracks* (give the toggle a key). Uninstalling the extra removes NIRUVU, so projects that use it then show it as missing.
- **Menus and dialogs** follow the theme colours through `libSwell-user.colortheme` in the REAPER folder, after a REAPER restart. A file of your own is backed up once (`.nirux-reapertheme.bak`) and put back on uninstall.
- **Layout:** when the Reapertips theme is installed, its layout is kept, so everything stays where it was, only drawn in NIRUX style. This is built on your computer and never shared. Without Reapertips the NIRUX layout places things the same way.
- On every theme change the theme hook rebuilds all four themes in the new colours. REAPER shows them when it loads the theme again: restart REAPER, or run *NIRUX - Load NIRUX theme* (or *Load NIRUX Vintage theme*, *Load NIRUX Studio theme*, *Load NIRUX Studio Wood theme*) from Scripts/NIRUX.

Full documentation: [github.com/nirucon/nirux-reapertheme](https://github.com/nirucon/nirux-reapertheme).

## ddc: external monitor brightness (DDC/CI)

Most external monitors let the computer set their brightness over DDC/CI, the control channel in the display cable. NIRUX uses it only when you ask for it: nothing here is installed by `nirux install`, `nirux update` or `nirux doctor --fix` on their own.

```sh
nirux extras install ddc       # set it up (sudo)
nirux extras list              # the ddc row: INSTALLED is the ddcutil version, SELECTED yes once set up
nirux extras uninstall ddc     # undo what NIRUX added
```

`nirux extras install ddc` does four things, and remembers in `~/.local/share/nirux/ddc` which of them it did:

1. Installs `ddcutil` from the distribution (`apt` on Debian, `pacman` on Arch, `xbps` on Void), unless it is already there.
2. Loads the `i2c-dev` kernel module now, and at every start through `/etc/modules-load.d/nirux-i2c-dev.conf`.
3. Creates the `i2c` group if the system has none and adds you to it.
4. Lets the `i2c` group read and write `/dev/i2c-*` with the udev rule `/etc/udev/rules.d/60-nirux-i2c.rules`. When the system already has such a rule (ddcutil ships `60-ddcutil-i2c.rules` on some distributions), that one is used and NIRUX writes none.

A new group applies at the next login: log out and in once, then check with `ddcutil detect` and `niructl brightness list`, which lists each external monitor beside the built-in screen. Running the install again changes nothing that is already in place.

`nirux extras uninstall ddc` removes the two files, takes you out of the group, removes the group if NIRUX created it and nobody else is in it, and removes `ddcutil` if NIRUX installed it. A ddcutil, group or rule that was there before stays. `i2c-dev` stays loaded until the next start. `nirux uninstall` does the same.

`nirux doctor` with an external monitor connected and no DDC/CI set up only says so (`brightness over DDC/CI is off; opt in with nirux extras install ddc`); it is not an error. After the install it reports `ready`, or what is missing (the package, the module, the group, the rule), and `nirux doctor --fix` then finishes the setup. Monitors that do not answer DDC/CI (some TVs, many docks and adapters, a monitor with DDC/CI turned off in its own menu) cannot be dimmed this way.

## Other suite tools

These are core components, installed and updated by `nirux install` and `nirux update`, but small enough to describe here.

### NIRUWEBAPP: web apps in their own windows

Runs a website as an app in its own window, using your installed Helium, Chromium, Chrome or Brave in app mode. Each web app gets a desktop entry (so it shows up in the launcher) and, by default, its own isolated browser profile. Status: alpha.

The quickest start is the built-in catalogue: well-known web apps in sets, with checked addresses and the profile that signs in best. `nirux install` offers it (chapter 1), and you can add more at any time:

```sh
nirux webapps                       # the catalogue; * marks what you have
nirux webapps add work ai           # sets and single apps in any mix
nirux webapps add svt-play gmail
nirux webapps add nextcloud --url cloud.example.com
nirux webapps check                 # do the addresses of your web apps still work?
```

`nirux webapps` runs `niruwebapp catalog` and `niruwebapp add`, which you can also use directly. A service you already have (a Gemini you made yourself, say) is recognised and not added twice, and existing web apps are never changed.

| Set | Web apps | Signs in with |
|---|---|---|
| `work` | Teams, Outlook, Outlook Calendar, Copilot (Microsoft 365), Loop, Planner, OneDrive | your normal browser profile (Microsoft 365 sign-in) |
| `ai` | Claude, ChatGPT, Grok; Gemini, Gemini Notebook | their own profiles; the Google group |
| `google` | Gmail, Google Calendar, Google Drive | the Google group |
| `proton` | Proton Mail, Calendar, Drive and Pass | the Proton group |
| `media` | YouTube, YouTube Music; SVT Play | the Google group; its own |
| `other` | Spotify, Discord, GitHub, Excalidraw | their own profiles |
| `nextcloud` | Your own Nextcloud (asks for the address) | its own profile |

**Profile groups.** The apps of a group share one browser profile of their own: sign in to Google once and Gmail, Calendar, Drive, Gemini and YouTube all know you, while your normal browsing stays apart. Make your own group with `--profile-group NAME` on `create` or `edit`. Removing a web app keeps the group profile while other web apps use it.

**Addresses that move.** Services change addresses (NotebookLM became Gemini Notebook at `notebook.google.com`, Outlook moved to `outlook.cloud.microsoft`). Every `nirux update` runs `niruwebapp refresh`, which moves a web app still on a known former address to the current one. The weekly checkup (chapter 11) also tries each of your web apps and warns about one that no longer answers or now leads elsewhere; `nirux webapps check` does the same at once.

Your own web apps:

```sh
niruwebapp create "YouTube Music" https://music.youtube.com
niruwebapp create https://teams.cloud.microsoft/ --shared-profile   # named Teams
niruwebapp create "Google Keep" https://keep.google.com --profile-group google
niruwebapp list
niruwebapp launch "YouTube Music"
niruwebapp edit youtube-music --fetch-icon
niruwebapp remove youtube-music --delete-profile --yes
niruwebapp doctor
```

Use `--shared-profile` when sign-in should follow your normal browser (Microsoft 365, for example); cookies are then shared with ordinary browsing. Launching a web app that is already open brings its window forward; `--new-window` opens another. `remove` keeps the profile unless you pass `--delete-profile`. Profiles are in `~/.local/share/niruwebapp/profiles/`. More: [github.com/nirucon/niruwebapp](https://github.com/nirucon/niruwebapp).

### NIRULINK: pinned tabs on every machine

NIRULINK, the service behind [handoff](11-updates.md#take-over-another-machines-session-handoff), also keeps Helium's pinned tabs the same on every paired machine (NIRULINK 0.3.0 and later), every page once, with no server in between: the machines tell each other over the same checked Tailscale connection as a handoff.

- **Pin a tab** on one machine and it opens on the others, pinned and in the background (nothing reloads, nothing takes the focus), in the first normal window, after the pinned tabs already there.
- **Unpin it** and it is unpinned and closed on the others. An unpin is remembered for 30 days, so a machine that was away does not bring the page back.
- **Every page once.** A page pinned on several machines is one page; addresses are compared without case in the scheme and host, default ports, the `#fragment` and a trailing slash. NIRULINK never opens a second tab of a pinned page and never closes a tab you pinned yourself. Pages open in the order they were first pinned; open tabs never move.
- **Closing a window or quitting Helium unpins nothing.** Machines that were off or asleep catch up when the session starts, right after a wake and on a five-minute check of who came online.
- **A later change always wins**, whatever the clocks say, and nothing flaps (a hybrid logical clock per page).
- Only normal windows: private windows and web-app windows (NIRUWEBAPP, `--app`) never take part. Only `http`, `https` and `file` addresses without user names or passwords, at most 2 KiB, at most 200 pages. Never a title or page content.

```sh
nirulink pins            # on or off, the pages, the peers, the last sync
nirulink pins list       # the pinned pages in order, who pinned them and when
nirulink pins sync       # sync with every online paired machine now
nirulink pins off        # stop syncing pinned tabs here (nirulink pins on: again)
```

It is on by default; `pinned_tabs = off` in `~/.config/nirulink/config` (or `nirulink pins off`) turns it off on one machine. The state is in `~/.local/state/nirulink/pins.json`. It needs the machines paired (`nirux handoff trust HOST`, on both sides, see [Pairing](11-updates.md#pairing)) and the NIRULINK extension 0.3.0 in Helium: after the update, **restart Helium once** so it loads the new extension. A peer with an older NIRULINK is skipped.

### NIRULINK: continue where you were

Come back to one machine after working on another (input after 30 seconds without, or the unlock), and when another paired machine was used since, within `continue_window` minutes (30), one notification offers what is new there (NIRULINK 0.4.0): the browser tab in front, the NIRUAMP or NPLAY track at its second, the NIRUNOTE note or the NIRUEDITVIEW document. Only what this machine does not have open already is offered, and only from the machine used last.

- **Nothing happens by itself.** Only **Continue** acts; closing the notification or letting it go does nothing.
- **Continue** fetches the files of the track and the document through the handoff's files layer (never over a file of yours; a different version lands in `~/Downloads/handoff/HOST/`), the player here takes the track at the second it is at, the tab opens in Helium and the document in its app. The player on the other machine pauses; nothing is closed there.
- It works between any paired machines. A [monitor KVM switch](09-displays.md#a-monitor-with-a-built-in-kvm-switch) is the quick case: the machine you switch to gets input after a pause.
- Behind the lock nothing is offered; the offer comes after the unlock. It costs one X alarm when input stops and one at the next input, nothing in between.

In `~/.config/nirulink/config`: `continue = on` (default; `off` neither offers nor tells the peers anything), `continue_window = 30` (1 to 1440 minutes) and `fleet = on` (see [Pairing](11-updates.md#pairing)). The session log has one line per offer and per Continue.

### NIRUFETCH: system summary

A fast system summary for the terminal in the NIRUX style, in the colours of the current theme. It reads local files only. Status: beta.

Beside the summary sits a small mark of your distribution (Debian, Arch, Void, Ubuntu, Fedora, or Tux for others) in the theme's colours, and below it a strip of the terminal's colours. The mark is left out when the window is narrower than about 63 columns. `Host` shows the machine model.

```sh
nirufetch
nirufetch --compact     # small terminals
nirufetch --full        # GPU, displays, battery, packages, init, selected extras
nirufetch --json        # everything, for scripts and bug reports
nirufetch --plain       # no colour (NO_COLOR is honoured too)
nirufetch --no-logo     # without the mark
```

Settings live in `~/.config/nirufetch/config.toml` (all optional):

```toml
logo = "distro"          # "distro", "nirux" (the NIRUX rune) or "off"
logo_colors = "theme"    # "theme" or "distro" (the distribution's own colours)
palette = true           # the colour strip
fields = ["os", "host", "kernel", "cpu", "memory", "theme"]   # rows and order
```

`fields` accepts `os host nirux kernel uptime init shell wm terminal cpu gpu memory swap disk display battery packages locale load extras theme`; without it the default set is shown, and `--full` always shows everything. Display names in `--full` match xrandr (`DisplayPort-4`, `eDP`).

More: [github.com/nirucon/nirufetch](https://github.com/nirucon/nirufetch).

### NIRUSHARE: share with your own devices

Sends clipboard text, screenshots and images between your own trusted NIRUX devices over Tailscale, or posts them to Discord channels through webhooks you set up yourself. The NIRUX session starts its service (`nirushare serve`). NIRUSHARE is alpha: test it before you rely on it.

Pairing is explicit: being in the same tailnet is not enough.

```sh
nirushare token                          # on device A: show a one-time token
nirushare trust device-a TOKEN           # on device B: trust A
nirushare send --clipboard --to device-a
nirushare send --file picture.png --all  # every trusted device
nirushare devices
nirushare status                         # trusted devices, queue, recent transfers
nirushare inbox
nirushare copy ID
```

Offline devices get the item when they return (retried for up to 7 days). Received images go to `~/Downloads/nirushare/` (your XDG Downloads folder); text goes to the inbox. In the launcher, open the **Share** view (`nirulauncher --share`); in the NIRUSHOT review, press `u` to share a screenshot.

**Discord:** nothing is set up by default. Add named webhooks to `~/.config/nirushare/webhooks.toml` (keep it 0600; anyone with a webhook URL can post to that channel):

```toml
[webhook.friends]
url = "https://discord.com/api/webhooks/<id>/<token>"
```

```sh
nirushare discord list                   # names only, never URLs
nirushare discord check
nirushare send --to discord:friends      # the clipboard: preview, then "Send? [y/N]"
nirushare send --to discord:friends shot.png
nirushare discord undo ID                # delete it again within 5 minutes
```

Nothing is posted without a preview that names the target, and the "Sent to Discord" notification has an **Undo** action for 5 minutes. More: [github.com/nirucon/nirushare](https://github.com/nirucon/nirushare).

## See also

- [01-getting-started.md](01-getting-started.md)
- [07-screenshots-and-recording.md](07-screenshots-and-recording.md)
- [10-sound-notifications-studio.md](10-sound-notifications-studio.md)
- [11-updates.md](11-updates.md)
- [16-commands.md](16-commands.md)
