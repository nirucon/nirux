# Troubleshooting

Where to look first, the logs, and fixes for common problems.

## Start here

```sh
nirux status        # programs, session file, PAM, polkit, generation, manual
nirux doctor        # status, plus tools, audio, capture, config checks and the live session
nirux doctor --fix  # the same, then repairs what it safely can, after asking
niructl explain     # what is going on with this session
```

`nirux doctor` ends with a list of the problems it can repair itself.
`nirux doctor --fix` shows that list, asks once, and then repairs them; `--yes`
skips the question (for scripts). What it repairs:

| Problem | Repair |
|---|---|
| NIRUX packages missing | installs them with the distribution's package manager (sudo) |
| Backlight present but not readable | installs the NIRUX backlight rule and adds you to the `video` group (sudo; log in again for the group) |
| Battery charge limit supported but not writable | installs the NIRUX battery rule (sudo) |
| NIRUBAR not running, or not on every monitor | restarts the bar |
| No notification daemon | starts NIRUNOTIFY for this session |
| `niruidle` not running | starts it for this session (screen saver, idle lock) |
| Night light schedule set but not running | starts the schedule's watcher for this session |
| No default audio sink, with PipeWire as systemd user services | restarts PipeWire, pipewire-pulse and WirePlumber and checks the output runs (`fixaudio`) |
| A stuck PipeWire graph (the driver runs no cycles while streams wait) | `fixaudio`: the same restart, on Void too |
| External monitor brightness (DDC/CI) chosen with `nirux extras install ddc` but half done | finishes it: ddcutil, the `i2c-dev` module, the group and the udev rule (sudo); never installed without that choice |

Session repairs are offered only inside a running NIRUWM session. Anything else
`doctor` reports, such as an invalid configuration, is left to you:
`niructl config undo` takes back the last configuration change.

`nirux doctor` checks the live window manager, bar, notification daemon, night
light and idle daemon only inside a session; over SSH or from a text console it says
the live check was skipped. In the launcher, the **Health** view
(`nirulauncher --health`) shows installed and running
programs, session, audio, network, display and capture status, with a link from each
row to its settings view or diagnostic command.

## Logs

| Log | What is in it |
|---|---|
| `~/.local/state/niruwm/session.log` | Session and window manager, capped at 8 MB, older lines in `session.log.1` to `.3` |
| `~/.xsession-errors` | What a display manager session wrote before NIRUWM's own log |
| `~/.local/state/nirux/update-power.log` | Phases of `nirux update-reboot` and `update-shutdown` |

```sh
tail -f ~/.local/state/niruwm/session.log
```

## The session daemon

Since NIRUWM 0.40.0 one small background process, `niructl session`, does the session's quiet work: the night light schedule, the power profile that follows the charger, the display profiles, places, frugal mode on battery, and locking before the machine sleeps. It sleeps until something happens (a screen, the charger, the network, a config edit, the clock) and replaces five helpers of older versions.

```sh
niructl session status    # each part: running, waiting (another process does it) or not used here
```

The session starts it at login, stops it at logout and starts it again after an update. The older commands (`niructl nightlight watch`, `powerprofile watch`, `display watch`, `place watch`) still run one part on their own; a part never runs twice. `nirux doctor` counts either as running.

## The session helpers in one process (NIRU-SESSIOND)

From NIRUX 0.15.0 one process, `niru-sessiond`, runs four session helpers that
used to be four programs: the session daemon above, the idle ladder (NIRUIDLE:
screensaver, lock, display off), the clipboard history and the touchpad
gestures. Each helper is a task on a thread of its own with the same code as the
separate program, so it behaves the same; the session uses less memory and has
fewer processes. NIRUNOTIFY, NIRULOCK, NIRUWM, NIRUBAR, NIRUSHARE, NIRULINK and
NIRUDICTATE stay separate programs.

```sh
niru-sessiond status          # each task: running, restarting, failed, stopped or off
niru-sessiond status --json   # the same for scripts
niru-sessiond restart idle    # start a task again that failed or stopped
niru-sessiond tasks           # what each task does
```

`niructl session status` still shows the parts of the session daemon. When a
task fails (a crash inside it, or it ends with an error), only that task stops;
the others keep running. It is started again after 1 second, then 2, 4 and so on
up to a minute. After five failures within ten minutes it is left stopped:
`niru-sessiond status` shows it as `failed` with the last error, and
`niru-sessiond restart TASK` tries again. Every start, failure and restart is in
the session log, for example
`niru-sessiond: clipboard panicked: ...; restarting in 1 s`.

The session starts NIRU-SESSIOND when it is installed and uses the separate
programs when it is not, when it does not start, or when
`~/.config/niruwm/session.conf` has `START_SESSIOND=0` (log in again after
changing it). `START_IDLE=0`, `START_GESTURES=0` and `START_SLEEP_LOCK=0` turn off
the matching task, as they did the separate programs. `niructl restart-wm`
replaces NIRU-SESSIOND when its program changed, except while the screen is
locked or the screensaver is up.

## Check a configuration file

```sh
niruwm --check-config
nirubar --check-config
nirulauncher --check-config
nirunotify --check-config
niruidle --config
nirulock --config
niruscreensaver --config
```

A typing error in `config.toml` never ends the session or hides the bar. At login
NIRUWM and NIRUBAR start with the last settings that worked (kept in
`~/.local/state/niruwm/config.last-good.toml`), or the defaults when there are
none, and a notification says where the error is, for example
`config.toml line 213: expected '.', '='`. A reload with an error keeps the
current settings and shows the same notification. Fix the line, then
`Super+Shift+R` or `niructl reload`. The error is also in the session log.

## Common problems

| Problem | What to do |
|---|---|
| A new release is installed but nothing changed | Log out and back in. A running window manager is never replaced by an update. `nirux status` says when the running WM is from an old generation. |
| Something broke after an update | `nirux rollback`, then log in again. Configuration: `nirux restore latest --dry-run`, then `nirux restore latest`. See [Keeping NIRUX up to date](11-updates.md). |
| *NIRUX went back to the previous version* at login | Two logins on the new release did not reach a working session, so NIRUX returned to the previous programs and the configuration from before the update ([Automatic rollback](11-updates.md#automatic-rollback)). The details are in `~/.local/share/nirux/session/log`. `nirux update` tries the new release again. |
| The screensaver, the clipboard history, gestures or the night light stopped working | `niru-sessiond status` shows whether the task is running or failed, and its last error; `niru-sessiond restart TASK` starts it again. The cause is in the session log. |
| A configuration change did nothing | `niruwm --check-config`, then `niructl reload` (or `Super+Shift+R`). |
| The bar is missing or wrong | `niructl restart-bar`. `niructl bar show` if it was hidden with `Super+Alt+B`. |
| The screen went back to the login screen | Read the session log. A deliberate quit is logged as `quit requested ...`, a crash as `niruwm stopped with status N ... starting it again`. After a crash NIRUWM restarts with the open windows; only four crashes within a minute end the session. |
| The session does not start, or a display manager opens only a terminal | `nirux repair-session`, then choose the **NIRUWM** session in the greeter (Debian's *Default Xsession* is not NIRUWM). |
| A setting change made things worse | `niructl config undo` goes back one working version (again for one more); `niructl config history` lists them. |
| The wallpaper is wrong or missing | `niructl wallpaper status` says why. `niructl wallpaper follow-theme on` returns to theme wallpapers; `nirux repair-wallpaper` repairs the setup. |
| Windows are on a screen that is gone | `niructl windows rescue` (try `--dry-run` first) moves them to a connected screen. |
| A display profile does not apply | `niructl display doctor` shows what matches and what is missing. See [Displays and profiles](09-displays.md). |
| A key does nothing | `Super+F1`, then `Ctrl+R` and press the key: the cheat sheet tells what it is bound to and flags clashes. On Swedish layouts use `Super+F1` instead of `Super+/`. |
| No sound anywhere, although volumes and outputs look right (PipeWire's graph is stuck) | Run `fixaudio` (`nirux audio fix`): it restarts PipeWire, pipewire-pulse and WirePlumber, puts studio mode's buffer back and checks that the default output runs again. `nirux audio check` and `nirux doctor` name a stuck graph. See [No sound anywhere: fixaudio](10-sound-notifications-studio.md#no-sound-anywhere-fixaudio). |
| The phone does not see this computer in LocalSend | With the firewall on, port 53317 must be open from the local network: `nirux update` opens TCP and UDP 53317 (comment `LocalSend`) when the LocalSend app is installed or LocalSend is on in NIRU Share, and `nirux doctor` says when LocalSend runs but the port is blocked. Phone and computer must be on the same local network. See [Send to phones: LocalSend](01-getting-started.md#send-to-phones-localsend). |
| No sound, or videos play silently | `niruio doctor` (or `Super+Shift+A`, Doctor tab) follows the sound from the program to the device and offers a fix; `niruio doctor --fix` applies them. A whole kind of program that stays silent (every video in mpv, every game) is usually a role WirePlumber remembers as muted: `niruio saved`, then `niruio reset --silencing`. `niructl audio status`, `niructl audio outputs`; `nirux doctor` checks for a default PipeWire sink. Only "Dummy Output" on Void: the sound card appeared while udev was starting; NIRUX's `nirux-udev-replay` service fixes it at the next start (`sudo sv status nirux-udev-replay`). See [Sound, notifications and studio mode](10-sound-notifications-studio.md). |
| Bluetooth audio does not work | `nirux doctor` reports a missing BlueZ SPA plugin: install your distribution's PipeWire BlueZ package. A headset that sounds like a telephone is in headset mode: NIRUIO's Cards tab switches it to hi-fi playback. |
| A microphone records nothing, or the camera is missing | `niruio doctor` checks the input (muted, turned down, ALSA capture switch, unplugged port) and the cameras (present, `video` group, held by another program). |
| I am stuck in strict focus (the bar shows only the clock, no notifications) | Press `Super+Ctrl+Escape`, click the clock and choose **End strict focus**, or run `niructl mode default` in a terminal (`Super+Enter`). A timed strict focus also ends by itself. See [Leaving strict focus](10-sound-notifications-studio.md#leaving-strict-focus). |
| Notifications stopped popping up | `niructl dnd status` says the level: `dnd meeting` lets only calls and reminders through, `dnd hold` holds everything until it ends; `niructl dnd off`. `niructl mode status` shows whether a desktop mode set it. |
| Meeting mode came on by itself | A call app used the microphone or a camera: `niructl mode status` says `meeting (auto:call)`, and the mode from before comes back 45 seconds after the call. Choose any mode to keep it, or turn it off: NIRU Settings, Window manager, Meeting mode, or `[modes.auto_meeting] enabled = false`. If an app that is not a call starts it, add it to `ignore` |
| Default does not put my settings back the way I like them | Default is this computer's baseline, taken the first time a mode was chosen. Set things up, then `niructl mode baseline save` (or **Save current as this computer's default** in the launcher's Modes view). |
| An external monitor's brightness cannot be changed | External monitors need the opt-in `nirux extras install ddc` and a new login; `nirux doctor` says what is missing. Some monitors, TVs and docks do not answer DDC/CI. See [External monitors (DDC/CI)](09-displays.md#external-monitors-ddcci). |
| Animations stutter on an AMD laptop screen (the lock screen, the screensaver, typing) | Panel Self Refresh. `nirux doctor` says whether it is off; `nirux update` or `nirux doctor --fix` turns it off from the next start. See [Smooth animations on AMD laptop screens](09-displays.md#smooth-animations-on-amd-laptop-screens). |
| Brightness keys do nothing | `nirux doctor` says whether `brightnessctl` can read the backlight; it needs udev or group permissions. |
| Video in Helium or Teams uses the processor | `nirux doctor` shows the graphics card and whether hardware video is on, and why not; `nirux doctor --fix` installs missing packages. Restart Helium after it is turned on. See [Hardware video in Helium](11-updates.md#hardware-video-in-helium). |
| Netflix or another service says the browser is not supported, or the video stays black | `nirux widevine` shows whether the Widevine module is on; `nirux widevine on` installs it. Quit Helium (every window) and start it again. See [Netflix and other protected video in Helium](11-updates.md#netflix-and-other-protected-video-in-helium). |
| Icons show as boxes or letters, or the text looks different from usual | `nirux doctor` checks Nirufont: installed at the pinned version, fontconfig finds every family, the icons are in the font. `nirux doctor --fix` rebuilds the font cache; `nirux update` or `nirux repair` installs Nirufont again. Until then the apps use the older fonts (JetBrains Mono, Font Awesome, Noto Sans). See [Fonts: Nirufont](08-themes-and-wallpapers.md#fonts-nirufont). |
| Screenshots or recording fail | `nirux doctor` checks `ffmpeg` with `x11grab`, `slop`, `maim` and the camera device. |
| A window takes only half the screen on a workspace with nothing else on it | An application's tray icon was handled as a window of its own (before NIRUWM 0.37.12). After the update, `niructl restart-wm` takes it out of the layout; if the icon is still missing from the bar, `niructl restart-bar` or start the application again. |
| The camera does not show while a film plays in the NIRUCLIP editor | The camera plays from a copy of its track that is made in the background the first time a recording is opened; it shows a moment later. Check that the **Camera** lane's switch is on and that the clip's camera bar covers the playhead. Its shape, border and shadow show only with `P` and `E`. |
| The disk is filling up | `nirux clean` shows what can be freed (package cache, the journal above 200 MB, thumbnails, old NIRUX generations and snapshots, trash older than 30 days), asks once and cleans; `--dry-run` only shows. The bar's red disk icon opens it. `niructl storage review` looks at your own files. |
| Wi-Fi, sound or a screen is wrong after sleep | NIRUWM runs `nirux resume-check --notify` a few seconds after the computer wakes: it switches a Wi-Fi that does not reconnect off and on, restarts PipeWire when it does not answer, re-applies the display profile and checks Tailscale (a root sleep hook restarts its daemon). Programs that ran before the sleep (your autostart programs and tray apps) and died with it are started again, then once more a minute later. It notifies only when it fixed something or could not. Run `nirux resume-check` yourself; the last 50 runs are in `~/.local/state/nirux/resume-check.log`. |
| The computer hangs on the way into suspend (systemd, often with a login screen on its own console) | systemd 256 and later freeze the sessions before sleep, and a frozen login screen cannot answer the console switch. NIRUX writes `/etc/systemd/system/systemd-{suspend,hibernate,suspend-then-hibernate,hybrid-sleep}.service.d/50-nirux-no-freeze.conf` (`SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false`) with `nirux update`; `nirux doctor` checks it (a drop-in of your own with the same setting counts). Not on Void (elogind does not freeze). |
| An external screen stays black ("no signal") after it slept, after a KVM switch or at the login screen | NIRUWM 0.56.0 lights a returning screen by itself and tries again after 2 to 32 seconds; NIRULOGIN 0.8.1 lights every connected screen at the login screen. See [A screen that comes back by itself](09-displays.md#a-screen-that-comes-back-by-itself). Still black: `niructl display doctor`, and save older profiles again so they have identities. |
| A locked screen stays lit while a video tab is open | Fixed in NIRUWM 0.56.0: a program's wake lock counts only while the screen is unlocked. See [Programs that keep the screen awake](06-lock-and-screensaver.md#programs-that-keep-the-screen-awake). |
| REAPER starts without sound after an interface moved to another computer | REAPER was set to an ALSA card that is gone. reaper-suite 1.9 switches REAPER to JACK by itself when it starts and keeps a backup (`reaper.ini.before-jack-...`); `reaper-suite --audio-device` shows what it sees. See [REAPER: the ALSA device is gone](12-extras.md#reaper-the-alsa-device-is-gone). |
| Xruns at 128 frames while the network is busy (a sync, an update) | `nirux audio check` warns when the default route goes through a USB network adapter on the same USB controller as the audio interface. Use the built-in port (give it the lower route metric; `nirux audio check --fix` does it with NetworkManager, `--fix-undo` goes back) or plug the adapter into another controller. See [the network beside the audio interface](10-sound-notifications-studio.md#recording-at-small-buffers-nirux-audio-check). |
| NIRUDAW or REAPER crackles at 128 frames (xruns, a red CPU lamp) | Run `nirux audio check` and follow what it says: realtime limits (`reaper-suite --tune`, then log out and in), the `audio` group, the charger and studio mode with `[studio] pipewire_quantum = 128`. NIRUDAW 1.15 runs its workers real time and keeps the CPUs awake while sound runs; the CPU popover shows both. See [Recording at small buffers](10-sound-notifications-studio.md#recording-at-small-buffers-nirux-audio-check). |
| NIRUDAW crackles at 128 frames only when studio mode is off, or on a desktop computer with the *balanced* power profile | The CPU clocks down between audio blocks. Studio mode sets the CPU's energy preference to `performance` while it is on (NIRUWM 0.60, `[studio] cpu_performance = true`); `niructl studio status` shows the "CPU:" line. If it says the files are root's, run `nirux update` (it installs `/etc/udev/rules.d/70-nirux-cpu-performance.rules`) and check that you are in the `audio` group (`nirux audio check`). See [The CPU at full speed](10-sound-notifications-studio.md#the-cpu-at-full-speed). |
| The CPU stays at `performance` after studio mode | Studio mode puts back exactly what it changed when it turns off, at logout, and after a crash when the next session starts; a value changed by someone else meanwhile is left alone. `niructl studio status` says what it holds; `niructl studio off` puts it back. |
| No sound after a perf test (`nirudaw perf-gate`, `tools/reaper-compare.sh`) | A forced buffer or rate left behind can stop PipeWire's graph. `pw-metadata -n settings 0 clock.force-quantum 0` and `pw-metadata -n settings 0 clock.force-rate 0`; if that does not help, `systemctl --user restart pipewire wireplumber` while no sound plays. `reaper-compare.sh` checks this after every run and clears a forced buffer itself. |
| NIRUDAW's buffer "does not take" (Settings or RAISE BUFFER says 256, it runs 128) | Update to NIRUX 0.15.94 (NIRUWM 0.59, NIRUDAW 1.16.1): studio mode's forced buffer used to beat the DAW's. Now NIRUDAW asks studio mode and its PLAY or RECORD buffer runs; the CPU popover's BUFFER section says what runs and who holds it. `niructl studio buffer` shows the same from a terminal; "held" means another program records. A buffer forced by something else is named by `nirux audio check` (`pw-metadata -n settings 0 clock.force-quantum 0` clears it). |
| NIRUDAW shows "no project" and "no audio device" after a quit, or an engine stays at high CPU after the window closed | NIRUDAW 1.16.1 could hang at quit (the engine never exited; the next window attached to it). Update to NIRUX 0.15.95 (NIRUDAW 1.16.2): a quitting engine closes its socket first, a new window starts a fresh engine that waits for the old one, and a watchdog ends an engine that cannot close its device within 6 seconds (`$XDG_RUNTIME_DIR/nirudaw/engine.log` says so). On 0.15.94, `pkill -f "nirudaw --engine"` ends a stuck engine. |
| `/tmp/.nirux-secret.*` or `/tmp/.nirux-askpass.*` files after an update | A failed `nirux update` before 0.15.95 could leave the sudo password there. Delete them. From 0.15.95 such files live in `$XDG_RUNTIME_DIR` (0600) and are removed on every exit. |
| Audio tracks drift against the MIDI tracks, or NIRUDAW says "The sound card runs at 44.1 kHz, the project is 48 kHz" | A player (NPLAY, a browser) switched the sound card to its file's rate. Stop the player, or press FIX RATE in NIRUDAW (TOOLS, Ctrl+K); with studio mode on, NIRUDAW holds the project's rate by itself (NIRUWM 0.60). For REAPER: `niructl studio buffer record --rate 48000`. See [The sample rate](10-sound-notifications-studio.md#the-sample-rate-the-sound-card-at-the-projects-rate). |
| Crackles when the browser or mail program is busy | Turn studio mode on (it is on by itself while a DAW is open): from NIRUWM 0.60 its [real-time shield](10-sound-notifications-studio.md#the-real-time-shield) lowers desktop programs and keeps them off the audio core. `niructl studio status` shows it ("shield: on; ..."), and `nirux audio check` says when your session cannot lower priorities (then only the audio core is kept free). |
| A program is slow while studio mode is on | The shield runs desktop programs at a lower priority while you record. Add it to `[studio] shield_exempt` (for example `["obs"]`), and turn studio mode off and on again, or set `shield = false` (it gives everything back at once); studio mode off always gives every program its own priority back. |
| Crackles while a sample sync or backup runs | From NIRUX 0.15.94 `nirux samples sync` and `nirux backup` run at the lowest CPU and disk priority and pause while studio mode is on; `--anyway` runs them at once. |
| A USB audio interface shows up as two "analog surround" devices, or the DAW gets xruns | `nirux audio studio-interfaces status`: known studio interfaces use the pro-audio profile. WirePlumber reads the rule when it starts: log out and in, or run `systemctl --user restart wireplumber` while no sound plays. See [USB studio interfaces](10-sound-notifications-studio.md#usb-studio-interfaces-the-pro-audio-profile). |
| `nirux doctor` says the Helium in use is not the one NIRUX manages | A distribution package (such as `helium-bin`) runs instead of NIRUX's Helium, without its flags. Remove the package and its package source and run `nirux update --browser helium`, or run `NIRUX_SYSTEM_BROWSER=none nirux update --browser helium`. See [Update](11-updates.md#update). |
| Pinned tabs are not the same on my machines | `nirulink pins` shows whether the sync is on, the peers and the last sync; `nirulink pins sync` syncs now. Both machines must be paired (`nirux handoff trust HOST` on each) and Helium restarted once after the update. |
| The screensaver or lock never comes although nobody is at the computer | The bar's eye (`awake`) says who keeps the screen awake. Click **Ignore** on a program's row, or run `niructl idle ignore APP`, to let the screen sleep in spite of that request until the program ends it. See [Keep the screen awake](06-lock-and-screensaver.md#see-who-keeps-the-screen-awake-and-ignore-one-request). |
| A red warning sign in the bar while recording | Studio mode saw repeated xruns (audio dropouts). Its panel names the buffer and what to try; **Dismiss** or `niructl studio xruns dismiss` removes it. See [Xruns](10-sound-notifications-studio.md#xruns-audio-dropouts-in-the-bar). |
| A display profile turns or arranges the wrong monitor | It was saved before NIRUWM 0.17, without monitor identities. `niructl display doctor` says so; `niructl display doctor --fix` upgrades it or flags it (after a backup). See [Profiles saved before screen identities](09-displays.md#profiles-saved-before-screen-identities). |
| `Super+Ctrl+Alt+1` or `2` does not switch the monitor | `nirux kvm` checks the DDC/CI setup (`nirux extras install ddc`) and lists the monitors and inputs in `~/.config/niruwm/kvm.toml`; run `nirux kvm setup` on each computer while the monitor shows it. The keys do nothing while that monitor is not connected. |
| A paired machine is missing, or pairing each pair with a code takes too long | `nirulink trust --fleet` pairs all your own machines at once (run it on a machine that shows `no nirulink serve answers there`). See [Pairing](11-updates.md#pairing). |
| Sample packs are missing on one DAW machine | `nirux samples` shows the setting, the last sync and what a sync would do; `nirux samples sync --now` syncs at once. It only adds: a pack never disappears because another machine deleted it. |
| The keyboard lighting went dark | After 5 minutes without input it goes dark (`idle_off_minutes` in `~/.config/nirux/keyboard.toml`, 0 = never); the first key press lights it again. `nirux keyboard status` says `Light: idle ...`. |
| `nirux status` says system changes are waiting | The nightly update left root steps for you: run `nirux update` once. See [Keeping NIRUX up to date](11-updates.md). |
| Downloads from GitHub fail | NIRUX falls back to the GitLab mirror by itself; see [Keeping NIRUX up to date](11-updates.md). |
| `nirux update` says `the signature of ... is not valid` | The release's checksum list does not match its signature. Nothing was changed. Do not work around it: report it. A signature check that only fails on one computer may be an outdated `minisign`; `nirux update` reinstalls it with the OS packages. |
| `warning: ... is not signed` | Only with `NIRUX_SIGNATURES=warn`: that release was published before signatures, or its signature is not uploaded yet, and the update goes on. Since 0.13.0 the default refuses an unsigned release; run `nirux update` again later. |
| `the update delta for ... did not apply` | NIRUX downloaded the whole program instead; nothing is wrong. |
| Wi-Fi cannot be controlled | See [WIFI.md](https://github.com/nirucon/nirux/blob/main/docs/WIFI.md) for the supported backends and their limits. |
| A Qt program's window never opens, for example the Nextcloud client's panel or Settings from its tray icon | NIRUWM 0.37.12 to 0.37.16 took every new Qt window for a tray icon and never showed it. Update, run `niructl restart-wm`, then open the window again (restart the program if it still thinks the window is open). `niructl debug windows` shows what the window manager knows about each window. |
| A tray program's window opens on the wrong workspace, comes back as an empty or black tile, or a workspace looks occupied by a closed window | Fixed in NIRUWM 0.37.19: a window closed to the tray is fully withdrawn (not in window lists, not on a workspace, not mapped again if the window manager crashes) and opens where you are when you click the tray icon again. A click on the empty desktop closes a tray popup such as the Nextcloud panel. Update and run `niructl restart-wm`. |
| An app (such as the Nextcloud client) asks for its login after every reboot | NIRUX installs gnome-keyring, and the login screen unlocks it with your password. After it was first installed (for example by an update), log out and in once. `nirux doctor` says whether the keyring runs. Automatic login without a password cannot unlock it. |
| Apps ask for the keyring password after you changed your login password | Change your password with `passwd` in your own session, and the keyring follows. A password set by root (`sudo passwd USER`) leaves the keyring on the old one: type the old password once when asked, then change the login keyring's password to the new one in Passwords and Keys (the `seahorse` package). |
| Plugin windows over REAPER (or another DAW) flicker | Unfocused windows were drawn translucent with a shadow. From NIRUWM 0.38.0 DAW windows and their plugin windows are opaque and NIRUX's picom.conf leaves out their shadow (see [REAPER and other DAWs](10-sound-notifications-studio.md#reaper-and-other-daws)); log out and in once after the update. If you changed `~/.config/picom.conf` yourself, add `"_NIRUWM_DAW = 1",` to its `shadow-exclude` list, or the line `shadow-exclude = [ "_NIRUWM_DAW = 1" ];` when it has none (never two `shadow-exclude` lines: picom then refuses the file). Studio mode stops the compositor altogether. |
| Workspace changes look ignored or the launcher stutters, mostly on empty workspaces | The compositor cannot keep up. NIRUX's `~/.config/picom.conf` uses `backend = "glx"` with `vsync = true` (from 0.12.278); an older file on `xrender` moves once, with a copy. Try `niructl compositor off`: if that helps, set the glx lines yourself and run `niructl compositor off` and `on`. Where glx cannot start, NIRUWM uses xrender by itself. |

## Try a new login screen safely

When you switch to NIRU Login (or another display manager), keep a working one, or a
text console login, available until you know the new one works on that machine.
From a text console you can always start the session with
`startx "$HOME/.local/bin/niruwm-session"` (never over SSH).

## Start over

Usually one part is enough, and every step can be undone:

```sh
niructl config undo         # back to the version before your last change
niructl config reset bar    # only the bar back to the defaults
niructl config diff         # what you have changed from the defaults
```

See [History, undo and reset](14-configuration-reference.md#history-undo-and-reset).
To replace the whole file:

```sh
nirux snapshot --note "before reset"   # keep what you have
nirux reset-config                     # config.toml back to the current example
```

`reset-config` keeps a `.nirux-backup` copy next to the file and discards your theme,
browser, key and bar choices in it. `nirux restore` brings back a snapshot.

## Report a problem

Include the NIRUX version (`nirux --version`), the distribution, the output of
`nirux doctor` and the relevant part of the session log. Remove anything private
before you share a log. Issues go to the repository of the component, or to
[nirucon/nirux](https://github.com/nirucon/nirux/issues) when you are not sure.

## See also

- [Keeping NIRUX up to date](11-updates.md)
- [Configuration reference](14-configuration-reference.md)
- [Command reference](16-commands.md)
