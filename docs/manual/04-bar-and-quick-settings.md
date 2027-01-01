# The bar and Quick Settings

NIRUBAR is the status bar: one bar per monitor with workspace cells, status modules, click panels, a system tray and an entry to Quick Settings. This chapter covers every module and its menu, the mouse conventions, sliders, contextual modules, history graphs, the quiet and strict bars of the desktop modes, the calendar, weather, transparency and the `niructl bar` commands.

## How the bar works

NIRUWM starts NIRUBAR at login: one process that draws a bar on every monitor and follows monitors as they are plugged in, removed or rearranged, without restarting. Mirrored screens share one bar, and a wide screen split with `xrandr --setmonitor` gets two. Each bar has its own workspace cells (the ten workspaces of that monitor) and its own clock. The bar reads its settings from the `[bar]` table of the shared file `~/.config/niruwm/config.toml`; colours and font come from the active NIRUX theme.

The mouse works the same way in every module:

| Mouse | Effect |
|---|---|
| Left click | Opens the module's panel: what it shows, and under it what you can do. Opening it never changes anything. |
| Right click | The module's quick action (play/pause, mute, power, next profile, stop). |
| Scroll | Change a value (volume, microphone gain, previous/next track). Over the workspaces: the next or previous workspace. |
| Middle click | Opens the keyboard-first control view where one exists; on a tray icon, the icon's secondary action. |

**Every panel has the same shape** (NIRUBAR 0.44, NIRUX 0.15.24): the state at the top, then quick choices with the current one marked (a Solid icon, or a filled dot without Nirufont), then the devices or items under a header, and at the bottom **More…**, which opens the launcher's view for the same thing. Thin rules separate the sections. Click a row, or choose with `Up`/`Down` and press `Enter` (the chosen row gets a bar in the accent colour). A row that changes a state shows the panel again with the new state. A row whose tool is missing on this computer is left out. What a menu has to look up (networks, peers, folder sizes) is asked only while its panel is open, in the background, and kept for a while.

| Module | What its panel offers |
|---|---|
| `volume` | A slider; mute or unmute; 25, 50, 75 or 100 %; the output device (speakers, HDMI, headphones); a mixer when `pavucontrol` is installed |
| `microphone` | A slider and a live level meter; mute or unmute; 25, 50, 75 or 100 %; the input device; **Test the microphone** (3 seconds recorded, played back, a verdict in a notice) |
| `brightness` | A slider per screen (external monitors too once [DDC/CI](12-extras.md#ddc-external-monitor-brightness-ddcci) is set up); 10, 25, 50, 75 or 100 %; night light on or off and 4500, 3500 or 2700 K |
| `wifi` | Wi-Fi on or off; the networks nearby with signal, a lock for secured ones and the current one marked. A known network connects at once, an open one too; a new secured one opens the launcher's Wi-Fi view for its password |
| `tailscale` | Connect or disconnect; the exit node (none, or a peer that offers one); **Copy this machine's IP**; every peer, online or when it was last seen |
| `display` | Laptop screen only, external screen only, mirror, extend (side by side), and the saved profiles that fit. A layout is a preview you keep with **Keep** in the notification (the laptop screen alone is kept at once) |
| `dnd` (right click) | 30 minutes, 1 hour, until tomorrow morning (07:00), until turned off, calls and reminders only, off, and Quick Settings |
| `mode` | Every desktop mode with its icon, 25, 50 and 90 minutes under the modes that take minutes, **Default**, and More… to the launcher's Modes view |
| `headset` | Play the sound on the headset or on the speakers |
| `drives` | Open each drive in NIRUFM, or eject it |
| `disk` | The biggest folders in your home, and **Clean up…**, which shows what `nirux clean` can free and asks you to confirm; it then runs in a terminal |
| `recording` | Stop, pause or resume, recover an interrupted recording, open the last recording or its folder |
| `dictation` | Stop, cancel or start; copy the last text; the history |
| `vault` | The last sync and the projects that need a look, Choose a version for a conflict, Sync now, Pause or Resume, and NIRUVAULT |
| `awake` | Who keeps the screen awake and why (a program's request such as a Helium video wake lock, studio mode, presenting, keep awake); **Ignore** one program's request until it ends it, **Turn keep awake off**, **Turn studio mode off** |
| `xruns` | The xrun count, the audio driver's buffer and advice, and **Dismiss** (`niructl studio xruns dismiss`) |
| `buffer` | Studio mode's buffer: its size, who decides it, the record and play sizes and the xrun count; **Switch to the play size** or **record size**, **Give it back to studio mode** |
| `clock` | The calendar, a quick note or reminder, and a 5, 10 or 25 minute timer (or Stop while one runs). In strict focus: **End strict focus** |
| `weather` | The forecast, and the places from `[weather] places` to choose between |
| `niruxupdate` | What is new (the release notes' highlights), **Update now** (in a terminal), **Update tonight** (turns the nightly update on when it is off), **Update and shut down** |
| `restart` | **Restart them now** and **What's new…** |
| `media` | Play or pause, next, previous |
| `bluetooth` | Turn Bluetooth on or off; connect or disconnect each paired device; pair a new device |
| `timer` | Start 5, 15, 25, 45 or 60 minutes; pause or resume; a minute or five more or less; reset. Typed digits and `Enter` start that many minutes |
| `powerprofile` | Each profile, or Automatic (follow the charger) |
| `battery` | A graph of the charge (1, 6 or 24 hours), charge cycles, and the power profile selector |
| `powerhog` | Hidden normally. On battery, a red CPU icon (no name) once one program has averaged at least 80 % of one CPU core or 2000 wake-ups a second over two minutes (NIRUBAR 0.47) | The costliest programs with their CPU share and wake-ups a second, the thresholds, **System monitor…** and **Power profile…**. Nothing is ever closed for you | |
| `network` | Traffic graphs, today's totals per interface (Tailscale on its own line) |
| `pulse`, `uptime` | CPU with temperature, or memory with swap, as graphs; a system monitor (`btop`, `htop` or `top`) in a terminal |
| `updates` | Check now; upgrade the system in a terminal; update NIRUX in a terminal |
| `notifications` | The notification centre; clear all; Do Not Disturb on or off |

Volume steps from the wheel stop at 100 % and unmute on the way up, and quick wheel turns are added up rather than lost.

Only one panel is open at a time. `Escape`, a click elsewhere or a second click on the same module closes it. Quick-glance panels (volume, microphone, network, battery, Bluetooth, media, power profile, brightness, updates, uptime, display and the rest) also close by themselves after `popup_timeout_seconds` (default 6); a panel with actions waits at least 10 seconds, counted from the last move of the pointer in it. Panels you read stay open until you close them: the calendar (clock), weather, tasks, pulse and notifications. See [Panel timeouts](#panel-timeouts). A panel without actions says in its footer whether it is informational or has controls; press `Enter` or click the footer to open the control view (usually a NIRU Launcher view).

A few modules skip the panel and act on a left click: `agent`, `share`, `nirusec`, `dnd` (toggles Do Not Disturb; a right click opens its panel) and `quicksettings` (one click opens Quick Settings).

When the bar is too narrow, low-priority modules collapse into a clickable `+N`; click it to see the hidden modules.

### Bluetooth devices

Click the Bluetooth mark (`bluetooth` module) to turn Bluetooth on or off and to connect or disconnect the devices this computer has paired. **Pair a new device…** opens the launcher's search (`nirulauncher --bluetooth-pair`): put the device in pairing mode (often by holding its power or Bluetooth button), wait ten seconds, then pick it and press `Enter`. NIRUX pairs it, trusts it so it reconnects by itself, and connects it; a notice says how it went. Each computer pairs its own devices. The Bluetooth view in the launcher and Quick Settings also lists **Forget** for each paired device. From a terminal: `niructl bluetooth scan`, `niructl bluetooth pair MAC`, `niructl bluetooth forget MAC`.

The `headset` module shows the battery of connected headphones, mice and keyboards and warns once at 15 %.

### Sliders

The volume, microphone and brightness panels have sliders. Click or drag on the track, scroll over it (2 % a step), or focus a slider with `Up` and `Down` and move it with `Left` and `Right` (5 % a step). While you drag, the value goes out a few times a second, and the last value always goes out when you let go; only the slider's row is drawn again. Volume uses `wpctl set-volume`, the microphone `niructl audio mic-level set`, brightness `niructl brightness set N --display NAME`: one slider per screen from `niructl brightness list --json` (the built-in panel, and external monitors once [DDC/CI](12-extras.md#ddc-external-monitor-brightness-ddcci) is set up).

While the microphone panel is open, a level meter shows what the microphone hears, from a small `pw-record` stream. It stops when the panel closes and does not count for the privacy dot.

### Contextual modules

Some modules matter only now and then: `headset` (while a Bluetooth device reports its battery), `drives` (while a USB stick or SD card is plugged in), `recording` (while NIRUCLIP records or needs attention), `dictation` (while NIRUDICTATE listens or transcribes) and `media` (while something plays). They show only while they are relevant and leave a moment after (media 20 seconds after a pause, so a short pause does not move the bar); the other modules keep their places. Set one to `false` to keep it on the bar all the time, with an idle icon:

```toml
[bar.contextual]
headset = true
drives = true
recording = true
dictation = true
media = false      # always show the media module
```

### History graphs

The bar keeps one sample a minute of CPU use, CPU temperature, memory, swap, network traffic and battery charge, read from /proc and /sys in its own loop (no extra process). The panels draw them as graphs with min, max and now: CPU and temperature in `pulse`, memory and swap in `uptime`, download and upload in `network`, the charge (and charge cycles) in `battery`. Click the range, or press `Left` and `Right`, for 1, 6 or 24 hours. The network panel also has today's totals per interface; Tailscale is listed on its own line and not counted, because its traffic also passes the real interface, and virtual interfaces (docker, veth, bridges, VPN tunnels) are left out.

The samples are kept in `~/.local/state/nirubar/history` (written every 15 minutes and when the bar exits), so a restart keeps them.

```toml
[bar.history]
enabled = true     # false: no samples and no graphs
keep_hours = 24    # at most 24
```

### Quiet and strict bars

A [desktop mode](10-sound-notifications-studio.md#desktop-modes) decides how much bar you see (its `bar` value):

- **full**: the whole bar, as in the default mode.
- **quiet** (focus): the modules in `quiet_hide` are hidden. The default keeps what you need while working (workspaces, layout, mode, volume, microphone, brightness, network, battery and the clock) and hides media, weather, sun, updates, niruxupdate, restart, nirusec, notifications, tasks, agent, share, pulse, uptime and the tray. `tray`, `title` and `tabs` may be listed too; `quiet_hide = []` keeps everything.
- **strict** (strict focus): only the date and the clock, nothing else. The clock's panel then has one choice, **End strict focus**, and a More… row to the launcher's Modes view. `Super+Ctrl+Escape` and `niructl mode default` end it too.

```toml
[bar]
quiet_hide = ["media", "weather", "sun", "updates", "niruxupdate", "restart", "nirusec", "notifications", "tasks", "agent", "share", "pulse", "uptime", "tray"]
```

`quiet_hide`, `[bar.contextual]` and `[bar.history]` need NIRUWM 0.47 and NIRUBAR 0.44 (NIRUX 0.15.24): an older NIRUWM refuses unknown `[bar]` keys. Without them the defaults above apply, so the NIRUX example keeps them commented.

## Modules

Choose and order the modules with `[bar] modules`. A module without a provider hides itself (no battery on a desktop, no brightness without a backlight, no Bluetooth without an adapter). An unknown name is reported on stderr and ignored.

| Module | Shows | Left click | Right click / scroll / middle |
|---|---|---|---|
| `workspaces` | Ten cells for this monitor: active, occupied (small accent marker), urgent (attention colour); which ones and in which style: see below | Switch to that workspace | Right: which workspaces and their style. Scroll: next or previous workspace |
| `tabs` | While the screen shows a monocle or deck workspace: its windows as tabs where the window title goes. The focused tab sits on the active workspace colour with an accent line; long titles end in `…`; a window without a title shows its class. Hidden otherwise | Focus that window | Middle: close that window. Scroll: the previous or next tab |
| `layout` | Current NIRUWM layout: one icon and its name (`layout_icon = "per-layout"` shows each layout's own icon); Scroll adds its column width (`scroll 1/2`). A binding mode follows it, as `tile [resize]` | The quick list: every layout with its icon, name and key, the current one marked; in Scroll also the column widths 1/3, 1/2, 2/3 and full, and one or two columns | Scroll: next or previous layout. Right: NIRULAYOUT (the quick list when it is not installed) |
| `media` | Playing title with a progress hairline; long titles scroll. Contextual: only while something plays | Track information and controls | Right: play/pause. Scroll up: previous, down: next. Middle: switch to the next player |
| `volume` | Output level or mute | A slider, levels and the output device | Right: mute. Scroll: volume up/down 5 %. Middle: microphone mute |
| `microphone` | Input mute and gain (not a recording indicator) | A slider, a live level meter, levels, the input device and a microphone test | Right: mute. Scroll: gain. Middle: input selector (`nirulauncher --microphone`) |
| `headset` | Battery of connected Bluetooth devices (headphones, mouse, keyboard) that report it; the lowest percent, red at 15 % or less. Contextual: only while one reports | Each device and its percent; play on the headset or the speakers | Middle: device selector (`nirulauncher --bluetooth`) |
| `brightness` | Backlight percentage on the same eye scale as `niructl brightness` (below 10 % dimmed in software, see chapter 9); follows `[brightness] device`. Without a backlight it shows its icon when night light or a DDC/CI monitor is available | A slider per screen, levels and night light | |
| `display` | This bar's screen position (`Left`, `Center`, `Right`, `Top`, `Bottom`, diagonals or `Mirror`) | Laptop only, external only, mirror, extend, and the saved profiles that fit | Middle: `nirulauncher --displays` |
| `tailscale` | Online Tailscale peers; only when `tailscale` is installed | Connect or disconnect, exit node, copy this machine's IP, the peers | |
| `network` | Wired link; `!` means link up without a default route. Also Wi-Fi when `wifi = false` | Interface, route and address; traffic graphs and today's totals | |
| `wifi` | Wi-Fi radio and connection; `!` means radio off or not connected | Wi-Fi on or off and the networks nearby | Right: connection details. Middle: the Wi-Fi selector (`nirulauncher --wifi`) |
| `bluetooth` | On the default bar; hidden on a computer without Bluetooth. A mark for off, on and connected; connected shows the device's name and battery in the accent colour. Follows BlueZ's own signals, nothing is polled | Information and actions (power, connect, disconnect, pair a new device) | Right: power on/off. Middle: device selector |
| `powerprofile` | Active power profile (needs `power-profiles-daemon`) | Information and the profiles to choose | Right: next profile. Middle: `nirulauncher --power` |
| `battery` | Aggregated charge and state; laptops only. Red at 15 % or less while discharging, with one notice at 15 % and one at 7 % | Charge, state, remaining time, battery health (percent of the design capacity), charge cycles and a graph of 1, 6 or 24 hours | |
| `mode` | The mode menu: one Nirufont icon for the active desktop mode (default, meeting, focus, strict focus, studio, evening, present, game or your own), in the accent colour while a mode is on, with the minutes left of a timed mode. Always shown; `mode_visibility = "active"` hides it while default | Every mode with its icon and description, the active one Solid and with where it came from (`manual`, `auto (REAPER)`, `auto (call)` for [meeting mode during a call](10-sound-notifications-studio.md#meeting-mode-by-itself-during-calls)), 25, 50 and 90 minutes for the modes that take minutes, **Default**, More… | |
| `tasks` | Running or waiting NIRU/OpenCode tasks (`niructl task list`) | Recent states; footer opens NIRU Actions | |
| `agent` | OpenCode entry | Opens a one-line prompt (`nirulauncher --agent`) | |
| `nirusec` | NIRUSEC state mark (an extra) | Opens `nirusec` | |
| `dnd` | Bell or slashed bell; meeting, hold and a timed level count as on | Toggles Do Not Disturb | Right: the Do Not Disturb panel (timed levels, calls and reminders only, Quick Settings). Middle: the notification centre |
| `notifications` | NIRUNOTIFY history count | Recent notifications | Right: the notification centre |
| `scratchpad` | A terminal mark while a scratchpad exists, with a count for several; accent while one is shown; `!` when one asks for attention | Panel with one row per scratchpad; click a row to show or hide it | Right: the default scratchpad |
| `dictation` | NIRUDICTATE: red `●` recording, `…` transcribing, `AI` in agent mode. Contextual: nothing when idle or not installed | Stop, cancel or start, copy the last text, history | Right: stop and insert. Middle: NIRUDICTATE settings |
| `vault` | NIRUVAULT (NIRUBAR 0.48): a sync mark when in sync, an arrow up or down in the accent colour while sending or fetching (with a progress line), red when a conflict, an error or a held folder waits, a struck cloud while the server is away, a pause mark when paused. Nothing without NIRUVAULT or while it is off | The last sync, the transfer, the projects that need a look, the NIRUDAW library (in sync, or how many changes wait until NIRUDAW is closed; NIRUBAR 0.50), Choose a version of a project, Sync now, Pause or Resume, Open NIRUVAULT | Middle: sync now |
| `awake` | Hidden normally. An eye while something holds the idle ladder, so the screensaver, lock and display-off wait (NIRUBAR 0.49, NIRUWM 0.57): a program's request (a video wake lock), studio mode, presenting or `niructl idle on`. An ignored request does not count | Who and why, one line each, ignored requests last; **Ignore** a request (`niructl idle ignore COOKIE`) until that program ends it, its next request counts again; **Turn keep awake off**, **Turn studio mode off** | |
| `xruns` | Hidden normally. A red warning sign while studio mode saw more than `[studio] xrun_limit` (3) xruns within `xrun_window_seconds` (30) (NIRUBAR 0.49, NIRUWM 0.57). Later bursts update it; it goes when dismissed or when studio mode ends | The count (`Audio dropouts: 4 xruns in 30 s`), the driver's buffer and advice (a larger buffer, the power profile), **Dismiss** | |
| `buffer` | Hidden normally. While studio mode is on and forces PipeWire's buffer (NIRUBAR 0.50, NIRUWM 0.59): its size and which of studio mode's two sizes it is, `REC 128` (the record size) or `PLAY 256` (the play size), `BUF 512` for another size; red while a recording holds it. Read from NIRUWM's root properties when they change, never polled | `Studio buffer`: the size in ms, who decides it (NIRUDAW while it records or asks for its play size, a hold by hand for REAPER, or studio mode's own setting), the two sizes, the xrun count; **Switch to the play size (256 frames)** or **record size** (`niructl studio buffer toggle`), **Give it back to studio mode** (`niructl studio buffer release`) when a program or you chose it | Middle: switch between the record and the play size |
| `privacy` | A red `●` while an app uses the microphone, a camera or NIRUCLIP screen recording, or someone views this computer through NIRUREMOTE; nothing otherwise. The panel names the apps (`microphone: NIRUDICTATE`, `camera: cheese`) and the viewers (`viewer: niru@laptop (own desktop)`) | Status, and **Disconnect** per viewer | |
| `remote` | NIRUREMOTE sessions this computer views (NIRUBAR 0.41): a screen mark and the count, in the accent colour while every link is good, the normal colour while one is fair and red while one is poor; hidden without a session and without NIRUREMOTE | Each session with its round trip, frames per second, bit rate, codec and loss, **Disconnect** per session and **Disconnect all**; the footer opens `nirulauncher --remote` | |
| `recording` | NIRUCLIP: `● rec MM:SS`, `○ paused MM:SS`, `· cam off` / `· cam !` on a camera problem. Contextual: only while it records or needs attention | Stop, pause or resume, recover, open the last recording or its folder | Right: stop and save (or recover an interrupted one). Middle: `nirulauncher --clip` |
| `share` | NIRUSHARE entry | Opens the inbox (`nirulauncher --share`) | |
| `updates` | Available package upgrades (`apt`, `pacman` or `xbps`); hidden when there are none. With `niruxupdate` in the list it counts only system packages | Details and the command to run | |
| `niruxupdate` | A newer NIRUX release, or an installed one that needs a new login; silent otherwise | What is new, Update now, Update tonight, Update and shut down | |
| `pulse` | CPU and memory; the accent from 80 °C and red from 90 °C CPU temperature | CPU and temperature graphs (1, 6 or 24 hours), a system monitor | |
| `uptime` | Uptime | Memory and swap graphs, the fullest file system | |
| `restart` | Programs that were updated and need a restart | Restart them now, What's new… | |
| `rootname` | Off unless you add it: the root window name a status script sets with `xsetroot -name` (dwm style), at most 120 characters (NIRUBAR 0.38) | | |
| `sun` | Sunrise and sunset for the top-level coordinates | Details | |
| `weather` | Icon for the sky and the temperature | Place, conditions, wind, an eight-hour rain timeline, and the places to choose between | |
| `timer` | An hourglass; `MM:SS` while it runs, a pause mark while paused | State and actions: start 5, 15, 25, 45 or 60 minutes; pause or resume, more or less time, reset. Type minutes and press `Enter` to start that long; `Space` pauses | Scroll: set the length (25 minutes by default; while running, add or take a minute). Right: start, pause, resume. Middle: reset |
| `disk` | Hidden until `/` or your home folder is `disk_warn` percent full (default 90); then a red disk icon with the percentage | Used and free space, the biggest folders in your home, and **Clean up…** (confirm, then `nirux clean` in a terminal) | |
| `drives` | Removable USB sticks, SD cards and external disks: the label, or a count for several. Contextual: hidden when none is attached. A disk in `/etc/fstab` or `crypttab`, or mounted outside `/media`, is never shown | Label, size, mount point and free space; open or eject each drive | Right: unmount and power off every drive, then a notice that it can be removed (or why not, for example in use). Middle: mount if needed and open in the file manager |
| `quicksettings` | A gear | Panel; `Enter` or a click on it opens Quick Settings | |
| `clock` | Date and time | Calendar (see below), a quick note or reminder, a 5, 10 or 25 minute timer; in strict focus **End strict focus** | |

The `updates` module runs `xbps-install -un` on Void, `pacman -Qu` on Arch and `apt list --upgradable` on Debian, at most every `update_check_minutes`, and caches the answer in `~/.cache/nirubar/updates`. The `niruxupdate` module follows the core suite only; extras are updated separately.

The `wifi` module is added automatically after `network` when a Wi-Fi adapter exists, even if you leave it out of the list. Set `wifi = false` to keep wireless state inside `network` instead.

### The module list in the NIRUX example config

```toml
[bar]
modules = ["workspaces", "tabs", "dictation", "privacy", "recording", "scratchpad", "layout", "media", "volume", "microphone", "headset", "brightness", "display", "remote", "tailscale", "network", "wifi", "bluetooth", "mode", "dnd", "awake", "xruns", "buffer", "powerhog", "battery", "updates", "niruxupdate", "restart", "nirusec", "vault", "timer", "disk", "drives", "share", "weather", "clock"]
follow_default_modules = true
```

**The list follows the NIRUX default.** With `follow_default_modules = true` (the
default) every `nirux update` sets `modules` to the list above when yours differs,
so new modules arrive by themselves. Your file as it was is kept in the settings
history first: `niructl config undo` brings your own list back. Set
`follow_default_modules = false` to keep your own list; `nirux update` then never
changes it. `nirux update` adds the key to `[bar]` when it is missing.

The privacy dot counts PipeWire capture streams from a real microphone (not sound
visualisers such as CAVA, which listen to the output), camera streams and processes that
hold `/dev/video*` open, and NIRUCLIP recordings. On X11 it cannot see other
screen-capture programs, and the panel says so. NIRUX 0.12.266 adds `privacy` to an
existing bar once; if you remove it, it stays removed.

### Remote sessions

*(NIRUBAR 0.41 with NIRUREMOTE 0.3)*

Both sides of a NIRUREMOTE session show on the bar, and nothing is polled:

- **This computer views another** (`remote`). The bar runs one
  `niruremote sessions --watch --json`, which prints a line when a session
  starts, ends or (at most once a second) has new link figures, and nothing
  while there is no session. It runs only while `niruremote` is installed;
  the bar notices an install by itself. The colour follows the worst link:
  fair from 100 ms round trip, 1 % loss or under 20 frames per second, poor
  from 250 ms, 5 % loss or under 8 frames per second.
- **Someone views this computer** (`privacy`). The dot shows while
  NIRUREMOTE serves a session here, and the panel says who views what with a
  **Disconnect** row (`niruremote host disconnect ID`). The bar asks
  `niruremote host sessions --json` only when NIRUREMOTE's runtime folder
  gains or loses a session record.

To connect to another computer, use the launcher's Remote view (see
[Remote](05-launcher.md#remote)).

### Tabs, layouts and modes follow NIRUWM

The `tabs`, `layout` and `mode` modules follow NIRUWM's event stream (`niructl subscribe`, NIRUWM 0.43 and later), so they change the moment the window manager does and an idle bar does not wake up for them. After `niructl restart-wm` the bar reconnects by itself within a second. With an older NIRUWM the bar keeps working as before: the layout and the work mode are read from the window manager's root properties, and the tab row and the mode picker's panel are not available. `NIRUBAR_NO_SUBSCRIBE=1` in the bar's environment turns the stream off.

The tab row is on by default. To turn it off, remove `tabs` from `modules` (and set `follow_default_modules = false`, or `nirux update` puts it back). Its place in the list does not matter: it is always drawn between the workspace cells and the status modules, where the window title otherwise goes.

To add a module, put its name in the list where you want it. To remove one, delete its name. Then press `Super+R` (or run `niructl reload`).

### The timer

The `timer` module is a focus and egg timer. Scroll on it to choose the length, right-click to start, and a notice that stays (and a short sound) tells you when the time is up. Every bar on every screen shows the same timer, and it keeps running through `niructl restart-bar`. Settings live in `~/.config/nirubar/config.toml`:

```toml
[timer]
minutes = 25    # the length it starts with (1 to 180)
sound = true    # a short sound when the time is up
dnd = false     # true: Do Not Disturb while it runs, put back afterwards
```

`nirubar --timer status|start|pause|toggle|reset|set MINUTES` does the same from a terminal or a key binding.

### Removable drives and headset battery

`drives` and `headset` stay invisible until they have something to show, so they cost nothing on a desk without USB sticks or Bluetooth headphones. Right-click `drives` before you pull a stick out: it waits until everything is written, powers the drive off and says when it can be removed. `nirubar --drives list|open|eject` does the same from a terminal. `headset` sends one notice per device when its battery drops to 15 %, and not again until it has been charged.

NIRUX 0.12.289 adds `headset`, `timer` and `drives` to the default list.

### Power hogs on battery

`powerhog` (in the default list since NIRUX 0.15.33) shows up only when it matters: the computer runs on its battery and one program really costs too much power, for example a browser tab gone wild, a stuck build or a helper spinning in a loop. The bar then shows only a red CPU icon, no name. Click it for the list of the costliest programs: name, CPU share (percent of one core) and wake-ups a second (how often its threads were put on a CPU, which keeps the processor from sleeping), averaged over the window, with the program that turned the icon red. **System monitor…** opens NIRUSYS (or btop, htop or top in a terminal) and **Power profile…** the power profile chooser. The bar never closes a program for you.

Since NIRUX 0.15.34 (NIRUBAR 0.47) the module decides on averages over a long window, per process. A process counts once the bar has watched it for the whole `window_seconds` (two minutes) and its average is at least `cpu_percent` of one core (80) or `wakeups` a second (2000; 0 turns this test off). A browser spreads its normal work over many processes (tabs, graphics, network), each well under that and in short bursts, so a busy browser no longer lights the icon; a single tab that runs away still does. The icon has hysteresis: it stays at least `min_shown_seconds` (60) and until the average falls under `clear_percent` (50), and a program that left must stay over the threshold for a whole new window before it comes back, so the icon never flickers. Kernel threads and the bar itself are left out; `ignore` names programs that are never shown (a DAW you run on battery on purpose, say).

It costs nothing on AC power: the bar does not look at the running programs at all until the power cable is pulled (the kernel says so, nothing is polled). On battery it looks every `interval_seconds`. While it looks, it also adds up each program's CPU time and wake-ups per day in `~/.local/state/nirux/power/` for the weekly report (`nirux report week`): program names and numbers only, kept for 15 days.

```toml
[bar.powerhog]
enabled = true          # false: never sample, never show
cpu_percent = 80        # average share of one CPU core over the window
wakeups = 2000          # average wake-ups a second (0 = off)
window_seconds = 120    # the averaging window (30-900)
clear_percent = 50      # a shown program leaves under this average
min_shown_seconds = 60  # and stays at least this long
interval_seconds = 10   # on battery only
ignore = []             # e.g. ["reaper"]
```

The NIRUBAR 0.46 key `sustain_seconds` is still read: without `window_seconds` it becomes the window (at least 60 seconds). NIRU Settings has the same keys under **Bar > Power hogs**. The table needs NIRUBAR 0.46 and NIRUWM 0.51 or later (an older NIRUWM refuses the shared file with it); the window keys need NIRUBAR 0.47.

### Arranging the bar

The launcher's **Bar** view (NIRUX Settings, or `nirulauncher --bar`) lists every module with what it shows: the ones on the bar first, in their order, then the rest. `Enter` turns a module on or off, `Alt+Up` and `Alt+Down` move the selected one. The rows below switch the position (top or bottom), icons, window title, date, time, tray and panels on click, and **Use the NIRUX default modules** puts the default list back.

The same from a terminal:

```sh
nirubar --modules                  # the modules on the bar, in order
nirubar --modules all              # every module: name, on or off, what it shows
nirubar --modules add pulse 3      # add a module, last or at a position
nirubar --modules remove pulse     # also: toggle NAME
nirubar --modules move clock up    # up, down, first, last or a position
nirubar --modules default          # the NIRUX list again, followed by updates
nirubar --settings                 # position, title, icons, date, time, tray, popups
nirubar --set position bottom      # change one of them
```

Both write `[bar]` in `~/.config/niruwm/config.toml` and nothing else: comments and other keys stay, a file that would no longer load is never written, and the bar reloads at once. The file as it was goes into the settings history (`niructl config undo`). A list you arrange this way is your own, so `follow_default_modules` becomes `false` and `nirux update` keeps it; `--modules default` (or the default row in the view) follows the NIRUX list again.

Icons that are wider than a character, such as the display, layout and brightness icons, take two character cells and sit centred in them (NIRUBAR 0.29 and later), so every module has the same space between its icon and its text.

## Choose which workspaces show and their style

NIRUX 0.15.31 (NIRUBAR 0.45, NIRUWM 0.50). Two settings, one for every screen (each screen keeps its own workspaces and the same labels):

| Keys | Setting | Values |
|---|---|---|
| `Super+Alt+W` | show | `all` (default), `occupied` (workspaces with windows, and the active one even when it is empty), `active` (only the active one), `none` (the workspaces hidden) |
| `Super+Alt+Shift+W` | style | `numbers` (default: the labels below), `retro`, `icons`, `words`, `roman` (I to X) |

- **retro**: block digits in the chrome of the NIRUX logo, polished metal over the theme's accent (amber with Niru Noir). The active workspace lights up and grows a little in 150 ms while the one before fades down; the bar draws only during that time and adds no timer at rest. `animate = false` changes at once.
- **icons**: Nirufont icons, by default web, AI (three times), terminal, a video call (meetings), a calendar (work mail and calendar), mail, chat and files. No brand logos.
- **words**: `w ai1 ai2 ai3 term twrk mwrk mail chat fm` by default.
- Workspace 10 is `10` in numbers and retro and `X` in roman. A missing list entry (or an icon the font cannot draw) shows the number.

Each change shows a short OSD and is kept for every screen across restarts and logins (`~/.local/state/nirubar/workspaces.toml`). A right click on the workspaces opens a menu with both choices, and `niructl bar workspaces` does it from a terminal:

```sh
niructl bar workspaces                  # show ... / style ...
niructl bar workspaces show occupied    # all, occupied, active, none, next, prev
niructl bar workspaces style retro      # numbers, retro, icons, words, roman, next, prev
```

The defaults live in `[bar.workspaces]`; NIRUSETTINGS (Bar, Workspaces) edits them, including the icon and word for each workspace. Once the defaults say something else, they win over the last key choice.

```toml
[bar.workspaces]
show = "occupied"
style = "icons"
animate = true
icons = ["web", "ai", "ai", "ai", "terminal", "teams", "outlook", "mail", "chat", "filemanager"]
words = ["w", "ai1", "ai2", "ai3", "term", "twrk", "mwrk", "mail", "chat", "fm"]
```

An `icons` entry is a role name (web, ai, terminal, teams, outlook, mail, chat, filemanager, code, music), any Nirufont icon name (such as `gamepad` or `book`), or one glyph.

A workspace whose window asks for attention is always shown and filled with the attention colour, in every style; with `none` a small `!` mark stays, and a click on it goes there. Desktop modes still decide first: strict focus and the quiet bar hide the workspaces as before. `Super+1` to `Super+0`, clicks and the wheel work as always.

## Change the workspace labels

Pick a preset with `workspace_layout`, or write your own `tags`. Only the labels change: there are always ten workspaces and `Super+1` to `Super+0` still select them.

| `workspace_layout` | Labels |
|---|---|
| `1` | `1` to `10` (default) |
| `2` | Icons (web, code, chat, terminal, mail, folder...): Nirufont's `ws-*` icons, the older Font Awesome glyphs without Nirufont |
| `3` | `web ai ai ai term chat mail folder pchat term` |

A known preset wins over `tags`. Without `workspace_layout` (or with an unknown number) the bar uses `tags`:

```toml
[bar]
tags = ["web", "code", "chat", "term", "media", "", "", "", "", ""]   # empty keeps the number
```

A workspace with a window that asked for attention is filled with the theme's attention colour. A user theme can set `urgent = "rrggbb"`; `[colors] urgent` or `warning` in `~/.config/niruwm/appearance.toml` sets it for the built-in themes.

## Use the calendar

Click the `clock` module. The panel shows a month with Monday first and ISO week numbers.

| Keys | Action |
|---|---|
| `Left` or `PageUp` | Previous month |
| `Right` or `PageDown` | Next month |
| `Escape` | Close |

Set the clock text with `date_format` and `time_format` (strftime, defaults `%Y-%m-%d` and `%H:%M`). `show_date = false` or `show_time = false` shows only one of them.

### Calendar events (Google Calendar and other iCal feeds)

The calendar panel can show events from one or more calendars, read only. Days with events get a dot in each calendar's colour, and the panel lists today and the next days (`days_ahead`, default 7). A click on a day or an event opens the calendar in the browser on that date.

To add a Google calendar:

1. Open calendar.google.com, then the gear, **Settings**.
2. Under **Settings for my calendars**, pick the calendar, then **Integrate calendar**.
3. Copy **Secret address in iCal format**. Anyone with this address can read the calendar, so keep it private.
4. Create the file so only you can read it, and add one block per calendar:

```sh
install -m 600 /dev/null ~/.config/nirubar/calendars.toml
```

```toml
[[calendar]]
name = "Private"
url = "https://calendar.google.com/calendar/ical/.../basic.ics"
color = "#7aa2f7"   # optional
# open = "https://calendar.google.com/calendar/r/day/{yyyy}/{m}/{d}"  # default for Google feeds
```

5. Run `nirubar --check-config`. NIRUBAR refuses the file unless its mode is 600.

After adding, removing or editing a calendar you don't need to do anything else: the bar notices the change within a few seconds and fetches the new calendar at once. `niructl reload` (or `Super+R`) applies it immediately. Logging out is not needed.

Feeds are refreshed every 15 minutes and cached in `~/.cache/nirubar/calendar/` (mode 600), so the events stay visible offline. The address never appears in process lists, logs or error messages, and `nirux sync` and snapshots never copy `calendars.toml`. Other iCal feeds (Nextcloud, iCloud, Outlook) work too; give them an `open` address to make clicks work.

#### Reminders

NIRUBAR shows a notification before each timed event, 10 minutes ahead by default. Change the lead time for all calendars at the top of `calendars.toml`, or per calendar; `0` turns reminders off:

```toml
remind_minutes = 15      # all calendars (0 to 1440, default 10)

[[calendar]]
name = "Work"
url = "https://calendar.google.com/calendar/ical/.../basic.ics"
remind_minutes = 0       # no reminders for this one
```

- All-day events get no reminder, and alarms set inside the feed are ignored.
- Each occurrence is reminded once, also for recurring events and across time zones and daylight saving. A bar started inside the lead time still reminds you of an event that has not begun.
- Restarting the bar or logging in again does not repeat a reminder: what was sent is kept as hashes (no titles) in `~/.local/state/nirubar/reminders.json`.
- Clicking the notification opens the calendar's `open` page for that day.
- The title travels over D-Bus to NIRUNOTIFY and is never logged; `nirubar --check-config` lists the reminder settings.

Options go in a `[calendar]` table in `~/.config/nirubar/config.toml`:

| Key | Default | Meaning |
|---|---|---|
| `refresh_minutes` | `15` | How often feeds are fetched (5 to 1440) |
| `days_ahead` | `7` | Days listed below the month (0 to 31) |
| `show_in_bar` | `false` | Show the next event within 12 hours before the clock |

### Panel timeouts

Quick-glance panels close after `popup_timeout_seconds` in `[bar]` of `~/.config/niruwm/config.toml` (default 6; 0 keeps them open). The calendar, weather, tasks, pulse and notifications panels stay open until you close them. To give any panel its own timeout, add a table to NIRUBAR's own file `~/.config/nirubar/config.toml`, not the shared NIRUWM file:

```toml
[popup_timeout]
calendar = 0   # until dismissed
volume = 2     # seconds
```

Use the module names from `[bar] modules`, plus `calendar` for the clock's panel, `tray` for tray menus and `overflow` for the `+N` list. An entry here beats both the reading-panel default and `popup_timeout_seconds`. Run `niructl reload` after editing; `nirubar --check-config` lists the timeouts and any ignored entries.

## Use the system tray

With `tray = true` (default) the bar is the session's system tray, on the primary monitor. It shows both XEmbed and D-Bus StatusNotifierItem icons.

- Left click activates an item.
- Right click opens its menu in a bar panel, where you select an entry. Items without a menu get their secondary action.
- Middle click gives the item its secondary action.

A tray program that hangs or quits cannot freeze the tray (NIRUBAR 0.34.3): every call to an icon gives up after two seconds, an icon goes away as soon as its program leaves the session, and a restarted program's new icon replaces the old one.

A left click on an icon always opens the program's own window, such as the Nextcloud client's panel, and a dialog the program opens from it (Settings) is shown. A popup or dialog of a tray program that nobody asked for is not shown; the program is asked to close it, so the next click opens it again. A tray popup left behind on another workspace closes the same way, while an ordinary dialog stays on its workspace (NIRUWM 0.37.17). `niructl debug windows` lists what the window manager knows about every window if something does not appear.

Set `tray = false` if another tray program runs.

## Show the weather

The weather comes from Open-Meteo, fetched in the background and cached in `~/.cache/nirubar/weather-v1.json`. The last good result stays visible when a refresh fails. The bar shows an icon for the sky (sun, moon at night, cloud, rain, snow or storm) and the temperature; with `icons = false`, or a font without the glyphs, the condition is written out instead. Click it for the place, the conditions, wind and an eight-hour rain timeline.

`weather` is in the NIRUX default module list since NIRUX 0.12.381, and a new installation starts at the example coordinates (Stockholm). To set your own place, open NIRUSETTINGS, **Bar**, and fill in **Weather place name**, **Weather latitude** and **Weather longitude**, or:

1. Make sure `"weather"` is in `[bar] modules`.
2. Create `~/.config/nirubar/config.toml`:

```toml
[weather]
location = "Stockholm"
latitude = 59.33
longitude = 18.07
refresh_minutes = 30   # default 30; at most one day
```

3. Press `Super+R`.

To switch between several places from the weather panel, list them:

```toml
[weather]
places = [
  { name = "Stockholm", latitude = 59.33, longitude = 18.07 },
  { name = "Göteborg", latitude = 57.71, longitude = 11.97 },
]
```

The `sun` module does not use this file. It reads the top-level `weather_latitude` and `weather_longitude` in `~/.config/niruwm/config.toml` (north and east are positive). They stay at the top level, not under `[bar]`. Without a `[weather]` table, the weather module also falls back to these coordinates, and its panel shows the coordinates where the place name would be.

## Quick Settings

Quick Settings is one launcher view with the everyday switches. Open it with:

- the `quicksettings` gear in the bar (click it, then `Enter` or click the panel); the gear is not in the default list (since NIRUX 0.12.381), so add it in the launcher's **Bar** view if you want it; the `dnd` bell is in the default list again since NIRUX 0.15.30;
- the last row of the `dnd` bell's panel (right click on the bell);
- `nirulauncher --quick` from a terminal or a key binding.

It contains, in order:

| Row | Does |
|---|---|
| Volume up / Volume down / Toggle output mute | Output volume |
| Toggle microphone mute | Input mute |
| Wi-Fi and network | Opens the Wi-Fi selector |
| Wired network | Connects or disconnects Ethernet without touching Wi-Fi (shown when an Ethernet interface exists) |
| Bluetooth | Opens Bluetooth devices |
| Displays | Display profiles and rotation |
| Power profile | Power saver, Balanced or Performance |
| Themes | Choose a NIRUX theme |
| Bar: top / Bar: bottom / Bar: hidden / Bar: show | Bar position and visibility |
| Bar: window title | Shows or hides the focused window's title in the bar |
| Audio devices | Choose output and input devices |
| Toggle Do Not Disturb | Suppresses notification popups |
| Toggle night light | Warm display |
| Toggle idle inhibition | Keeps the screen awake |
| Studio mode: on/off, Window swallowing: on/off | NIRUWM session switches |
| Lock screen | Locks now (a manual lock) |
| Update and restart / Update and shut down | Full system, NIRUX and extras update in a terminal, then the power action |

Type to filter the rows, `Enter` runs the selected one, `Escape` closes. The views it opens are described in [05-launcher.md](05-launcher.md).

## Move, hide or restart the bar

| Keys / command | Effect |
|---|---|
| `Super+Alt+B` | Cycle: top, bottom, hidden |
| `niructl bar top` | Bar at the top |
| `niructl bar bottom` | Bar at the bottom (panels then open above it) |
| `niructl bar hide` | Hide the bar |
| `niructl bar show` | Show it again at its configured edge |
| `niructl bar toggle` | Hide or show |
| `niructl bar cycle` | Same as `Super+Alt+B` |
| `niructl bar status` | Prints `top`, `bottom`, `hidden` or `disabled` |
| `Super+Alt+W` / `niructl bar workspaces show next` | Which workspaces: all, occupied, active, none |
| `Super+Alt+Shift+W` / `niructl bar workspaces style next` | Workspace style: numbers, retro, icons, words, roman |
| `niructl restart-bar` | Restart every bar (for example after `nirux update`) |

`top` and `bottom` are written back to `[bar] position` in the config, so they survive a new login. `hide` is for the running session only. `[bar] enabled = false` is the permanent off switch.

`niructl restart-bar` replaces running bars with the installed binary. `niructl restart-wm` replaces the window manager too, with every window kept (see [Updates](11-updates.md)); a running NIRUWM older than 0.23.0 says so instead, and needs one more login.

## Show the window title

While a monocle or deck workspace shows its tab row (see `tabs` above), the tabs take the title's place. Otherwise, set `title = true` (or `show_title = true`) to show the focused window's title between the workspaces and the status modules, cut to `title_max` characters (default 20). `title_delay_seconds` (default 0) waits that many seconds before the title appears, so flicking through windows shows nothing. You can also toggle it with **Bar: window title** in Quick Settings or:

```sh
nirubar --toggle-title
```

## Make the bar transparent or opaque

The bar paints opaque pixels and asks the compositor (picom in NIRUX) for transparency through `_NET_WM_WINDOW_OPACITY`. Without a compositor it stays opaque.

```toml
[bar]
transparent = true   # default; false gives a fully opaque bar
opacity = 94         # percent, 1-100; out-of-range values fall back to 94
```

## Bar settings

All keys live in `[bar]` in `~/.config/niruwm/config.toml`. The file is strict: a key that NIRUWM or NIRUBAR does not know is rejected, so a typo shows up instead of being ignored.

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `true` | Start the bar at all |
| `position` | `"top"` | `"top"` or `"bottom"` |
| `modules` | see above | Modules in order |
| `workspace_layout` | unset | Label preset `1`, `2` or `3` |
| `tags` | `"1"` to `"10"` | Your own workspace labels |
| `cell_width` | `30` | Width of one workspace cell, pixels (a longer label gets a wider cell) |
| `workspaces.show` | `"all"` | `[bar.workspaces]`: all, occupied, active, none |
| `workspaces.style` | `"numbers"` | numbers, retro, icons, words, roman |
| `workspaces.animate` | `true` | The retro transition |
| `workspaces.icons`, `workspaces.words` | see above | Per workspace, for the icons and words styles |
| `powerhog.enabled`, `powerhog.cpu_percent`, `powerhog.wakeups`, `powerhog.sustain_seconds`, `powerhog.interval_seconds`, `powerhog.ignore` | `true`, `25`, `200`, `30`, `10`, `[]` | `[bar.powerhog]`, see Power hogs on battery |
| `title` / `show_title` | `false` | Show the focused window title |
| `title_max` | `20` | Characters kept from the title |
| `title_delay_seconds` | `0` | Delay before the title appears |
| `show_date`, `show_time` | `true` | Parts of the clock |
| `date_format`, `time_format` | `"%Y-%m-%d"`, `"%H:%M"` | Clock format |
| `separator` | `"\|"` | Drawn between status groups |
| `icons` | `true` | Nirufont icons (the older Font Awesome or Nerd Font glyph where Nirufont is missing, then words); `false` for plain ASCII labels |
| `popups` | `true` | Left click opens panels |
| `popup_timeout_seconds` | `4` | Quick-glance panels close after this; `0` keeps them until dismissed. Per panel: [Panel timeouts](#panel-timeouts) |
| `media_width` | `32` | Characters of the media title |
| `graph_width` | `24` | Width of the `pulse` graph, characters |
| `update_check_minutes` | `30` | Minutes between package update checks |
| `microphone_visibility` | `"always"` | `"muted"` hides a healthy, unmuted input |
| `layout_icon` | `"classic"` | `"classic"` shows one layout icon and the layout's name; `"per-layout"` shows each layout's own Nirufont icon (Scroll shows the column width: 1/3, 1/2, 2/3, full). Without Nirufont it falls back to the older glyphs, then to the classic icon (NIRUBAR 0.43.0, NIRUWM 0.46.0) |
| `mode_visibility` | `"always"` | `"active"` hides the mode icon while the mode is default; another value warns and behaves as `"always"` (NIRUWM 0.43 and NIRUBAR 0.40) |
| `battery`, `network`, `wifi` | `true` | Switch those modules off without editing `modules` |
| `disk_warn` | `90` | Percent used (1 to 99) at which the `disk` module appears |
| `presenting_hide` | `media`, `notifications`, `agent`, `share`, `tailscale`, `updates`, `niruxupdate`, `nirusec`, `dictation`, `tasks`, `weather` | Modules hidden while you present (`niructl present on`, NIRUPRES does it); `[]` keeps all |
| `quiet_hide` | `media`, `weather`, `sun`, `updates`, `niruxupdate`, `restart`, `nirusec`, `notifications`, `tasks`, `agent`, `share`, `pulse`, `uptime`, `tray` | Modules hidden in a quiet desktop mode (focus); `[]` keeps all. See [Quiet and strict bars](#quiet-and-strict-bars) (NIRUWM 0.47) |
| `[bar.contextual]` `headset`, `drives`, `recording`, `dictation`, `media` | `true` | The module shows only while relevant; `false` always shows it. See [Contextual modules](#contextual-modules) (NIRUWM 0.47) |
| `[bar.history]` `enabled`, `keep_hours` | `true`, `24` | The samples behind the panel graphs. See [History graphs](#history-graphs) (NIRUWM 0.47) |
| `tray` | `true` | Own the system tray |
| `transparent` | `true` | See-through through the compositor |
| `opacity` | `94` | Percent used when `transparent` is true |

The bar height is the top-level `bar_height` (default 28). On HiDPI screens the bar reads `Xft.dpi` and scales `font_size`, `bar_height` and `cell_width`; set `NIRU_UI_SCALE` (0.75 to 2.5, `1` disables) to override.

Check and repair:

```sh
nirubar --check-config   # validate the [bar] settings
nirubar --reset-config   # only [bar] back to the defaults, then the bars reload
niructl config undo      # take the reset back
```

The reset is the same as `niructl config reset bar --yes`: the `[bar]` of the NIRUX
example with its comments, the rest of the file untouched, the old file kept in the
settings history. `Super+A` → **Reset bar configuration** does the same after asking.

## Troubleshooting the bar

- **Icons show as boxes.** The bar draws its icons from Nirufont (Outline normally, Solid for alerts and active states such as a muted microphone, a critical battery, recording, unread notifications or the active mode). Each icon is checked against the font: without Nirufont the bar uses the older Font Awesome or Nerd Font glyph, and a letter or word where no font has one. `nirux doctor` checks Nirufont (see [Fonts: Nirufont](08-themes-and-wallpapers.md#fonts-nirufont)); `nirux update` installs it again. `icons = false` shows plain words.
- **The bar shows only the date and the clock.** Strict focus is on. Click the clock and choose **End strict focus**, press `Super+Ctrl+Escape`, or run `niructl mode default`. See [Leaving strict focus](10-sound-notifications-studio.md#leaving-strict-focus).
- **Modules such as media, weather or the tray are gone.** A quiet mode (focus) is on and hides `quiet_hide`; `niructl mode default` brings them back. Media, headset, drives, recording and dictation also show only while they are relevant (`[bar.contextual]`).
- **The bar is not transparent.** picom is not running, or `transparent = false`.
- **A module is missing.** Its provider is absent, or the name is misspelled (see stderr in the session log). Run `nirubar --check-config`.
- **The bar runs an old version after an update.** Run `niructl restart-bar`.

## See also

- [05-launcher.md](05-launcher.md)
- [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)
- [08-themes-and-wallpapers.md](08-themes-and-wallpapers.md)
- [09-displays.md](09-displays.md)
- [10-sound-notifications-studio.md](10-sound-notifications-studio.md)
- [14-configuration-reference.md](14-configuration-reference.md)
