# Sound, notifications and studio mode

This chapter covers volume, outputs and the microphone, NIRUIO (every device, program and camera, and the sound doctor), media keys, the NIRUX event sounds, notifications and Do Not Disturb (NIRUNOTIFY), and the session modes that keep the screen awake or silence the desktop: keep awake, the desktop modes (default, meeting, focus, strict focus, studio, evening, present, game and your own), and studio mode for recording. Bluetooth, power profiles, the battery, hibernation and the keyboard lighting are at the end.

## Change the volume

| Keys | Action |
|---|---|
| `XF86AudioRaiseVolume` | Volume up 5 % (also unmutes), stops at 100 % |
| `XF86AudioLowerVolume` | Volume down 5 % |
| `XF86AudioMute` | Mute or unmute the output |
| `XF86AudioPlay` / `XF86AudioPause` | Play or pause (`playerctl play-pause`) |
| `XF86AudioNext` / `XF86AudioPrev` | Next / previous track (`playerctl`) |

The volume keys use `wpctl` on the default sink (with an `amixer` fallback), show the level in the NIRUNOTIFY OSD and play a short tick whose pitch follows the new level. At 0 % or 100 % a duller bump tells you the key cannot go further, and the OSD bar lights up briefly.

The OSD (volume and brightness keys) is a small box low in the middle of the focused screen: an icon, the name, the value in large type and a level bar in the theme's accent colour that glides to the new level. Holding a key keeps the same box; when the sound is muted it shows `Muted` with the last level greyed out. It goes away about a second after the last press and is never shown over the lock screen. The play keys need `playerctl` and a player that speaks MPRIS.

From a terminal or a script:

```sh
niructl audio volume up      # +5 % on the default output
niructl audio volume down    # -5 %
niructl audio mute           # toggle mute on the default output
```

In the bar, scroll on the `volume` module to change the level, right-click to mute, and middle-click to mute the microphone. See [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md).

## Choose the output and the input

`niructl audio` talks to WirePlumber (`wpctl`). Devices are selected by their numeric ID, not by name, because two identical devices can be connected at the same time.

```sh
niructl audio status           # outputs, inputs and the microphone reading
niructl audio status --json
niructl audio outputs          # list outputs; * marks the default
niructl audio outputs --json
niructl audio sources          # list inputs; * marks the default
niructl audio sources --json
niructl audio output 52        # make output 52 the default
niructl audio output next      # cycle to the next output
niructl audio source 61        # make input 61 the default
niructl audio source next      # cycle to the next input
```

`niructl audio input ID|next` is the same as `source`.

To pick a device from a list instead, open the launcher's sound view with `nirulauncher --sound` (outputs, inputs, active streams and event sounds) or `nirulauncher --microphone`. See [05-launcher.md](05-launcher.md).

## Use the microphone

```sh
niructl audio mic-status            # mute state and gain of the default input
niructl audio mic-status --json
niructl audio mic-mute              # toggle (the default)
niructl audio mic-mute on           # mute
niructl audio mic-mute off          # unmute
niructl audio mic-level up          # +5 % input gain
niructl audio mic-level down        # -5 %
niructl audio mic-level set 70      # 0 to 100
```

Changing the gain never unmutes a muted microphone, and the gain is capped at 100 %.

To check that the microphone works and is not clipping, record a short test:

```sh
niructl audio mic-test              # 5 seconds
niructl audio mic-test 10           # 1 to 15 seconds
niructl audio mic-test --json
niructl audio mic-test 5 --keep     # keep the WAV file and print its path (with --json)
```

The test records through `pw-record` (or `arecord` when PipeWire is missing) and prints the peak and RMS level in dBFS, whether it clipped, and a verdict. The recording is deleted afterwards unless you pass `--keep`.

The bar's `microphone` module shows the input state: right-click mutes, scroll changes the gain, middle-click opens the source selector.

## NIRUIO: devices, programs, cameras and the sound doctor

*(NIRUIO 0.2.0)*

NIRUIO ("niru in out") is the sound tool of NIRUX: one terminal window with every output, input, program and camera, what WirePlumber remembers, and a doctor that explains silence. Open it with `Super+Shift+A`, the **Open NIRUIO** row of the launcher's sound view (`nirulauncher --sound`) or the actions view, or from a terminal:

```sh
niruio                    # the interface, on the Out tab
niruio cameras            # on a tab: out, in, apps, cameras, cards
niruio --tab doctor       # saved and doctor need --tab (they are also commands)
niruio --window           # in its own floating window, what Super+Shift+A runs
```

The window floats and is centred. Everything works with the keyboard and the mouse: click a tab or a row, click a volume bar to set it, scroll to change, right-click to mute.

| Tab | What it shows and does |
|---|---|
| **Out** | Every output (built-in, HDMI and DisplayPort, USB, Bluetooth) with a live level meter: volume up to 150 %, mute, left/right balance, the default output, the port (speakers, headphones) with `p` and the card profile with `P` |
| **In** | Every input with a meter: gain, mute, default, ALSA boost (`b`/`B`) where the card has one, a five second test (`t` records, `y` plays it back) with peak, RMS and clipping, and every input of a multichannel interface with its own meter. `n` chooses the inputs NIRUCLIP records (it writes `mic` and `mic_channels` in NIRUCLIP's config) |
| **Apps** | Which program plays or records, on which device, its level, volume and mute; `o` moves it to another output or input |
| **Cameras** | Every camera, which program has it open, formats, the camera's controls (brightness, exposure, focus, white balance ...; `Enter` to adjust, `0` resets one), a live preview with `v`, and `n` makes it NIRUCLIP's camera |
| **Cards** | Card profiles and ports. A Bluetooth headset switches between hi-fi playback (A2DP) and headset mode with microphone (HFP/HSP); the codec is shown |
| **Saved** | What WirePlumber remembers per media role and per program, with the entries that silence something in red. `Enter` resets one to 100 % unmuted, `R` resets every silencing entry |
| **Doctor** | Problems with one fix each: `Enter` applies it, `F` applies all, `r` checks again |

`?` lists every key, `q` quits. Meters run only for the tab you look at, and the camera is only opened while its preview is on and the Cameras tab shows.

### Why every video was silent: remembered volume

WirePlumber remembers volume and mute per *media role* and per program, in `~/.local/state/wireplumber/stream-properties` (`restore-stream` on Debian 12). mpv tags the sound of every video with the role `Movie`. Mute one video once, and WirePlumber mutes every video after it, in every player that uses that role, until someone unmutes it again. The same happens with a role or program turned down to almost nothing.

The **Saved** tab and the doctor show such entries; the doctor also names the entry behind a muted program that is playing right now. A reset goes through WirePlumber itself: NIRUIO briefly creates a silent stream with the same role or program name, linked only to a private null sink, sets it to 100 % and unmutes it, and WirePlumber stores that. Nothing is played. Editing the file by hand does not work while WirePlumber runs, because it writes its own copy back.

```sh
niruio saved                                  # every remembered entry; "<- silences" marks the problem ones
niruio reset --silencing                      # reset all of those
niruio reset 'Output/Audio:media.role:Movie'  # or one
```

### The sound doctor

`niruio doctor` answers "why is nothing heard", "why is nothing recorded" and "why is the camera missing". It follows the sound from the program's stream to the remembered role or program setting, the output or input device (muted, turned down, no default), the card profile and port (a fallback profile that lost an output or input, a port with nothing plugged in, a card switched off; a fallback profile that works is only noted, and Pro Audio or a profile that would lose a device is never offered), ALSA switches that are off behind PipeWire's back, and the device itself; for cameras it checks presence, access (the `video` group) and which program holds them.

```sh
niruio doctor            # every finding with its fix; exit status 1 when there is a problem
niruio doctor --brief    # one line per problem or warning
niruio doctor --json
niruio doctor --fix      # apply every fix for problems and warnings
niruio status [--json]   # default devices, programs, cameras and the number of problems
```

`nirux doctor` runs `niruio doctor --brief` and offers `niruio doctor --fix` in `nirux doctor --fix`.

### No sound anywhere: fixaudio

Sometimes PipeWire's graph gets stuck: the sound card says it is running, but its driver runs no cycles, so no program has sound (a YouTube video in Helium plays silently, new sounds pile up and wait). Remembered volumes and mutes are fine; PipeWire itself must start again. `fixaudio` (the same as `nirux audio fix`) does it in one go:

```sh
fixaudio
```

It restarts PipeWire, pipewire-pulse and WirePlumber (the systemd user services; on Void, where the session starts PipeWire itself, only this session's own PipeWire, WirePlumber and pipewire-pulse, the way the session starts them), puts studio mode's forced buffer and rate back when studio mode is on (`niructl studio reapply`), plays a second of silence to the default output and waits until its driver runs again. It ends with `fixaudio: OK: ... runs again (256 frames)`, or says what is still wrong (a driver that still runs no cycles: unplug and plug in the interface; no output at all: `wpctl status` and `nirux doctor`). Programs that play keep running and find the new PipeWire by themselves; a DAW may need to be opened again.

`nirux audio check` and `nirux doctor` recognise a stuck graph (a running driver with no cycles while streams are linked to it) and suggest `fixaudio`; `nirux doctor --fix` runs it.

### A microphone or output that is missing after a restart

Some laptops load firmware for their speaker amplifiers while the sound service starts. If WirePlumber meets the card at that moment, the card offers its output and its input only as separate profiles, and the microphone (or the speakers) is missing until the sound service is restarted. NIRUX handles this by itself: once after each login, `niruio heal --login` checks every card and, when one came up like that, restarts only WirePlumber so it probes the card again. Programs keep running and find their devices again within a second. When every card looks right it does nothing.

```sh
niruio heal           # check now and probe a card again if it lost a direction
niruio heal --force   # probe every card again, even when all looks right
```

What it did is written to `~/.local/state/niruio/heal.log`. `niruio doctor` shows such a card as a warning ("the microphone is missing") with the fix "probe again". On Void, where the session starts PipeWire itself, the session also stops the restarted WirePlumber at logout.

## Ready for a call: meeting check

`Super+Alt+M` (or `nirux meet-check` in a terminal) checks in about five
seconds what a Teams or Meet call needs, and answers with a notice and a short
sound (`meet-ready` or `meet-problem`):

| Check | What it does |
|---|---|
| camera | finds the camera (not an infrared face-login camera) and reads one picture; a camera that is in use counts as working |
| speakers | the default output exists, is not muted and not nearly silent |
| microphone | the default input exists, is not muted, and two seconds of its level are measured; say something to test your level |
| apps | no app still runs an old version after an update (an old Helium cannot start its camera; see `nirux stale` in chapter 11) |
| network | how fast `teams.microsoft.com` answers (`NIRUX_MEET_URL` checks another address) |

Nothing is recorded or kept: the picture and the sound are read and thrown
away. In a terminal every line says `ok`, `note` or `FAIL` and what to do; the
command exits 1 when something failed. The key is in the NIRUX configuration
template (`[[keys]]` with `shell nirux meet-check --notify`); change or remove
it like any other key.

The `meeting` [desktop mode](#desktop-modes) runs NIRUIO's sound doctor for the
microphone and camera when it starts and shows what it found in a notice.

## Event sounds

NIRUX plays short, soft sounds for the session, notifications, the keys you press, the microphone, screen recording, timers and reminders, the charger and battery, devices and the network that come and go, a meeting check, and NIRUDICTATE dictation. They are quiet, start at once and never pause, duck or reroute other audio.

| Category | Events | On by default |
|---|---|---|
| `system` | `startup`, `update`, `shutdown`, `auth-fail` (wrong password in NIRULOCK), `lock`, `unlock`, `lock-typing` (typewriter keys while you type the password), `meet-ready`, `meet-problem` (the meeting check) | all except `lock` and `unlock` |
| `notifications` | `notification` (or the app's own sound), `timer-done` (the bar's timer), `reminder` (a calendar reminder; silent in Do Not Disturb) | yes |
| `feedback` | `volume-up`, `volume-down`, `volume-limit`, `mute`, `unmute`, `mic-mute`, `mic-unmute` (higher and glassier than the speaker mute), `record-start`, `record-stop` (screen recording; neither ends up in the recording), `brightness-up`, `brightness-down`, `screenshot` | all except the brightness ticks |
| `power` | `power-plug`, `power-unplug`, `battery-low`, `battery-critical`, `battery-full` | all except `battery-full` |
| `devices` | `device-connect`, `device-disconnect` (USB devices you plug in, sound cards, monitors, optionally Bluetooth; built-in devices such as a fingerprint reader stay silent) | yes |
| `dictation` | `dictation-start`, `dictation-stop`, `dictation-done`, `dictation-error` | all except `dictation-done` |
| `network` | `network-down` (the connection has been gone for 6 seconds), `network-up` (back again) | yes |

The network sounds never play in the first 30 seconds of a session, right after waking from sleep, or on a machine that started without a connection, and a flapping link gives one pair of sounds. A timer you set still rings in Do Not Disturb.

An existing `~/.config/nirux/sounds.toml` gets the new events' keys (on) at the next update, once; a key you already set is left as it is.

Manage them with `nirux sounds`:

```sh
nirux sounds status                 # categories, events and app sounds
nirux sounds status --json          # what the launcher reads
nirux sounds list                   # every event, whether it plays, and its file
nirux sounds on                     # all sounds on
nirux sounds off                    # all sounds off
nirux sounds toggle power           # one category
nirux sounds toggle battery-full    # one event
nirux sounds test device-connect    # play it now, even if it is switched off
nirux sounds play volume-up --level 70
```

`test` ignores rate limits and the event's own switch; mute and `nirux sounds off` still apply. The launcher's sound view (`nirulauncher --sound`) has the same switches and a Test entry for each event, and runs `nirux sounds` for you.

To use your own sound for an event, put an Ogg file at `~/.config/nirux/sounds/EVENT.ogg`, for example `~/.config/nirux/sounds/startup.ogg`. A replaced `volume-up` or `volume-down` plays the same file at every level.

Startup and shutdown sounds are part of the session and take effect at the next login. The startup sound plays once the sound card is ready after login. The shutdown sound plays when you log out, shut down or restart from NIRUX (the power menu, `niructl power`), and the logout waits for it, at most about 4.5 seconds; with sounds off nothing waits.

### Per-app notification sounds

By default Thunderbird mail plays `mail` and Signal messages play `chat`; every other app plays the normal notification sound.

```sh
nirux sounds app signal                 # show the current choice
nirux sounds app signal chat            # a sound name: chat.ogg
nirux sounds app discord ~/Music/ping.ogg
nirux sounds app teams off              # notification shown, no sound
nirux sounds app teams default          # the normal notification sound
nirux sounds app signal remove          # forget the entry
nirux sounds test notification --app Signal
```

The app name is the one the notification is sent with, as listed by `nirunotify --history`; case does not matter. A sound name plays `NAME.ogg` from `~/.config/nirux/sounds/` first, then from the NIRUX sounds. A missing file falls back to the notification sound.

A web page's notification, for example Teams in NIRUWEBAPP, is sent with the browser's name. The site gets its own entry with its name: `nirux sounds app teams.cloud.microsoft off`.

### Voice sounds

A retro robot voice speaks for a few rare, important events. Every other sound stays a tone.

| Event | The voice says |
|---|---|
| Battery low or critical | "Battery low", "Power critical" |
| Reminder | "Reminder" |
| Meeting check ready | "All systems ready" |
| Wrong password | "Access denied" |
| Shutdown | "Goodbye", then the shutdown tune |

Mail ("You got mail") and Signal ("You got chat message") speak as before.

```sh
nirux sounds voice          # on or off, and the events that speak
nirux sounds voice off      # tones for every event
nirux sounds voice on
```

The voice is on by default (`voice` in `[sounds]`). Switching takes effect at once. Your own `~/.config/nirux/sounds/EVENT.ogg` wins either way.

### sounds.toml

The settings live in `~/.config/nirux/sounds.toml` (a new file looks like `sounds.example.toml` in the NIRUX repository). An event plays only when `[sounds] enabled`, its category's `enabled` and its own key are all `true`. NIRUNOTIFY rereads the file when it changes.

```toml
[sounds]
enabled = true
volume = 35                     # every category, unless the category sets its own
notification_cooldown_ms = 2500
notification_exclude_apps = ["nplay", "spotify"]   # notifications shown, no sound
respect_mute = true             # nothing plays while the default output is muted

[sounds.feedback]
brightness-up = false           # one event off
rate_limit_ms = 80              # a held key plays at most one tick per 80 ms

[sounds.power]
battery_low_percent = 20
battery_critical_percent = 5
battery_full_percent = 100      # or your charge limit, for example 80

[sounds.devices]
bluetooth = false               # Bluetooth links (off by default)
debounce_ms = 1500              # a dock is one sound
```

Good to know:

- Do Not Disturb silences notification sounds and nothing else: keys, charger, battery, devices and the lock screen still sound.
- A wired headphone jack is not a kernel device event, so plugging headphones into the jack is silent.
- `NIRUNOTIFY_DEBUG_SOUNDS=1 nirunotify` explains every sound decision on stderr, and `nirunotify --check-config` shows what the charger, battery and monitor watcher reads.

The full reference, including how the sounds are generated, is [docs/SOUNDS.md](https://github.com/nirucon/nirux/blob/main/docs/SOUNDS.md).

## Notifications

NIRUNOTIFY is the notification service. It shows themed popups in the top-right corner of the focused screen (the one NIRUWM has focus on, where you are working), never takes keyboard focus, and keeps a history in memory (the last 100). Popups are suppressed while the screen is locked. Any program can send one with `notify-send`.

- Click a popup to run its default action, or to close it when it has none.
- The bar's `notifications` module shows the history count; click it for recent notifications, right-click it for the notification centre.
- With several screens, each popup and the OSD go to the focused screen at the moment they appear, below that screen's bar. Visible popups move along when the next one arrives on another screen. Plugging in or removing a screen, or docking, moves them at once.
- `monitor` in `~/.config/nirunotify/config.toml` changes the choice: empty or `"focused"` (default), `"pointer"` (the screen under the pointer), `"primary"`, or an output name such as `"HDMI-1"` to keep them on one screen.

```sh
notify-send "Hello" "Body"
nirunotify --history          # recent notifications
nirunotify --center           # open or close the notification centre
nirunotify --open ID          # what a notification is about, as the centre's Open
nirunotify --forget ID        # drop one notification from the history
nirunotify --count            # how many are visible
nirunotify --dismiss ID       # close one popup
nirunotify --clear            # clear the history
nirunotify --check-config
```

### The notification centre

The notification centre lists what NIRUNOTIFY showed since you logged in,
newest first and grouped by app, with the time of each. Open it with:

- a right click on the bar's `notifications` module, a middle click on the
  `dnd` bell, or **Notification centre…** in the notifications panel;
- the notifications card or a notification found by the search in
  NIRUPANEL (`Super+Space`);
- `nirunotify --center` or `niructl notifications`. The same command closes
  it again.

| Keys | Action |
|---|---|
| `Up`, `Down`, `Home`, `End`, `PageUp`, `PageDown` | Move |
| `Enter` | Open what the notification is about: its default action while the app still listens, or for a NIRUX notice its setting |
| `Delete` | Dismiss it (it leaves the history) |
| `Ctrl+L` | Clear all |
| `D` | Do Not Disturb on or off |
| `Esc`, `Ctrl+Q`, `Ctrl+W` | Close |

A click selects a notification and a second click opens it; a right click
dismisses it. **Do not disturb** and **Clear all** are buttons at the top.
The centre is a window of its own that exists only while it is open; it
updates by itself when a notification comes, without polling. The history
stays in memory and ends with the session.

### When NIRUX changes something by itself

When NIRUX changes something without being asked, it says so once in a
notification, with where to change it and a **Settings…** button that opens
that setting in NIRU Settings:

| Change | Notification | Setting |
|---|---|---|
| Frugal mode on or off with the charger | *Frugal mode on: on battery* and what it switched off | Window manager, Battery and power (`[battery] frugal`) |
| The power profile follows the charger | *Power profile balanced: on battery*, *Power profile balanced: on AC* | Window manager, Battery and power (`[battery] auto_profile`) |
| The battery runs low | *Power profile power-saver: battery below 30 %* | Window manager, Battery and power (`[battery] power_saver_below_percent`) |
| The night light's evening and morning (fixed and gradual modes) | *Night light: evening*, *Night light off for the day* | Window manager, Night light (`[nightlight] mode`); `Super+N` switches it for now |
| An automatic rollback after two failed logins | *NIRUX went back to the previous version*, with **What happened…** | See [Automatic rollback](11-updates.md#automatic-rollback) |

What one plug or unplug changes is one notification. While the screen is
locked it waits in the "While you were away" card. To change quietly
instead (the session log still says it), in `~/.config/niruwm/config.toml`:

```toml
[notices]
auto_changes = false
```

This does not silence the rollback notice: that one stays until you close it.
Other programs cannot borrow the **Settings…** button for anything else:
NIRUNOTIFY only opens NIRU Settings, the launcher, the manual and the tips'
own two actions that way.

### While you were away

Popups wait while the screen is locked. After a lock of 10 minutes or more they come as one card instead of a pile: "While you were away · 1 h 12 min", then a line per app with how many came and the newest one (for example `Discord  4 · Anna: hej`), and how many files landed in Downloads. Urgent notifications (a low battery, for one) still show on their own, and every notification is in the history (`nirunotify --history`). After a shorter lock they show one by one as before.

`away_summary = false` in `~/.config/nirunotify/config.toml` turns the card off; `away_after_minutes` (1 to 240) sets how long the lock must last.

### NIRUX tips

Once a day NIRUX shows one short tip about something it can do, such as
`Super+Shift+T` to reopen a closed window or the workspace styles of the bar.
The tip comes a while after the first login or unlock of the day (90 seconds
after a login, 20 seconds after an unlock) as a quiet notification from NIRUX,
and stays in the notification centre. It has three buttons:

- **Show more** opens the section of this manual the tip is about.
- **Next tip** shows the next one at once.
- **Turn off tips** turns them off (`niructl tip on` brings them back).

A tip never interrupts: when the screen is locked, Do Not Disturb is on, or
the desktop is in a mode other than default or evening (meeting, also the
automatic one, focus, strict, studio, presenting or a game), it waits for the
next unlock. Nothing keeps running in between: NIRUWM starts `niructl tip
--auto` at those moments, and it exits at once when no tip is due.

The tips name your own keys: when you have bound an action to another key,
the tip shows that key, and a tip about a key you have unbound is left out.
Tips about features you evidently use already (a workspace style other than
numbers, a desktop mode you have chosen before) are skipped. After an update
the tips about what is new come first; no tip repeats until all have been
shown. Besides the written tips there is one for every default key binding.
Everything stays on the computer: the tips come with this manual
(`tips.toml`), and which ones you have seen is kept in
`~/.local/state/nirux/tips`.

```sh
niructl tip              # a tip now
niructl tip --list       # every tip with your keys: shown, new, in use, no key
niructl tip off          # no more tips (on brings them back)
niructl tip status       # on or off, how often, how many seen
```

NIRUSETTINGS has them under System, Tips. The file is
`~/.config/nirux/tips.toml`:

```toml
[tips]
enabled = true        # false: no tips (not set: on, except on a server)
frequency = "daily"   # daily, weekly, or updates (only tips about what an update brought)
```

### Do Not Disturb

| Keys | Action |
|---|---|
| `Super+Shift+D` | Do Not Disturb on or off |

Do Not Disturb has three levels besides off (NIRUNOTIFY 0.15):

| Level | What pops up |
|---|---|
| `on` | Nothing: popups and notification sounds stop |
| `meeting` | Only calls, reminders, urgent notifications and the apps in `dnd_allow` |
| `hold` | Nothing at all, no notification, device, network or power sounds either; only urgent notifications break through. When it ends, one card says "N notifications while you focused" and opens the notification centre |

While the screen is presented or shared, nothing pops up at any level. Every notification still lands in the history (`nirunotify --history`).

```sh
niructl dnd toggle
niructl dnd on
niructl dnd off
niructl dnd meeting                  # calls and reminders only
niructl dnd hold                     # everything held, one summary afterwards
niructl dnd on --minutes 30          # ends by itself
niructl dnd on --until 07:00         # until tomorrow morning
niructl dnd status                   # dnd off, dnd on, dnd meeting or dnd hold, plus " until HH:MM"
niructl dnd                          # the same as status (NIRUWM 0.49.1 and later)
```

`niructl dnd` uses NIRUNOTIFY (`nirunotify --dnd on|off|toggle|status|meeting|hold [--minutes N|--until HH:MM]`, the same words) and falls back to Dunst when NIRUNOTIFY is not running; an older NIRUNOTIFY gets plain `on`. A timed level and its end are kept in `~/.local/state/nirunotify/dnd`, so they survive a restart and a reboot. Critical notifications get through `on` only if `critical_ignore_dnd = true`; through `meeting` and `hold` they always do. The notification centre's header shows the level and its end.

The bar's `dnd` module (a bell) toggles Do Not Disturb on a left click; a right click opens its panel: 30 minutes, 1 hour, until tomorrow morning (07:00), until turned off, calls and reminders only, off, and Quick Settings. Middle click opens the notification centre. The desktop modes set the level for you: meeting uses `meeting`, strict focus `hold` (see [Desktop modes](#desktop-modes)).

### Configure notifications

`~/.config/nirunotify/config.toml`. Colours follow the NIRUWM theme, and font and spacing come from `~/.config/niruwm/appearance.toml` unless set here.

| Key | Default | Meaning |
|---|---|---|
| `width` | `360` | Width of each popup, in pixels |
| `margin` | `12` | Gap from the screen edge and between popups |
| `max_visible` | `5` | Popups on screen; older ones stay in the history |
| `default_timeout_ms` | `6000` | Timeout when the sender does not choose one |
| `max_timeout_ms` | `60000` | Upper bound for any timeout, including "never expire" |
| `critical_timeout_ms` | `30000` | Timeout for critical notifications |
| `critical_ignore_dnd` | `false` | Let critical notifications through Do Not Disturb (`on`; `meeting` and `hold` always let them through) |
| `dnd_allow` | `["Calendar", "nirureminder", "NIRU Reminder", "Reminders"]` | Apps (by name) whose notifications pop up in meeting Do Not Disturb |
| `away_summary` | `true` | After a long lock, one "While you were away" card |
| `away_after_minutes` | `10` | How long the lock must last for the card |
| `monitor` | `""` | Empty: the screen under the pointer; `"primary"`; or an output name |
| `font_path` | unset | A font file, for example DejaVu Sans Mono |
| `font_size` | `14.0` | Text size |
| `position` | `"top-right"` | `top-right`, `top-left`, `bottom-right` or `bottom-left` |

## Keep the screen awake

| Keys | Action |
|---|---|
| `Super+Shift+C` | Keep the screen awake on or off |

```sh
niructl idle on            # until you turn it off
niructl idle on 90         # for 90 minutes (1 to 1440)
niructl idle off
niructl idle toggle
niructl idle status
```

While it is on, the screen saver, the idle lock and display-off wait. The state is the file `~/.local/state/niruui/inhibit`.

## Desktop modes

A desktop mode sets up the computer for what you are doing: notifications, brightness, night light, volume, the microphone, the power profile, how much bar you see and whether the screen stays awake. Choose one from the bar's mode menu, the launcher's **Modes** view (`Super+A`, type `modes`, or just `meeting`, `focus`, `strict` or `evening`), NIRU Settings, or a terminal. (NIRUWM 0.47, NIRUX 0.15.24.)

| Mode | What it does |
|---|---|
| `default` | This computer's own settings, its *baseline* (see below). `normal` and `clear` mean the same |
| `meeting` | Only calls and reminders pop up (Do Not Disturb `meeting`), the microphone unmuted, the balanced power profile, the screen kept awake, and a microphone and camera check; nothing pops up while you present |
| `focus` | Do Not Disturb, brightness 15 points down, a quiet bar (the modules in `quiet_hide` are hidden). The menus offer 25 minutes first |
| `strict` | **Strict focus**: every notification held (Do Not Disturb `hold`, only urgent ones break through, one summary card afterwards), and the bar shows only the date and the clock. The menus offer 25 minutes first |
| `studio` | [Studio mode](#studio-mode), Do Not Disturb and the performance power profile |
| `evening` | Night light at 2700 K, screens at 40 %, volume 10 points down |
| `present` | Presenting: Do Not Disturb, private bar modules hidden, the screen kept awake (the same as `niructl present on`) |
| `game` | The performance power profile, Do Not Disturb, the screen kept awake |

Modes you add yourself come after these (see [Your own modes](#your-own-modes-and-changes-to-the-built-in-ones)).

```sh
niructl mode list                    # the modes; the active one has a *
niructl mode list --json             # name, label, icon, nirufont, description, active, takes_minutes, minutes, bar, custom
niructl mode set focus --minutes 25  # ends by itself after 25 minutes
niructl mode set meeting
niructl mode set evening
niructl mode default                 # back to this computer's default
niructl mode status                  # the active mode, why, and the minutes left
niructl mode status --json           # also bar and label
```

The bar's `mode` module shows the active mode as one Nirufont icon, with the minutes left of a timed mode; a click opens every mode (the active one with a Solid icon), 25, 50 and 90 minutes under the modes that take minutes, **Default** last, and **More…** for the launcher's Modes view. `[bar] mode_visibility = "active"` hides the icon while the mode is default.

### The baseline: every mode starts from this computer's default

Modes never stack. Every switch starts from this computer's *baseline* and puts the chosen mode on top of it: meeting then evening is exactly default then evening, and default puts the baseline back.

The baseline is `~/.config/niruwm/mode-baseline.toml`. It is taken from the current settings the first time a mode is chosen, and holds what this computer has: brightness per screen, night light (on or off and its Kelvin), volume, microphone level and mute, the power profile and Do Not Disturb. A desktop without a backlight simply has no brightness in it; things a computer lacks are skipped, never an error.

```sh
niructl mode baseline show           # what default means on this computer
niructl mode baseline show --json
niructl mode baseline save           # take the current settings as the new default
niructl mode baseline reset          # forget it; taken again at the next mode change
```

Set things up the way you like them, then **Save current as this computer's default** (in the launcher's Modes view or NIRU Settings, Window manager, Work modes) or `niructl mode baseline save`.

### Leaving strict focus

Strict focus hides almost everything, so there are four ways out, and each always works:

- **Super+Ctrl+Escape** ends strict focus, or any mode, and goes back to default. It is in the key sheet (`Super+/`). (Super+Shift+Escape is still lock and suspend.)
- Click the clock on the bar: its panel has **End strict focus**.
- `niructl mode default` in a terminal (`Super+Enter`).
- The timer: a strict focus with minutes ends by itself.

Nothing breaks without a bar or without NIRUNOTIFY: the key and the command work on their own.

### The mode survives a reboot

The chosen mode is kept in `~/.local/state/niruwm/desktop-mode`, so it is still on after `niructl restart-wm`, a new login or a reboot. A timed mode whose time ran out meanwhile is dropped. Logging out puts back the baseline's Do Not Disturb and power profile; the mode comes back at the next login.

### Meeting mode by itself during calls

When a call starts, meeting mode comes on by itself, and when the call is over the mode you had before comes back. It is on by default. (NIRUWM 0.51, NIRUX 0.15.33.)

- **A call** is a call app using the microphone or a camera for 8 seconds: a browser (Helium, Chromium, Firefox ...) with Teams, Meet, Jitsi or another web app, or a call program such as Zoom, Discord, Slack, Signal, Skype, Webex, Element or Mumble. Testing the microphone for a moment does not count.
- **Meeting mode** then sets its Do Not Disturb (only calls and reminders pop up), the balanced power profile and keeps the screen awake. It never unmutes the microphone: a muted microphone stays muted, and the call app's own mute is yours.
- **After the call**, when no call app has used the microphone or a camera for 45 seconds (rejoining or a dropped connection keeps the meeting), the mode from before comes back, and Do Not Disturb as it was before the call. If you changed Do Not Disturb during the call, your change stays.
- **You always win.** A mode you choose during the call (from the bar, the launcher, a key or `niructl mode set`) stays after the call. If you were already in meeting, strict focus, studio, present or game when the call started, nothing changes at all.
- **Recording is not a meeting.** REAPER, Ardour, Bitwig, Audacity, NIRUDAMB, Carla, other DAWs, Wine programs (Windows DAWs) and JACK clients never count, even with the microphone open.

`niructl mode status` says `meeting (auto:call)` while a call holds the meeting, and the bar's mode menu shows **auto (call)**. The bar finds the call: its privacy dot already reads PipeWire, and NIRUWM listens to what it publishes, so nothing extra runs and nothing polls. Without the bar there is no automatic meeting mode.

Turn it off, or change the waits and the apps, in NIRU Settings (Window manager, Meeting mode) or in `~/.config/niruwm/config.toml`:

```toml
[modes.auto_meeting]
enabled = true            # false: meeting mode only when you choose it
start_seconds = 8         # how long a call must last first
end_seconds = 45          # how long after the call the mode before comes back
# Call apps and apps that never count. Each entry is a whole word of the
# app's name or program, in any case; a list replaces the built-in one and
# `ignore` wins over `apps`.
apps = ["helium", "chromium", "chrome", "firefox", "teams", "zoom", "discord", "slack"]
ignore = ["reaper", "ardour", "bitwig", "audacity", "wine", "jack"]
```

The mode before the call is kept in `~/.local/state/niruwm/auto-meeting`, so `niructl restart-wm` during a call still gives it back afterwards; after a new login or a reboot it is back at once.

### Your own modes and changes to the built-in ones

Both go in `~/.config/niruwm/config.toml` (or NIRU Settings, Window manager, Work modes). `[modes.NAME]` changes a built-in mode key by key; a key you leave out keeps the built-in choice. `[[modes.custom]]` adds a mode of your own, listed after the built-in ones. Every key is optional; a key a mode does not set keeps the baseline's value.

| Key | Values | Meaning |
|---|---|---|
| `dnd` | `"off"`, `"on"`, `"meeting"`, `"hold"` | Do Not Disturb level |
| `power_profile` | `"power-saver"`, `"balanced"`, `"performance"` | Power profile (needs power-profiles-daemon) |
| `brightness` | `0` to `100` | Every screen at this percent |
| `brightness_delta` | `-100` to `100` | Points up or down from the baseline (use this or `brightness`) |
| `night_light` | `"off"`, `"on"`, or a Kelvin `1000` to `10000` | Night light |
| `volume` | `0` to `100` | Output volume |
| `volume_delta` | `-100` to `100` | Points from the baseline (use this or `volume`) |
| `mic` | `"unmute"`, `"mute"` | The microphone |
| `mic_level` | `0` to `100` | Microphone level |
| `bar` | `"full"`, `"quiet"`, `"strict"` | How much bar: all of it, without `quiet_hide`, or only the clock |
| `studio` | `true`, `false` | Studio mode |
| `idle_inhibit` | `true`, `false` | Keep the screen awake |
| `minutes` | `0` or more | The default time limit the menus use; `0` for none |
| `label` | text | The name the menus show |
| `icon` | a Nirufont icon name | The icon (for example `night-light`, `mode-focus`, `eye-off`) |
| `description` | text | The line under the name |
| `name` | `a-z`, `0-9` and `-` | Only in `[[modes.custom]]`: the name for `niructl mode set` |

The built-in definitions, as `[modes.NAME]` would write them:

```toml
# meeting  dnd = "meeting", mic = "unmute", power_profile = "balanced", idle_inhibit = true
# focus    dnd = "on", brightness_delta = -15, bar = "quiet"
# strict   dnd = "hold", bar = "strict"
# studio   studio = true, dnd = "on", power_profile = "performance"
# evening  night_light = 2700, brightness = 40, volume_delta = -10
# present  idle_inhibit = true (and presenting)
# game     dnd = "on", power_profile = "performance", idle_inhibit = true
```

Examples:

```toml
# Focus a little darker and for 50 minutes by default.
[modes.focus]
brightness_delta = -25
minutes = 50

# A less warm evening.
[modes.evening]
night_light = 3000

# A mode of your own.
[[modes.custom]]
name = "reading"
label = "Reading"
icon = "night-light"
description = "Warm and quiet for reading"
brightness = 55
night_light = 3400
dnd = "on"
bar = "quiet"

# Late-night mixing: studio, dim screens, quiet bar.
[[modes.custom]]
name = "night-mix"
label = "Night mix"
icon = "mode-studio"
description = "Studio with dim screens"
studio = true
brightness = 30
night_light = 2700
bar = "quiet"
```

Run `niructl reload` (or press `Super+Shift+R`); `niruwm --check-config` checks the file first. The modes are then in the bar's menu, the launcher and `niructl mode list`.

### Who wins

Studio mode turned on by a DAW comes first: open REAPER during a meeting and the desktop is in studio mode (the mode's source is `auto:reaper`), close it and the meeting is back. After that comes the mode you chose, then presenting started by NIRUPRES. `niructl studio on|off` and `niructl present on|off` typed by hand still become the desktop mode, but keep their own exact undo: no baseline is applied when they come or go.

The older commands still work: `niructl mode clear` and `niructl mode stop` (both are `mode default`), `niructl mode focus [MINUTES]` (25 minutes when you give none) and `niructl mode presentation [MINUTES]` (the present mode, 60 minutes).

## Places: settings that follow the network

A place is a network you come back to: home, the office, the desk with the dock. NIRUX tells them apart by the router (its address and its hardware address, so two homes that both use 192.168.1.1 stay two places), and optionally by cable or wifi and the wifi name. When you arrive, the place's settings apply; when you leave, they go.

Stand on the network and save it, then say what happens there:

```sh
niructl place save Office              # the network you are on now
niructl place set Office dnd on        # Do Not Disturb on there (on, off or unset)
niructl place set Office display Desk  # a NIRU Display profile (chapter 9)
niructl place set Office audio ID      # a sound output from niructl audio outputs
niructl place set Office link ethernet # only on the cable (wifi, ethernet or any)
niructl place list
niructl place status                   # the networks now, and which place this is
niructl place apply                    # apply the place's settings again now
niructl place rename Office Work
niructl place delete Work
```

Commands to run on arrival and on leaving go in `~/.config/niruwm/places.toml`; they get the place's name in `NIRUX_PLACE`:

```toml
[[place]]
name = "Office"
gateway = "10.0.0.1"
gateway_mac = "aa:bb:cc:dd:ee:ff"
link = "ethernet"
dnd = true
display_profile = "Desk"
on_enter = ["nirureminder --watch"]
on_leave = ["pkill -f teams"]
```

How it behaves:

- On arrival: Do Not Disturb on or off, the display profile, the sound output, then `on_enter`. A short notification says "Place: Office" and what changed. Logging in counts as arriving.
- On leaving: `on_leave` runs and Do Not Disturb goes back to what it was before the place changed it.
- When two networks are up (cable and wifi), the one the computer uses (the best route) decides.
- A wifi that drops for a moment changes nothing: a place is left only after 20 seconds without a match.
- The session's watcher waits for network changes from the kernel; nothing is polled. It works with and without NetworkManager.

## Studio mode

Studio mode makes the desktop ready for recording with a DAW, and only while you need it: it turns on when REAPER, NIRUDAW (from NIRUWM 0.58) or another DAW opens and off when the last DAW window closes, and everything it changed is put back afterwards. While it is on:

- the screen saver, idle lock and display-off wait; with `idle = false` the lock and display-off come as usual, but the animated screensaver still stays off (see [No screensaver while recording](#no-screensaver-while-recording));
- Do Not Disturb is on (no popups, no notification sounds);
- the compositor (picom) of this display is stopped;
- the power profile is `performance` on the charger; on battery it is left alone unless you choose otherwise, and one notification asks you to plug in the charger. Plug it in while studio mode is on and `performance` comes at once (NIRUWM 0.57); the profile from before comes back when studio mode ends;
- the CPU itself runs at full speed on the charger (NIRUWM 0.60, `cpu_performance`): every CPU's energy preference is set to `performance`, or its governor where the CPU has no energy preference, so it does not clock down between audio blocks. The values from before come back exactly when studio mode ends, at logout, and after a crash when the next session starts; a value you changed meanwhile is left as it is. See [The CPU at full speed](#the-cpu-at-full-speed);
- PipeWire is watched for xruns (audio dropouts): repeated xruns show a warning sign in the bar, with buffer advice (see [Xruns: audio dropouts in the bar](#xruns-audio-dropouts-in-the-bar));
- desktop programs step aside for the audio programs (the [real-time shield](#the-real-time-shield), NIRUWM 0.60): they run at a lower priority and off the audio core, while PipeWire, NIRUDAW and REAPER keep theirs;
- PipeWire's buffer is forced to the record buffer, 256 frames unless you set it (about 5 ms at 48 kHz), so live playing and monitoring feel immediate. To record at 128 frames (2.7 ms), set `pipewire_quantum = 128` (see [Settings](#settings)). From NIRUWM 0.59 NIRUDAW chooses its own play and record buffer on top of that, and `niructl studio buffer` switches by hand (see [The buffer: record and play size](#the-buffer-record-and-play-size)).

Nothing of this runs when no DAW is open: the computer keeps its usual screen lock, notifications, compositor, power profile and PipeWire's larger, battery-friendly buffer.

```sh
niructl studio on
niructl studio off
niructl studio toggle
niructl studio status           # what studio mode changed, and any notes
niructl studio toggle --quiet   # print only the first line ("studio on")
```

Turning it off puts back exactly what it changed, in reverse order, and leaves alone anything you changed in the meantime: if DND was already on, or you picked another power profile or PipeWire buffer while recording, that stays. The mode belongs to the running X session (it is stored on the root window, not in a file), so it never outlives a logout; the session turns it off on logout, and the screen saver and lock are always back after it.

Studio mode is one of the [desktop modes](#desktop-modes): `niructl mode set studio` turns it on, and `niructl mode default` turns it off when you turned it on yourself. There is no default key. Use the launcher (type `studio mode`, `daw mode` or `recording mode`; Swedish `studioläge`), the Quick Settings row **Studio mode**, NIRUSETTINGS' **Studio** page, or bind the `studio_toggle` action in `~/.config/niruwm/config.toml` (see [02-windows-and-layouts.md](02-windows-and-layouts.md)). The bar's mode picker shows *studio* while it is on, also when REAPER turned it on.

### Automatic studio mode

With `auto_enable = true` (the default from NIRUWM 0.38), studio mode turns on when a window whose class is in `daw_classes` appears (this is `niructl studio on --auto`) and turns off a few seconds after the last one closes, also when the DAW crashes. From NIRUWM 0.58 `nirudaw` (NIRUDAW's window class) is in the default list, so opening NIRUDAW turns studio mode on as REAPER does: the performance power profile on the charger (on a balanced profile a busy NIRUDAW project ran at 0.9 GHz instead of 3.8 GHz), opaque windows, the xrun watch and the forced PipeWire buffer, `pipewire_quantum` (256 unless set: set it to 128 to record at 128 frames, or 0 to leave the buffer to the programs). NIRUDAW then asks studio mode for its own PLAY and RECORD buffer (NIRUWM 0.59, NIRUDAW 1.16.1). From NIRUWM 0.59.1 a program that names its process (`NIRUX_BUFFER_PID`, as NIRUDAW 1.16.2 does) and is killed before it lets go holds nothing: studio mode gets its own size back within a few seconds. A `daw_classes` list of your own is kept as it is: add "nirudaw" to it. If you turned it on by hand, closing the DAW leaves it on. Automatic studio mode comes before every other desktop mode, and the mode you had chosen is back when it ends. To keep studio mode manual only, set this in `~/.config/niruwm/config.toml` and run `niructl reload` (or use NIRUSETTINGS):

```toml
[studio]
auto_enable = false
```

### Settings

Configure it in the `[studio]` table of `~/.config/niruwm/config.toml`, or on NIRUSETTINGS' Studio page. Every key is optional:

```toml
[studio]
idle = true                    # pause screen saver, lock and display-off
dnd = true                     # Do Not Disturb
compositor = true              # stop picom while on, start it again after
power_profile = "performance"  # on the charger (or a desktop); "keep" leaves it alone
power_profile_battery = "keep" # on battery; a profile name to choose one
pipewire_quantum = 256         # the record buffer in frames, forced while on; 0 keeps PipeWire's
pipewire_quantum_play = 0      # the play (listen, mix) buffer; 0 = the record buffer
daw_buffer = true              # NIRUDAW's own PLAY and RECORD buffers apply
pipewire_rate = 0              # force a sample rate (48000, 44100...); 0 keeps it
auto_enable = true             # turn on when a DAW window appears
daw_classes = ["REAPER", "Bitwig Studio", "Ardour", "Carla", "Qtractor",
               "Renoise", "LMMS", "Zrythm", "nirudaw"]  # DAW windows (WM_CLASS, any case)
daw_opaque = true              # DAW and plugin windows opaque, without shadow
battery_notice = true          # on battery: one notice asking for the charger
xrun_watch = true              # watch PipeWire for xruns while on (pw-top -b)
xrun_limit = 3                 # warn after more than this many xruns (0 to 1000)
xrun_window_seconds = 30       # ... within this many seconds (5 to 600)
xrun_grace_seconds = 10        # not counted right after a quantum switch (0 to 120)
shield = true                  # desktop programs step aside while on (NIRUWM 0.60)
shield_cpus = "auto"           # the CPUs kept free: "auto", "off" or a list ("0,6")
shield_exempt = []             # more program names the shield leaves alone
cpu_performance = true         # the CPU at full speed while on, on the charger (NIRUWM 0.60)
screensaver = false            # a plain blank instead of the animated screensaver (NIRUWM 0.61)
```

`pipewire_quantum` is a power of two from 16 to 8192 (or 0). NIRUWM sets PipeWire's `clock.force-quantum` with `pw-metadata` and puts the old value back when studio mode ends, also at logout. PipeWire forgets a forced buffer when it starts again (a restart of its user service, a crash); from NIRUWM 0.58.1 the session daemon sees PipeWire's process change while studio mode is on, forces the buffer and rate again within a few seconds and starts the xrun watch again (`niructl session log` says "PipeWire started again"). A buffer someone else set meanwhile is left alone. From NIRUWM 0.59 studio mode also notes its own value in PipeWire's settings (`nirux.studio.quantum`): a forced buffer that equals the note when studio mode turns on is a leftover of a session that never turned off, and it ends with studio mode instead of staying forever. Without `pw-metadata`, `status` notes that the buffer was skipped.

### No screensaver while recording

An animated screensaver costs the audio something: on studio (UMC1820, 128 frames) NIRUSCREENSAVER running during a recording test raised the worst blocks, 2 to 5 missed blocks for NIRUDAW and 14 to 24 xruns for REAPER, against none with it off. From NIRUWM 0.61 the animated screensaver therefore never starts while studio mode or the [real-time shield](#the-real-time-shield) is on (also the session's shield applied by hand with `niructl studio shield apply`; `nirudaw perf-gate --shield` shields only its own test programs, so turn studio mode on before a measurement, and the perf tools warn when NIRUSCREENSAVER runs beside them):

- With `idle = true` (the default) nothing of the idle ladder runs while studio mode is on, as before: no screensaver, no idle lock, no display-off.
- With `idle = false`, or with the shield alone, the idle ladder runs with your `[idle]` times, but where the screensaver would start the screen is blanked instead (the display goes dark, which costs nothing; any key or mouse movement lights it). The lock and the display-off come on time as usual.
- A screensaver already on the screen when studio mode turns on ends at once, and the screen is blanked in its place.

`niructl studio on` says `idle: lock and display-off as usual; a plain blank instead of the screen saver` when `idle = false`, and the session log (`~/.local/state/niruwm/session.log`) has the `niruidle: studio mode on: a plain blank instead of the screensaver` line. To get the old behaviour, the animated screensaver also while studio mode is on (with `idle = false`), set:

```toml
[studio]
screensaver = true
```

### The CPU at full speed

Between two audio blocks the CPU has nothing to do for a moment, and with the energy preference `balance_performance` (power-profiles-daemon's *balanced*, the usual setting) it clocks down in that moment and is slow when the next block comes. On othala at 128 frames with the preference at `balance_performance` the plain test client dropped out 420 times in 20 seconds and NIRUDAW 38 times; at `performance` neither did once. power-profiles-daemon's `performance` profile sets the preference where that daemon runs, but not every computer has it (Void has none, and a profile can be left at *balanced* by hand).

From NIRUWM 0.60 studio mode therefore also sets the CPU's energy preference (`/sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference`) to `performance` on every CPU while it is on and the computer runs on the charger, or the governor where there is no energy preference (older or AMD CPUs with `acpi-cpufreq`). It writes down what it changed in `$XDG_RUNTIME_DIR` first, and puts exactly that back when studio mode turns off, at logout, and, after a crash, when the next session starts. A CPU whose value someone else changed in the meantime is left as it is. A CPU already at `performance` (studio with the governor at `performance`) is left alone.

The files belong to root. `nirux install` and `nirux update` put a udev rule on every computer that lets the `audio` group write them (`/etc/udev/rules.d/70-nirux-cpu-performance.rules`), so studio mode needs no password; you must be in the `audio` group (reaper-suite's tuning adds you). `nirux audio check` says whether studio mode can set the CPU, and `niructl studio status` shows what it did ("CPU: energy preference performance on 12 CPUs (was balance_performance)"). To leave the CPU alone:

```toml
[studio]
cpu_performance = false
```

### The buffer: record and play size

Record at a small buffer, listen and mix at a larger one when plugins need it. Since NIRUWM 0.59 and NIRUDAW 1.16.1 the size you choose is the size that runs:

- `pipewire_quantum` is the **record buffer**: studio mode starts with it.
- `pipewire_quantum_play` is the **play buffer** (0: the same).
- **NIRUDAW** keeps its own PLAY BUFFER and RECORD per audio device (Settings > Audio; RAISE BUFFER in the CPU popover raises PLAY). RECORD runs while a track is armed or a take records, PLAY otherwise; RECORD AUTO is studio mode's record size. It switches only while the transport stands still: arm during playback and it switches at the stop, and a take never changes size. NIRUDAW asks studio mode for it, so the two never fight, and gives the buffer back when it quits. The CPU popover's BUFFER section and the top bar show what runs.
- **REAPER** (JACK through PipeWire) records at the record buffer. REAPER on ALSA that finds its card gone switches to JACK by itself (reaper-suite 1.9, see [REAPER: the ALSA device is gone](12-extras.md#reaper-the-alsa-device-is-gone)). To mix at the play size run `niructl studio buffer play` (and `record` before recording again), or bind the `studio_buffer` action, which switches between the two. REAPER with ALSA opens the device itself and keeps its own buffer (Options > Preferences > Audio > Device); studio mode's buffer does not reach it.

```sh
niructl studio buffer            # what runs (frames, ms), who chose it, the two sizes
niructl studio buffer play       # the play size
niructl studio buffer record     # the record size, held for recording
niructl studio buffer toggle     # one, then the other
niructl studio buffer 512        # any power of two from 16 to 8192
```

**On the bar.** The `buffer` module (in the default list after `xruns`) shows what runs while studio mode forces the buffer: `REC 128` or `PLAY 256`, red while a recording holds it. Its panel says who decides it (NIRUDAW recording, the hold by hand for REAPER, studio mode's own setting), the two sizes and the xrun count, and switches between the two sizes; a middle click switches too. See [the bar's modules](04-bar-and-quick-settings.md).

**Whoever records wins.** A program that holds the buffer for a recording (NIRUDAW with a track armed) keeps it: another program's request is refused with a line that names the holder ("held: the buffer stays at 128 frames: NIRUDAW records"), and NIRUDAW's popover says the same when REAPER or you hold it. What you type by hand always wins; `record` by hand holds it for you until `play` or `release`. With both DAWs open, the one that records decides, and NIRUDAW switches back when it may. `daw_buffer = false` keeps `pipewire_quantum` whatever NIRUDAW asks. When studio mode is off, every program asks PipeWire for its own size and PipeWire runs the smallest; NIRUDAW's request then still changes while it runs.

A typical setup on the computer you record on:

```toml
[studio]
pipewire_quantum = 128          # record
pipewire_quantum_play = 256     # listen and mix (REAPER, by hand)
```

and in NIRUDAW, Settings > Audio: PLAY BUFFER 256, RECORD AUTO.

Studio mode needs NIRUWM 0.20 or newer in the running session (0.38 for the PipeWire buffer and the battery profile); after an update, log out and in once. The power profile step needs power-profiles-daemon; without it, `status` notes that the profile was skipped.

### The sample rate: the sound card at the project's rate

PipeWire may switch the sound card to another rate while a player plays a file at that rate (`clock.allowed-rates`, for example `[ 48000 44100 ]`): NPLAY with a 44.1 kHz file leaves the card at 44.1 kHz. A DAW project at 48 kHz then plays its audio clips slower than its MIDI, and the guitars drift against the drums. From NIRUDAW 1.17 and NIRUWM 0.60:

- **NIRUDAW asks for the project's rate** when it opens the device, and names it when it holds studio mode's buffer: studio mode then forces PipeWire's rate (`clock.force-rate`) to it while NIRUDAW holds the buffer, and puts the rate before back when NIRUDAW quits, is gone, or studio mode turns off. `niructl studio status` shows it: `PipeWire rate: 48000 Hz for NIRUDAW's project (was PipeWire's own)`.
- **It never plays out of time.** When the card still runs at another rate (studio mode off and a player still playing), NIRUDAW does not play the project's audio or record audio, and says: "The sound card runs at 44.1 kHz, the project is 48 kHz. Stop other players or press FIX RATE." A project with only MIDI plays: its notes are in beats. **FIX RATE** (TOOLS, or Ctrl+K) forces the project's rate (through studio mode, or by itself until NIRUDAW quits) and opens the device again; `nirudaw ctl fix-rate` does the same from a terminal.
- **REAPER** (JACK through PipeWire) cannot ask: hold its project's rate by hand with `niructl studio buffer record --rate 48000` (until `niructl studio buffer release` or studio off), or set `pipewire_rate = 48000` in `[studio]` to force it whenever studio mode is on.
- `nirux audio check` warns when the audio driver runs at another rate than PipeWire's own, and when the running NIRUDAW's project is at another rate than the card.

### Xruns: audio dropouts in the bar

While studio mode is on, NIRUWM's session daemon (NIRUWM 0.57) runs one `pw-top -b` and counts each audio driver's new xruns: the moments PipeWire could not fill the buffer in time, heard as a click or a gap. More than `xrun_limit` (3) within `xrun_window_seconds` (30) put one warning in the bar: the `xruns` module (NIRUBAR 0.49, in the default list after `awake`) shows a red warning sign. Its panel has the count (`Audio dropouts: 4 xruns in 30 s`), the driver and the buffer it runs (`256 frames at 48000 Hz (5.3 ms)`) and advice: twice the frames for playing and mixing, through the DAW's PLAY buffer, `niructl studio buffer` or `pipewire_quantum_play`, recording at the smaller size, a busy CPU or a USB hub when the buffer is already 2048 frames or more, and the power profile when it is not `performance`. A larger buffer adds latency.

It is not a notification, so studio mode's Do Not Disturb never hides it. Later bursts update the same warning. It stays until you dismiss it (**Dismiss** in the panel, or `niructl studio xruns dismiss`) or studio mode ends; after a dismiss only new xruns count. `niructl studio xruns` prints the warning. Turning studio mode on forces PipeWire's buffer, and a DAW that opens its device with another buffer changes it again; both drop a few blocks by themselves (12 xruns when NIRUDAW started, then none). From NIRUWM 0.58 xruns within `xrun_grace_seconds` (10, 0 to 120) of the watch starting, or of a driver appearing or changing its buffer or rate, are not counted; `niructl session status` says how many were left out. `xrun_watch = false` turns the watch off; without pw-top (PipeWire's tools) there is no watch. pw-top runs only while studio mode is on, so it costs nothing otherwise.

### The real-time shield

A busy browser or mail program can make a recording crackle even when the DAW has plenty of time: its threads run on the same core as the audio thread, fill the caches, and take the CPU from the DAW's own helpers (disk streaming, plugin windows). From NIRUWM 0.60, while studio mode is on, the **shield** makes desktop programs step aside:

- every desktop program of yours runs at nice 10 (a lower priority), thread by thread;
- its threads leave the **audio core**: the core NIRUDAW runs its audio thread on, with its second hardware thread. On othala (6 cores, 12 threads) that is CPUs 0 and 6, on studio (6 cores) CPU 0. On a computer with fewer than 4 cores nothing is kept free, so the desktop never runs short;
- on systemd computers, the programs systemd starts for you (browsers put themselves in `app.slice`, timers and background jobs in `background.slice`) get a CPU weight of 20 instead of 100, so PipeWire and WirePlumber win against them.

Left alone: PipeWire, WirePlumber, JACK, NIRUDAW, REAPER, Wine and plugin bridges (yabridge, `*.exe`), other DAWs, NIRUX's instruments and controller services (NIRURIG, NIRUNANOK2 ...), the X server and NIRUWM, and every program with a real-time thread, which is how any JACK or PipeWire program looks once it plays. REAPER on JACK is therefore covered like NIRUDAW. A program started while studio mode is on is lowered within 3 seconds; REAPER started from a terminal gets its own priority back within 3 seconds, and NIRUDAW at once.

Everything is put back exactly when studio mode turns off, at logout, and, after a crash, when the next session starts; a value you changed yourself in the meantime is left as it is. Real-time threads never depend on nice values or CPU weight, so the shield does not make the audio thread faster: it keeps its core and caches quiet and lets the audio programs' other threads win.

```sh
niructl studio status           # "shield: on; 41 desktop programs at nice 10, kept off CPU 0,6 (audio core)"
niructl studio shield status    # the same, also without a display (ssh)
```

To turn it off, or to keep a program out of it, set in `[studio]`:

```toml
[studio]
shield = false                  # no shield
shield_cpus = "off"             # lower priorities, but keep every CPU for the desktop
shield_exempt = ["obs", "ffmpeg*"]  # more programs to leave alone (any case, * at either end)
```

Without systemd (Void) the slices do not exist, so only the priority and the audio core change; `nirux audio check` says so. Lowering a priority is only done when your session may raise it again (the `nice -19` limit reaper-suite's tuning gives the `audio` group); without that limit the shield only keeps the audio core free, and `nirux audio check` tells you.

### Realtime audio (reaper-suite)

Studio mode handles the session. What has to be set up once, as root, comes from [reaper-suite](12-extras.md#reaper-suite-reaper-and-realtime-audio), the REAPER installer: realtime scheduling for the `audio` group (`/etc/security/limits.d/99-reaper-suite.conf`, rtprio 95 and unlimited locked memory; on Arch also the `realtime` group of `realtime-privileges`), rtkit, a PipeWire profile with the usual sample rates, `vm.swappiness = 10`, a udev rule that keeps USB audio interfaces awake (no autosuspend), and a CPU governor service only where no power profile daemon exists. None of it costs anything while you are not recording.

On a computer with REAPER, reaper-suite or NIRUX AUDIO, `nirux update` and `nirux extras update` run `reaper-suite --tune --yes` once for every new version of the tuning, with the password the update already has. It never touches the bootloader, a tuning that fails is reported and tried again with the next update, and the update itself never fails because of it. The nightly update holds no password, so it leaves the tuning for the next update in a terminal. `NIRUX_STUDIO_TUNE=0 nirux update` skips it.

Check it:

```sh
reaper-suite --tune-status          # realtime now, groups, limits, kernel, PipeWire, USB audio
reaper-suite --tune                 # apply it by hand (asks for the password)
reaper-suite --tune --yes --kernel  # also threadirqs and preempt=full (a restart applies them)
ulimit -r                           # 95 in a session with realtime; 0 without
```

NIRUSETTINGS shows the same on its Studio page, with a button that runs `reaper-suite --tune` in a terminal. After the first tuning, log out and in once: the limits and the group apply at login, and PipeWire then starts with realtime priority. The kernel options `threadirqs` and `preempt=full` are only added when you ask (`--kernel`, or yes in the terminal) and need a restart.

| | Arch | Debian 13 | Void |
|---|---|---|---|
| Realtime group | `realtime` and `audio` | `audio` | `audio` |
| Limits applied by | pam_limits (`system-auth`) | pam_limits (`login`, included by greetd) | pam_limits (`system-auth`, through `system-login`) |
| Fallback | rtkit | rtkit | rtkit |
| CPU while recording | power-profiles-daemon `performance` (studio mode) | the same | the same; without power-profiles-daemon a runit service sets `performance` while REAPER runs |

To turn it all off: `auto_enable = false` (or studio mode off) stops the session part; the persistent part stays until you remove reaper-suite's files (its README lists them).

### Recording at small buffers: nirux audio check

`nirux audio check` says whether this computer records at a small buffer (128 frames, 2.7 ms at 48 kHz) without dropouts. It only reads: the kernel's preemption model and `threadirqs`, the realtime priority and locked memory the session's PipeWire got, the audio groups, rtkit, PipeWire's audio thread and the USB and sound card interrupt threads under it, swappiness, the governor, energy preference and power profile, the battery, the deepest CPU idle state, USB audio autosuspend and PipeWire's rate and buffer. Every line that is not right says what to do (`reaper-suite --tune`, studio mode, the charger). `nirux doctor` shows the same lines on a computer with a DAW (NIRUDAW, REAPER or ML Studio) and fails only when no realtime priority is possible at all. It also warns when PipeWire's graph is stuck (see [No sound anywhere: fixaudio](#no-sound-anywhere-fixaudio)).

```sh
nirux audio check
```

NIRUDAW 1.15 does three things itself while sound runs (playing, recording, an armed track or a track that monitors its input):

- **Its worker threads run real time**, one step under the audio thread, as REAPER's do (they were at 9, under the interrupt threads at 50). The CPU popover (rest the mouse on the CPU lamp) says what they got: "Real time: audio thread 83, workers 82.", or that they are not real time and what to run. `NIRUDAW_DSP_PRIO` sets the priority for one run.
- **The CPUs are kept awake.** The deepest idle state of a processor can take a millisecond to leave, a third of a 128 frame block. NIRUDAW asks the system to keep the CPUs within 50 us of waking (`/dev/cpu_dma_latency`) and lets them sleep deeply again when you stop. Since NIRUX 0.15.91 `nirux install` and `nirux update` put a udev rule on every computer that lets the `audio` group do this (`/etc/udev/rules.d/70-nirux-audio-latency.rules`: `KERNEL=="cpu_dma_latency", GROUP="audio", MODE="0660"`); you must be in the `audio` group (reaper-suite's tuning adds you). `"cpu_wake_us"` in NIRUDAW's `settings.json` sets the limit (50; 0 turns it off), `NIRUDAW_CPU_WAKE_US` sets it for one run. It costs about what a playing video costs, and only while sound runs. The popover says "CPUs kept within 50 us of waking while sound runs." when it holds.
- **The slowest blocks.** The popover shows the slowest 1 % of blocks ("Slowest 1% of blocks: 61% of the block time."): under about 80 % is safe at that buffer.

NIRUDAW 1.16 also wakes sleeping plugins ahead of their clips: it looks 150 ms ahead on the timeline and runs a sleeping plugin on the silence before its sound, one track at a time, so several NIRURIG tracks whose clips start together no longer crackle at 128 frames. Armed, monitored and bus tracks are left as they are.

`nirudaw rtbench` measures this computer without an audio device and without touching your projects: a generated project (40 playing tracks, 8 inputs that record and monitor through NIRURIG or NIRUSTRIP, reverb, delay and a bus compressor) runs through the engine for 20 seconds at 128 frames. It prints how much of each block the DSP needed (average, slowest 1 % and 0.1 %, worst), the blocks that would have dropped out, how late the audio thread woke, the CPU of each part, each plugin's cost and memory. `--frames 64`, `--tracks 80`, `--armed 0`, `--load 8` and `--json` change the run; run it in your session to see what NIRUDAW gets.

`nirudaw perf-gate` (NIRUDAW 1.17) is the same test as a pass or fail, the one NIRUX releases are checked with: it runs `rtbench` and a plain one-thread JACK client (how REAPER looks to the system) at 128 and 256 frames while a busy desktop runs beside them (a program that bursts memory traffic on every CPU, worse than a browser and a mail program together), and fails on any dropout, any block longer than the block, or a tail over the limits in `gate/perf-gate.txt`. The limits are per host class, because the same project has a wider tail where two threads share a core: the plain client under 50 % of the block for the slowest 1 % and 60 % for the slowest 0.1 % everywhere (a healthy host keeps it at its 35 %; more is the system, not NIRUDAW), NIRUDAW's heavy project under 40 % and 50 % at 128 frames on a computer with one thread per core (`nosmt`, studio) and under 50 % and 65 % with two (`smt`, othala), a little less at 256. PipeWire gives a client about 75 % of the block, so the rest is the margin a real project's heavier moments use. The report names the class. `--jack` plays through PipeWire at exactly that size, `--baseline` adds runs without the busy desktop, `--shield` lets the [real-time shield](#the-real-time-shield) lower the busy program, `--json FILE` keeps the numbers. It also prints the CPU's power setting: without `performance` the CPU clocks down between blocks, and a quiet run then looks worse than a busy one. From NIRUDAW 1.21 a run in a shell that may not use real time (`ulimit -r` is 0, as in a Tailscale SSH login) prints a loud warning with the fix (`prlimit --pid $$ --rtprio=95`, with sudo when the hard limit is 0 too) and ends with `perf gate: INVALID` (exit 3) instead of a pass or a fail; `rtbench` and `tools/reaper-compare.sh` warn the same way, and all three warn when NIRUSCREENSAVER is running. Turn studio mode on before measuring: it keeps the screensaver off.

**Rendering ahead** (NIRUDAW 1.18, off by default). Like REAPER, NIRUDAW can render the tracks nothing live reaches (not armed, not monitored, no live MIDI, not a bus) about 200 ms ahead of the playhead on their own threads, so the audio thread only mixes them and a heavy project leaves more of each block free. Armed and monitored tracks keep their latency; the fader, mute, solo, sends and meters act at once, and a plugin knob on a track rendered ahead follows within about 30 ms while you turn it. Bounce and export are unchanged. It is off by default: to turn it on, put `"anticipative": true` in NIRUDAW's `settings.json` (`"render_ahead_ms"`, 200, sets the depth and `"ahead_threads"`, 2, the threads) or start it with `NIRUDAW_ANTICIPATIVE=1`. `nirudaw rtbench --anticipative` and `nirudaw perf-gate --anticipative` measure it and count `ahead_underruns` (tracks ahead that went silent, never expected; the gate fails on any) and `inline_fallbacks` (the audio thread rendered a chunk itself because the ring ran empty). NIRUDAW reads the setting when its engine starts: quit NIRUDAW and open it again after changing it.

Measured with NIRUDAW 1.18 (`rtbench --jack`, `perf-gate --jack` and `tools/reaper-compare.sh`; 40 tracks and 8 armed inputs recording, 20 seconds at 128 frames; dropouts, slowest 0.1 % of blocks, worst block):

| Computer, case | Without rendering ahead | Rendering ahead | REAPER 7.82 |
|---|---|---|---|
| othala, `balance_performance`, quiet (3 runs) | 196 to 238, 88 to 92 %, 92 to 106 % | none, 22 to 74 %, 25 to 75 % | |
| othala, `balance_performance`, busy (3 runs) | none, 59 to 61 %, 66 to 84 % | none, 43 to 48 %, 49 to 53 % | |
| othala, perf gate, busy, shield | 4, 81 %, 88 % | none, 40 %, 53 % | |
| studio, perf gate, busy | none, 36 %, 38 % | none, 27 %, 37 % | |
| studio, reaper-compare, busy | | none, 28 %, 32 % | 4 |
| studio, reaper-compare, busy, shield | | none, 32 %, 37 % | 4 |

No run had a track ahead go silent (`ahead_underruns`) or an inline fallback. At 256 frames both ways had no dropouts; rendering ahead had a slightly higher slowest 0.1 % there (othala 46 % against 37 %, studio 38 % against 30 %).

```sh
nirudaw perf-gate --jack --baseline            # with and without a busy desktop
nirudaw perf-gate --jack --shield              # with the shield, as studio mode runs it
```

Measured at 128 and 256 frames through PipeWire's JACK with the busy desktop: on othala (Scarlett 4i4, 6 cores with two threads each) the shield took the plain client from 18 dropouts in two rounds of 20 seconds to none, and NIRUDAW from 17 to 9.

**NIRUDAW 1.17 on studio** (UMC1820, i5-8500, 6 cores with one thread each). NIRUDAW 1.16.1 and 1.16.2 dropped out at 128 frames with the heavy test project even on a quiet desktop: 12 to 15 times in 20 seconds, the slowest 0.1 % of blocks at 76 % of the block. Once a second the worker switch ran one block on a single thread to see whether the workers were still worth it, and on studio one thread needs 76 % of the block for that project, more than PipeWire gives. It also turned the workers off for 10 seconds when a heavy block came while the hold ran out, or when a worker looked held up. 1.17 only tries one thread when one thread can carry it, keeps the workers on after a heavy block, and lets a worker that looks held up keep running when the audio thread is kept off the workers' cores (where the 1.16.1 quit hang cannot happen). The perf gate's numbers (`rtbench --jack`, 40 tracks, 8 armed inputs, 20 seconds, with the busy desktop; dropouts, slowest 0.1 %, worst block):

| Computer | 128 frames before (1.16.2) | 128 frames, 1.17 | 256 frames, 1.17 | The plain client, 128 |
|---|---|---|---|---|
| studio (UMC1820, 6 cores) | 23 dropouts, 113 %, 127 % | none, 35 %, 36 % (shield: none, 36 %, 42 %) | none, 29 %, 32 % | none, 36 % |
| othala (Scarlett 4i4, 6 cores, 12 threads) | 1 dropout, 50 %, 109 % | none, 51 %, 54 % (shield: none, 45 %, 60 %) | none, 35 %, 35 % | 8 dropouts, 107 %, 193 % (shield: none, 40 %) |

On othala the busy desktop without the shield makes even the plain client drop out at 128 frames, which is why studio mode has the shield; with it everything passed. The CPU's energy preference matters even more: with `balance_performance` the quiet runs dropped out hundreds of times (the CPU clocks down between blocks), with `performance`, which studio mode now sets, none did. urdr (the build server, 8 cores with 16 threads, no real-time rights and other builds running) is only a check that nothing got worse: 1.17 missed 10 and 60 blocks in 15 seconds of `rtbench` at 128 frames where 1.16.2 missed 514 and 264.

**NIRUDAW against REAPER.** `tools/reaper-compare.sh` in nirux-audio runs the same workload in the real REAPER: 40 looped tracks and 8 armed inputs that record and monitor through the same NIRUX CLAP plugins (NIRUSTRIP, NIRURIG, NIRUCOMP, NIRUEQ, NIRUTAPE, NIRUVERB, NIRUDELAY), built by a ReaScript in a private copy of the REAPER folder and a private X server, played and recorded through PipeWire's JACK. It counts PipeWire's errors for each program and for the sound card, REAPER's own xruns and NIRUDAW's, and checks after every run that PipeWire's graph still cycles. Dropouts in 20 seconds (PipeWire's count for the program; REAPER's or NIRUDAW's own count where it differs):

| Computer, buffer | Desktop | The plain client | NIRUDAW 1.17 | REAPER 7.82 |
|---|---|---|---|---|
| studio, 128 | quiet | none | none | none |
| studio, 128 | busy | none | none (3 runs) | none in 2 of 3 runs, 4 in one |
| studio, 128 | busy, shield | none | none (3 runs) | none (3 runs) |
| studio, 256 | quiet, busy, shield | none | none | none |
| othala, 128, `performance` | quiet | none | none | none |
| othala, 128, `performance` | busy | none | none | 2 |
| othala, 128, `performance` | busy, shield | none in 3 of 4 runs, 4 in one (its own count 0 to 9) | none | none |
| othala, 256, `performance` | quiet, busy, shield | none | none | none |
| othala, 128, `balance_performance` | quiet | 425 | none (its own count 38, the sound card 21) | none |

Nothing is heard while it runs: NIRUDAW and the plain client play zeros and REAPER's master is muted before anything is armed. Run it only while nobody works at the computer: the busy desktop and the forced buffer are felt.

REAPER renders ahead of time (anticipative FX) and its audio callback only copies the result, which hides a slow CPU. Without rendering ahead NIRUDAW renders every block in time, as a live input has to be, so it needs a CPU that does not clock down: studio mode's `cpu_performance` gives it that. With rendering ahead on (NIRUDAW 1.18, above) it works as REAPER does for every track that is not live.

To record guitar at 128 frames: run `nirux audio check` and follow its advice, set `pipewire_quantum = 128` in `[studio]` (or on NIRUSETTINGS' Studio page), plug in the charger, and open NIRUDAW. Leave NIRUDAW's RECORD on AUTO and set its PLAY BUFFER to 256 if a mix needs it.

**Worker threads at small buffers** (NIRUDAW 1.16.1). Under PipeWire a USB interface writes a block when the whole graph is done, and the hardware then holds little more than one block: at 128 frames the tracks must be done in about 75 % of the block. NIRUDAW used to keep a project on one core until it needed 65 % on average; a project at 40 % with its slowest blocks at 70 to 100 % then crackled now and then (othala's Scarlett at 128: about one dropout every 10 seconds of a busy project, NIRUDAW's own node in time). At small blocks the worker threads now come in at 28 % of the block (22 % at 64, 45 % at 256), and one slow block brings them in for 10 seconds. On othala `nirudaw rtbench --jack --frames 128` went from 40 % to 14 % of the block on average, the slowest 1 % from 55 % to 21 %, and from 10 dropouts in 100 seconds to none.

**Choose the buffer per computer.** The default stays 256 frames (5.3 ms), which is right for mixing, electronic music and playing software instruments, and leaves more room for heavy plugins. Set 128 only on a computer you record on, where you hear yourself through the DAW (guitar through NIRURIG, vocals with effects). The setting is in each computer's own `~/.config/niruwm/config.toml`, so a recording computer can use 128 while a mixing laptop keeps 256:

```toml
# On the recording computer only
[studio]
pipewire_quantum = 128
```

Then open NIRUDAW (studio mode forces the buffer), play the heaviest project for a few minutes and look at the CPU popover: the slowest 1 % of blocks should stay under about 80 %, and the bar's xrun sign should stay away. If it does not, go back to 256 (or remove the line).

**The network beside the audio interface** (NIRUX 0.15.96). A USB network adapter shares its USB controller with everything else on it. When the default route goes through an adapter on the same controller (the same xHCI, the same PCI device) as the USB audio interface, every sync, update or backup runs over the audio interface's bus and can give xruns at 128 frames. `nirux audio check` then warns and names the way out: the built-in network port when it has a link, or a port on another USB controller. With NetworkManager the fix is a lower route metric for the built-in port, so it becomes the default route while the adapter stays connected:

```sh
nmcli connection modify 'Wired connection 1' ipv4.route-metric 50 ipv6.route-metric 50
nmcli connection modify 'Wired connection 2' ipv4.route-metric 600 ipv6.route-metric 600
nmcli device reapply eno1; nmcli device reapply enxfc4cea07c859
```

The check prints these lines with this computer's connection names. `nirux audio check --fix` runs them for you, only when the built-in port has a link and NetworkManager runs both connections; the old metrics are saved first, and `nirux audio check --fix-undo` puts them back. When the built-in port is the default route and the adapter on the audio controller has a higher metric, the check says so and is content (othala: `eno1` at 50, the adapter at 600).

`nirux audio check` also names the node that drives PipeWire's clock while sound runs, for example `alsa_output.usb-Focusrite_Scarlett_4i4_USB_...pro-output-0 drives the audio clock (128 frames): the playback side, packets every 125 us`. It warns when the capture side of a USB interface drives, and gives the packet intervals when its capture endpoint sends coarse packets (1 ms): the graph then wakes up to a packet late. See the next section for the rule that makes the playback side drive. Run it while the DAW plays; with no sound running it says so.

### USB studio interfaces: the pro-audio profile

WirePlumber's usual profiles split a multichannel USB interface into separate "analog surround" playback and capture devices, and a DAW that runs them as two devices gets xruns at small buffers (a Focusrite Scarlett 4i4 at 128 and 256 frames). Since NIRUX 0.15.89 known studio interfaces use WirePlumber's **pro-audio** profile instead, with every channel on one device, and their nodes never suspend, so the first note is not lost while the interface wakes:

```sh
nirux audio studio-interfaces status   # on or off, the WirePlumber version, the rule file and the families
nirux audio studio-interfaces off      # remove NIRUX's rule and remember the choice
nirux audio studio-interfaces on       # write it again (the default)
```

It is on by default. The families are Focusrite Scarlett and Clarett USB, Behringer UMC, MOTU M2, M4 and UltraLite, RME Babyface and Fireface UC/UCX, PreSonus Studio and AudioBox, Audient iD and EVO, SSL 2 and 2+, Arturia AudioFuse and MiniFuse, Steinberg UR, Universal Audio Volt, Native Instruments Komplete Audio and Zoom UAC and L-series. Every other card (laptop speakers, HDMI, webcams, USB microphones) is left alone, and the latency settings stay with reaper-suite (PipeWire's quantum) and NIRUDAW.

**The playback side drives the clock** (NIRUX 0.15.92). WirePlumber lets the capture side of an interface drive PipeWire's graph (it gives capture nodes the higher `priority.driver`: 2500 against 1500 in pro-audio). On othala's Scarlett 4i4 at 128 frames that gave 20 to 30 xruns a minute; with the playback side driving, about three in two and a half minutes. The same rule therefore raises the playback nodes of every USB audio interface (`alsa_output.usb-*`, not only the families above) to `priority.driver = 3000`. Where a card's capture endpoint sends finer packets than its playback endpoint (`Data packet interval` in `/proc/asound/cardN/stream0`), its capture side keeps driving (3100): the endpoint with the shortest interval drives, playback on a tie. A WirePlumber file of your own that sets `priority.driver` wins: NIRUX then leaves this part out, and `status` says "clock driver: left to your own rule". `nirux audio studio-interfaces status` lists the cards whose capture side drives.

The rule is NIRUX's own file, `~/.config/wireplumber/wireplumber.conf.d/40-nirux-studio-interfaces.conf` (with WirePlumber 0.4 the Lua file `~/.config/wireplumber/main.lua.d/51-nirux-studio-interfaces.lua`); your own WirePlumber files are never touched, and a family that one of your own rules names is left out of NIRUX's rule, so a rule you made by hand always wins (`status` lists them as "left to your own rule"). `nirux update` keeps the file current. WirePlumber reads it only when it starts, and NIRUX never restarts it (that would stop the sound that plays): `nirux update`, `status` and `nirux doctor` say when it is needed. Log out and in, or run `systemctl --user restart wireplumber` while no sound plays. `nirux uninstall` removes the file.

### REAPER defaults and NIRUX Auto Color

reaper-suite also sets REAPER defaults for recording, and NIRUX applies them on every computer with reaper-suite: `nirux update` and `nirux extras update` run `reaper-suite --defaults --yes` once per defaults version. It needs no password and only writes while REAPER is closed; if REAPER is open, the next update does it. `reaper.ini` is backed up first, only the named settings change, and a setting you change afterwards is never written again. `NIRUX_STUDIO_DEFAULTS=0 nirux update` skips it.

- New MIDI items and imported audio are not looped, so dragging an item's edge makes it longer with empty space (Alt-drag still stretches).
- Timestamped `.rpp-bak` backups, and auto-save every 5 minutes into the project's `Backups` folder.
- Projects live in `~/Music/Reaper-projects`: REAPER proposes it when you save and makes one folder per project, with `Audio` (recordings, and imported files are copied there), `Renders` (rendered mixes) and `Backups` (timestamped `.rpp-bak` files and the auto-saves). The waveform cache of all projects is in `_Peaks`, recordings in a project that has not been saved yet in `_Unsaved`.
- Recordings are 24-bit WAV.
- Pre-roll before recording, 2 measures (defaults version 3; see [studio keys](#reaper-studio-keys-and-the-fcb1010) for pre-roll versus count-in).
- **NIRUX Auto Color** colours tracks by the first letter of the name followed by `:`, a space or `-`: `D: Kick`, `D Tom` and `D-hihat` are drums. D gold, P straw yellow, S purple, B brown, G red, V blue, K green, F or FX slate grey. Tracks in a group get shades of the same colour, a track inside a folder such as `D: Drums` takes the folder's colour, and a colour you set by hand is never changed. The rules are in `Scripts/NIRUX/nirux-autocolor.ini` in the REAPER folder; the actions *NIRUX - Auto Color (toggle)* and *NIRUX - Recolour all tracks now* turn it off and on and recolour everything. SWS Auto Color for tracks is turned off so the two do not compete; SWS colours for markers and regions keep working.

```sh
reaper-suite --defaults-status      # applied version, what is pending, Auto Color, SWS
reaper-suite --defaults             # show the changes and apply them by hand
```

### REAPER studio keys and the FCB1010

reaper-suite 1.6.0 also brings a set of recording keys, and NIRUX writes them into REAPER the same way as the defaults: `nirux update` and `nirux extras update` run `reaper-suite --keys apply --yes` once per keys version, only while REAPER is closed (if REAPER is open, the next update does it). `reaper-kb.ini` is backed up first (`reaper-kb.ini.reaper-suite-keys-DATE-TIME.bak`), only lines are added, and a key you have bound to another action keeps your action: `reaper-suite --keys status` lists it as skipped. `NIRUX_STUDIO_KEYS=0 nirux update` skips the step.

| Key | What it does | REAPER command |
| --- | --- | --- |
| `E` | Delete the take and record again | custom action "REC: DEL & REC AGAIN" (40668, 1013) |
| `Alt+E` | Stop and save the take | custom action "REC: STOP & SAVE" (40667) |
| `Shift+E` | Save the take and record again at once | custom action "REC: SAVE & REC AGAIN" (40667, 1013) |
| `C` | Metronome on/off | 40364 |
| `Shift+C` | Count-in before recording on/off | script NIRUX - Toggle count-in |
| `Ctrl+Alt+C` | Pre-roll before recording on/off | 41819 |
| `R` | Arm the selected tracks | 9 |
| `I` | Input monitoring on/off for the selected tracks | script NIRUX - Toggle input monitoring |
| `N` | New track named with an Auto Color prefix (`v Lead` becomes `V: Lead`) | script NIRUX - New track (named) |
| `Alt+M` | Send to MASTERLAB | script NIRUX - Send to MASTERLAB |
| `F3` | Panic: all notes and sounds off | 40345 |

`E`, `Shift+E`, `Shift+C`, `R`, `N` and `Alt+M` replace REAPER's own default keys (REAPER marks them OVERRIDE DEFAULT); `R` was *Toggle repeat*, which the pedal board's bank 0 still has. Every ID was checked in REAPER 7.82 itself.

```sh
reaper-suite --keys status      # every key: set, skipped (yours kept) or not set
reaper-suite --keys off         # remove exactly the lines reaper-suite added
reaper-suite --keys on          # put them back (also a key you removed)
```

**Pre-roll and count-in.** The REAPER defaults (version 3) turn on *pre-roll before recording*, 2 measures: when you record, REAPER starts playing 2 measures before the record position so you hear the song run in and can play into the take; the take starts at the record position. Pre-roll before playback stays off. Count-in is different: it plays only the metronome (2 measures) before recording, with the project silent. It is a separate switch, `Shift+C`, so you choose per take; both can be on. `Ctrl+Alt+C` turns pre-roll on and off.

**The KORG nanoKONTROL2.** With the extra [NIRUNANOK2](12-extras.md#nirunanok2-korg-nanokontrol2), the nanoKONTROL2 is a REAPER controller while REAPER has the focus (faders and knobs are the volume and pan of tracks 1 to 8, S, M and R solo, mute and arm, plus the transport and markers) and a desk for the desktop otherwise. reaper-suite brings the REAPER layout.

**The Behringer FCB1010.** reaper-suite has a ready layout for the FCB1010 pedal board, two banks of ten switches and both expression pedals, learned from the board itself so any firmware and any MIDI channel works:

| Switch | Bank 0 "Record" | Bank 1 "Tracks" |
| --- | --- | --- |
| 1 | Delete the take and record again | Previous track |
| 2 | Stop and save | Next track |
| 3 | Save and record again | Arm |
| 4 | Play/stop | Input monitoring |
| 5 | Undo | Mute |
| 6 | Metronome | Solo |
| 7 | Count-in | Previous take |
| 8 | Previous marker, then the start | Next take |
| 9 | Loop (repeat) | Send to MASTERLAB |
| 10 | Marker at the play position | Panic |

Expression pedal A is the master volume (heel silent, toe 0 dB, never louder) and pedal B the metronome volume (-40 to 0 dB). Both glide at 30 dB per second, so the level never jumps. A printable cheat sheet of both banks: [fcb1010-cheatsheet.svg](fcb1010-cheatsheet.svg) (also in the reaper repository's `docs`).

To learn the board:

1. Connect the FCB1010's MIDI OUT to a USB MIDI interface.
2. Run `reaper-suite --pedal learn` in a terminal (`--pedal learn 0`, `1` or `exp` for one part only).
3. Select bank 0 on the board and press switches 1 to 10 as asked, then bank 1, then rock pedal A and pedal B from heel to toe. Enter skips a switch, `q` stops and keeps what was learned.
4. If a switch already runs another action of yours, you are asked first; no keeps yours.
5. In REAPER, Options > Preferences > Audio > MIDI Inputs: right-click the board's input and choose *Enable input for control messages*. `reaper-suite --pedal show` warns when no input has it.

The layout is stored as REAPER's own MIDI shortcuts in `reaper-kb.ini`, plus `reaper-suite-pedal.json` in the REAPER folder, so it survives REAPER updates and moves with reaper-suite's shared profiles. Learned while REAPER runs, it is written when REAPER is closed (the next `nirux extras update` or `reaper-suite --pedal apply`). `reaper-suite --pedal reset` removes it and puts back any binding of yours it replaced.

**Programming the FCB1010 (stock firmware).** The switches need nothing if the board has its factory presets: each preset sends one Program Change on channel 1, so bank 0 sends Program Change 0 to 9 and bank 1 sends 10 to 19 (the board counts presets from 1, REAPER from 0). For the expression pedals, turn on EXP A and EXP B in each preset of banks 0 and 1, with one CC number for A and another for B (for example CC 27 and CC 28, which no synth uses), range 0 to 127. Then run the learn flow, which records whatever the board really sends. If you program switches yourself, give each preset one Program Change or a momentary CC, not a CC that toggles between presses.

### REAPER and other DAWs

NIRUWM treats a DAW's windows with care, whether studio mode is on or off. REAPER opens every FX and plugin window, the mixer, the MIDI editor and its dialogs as windows of its own; NIRUWM knows they belong to REAPER's main window, and:

- REAPER's main window tiles like any window. Float it with `Super+Shift+Space`, make it fullscreen with `Super+Shift+E`, or use the monocle layout (`Super+M`) if you want it to fill the screen.
- FX and plugin windows, the mixer and dialogs always float above REAPER, exactly where REAPER puts them. REAPER remembers where you left each FX window, and NIRUWM never moves them; only a message box that names no place opens centred over REAPER.
- A plugin window you open gets the keyboard; when you close it, the keyboard goes back to REAPER's main window. While a modal dialog is open, pointing at REAPER or one of its other windows gives the keyboard to that dialog, so the two never fight over the focus.
- The plugin window you bring to the front stays in front, also when other windows open or close.
- They go along when you move REAPER to another workspace or screen, and stay above REAPER when it is fullscreen (in every layout).
- A plugin's own text field (such as the LCD entry of the NIRUX audio plugins) keeps the keyboard while the pointer moves within the plugin window.
- They are drawn fully opaque and without shadow or fading by the compositor. Unfocused windows are otherwise drawn at 94 % with a shadow, and several translucent plugin windows that redraw 30 to 60 times a second over a busy DAW flickered.

The classes in `daw_classes` decide which programs count (REAPER, Bitwig Studio, Ardour, Carla, Qtractor, Renoise, LMMS, Zrythm, NIRUDAW and ML Studio unless you set the list); every window that belongs to one of them counts too. `daw_opaque = false` leaves their look to picom's settings, and a `[[rules]]` entry with an `opacity` for the class wins. For no compositor at all while recording, use studio mode (`compositor = true` stops picom while it is on).

**Which DAW for what.** NIRUDAW is the suite's own DAW and the first choice, REAPER the second, and ML Studio (an FL Studio style pattern DAW with LMMS import, window class `ml-studio`, NIRUWM 0.60 or newer) the third for the things it is good at. ML Studio counts as a DAW like the others: its window turns studio mode on and the real-time shield leaves it alone. It talks to ALSA only, so in its audio settings choose the `default` (or `pipewire`) device, which goes through PipeWire beside everything else; never a `hw:` device, which takes the sound card away from PipeWire and every other program while ML Studio runs.

NIRUWM marks these windows `_NIRUWM_DAW`, and NIRUX's `~/.config/picom.conf` leaves out their shadow and fading with `shadow-exclude = [ "_NIRUWM_DAW = 1" ];` and `fade-exclude = [ "_NIRUWM_DAW = 1" ];`. A picom.conf that NIRUX wrote and you never changed gets these lines once with an update (from NIRUX 0.12.398; the old file is kept as `picom.conf.bak-0.12.398`). A file you changed yourself is left alone, and the update tells you what to add for the shadows: `"_NIRUWM_DAW = 1",` in the `shadow-exclude` list you already have (picom refuses a file that sets `shadow-exclude` twice), or the line above when there is none. The windows are opaque either way. picom reads its file at login, so log out and in once after the update. Needs NIRUWM 0.38.0 or newer.

For plugins, the `nirux-audio` extra installs the NIRUX audio plugins (CLAP, VST3 and LV2): tape, reverb, delay, EQ, modulation, a vocal chain, a NAM amp modeler, mastering, dark effects, a synthesizer, choirs and strings, a compressor, a drone generator with five macros and an Arc that gives it a form over minutes (NIRUDRONE, also a standalone app, `nirudrone`), a sampler, a drum machine, a dark ambient scene console with per-channel and master effects, live input, resampling, the PULSE rhythm channel, RITUAL (the patch evolves on its own), KEY (every channel in one scale), stem recording, decaying loopers on every channel, the DESCENT macro and recorded gestures, REGISTER (every note lower and under a ceiling, darker by default), custom PULSE kits from your own samples and synthesized ambience (NIRUDAMB, also a standalone app, `nirudamb`, that a laptop alone can play and that follows a MIDI clock and the time signature), a four-track composing instrument with eleven deep sources, a cassette console, a huge reverb and tape delay, morphing snapshots and four-track bounce (NIRU 4T DARKNESS, also a standalone app, `niru4tdarkness`), tape loops that erode pass by pass until a ghost remains (NIRUDECAY), a slow generative composer that writes melody, chords, bass and a pedal tone as MIDI (NIRUOMEN), big ambient percussion where every hit is a small soundscape (NIRUPULSE, also a standalone app, `nirupulse`), a dark instrument of impossible resonating objects with a bed, a melody, a shadow of noise and a ghost that plays old phrases back (NIRUSVARTSYNTH, also a standalone app, `nirusvartsynth`), convolution, distortion, lo-fi, a gate, a tuner, pitch correction and a mix assistant; see [12-extras.md](12-extras.md#nirux-audio-audio-plugins). The same extra has NIRUDAW (`nirudaw`), a lean DAW that records, edits, mixes and plays live with these plugins inside it; see [NIRUDAW: the DAW of the suite](12-extras.md#nirudaw-the-daw-of-the-suite). A knob controller such as the AKAI MPK mini 3 moves the instruments' main controls without MIDI learn; see [Hardware controllers](12-extras.md#hardware-controllers).

## Bluetooth audio

Pair a device once with your usual tool (for example `bluetoothctl`), then connect it from NIRUX:

```sh
niructl bluetooth status            # adapter, power and paired devices
niructl bluetooth list              # MAC, name, connected, battery
niructl bluetooth power toggle      # or on / off
niructl bluetooth connect AA:BB:CC:DD:EE:FF
niructl bluetooth disconnect AA:BB:CC:DD:EE:FF
```

`connect` only accepts a paired device. A connected headset appears as an output; switch to it with `niructl audio output next` or the launcher's sound view. NIRUIO's **Cards** tab switches a headset between hi-fi playback (A2DP, no microphone) and headset mode (HFP/HSP, with microphone, lower quality) and shows the codec; pairing stays in the launcher. `nirulauncher --bluetooth` lists the devices with actions, and the bar's `bluetooth` module shows the state (right-click toggles power).

## Power profiles

With power-profiles-daemon installed:

```sh
niructl powerprofile status         # provider, active profile, available profiles
niructl powerprofile list
niructl powerprofile set balanced
niructl powerprofile next           # cycle
```

The bar's `powerprofile` module shows the active profile; right-click selects the next one.

### The profile follows the charger

On a laptop the profile changes by itself: `balanced` on the charger, and on battery
`balanced` too until the charge drops below 30 %, then `power-saver` (NIRUWM 0.53). It
goes back to `balanced` at 35 % or when the charger comes back. Before 0.53 a laptop used
`power-saver` for the whole battery, which on some machines caps the processor so hard
(2 GHz on AMD Strix Point) that the screensaver and the apps lag. It is applied at login,
whenever the charger is plugged in or out, and when the charge crosses the limit. Choosing a
profile yourself (`niructl powerprofile set`, the bar or the launcher) holds until the next
plug or unplug, also when the battery turns low. Studio mode wins while it is on (on battery it leaves the profile alone
unless `[studio] power_profile_battery` names one, asks once for the charger, and takes
`performance` as soon as the charger comes, NIRUWM 0.57), and when it ends the profile for the
current power source comes back. Desktops (no battery of their own) are left alone.
Each change by itself is said in a notification (see
[When NIRUX changes something by itself](#when-nirux-changes-something-by-itself)).

```toml
[battery]
auto_profile = true                  # false: never change the profile by itself
profile_on_battery = "power-saver"   # performance, balanced, power-saver, or "keep"
profile_on_ac = "balanced"
power_saver_below_percent = 30       # power-saver only below this charge; 0 never, 100 always
```

```sh
niructl powerprofile auto     # apply the profile for the current power source now
niructl powerprofile status   # also shows auto=, auto_target=, battery_percent= and hold=
```

The desktop modes' baseline (`~/.config/niruwm/mode-baseline.toml`) keeps
`power_profile = "auto"` when the battery settings chose the profile, so saving the
baseline on battery no longer makes `power-saver` this computer's own (NIRUWM 0.53). An
older baseline with `power-saver` needs no edit: while the profile follows the charger,
the charger decides.

### Frugal mode on battery

On battery a laptop goes easy on itself (NIRUWM 0.40.0 and later): the bar's media title stops scrolling and the compositor (picom) stops, so no shadows or transparency. To keep transparency on battery while frugal mode does the rest, set `frugal_compositor = false` (NIRUWM 0.44.0, or NIRU Settings > Window manager > Battery and power > Frugal mode stops the compositor); a change on battery applies at once. The screensaver and the lock screen keep their full look on battery; to save more, switch on their battery saver (`battery_saver = true` in `~/.config/niruui/screensaver.toml` or `lock.toml`, or NIRU Settings > Screensaver and Lock screen): the screensaver then shows the still dark scene (NIRUSCREENSAVER 0.22.1) and the lock screen a still scene (NIRULOCK 0.39.1). When the charger comes back, everything returns. Studio mode wins: while it is on, the compositor is left to it.

```toml
[battery]
frugal = true            # false: keep everything as it is on battery
frugal_compositor = true # false: keep the compositor (transparency) on battery
```

```sh
niructl frugal           # on or off, and why
```

Desktops (no battery of their own) never use it. An older bar, screensaver or lock screen simply keeps moving. The log line, the notification and `niructl frugal` say exactly what it did: the bar, whether the screensaver and lock screen turn still (only with their own battery saver) and what happened to the compositor. Frugal mode says in a notification when it turns on or off (see [When NIRUX changes something by itself](#when-nirux-changes-something-by-itself)).

## Battery charge limit

A laptop that is mostly plugged in lasts longer when the battery is not kept at 100 %. NIRUX stops charging at 80 % by default:

```toml
[battery]
charge_limit = 80        # 50 to 100; 100 means no limit
```

```sh
niructl battery status   # level, the limit, and whether this laptop supports one
niructl battery full     # charge to 100 % once, until the next login
niructl battery limit    # back to the limit now
niructl battery apply    # set the limit from config.toml (done at every login)
```

Quick Settings has the same switch: *Charge to 100 % once*, or *Back to the 80 % charge limit*.

The limit needs firmware support. ThinkPad, Framework and many Dell, ASUS and Lenovo laptops have it; many HP models do not. `niructl battery status` and `nirux doctor` say which it is. NIRUX installs a udev rule (`/etc/udev/rules.d/90-nirux-battery.rules`) so the limit can be set without root; after the first installation, log in again.

## Sleep that saves to disk (hibernate)

Since NIRUX 0.12.308 a laptop can save itself to disk after a while in sleep: it writes its memory to an encrypted swap file and switches off, so the battery lasts days in a bag. At the next start you type the disk password in the NIRUX boot look as usual, and every window comes back as it was. NIRUSLEEP does it; it is off until you turn it on:

```sh
nirux hibernate on          # set it up (a swap file the size of the memory)
nirux hibernate             # on or off, the swap file, the delay
nirux hibernate delay 3h    # sleep three hours first (minutes work too; 0: plain sleep)
nirux hibernate doctor      # check every part
nirux hibernate off         # plain sleep again, the swap file removed
```

How long it sleeps first is a setting:

```toml
[battery]
hibernate_after_minutes = 120   # 0 keeps plain sleep
```

`nirux hibernate delay` writes it there and applies it at once; a change made by hand applies at the next `nirux update` (the nightly one too) or with `nirux hibernate apply`.

- The suspend key, `niructl suspend`, the power menu and closing the lid all sleep first and hibernate after the delay. On the charger it only sleeps.
- Only on an encrypted disk (LUKS): the saved memory holds open documents and passwords. Not with Secure Boot's kernel lockdown, which forbids hibernation.
- The swap file is its own (on btrfs in a subvolume of its own, so no snapshot takes it in). Swap that was there before is left alone.
- Every kernel in the boot menu, recovery entries too, reads a saved image back before it starts, so a sleeping session cannot be lost by choosing another kernel.
- `nirux hibernate off` and `nirux uninstall` put everything back.

## Keyboard lighting

Since NIRUX 0.12.411 the lighting of a QMK keyboard with VIA, such as a Keychron, follows NIRUX. While you work it shows the theme accent; it changes with the theme. The screensaver, the lock, studio mode and the NIRUX games each have their own look, and the theme look comes back when they end. NIRUX only sets the lighting: it never changes the keymap.

| When | Look (defaults) |
|---|---|
| You work | The theme accent, solid, brightness 180 |
| The screensaver runs | Slow breathing in the accent |
| The screen is locked | Dark |
| Studio mode is on (a DAW is open) | The accent, solid and dim (40) |
| A NIRUX game runs | A rainbow wave across the keys |
| No key press or mouse movement for 5 minutes, or the display is off | Dark |

If several apply, the lock wins, then idle, the screensaver, studio mode and a game.

### Dark when idle

Since NIRUX 0.15.90 every QMK/VIA keyboard goes dark after 5 minutes without a key press or mouse movement, and at once while the display is off (standby, suspend or off). The first key press or mouse movement lights it again within milliseconds, with the look that applies. NIRUX reads the input from the X server itself (XInput 2 raw events, the same clock as NIRUIDLE), so a video that keeps the screen awake is not input and the keyboard still goes dark. The flashes, the lock and the status lights of a Keychron (recording, armed, mic muted, camera) stay above it, so they still show; the screensaver, studio, game and theme looks go dark. Dark is never saved in the keyboard.

`idle_off_minutes` in `[keyboard]` sets the minutes (0 to 1440; 0 = never, default 5). The login screen does the same: NIRU Login 0.9.0 runs `nirux-core keyboard greeter`, which darkens every VIA keyboard after the same minutes without input and lights it again on input. NIRUX installs a copy of nirux-core for it as `/usr/local/libexec/nirux-core` and writes the value as `keyboard_idle_off_minutes` to `/etc/nirulogin/theme.toml` (0 when `enabled = false`) at `nirux update` and `nirux login sync`. `nirux keyboard status` shows `Idle off: ...` and, while it is dark, `Light: idle (no input for N min)` or `Light: idle (the display is off)`. NIRUSETTINGS has it under Appearance, Keyboard lighting, **Dark after no input**.

### Status lights (Keychron)

Since NIRUX 0.12.412 a Keychron keyboard also shows four status lights. They work only while a Keychron is connected (USB vendor 0x3434, by cable or through its receiver). With another QMK/VIA keyboard, or with no keyboard, none of this runs and it costs nothing; the other keyboard follows the theme and the modes as before. With a Keychron and another VIA keyboard connected at the same time, only the Keychron shows the status lights.

| Light | When | Look (defaults) |
|---|---|---|
| Recording | REAPER records | Solid red, full brightness |
| Armed | A track is armed in REAPER, and it does not record | Dim red, slow breathing |
| Notification | A critical notification arrives | A short pulse in the theme accent |
| VMA | A VMA alert for your county arrives from NIRUTODAY | Three red and white flashes |
| Mic | You mute the default microphone | A short red flash, then a dull red glow while it stays muted |
| Camera | Any of your programs has a camera open | A calm magenta glow |

All lights, highest first:

1. a flash (notification, VMA or mute),
2. the lock,
3. recording,
4. armed,
5. mic muted,
6. camera,
7. idle (no input for `idle_off_minutes`, or the display is off),
8. the screensaver,
9. studio mode,
10. a game,
11. the theme.

The lock stays above recording, so a locked computer stays dark. A flash is a short overlay: afterwards the light that applies comes back by itself. While REAPER records, and while the screen is locked, only a VMA flashes. Normal and low notifications never flash. Critical notifications pulse at most once every 10 seconds (`flash_gap`), so a burst never strobes; a VMA has its own limit of one every 20 seconds and always gets through, also while you record or the screen is locked. While NIRUNOTIFY's do not disturb is on, critical notifications do not pulse, unless `critical_ignore_dnd = true` in NIRUNOTIFY's configuration. A VMA flashes anyway. None of the status lights is ever saved in the keyboard.

How each light knows:

- **Recording and armed:** reaper-suite 1.4.0 and later installs a small script in REAPER, `Scripts/NIRUX/nirux_status.lua`. It starts with REAPER from the same block in `Scripts/__startup.lua` as NIRUX Auto Color. It looks at REAPER's play state and the armed tracks, and only when that changes writes one line, such as `recording 4242`, to `$XDG_RUNTIME_DIR/nirux-reaper-UID.state`. NIRUX notices the change at once (inotify). It also checks that this REAPER process still runs, so the lamp goes off when REAPER exits or crashes. A REAPER that was running when reaper-suite was updated gets the lamp at its next start. Nothing is written into your projects or `reaper.ini`.
- **Notifications:** NIRUX listens on the session bus with `dbus-monitor` (read only), so notifications are never delayed and any program's notifications count. A VMA is a critical notification from NIRUTODAY whose title starts with "VMA". NIRUTODAY fetches only the VMA for the county in its settings, so these are the ones for your area.
- **Mic:** `pactl subscribe` reports changes, and NIRUX asks whether the default source is muted. A new default source is followed. This works with PipeWire (pipewire-pulse) and PulseAudio. Without `pactl` there is no mic light.
- **Camera:** NIRUX is told when a `/dev/video*` node is opened or closed (inotify). Half a second later it looks which of your programs still hold one, so a quick probe of the camera does not light up. The extra metadata node of a webcam is ignored. NIRUX itself never opens a camera. Programs of other users cannot be seen.

`nirux keyboard status` shows the light that is on and why, for example `Light: recording (REAPER (pid 4242) is recording)`. Every light can be switched off in `keyboard.toml`, and every look can be changed there.

### How it works

- The keyboard is found by its VIA interface (USB raw HID, usage page 0xFF60). Any number of keyboards can be connected, through a cable or a wireless receiver.
- Plug a keyboard in, or wake the computer, and it takes the current look within a second or two. You can move one keyboard between your NIRUX computers: each puts its own theme on it.
- Only the theme look is saved in the keyboard, and only when it changed (a new theme, or a keyboard that comes from another computer). The other looks are never saved, so the keyboard's memory is not worn by every screensaver, and a keyboard plugged into a computer without NIRUX shows the last theme.
- The accent is the theme's focus colour, or `accent` or `focus` in `appearance.toml`. LEDs make pale colours look white, so NIRUX makes the accent more saturated on the keyboard, and a grey accent (Niru Noir, The Norns) becomes the NIRUX amber, as in NIRUX AUDIO.
- A session helper does the following. The theme hook starts it at login and restarts it after an update. It is `nirux keyboard watch`, a process named `nirux-keyboard` with its log in `~/.local/state/nirux/keyboard.log`. Since NIRUX 0.13.2 it is part of `nirux-core` and no longer needs Python: the commands answer in a few milliseconds and the helper uses about 1 MB of memory. It hears new keyboards from udev, studio mode from NIRUWM and a wake-up from the clock. While a keyboard is connected, it looks for the screensaver, the locker and the games every two seconds. An update tells it once the new version is active, and it restarts itself into it. This works over SSH too (`nirux fleet`, a rollout): a shell without `XDG_RUNTIME_DIR` finds the watcher in `/run/user/UID`, so `nirux keyboard status` there shows it running, and an update over SSH never starts a second one. When no watcher runs, an update over SSH starts it on the display of the running NIRU session.
- `nirux install` and `nirux update` install a udev rule, `/etc/udev/rules.d/70-nirux-keyboard.rules`. It lets the person at the computer use the VIA interface of a keyboard, and nothing else: not the interface that carries the key presses. This works on Debian, Arch and Void (logind or elogind, systemd-udevd or eudev). Your own group is the fallback. A keyboard that is already plugged in when the rule arrives gets access at once.

### Commands

```sh
nirux keyboard                  # status: keyboards, VIA version, values, mode, watcher
nirux keyboard --json           # the same as JSON
nirux keyboard theme            # put the theme look on now (and save it if it changed)
nirux keyboard off              # dark until `nirux keyboard theme`
nirux keyboard set --color ff6600 --effect breathing --brightness 120 --speed 40
nirux keyboard set --color theme --save   # --save keeps it in the keyboard
nirux keyboard mode screensaver # show one look now: normal, screensaver, lock, studio, game
nirux keyboard mode recording   # a status look (Keychron): recording, armed, mic, camera
nirux keyboard mode vma         # play a flash once: critical or vma
nirux keyboard effects          # the effects of each keyboard, by name and number
```

`set` and `mode` last until the next change of mode or theme. The status looks and flashes are shown on Keychron keyboards only. `off` lasts until `nirux keyboard theme`, also after a restart. The keyboard keeps the theme look it has saved, so it lights up again on another computer.

### keyboard.toml

`~/.config/nirux/keyboard.toml` changes the looks or turns the feature off. It is optional: without it NIRUX uses the values in the table above. A change takes effect within two seconds. Every key is in the [configuration reference](14-configuration-reference.md#configniruxkeyboardtoml).

```toml
[keyboard]
enabled = true          # false: NIRUX never touches the keyboard lighting
follow_modes = true     # false: only the theme look
games = ["nirux-thegame", "nirux-ii", "nirux-iii", "nirux-iv"]
idle_off_minutes = 5    # dark after this long without input (0 = never)

[keyboard.theme]
color = "theme"         # the accent, a hex colour, or "keep"
effect = "solid"
brightness = 180        # 0 to 255
speed = 64

[keyboard.lock]
brightness = 12         # a faint glow instead of dark
```

The looks are `[keyboard.theme]`, `[keyboard.screensaver]`, `[keyboard.lock]`, `[keyboard.studio]` and `[keyboard.game]`. A look takes what it leaves out from `[keyboard.theme]`.

The status lights of a Keychron have their own switches in `[keyboard]` and their own looks:

```toml
[keyboard]
recording_lamp = true       # REAPER recording and armed
notification_flash = true   # critical notifications and VMA
flash_gap = 10              # seconds between two notification pulses (2 to 600)
mic_lamp = true             # a flash when the microphone is muted
mic_glow = true             # and a glow while it stays muted
camera_lamp = true          # a camera in use

[keyboard.camera]
color = "00a0ff"            # blue instead of magenta
brightness = 40
```

The status looks are `[keyboard.recording]`, `[keyboard.armed]`, `[keyboard.mic]`, `[keyboard.camera]`, `[keyboard.critical]` (the peak of the pulse) and `[keyboard.vma]` (the colour that alternates with white). `follow_modes = false` turns off the screensaver, lock, studio and game looks, not the status lights.

### Keyboards and effects

- **Keychron** keyboards with RGB (K, Q, V and C series, the Ultra 8K boards too) have 25 effects by name: `nirux keyboard effects` lists them. The NIRUX looks use `solid`, `breathing` and `cycle-left-right`.
- **Other QMK keyboards** number their effects by what their firmware has. NIRUX knows only `off` and `solid` by name there and uses solid for the other looks. Give an effect by its number (VIA shows them), for example `effect = 3`.
- A keyboard with `rgblight` instead of `rgb_matrix` gets the colour and brightness. One with a single-colour `backlight` gets the brightness. A VIA keyboard without lighting is shown in the status and left alone.
- **Wireless:** the Keychron Ultra-Link 8K receiver has the same VIA interface and gets the same access. While the keyboard is on its cable, the receiver does not answer and the status says so. NIRUX asks the receiver again when the cable goes, so a keyboard that answers through its receiver in 2.4 GHz mode gets the look the same way. This was not tested with the keyboard in 2.4 GHz mode. Bluetooth does not carry VIA.
- Per-key colours (Keychron Launcher) are not used: standard VIA cannot set them, and the theme look replaces a per-key effect.

If the status says there is no access, run `nirux update` once to install the rule, or unplug the keyboard and plug it in again.

## See also

- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [05-launcher.md](05-launcher.md)
- [06-lock-and-screensaver.md](06-lock-and-screensaver.md)
- [12-extras.md](12-extras.md)
- [14-configuration-reference.md](14-configuration-reference.md)
- [16-commands.md](16-commands.md)
