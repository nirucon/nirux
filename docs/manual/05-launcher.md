# The launcher

NIRU Launcher (`nirulauncher`) is the keyboard entry point to NIRUX: applications, windows, NIRU Actions, files, emoji, web search, clipboard history, colours and every settings view. This chapter covers each view, the keys inside the launcher, the typed shortcuts (`/`, `:`, phrases, arithmetic), the command-line options and the configuration.

## Open the launcher

| Keys | Opens | Command |
|---|---|---|
| `Super+Space` | NIRUPANEL (see below) | `nirulauncher --panel` |
| `Super+P` | Applications | `nirulauncher --apps` |
| `Super+Shift+P` (also `Super+Shift+B`, `Super+Shift+M`) | Unified view: applications, windows, actions and settings | `nirulauncher --actions` |
| `Super+A` | NIRU Actions | `nirulauncher --system-actions` |
| `Super+S` | Web search | `nirulauncher --search` |
| `Super+V` | Clipboard history | `nirulauncher --clipboard` |
| `Super+O` | Find files in the home folder | `nirulauncher --files` |
| `Super+.` | Emoji and symbols | `nirulauncher --emoji` |
| `Super+/` or `Super+F1` | Keybinding cheat sheet | `nirulauncher --keys` |
| `Super+Shift+F1` | The NIRUX manual | `nirulauncher --manual` |
| `Super+W`, `Alt+Tab`, `` Super+` `` | Window switcher | `nirulauncher --windows` |

On Swedish, German and similar layouts `/` is `Shift+7`, so `Super+/` is the workspace 7 key there; use `Super+F1` for the cheat sheet.

The launcher is one process per opening. It has no daemon, no index service and makes no network requests of its own.

## NIRUPANEL

`Super+Space` opens NIRUPANEL, a panel in the middle of the screen; the same key closes it. It shows a retro NIRUPANEL logo with the date, week and time, a search field over your apps with their icons, and modules:

| Module | Shows |
|---|---|
| `apps` | The apps you use most (favourites first) with their icons; typing searches all of them |
| `today` | Date and week, weather now and today's high and low, warnings and VMA, name day, sunrise and sunset, today's events (from NIRUTODAY, when it is installed) |
| `system` | CPU, memory, free disk, temperature, battery and uptime, updated every two seconds while the panel is open; a click opens NIRUSYS when it is installed, otherwise the health report |
| `updates` | The installed NIRUX, a newer release and the system package updates NIRUBAR counted, with **Update…** |
| `media` | What NIRUAMP plays, with previous, play or pause and next, or **Open NIRUAMP** |
| `clipboard` | The newest clipboard entries from NIRUCLIPBOARD; a click or `Enter` copies one back, a click on the title opens the clipboard view |
| `notifications` | What NIRUNOTIFY showed since it started, newest first, and whether do not disturb is on; a click opens the notification centre |
| `computers` | Your computers on Tailscale: online or offline, the system, "this computer", when an offline one was last seen, and whether an online one is reached directly or through a relay (dropped when Tailscale is not installed) |
| `toggles` | Do not disturb, night light, Wi-Fi and Bluetooth |
| `power` | Lock, sleep, log out, restart and shut down; the last three ask once more |
| `keys` | Lets the search find key bindings too |

**Search.** Type to search everything at once. NIRUPANEL is the complete
search of NIRUX: apps, open windows, every setting of NIRUSETTINGS, settings
and actions, `nirux` and `niructl` commands, key bindings, computers,
clipboard entries, notifications, manual topics and files.

- **Top hit**: the best answer of all comes first, right under the search
  field, and `Enter` takes it. It is the same answer the unified view
  (`Super+Shift+P`) puts first and `nirulauncher --find` prints, because the
  launcher, NIRUPANEL and NIRUSETTINGS share one search engine.
- The apps that match stay in the tiles; below them, where the cards and
  computers are, the rest shows in groups: windows, key bindings, settings
  and actions, commands, computers, clipboard, notifications and manual
  topics on the left, files on the right (from two letters on; they fill in
  as they are found).
- **Preview**: three lines at the bottom say more about the result that has
  the focus or the pointer: a setting's current value and help, a file's
  size, age and first lines, a window's program, a computer's address and
  system, a notification's text, a manual topic's text. The line under the
  panel says what `Enter` and the other keys do on it.

Words match in any order, without regard to case or accents; a typo is still
found from three letters. `Up` and `Down` move through a group and on to the
next, `Left` and `Right` cross to the other column, a click works too.
`Enter` opens what has the focus:

| Result | `Enter` | Also |
|---|---|---|
| App | Starts it | |
| Window | Switches to it | |
| Setting | Opens NIRUSETTINGS at that setting (`nirusettings --show ID`) | `Ctrl+C` copies its id |
| Setting or action of the launcher | Opens its view or runs it | |
| Command | Asks once, then runs it in your terminal, which stays open; a command with arguments to fill in is copied instead | `Ctrl+C` copies it |
| Key binding | Runs it, as if the key were pressed | |
| Computer | `ssh NAME` in your terminal | see below |
| Clipboard entry | Copies it back to the clipboard | |
| Notification | Opens the notification centre | |
| Manual topic | Opens the chapter at that heading | |
| File | Opens it | `Shift+Enter` or a middle click opens its folder, `Ctrl+C` or a right click copies its path |

With nothing found, `Enter` hands the search to the launcher. `Esc` clears
the search, then closes the panel. A click on Today opens NIRUTODAY, on
System NIRUSYS or the health report, on Notifications the notification
centre.

Every group is read once, in the background, right after the panel appears,
so the first letter already finds them; results follow each key within a few
milliseconds.

**Computers.** The panel asks the local Tailscale daemon once when it opens;
nothing runs at login and nothing connects in the background. It shows this
computer and the others of the same Tailscale user, online ones first. On a
computer: `Enter` or a click opens `ssh NAME` in your terminal (type the
password there), `Shift+Enter` or a middle click opens `sftp://NAME/` in the
file handler, `Ctrl+C` or a right click copies its Tailscale address and
`Ctrl+Shift+C` its name.

**Key bindings.** A combination such as `super+t` finds its key, and the keys
show beside what they do. `Enter` or a click runs one, as if the key were
pressed; ending the session, sleeping, or closing or killing a window asks
once more. `Super+/` lists every key.

Long text wraps onto a second or third line and ends in "…" only when that
is not enough.

Choose the modules and their order, and the rows of apps (1 to 4):

```toml
# ~/.config/nirulauncher/config.toml
[panel]
modules = ["apps", "today", "system", "updates", "media", "clipboard", "notifications", "computers", "toggles", "power", "keys"]
search = ["apps", "windows", "keys", "settings", "commands", "computers",
          "clipboard", "notifications", "manual", "files"]   # what the search finds; [] finds apps only
app_rows = 2

[panel.computers]
hosts = []     # names in the order to show them; empty: this computer and your others
hide = []      # names never shown
rows = 2       # rows of computers, 1 to 4
```

A `modules` list you wrote yourself keeps exactly its modules: add
`clipboard`, `notifications`, `computers` and `keys` to it to get them. The
same holds for a `search` list: add `windows`, `commands`, `clipboard` and
`notifications` to find those. NIRUSETTINGS has both lists under System ›
NIRUPANEL.

Everything the panel shows is read on this computer; slow sources are read in the background, so it opens at once. App icons come from the icon themes (PNG and SVG), drawn once and kept in `~/.cache/nirulauncher/icons/`; an app without one gets a letter tile. The launcher itself is unchanged.

## Keys inside the launcher

| Keys | Action |
|---|---|
| Type | Filter the rows |
| `Up` / `Down`, `Tab` / `Shift+Tab` | Move the selection |
| `PageUp` / `PageDown` | Page |
| `Home` / `End` | First / last row |
| Mouse wheel, click | Scroll, activate a row |
| `Enter` | Open or run the selected row |
| `F1`, or `?` while the search field is empty | Show the keys of the open view |
| `Escape` | Close the top layer: the keys, a prompt, then the launcher |
| `Ctrl+Q`, `Ctrl+W` | Quit |
| `Ctrl+F` | Back to the search field (it is always active) |
| `Backspace`, `Ctrl+Backspace` | Delete a character, a word |
| `Ctrl+P` | Pin or unpin the row as a favourite |
| `Ctrl+S` | Save an application or command row as a NIRU Action |

These are the keys every NIRUX app shares. `/` stays text here, because it starts a file search, and in the quick note, the OpenCode prompt and web search `?` is always text. NIRUPANEL, the overview and window hints also quit on `Ctrl+Q` and `Ctrl+W`.

Dead keys compose (`´` then `e` gives `é`), AltGr levels follow the XKB layout, and Swedish letters work. Every view paints at once: rows that need a provider show "…" until they arrive, and `Enter` pressed before that acts on the best match so far.

## Start an application

Press `Super+P` and type part of the name. Matching:

- takes several words in any order;
- reads the `.desktop` `Keywords`, `GenericName` and `Comment` (a row found by a keyword shows that word dimmed);
- ignores diacritics (`e` finds `é`, `a` finds `å` and `ä`) but ranks exact text first;
- adds a conservative fuzzy match after exact, prefix and word matches.

Favourites come first. Among equally good matches, rows launched often and recently come first (history in `~/.local/state/nirulauncher/usage.tsv`, last 500 launches). With an empty field, up to five recent rows (marked ↺) follow the favourites.

`Exec` lines are run as argument lists, never through a shell. Applications with `Terminal=true` start in the configured `terminal`.

When nothing matches, the launcher says so; press `Tab` to send the same text to web search.

## Use the unified view

`Super+Shift+P` shows applications, open windows, NIRU Actions and settings in one list. Type to search across all of them. The typed prefixes below also work here (and in `Super+P` and `Super+A`).

| You type | You get |
|---|---|
| `firefox` | Applications, windows and actions that match |
| `/ faktura` | Files in the home folder (see below) |
| `:heart` | The best eight emoji and symbols |
| `2+2*3` | A calculator row |
| `lock`, `fokusläge` | Intent rows (see below) |

On Swedish layouts type `/` as `Shift+7`.

## Switch windows

`Super+W`, `Alt+Tab` or `` Super+` `` opens the window switcher. Type to filter the open windows, then `Enter` switches to the selected one.

## Jump to a window

`Ctrl+Alt+W` puts a short label on every visible window on every screen. Type a label and that window gets the focus, and the pointer moves there. `Escape`, a click or a key that matches no label closes the labels.

Labels are letters, home row first (`a`, `s`, `d`, …), or numbers:

```toml
# ~/.config/nirulauncher/config.toml
[hints]
style = "letters"        # or "numbers"
```

With more windows than one character can name, every label gets two characters, so a window is chosen the moment its label is complete. From a terminal: `nirulauncher --hints`.

## Quick note

`Super+Shift+N` opens one line. Type the note and press `Enter`: it is added to the inbox, a Markdown file that NIRUNOTE (or any editor) opens, as `- 2026-11-12 09:41 your note`.

Below the line, the rows choose where the note also goes. The first row keeps it local. When NIRUSHARE is installed, there is a row for each Discord webhook and each trusted device. Pick one with `↑` and `↓` before `Enter`.

```toml
# ~/.config/nirulauncher/config.toml
[note]
file = "~/Notes/inbox.md"
```

From a terminal: `nirulauncher --note`.

## NIRU Actions

`Super+A` opens the NIRU Actions catalogue: practical system actions grouped as System, Display, Power, Appearance, Wallpaper, Wi-Fi, Workspaces, Windows and NIRUX Settings. The same entries are in the unified view.

It includes, among others:

- output volume and mute, input sources, microphone mute and gain, a five-second microphone test, active audio streams;
- Bluetooth device actions;
- display profiles (preview, keep, revert), arrange side by side, a "turn this screen" entry for each rotation, and NIRU Display when installed;
- power profiles, layouts with their shortcuts, theme selection and a compositor toggle;
- **Layouts**, which opens NIRULAYOUT, the layout picker with live diagrams (see [Pick a layout with NIRULAYOUT](02-windows-and-layouts.md#pick-a-layout-with-nirulayout));
- **Modes**, which opens the Modes view (see [Modes](#modes));
- **Remote**, which opens the Remote view (see [Remote](#remote));
- NIRU Wallpaper, and the optional colour wallpaper packs when NIRUX is installed;
- settings history: undo the last settings change, the history list, what differs from the defaults, and resetting the bar;
- focus and presentation work modes with a timer, workspace recipes;
- storage review (read-only), off-screen window recovery, recent tasks, diagnostics, installed/running status;
- **Studio mode** and **Window swallowing** with their current state;
- confirmed session actions (log out, reboot, shut down, update and restart, update and shut down).

The list is alphabetical with up to five pinned favourites first. Informational actions that run in a terminal (storage review, task history, diagnostics) keep the terminal open until you press `Enter`.

When `opencode` is installed, **Ask OpenCode…** hands a prompt to OpenCode in a terminal through `niructl agent`. It never auto-approves, never installs OpenCode and keeps OpenCode's own permissions. `nirulauncher --agent` (also the bar's `agent` module) is the short form: type one prompt, `Enter` opens a centred floating terminal.

More on actions, tasks and OpenCode: [docs/ACTIONS.md](https://github.com/nirucon/nirux/blob/main/docs/ACTIONS.md).

### Save your own actions

Select an application or command row and press `Ctrl+S`, or save an argument list from a terminal:

```sh
niructl action save "Night desk" -- niructl nightlight on
niructl action list
niructl action run "Night desk"
niructl action pin "Night desk"
niructl action rename "Night desk" "Evening"
niructl action delete "Evening"
```

Saved actions live in `~/.config/niruwm/actions.toml`, run without a shell, and appear under **Saved actions** in `Super+A` and `Super+Shift+P` and in normal search. An existing name gets a numeric suffix instead of being overwritten.

## Type a phrase (intents)

Type an exact phrase in `Super+P`, `Super+Shift+P` or `Super+A` and up to three **Intent** rows appear above the normal results. Case, extra spaces and punctuation are ignored. A phrase never becomes a shell command.

| Action | English | Swedish |
|---|---|---|
| Lock | `lock`, `lock screen` | `lås`, `lås skärmen` |
| Log out | `logout` | `logga ut` |
| Reboot | `reboot` | `starta om` |
| Shut down | `shutdown` | `stäng av` |
| Focus mode | `focus mode` | `fokusläge` |
| Presentation mode | `presentation mode` | `mötesläge` |
| Stop context | `stop context` | `avsluta läge` |
| Do Not Disturb | `dnd`, `do not disturb` | `stör ej` |
| Keep awake | `keep awake` | `håll vaken` |
| Volume up / down | `volume up`, `volume down` | `höj volymen`, `sänk volymen` |
| Mute output | `mute` | `ljud av` |
| Mute microphone | `mic mute` | `mikrofon av` |
| Brightness up / down | `brightness up`, `brightness down` | `ljusare`, `mörkare` |
| Night light | `night light` | `nattljus` |
| Compositor | `compositor` | |
| Studio mode | `studio mode`, `daw mode`, `recording mode` | `studioläge`, `inspelningsläge` |
| Window swallowing | `window swallowing`, `swallow` | `fönstersväljning`, `svälj fönster` |
| Restore windows | `bring off-screen windows back` | `hämta tillbaka fönster` |
| Wi-Fi on / off | `wifi on`, `wifi off` | `slå på wifi`, `stäng av wifi` |

Wi-Fi on/off needs NetworkManager (`nmcli`); without it the row says it is unavailable.

## Calculate

Type an arithmetic expression such as `2+2*3`, `(1920/1080)` or `15% of 240`. A `= result` row appears first; `Enter` copies the result (needs `xclip`). Only numbers, `+ - * / ^`, parentheses and percentages are evaluated.

## Find files

Press `Super+O`, or type `/` and a name in `Super+P`, `Super+Shift+P` or `Super+A` (`/ faktura`, `/kvitto 2024`).

- Each row shows the NIRUX icon for its kind (folder, PDF, document, picture, music, code and so on) in the theme's colours, the same icons as in NIRUFM.
- An empty field (or a lone `/`) lists recently used files from `~/.local/share/recently-used.xbel`, newest first, marked ↺.
- Words match in any order, in the file name or its folders, ignoring case and diacritics (`faktura aao` finds `faktura-åäö.pdf`).
- Hidden files and folders are skipped, and so are `.cache`, the trash, `.git`, `node_modules`, `target`, `__pycache__`, `.venv` and similar.

| Keys | Action |
|---|---|
| `Enter` | Open with `xdg-open` |
| `Ctrl+Enter` | Open the containing folder |
| `Shift+Enter` or `Ctrl+C` | Copy the path |

The search uses `plocate` (or mlocate's `locate`) when its database covers your home folder, then `fd`/`fdfind`, then a bounded built-in walk. It stops after 1.5 seconds and shows what it found; the footer names the backend and the time. A `locate` database only knows files from its last `updatedb` run. For scripts: `nirulauncher --list-files WORDS`.

## Insert emoji and symbols

Press `Super+.`, or type `:` and a name in the other views (`:heart`, `:tummen`). About 1 900 emoji and 85 text symbols (©, ®, ™, arrows, °, ±, ×, currency, typographic quotes, no-break space) with English and Swedish names. Recently used ones come first.

| Keys | Action |
|---|---|
| `Enter` | Paste into the window you were typing in, then restore your clipboard |
| `Shift+Enter` | Copy only |
| `Tab` / `Shift+Tab` | Cycle the skin tone (remembered) |

Terminals get `Ctrl+Shift+V` (xterm-like ones `Shift+Insert`). If nothing accepts the paste, the emoji stays on the clipboard. Colour emoji need Noto Color Emoji.

## Search the web

Press `Super+S` (or `nirulauncher --search "phrase"`). Every enabled engine is listed at once; type a phrase and each row becomes a ready search. `Up`/`Down` or `Tab` picks the engine, `Enter` opens it in the browser. A typed `http://` or `https://` address becomes **Open address**.

An alias and a space searches one engine directly: `gh niruwm`, `aw pipewire`, `yt darkthrone`.

| Alias | Engine | Alias | Engine |
|---|---|---|---|
| `ddg` | DuckDuckGo | `crate` | crates.io |
| `brave` | Brave Search | `docs` | docs.rs |
| `g` | Google | `gpt` | ChatGPT |
| `w` | Wikipedia (English) | `gem` | Gemini |
| `wsv` | Wikipedia (Swedish) | `grok` | Grok |
| `yt` | YouTube | `cop` | Microsoft Copilot |
| `gh` | GitHub | `disc` | Discogs |
| `aw` | ArchWiki | `mb` | MusicBrainz |
| | | `ma` | Metal Archives |

The AI engines open their web app with your phrase in the prompt; they may need a signed-in account and may not send it automatically. The browser is `browser` in the launcher config, else NIRUWM's `browser`, else `$BROWSER`, else `xdg-open`. `nirulauncher --list-search` prints every engine.

## Use clipboard history

Press `Super+V`. The list shows recent text clipboard entries from `~/.local/state/niru/clipboard.json` (kept locally, at most 200 entries, obvious secrets filtered, never uploaded). Type to filter; `Enter` copies the entry back to the clipboard, then paste it as usual.

## Pick and reuse colours

`nirulauncher --colors` (or **Colors** in NIRU Actions) lists the last ten colours picked with `nirushot pick` (`Super+Ctrl+C`), newest first, with a swatch. `Enter` copies the hex value. **Pick color** starts the picker. See [07-screenshots-and-recording.md](07-screenshots-and-recording.md).

## Modes

*(NIRULAUNCHER 0.31.0 and NIRUWM 0.47, NIRUX 0.15.24)*

The Modes view lists the desktop's modes from `niructl mode list --json`: Default, Meeting, Focus, Strict focus, Studio, Evening, Present and Game, then your own modes under **Your modes**, each with its Nirufont icon (Solid for the active one), name and a line about what it does. Open it with `nirulauncher --modes`, the **Modes** row of NIRU Actions (`Super+A`, type `modes`), the More… row of the bar's mode menu, or the **Modes** row of NIRUX Settings. The modes themselves are described in [Desktop modes](10-sound-notifications-studio.md#desktop-modes).

- The mode that is on comes first, under **Active now**, marked **On** (Default when no mode is on). The others follow under **Modes**.
- `Enter` on a mode turns it on (`niructl mode set NAME`). `Enter` on the mode that is on, or on Default, goes back to this computer's default (`niructl mode default`).
- A mode that can run for a while has a timer row under **Timers**. Focus and Strict focus offer 25 minutes first; a mode's own `minutes` wins. `Enter` on the row steps through no timer, 25, 50 and 90 minutes; the next time you turn that mode on from the view it gets `--minutes N`. The choice lasts while the launcher is open.
- **Save current as this computer's default** asks for a second `Enter`, then runs `niructl mode baseline save`: what you have now becomes what Default puts back.
- The list is read when the view opens and again after each change; nothing polls.

The main search knows the modes too: typing `meeting`, `focus`, `strict` or `evening` offers **Meeting mode**, **Focus mode** (25 min), **Strict focus** (25 min) or **Evening mode**, and `default mode` goes back to default.

NIRUWM decides between modes, so two never fight over Do Not Disturb or the power profile: Studio turns on by itself while REAPER runs and wins over a mode you chose. With an older NIRUWM the view says that modes are not available and suggests `nirux update`. Studio mode itself is described in [Sound, notifications and studio mode](10-sound-notifications-studio.md).

## Remote

*(NIRULAUNCHER 0.29.0 and later, with NIRUREMOTE 0.3)*

The Remote view connects to another computer through NIRUREMOTE. Open it with `nirulauncher --remote`, the **Remote** row of NIRU Actions (`Super+A`, type `remote`), or **Remote desktop…** at the top of the Tailscale view (`nirulauncher --tailscale`). Without NIRUREMOTE it shows one row that says how to install it (`nirux extras install niruremote`).

- **Saved connections** come first, grouped by their group (**Saved**, **Saved · Work**, ...), each with its target, kind and, for a NIRUX computer on the tailnet, its state.
- **Tailnet** lists the other computers with the state NIRUREMOTE reports, ready ones first: **ready**, **locked** (you see its lock screen; nothing is unlocked for you), **RDP**, **VNC**, **no session** (nobody logged in; an own desktop still works), **update needed**, **not installed**, **SSH denied**, **Wayland, unsupported** and **offline** (with when it was last seen). It also shows what each offers: **my screen**, **own desktop**, RDP, VNC or SSH.
- The list of the last open shows at once. NIRUREMOTE's lists replace it, and the tailnet is checked again in the background (the footer says *Checking the machines…*). `Ctrl+R` or **Check the machines again** checks again. Type to filter.

Keys:

| Key | Does |
|---|---|
| `Enter` | Connect with the row's default kind: a saved connection as saved; a ready or locked computer shows its screen; a computer without a session gets an own desktop; RDP and VNC computers connect over RDP or VNC. A row with nothing to connect to (offline, update needed) opens its choices instead |
| `Ctrl+Enter`, `Shift+Enter`, `Right` | The row's choices: **my screen**, each **monitor** or **all monitors**, **own desktop**, RDP, VNC, SSH, **Edit…**, **Remove**, **Save as a connection…** and **Copy the address**. `Esc` goes back |
| `Ctrl+R` | Check the machines again |

**My screen** shows the desktop as it is on that computer. **Own desktop** starts a separate desktop there in the size of your window; it keeps running when you close the window, and connecting again returns to it.

**Add connection…** (and **Edit…**, **Save as a connection…**) is a short form in the search line: name, group, target (a host name, `user@host` or an address), protocol (`Tab` cycles NIRUX, RDP, VNC and SSH), kind (`Tab`: screen or desktop), user and password, as the protocol needs them. `Enter` goes to the next field, `Esc` cancels. The password is shown as `*`, kept in memory only and handed to NIRUREMOTE on standard input, which keeps it in your login keyring (unlocked when you log in, so connecting never asks). An empty password when you edit keeps the saved one. **Remove** asks for a second `Enter`.

The launcher only shows and starts things: NIRUREMOTE does the connecting (over Tailscale and SSH; nothing listens on a port), and the computer you connect to shows a notification when a session starts and ends. See [NIRUREMOTE: remote desktop](12-extras.md#niruremote-remote-desktop).

## Settings views

Each settings view is a front end over the same `niructl`, `nirux` and system providers the rest of NIRUX uses. A missing or too old provider shows "unavailable" instead of pretending.

| Option | View |
|---|---|
| `--quick` | Quick Settings (see [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)) |
| `--settings` | NIRUX Settings: Appearance and themes, Wallpaper, Displays, Audio, Keybindings, Input devices, Idle and lock timing, Bar, Screensaver, Demos, Modes, Wi-Fi |
| `--wifi` | Wi-Fi: radio, connected network, saved and scanned networks. `Enter` connects or disconnects, `Ctrl+R` rescans. Passwords are typed into the launcher and never put in a command line or log |
| `--wired` | Wired Ethernet: link, address, speed; connect or disconnect one interface (NetworkManager), read-only otherwise |
| `--bluetooth` | Bluetooth devices and power |
| `--tailscale` | Tailscale peers, with **Remote desktop…** first when NIRUREMOTE is installed |
| `--displays` | Display profiles with preview, keep and revert, rotation |
| `--power` | Power profiles |
| `--themes` | Theme list; `Enter` applies |
| `--sound` | Outputs, inputs, streams, event sounds and per-app notification sounds; **Open NIRUIO** for every device, program and camera and the sound doctor |
| `--microphone` | Input source, mute, gain and a microphone test |
| `--timing` | Idle, lock and display-off minutes; `Enter` on a value lets you type new minutes |
| `--input` | Keyboard layout and repeat, pointer settings, reset |
| `--bar` | The bar's modules, on the bar first and in their order, then the rest. `Enter` turns a module on or off, `Alt+Up` and `Alt+Down` move it. Rows below switch position, icons, window title, date, time, tray and panels, and put the NIRUX default list back. See [Arranging the bar](04-bar-and-quick-settings.md#arranging-the-bar) |
| `--screensaver` | The screensaver's scenes, the chosen one first with a Preview row; `Enter` chooses another. Rows below choose what shuffle may pick and step through the clock layout, clock panel, track line, seconds per photo and reduced motion. See [Choose a scene](06-lock-and-screensaver.md#choose-a-scene) |
| `--modes` | The desktop's modes; `Enter` turns one on or goes back to default, timer rows set minutes, and the current settings can be saved as this computer's default. See [Modes](#modes) |
| `--demos` | The NIRUX demos with their length; `Enter` plays one (also `demos` in the launcher; `demo` plays the first). See [The NIRUX demo and music](06-lock-and-screensaver.md#the-nirux-demo-and-music) |
| `--keys` | Keybinding cheat sheet |
| `--clip` | NIRUCLIP capture profiles, camera check and preview, export, share, recovery |
| `--share`, `--share-pair` | NIRUSHARE devices, LocalSend devices and receiving on/off, inbox, pairing and Discord webhooks. See [Send to phones: LocalSend](01-getting-started.md#send-to-phones-localsend) |
| `--health` | Installed/running, session, audio, network, display and capture status |

Wi-Fi works through NetworkManager or standalone `wpa_supplicant`; iwd and ConnMan are detected but not controlled.

### Keybinding cheat sheet

`Super+/` or `Super+F1` lists every key in effect: NIRUWM's defaults, your own `[[keys]]` (with their `description`) and keys other programs register. It is grouped in NIRUWM's order: **Binding modes** (the key that enters a mode, such as `Super+Alt+R` for resize, and each mode's own keys, shown as `Resize mode: H`) come right after Floating windows, before the apps' own groups (NIRULAUNCHER 0.26.1). A mode's own keys are shown, not run: they only work inside the mode.

| Keys | Action |
|---|---|
| Type words (`scratchpad`) or a key (`super+t`, `ctrl alt space`) | Search |
| Type `conflict` | List keys claimed twice |
| `Enter` | Run the selected binding, as if the key were pressed |
| `Ctrl+R`, then a key combination | Tell what that key does, or that it is free |

## Read this manual

*(nirulauncher 0.10.0 and later)*

Press `Super+A` and type `manual` (or `help`, `hjälp`), or run:

```sh
nirulauncher --manual
```

The view lists the chapters and headings of the installed manual and searches across headings and text. `Enter` opens the chapter at that heading through `nirux manual TOPIC`.

## Command-line options

`nirulauncher` with no option opens application search. Interactive views:

```text
--apps [--query TEXT]  --actions  --system-actions  --windows  --overview  --search [PHRASE]
--quick  --clipboard  --keys  --emoji  --colors  --files  --settings
--themes  --displays  --power  --timing  --input
--wifi  --wired  --bluetooth  --tailscale  --sound  --microphone
--clip  --share  --share-pair  --health  --agent  --note  --hints  --demos  --modes
--remote
--dmenu [OPTIONS]
```

`--overview` is the workspace overview on `Super+E` (see [Workspaces](03-workspaces-monitors-scratchpads.md)); until NIRULAUNCHER 0.14.0 it was another name for `--windows`.

Non-interactive helpers for scripts:

| Option | Prints |
|---|---|
| `--list` | Installed applications (name and desktop ID) |
| `--list-actions` | The action catalogue |
| `--list-search` | Web engines: ids, labels, templates and hosts |
| `--list-files [QUERY]` | File search results (kind, tab, path) |
| `--wifi-status`, `--wifi-scan` | Wi-Fi state, with or without a fresh scan |
| `--wired-status` | Wired interfaces |
| `--check-config` | Validates `~/.config/nirulauncher/config.toml` |
| `--version` | The version |
| `--apps --query TEXT --launch-best` | Starts the app TEXT clearly names and prints `launched<TAB>Name`; otherwise opens Apps with TEXT typed and prints `shown` |
| `--note --stdin` | Saves standard input as a quick note in the inbox, without a window; prints the inbox path |

## Use the launcher in scripts (dmenu mode)

`nirulauncher --dmenu` (also installed as `nirudmenu` by a standalone install) replaces `dmenu` and `rofi -dmenu` in scripts. It reads lines from standard input, shows them in the launcher's window and prints the chosen line. Escape exits with status 1, so a script can stop there:

```sh
choice=$(printf 'Lock\nLog out\nReboot\n' | nirulauncher --dmenu -p 'Session:') || exit
pass=$(nirulauncher --dmenu --password -p 'Password:' < /dev/null)
files=$(ls | nirulauncher --dmenu --multi)
```

Matching is the launcher's: every word must match, closer matches come first and accents are folded; lines that match equally well keep their input order. The window opens at once and long input (100 000 lines) arrives while you type.

| Keys | Action |
|---|---|
| `Enter` | Print the selected line, or the typed text when nothing matches |
| `Shift+Enter` | Print the typed text |
| `Ctrl+Enter` | Print the line and stay open (with `--multi`: mark it) |
| `Ctrl+Space`, `Ctrl+A` | With `--multi`: mark the line, mark every shown line |
| `F1`, `?` | Show the keys |
| `Escape`, `Ctrl+C`, `Ctrl+Q`, `Ctrl+W` | Cancel (status 1) |

| Option | Meaning |
|---|---|
| `-p TEXT` | Prompt |
| `-l N` | Rows in the list |
| `-i`, `--case-sensitive` | Case-insensitive (the default), case-sensitive |
| `--multi` (`-multi-select`) | Mark several lines and print them all |
| `--password` | Hide the typed text and print it |
| `--index`, `--format FMT` | Print the index; rofi's `-format` (`s`, `i`, `d`, `q`, `f`, `F`) |
| `-m N` or `-m NAME` | Monitor by number (0 is the primary) or RandR name; otherwise the one with the pointer |
| `-b` | At the bottom of the monitor |
| `--selected-row N`, `--select TEXT` | Preselect a line |
| `--filter TEXT` | Start with text typed |
| `--mesg TEXT` | A message in the footer |
| `--no-custom` | Only lines from the list |
| `--auto-select` | Choose the only remaining line by itself |
| `--sep C` | Line separator (`\0` for NUL) |

Options work with one dash or two. dmenu's and rofi's colour, font and theme options are accepted and ignored: the look is the NIRUX theme. dmenu's one-line horizontal bar, `-w` embedding and rofi's other modes are not supported. `nirulauncher --dmenu --help` lists everything; the NIRULAUNCHER README has the full compatibility table. NIRULOCK closes an open menu before it locks.

## Configure the launcher

Settings live in `~/.config/nirulauncher/config.toml`; every key is optional. Colours and font come from the NIRUX theme in `~/.config/niruwm/config.toml`.

| Key | Default | Meaning |
|---|---|---|
| `width` | `640` | Window width in pixels, clamped to the monitor |
| `max_rows` | `12` | Visible result rows |
| `row_height` | `26` | Row height in pixels |
| `padding` | `12` | Inner padding in pixels |
| `font_size` | `15.0` | Font size; `font_path` picks a font file |
| `terminal` | `["kitty"]` | For `Terminal=true` applications |
| `browser` | unset | Web search browser (falls back as described above) |
| `favorites` | `[]` | Desktop-file IDs or action names pinned on top |
| `rank_by_usage` | `true` | Order equal matches by launch history; show recent rows |

```toml
favorites = ["firefox.desktop", "Lock screen"]

[search]
default = "duckduckgo"
order = ["duckduckgo", "github", "archwiki", "wikipedia"]
aliases = { gh = "github", aw = "archwiki", yt = "youtube" }

[[search.sources]]          # add an engine, or replace a built-in by id
id = "searx"
label = "SearXNG (home)"
url = "https://searx.example/search?q={query}"
alias = "sx"

[[search.sources]]          # turn a built-in off
id = "grok"
enabled = false

[files]
enabled = true              # false hides file search and the / prefix
roots = ["~"]
backend = "auto"            # auto, plocate, locate, fd, builtin
max_results = 50
show_hidden = false
# locate_db = "~/.cache/files.db"
# exclude = [".cache", ".local/share/Trash", ".git", "node_modules", "target"]
```

`{query}` is replaced by the percent-encoded phrase; only `http` and `https` addresses are opened. `exclude` replaces the built-in list. Favourites pinned with `Ctrl+P` (at most five) are stored in `~/.local/state/nirulauncher/favorites.tsv`.

On HiDPI screens the launcher reads `Xft.dpi` and scales itself. Set `NIRU_UI_SCALE` (0.75 to 2.5, `1` disables) to override.

## Files

| Path | Purpose |
|---|---|
| `~/.config/nirulauncher/config.toml` | Launcher settings |
| `~/.local/state/nirulauncher/usage.tsv` | Launch history |
| `~/.local/state/nirulauncher/favorites.tsv` | Favourites pinned with `Ctrl+P` |
| `~/.local/state/nirulauncher/emoji-recent.txt`, `emoji-tone` | Recent emoji and skin tone |
| `~/.local/state/niru/clipboard.json` | Clipboard history |
| `~/.local/state/nirushot/colors.json` | Picked colours |
| `~/.config/niruwm/actions.toml` | Saved NIRU Actions |

## See also

- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [07-screenshots-and-recording.md](07-screenshots-and-recording.md)
- [08-themes-and-wallpapers.md](08-themes-and-wallpapers.md)
- [09-displays.md](09-displays.md)
- [10-sound-notifications-studio.md](10-sound-notifications-studio.md)
- [15-key-bindings.md](15-key-bindings.md)
- [16-commands.md](16-commands.md)
