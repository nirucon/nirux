# Lock screen and screensaver

NIRULOCK is the PAM lock screen and NIRUSCREENSAVER is the idle screen that comes before it. This chapter covers locking and unlocking, the idle timers, keeping the screen awake, the screensaver scenes, the layouts (including the C64 style `demo` lock screen), the CAVA spectrum and quotes, the pause music (the NIRUX music, shuffled, by default), and the NIRUX demo.

## Lock the screen

| Keys / command | Effect |
|---|---|
| `Super+Escape` | Lock now |
| `Super+Shift+Escape` | Lock, then suspend |
| `niructl lock` | Lock (a manual lock when typed in a terminal, a silent script lock otherwise) |
| `niructl lock --manual` | Lock as if by hand |
| `niructl lock --silent` | Lock without pause music (for scripts and rollouts) |
| `niructl lock --reason NAME` | Lock with an explicit reason: `manual`, `idle`, `suspend`, `script` or `session` |
| `niructl suspend` | Lock, then suspend |
| Launcher | `lock` / `lås` in `Super+P`, or **Lock screen** in Quick Settings |

`niructl lock` waits until NIRULOCK reports that it holds the keyboard and pointer. If a NIRULOCK is already shown, it does nothing. An unknown option never stops the lock: niructl warns and locks silently. Without NIRULOCK it falls back to `slock`.

The reason only decides whether pause music may play (see below). Grabs, PAM and unlocking are the same for every reason.

| Lock from | Reason |
|---|---|
| `Super+Escape`, the launcher's lock actions, Quick Settings | `manual` |
| `niructl lock` typed in a terminal, or `--manual` | `manual` |
| `niructl lock` from SSH, cron or a script, or `--silent` | `script` |
| The idle ladder (niruidle) | `idle` |
| Before suspend, lid close, `niructl suspend`, `Super+Shift+Escape` | `suspend` |
| A caller that gives no reason | `unspecified` |

## Unlock

Type your password and press `Enter`.

| Keys | Action |
|---|---|
| `Enter` | Check the password through PAM |
| `Backspace` | Delete a character (first cancels a pending dead key) |
| `Escape` | Clear the entry (and stop the pause music for the rest of this lock) |

- The prompt shows the active keyboard layout (`[SE] password:`) when more than one layout is configured, and a Caps Lock indicator.
- A wrong password is shown for two seconds in the theme's warning colour with the number of failed attempts; the entry stays usable. With NIRUNOTIFY running, a soft `auth-fail` sound plays.
- While you type the password, each key and Backspace gives a soft typewriter click (the `lock-typing` sound, on by default). Turn it off with `nirux sounds toggle lock-typing`, in the launcher's sound view, or with `lock-typing = false` under `[sounds.system]` in `~/.config/nirux/sounds.toml`.
- Messages from PAM modules appear under the prompt, so a `pam_faillock` lockout ("The account is locked due to 3 failed logins") does not look like a wrong password.
- Keys are translated through XKB: dead keys, AltGr, keypad digits and composed letters reach PAM exactly as a terminal would type them. Input methods (IBus, Fcitx) are not used while locked.
- The lock never unlocks by itself.

Only PAM authentication of the process owner unlocks. NIRUX installs the PAM service `/etc/pam.d/nirulock`, which includes your distribution's normal login stack. If it is missing, the lock refuses to start; check with the standalone installer's `./install.sh --check` and read `~/.local/state/nirulock/trace.log`.

`prompt_echo = "count"` (default) shows one `*` per character, at most 32. `prompt_echo = "pulse"` shows a fixed row of eight cells with one lit `*` that jumps on every key, so the length is never shown.

## Lock and suspend

`Super+Shift+Escape` (or `niructl suspend`) starts NIRULOCK, waits for its verified readiness (`_NIRU_LOCK_READY`), keeps the lock visible for three seconds, checks that the same lock window is still there and only then asks logind to suspend. Repeated presses are merged, and unlocking during those three seconds cancels the suspend. If the lock cannot grab the keyboard, the suspend is refused, so the machine never sleeps unlocked.

For other suspends (lid close, a suspend from elsewhere) the session daemon locks first with reason `suspend`. It holds a logind delay inhibitor, so the machine waits until the lock is ready before it sleeps (NIRUWM 0.40.0 and later; `systemd-inhibit --list` shows it as `NIRU ... Lock before suspend`). When the lock fails, the session log says so and a critical notification tells you, and the sleep is not held up. It runs by default, with systemd-logind and with elogind; `START_SLEEP_LOCK=0` in `~/.config/niruwm/session.conf` turns it off (restart the session after changing it).

On Void, `zzz` and `zzz -Z` write to the kernel directly and skip elogind, so the session daemon is not told. NIRUX installs a hook, `/etc/zzz.d/suspend/50-nirux-lock`, that locks every NIRUX session with reason `suspend` before `zzz` sleeps or hibernates. It waits at most about 5 seconds for the lock, so the sleep is never held up for long. `loginctl suspend` and `loginctl hibernate` go through elogind and lock as above.

On systemd (Arch, Debian) NIRUX makes sleep not freeze the sessions. systemd 256 and later freeze every login session before a suspend or hibernate, and a login screen's X server on its own console (NIRU Login, SDDM, LightDM) then cannot answer the console switch, so the computer hung on the way down and never slept. Since NIRUX 0.15.89 `nirux update` writes `50-nirux-no-freeze.conf` with `SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false` for `systemd-suspend`, `systemd-hibernate`, `systemd-suspend-then-hibernate` and `systemd-hybrid-sleep` (in `/etc/systemd/system/UNIT.service.d/`); older systemd ignores it. `nirux doctor` checks it, a drop-in of your own with the same setting counts, and `nirux uninstall` removes it. Void (elogind) does not freeze and gets nothing.

With several monitors the screensaver draws its clock, panel and away time in the middle of each monitor, and it stays above the bars and every other window (NIRUSCREENSAVER 0.15.0 and later; before that it was centred across all monitors and the bars could show through).

A lock started while the screensaver is up (`niructl lock`, `Super+Shift+Escape`, a lid close) closes the screensaver first. Before NIRUWM 0.23.1 the screensaver kept the pointer, so such a lock failed.

An application with an open menu (Thunderbird, Firefox, any GTK menu) or a drag in progress holds the pointer and keyboard, and a lock used to fail at once with "cannot grab pointer". NIRULOCK 0.39.2 and later keep trying for 5 seconds: they release mouse buttons that are down, press Escape (which closes menus), and then hide open popup menus, which ends their grabs. No program is closed or killed. If something still holds the input (a program that grabs the whole screen and ignores Escape), the lock fails and says why in `~/.local/state/nirulock/trace.log`; the lock before suspend then refuses to suspend as above.

`nirulock --check-password` checks one line from standard input as your password with PAM, the same way the lock screen does (exit 0 accepted, 1 refused). NIRUREMOTE uses it for the password gate of an own desktop.

With external monitors connected (docked), logind ignores the lid (`HandleLidSwitchDocked=ignore` in `/etc/systemd/logind.conf`), so the laptop stays awake. Closing the lid then locks the screen without suspending (NIRUWM 0.23.3 and later). Turn that off with `lock_on_lid_close = false` under `[idle]` in `~/.config/niruwm/config.toml`. Undocked, closing the lid locks and suspends as above.

## The idle ladder

`niruidle` (part of NIRUWM) watches how long since the last real input and runs three steps:

1. After `screensaver_timeout` idle minutes: the screensaver (a blank screen when NIRUSCREENSAVER is missing).
2. After `lock_after_screensaver` more minutes: the lock (reason `idle`).
3. After `dpms_off_after_lock` more minutes, only while locked: display off.

With the defaults (NIRUX 0.15.28, NIRUWM 0.48.0 and later) that is, on AC power: the screensaver after 15 minutes, the lock 5 minutes later and the display off 5 minutes after the lock. On battery the lock comes 2 minutes into the screensaver and the display goes off 2 minutes after the lock. A computer without a battery always uses the AC times. Every lock look and screensaver scene follows the same chain.

The display-off is counted from the lock or from the last input at the lock screen, whichever is later. So a lock by hand (`Super+L`, `niructl lock`) also turns the display off after 5 minutes (2 on battery), and someone typing the password is not left in the dark. Input at a dark lock screen lights it, and the wait starts again.

Plugging in or out takes effect at once, also while the screensaver or the lock is showing. A step whose new time has already passed comes at once: unplug a laptop 3 minutes into the screensaver and it locks within a few seconds; unplug it 3 minutes after the lock and the display goes off. Plugging in never takes a step back: a lock stays a lock, and the next step waits for the longer AC time.

Any input before the lock resets the ladder. Only real input counts: keys, buttons, pointer movement and touch, from any device (including `xdotool` and remote desktop input). Since NIRUWM 0.37.16 a program cannot keep the screen unlocked by resetting the X server's idle clock (`XResetScreenSaver`, `xset s reset`), which a browser window opened by a script, such as Playwright's Chromium, can do every few minutes; before that, such a program kept the screensaver and the lock away. A program that should keep the screen on asks for it the documented way (below), and `niructl idle status` shows it. NIRUIDLE keeps the X server's own blank and DPMS timers (`xset q`) at zero, so the display is not turned off before the ladder gets there; before NIRUWM 0.23.1 the server's defaults switched the display off after 10 minutes, which looked like a lock but was not one. The timers live in `[idle]` in `~/.config/niruwm/config.toml`:

```toml
[idle]
screensaver_timeout = 15      # idle minutes before the screensaver (at least 1)
lock_after_screensaver = 5    # screensaver minutes before locking
dpms_off_after_lock = 5       # minutes after locking before the display sleeps; 0 keeps it on
screensaver_timeout_battery = 15      # the same three on battery
lock_after_screensaver_battery = 2
dpms_off_after_lock_battery = 2
lock_on_lid_close = true      # docked: closing the lid locks (no suspend)
```

| Key | Default | Range |
|---|---|---|
| `screensaver_timeout` | `15` | 1 to 1440 |
| `lock_after_screensaver` | `5` | 0 to 1440 |
| `dpms_off_after_lock` | `5` | 0 to 1440 |
| `screensaver_timeout_battery` | `15` | 1 to 1440, on battery |
| `lock_after_screensaver_battery` | `2` | 0 to 1440, on battery |
| `dpms_off_after_lock_battery` | `2` | 0 to 1440, on battery |
| `lock_on_lid_close` | `true` | `true` or `false`: lock when the lid closes while docked |

A `_battery` key that is not in the file is the shorter of its default and the AC value, so a shorter (or zero) AC value you chose is never made longer on battery: with `dpms_off_after_lock = 0` the display stays on on battery too.

Updating to NIRUX 0.15.28 moves `lock_after_screensaver` and `dpms_off_after_lock` from the old default 15 to 5, once, and only where the value was still 15; any other value is yours and stays. The file as it was is kept in the config history, so `niructl config undo` goes back. The battery keys are not written into an existing file: their defaults apply.

With `lock_after_screensaver = 0` the screen locks at `screensaver_timeout`, and the lock screen is shown instead of the screensaver. Without a lock screen installed, the screensaver stays. (NIRUWM before 0.23.0 showed the screensaver and never locked with `0`.)

Change a timer without opening the file (comments and other keys are kept, a backup is written to `config.toml.bak`):

```sh
niructl timing show
niructl timing set screensaver_timeout 10
niructl timing set lock_after_screensaver 5
niructl timing set dpms_off_after_lock 0
niructl timing set lock_after_screensaver_battery 1
```

`niructl timing show` also prints the battery values as they apply and the current power source (`power=ac`, `battery` or `unknown` for a computer without a battery). The running niruidle picks up the change within a few seconds. The launcher has the same values in **Idle and lock timing** (`nirulauncher --timing`).

Older `idle_minutes`, `lock_after_minutes` and `dpms_off_minutes` in `~/.config/niruui/screensaver.toml` are only used when the shared file has no `[idle]` section.

**A screen that stays black after display-off.** Some screens behind a dock (DisplayPort MST, named like `DP-1-1`) stay black after waking although X says they are on. From NIRUWM 0.54, 3 seconds after every wake NIRUWM checks each screen (RandR link status and the kernel's connector) and writes one line per screen to `~/.local/state/niruwm/session.log`; a screen that did not wake is switched off and on once with the same mode, and a screen that woke is never touched. When the log shows everything good while a dock screen is black, `display_wake_check = "mst"` in `[idle]` re-sets every dock screen once after each wake (a short blank); `false` turns the check off.

## Keep the screen awake

| Keys / command | Effect |
|---|---|
| `Super+Shift+C` | Keep awake on or off |
| `niructl idle on [MINUTES]` | Keep awake, until turned off or for MINUTES (1 to 1440) |
| `niructl idle off` | Back to the normal ladder |
| `niructl idle toggle [MINUTES]` | Switch |
| `niructl idle status` | `idle on (no expiry)`, `idle on, N min remaining` or `idle off`; then a `session inhibit: HOLDER` line (studio mode) and an `app inhibit: APP (REASON) [cookie N]` line for each program that asks the screen to stay awake (`app inhibit ignored:` for an ignored one) |
| `niructl idle ignore COOKIE\|APP` | Stop counting one program's request until that program ends it (NIRUWM 0.57) |
| Launcher | `keep awake` / `håll vaken`, or **Toggle idle inhibition** in Quick Settings |

`niructl idle on` means idle *inhibition* is on: no screensaver, no idle lock, no display off. The state is kept in `~/.local/state/niruui/inhibit`. Studio mode (`niructl studio on`, `niructl mode set studio`, or a DAW window opening with `[studio] auto_enable`) also holds the screensaver, the idle lock and the display-off while it is on, on AC and on battery; so do presenting and the meeting, present and game modes. Manual locking always works. From NIRUWM 0.61 the animated screensaver also never starts while studio mode or the real-time shield is on with `[studio] idle = false`: the screen is blanked instead, and the lock and display-off come on time (`[studio] screensaver = true` brings the screensaver back; see [No screensaver while recording](10-sound-notifications-studio.md#no-screensaver-while-recording)).

### Programs that keep the screen awake

Programs can ask the screen to stay awake while they need it: Helium while a
video plays or during a call (Teams, Meet), VLC while it plays. NIRUIDLE answers
these requests (the standard `org.freedesktop.ScreenSaver` service on the
session bus, NIRUWM 0.29.0 and later). While a program holds one, there is no
screensaver and no idle lock; the timers start from zero when the last request
ends. A program that quits or crashes loses its request at once. `niructl idle status` lists the requests, and the session log has lines
like `niruidle: app inhibit on: helium (Video Wake Lock)`.

Be aware: a video left playing in a browser tab keeps the screen from locking
by itself (GNOME and KDE behave the same). Super+Escape, `niructl lock`,
closing the lid and suspend still lock.

**A locked screen always goes dark** (NIRUWM 0.56.0 and later). A program's
request counts only while the screen is unlocked. Once the screen is locked
(the idle lock, Super+Escape, `niructl lock` or another locker's window), the
display goes off `dpms_off_after_lock` minutes after the lock as usual, also
while a browser tab holds a video wake lock, and a program's
`SimulateUserActivity` no longer counts as activity behind the lock. A request
does not light a dark locked display either. Before 0.56.0 a wake lock held
since login (a Helium tab with a video) kept a screen locked by hand lit for
good. `niructl idle on`, studio mode, presenting and the modes that keep the
screen awake still hold everything, locked too. Helium only asks for videos with a
sound track. To ignore all such requests:

```toml
[idle]
honor_app_inhibit = false
```

An update that restarts NIRUIDLE drops the requests held so far; programs ask
again when they next start playing.

### See who keeps the screen awake, and ignore one request

Since NIRUWM 0.57 and NIRUBAR 0.49 the bar's `awake` module shows an eye
while something holds the screensaver, the lock and the display-off: a
program's request (a Helium video wake lock, a call), studio mode,
presenting or `niructl idle on`. It is hidden otherwise. Its panel says who
and why, one line each, and has a row per program request, **Ignore
helium: Video Wake Lock**, plus **Turn keep awake off** and **Turn studio
mode off** when those hold it.

Ignoring a request (the row, or `niructl idle ignore COOKIE`; `niructl idle
ignore APP` ignores each current request of that program) makes NIRUIDLE
stop counting that one request until the program ends it, so the
screensaver and the lock come as usual although the video tab stays open.
Only that request: the program's next one (a new video, the next call)
counts again. `niructl idle status` lists it as `app inhibit ignored: APP
(REASON) [cookie N]`, and when nothing else counts it ends with an `ignore
one: niructl idle ignore N` hint. NIRUIDLE publishes the holders on the root
window as `_NIRUIDLE_HOLDERS`, which is what the bar reads; it costs nothing
between changes.

## Lock when your phone leaves

NIRUIDLE can lock the session when your phone goes out of Bluetooth reach, for
example when you walk away from the desk with it in your pocket (NIRUWM 0.33.0
and later). It is off until you name the phone.

```sh
niructl proximity devices      # paired Bluetooth devices and their addresses
niructl proximity set "Pixel 8"   # by name or by address (AA:BB:CC:DD:EE:FF)
niructl proximity status       # the phone, the delay, and whether it answers now
niructl proximity test         # ask the phone once and say how long it took
niructl proximity off
```

Pair the phone first (Bluetooth in Quick Settings, or `bluetoothctl`). Every
ten seconds NIRUIDLE pages the phone once, the way `l2ping` does but without
root. It does not connect to anything on the phone, and the phone shows no
prompt. When the phone has not answered for `proximity_lock_after` seconds
(and at least twice in a row), the session locks.

```toml
[idle]
proximity_device = "AA:BB:CC:DD:EE:FF"   # "" (the default) turns it off
proximity_lock_after = 30                # seconds out of reach, 10 to 600
```

How it behaves:

- It only locks after the phone has answered at least once since you logged
  in or unlocked. Unlocking with the phone somewhere else does not lock again
  right away; the phone has to come back first.
- It also locks while a video plays, while `niructl idle on` or studio mode
  keeps the screen awake: those are for someone in front of the screen.
- When the phone comes back while the screen is locked, the display turns on
  so the password prompt is ready. It **never unlocks**: you still type your
  password.
- With Bluetooth switched off, or no adapter, it does nothing at all (the
  session log says `cannot check`).
- The session log (`~/.local/state/niruwm/session.log`) has a line each time
  the phone comes or goes: `niruidle: proximity: phone out of reach`.

Bluetooth reaches through walls, often ten metres or more, so it locks when you
have really left, not when you stand up. The ordinary idle ladder still runs
beside it. A phone with Bluetooth switched off, or in flight mode, counts as
gone. Some phones stop answering in deep sleep; if the screen locks while the
phone lies on the desk, raise `proximity_lock_after`.

## The screensaver

NIRUSCREENSAVER covers every screen with one of its scenes: by default (NIRUX 0.15.45 and later) NIRUX haxxrain calm, binary rain behind the chrome NIRUX logo with the clock under it, the same look as the lock screen, see [haxxrain-calm by default](#haxxrain-calm-by-default). It is **not a lock**: any key or click dismisses it, and that key or click is swallowed so it never reaches the window underneath. Pointer motion does not dismiss it unless `dismiss_on_motion = true` (after 24 px).

```sh
niructl screensaver          # show it now on every monitor (also Super+Alt+Z)
niruscreensaver --preview    # show it on one monitor only, to compare settings
niruscreensaver --preview photos   # preview a scene without choosing it
niruscreensaver --config     # print the effective settings
```

## Choose a scene

The launcher's **Screensaver** view (NIRUX Settings, or `nirulauncher --screensaver`) lists the scenes with what each shows, the chosen one first with a **Preview** row that shows it on this monitor. `Enter` on another scene chooses it. The rows below choose which scenes `shuffle` may pick and step through the clock layout, the clock panel, the track line, the seconds per photo, the afkclock and ready settings (NIRULAUNCHER 0.34.0: the ready colours, border and CRT, its logo, time away and real figures), follow the lock and reduced motion. The same from a terminal (NIRUSCREENSAVER 0.16.0 and later):

```sh
niruscreensaver --list                      # the scenes, the chosen one, the shuffle list
niruscreensaver --set scene dark-sid        # choose a scene
niruscreensaver --shuffle toggle photos     # add or remove a scene from shuffle
niruscreensaver --set photos_folder ~/Pictures/Trips
```

Changes are written to `~/.config/niruui/screensaver.toml` with its comments kept, and a value the screensaver would refuse is refused before anything is written. The next time the screensaver appears it reads the file.

| Scene | Shows |
|---|---|
| `clock` | Default. The clock in one of the layouts below, with the spectrum or a quote |
| `photos` | The pictures in `photos_folder` (default `~/Pictures/Wallpapers/NIRU`, the NIRUX wallpapers), each for `photos_seconds`, drifting slowly and crossfading, with a small clock in the corner. Without pictures the clock is shown |
| `dark` | Black, with only the line "NIRUX - A MINIMAL X11 DESKTOP" gliding slowly across each screen |
| `dark-sid` | As `dark`, with the [pause music](#pause-music) (the NIRUX music by default) and the tune's name under the line |
| `ascii` | "NIRUX ascii": black, with a large NIRUX banner in ASCII and "A MINIMAL X11 DESKTOP" under it, centred and sized for each screen. The banner takes the theme's accent colour (the text colour when the accent is too dark to read on black). It is typed out one character at a time behind a block cursor that blinks once a second when the text is done; after a minute it is erased backwards, the screen stays black for a few seconds, and it is typed again, shifted a little from the centre (NIRUSCREENSAVER 0.17.1 and later) |
| `ascii-sid` | As `ascii`, with the pause music like `dark-sid` and the tune under the text |
| `c64` | NIRUX as a Commodore 64 demo, silent: a BASIC boot, then a bouncing NIRUX logo with raster bars and a scroller that shows the time, a dot sphere with bouncing balls under the runes for NIRUX, and Yggdrasil before a plasma, in C64 colours picked by your theme (NIRUSCREENSAVER 0.19.0 and later) |
| `c64-sid` | As `c64`, with the NIRUX music like `dark-sid`, the tune in the top border and the effects pulsing on the beat |
| `demo` | The [NIRUX demo](#the-nirux-demo-and-music) on every screen, silent and in a loop. Without NIRUDEMO, or when it fails to start, that screen shows `dark` (NIRUSCREENSAVER 0.18.0 and later) |
| `hifi` | The lock's [hifi layout](#the-hifi-layout): a 1970s hi-fi rack whose VU needles follow the music, with the clock below; silent (NIRUSCREENSAVER 0.25.0 and later) |
| `board` | The lock's [board layout](#the-board-layout): a split-flap board with the date, clock, what plays, your next meeting and a quote; silent, and as private as the lock's `[board] show_details` says (NIRUSCREENSAVER 0.25.0 and later) |
| `noir` | The lock's [noir layout](#the-noir-layout): a 1940s film noir room in the rain, with the clock below; always silent (NIRUSCREENSAVER 0.25.0 and later) |
| `haxxrain` | The lock's [haxxrain layout](#the-haxxrain-layout) without the prompt: "NIRUX haxxrain", binary rain behind the chrome NIRUX logo, which dissolves into the rain and forms again elsewhere every 150 seconds; silent (NIRUSCREENSAVER 0.27.0 and later) |
| `haxxrain-calm` | The same rain and logo without the bands of text gliding by, with the clock (HH:MM) under the logo, moving with it; silent, see [The haxxrain layout](#the-haxxrain-layout) (NIRUSCREENSAVER 0.29.0 and later) |
| `afkclock` | The lock's [afkclock layout](#the-afkclock-layout) without the prompt: "NIRUX afkclock", a big segment clock in dim phosphor with the time away under it and the NIRUX logo above; silent (NIRUSCREENSAVER 0.31.0 and later) |
| `ready` | The lock's [ready layout](#the-ready-layout) without the prompt: "NIRUX ready", an 8-bit home computer start screen that types `LIST` and `RUN` once a minute and prints the time, the time away and the day's quote; silent (NIRUSCREENSAVER 0.32.0 and later) |
| `shuffle` | One of the scenes in `shuffle` (default `clock`, `photos`, `dark`), a new pick every time |

`dark-sid` and `ascii-sid` use the lock's [pause music](#pause-music) player and folder (`[pause_music] folder` in `lock.toml`, default the NIRUX music in `~/.local/share/nirux/music`). The tunes are shuffled like the lock's (NIRUSCREENSAVER 0.20.0 and later; before, the screensaver played them in natural order): `[pause_music] shuffle = false` in `lock.toml` plays them in natural order (`1-`, `2-`, `10-`) on both. It starts only when nothing else played during the first 2 seconds. Unlike the lock, it also plays when the screensaver starts by itself after the idle timeout, because choosing `dark-sid` or `ascii-sid` is the choice to play. The music stops when the display goes off, when a key or click ends the screensaver, and when the idle lock takes over.

`photos` reads PNG and JPEG files two folder levels deep; when a wallpaper exists as `-4k` and `-8k`, the 4K one is used. With several monitors every scene draws on each one. `reduced_motion = true` stops the photo drift and crossfade and moves the dark line once a minute instead of gliding; `ascii` then shows the whole text at once, with a still cursor, shifted a little every minute.

`c64` turns each screen into a Commodore 64: a 320x200 picture with sharp pixels inside a border that reaches the screen's edges. After a short BASIC boot (`LOAD"NIRUX",8,1` with loading stripes) it loops three parts, the border closing over the screen between them: NIRUX, with raster bars, a bouncing logo and a wavy scroller that greets you with the time; BIFROST, a spinning dot sphere among shaded balls under the runes for NIRUX; and YGGDRASIL, the world tree before a colour plasma. It uses only the sixteen C64 colours, picked from your theme. It costs about 2 % of one core on a 1080p screen, draws nothing while the display is off, and with `reduced_motion = true` shows a still part that changes every minute. `c64-sid` adds the music exactly like `dark-sid`. Try it with `niruscreensaver --preview c64`, choose it with `niruscreensaver --set scene c64`, or add it to the shuffle list with `niruscreensaver --shuffle add c64`.

## Choose a layout

Set `layout` in `~/.config/niruui/lock.toml` (lock) or `~/.config/niruui/screensaver.toml` (screensaver). Both programs know the same five; the lock knows more, and `hifi`, `board`, `noir` and `haxxrain` are also screensaver scenes:

| Layout | Composition |
|---|---|
| `cava` | Large clock above the spectrum or a quote; on the lock, state, away time and prompt below (the screensaver's clock scene uses it by default) |
| `minimal` | Centred clock (and on the lock: state, away time and prompt) |
| `terminal` | Left-aligned monospace screen with a `~$ lock` / `~$ idle` line |
| `runic` | The minimal composition with a rune row; with Nirufont a Hávamál stanza carved in Nirufont Elderfuthark Carved over its Swedish text, a new one every five minutes (`quote_runes = false` turns that off) |
| `corner` | Clock top-left, away time at the bottom (prompt centred on the lock) |
| `demo` | Lock only (NIRULOCK 0.30.0 and later): the C64 demo lock screen, see [The demo layout](#the-demo-layout) |
| `attract` | Lock only (NIRULOCK 0.31.0 and later): an arcade cabinet in attract mode, NIRUX RAID plays itself, see [The attract layout](#the-attract-layout) |
| `satie` | Lock only (NIRULOCK 0.32.0 and later): a C64 tape loading screen of Erik Satie with Gymnopédie, see [The satie layout](#the-satie-layout) |
| `bbs` | Lock only (NIRULOCK 0.33.0 and later): NIRUX BBS, a dial-up bulletin board in ANSI art, see [The bbs layout](#the-bbs-layout) |
| `hacker` | Lock only (NIRULOCK 0.34.0 and later): the NIRUX intrusion console, a retro hacker's terminal left running, see [The hacker layout](#the-hacker-layout) |
| `jussi` | Lock only (NIRULOCK 0.35.0 and later): a 1950s radio broadcast with Jussi Björling and O helga natt, see [The jussi layout](#the-jussi-layout) |
| `hifi` | NIRULOCK 0.42.0 and later (also a screensaver scene): a 1970s hi-fi rack with VU needles that follow the music, see [The hifi layout](#the-hifi-layout) |
| `board` | NIRULOCK 0.42.0 and later (also a screensaver scene): a split-flap departure board, see [The board layout](#the-board-layout) |
| `noir` | NIRULOCK 0.42.0 and later (also a screensaver scene): a 1940s film noir room in the rain, see [The noir layout](#the-noir-layout) |
| `haxxrain` | NIRULOCK 0.44.0 and later (also a screensaver scene): NIRUX haxxrain, binary rain behind the chrome NIRUX logo with the prompt under it; silent, see [The haxxrain layout](#the-haxxrain-layout) |
| `haxxrain-calm` | The default (NIRULOCK 0.50.0, NIRUX 0.15.45); NIRULOCK 0.46.0 and later (also a screensaver scene, the default there too): haxxrain without the bands of text gliding by; the rain, the logo and the prompt with the clock; silent, see [The haxxrain layout](#the-haxxrain-layout) |
| `afkclock` | NIRULOCK 0.48.0 and later (also a screensaver scene): NIRUX afkclock, a big segment clock with the time away under it, then the logo and the prompt; silent, see [The afkclock layout](#the-afkclock-layout) |
| `ready` | NIRULOCK 0.49.0 and later (also a screensaver scene): NIRUX ready, an 8-bit home computer start screen with the password asked as a BASIC prompt; silent, see [The ready layout](#the-ready-layout) |

`show_hostname = true` shows the machine name under the clock (`hostname:~$ lock` in `terminal`); it is off by default. Colours always follow the active NIRUX theme on an opaque background; `[palette]` only overrides content colours.

## Music or quotes

`visual` decides what the `cava` layout shows where the spectrum is drawn:

| `visual` | Shows |
|---|---|
| `auto` | Default. The CAVA spectrum only while music or radio plays, otherwise a quote |
| `cava` | The spectrum alone (CAVA runs whenever the display is on) |
| `quotes` | Quotes only; CAVA never starts |
| `none` | Nothing; `visualizer = false` without `visual` also means this |

With `auto`, a small PulseAudio client (PipeWire works through `pipewire-pulse`) watches the playback streams. CAVA starts after about 300 ms of sound above a low threshold, so a silent idle stream never starts it, and stops after 5 s of silence; the quote fades out and the spectrum fades in. With the display off nothing runs at all: no CAVA, no audio monitor, no quote changes. The bars use the theme's focus colour.

`spectrum_source` decides where the spectrum comes from, in both lock.toml and screensaver.toml. `auto` (the default) uses NIRUAUVI's shared analysis service when the `niruauvi` extra is installed (it comes with NIRUAMP): no CAVA process, one capture shared with NIRUAMP and NIRUAUVI, and the bands arrive already levelled. Without NIRUAUVI, or when its service cannot start, CAVA is used as before. `niruauvi` and `cava` pin one source.

`spectrum_smoothing` decides how NIRUAUVI's spectrum moves, in both files (CAVA keeps its own smoothing). The spectrum is drawn at 60 frames a second while music plays, on the audio's own time line, and smoothed so that a beat shows at once while the small flicker of the analysis drifts. `calm` (the default) moves less from frame to frame than CAVA did and shows a beat about 40 ms after it sounds (CAVA about 90 ms); `balanced` keeps more of the music's detail; `direct` is the analysis almost as it is, with the least delay (about 27 ms). In silence nothing is drawn, as before.

CAVA, PipeWire/PulseAudio and `playerctl` (for the screensaver's artist and title line, `show_media = true`) are optional. Without CAVA the screens show quotes or nothing.

## Hávamál and other quotes

A quote changes every minute with a soft fade. The quotes are plain text files in `~/.config/niru/quotes/`, shared by the lock and the screensaver. Each `NAME.txt` is one collection. On first start the directory is created with:

| Collection | Contents |
|---|---|
| `havamal-en` | Hávamál in English (Bellows, 1923) |
| `havamal-sv` | Hávamál in Swedish (Brate, 1913) |
| `stoic-en` | Marcus Aurelius, Epictetus and Seneca in English |
| `stoic-sv` | The same passages in Swedish |

After that the directory is yours and is never written again. To get the built-in collections back, rename or remove the directory; it is recreated at the next start.

The format:

```text
# Lines starting with # are comments.
Quotes are separated by one or more blank lines.
A quote may span several lines.
-- A line starting with "-- " is the attribution
```

- **Add a quote:** write it in a collection with a blank line before and after.
- **Add a collection:** create another `.txt` file, for example `~/.config/niru/quotes/mine.txt`.
- **Choose collections:** set `quotes` in `lock.toml` and `screensaver.toml` (they can differ). `*` matches any text, `?` one character.

```toml
quotes = ["*"]                       # default: every collection
quotes = "havamal-sv"                # one collection
quotes = ["havamal-*", "stoic-en"]   # several
```

All selected quotes go into one shuffled pool: each is shown once before any repeats. If nothing usable is selected, the built-in collections are shown instead. To show no quotes, set `visual = "cava"` or `"none"`.

The old single file `~/.config/niru/quotes.txt` (NIRULOCK 0.19 and NIRUSCREENSAVER 0.11) is ignored if you never edited it; an edited one still counts as the collection `quotes`.

## Pause music

NIRULOCK plays music while the screen is locked. It is on by default (NIRULOCK 0.30.0 and later) but plays only for the lock reasons you allow, by default only a manual lock (Super+Escape, the launcher, Quick Settings or `niructl lock`), so an idle lock, a suspend, the lid or a script never starts music, and a laptop that locks itself during a meeting stays silent.

By default it plays the NIRUX music: twelve original chiptunes in minor keys made for NIRUX by [NIRUDEMO](#the-nirux-demo-and-music) (among them Bifröst, the NIRUX signature tune) and arrangements of Erik Satie's Gymnopédie No. 1 and Adolphe Adam's O helga natt, installed by NIRUX in `~/.local/share/nirux/music` as `nirux-1-ginnungagap.ogg` to `nirux-14-bifrost.ogg` (NIRULOCK 0.29.0 and later; before that the default folder was `~/Music/SID`). They play with `pw-play`, `ffplay` or `mpv`, whichever is installed.

To play your own C64 SID tunes instead, put the `.sid` files in a folder and name it as `folder`, for example `~/Music/SID`. They need `sidplayfp` (Debian and Void: `sidplayfp`; Arch: the AUR package `sidplayfp`). An HVSC `Songlengths.md5` in the folder (or its `DOCUMENTS` directory) gives each tune its real length. A folder may mix `.sid` files with `.ogg`, `.opus`, `.flac` and `.wav` files.

Change it in `~/.config/niruui/lock.toml`:

```toml
[pause_music]
enabled = true               # false turns the music off
shuffle = true               # false plays in natural order (1-, 2-, 10-)
# folder = "~/Music/SID"     # your own tunes instead of the NIRUX music
track_seconds = 180          # per SID tune without Songlengths.md5 (5 to 3600)
stop_on_display_off = true
on = ["manual"]              # reasons that play: manual, idle, suspend, script, session, unspecified
```

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `true` | Master switch |
| `shuffle` | `true` | Random order: a random first tune, every tune once per round, never the same twice in a row; SID tunes play their default subtune |
| `folder` | `"~/.local/share/nirux/music"` | Where the tunes are |
| `track_seconds` | `180` | SID tune length when `Songlengths.md5` does not know it; other files play to their end |
| `stop_on_display_off` | `true` | Stop when the display goes off |
| `on` | `["manual"]` | Lock reasons that may play |

Both `enabled = true` and a matching reason in `on` are needed. `dbus-monitor` is used to stop the music before suspend.

How it behaves:

- It waits 2 seconds after locking (up to 5 while a quiet stream exists) and starts only if no other audio played in that time.
- Tunes play shuffled (or in natural order, `1-`, `2-`, `10-`, with `shuffle = false`) and loop. A large collection, even a whole HVSC, never delays the lock: the folder is listed in the background for at most 1.5 seconds. A line under the clock names the tune (for the NIRUX music "♪ Ginnungagap · NIRUX 1"; for SID tunes the title, author and year from the SID header) and reminds you that `Esc` stops the music.
- With the spectrum shown, it visualises the tune.
- `Escape`, unlocking, suspend and (by default) the display going off stop it for the rest of that lock. After `Escape` the lock returns to quotes.
- The player is an ordinary child process with no input: nothing you type reaches it, and it cannot affect authentication.

If it does not start, `~/.local/state/nirulock/trace.log` says why (for example "other audio is playing" or "lock reason idle"). `nirulock --config` prints the effective pause music setting.

## The demo layout

`layout = "demo"` in `lock.toml` turns the lock screen into a small Commodore 64 style demo: a big chunky NIRUX logo, built from NIRUSID's own 8x8 pixel font, wobbles over moving raster bars and a starfield, and a sine scroller along the bottom carries the time, how long the screen has been locked, the tune that plays and a quote (the hostname too with `show_hostname = true`). While music plays the bars and the logo flash on the beat. The colours come from the active NIRUX theme on a black background.

The clock, the password prompt, the keyboard layout, Caps Lock and every failure message stay in the theme font in the calm black middle of the screen; a failed attempt also turns the bars to the warning colour. Every monitor shows the logo and the scroller. It animates at 25 frames a second (fewer on very large screens) and stops drawing when the display is off.

The scroller names the tune by artist and title only (`NOW PLAYING  NIRUX - GIMLE`), as its own segment after the quote, and the quote is in quotation marks with its source.

## The attract layout

`layout = "attract"` makes the lock screen an arcade cabinet nobody is playing. Like a Commodore 64 game left alone it shows its title screen, the high scores and a game that plays itself until GAME OVER, then starts again with a new game. NIRUX RAID is NIRULOCK's own shoot 'em up: a rune craft flown by a small AI over a river through a Norse forest, against wisps, drones, rune towers and longships. The picture is 320x200 pixels in 16 colours from the active theme, scaled up with sharp pixels inside a frame. The clock, password prompt and messages stay on black below it, and a failed attempt turns the frame to the warning colour. Typing never reaches the game. While pause music plays, the tune shows as `NOW PLAYING  ARTIST - TITLE` and explosions flash on the beat. It costs about 1 % of one core and draws nothing with the display off.

## The satie layout

`layout = "satie"` is a C64 game loading from tape, except that the game is Erik Satie. PRESS PLAY ON TAPE, SEARCHING, FOUND ERIK SATIE, and his portrait loads cell by cell while coloured loader stripes flicker in the border, until READY. It loads again every five minutes. The portrait is Henri Manuel's public domain photograph from about 1920, coloured from the active theme (the `niru-satie` theme gives it sepia). When NIRUX's Gymnopédie (`nirux-12-gymnopedie.ogg`) is installed it is this layout's pause music, played again and again, under the usual pause music rules. The prompt and messages stay on black below the picture.

## The jussi layout

`layout = "jussi"` is a radio broadcast from the 1950s, made for the Jussi theme (`niru-jussi-salvia-nocturne`) but drawn in the colours of any theme. A valve radio warms up, its needle sweeps the lit dial (Luxembourg, Motala, Oslo, Hilversum, Köpenhamn, Stockholm, Göteborg, Hörby) and settles on Stockholm, while the green magic eye narrows at each station. Above the radio a portrait of Jussi Björling builds up row by row in an oval, as a halftone print in six tones of the theme, then rests; the strip under the radio shows RADIOTJÄNST, the station or the tune, and the clock. It tunes in again every five minutes. When NIRUX's O helga natt (`nirux-13-ohelganatt.ogg`) is installed it is this layout's pause music, played again and again, under the usual pause music rules, and the magic eye pulses on the beat. A failed attempt makes the eye flicker in the warning colour. With reduced motion the tuned radio shows at once. The prompt and messages stay below the radio. It costs about 2 to 4 % of one core while it tunes in and well under 1 % at rest, and draws nothing with the display off. The portrait is made from the Jussi theme's wallpaper.

## The bbs layout

`layout = "bbs"` makes the lock screen a bulletin board from the dial-up modem days. The terminal resets the modem, dials (`ATDT`), and after RINGING and CONNECT 14400/ARQ/V42BIS the board streams in at 14400 bps: an ANSI Yggdrasil under the moon, the NIRUX logo over BULLETIN BOARD, a SYSTEM box (node, connection, date, time, time online, status), the MESSAGE OF THE DAY from the quotes, the playing tune as `NOW PLAYING  ARTIST - TITLE`, and a `LOGIN: SYSOP` / `PASSWORD:` prompt that follows `prompt_echo`. A status bar at the bottom has modem lights that blink as you type. A wrong password shows ACCESS DENIED. Any key skips the call. Every five minutes the line drops (NO CARRIER) and it calls again with a new message, unless you are typing or a login failed. When pause music plays (by default only for a manual lock), a quiet SID style modem handshake plays first, then the music. The 16 ANSI colours come from the active theme, nothing private is shown (the login is always SYSOP), and with reduced motion on (`[motion] reduced` in the NIRUX appearance) the board shows at once without blinking or redialling. It costs well under 1 % of one core.

## The hacker layout

`layout = "hacker"` makes the lock screen a hacker's terminal that was left running. On lock it boots the NIRUX intrusion console: `[ OK ]` lines for ICE BREAKER, KEYRING and CLOAK, `> HANDSHAKE BIFROST/7`, `> TRACE YGGDRASIL --DEEP`, a burst of hex dump and the DECRYPTING and UPLINK bars, then `PASSPHRASE REQUIRED.` Then the panes open: MEMORY (a scrolling hex dump), TRACE (a turning wire-frame globe of the nine realms with a trace hopping between them), PACKET SNIFFER (made-up traffic between the realms), CLOCK (dot-matrix digits and how long the console has been sealed), INTERCEPT (a quote as the message of the day, a new one every five minutes unless you are typing) and SIGNAL (a carrier wave, or a spectrum that follows the pause music, with `NOW PLAYING  ARTIST - TITLE`). You type at `ENTER PASSPHRASE:`, which follows `prompt_echo`; typing skips the boot. A wrong passphrase shows a big ACCESS DENIED box with a short glitch in the warning colour, and the failed attempts are counted. Everything is drawn in the theme's colours (a green theme gives green phosphor, `niru-satie` sepia) with light CRT scanlines. The node names are Norse and made up; nothing private is shown. It has no sound of its own; the pause music plays under the usual rules. With reduced motion (`[motion] reduced` in the NIRUX appearance) it is a still console that changes once a minute. It costs well under 1 % of one core.

## The hifi layout

`layout = "hifi"` (NIRULOCK 0.42.0 and later) is a 1970s hi-fi rack in the colours of your theme: a stereo amplifier with two backlit VU meters and PEAK lamps, and under it a cassette deck with a tape counter, a PLAY lamp and piano keys. No real brand is shown. The two needles follow the left and right channel of whatever plays, taken from NIRUAUVI, and move like real meters: about 300 ms to reach a level, with a slight overshoot, at 60 frames a second. A PEAK lamp lights on a loud peak. While music plays the PLAY key is down and the cassette's reels turn; the label shows the pause music's tune. In silence everything rests and nothing is drawn. Without NIRUAUVI the needles stay on their pins (the CAVA spectrum is mono and is never shown as two channels). A failed attempt lights the lamps in the warning colour. It costs nothing in silence and about 10 % of one core while the needles move.

## The board layout

`layout = "board"` (NIRULOCK 0.42.0 and later) is a mechanical split-flap departure board. Its rows show NIRUX with the date and the clock, AWAY SINCE (when the screen locked), NOW PLAYING, NEXT (your next meeting from the calendars in NIRUBAR, read from NIRUBAR's cache; the lock never fetches a calendar itself) and a Hávamál quote from your quote collections, changed every three minutes. When a row changes its letters fall flap by flap in a short cascade. The labels are in Swedish (BORTA SEDAN, SPELAS NU, NÄSTA, MÖTE 14:00) when your language is Swedish, in English otherwise.

By default the board is private: it shows only times and generic words, `MEETING 14:00` and `MUSIC PLAYING`, never a meeting's title or a song's name. To show the titles:

```toml
[board]
show_details = true    # meeting titles and track names (default false)
flap_sound = false     # true: the flaps rattle quietly when a row changes
```

The screensaver's `board` scene follows the same `show_details` and is always silent. At rest the board costs nothing; it draws only while flaps fall.

## The noir layout

`layout = "noir"` (NIRULOCK 0.42.0 and later) is a scene from a 1940s film noir in black and white: a dark office at night, rain running down the window with a blurred city and a buzzing hotel sign behind it, the stripes of the venetian blinds on the wall and, now and then, the lights of a passing car sweeping slowly across the room. A quote is typed out on the wall by a typewriter, held, faded and followed by the next. Film grain, a faint flicker and a soft vignette finish the picture; a failed attempt is a flash of lightning. The clock and prompt sit below the frame. It runs at 24 frames a second and costs about 7 to 18 % of one core while the display is on.

The room is silent by default. For rain:

```toml
[noir]
rain_sound = true      # a quiet rain loop while locked (default false)
```

The rain follows the pause music's rules: it plays only for the lock reasons in `[pause_music] on` (by default when you lock by hand), stops when you unlock or the display goes off, and replaces the pause music on this layout. It never plays SID tunes. The screensaver's `noir` scene is always silent.

hifi, board and noir draw nothing with the display off, show a still picture with reduced motion (`[motion] reduced`) and keep that still picture under `battery_saver` instead of switching to `minimal`.

The bbs and hacker screens show Å, Ä and Ö (and É and Ü) in quotes and song titles since NIRULOCK 0.34.0.

## The haxxrain layout

`layout = "haxxrain"` (NIRULOCK 0.44.0 and later), shown as "NIRUX haxxrain" in the pickers, is a digital rain of NIRUX's own. Every column rains bits, 0 and 1 in the suite's monospace font (Nirufont Mono when installed), and the bits are real ASCII: each drop spells, from the top down and eight bits a character, one of the scene's texts. On the lock these are "NIRUX", "A MINIMAL X11 DESKTOP" and the time away from the keyboard, such as "AFK 17 MIN" (the prompt shows the clock already); the screensaver adds the clock (HH:MM). From NIRULOCK 0.45.0 and NIRUSCREENSAVER 0.28.0 (NIRUX 0.15.28) the host name is never shown, in the bits or in the bands. Columns differ in speed, length and brightness. A drop's head is nearly white and its tail fades through the theme's accent to a dark ground, so the rain takes the theme's colour (the NIRUX amber when the accent is grey).

Now and then one band of the rain locks: the rain there dims, the bits resolve into one of the texts in the NIRUX 8x8 retro font, it glides slowly sideways for about nine seconds and dissolves back into bits. Only one text shows at a time. `show_hostname` is still accepted in `lock.toml` and `screensaver.toml` (other looks use it), but haxxrain ignores it.

The AFK time counts from the last real input, not from when the screensaver or the lock started: when NIRUIDLE starts the screensaver it already says at least `AFK 15 MIN`, and it keeps counting through the idle lock (NIRUIDLE passes the moment in `NIRU_LAST_INPUT`). After a lock by hand it counts from the last input before the lock. It reads `AFK 17 MIN` under an hour and `AFK 1 H 05 MIN` from one hour up.

The chrome NIRUX logo of the login screen's `chrome` look stands in the middle: it forms out of the rain when the screen locks, and a glint sweeps across it every twenty seconds. Under it, in the same retro font, are the tagline, the clock, the date, the password field (with the keyboard layout and a blinking block cursor) and the status lines for a wrong password, the failed attempts and Caps Lock, with the rain dimmed behind them. Other monitors show the rain and the logo.

The layout is completely silent: no pause music, no typing click and no lock, unlock or failure sound. It draws 15 frames a second and only the cells that change, nothing while the display is off, and a still rain with reduced motion (`[motion] reduced`) or under `battery_saver`. The screensaver scene `haxxrain` is the same picture without the prompt; there the logo dissolves into the rain every 150 seconds and forms again at another place, so nothing stays on the same pixels (once a minute with `reduced_motion = true`). Try it with `niruscreensaver --preview haxxrain`.

`layout = "haxxrain-calm"` (NIRULOCK 0.46.0 and NIRUSCREENSAVER 0.29.0 and later, NIRUX 0.15.32), shown as "NIRUX haxxrain calm", is the same rain and logo in the same theme colours without the bands: nothing glides by. On the lock the tagline, the clock, the date and the password field stand under the logo as in `haxxrain`; the other monitors, and the screensaver scene `haxxrain-calm`, show the clock under the logo, forming, dissolving and moving with it. Try it with `niruscreensaver --preview haxxrain-calm`.

Both draw each frame one frame ahead and hand it to the X server through shared memory (MIT-SHM), so a slow CPU, such as a laptop on battery in its power saver, keeps the even 15 frames a second (NIRUX 0.15.32 and later). Nothing changes in how they look, and a remote display without shared memory gets the same picture the old way.

Since NIRUX 0.15.33 the hifi, board and noir layouts and scenes, and the demo (`nirudemo`), send their frames through shared memory the same way: fewer wake-ups and fewer late frames on a slow CPU, the same pixels. `NIRU_NO_SHM=1` in the environment turns shared memory off for all of them.

## The afkclock layout

`layout = "afkclock"` (NIRULOCK 0.48.0 and NIRUSCREENSAVER 0.31.0 and later, NIRUX 0.15.34), shown as "NIRUX afkclock", is a big segment clock: the time as HH:MM, about two thirds of the screen wide, in the dim glow of an old phosphor display. Scanlines run across it, the unlit segments show faintly behind the lit ones, and the colon blinks once a second. Under the clock stands the time away from the keyboard, `AFK 00:42` (hours and minutes since the last input before the lock or the screensaver). Under that, on the lock's monitor, come the chrome NIRUX logo and the prompt as in `haxxrain-calm` (tagline, date and password field; the big clock replaces the small one). The other monitors, and the screensaver scene `afkclock`, show the logo above the clock instead.

Four styles, set in `[afkclock]`:

| `style` | Look |
|---|---|
| `vfd` (default) | Cyan green, like a vacuum fluorescent display |
| `amber` | Amber phosphor |
| `flip` | Split-flap cards: each digit on a card with a split across the middle; when the minute changes, the cards that change turn over in about 0.4 seconds |
| `accent` | Phosphor in the active theme's accent colour |

```toml
layout = "afkclock"

[afkclock]
style = "flip"   # vfd, amber, flip or accent
afk = true       # false hides AFK 00:42
```

The screensaver reads its own `[afkclock]` in `screensaver.toml`, so the lock and the screensaver can have different styles. Both are also in NIRUSETTINGS (Lock screen > afkclock layout, Screensaver > afkclock scene) and in the launcher's Screensaver view.

The layout is silent and nearly free: it draws only what changes. The background, the faint segments and the logo are drawn once; after that the colon's two dots change twice a second, the digits and the time away once a minute, and a turning card for a few frames. With reduced motion (`[motion] reduced`, or `battery_saver` on battery) the colon stays lit and the cards change without turning, so the screen changes once a minute. Every ten minutes the clock moves a few pixels, so no segment burns in on the same pixels. Measured in a private X server at 1920x1200, limited to a quarter of one core like a laptop's power saver, the lock uses 0.15 to 0.5 % of a core and wakes about twice a second, against 2.4 to 4.5 % and about 20 wake-ups a second for `haxxrain-calm`. Try it with `niruscreensaver --preview afkclock`.

## The ready layout

`layout = "ready"` (NIRULOCK 0.49.0 and NIRUSCREENSAVER 0.32.0 and later, NIRUX 0.15.36), shown as "NIRUX ready", is the start screen of an 8-bit home computer, drawn from scratch for NIRUX: a wide border in the theme's accent around a 40 x 25 text screen in the theme's dark background, the text in the theme's foreground, in the NIRUX 8x8 pixel font. At the top the NIRUX logo stands in block graphics, under it the start text:

```text
      **** NIRUX BASIC V0.15 ****
 64K RAM SYSTEM  38911 BYTES FREE
READY.
PRINT TI$:PRINT AFK$
15:42:07
AFK 00:42
READY.
LOGIN NIRU
PASSWORD? ********_
```

The small program prints the time, which counts every second, and the time away from the keyboard (hours and minutes since the last input before the lock). The password is asked as a BASIC prompt with a blinking block cursor: `LOGIN` with your user name, then `PASSWORD?` with a star per character. A wrong password prints `?SYNTAX ERROR` and `READY.`; Caps Lock, failed attempts and messages from the system print in the same style (`?CAPS LOCK IS ON`). With several keyboard layouts the current one stands at the right of the `LOGIN` line. The version in the banner is the installed NIRUX's. The other monitors show the same screen without the prompt.

The screensaver scene `ready` types instead of asking: once a minute it clears the screen under `READY.`, types `LIST` (a small program appears), then `RUN`, which prints the time, the time away and the day's quote from your quote collections (`quotes`, the same one all day), then `READY.` and the cursor blinks. When the text runs past the bottom it scrolls like the old machines. Lock and screensaver draw the same border, logo and banner to the pixel, so when the lock follows the screensaver only the lines under `READY.` change.

Settings, in `[ready]` of `lock.toml` (the screensaver reads its own `[ready]` in `screensaver.toml`):

| Key | Default | Meaning |
|---|---|---|
| `palette` | `"theme"` | `theme` (the accent as the border, the theme's background and text), `classic` (light blue on dark blue), `amber`, `green` or `mono` |
| `border` | `"wide"` | `wide`, `narrow` or `off` |
| `crt` | `"subtle"` | `subtle` (a slight curvature, light scanlines, darker corners), `strong` (more of each) or `off` (sharp square pixels) |
| `logo` | `true` | `false` leaves out the NIRUX logo; the text moves up |
| `afk` | `true` | `false` leaves out the time away (`PRINT TI$` only) |
| `banner` | `""` | The first line, at most 38 characters; empty is `**** NIRUX BASIC V0.15 ****` |
| `real_figures` | `false` | `true` shows this machine's memory and uptime instead of `64K RAM SYSTEM  38911 BYTES FREE` |

```toml
layout = "ready"

[ready]
palette = "classic"
crt = "off"
```

The layout is silent and nearly free: the screen is kept as text cells, and only the cells that change are drawn: the time each second and the cursor's blink, both on the second, so the lock wakes twice a second; a typed character; a printed line. The CRT look is computed only for those few cells. Every ten minutes the screen moves by one pixel of the font, the same in the lock and the screensaver, so nothing burns in. With reduced motion (`[motion] reduced`, or `battery_saver` on battery) the cursor stays lit and the screensaver prints its program at once. Measured in a private X server at 1920x1200, limited to a quarter of one core, the lock used under 0.1 % of a core and woke twice a second. Try it with `nirulock --preview` (after setting the layout) or `niruscreensaver --preview ready`.

## Layout switches

Some layouts have a part that moves now and then; each can be turned off in its own table of `lock.toml` (NIRULOCK 0.49.0 and later). Everything is on by default, so the layouts look as before.

| Key | Default | What `false` does |
|---|---|---|
| `show_afk` | `true` | Hides the time away under the prompt in the layouts with a prompt block (`cava`, `minimal`, `terminal`, `runic`, `corner`, `ascii`, `ascii-cava`, `demo`, `attract`, `satie`, `jussi`, `hifi`, `board`, `noir`); `afkclock` and `ready` have their own `afk` |
| `[ascii] scanlines` | `true` | `ascii` and `ascii-cava` draw a large banner without the dark scanline through every third pixel row |
| `[hacker] scanlines` | `true` | `hacker` draws its screen lines plain |
| `[hacker] boot` | `true` | `hacker` opens its panes at once, without the boot sequence |
| `[bbs] dial` | `true` | `bbs` shows the board at once instead of dialling and streaming it in |
| `[bbs] redial` | `true` | `bbs` stays connected instead of dropping the line (NO CARRIER) and calling again every five minutes |
| `[jussi] retune` | `true` | `jussi` tunes the radio once instead of again every five minutes |
| `[satie] reload` | `true` | `satie` loads the picture from tape once instead of again every five minutes |

```toml
layout = "bbs"

[bbs]
redial = false
```

## Preview the lock screen

`nirulock --preview` (NIRULOCK 0.49.0 and later) shows the lock screen with your settings in an ordinary window. It never locks: no keyboard or pointer grab, no password check, no sound or pause music. Typing shows the echo and Enter shows the wrong password look; Escape, a click or closing the window ends it. `--config-file PATH` takes the settings from another file, a complete lock.toml; a value the lock would refuse is named and the preview exits 2.

```sh
nirulock --preview
nirulock --preview --config-file ~/try-lock.toml
```

In NIRUX Settings (NIRUSETTINGS 0.16.0 and later) the Lock screen section shows each layout's own settings only while that layout is chosen (the ready, afkclock, board, noir, hacker, bbs, ascii, satie and jussi groups); a note at the end of the section says how many are hidden, and search still finds them. The Screensaver section does the same for the scenes, the shuffle list and the photo settings. **Preview** (`p` on the layout row, or on a layout in its picker) writes the settings as they stand in the window, saved or not, to a private file and runs `nirulock --preview --config-file` on it. With an older NIRULOCK it says so and runs nothing.

## The NIRUX demo and music

NIRUDEMO is the NIRUX easter egg: a demoscene demo in the spirit of the home computer and console intros of the 1980s and 1990s, drawn at 320 by 180 pixels and scaled up with sharp pixels, in the colours of the active theme, with its own music.

| Keys / command | Effect |
|---|---|
| `Super+Alt+D` | Play the demo on every screen. Any key or click ends it |
| `demo` in the launcher (`Super+P`) | The same |
| `demos` in the launcher, or `nirulauncher --demos` | The Demos view: every demo with its length; `Enter` plays one |
| `nirux demo [N\|KEY]` | Play demo N or KEY (default the first, `epic-wm`) |
| `nirux demo list` / `nirux demo songs` | The demos, and the NIRUX music |
| `scene = "demo"` in `screensaver.toml` | The demo as the screensaver, silent and in a loop |

Demo 1 is **NIRUX - DEMO I - THE EPIC WM** (key `epic-wm`, NIRUDEMO 0.4.0 and later), about three minutes on its own tune, Bifröst. Binary rain in the theme colours falls into the chrome NIRUX logo of the lock screen and the `haxxrain` screensaver (the same logo, silver above and the theme's accent below, or the NIRUX amber when the accent is grey); then copper bars pulse behind the logo while a sheen sweeps across it, a starfield and a sine scroller ("NIRUX, A MINIMAL X11 DESKTOP" and the greetings, from the machine it runs on) carry the logo bouncing on the beat, it floats through the calm bridge, shakes on the snare roll of the build, flashes on the key change, and ends in full glory with the title card before it fades to black where the music loops. The demo follows the sections and drums of the music. When you start the demo yourself (`nirudemo`, `Super+Alt+D` or the launcher) the music plays even while Do Not Disturb is on, because DND is for notifications (NIRUDEMO 0.4.1 and later); the screensaver's `demo` scene stays silent while DND is on, and `--silent` always turns the music off. The demo ends at once if the screen locks.

The first demo, Ginnungagap, is retired in NIRUDEMO 0.4.0 (its song stays): `nirux demo ginnungagap` and a saved setting that names it play demo 1 instead.

The NIRUX music (the default pause music above) is fourteen pieces. Eleven are originals of about two minutes each: Ginnungagap, Yggdrasil, Hel, Fimbulvetr, Mimir, Surtr, Norns, Nidhogg, Vanaheim, Ragnarok and Gimle, in minor keys, between dark ambient, the C64 sound (fast arpeggios, pulse bass, vibrato and echo) and calm pieces in the spirit of Erik Satie. The twelfth is Gymnopédie: Erik Satie's Gymnopédie No. 1 (1888, public domain) arranged for NIRUX in the SID sound as a seamless loop of about three and a half minutes (`nirux-12-gymnopedie.ogg`, NIRUDEMO 0.2.0 and later). The thirteenth is O helga natt: Adolphe Adam's Cantique de Noël (1847, public domain), Jussi Björling's Christmas song, arranged in the SID sound as a seamless four minute loop (`nirux-13-ohelganatt.ogg`, NIRUDEMO 0.3.0 and later). The fourteenth is **Bifröst** (`nirux-14-bifrost.ogg`, NIRUDEMO 0.4.0 and later), the NIRUX signature tune and the music of demo 1: an original piece in the style of the C64 game music of the mid 1980s for strictly three SID voices (a lead with delayed vibrato and slides, a bouncing pulse bass with octave jumps, fast chord arpeggios through a filter sweep, and drums made by switching waves on the bass and arpeggio voices), E minor at 140 BPM with a key change up for the last part, about three minutes and a seamless loop. Any music player plays the files in `~/.local/share/nirux/music`.

## Lock settings

`~/.config/niruui/lock.toml` (every key optional):

| Key | Default | Meaning |
|---|---|---|
| `layout` | `"haxxrain-calm"` | `haxxrain-calm` (the default from NIRULOCK 0.50.0; `ascii-cava` before), `ascii-cava`, `ascii`, `cava`, `minimal`, `terminal`, `runic`, `corner`, `demo`, `attract`, `satie`, `bbs`, `hacker`, `jussi`, `hifi`, `board`, `noir`, `haxxrain`, `afkclock`, `ready` |
| `visualizer` | `true` | `false` keeps the layout without the spectrum |
| `visual` | `"auto"` | `auto`, `music`, `cava`, `quotes`, `none` (`auto` in `ascii-cava`: the spectrum while music plays, otherwise nothing) |
| `spectrum_source` | `"auto"` | `auto` (NIRUAUVI when installed, else CAVA), `niruauvi`, `cava` |
| `spectrum_smoothing` | `"calm"` | How NIRUAUVI's spectrum moves: `calm`, `balanced`, `direct` |
| `quotes` | `["*"]` | Collections by name or pattern |
| `prompt_echo` | `"count"` | `count` or `pulse` |
| `show_hostname` | `false` | Machine name under the clock (not in haxxrain) |
| `font_size` | `22.0` | Text size (the NIRUX appearance font size when unset) |
| `font_path`, `rune_font_path` | unset | Specific font files; by default the clock is in Nirufont Mono, quotes in Nirufont Sans, runes in Nirufont Elderfuthark Carved (then Noto Sans Runic), with the older fonts as fallback |
| `quote_runes` | `true` | The `runic` layout carves the Hávamál stanza in runes over its text (NIRULOCK 0.43.0, NIRUSCREENSAVER 0.26.0). The runes are a letter-for-letter Elder Futhark transliteration: å as ᚨ, ä as ᛖ, ö as ᛟ, th as ᚦ, ng as ᛜ, ᛫ between words |
| `[pause_music]` | on for manual locks | See above |
| `[board] show_details` | `false` | `true` shows meeting titles and track names on the board layout |
| `[board] flap_sound` | `false` | `true` lets the board's flaps rattle quietly |
| `[noir] rain_sound` | `false` | `true` plays a quiet rain loop on the noir layout (pause music rules) |
| `[afkclock] style` | `"vfd"` | The afkclock layout's clock: `vfd`, `amber`, `flip` or `accent` |
| `[afkclock] afk` | `true` | `false` hides the time away (AFK 00:42) under the afkclock |
| `[ready] palette`, `border`, `crt`, `logo`, `afk`, `banner`, `real_figures` | `"theme"`, `"wide"`, `"subtle"`, `true`, `true`, `""`, `false` | The ready layout, see [The ready layout](#the-ready-layout) |
| `show_afk` and the layout switches | `true` | See [Layout switches](#layout-switches) |
| `[palette]` | theme | `background`, `foreground`, `muted`, `border`, `focus`, `warning` |

```sh
nirulock --config     # print the effective settings
nirulock --preview    # the lock screen in a window, see Preview the lock screen
nirulock --version
```

From NIRULOCK 0.42.1 and NIRUSCREENSAVER 0.25.1, `--config` exits 1 when
lock.toml or screensaver.toml holds a value that cannot be used (an unknown
layout name, for example), and names the key, the value and what is
allowed. `nirux doctor` reports it. Unknown keys are only listed as "unknown
keys (ignored)". A lock with a bad value still locks, with the default for
that key, and the screensaver still runs.

### haxxrain-calm by default

From NIRUX 0.15.45 (NIRULOCK 0.50.0, NIRUSCREENSAVER 0.33.0) the lock screen
and the screensaver are NIRUX haxxrain calm by default: binary rain in the
theme's accent behind the chrome NIRUX logo, with the clock under it, silent
and frugal, see [The haxxrain layout](#the-haxxrain-layout). A new
installation gets it from the programs' own defaults. Like every haxxrain
layout it is completely silent: no pause music on a manual lock and no typing
click. Choose a layout with sound, such as `ascii-cava` or `cava`, to have
them back.

Updating to NIRUX 0.15.45 sets `layout` in `~/.config/niruui/lock.toml` and
`scene` in `~/.config/niruui/screensaver.toml` to `haxxrain-calm` once, on
every machine and for every user, where the file has another value. Only
that line changes (a repeated key becomes one line); every other setting
and comment stays. The files as they were are kept beside them as
`lock.toml.bak-haxxrain-calm-0.15.45` and
`screensaver.toml.bak-haxxrain-calm-0.15.45`; copy one back to return. A
file without the key, or without a file, needs nothing. After that first
update a layout or scene you choose (in NIRUX Settings, the launcher's
Screensaver view, `niruscreensaver --set scene NAME` or
`nirux fleet set lock.layout NAME`) is never changed again. A lock already on
the screen keeps its look until it is unlocked; the next lock and screensaver
read the new files.

Since NIRUX 0.15.46 (NIRULOCK 0.51.0, NIRUSCREENSAVER 0.34.0) haxxrain calm
also shows the time away under the clock: `AFK 00:42`, hours and minutes
since the last key or mouse movement, in the clock's font and a dimmer tone,
as the `afkclock` layout counts it. It changes once a minute. On the lock it
stands still under the clock; on the screensaver it moves only together with
the logo and the clock, every 150 seconds. `show_afk = false` in `lock.toml`
leaves it out on the lock. The login screen has the same look without the
time away (see [the login screen look](08-themes-and-wallpapers.md#haxxrain-calm-at-login-by-default)).

### NIRUX ascii on the lock screen

The lock screen looked like an old terminal by default from NIRULOCK 0.28.0
to 0.49.0 (`ascii-cava`; choose it with `layout = "ascii-cava"`). When the screen locks, the NIRUX banner is typed
out slowly on every monitor, one `#` at a time, with "A MINIMAL X11 DESKTOP"
under it and a block cursor that blinks after the line when the text is done.
The character just typed glows white and settles into the theme's accent
colour (the text colour when the accent is too dim on black); a large banner
has a dark scanline through every third pixel row. On the monitor with the
prompt, the CAVA spectrum, as wide as the banner, shows under the text while
music plays; then the clock, the password entry and the away time. You can
type your password at once: the typing never holds the prompt up.
Music starting during the typing no longer shifts the last rows of the banner
about a character to the right until Escape (NIRULOCK 0.42.2 and later); the
screensaver's `ascii` banner sits on the same pixels (NIRUSCREENSAVER 0.25.2).

| `layout` | Looks like |
|---|---|
| `ascii-cava` | The banner, the spectrum while music plays, the prompt (the default from 0.12.299 to 0.15.44) |
| `ascii` | The banner and the prompt, no spectrum |
| `cava` | The large clock above the spectrum or a quote (the default before 0.12.299) |

Switch in `~/.config/niruui/lock.toml`, or on every machine at once:

```sh
nirux fleet set lock.layout cava         # back to the spectrum and quotes
nirux fleet set lock.layout ascii-cava   # NIRUX ascii again
nirux fleet set lock.layout haxxrain-calm   # the default
```

```toml
layout = "cava"
```

The next lock uses the new layout; nothing needs a restart.

## Screensaver settings

`~/.config/niruui/screensaver.toml` (every key optional):

| Key | Default | Meaning |
|---|---|---|
| `scene` | `"haxxrain-calm"` | `haxxrain-calm` (the default from NIRUSCREENSAVER 0.33.0; `clock` before), `clock`, `photos`, `dark`, `dark-sid`, `ascii`, `ascii-sid`, `demo`, `c64`, `c64-sid`, `hifi`, `board`, `noir`, `haxxrain`, `afkclock`, `ready` or `shuffle`; see [Choose a scene](#choose-a-scene) |
| `shuffle` | `["clock", "photos", "dark"]` | The scenes `shuffle` picks from |
| `photos_folder` | `"~/Pictures/Wallpapers/NIRU"` | Pictures for `photos` |
| `photos_seconds` | `20` | Seconds per photo, 5 to 3600 |
| `layout` | `"cava"` | The clock scene's layout, as for the lock |
| `visualizer`, `visual`, `quotes`, `spectrum_source`, `spectrum_smoothing` | `true`, `"auto"`, `["*"]`, `"auto"`, `"calm"` | As for the lock |
| `show_media` | `true` | Artist and title of the playing track under the spectrum (needs `playerctl`) |
| `font_size` | `22.0` | Text size |
| `clock_size` | `88.0` | Clock size |
| `show_away_after_seconds` | `60` | When the away time appears |
| `dismiss_on_motion` | `false` | Dismiss after 24 px of pointer motion |
| `reduced_motion` | `false` | No 300 ms fade-in, no photo drift or crossfade, the dark line moves once a minute |
| `show_hostname` | `false` | Machine name under the clock (not in haxxrain) |
| `[afkclock] style`, `[afkclock] afk` | `"vfd"`, `true` | The afkclock scene's clock style and time away, as for the lock |
| `[ready] palette`, `border`, `crt`, `logo`, `afk`, `banner`, `real_figures` | as for the lock | The ready scene, see [The ready layout](#the-ready-layout) |
| `follow_lock` | `false` | `true`: when the lock's layout has a matching scene, show that scene with the lock's own settings for it, so the screensaver and the lock look the same (NIRUSCREENSAVER 0.32.0); see [Follow the lock's look](#follow-the-locks-look) |

### Follow the lock's look

With `follow_lock = true` in `screensaver.toml` (NIRUSCREENSAVER 0.32.0 and later, off by default) the screensaver shows the scene that matches the lock's layout in `lock.toml`, with the lock's own settings for it (`[afkclock]`, `[ready]`), so the step from the screensaver to the lock is quiet: `ascii-cava` and `ascii` give `ascii`, `demo` gives `c64`, and `hifi`, `board`, `noir`, `haxxrain`, `haxxrain-calm`, `afkclock` and `ready` give the scene of the same name. Any other lock layout leaves `scene` as it is. NIRUX Settings has it in the Screensaver section, and the launcher's Screensaver view as a "Follow the lock" row.

## Troubleshooting

- **The right password is rejected.** Check the layout shown next to the prompt and the Caps Lock indicator. A PAM lockout message appears under the prompt.
- **The screensaver never appears.** Run `niructl timing show` and `niructl idle status`, or look at the bar's eye (`awake`); keep awake, studio mode or a program's request (an `app inhibit:` line, for example a playing video) stops it. `niructl idle ignore APP` lets the screen sleep in spite of that program's current request. The session log `~/.local/state/niruwm/session.log` has the `niruidle:` lines.
- **No spectrum.** CAVA is not installed, `visual` is `quotes` or `none`, or (with `auto`) nothing plays loud enough.
- **No pause music.** Check `enabled = true`, the reason in `on`, `sidplayfp` and the `.sid` files, then read `~/.local/state/nirulock/trace.log`.
- **The screen does not lock by itself.** The lock comes `screensaver_timeout` + `lock_after_screensaver` minutes after the last input (20 with the defaults, 17 on battery). Shorten it with `niructl timing set lock_after_screensaver 5`, or lock as the screensaver starts with `0`. Video players and calls can keep the session awake.
- **Suspend does not happen after `Super+Shift+Escape`.** The lock could not prove it holds the keyboard, so suspend was refused.
- X11 cannot fully isolate a lock screen from hostile programs on the same display.

## See also

- [10-sound-notifications-studio.md](10-sound-notifications-studio.md)
- [08-themes-and-wallpapers.md](08-themes-and-wallpapers.md)
- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [13-troubleshooting.md](13-troubleshooting.md)
- [14-configuration-reference.md](14-configuration-reference.md)
