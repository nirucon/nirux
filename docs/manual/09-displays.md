# Displays

This chapter covers arranging screens with NIRU Display and `niructl display`: resolution, refresh rate, position, rotation and primary screen, saved profiles, the profile at login, automatic switching on hotplug and lid, and the doctor. It ends with brightness, night light and smooth animations on AMD laptop screens.

## How it fits together

- `niructl display` owns the screen arrangement. **NIRU Display** (`nirudisplay`) is the graphical editor, and NIRU Launcher lists the same profiles under **Displays**. All of them use the same commands, so they never disagree.
- A **profile** is a saved arrangement: every lit screen with its mode, refresh rate, position, rotation and which one is primary. Profiles are in `~/.config/niruwm/displays.toml`.
- Profiles follow their screens by identity (make, model and serial from the EDID), not by connector name.
- The screen arrangement is separate from window layouts and workspaces (see [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)).

Everything here is X11/RandR. Not offered: custom modelines, fractional per-screen scaling, ICC calibration, HDR, VRR and rotation from a tilt sensor. External monitor brightness over DDC/CI is an opt-in extra: see [ddc](12-extras.md#ddc-external-monitor-brightness-ddcci).

## Arrange screens with NIRU Display

Open **Displays** in NIRU Launcher, or run `nirudisplay`. You edit a draft; nothing changes on the screens until you press **Preview**.

1. Drag the screens into place. Edges snap, and the exact position is shown next to the screen.
2. Select a screen and set its resolution, refresh rate and rotation, enable or disable it, or make it primary. **Single**, **Extend** and **Mirror** arrange all screens at once.
3. Press **Preview**. The new layout is applied with a 15-second countdown. Press **Keep** to confirm it; **Revert**, or doing nothing, restores the previous layout.
4. Press `Ctrl+S` (**Save as...**) to save the arrangement as a profile.

Every screen has a **stable number**, shown in the canvas, the screen list and **Identify** (`I`), which shows each screen's number, connector and model on the screen itself for four seconds. Identical monitors are told apart by connector and a serial suffix. The primary screen has a `P` badge, disabled outputs have a dashed frame, and overlapping or invalid layouts are drawn in the warning colour and block Preview until fixed.

| Keys | Action |
|---|---|
| `Tab` | Move the focus between controls |
| Arrows | Move the selected screen 1 px (when no property control is focused) |
| `Shift`+arrows | Move the selected screen 10 px |
| `Space` / `Enter` | Press the focused control |
| `Enter` on mode, rate or rotation | Open its list (arrows move, `Enter` chooses, `Esc` closes) |
| Left / Right on mode, rate or rotation | Step through the values |
| `I` | Identify the screens |
| `R` | Reload the real state (the draft stays one `Ctrl+Z` away) |
| `Ctrl+Z` | Undo a draft change |
| `Ctrl+S` | Save as... |
| `0` | Fit the canvas |
| `?` / `F1` | Show the keys (in the profile name field `?` types; `F1` always works) |
| `Esc` | Close the top layer: cancel a drag, clear the focus, revert this window's preview, then close |
| `Q`, `Ctrl+Q` / `Ctrl+W` | Close (asks first during a preview or with unsaved changes) |
| `Enter` / `Esc` during a preview | Keep / revert it |

With the mouse: the wheel over the canvas zooms, the middle button pans, a click on a profile loads it and a double-click loads and previews it.

The countdown runs in a separate `niructl` process, so a crash of the window never leaves a risky layout in place. Closing the window during a preview asks whether to keep or revert; it never reverts silently.

The profile list shows a summary per profile ("3 screens, eDP + 2x 2560x1440"), a **current** badge on the profile that matches the screens now, **at login** on the startup profile, **auto** on the profile the automatic switching applied and **manual** on one kept out of it. Profiles that need a screen that is not connected are dimmed and say what they need.

```sh
nirudisplay status       # connected screens and saved profiles
nirudisplay list         # saved profiles
```

NIRU Display 0.4.0 needs `niructl` from NIRUWM 0.17 or newer for automatic switching.

## Manage profiles from the terminal

```sh
niructl monitors                       # connected screens and their RandR names
niructl display save Desk              # save the layout as it is now
niructl display list                   # saved profiles
niructl display list --json
niructl display preview Desk           # try it for 15 s, then it reverts
niructl display preview Desk 30        # ... or for 30 s
niructl display keep TOKEN             # keep the preview (the token is printed)
niructl display revert TOKEN           # revert it now
niructl display status                 # is a preview running, and how long is left
niructl display apply Desk             # switch at once, no countdown
niructl display rename Desk Office
niructl display delete Office
niructl display auto                   # all screens side by side, preferred modes, upright
```

`preview` prints a line `preview-token: TOKEN`; `keep` and `revert` need that token, so a stale command can never confirm a newer preview. If `apply` fails, the previous layout is put back. `display auto` is a good starting point to save a profile from. `save-json` and `preview-json` read a profile as JSON on standard input; NIRU Display uses them.

`nirux layout` is a short form of the same commands:

```sh
nirux layout list
nirux layout save Desk
nirux layout apply Desk
nirux layout rotate HDMI-1 left
nirux layout auto
```

## Rotate a screen

To turn one screen without making a profile (a monitor mounted upside down or standing on its side):

```sh
niructl display rotate HDMI-1 left     # normal, left, right or inverted
```

Save a profile afterwards to keep it. In NIRU Display, use the rotation button of the selected screen.

## Choose a profile for login

A startup profile is applied once by `niruwm-session` at login, before the window manager reads the screens. It is off by default.

```sh
niructl display startup show
niructl display startup set Desk
niructl display startup off
niructl display startup apply          # what the session runs at login
```

In NIRU Display this is **Use at login**. If a screen of the profile is missing, the session logs why and keeps the connected screens usable. Renaming or deleting the startup profile in NIRU Display updates the reference.

## Switch automatically on hotplug and lid

Automatic switching is off by default. When it is on, the session applies the right layout whenever screens are plugged in or out, or the laptop lid closes or opens.

```sh
niructl display automatic on           # also acts on the screens connected now
niructl display automatic off
niructl display automatic status
niructl display automatic status --json
niructl display automatic run          # decide again now, as a hotplug would
```

In NIRU Display the switch is **Automatic** in the profile header. The layout is chosen in this order:

1. **A profile that fits exactly**: every screen it names is connected and no other one. At login the startup profile wins if it fits; after that, the profile last used with these screens; then a profile matched by identity beats one matched only by connector. If several still tie, nothing is guessed: a notification asks you to pick one, and your pick is remembered.
2. **The last layout these screens had**, whether it was a profile or arranged by hand.
3. **Extend**: the current layout with each new screen placed to the right. A screen seen before gets its remembered mode, rate and rotation; a new one its preferred mode, upright. NIRU Display then offers *Automatic layout, save as profile?*.

Every automatic change shows a short notification. Nothing is changed while a preview is pending. A profile you apply by hand stays until the next hotplug or lid change.

### The lid

Closing the lid while another screen is connected turns the built-in panel off; opening it brings the panel back through the same choice, so a *Desk* profile with the panel on returns. The session is never left dark: if the last external screen goes away with the lid closed, the panel is turned back on. Whether the laptop suspends is still decided by logind (by default it stays awake when docked and suspends otherwise).

### After a suspend

Some graphics cards reset during a suspend (amdgpu does) and bring the screens back side by side and without rotation. For 45 seconds after a wake the watcher treats such a change on the same screens as the system's, not yours, and puts back the layout from before the sleep, rotation included. This happens with automatic switching off too; a change you make later is kept.

### A screen that comes back by itself

A monitor plugged in later, back from a deep sleep or switched back by a KVM often reappears as `connected` but without a picture, sometimes on another connector. Since NIRUWM 0.56.0 the display watcher lights it again by itself, with automatic switching on or off: it lights a screen that came (back) without a picture, and any connected screen when nothing that counts is lit (with the lid closed, a lit panel alone does not count while an external screen is connected, so you never stare at "no signal"). The layout is chosen as automatic switching does: a profile that fits by identity, else the last layout for these screens, else side by side at preferred modes, upright. A screen still dark is tried again after 2, 4, 8, 16 and 32 seconds. A screen you turned off yourself while another one shows the desktop stays off. The same rule runs when the watcher starts, and a monitor that left `DP-1` and returned on `DP-3` counts as a change.

The login screen does the same (NIRULOGIN 0.8.1 and later): on start and on every screen change it lights each connected screen that has no picture at its preferred mode, upright, to the right of the lit screens, so a server that started headless or a monitor that woke late no longer gives a black login screen. Screens that are already lit are never moved, so a layout from `/etc/X11/xorg.conf.d` is kept.

A screen without an EDID is remembered by connector only and may be another monitor, so it gets its remembered mode and position but is never rotated from memory: unknown screens come up upright.

### When a screen refuses its mode

After every automatic change the screens are read back and compared. If a screen refuses its saved mode or rate, the layout is relaxed: first the driver chooses the rate, then the screen's preferred mode is used. The full saved settings are tried again after 10 s, 20 s, 40 s and so on, up to every 5 minutes. The saved profile is never changed.

### Profiles in more detail

- **Identity.** Saving records each screen's make, product code, model and serial. If `DP-1` and `DP-2` swap, or a monitor moves to another dock port, it keeps its settings. Identical monitors without distinct serials, and screens without an EDID, are matched by connector.
- **Older profiles** saved before NIRUWM 0.17 match by connector. Save them again (`niructl display save NAME`, or **Save as...** under the same name) to add identities; name, place in the list and **Use at login** are kept.
- **Screens left off.** Connected screens a profile does not light are saved as deliberately off, so a *Docked* profile saved with the laptop panel off still fits, and turns the panel off, when the lid is open.
- **Manual only.** `auto = false` keeps a profile out of automatic switching; it can still be applied by hand.

The file format, for writing a profile by hand:

```toml
# ~/.config/niruwm/displays.toml
# automatic = true             # niructl display automatic on|off
# startup_profile = "Desk"     # niructl display startup set NAME

[[profile]]
name = "Desk"
[[profile.outputs]]
name = "eDP-1"
mode = "preferred"
position = "0x0"
rotation = "normal"
primary = true
[[profile.outputs]]
name = "HDMI-1"
mode = "2560x1440"
rate = 59.95                   # optional; without it xrandr chooses
position = "1920x0"
rotation = "normal"
primary = false
[profile.outputs.identity]
manufacturer = "DEL"
product_code = 41234
model = "DELL U2723QE"
serial = "ABC1234"

[[profile]]
name = "Presentation"
auto = false                   # never chosen automatically
[[profile.outputs]]
name = "HDMI-1"
mode = "preferred"
position = "0x0"
rotation = "normal"
primary = true
```

A profile leaves a screen off on purpose with `[[profile.off]]` and `name = "eDP-1"`. The full example is [displays.example.toml](https://github.com/nirucon/nirux/blob/main/displays.example.toml), and the matching rules are in NIRUWM's [display-profiles.md](https://github.com/nirucon/niruwm/blob/main/docs/display-profiles.md).

## The display watcher

The session daemon `niructl session` (NIRUWM 0.40.0 and later; see [The session daemon](13-troubleshooting.md#the-session-daemon)) watches the displays; `niructl display watch` does the same on its own. It waits for RandR and kernel events (and reads the lid while it can matter) instead of polling. It does the automatic switching when that is on; otherwise, when the screens change, it applies the startup profile if that fits, or else moves windows that ended up off-screen back to a connected display. You rarely run it yourself:

```sh
niructl display watch --once           # print each output as enabled or disabled, then exit
niructl display watch --quiet          # run without printing; only one watcher runs per display
```

## Ask the doctor

When a profile does not apply as you expect:

```sh
niructl display doctor
niructl display doctor --json
niructl display doctor --fix           # upgrade profiles saved before NIRUWM 0.17 (backup first)
niructl display status --json          # the same information for NIRU Display
```

The doctor shows whether automatic switching is on and the lid state, every connected screen with its identity, which profile is current, and for each profile whether it fits now and why not (for example `needs HP E27q G5 (serial ...2MRJ)`, `also connected: HDMI-1`, or the built-in screen while the lid is closed). It also reports profiles without identities, screens that cannot be told apart, a startup profile that is missing or does not fit, leftover "ghost" desktop areas, and the last automatic action and any pending retry.

### Profiles saved before screen identities

A profile saved before NIRUWM 0.17 names connectors only (`DP-1`) and took whatever monitor was on them; on othala a login profile for two HP screens (the upper one upside down) was applied to a Dell P3425WE on the same DisplayPort. Since NIRUWM 0.57 automatic switching skips such a profile, and `niructl display startup apply` at login refuses it (with the reason in the session log), when the monitor on a connector plainly is not the one it was saved for: it does not have the saved mode as its own size, or does not offer the saved rate.

`niructl display doctor` lists what `--fix` would do (`fix:` lines). `niructl display doctor --fix` first backs up `displays.toml` to `~/.local/state/niruwm/display-backups/`, then saves the identities (EDID) of the connected monitors into each old profile whose entries all fit, and flags a profile with an entry for another monitor with `stale = "why"`: it is kept, but never applied automatically or at login, and the doctor reports it until you delete it or save it again (`niructl display save NAME`). The doctor never changes the screens. `--json` has `fix`, `fixed`, `backup`, `stale` and `migration`.

If windows are stranded outside every screen, run `niructl windows rescue` (see [02-windows-and-layouts.md](02-windows-and-layouts.md#rescue-lost-windows)).

## Files

| Path | Purpose |
|---|---|
| `~/.config/niruwm/displays.toml` | Profiles, `automatic`, `startup_profile` |
| `~/.local/state/niruwm/display-memory.toml` | Last layout per set of screens, last mode per screen |
| `~/.local/state/niruwm/display-auto.toml` | Last automatic action, pending retry |
| `~/.local/state/niruwm/display-preview.toml` | A pending preview |

The state files only hold memory and can be deleted at any time.

## Brightness

| Keys | Action |
|---|---|
| `XF86MonBrightnessUp` | Screen brightness up (5 %) |
| `XF86MonBrightnessDown` | Screen brightness down (5 %) |

```sh
niructl brightness status        # current level in percent
niructl brightness up
niructl brightness down
niructl brightness set 40        # 0 to 100 (also "40%")
niructl brightness info          # device, raw value and max, percent, dim, gamma
```

The percent follows the eye, not the raw backlight value (NIRUWM 0.45.0):
the steps are exponential like `brightnessctl -e` (exponent 4), so the low
end has fine steps and 50 % looks like half. `niructl brightness` and the
bar's brightness module use the same scale and always show the same number.
Half the raw range is now about 84 %, so the numbers differ from older
releases for the same backlight.

Many laptop backlights (amdgpu on HP laptops, for example) never go fully
dark: their lowest value is still about 5 % of the real light. With
`dim_below_floor` (on by default) 10 % is the backlight's floor, and from
9 % down to 0 % the backlight stays there while the picture is dimmed in
software, down to 45 % of full at 0 %. The lowest step is dim but never
black. The software dim and the night light are applied together in one
gamma change, so a brightness step keeps the night light's tint and the
night light keeps the dim, without flicker. It needs `gammastep` and an X
display; without them the scale stops at the backlight's floor. The bar's
panel says "below the backlight floor: dimmed in software" in that range.

`niructl` writes the backlight in sysfs when it may and otherwise uses
`brightnessctl`.

```toml
[brightness]
device = ""              # sysfs name or pattern (amdgpu_bl*); empty: the first
step = 5                 # percent per up/down
dim_below_floor = true   # dim in software below the backlight's floor
```

### External monitors (DDC/CI)

Most external monitors can set their own brightness when the computer asks over DDC/CI, the control channel in the display cable. NIRUX does this only after you opt in with `nirux extras install ddc` (it installs `ddcutil` and gives you access to the I2C devices; see [ddc](12-extras.md#ddc-external-monitor-brightness-ddcci)). Then (NIRUWM 0.47):

```sh
niructl brightness list               # every screen with a brightness: the panel and DDC monitors
niructl brightness list --json        # [{"name":"eDP-1","kind":"backlight","percent":60,"label":"Built-in"}, {"name":"DP-1","kind":"ddc","percent":40,"label":"DELL U2720Q"}]
niructl brightness set 40 --display DP-1
niructl brightness set 40 --display all
niructl brightness up --display DP-1
```

Without `--display`, the commands and the brightness keys act on the built-in panel as before. The bar's brightness panel has one slider per screen. The monitors are found once with `ddcutil detect` (DDC is slow) and remembered in `$XDG_RUNTIME_DIR/niruwm/ddc-displays` until other screens are connected; nothing probes them on a timer. A desktop without a backlight and without DDC simply has no brightness, and the desktop modes skip it.

## A monitor with a built-in KVM switch

A monitor that two computers share, such as the Dell P3425WE (one computer on USB-C, the other on DisplayPort and USB-B, the keyboard and mouse on the monitor's hub following the input), switches between them with a key (NIRUWM 0.57): `Super+Ctrl+Alt+1`, `Super+Ctrl+Alt+2`, up to `Super+Ctrl+Alt+9`, which set the monitor's input over DDC/CI (VCP feature 0x60). It needs `nirux extras install ddc` on each computer, as for the brightness above.

Run the setup once on each computer while the monitor shows that computer:

```sh
nirux kvm setup                 # or niructl kvm setup: learn this computer's input
nirux kvm                       # the monitors, connected or not, and their inputs
nirux kvm switch 2              # the monitor to input 2 now (or a host name: switch othala)
```

The setup finds the external screen by its EDID, lists the input values the monitor announces, reads the input it is on now and records that value with this computer's name in `~/.config/niruwm/kvm.toml` (key 1 for the first computer, 2 for the next; `--input N=VALUE:HOST` sets one by hand, `--monitor CONNECTOR` picks among several screens, `--dry-run` only prints the file). Copy the file to the other computer, or run the setup there too: it keeps the inputs already in it. `nirux kvm` checks the DDC/CI setup first and says what is missing.

The keys are bound only when `kvm.toml` names a monitor, and they do nothing while that monitor is not connected (one directory read, no ddcutil), so a laptop away from the desk is not affected; the cheat sheet (`Super+/`) shows them only while it is connected. `modifiers = "super+alt"` in the file gives `Super+Alt+N` instead, which then replace the numbered scratchpads. A `[[keys]]` entry of your own on the same keys wins. NIRULINK can then [continue where you were](12-extras.md#nirulink-continue-where-you-were) on the computer you switched to.

## Night light

The night light makes the screen warmer and more reddish in the evening, which is easier on the eyes. By default it is gradual: it starts softly at sunset and grows warmer over the evening, so you hardly notice it change. Without a location it uses Stockholm's.

`Super+N` switches it by hand, and that choice holds until the night starts or ends; then the schedule takes over again. Switching on gives the night temperature; during a gradual night it continues the evening glide from where it is instead of jumping to the deepest value. During the evening glide `Super+N` switches it off.

| Keys | Action |
|---|---|
| `Super+N` | Night light on or off (until the night starts or ends) |

```sh
niructl nightlight status
niructl nightlight on
niructl nightlight off
niructl nightlight toggle
niructl nightlight temperature 3000    # 1000 to 10000 K, now
niructl nightlight apply               # apply what the schedule wants now
niructl nightlight watch               # follow the schedule alone (the session daemon does it)
```

Night light uses `gammastep` and needs a location: `[nightlight] latitude` and `longitude`, or the top-level `weather_latitude` and `weather_longitude`.

```toml
[nightlight]
latitude = 59.33
longitude = 18.07
temperature = 3500         # Kelvin at night, and for "on"
mode = "gradual"           # gradual (default), solar, fixed or manual
on = "20:00"               # fixed mode: switch on
off = "07:00"              # fixed mode: switch off; gradual: done by then
day_temperature = 6500     # solar and gradual: daytime Kelvin
start_temperature = 5500   # gradual: Kelvin at the evening start
not_before = "19:00"       # gradual: never start before this
deepest_at = "22:00"       # gradual: temperature is reached here
```

### The four modes

| Mode | Behaviour |
|---|---|
| `gradual` | Starts at sunset, not before `not_before`, at `start_temperature`, glides to `temperature` by `deepest_at`, and back to the day before sunrise or `off` (default) |
| `solar` | gammastep follows sunrise and sunset at your location, between `day_temperature` and `temperature` |
| `fixed` | `temperature` from `on` to `off` every day |
| `manual` | Only `Super+N` and `niructl nightlight on/off` |

### How the gradual evening goes

The evening starts at sunset, but never earlier than `not_before`. It does not jump: over the first 15 minutes it fades in from daylight to `start_temperature`. From there the temperature glides in small steps (every 30 seconds, too small to see) from `start_temperature` to `temperature`, which it reaches at `deepest_at`, and stays there through the night. When `deepest_at` is less than an hour after the start (a late summer sunset), the night temperature is reached one hour after the start instead. In the morning it glides back to `day_temperature` over 30 minutes, finished at sunrise or at `off`, whichever comes first, so the screen is never red after 07:00 on a dark winter morning. A time before noon in `not_before` or `deepest_at` means after midnight, for example `deepest_at = "00:30"`.

An example with the defaults in Stockholm:

| Time | 10 December (sunset about 14:50, sunrise 08:40) | 20 June (sunset about 22:07, sunrise 03:30) |
|---|---|---|
| 19:00 | starts, fades in to 5500 K by 19:15 | day |
| 20:30 | 4500 K | day |
| 22:00 | 3500 K (deepest) | day |
| 22:07 | 3500 K | starts at 5500 K |
| 23:07 | 3500 K | 3500 K (one hour after the start) |
| 03:00 to 03:30 | 3500 K | glides back to 6500 K |
| 06:30 to 07:00 | glides back to 6500 K (07:00 comes before sunrise) | day |

`niructl nightlight status` shows the mode, tonight's start (and the sunset), the deepest time, the morning glide, the scheduled and current temperature and a `Super+N` choice that is still in force.

### Changes apply within seconds

The watcher reads `config.toml` again a few seconds after you save it and applies the new settings at once, also when you switch between `manual` and a schedule; no new login is needed. A file with a mistake keeps the last good settings (the session log says so). In `manual` mode the watcher never changes the screen.

NIRUX 0.12.264 moved installations that still had the old defaults (`manual`, 3400 K) to the schedule once, and NIRUX 0.12.272 moves installations that still have the previous `solar` defaults (2700 K, 20:00 and 07:00, 6500 K) to `gradual` once. NIRUX 0.12.291 fixes a night light that got far redder during the evening than the schedule said (each small step was laid on top of the previous one). NIRUX 0.12.289 makes a gradual night light that still has the previous temperatures (4500 K to 2700 K) softer once, 5500 K to 3500 K, because 2700 K is very red; the file as it was is kept, so `niructl config undo` goes back. For a warmer night, set `temperature` lower, for example 3000. Set `mode = "solar"` or `mode = "manual"` to choose otherwise; that is not changed again.

## Smooth animations on AMD laptop screens

On a laptop with an AMD graphics chip (the `amdgpu` driver), an internal screen
that supports Panel Self Refresh (PSR) makes animations stutter under Xorg: the
lock screen, the screensaver's rain and even typing in an editor move in uneven
steps. With PSR the panel keeps showing its own copy of the picture while
nothing changes, and waking it for each small update costs a frame now and
then. NIRUX turns PSR off on these machines, and only there; everything else in
the driver stays as it is. The cost is a little more power while the picture
stands still.

`nirux update` (and a new install) checks whether `amdgpu` drives an internal
eDP screen and whether that screen supports PSR (the driver's debug file
`psr_capability`, or the kernel log line `eDP-1: PSR support ..., sink PSR ver
N` with N above 0). Only then it adds `amdgpu.dcdebugmask=0x10` to the kernel
command line. It takes effect at the next start; nothing is restarted.

- **Debian** (GRUB reads `/etc/default/grub.d`): the file
  `/etc/default/grub.d/60-nirux-amdgpu-psr.cfg`, then `update-grub`.
- **Arch and Void** (GRUB without that folder): a marked block at the end of
  `/etc/default/grub`, between `# NIRUX amd_psr begin` and `# NIRUX amd_psr
  end`, then `update-grub` or `grub-mkconfig -o /boot/grub/grub.cfg`. The rest
  of the file is not touched.
- **Another boot loader** (systemd-boot, Limine): NIRUX says so once and
  changes nothing; add `amdgpu.dcdebugmask=0x10` to the kernel command line
  yourself.

A `dcdebugmask` you set yourself (in GRUB's settings or as an `options amdgpu`
line in `/etc/modprobe.d`) keeps its bits: NIRUX writes your value with `0x10`
added, and nothing at all when `0x10` is already in it. A drop-in at the same
path in the same form, made by hand, is kept as it is.

**The setting** lives in `~/.config/nirux/display.toml`, a NIRUX file:

```toml
[display]
# auto: turn PSR off where amdgpu drives a laptop screen that supports it
#       (the default, also without this file)
# keep: leave the driver's default (PSR on); NIRUX removes its own setting
amd_psr = "auto"
```

Run `nirux update` after a change; it applies from the next start.

**Check it** with `nirux doctor`, which says one of:

```text
panel self refresh (amdgpu): off (dcdebugmask 0x10); animations stay smooth
panel self refresh (amdgpu): off from the next boot (set in the GRUB settings)
panel self refresh (amdgpu): on, which makes animations stutter on this panel; nirux doctor --fix turns it off
panel self refresh (amdgpu): the laptop panel does not use it; nothing to do
```

To try it before a restart, as root: `echo 1 >
/sys/kernel/debug/dri/PCI/eDP-1/disallow_edp_enter_psr` (PCI is the card's
address, such as `0000:c4:00.0`). It lasts until the next start.

## See also

- [02-windows-and-layouts.md](02-windows-and-layouts.md)
- [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)
- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [05-launcher.md](05-launcher.md)
- [08-themes-and-wallpapers.md](08-themes-and-wallpapers.md)
- [14-configuration-reference.md](14-configuration-reference.md)
- [16-commands.md](16-commands.md)
