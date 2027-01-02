# Configuration reference

Where NIRUX keeps its settings, how to apply a change, and every key of the example
configuration files.

## Apply a change

| File | Apply with |
|---|---|
| `~/.config/niruwm/config.toml`, `appearance.toml`, `themes/` | `Super+Shift+R` or `niructl reload` (WM, bar and theme) |
| `~/.config/niruwm/displays.toml` | `niructl display apply NAME`, or automatically on hotplug |
| `~/.config/niruui/lock.toml`, `screensaver.toml` | The next lock or screensaver start |
| `~/.config/nirulauncher/config.toml` | The next time the launcher opens |
| `~/.config/nirunotify/config.toml` | `niructl reload` |
| `~/.config/nirux/sounds.toml` | Immediately (`nirux sounds status` shows the result) |

An invalid `config.toml` is rejected and the previous settings stay in effect.
Check a file without applying it:

```sh
niruwm --check-config
nirubar --check-config
nirulauncher --check-config
nirunotify --check-config
```

`nirux update` adds new keys with their defaults to an existing configuration and
never rewrites your values. `nirux reset-config` replaces `config.toml` with the
current example (it keeps a `.nirux-backup` copy and takes a snapshot first).

## History, undo and reset

Every time `config.toml` loads without an error, NIRUWM keeps that version in
`~/.local/state/niruwm/config-history/` (the last 30). A change that breaks
something can be taken back without remembering what you edited:

```sh
niructl config history          # the versions, newest first, and which sections changed
niructl config diff 3           # what changed since version 3
niructl config undo             # back one version; again goes one further back
niructl config restore 3        # back to version 3 (restore 0 returns to the newest)
niructl config diff             # only the values that differ from the defaults
niructl config diff --all       # also the default keys your file does not have
niructl config reset bar        # only [bar] back to the defaults, comments included
niructl config reset bar.modules   # only one key
niructl config reset all        # the whole file (also works when it no longer parses)
```

Undo, restore and reset print the change as a diff and ask before writing; add
`--yes` to apply without asking. The file they replace is kept in the history
first, so `niructl config undo` takes any of them back. After writing they reload
the session. A version that would not load is refused and nothing is changed.

The defaults are the example NIRUX installed (`~/.local/share/nirux/config.example.toml`).
A reset keeps the picture folders NIRUX chose for this machine (`[wallpaper] dir`
and `theme_dir`). `Super+A` has the same tools: **Undo the last settings change**,
**Settings history**, **Settings that differ from the defaults** and **Reset bar
configuration**.

NIRUSETTINGS (`nirusettings`, an extra) shows every file below as settings you change with the arrow keys, checks each value the way the program does and writes only the line that changed: `nirusettings --show ID` opens it at one setting (`nirusettings --list` prints the IDs). Its System section covers the NIRUX files of the next table too.

## Other configuration files

These are not generated from an example file. The chapters describe them; NIRUSETTINGS' System section shows the keys of `fleet.toml`, `snapshots.toml`, `sync.toml`, `backup.toml`, `browser.toml`, `tips.toml` and `report.toml`.

| File | Chapter |
|---|---|
| `~/.config/nirux/fleet.toml`, `snapshots.toml`, `sync.toml`, `backup.toml` | [Keeping NIRUX up to date](11-updates.md) |
| `~/.config/nirux/browser.toml` (`[browser] hardware_video`) | [Keeping NIRUX up to date](11-updates.md#hardware-video-in-helium) |
| `~/.config/nirux/media.toml` (`[media] server`, `mount`, `photos`, `music`) | [Photos and music from a home server](01-getting-started.md#photos-and-music-from-a-home-server) |
| `~/.config/nirux/display.toml` (`[display] amd_psr`) | [Displays](09-displays.md#smooth-animations-on-amd-laptop-screens) |
| `nirux widevine on\|off` (kept in `~/.local/share/nirux/widevine-policy`) | [Keeping NIRUX up to date](11-updates.md#netflix-and-other-protected-video-in-helium) |
| `/etc/nirux/greet.toml` (`style`, `retro_colors`, `type`, `tagline`, `login_banner`, `warnings`; edited in `~/.config/nirux/greet.toml`, never synced) | [The login banner and the terminal greeting](01-getting-started.md#the-login-banner-and-the-terminal-greeting) |
| `~/.config/nirux/tips.toml` (`[tips] enabled`, `frequency`) | [NIRUX tips](10-sound-notifications-studio.md#nirux-tips) |
| `~/.config/nirux/report.toml` (`[report] enabled`, `notify`, `discord`) | [The weekly report](11-updates.md#the-weekly-report) |
| `~/.config/nirux/sounds/EVENT.ogg` | [Sound, notifications and studio mode](10-sound-notifications-studio.md) |
| `~/.config/niru/quotes.txt`, `~/.config/niru/quotes/` | [Lock screen and screensaver](06-lock-and-screensaver.md) |
| `~/.config/niruwm/themes/NAME.toml` | [Themes and wallpapers](08-themes-and-wallpapers.md) |
| Generated colours of GTK, Qt, btop and Helium (`gtk.css`, `qt5ct.conf`, `nirux.theme`, ...) | [Programs outside the suite](08-themes-and-wallpapers.md#programs-outside-the-suite) |
| NIRUSHOT and NIRUCLIP settings | [Screenshots and recording](07-screenshots-and-recording.md) |
| `~/.local/share/niru/keys.d/` | [Key bindings](15-key-bindings.md) |

## Example files

<!-- generated: config (tools/manual-gen.sh; do not edit by hand) -->

The example configuration files of NIRUX 0.15.99 and its components, with every
key they set or show. A value marked *commented example* is off by default:
remove the `#` to use it. The full annotated file follows each table.

| File | Read by | Example from |
|---|---|---|
| [`~/.config/niruwm/config.toml`](#configniruwmconfigtoml) | niruwm, nirubar, niruidle, niructl | nirux 0.15.99 `config.example.toml` |
| [`~/.config/niruwm/appearance.toml`](#configniruwmappearancetoml) | the whole suite | nirux 0.15.99 `appearance.example.toml` |
| [`~/.config/nirux/sounds.toml`](#configniruxsoundstoml) | nirux, nirunotify | nirux 0.15.99 `sounds.example.toml` |
| [`~/.config/nirux/keyboard.toml`](#configniruxkeyboardtoml) | nirux | nirux 0.15.99 `keyboard.example.toml` |
| [`~/.config/niruwm/displays.toml`](#configniruwmdisplaystoml) | niruwm, niructl, nirudisplay | nirux 0.15.99 `displays.example.toml` |
| [`~/.config/nirux/login.toml`](#configniruxlogintoml) | nirux, nirulogin | nirux 0.15.99 `login.example.toml` |
| [`~/.config/nirux/theme-apps.toml`](#configniruxtheme-appstoml) | nirux | nirux 0.15.99 `theme-apps.example.toml` |
| [`~/.config/nirux/update.toml`](#configniruxupdatetoml) | niruwm, niructl | nirux 0.15.99 `update.example.toml` |
| [`~/.config/nirubar/config.toml`](#confignirubarconfigtoml) | nirubar | nirubar 0.50.0 `weather.example.toml` |
| [`~/.config/nirulauncher/config.toml`](#confignirulauncherconfigtoml) | nirulauncher | nirulauncher 0.36.0 `config.example.toml` |
| [`~/.config/nirunotify/config.toml`](#confignirunotifyconfigtoml) | nirunotify | nirunotify 0.16.0 `config.example.toml` |
| [`~/.config/nirufetch/config.toml`](#confignirufetchconfigtoml) | nirufetch | nirufetch 0.3.0 `config.example.toml` |
| [`~/.config/niruui/lock.toml`](#configniruuilocktoml) | nirulock | nirulock 0.51.0 `config.example.toml` |
| [`~/.config/niruui/screensaver.toml`](#configniruuiscreensavertoml) | niruscreensaver | niruscreensaver 0.34.0 `config.example.toml` |
| [`~/.config/nirushare/webhooks.toml`](#confignirusharewebhookstoml) | nirushare | nirushare 0.5.0 `webhooks.example.toml` |

### ~/.config/niruwm/config.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `theme` | `"niru-noir"` | List them with: niructl themes |
| `(top level)` | `gap` | `8` | Space between windows, in pixels. |
| `(top level)` | `smart_gaps` | `true` | One tiled window on a workspace (or the monocle layout) fills the screen without gap or border. |
| `(top level)` | `border_width` | `2` | Border around each window, in pixels. |
| `(top level)` | `bar_height` | `28` | Height of the bar, in pixels. |
| `(top level)` | `master_ratio` | `0.55` | Each workspace keeps its own ratio after Super+H/L; this is only the default. |
| `(top level)` | `terminal` | `["niruterm"]` | Commands are argument lists, never passed through a shell. |
| `(top level)` | `terminal_alt` | `["kitty"]` | Bound to Super+Shift+Enter. |
| `[browser]` | `browser` | `["helium"]` | hardware_video = "auto"   # auto (AMD/Intel on, NVIDIA off), on, off nirux update applies it; nirux doctor shows the GPU and the result. |
| `[browser]` | `launcher` | `["nirulauncher", "--apps"]` | Super+P and the native action launcher. |
| `[browser]` | `font_size` | `15.0` |  |
| `[browser]` | `font_path` | `"/path/to/your/monospace.ttf"` (commented example) |  |
| `[browser]` | `weather_latitude` | `59.33` | At the top level, not under [bar]: NIRUWM reads this file too and refuses fields it does not know, so a setting only the bar uses still h... |
| `[browser]` | `weather_longitude` | `18.07` |  |
| `[wallpaper]` | `enabled` | `true` |  |
| `[wallpaper]` | `dir` | `"~/Pictures/Wallpapers"` | Directory to draw from. |
| `[wallpaper]` | `mode` | `"random"` | random = a new picture each rotation fixed  = one picture, chosen once and kept single = always file |
| `[wallpaper]` | `file` | `""` |  |
| `[wallpaper]` | `rotation_minutes` | `10` | Minutes between changes. |
| `[wallpaper]` | `scale` | `"smart"` | How a picture fills each screen: smart (crop when the shapes are close, otherwise the whole picture over a blurred copy of itself: right ... |
| `[wallpaper]` | `files` | `[]` | Rotate through these files instead of the whole directory. |
| `[wallpaper]` | `shuffle_on_start` | `true` | Pick a fresh picture at login, even in fixed mode. |
| `[wallpaper]` | `follow_theme` | `true` | When the theme changes, apply that theme's wallpaper from theme_dir. |
| `[wallpaper]` | `theme_dir` | `"~/Pictures/Wallpapers/NIRU"` | NIRUX installs nirux-wallpaper-<theme>-4k.png and -8k.png here. |
| `[wallpaper]` | `theme_style` | `"art"` (commented example) | Which picture a theme shows: "art" (each theme's own artwork) or "signature" (the NIRUX Signature picture in the theme's colours, from th... |
| `[autostart]` | `enabled` | `false` |  |
| `[autostart]` | `settle_seconds` | `2` | Seconds to wait after each workspace group before moving to the next one. |
| `[autostart]` | `window_timeout_ms` | `5000` | How long to wait for a matched window before moving on. |
| `[autostart]` | `return_workspace` | `1` | Return here when the sequence finishes. |
| `[autostart]` | `wait_terminal_ms` | `1000` | The wait after the last app of a workspace group overlaps settle_seconds: the longer one counts. |
| `[autostart]` | `wait_browser_ms` | `2000` |  |
| `[autostart]` | `wait_chat_ms` | `3000` |  |
| `[autostart]` | `wait_other_ms` | `0` |  |
| `[autostart.apps]` | `workspace` | `1` (commented example) |  |
| `[autostart.apps]` | `class` | `"nirushare"` (commented example) |  |
| `[autostart.apps]` | `command` | `["nirushare", "serve"]` (commented example) |  |
| `[autostart.apps]` | `workspace` | `1` (commented example) |  |
| `[autostart.apps]` | `class` | `"niruterm"` (commented example) |  |
| `[autostart.apps]` | `command` | `["niruterm"]` (commented example) |  |
| `[autostart.apps]` | `workspace` | `3` (commented example) |  |
| `[autostart.apps]` | `class` | `"helium"` (commented example) |  |
| `[autostart.apps]` | `command` | `["helium"]` (commented example) |  |
| `[autostart.apps]` | `workspace` | `4` (commented example) |  |
| `[autostart.apps]` | `class` | `"discord"` (commented example) |  |
| `[autostart.apps]` | `command` | `["discord"]` (commented example) |  |
| `[autostart.apps]` | `wait_after_ms` | `5000` (commented example) |  |
| `[recipes]` | `name` | `"Development"` (commented example) |  |
| `[recipes.apps]` | `workspace` | `1` (commented example) |  |
| `[recipes.apps]` | `class` | `"niruterm"` (commented example) |  |
| `[recipes.apps]` | `command` | `["niruterm"]` (commented example) |  |
| `[recipes.apps]` | `workspace` | `2` (commented example) |  |
| `[recipes.apps]` | `class` | `"helium"` (commented example) |  |
| `[recipes.apps]` | `command` | `["helium"]` (commented example) |  |
| `[nightlight]` | `latitude` | `59.33` | Night light: warm, reddish light in the evening. |
| `[nightlight]` | `longitude` | `18.07` |  |
| `[nightlight]` | `temperature` | `3500` | Night temperature in Kelvin (1000..10000), also what Super+N turns on. |
| `[nightlight]` | `mode` | `"gradual"` | gradual: from sunset (not before not_before) glide to temperature by deepest_at, back to day_temperature by sunrise or off solar:   gamma... |
| `[nightlight]` | `on` | `"20:00"` | fixed mode: switch on. |
| `[nightlight]` | `off` | `"07:00"` | fixed mode: switch off. |
| `[nightlight]` | `day_temperature` | `6500` | Daytime Kelvin in solar and gradual mode (6500 is neutral). |
| `[nightlight]` | `start_temperature` | `5500` | gradual mode: Kelvin at the evening start. |
| `[nightlight]` | `not_before` | `"19:00"` | gradual mode: the evening never starts before this time. |
| `[nightlight]` | `deepest_at` | `"22:00"` | gradual mode: temperature is reached here, or 1 hour after the start if later. |
| `[brightness]` | `device` | `""` | Empty uses brightnessctl's default device; step is the up/down percentage. |
| `[brightness]` | `step` | `5` |  |
| `[battery]` | `charge_limit` | `80` | Stop charging at this percentage, which is kinder to the battery when the laptop is mostly plugged in. |
| `[battery]` | `frugal` | `true` (commented example) | Frugal mode on battery (NIRUWM 0.40): the bar's title stops scrolling and the compositor stops; all of it returns on AC. |
| `[battery]` | `frugal_compositor` | `true` (commented example) | false keeps the compositor (transparency and shadows) on battery while frugal mode does the rest (NIRUWM 0.44). |
| `[battery]` | `power_saver_below_percent` | `30` (commented example) | On battery the profile stays balanced while the charge is at or above this percentage and turns to power-saver only below it; back to bal... |
| `[notices]` | `auto_changes` | `true` (commented example) |  |
| `[monitors]` | `workspaces` | `10` |  |
| `[monitors]` | `master_ratios` | `[0.55, 0.65, 0.45]` (commented example) | Per-workspace tiling state written by NIRUWM after Super+H/L or Super+I/D: |
| `[monitors]` | `nmasters` | `[1, 2, 1]` (commented example) |  |
| `[monitors.profiles]` | `name` | `"HDMI-1"` (commented example) |  |
| `[monitors.profiles]` | `workspaces` | `["web", "code", "chat"]` (commented example) |  |
| `[monitors.profiles]` | `primary` | `true` (commented example) |  |
| `[scroll]` | `animation_ms` | `160` (commented example) | Milliseconds the view takes to glide to the focused column. |
| `[scroll]` | `center` | `"never"` (commented example) | "never" moves the view only as far as needed; "always" keeps the focused column in the middle. |
| `[idle]` | `screensaver_timeout` | `5` (commented example) |  |
| `[idle]` | `lock_after_screensaver` | `2` (commented example) |  |
| `[idle]` | `screensaver_timeout` | `15` |  |
| `[idle]` | `lock_after_screensaver` | `5` |  |
| `[idle]` | `dpms_off_after_lock` | `5` |  |
| `[idle]` | `screensaver_timeout_battery` | `15` |  |
| `[idle]` | `lock_after_screensaver_battery` | `2` |  |
| `[idle]` | `dpms_off_after_lock_battery` | `2` |  |
| `[idle]` | `honor_app_inhibit` | `true` |  |
| `[idle]` | `proximity_device` | `""` |  |
| `[idle]` | `proximity_lock_after` | `30` |  |
| `[idle]` | `display_wake_check` | `true` | After each wake from display-off, NIRUWM checks that every screen woke and re-sets one that did not (true, default); "mst" also re-sets e... |
| `[bar]` | `enabled` | `true` | The bar is a separate process; NIRUWM starts it from PATH. |
| `[bar]` | `position` | `"top"` | Screen edge: "top" (default) or "bottom". |
| `[bar]` | `modules` | `["workspaces", "tabs", "dictation", "privacy", "recording...` | Weather settings live in ~/.config/nirubar/config.toml; see weather.example.toml. |
| `[bar]` | `follow_default_modules` | `true` | true (default): nirux update keeps modules on the default list above, so new modules arrive by themselves (your old file is kept in t... |
| `[bar]` | `disk_warn` | `90` | Percent used (1-99) at which the "disk" module appears. |
| `[bar]` | `presenting_hide` | `["media", "notifications", "agent", "share", "tailscale",...` | While you present (niructl present on; NIRUPRES does it for you) these modules disappear from the bar, so a shared screen shows no medi... |
| `[bar]` | `quiet_hide` | `["media", "weather", "sun", "updates", "niruxupdate", "re...` (commented example) | NIRUWM refuses the shared file with it, so it starts commented. |
| `[bar]` | `microphone_visibility` | `"always"` | Missing input/provider stays visible even with "muted" visibility. |
| `[bar]` | `mode_visibility` | `"always"` (commented example) | The desktop mode icon: "always", or "active" to hide it while the mode is default. |
| `[bar]` | `layout_icon` | `"classic"` (commented example) | The layout icon: "classic" (one icon and the layout's name) or "per-layout" (each layout's own glyph; needs a Nerd Font 3, else the class... |
| `[bar]` | `tags` | `["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]` | Numbered (default): |
| `[bar]` | `tags` | `["\uf015", "\uf121", "\uf086", "\uf0c0", "\uf001", "\uf03...` (commented example) | Icon labels: comment out the numbered line and uncomment this one. |
| `[bar]` | `tags` | `["web", "code", "chat", "term", "media", "", "", "", "", ""]` (commented example) | Text labels: comment out the numbered line and uncomment this one. |
| `[bar]` | `cell_width` | `30` | Width of one workspace cell, in pixels. |
| `[bar]` | `workspace_layout` | `1` (commented example) | Workspace label preset. |
| `[bar]` | `transparent` | `true` (commented example) | Bar transparency. |
| `[bar]` | `opacity` | `94` (commented example) |  |
| `[bar]` | `title` | `true` | Show the focused window title between the workspaces and the status. |
| `[bar]` | `title_max` | `20` |  |
| `[bar]` | `title_delay_seconds` | `0` | Seconds before the title appears. |
| `[bar]` | `show_date` | `true` | Date and time. |
| `[bar]` | `show_time` | `true` |  |
| `[bar]` | `date_format` | `"%Y-%m-%d"` |  |
| `[bar]` | `time_format` | `"%H:%M"` |  |
| `[bar]` | `separator` | `"\|"` | Separator between status modules. |
| `[bar]` | `icons` | `true` | Use Nerd Font glyphs for battery and network. |
| `[bar]` | `popups` | `true` | Clicking a module opens a small panel with more detail. |
| `[bar]` | `popup_timeout_seconds` | `6` | Seconds before an open panel closes itself. |
| `[bar]` | `media_width` | `32` | Characters kept from the media title before an ellipsis. |
| `[bar]` | `graph_width` | `24` | Width of the graph in the pulse panel, in characters. |
| `[bar]` | `update_check_minutes` | `30` | Minutes between package update checks. |
| `[bar]` | `tray` | `true` | Let the bar own a system tray. |
| `[bar.contextual]` | `headset` | `true` (commented example) |  |
| `[bar.contextual]` | `drives` | `true` (commented example) |  |
| `[bar.contextual]` | `recording` | `true` (commented example) |  |
| `[bar.contextual]` | `dictation` | `true` (commented example) |  |
| `[bar.contextual]` | `media` | `true` (commented example) |  |
| `[bar.history]` | `enabled` | `true` (commented example) |  |
| `[bar.history]` | `keep_hours` | `24` (commented example) |  |
| `[bar.powerhog]` | `enabled` | `true` (commented example) |  |
| `[bar.powerhog]` | `cpu_percent` | `80` (commented example) |  |
| `[bar.powerhog]` | `wakeups` | `2000` (commented example) |  |
| `[bar.powerhog]` | `window_seconds` | `120` (commented example) |  |
| `[bar.powerhog]` | `clear_percent` | `50` (commented example) |  |
| `[bar.powerhog]` | `min_shown_seconds` | `60` (commented example) |  |
| `[bar.powerhog]` | `interval_seconds` | `10` (commented example) |  |
| `[bar.powerhog]` | `ignore` | `[]` (commented example) |  |
| `[bar.workspaces]` | `show` | `"all"` (commented example) |  |
| `[bar.workspaces]` | `style` | `"numbers"` (commented example) |  |
| `[bar.workspaces]` | `animate` | `true` (commented example) |  |
| `[bar.workspaces]` | `icons` | `["web", "ai", "ai", "ai", "terminal", "teams", "outlook",...` (commented example) |  |
| `[bar.workspaces]` | `words` | `["w", "ai1", "ai2", "ai3", "term", "twrk", "mwrk", "mail"...` (commented example) |  |
| `[modes.auto_meeting]` | `enabled` | `true` (commented example) |  |
| `[modes.auto_meeting]` | `start_seconds` | `8` (commented example) |  |
| `[modes.auto_meeting]` | `end_seconds` | `45` (commented example) |  |
| `[modes.focus]` | `brightness_delta` | `-25` (commented example) |  |
| `[modes.focus]` | `minutes` | `50` (commented example) |  |
| `[modes.custom]` | `name` | `"reading"` (commented example) |  |
| `[modes.custom]` | `label` | `"Reading"` (commented example) |  |
| `[modes.custom]` | `icon` | `"night-light"` (commented example) |  |
| `[modes.custom]` | `description` | `"Warm and quiet for reading"` (commented example) |  |
| `[modes.custom]` | `brightness` | `55` (commented example) |  |
| `[modes.custom]` | `night_light` | `3400` (commented example) |  |
| `[modes.custom]` | `dnd` | `"on"` (commented example) |  |
| `[modes.custom]` | `bar` | `"quiet"` (commented example) |  |
| `[scratchpad]` | `command` | `["niruterm", "--class", "scratchpad"]` |  |
| `[scratchpad]` | `width` | `0.6` |  |
| `[scratchpad]` | `height` | `0.6` |  |
| `[scratchpad]` | `hide_on_focus_loss` | `false` | A shown scratchpad stays on top until you hide it with its key, even when the mouse moves onto another window (that window gets the keybo... |
| `[scratchpad]` | `number` | `1` (commented example) | Numbered scratchpads need no settings: any window can be sent to any slot with Super+Alt+Shift+N. |
| `[scratchpad]` | `command` | `["niruterm", "--class", "scratch-btop", "-e", "btop"]` (commented example) |  |
| `[scratchpad]` | `width` | `0.8` (commented example) |  |
| `[scratchpad]` | `height` | `0.8` (commented example) |  |
| `[rules]` | `class` | `"localsend"` (commented example) |  |
| `[rules]` | `floating` | `true` (commented example) |  |
| `[rules]` | `center` | `true` (commented example) |  |
| `[rules]` | `description` | `"..." is what the cheat sheet (Super+/) shows for the key.` (commented example) | An entry with the same keys replaces the default; a new keys entry adds a binding. |
| `[pip]` | `size` | `25` | Width as a percentage of the screen width (10 to 60); the height follows the window's own shape (16:9 when it has none). |
| `[pip]` | `corner` | `"bottom-right"` | bottom-right, bottom-left, top-right or top-left. |
| `[pip]` | `auto` | `true` | false leaves browser picture-in-picture windows where the browser puts them. |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# NIRUWM + NIRUBAR shared configuration.
#
# Location: ~/.config/niruwm/config.toml (or $XDG_CONFIG_HOME/niruwm/).
# Both programs read this file and ignore nothing: a key this file does not
# describe is rejected, so a typo is visible instead of silent.
#
# ── Reloading ───────────────────────────────────────────────────────────────
# After editing, press Super+R, or run:
#
#     niructl reload
#
# That reloads the window manager, the bar and the theme. If the file is
# invalid the previous settings stay in effect and niruwm prints the error to
# the session log. Check a file without applying it with:
#
#     niruwm --check-config
#     nirubar --check-config
#
# Restart the session only for session.conf changes.

# Sections:
#   Appearance and layout
#   Programs and font
#   Weather location
#   Wallpaper
#   Autostart
#   Night light and brightness
#   Monitors
#   Screensaver and lock      [idle]    read by niruidle
#   Bar                       [bar]     read by nirubar
#   Key bindings              [[keys]]  read by niruwm
#
# ── Who reads what ──────────────────────────────────────────────────────────
# One file, several programs. Each key below names its owner:
#
#   niruwm    the window manager: layout, keys, wallpaper, rules
#   nirubar   the bar: [bar] labels, modules, transparency
#   niruidle  the screensaver/lock timers: [idle]
#   niructl   the control command; reads the same file
#
# A program accepts sections it does not own, so one bad section cannot stop
# the session from starting. Values are validated by the program that uses
# them; anything out of range falls back to the documented default here rather
# than failing the file.
#
# ── Reading this file ───────────────────────────────────────────────────────
# Every setting below states:
#
#   What it changes, valid values, default, and what it relates to.
#
# Commented-out examples (`# key = value`) show optional settings. A line that
# is not commented is in effect.
#
# ── Settings added in 0.11.0 ────────────────────────────────────────────────
#
#   [bar] workspace_layout    1 numbers, 2 icons, 3 text    default 1
#   [bar] transparent         true/false                   default true
#   [bar] opacity             1-100 percent                default 94
#   [idle] screensaver_timeout    minutes idle -> screensaver   default 15
#   [idle] lock_after_screensaver minutes screensaver -> lock   default 5
#   [idle] dpms_off_after_lock    minutes lock -> display off   default 5
#   [idle] *_battery              the same three on battery     default 15, 2, 2
#
# They are documented in full in their own sections further down.

# ── Appearance ──────────────────────────────────────────────────────────────
# Theme name. Built in: niru-noir, niru-nord, niru-satie, niru-carl-larsson,
# niru-forest-vigil, niru-blood-of-urdr, niru-root-and-stone, niru-blue-horizon,
# niru-the-norns, niru-winter-nights.
# List them with: niructl themes
theme = "niru-noir"
# ── Layouts ─────────────────────────────────────────────────────────────────
# One of: tile, left, bstack, bstack-horizontal, monocle, deck, centered,
# centeredfloat, grid, gaplessgrid, fibonacci, floating, scroll.
# Change at runtime with Super+T/Y/M/C/U/F, Super+Ctrl+B/D/G/E/S (with Shift:
# bstack-horizontal, gaplessgrid), cycle with Super+Ctrl+period.
# List them all with: niructl layouts
# Space between windows, in pixels.
gap = 8
# One tiled window on a workspace (or the monocle layout) fills the screen
# without gap or border. false keeps the gap and border for it too.
smart_gaps = true
# Border around each window, in pixels. 0 draws no borders.
border_width = 2
# Height of the bar, in pixels. The bar reserves exactly this much.
bar_height = 28
# Default share of the screen width given to the master column (0.1 to 0.9).
# Each workspace keeps its own ratio after Super+H/L; this is only the default.
master_ratio = 0.55

# ── Programs ────────────────────────────────────────────────────────────────
# Commands are argument lists, never passed through a shell.
terminal = ["niruterm"]
# Bound to Super+Shift+Enter. Empty means the terminal above.
terminal_alt = ["kitty"]
# Super+B starts this. Install/select a browser.
# Hardware video decoding in the NIRUX-managed Helium is set in a NIRUX-only
# file, ~/.config/nirux/browser.toml, because this file refuses unknown keys:
#   [browser]
#   hardware_video = "auto"   # auto (AMD/Intel on, NVIDIA off), on, off
# nirux update applies it; nirux doctor shows the GPU and the result.
browser = ["helium"]
# Super+P and the native action launcher.
launcher = ["nirulauncher", "--apps"]

# ── Font ────────────────────────────────────────────────────────────────────
font_size = 15.0
# font_path = "/path/to/your/monospace.ttf"

# ── Weather location ───────────────────────────────────────────────────────
# The `sun` module shows sunrise and sunset for this place, in degrees; north
# and east are positive. Zero coordinates identify the equator/prime meridian.
# At the top level, not under [bar]: NIRUWM reads this file too and refuses
# fields it does not know, so a setting only the bar uses still has to be
# somewhere both accept.
weather_latitude = 59.33
weather_longitude = 18.07

# ── Wallpaper ───────────────────────────────────────────────────────────────
# NIRUWM sets and rotates the wallpaper only when enabled = true. NIRUX
# installs the four theme wallpaper sets under ~/Pictures/Wallpapers/NIRU.
# Set this false when another program owns the background.
[wallpaper]
enabled = true
# Directory to draw from. Images: jpg, jpeg, png, webp, bmp.
dir = "~/Pictures/Wallpapers"
# random = a new picture each rotation
# fixed  = one picture, chosen once and kept
# single = always `file`
mode = "random"
file = ""
# Minutes between changes. 0 disables rotation.
rotation_minutes = 10
# How a picture fills each screen: smart (crop when the shapes are close,
# otherwise the whole picture over a blurred copy of itself: right on any
# screen, ultrawide and portrait too), fill (crop), fit (letterbox), stretch,
# center.
scale = "smart"
# Rotate through these files instead of the whole directory. Empty = the
# directory, for example:
#   files = ["~/Pictures/one.jpg", "~/Pictures/two.png"]
files = []
# Pick a fresh picture at login, even in `fixed` mode.
shuffle_on_start = true
# When the theme changes, apply that theme's wallpaper from theme_dir. Your
# own `mode = "single"` file is never overridden.
follow_theme = true
# NIRUX installs nirux-wallpaper-<theme>-4k.png and -8k.png here. A custom
# theme `foo` can provide nirux-wallpaper-foo-4k.png.
theme_dir = "~/Pictures/Wallpapers/NIRU"
# Which picture a theme shows: "art" (each theme's own artwork) or
# "signature" (the NIRUX Signature picture in the theme's colours, from the
# optional pack: nirux wallpapers signature). A theme without a Signature
# picture keeps its artwork. Switch with: niructl wallpaper style toggle
# theme_style = "art"

# ── Autostart ──────────────────────────────────────────────────────────────
# Optional programs opened once at login. They are grouped by workspace and
# started in workspace order, so a terminal, browser and editor do not all open
# in one heap. Multiple entries on the same workspace run in the order written.
# `command` is an argument list, never a shell string. Empty `apps` means
# nothing starts. A saved-session restore suppresses this sequence so the same
# programs are not opened twice.
[autostart]

enabled = false
# Seconds to wait after each workspace group before moving to the next one.
settle_seconds = 2
# How long to wait for a matched window before moving on. Only used when an
# app has a `class`; entries without one keep the legacy fixed spacing.
window_timeout_ms = 5000
# Return here when the sequence finishes. 0 leaves the last workspace active.
return_workspace = 1
# How long to wait after an app opened (its window appeared, or it started
# when it has no `class`) before the next app starts, by kind, in
# milliseconds (0 to 30000). Also used by [[recipes]]. The kind comes from
# the command's program name (or the `class` for a wrapper script):
#   terminals    niruterm, kitty, alacritty, foot, wezterm, ghostty, xterm,
#                gnome-terminal, konsole, xfce4-terminal and other terminals
#   browsers     helium, chromium, google-chrome, brave, vivaldi, firefox and
#                other browsers, niruwebapp and wrappers with "webapp" in
#                the name
#   chat         discord and its clients (vesktop, webcord, legcord)
# `env VAR=x prog` and `flatpak run ID` are looked through. An app without
# a `class` keeps its 250 ms spacing, or its kind's wait when that is longer.
# The wait after the last app of a workspace group overlaps settle_seconds:
# the longer one counts. Switching workspace yourself still stops the
# sequence at once. One app sets its own wait with `wait_after_ms` in its
# [[autostart.apps]] or [[recipes.apps]] entry (0 = no wait).
wait_terminal_ms = 1000
wait_browser_ms = 2000
wait_chat_ms = 3000
wait_other_ms = 0
# `class` is an optional case-insensitive substring of WM_CLASS. With it,
# autostart waits for that app's window (even a slow starter) and moves it to
# this workspace. Without it, the app opens normally after a short delay.
# [[autostart.apps]]
# workspace = 1
# class = "nirushare"
# command = ["nirushare", "serve"]
#
# [[autostart.apps]]
# workspace = 1
# class = "niruterm"
# command = ["niruterm"]
#
# [[autostart.apps]]
# workspace = 3
# class = "helium"
# command = ["helium"]
#
# [[autostart.apps]]
# workspace = 4
# class = "discord"
# command = ["discord"]
# wait_after_ms = 5000     # this app only: 5 s before the next one

# Launcher-invoked workspace recipes. They reuse the same class/window
# matching as autostart and return to the workspace you started from.
# [[recipes]]
# name = "Development"
# [[recipes.apps]]
# workspace = 1
# class = "niruterm"
# command = ["niruterm"]
# [[recipes.apps]]
# workspace = 2
# class = "helium"
# command = ["helium"]



# ── Night light and brightness ─────────────────────────────────────────────
[nightlight]
# Night light: warm, reddish light in the evening. By default (gradual) it
# starts at sunset, never before not_before, fades in over 15 minutes to
# start_temperature and glides
# slowly to temperature, reached at deepest_at. In the morning it glides back
# to day_temperature over 30 minutes, done by sunrise or off, whichever comes
# first. Super+N or `niructl nightlight on|off|toggle` switch it by hand until
# the next start or end of the night. Edits here apply within a few seconds.
# 0,0 means no location (Stockholm is used); manual temperature still works.
latitude = 59.33
longitude = 18.07
# Night temperature in Kelvin (1000..10000), also what Super+N turns on.
temperature = 3500
# gradual: from sunset (not before not_before) glide to temperature by
#          deepest_at, back to day_temperature by sunrise or off
# solar:   gammastep follows the sun between day_temperature and temperature
# fixed:   temperature from on to off every day
# manual:  only Super+N / niructl nightlight on|off
mode = "gradual"
# fixed mode: switch on.
on = "20:00"
# fixed mode: switch off. gradual mode: the night is over by this time.
off = "07:00"
# Daytime Kelvin in solar and gradual mode (6500 is neutral).
day_temperature = 6500
# gradual mode: Kelvin at the evening start.
start_temperature = 5500
# gradual mode: the evening never starts before this time.
not_before = "19:00"
# gradual mode: temperature is reached here, or 1 hour after the start if later.
deepest_at = "22:00"

[brightness]
# Empty uses brightnessctl's default device; step is the up/down percentage.
device = ""
step = 5

[battery]
# Stop charging at this percentage, which is kinder to the battery when the
# laptop is mostly plugged in. 100 means no limit. It needs firmware support
# (ThinkPad, Framework, many Dell, ASUS and Lenovo; many HP models lack it):
# `niructl battery status` tells. `niructl battery full` charges to 100 % once,
# until the next login.
charge_limit = 80
# Frugal mode on battery (NIRUWM 0.40): the bar's title stops scrolling and the
# compositor stops; all of it returns on AC. The screensaver and lock screen
# stay still too only with their own battery_saver = true. `niructl frugal`
# shows the state. On by default on a laptop.
# frugal = true
# false keeps the compositor (transparency and shadows) on battery while
# frugal mode does the rest (NIRUWM 0.44).
# frugal_compositor = true
# On battery the profile stays balanced while the charge is at or above this
# percentage and turns to power-saver only below it; back to balanced 5 points
# higher or on AC (NIRUWM 0.53). 0 never uses power-saver on battery, 100 uses
# it for the whole battery. Power-saver slows some laptops a lot.
# power_saver_below_percent = 30

# ── Notices ─────────────────────────────────────────────────────────────────
# When NIRUX changes something by itself (frugal mode, the power profile, the
# night light's evening and morning) it says so in a notification with a
# Settings… button. false changes quietly. (A comment: older NIRUWM versions
# reject new keys.)
# [notices]
# auto_changes = true

# ── Monitors ────────────────────────────────────────────────────────────────
# Automatic by default: every connected screen gets its own ten workspaces,
# like dwm. Plug a screen in or out and NIRUWM follows.
#
# `profiles` overrides one screen by its RandR name (see `xrandr --listmonitors`
# or `niructl monitors`). Use it when a screen should have named workspaces, a
# different count, or be the one that holds focus at login.

[monitors]
workspaces = 10
# Per-workspace tiling state written by NIRUWM after Super+H/L or Super+I/D:
# master_ratios = [0.55, 0.65, 0.45]
# nmasters = [1, 2, 1]

# [[monitors.profiles]]
# name = "HDMI-1"
# workspaces = ["web", "code", "chat"]
# primary = true

# ── Scroll layout ───────────────────────────────────────────────────────────
# Scroll (Super+Ctrl+S) keeps windows in columns of 1/3, 1/2, 2/3 or the full
# width (Super+Ctrl+W), one or more windows each (Super+Ctrl+I, Super+Ctrl+X).
# [scroll]
# Milliseconds the view takes to glide to the focused column. 0 jumps.
# animation_ms = 160
# "never" moves the view only as far as needed; "always" keeps the focused column in the middle.
# center = "never"

# ── Screensaver and lock ────────────────────────────────────────────────────
# The idle ladder is one sequence:
#
#   active  --screensaver_timeout-->  screensaver  --lock_after_screensaver-->  locked
#
# NIRUIDLE owns both timers in one process, so there is a single timer on each
# step and none can be started twice. User activity before the screensaver
# resets the first timer; activity on the screensaver resets both and returns
# to `active`.
#
# Values are whole minutes.
#
#   screensaver_timeout     minutes of inactivity before the screensaver.
#                           Must be at least 1. 0 is rejected, because it
#                           would mean "never" and leave the screen unlocked.
#   lock_after_screensaver  minutes the screensaver stays up before locking.
#                           0 locks at the same time as the screensaver.
#   dpms_off_after_lock     minutes after locking before the display is
#                           switched off. 0 keeps the display on. Input at
#                           the lock screen starts the wait again, and a lock
#                           by hand (Super+L) gets the same delay.
#   screensaver_timeout_battery, lock_after_screensaver_battery,
#   dpms_off_after_lock_battery
#                           the same three while a laptop runs on battery
#                           (no mains or USB power online). A machine without
#                           a battery always uses the values above. A battery
#                           key that is not set is the shorter of its default
#                           and the value above, so a shorter or zero value
#                           there is never made longer on battery. Plugging
#                           in or out takes effect at once, also while the
#                           screensaver or the lock shows: a step whose new
#                           time has passed comes at once; nothing already
#                           shown is taken back.
#
# Defaults: 15, 5, 5 on AC; 15, 2, 2 on battery.
# Studio mode, presenting and the desktop modes that keep the screen awake
# hold the whole ladder (screensaver, lock and display-off).
# A value above 1440 (one day) is rejected. At runtime, an out-of-range
# screensaver_timeout falls back to 15 so the screen is never left unlocked.
#
# Example: screensaver after 5 minutes, lock 2 minutes later.
#
# [idle]
# screensaver_timeout = 5
# lock_after_screensaver = 2
#
# honor_app_inhibit: true lets programs (Helium during a video or a call, VLC)
# ask the screensaver, the idle lock and display-off to wait while they play.
# A video left playing then keeps the screen from locking by itself; manual
# lock, lid close and suspend still lock. false ignores such requests.
#
# proximity_device: the Bluetooth address of your phone. When it has been out
# of reach for proximity_lock_after seconds (10 to 600), the session locks; when
# it comes back the display wakes for the password (it never unlocks). Empty
# turns it off. Set it with: niructl proximity devices; niructl proximity set NAME

[idle]
screensaver_timeout = 15
lock_after_screensaver = 5
dpms_off_after_lock = 5
screensaver_timeout_battery = 15
lock_after_screensaver_battery = 2
dpms_off_after_lock_battery = 2
honor_app_inhibit = true
proximity_device = ""
proximity_lock_after = 30
# After each wake from display-off, NIRUWM checks that every screen woke and
# re-sets one that did not (true, default); "mst" also re-sets every dock
# (MST) screen once after each wake; false turns the check off.
display_wake_check = true

# ── Bar ─────────────────────────────────────────────────────────────────────
[bar]
# The bar is a separate process; NIRUWM starts it from PATH.
enabled = true
# Screen edge: "top" (default) or "bottom". Runtime hide/show is available
# with `niructl bar hide|show|toggle` and Super+Alt+B cycles top, bottom, hidden.
position = "top"
# Modules to show, in order. Remove one to hide it. A font without the glyphs
# falls back to plain text.
#
#   workspaces  one cell per workspace
#   media       the playing track, scrolling when it is long
#   volume      speaker and percentage; click opens information
#   network     wired link (and Wi-Fi when wifi = false)
#   wifi        Wi-Fi radio and connection; opens the Wi-Fi selector
#   updates     system packages that can be upgraded (count, hidden at 0)
#   pulse       cpu and memory, with a graph in the panel
#   uptime      how long the machine has been on
#   sun         sunrise and sunset, from top-level coordinates above
#   battery     laptops only; other machines show nothing
#   clock       date and time
#
# `volume` and `media` need wpctl (or amixer) and playerctl; `updates` needs
# the package manager it finds. Each says what is missing when clicked.
# Add "weather" (and optionally "sun") to enable the information panels.
# Add "notifications" for an unread indicator backed by nirunotify.
# Add "dnd" for a bell that shows and toggles Do Not Disturb.
# Add "microphone" for input gain/mute; this does not monitor recording activity.
# Add "bluetooth" for adapter/device status; hidden when no adapter exists.
# Add "powerprofile" for Power saver/Balanced/Performance when PPD is available.
# "wifi" is added automatically after "network" when an adapter exists; set
# `wifi = false` to hide it.
# "niruxupdate" shows a newer NIRUX release than the installed one. It asks
# GitHub once a day, keeps the answer in ~/.cache/nirubar, and is silent when
# there is nothing newer. It never installs anything: click it for the command,
# which you run when you can log out afterwards. With "niruxupdate" also in
# the list, "updates" counts only system packages and leaves the NIRUX notice
# to "niruxupdate".
# "disk" is a red disk icon with the percentage used, shown only when / or
# your home filesystem is at or above `disk_warn` percent full (hidden
# otherwise). Its popup lists used/free/total; a click opens a terminal with
# `nirux clean`, which asks once before freeing anything.
# "scratchpad" shows NIRUWM scratchpads (Super+Shift+S, Super+Alt+1-9): a
# terminal mark while any exist; click it to list, show and hide them. It draws
# nothing while there is no scratchpad.
# "dictation" shows NIRUDICTATE (an extra): a red dot while it records, an
# accent mark while it transcribes; nothing otherwise or when not installed.
# "drives" shows removable USB sticks and SD cards (hidden without one):
# right-click unmounts and powers them off safely, middle-click opens them.
# "headset" shows the battery of connected Bluetooth devices (hidden without).
# "tabs" lists the windows of a monocle or deck workspace as tabs (NIRUWM 0.43);
# click one to focus it. Super+J and Super+K go to the next and previous tab.
# NIRUWM's own default list has it right after "workspaces".
# "timer" is a focus/egg timer: scroll sets minutes, right-click starts/pauses,
# middle-click resets; [timer] in ~/.config/nirubar/config.toml.
# Weather settings live in ~/.config/nirubar/config.toml; see weather.example.toml.
modules = ["workspaces", "tabs", "dictation", "privacy", "recording", "scratchpad", "layout", "media", "volume", "microphone", "headset", "brightness", "display", "remote", "tailscale", "network", "wifi", "bluetooth", "mode", "dnd", "awake", "xruns", "buffer", "powerhog", "battery", "updates", "niruxupdate", "restart", "nirusec", "vault", "timer", "disk", "drives", "share", "weather", "clock"]
# true (default): `nirux update` keeps `modules` on the default list above, so
# new modules arrive by themselves (your old file is kept in the config history:
# `niructl config undo`). false: your own `modules` list is never changed.
follow_default_modules = true
# Percent used (1-99) at which the "disk" module appears. Default 90.
disk_warn = 90
# While you present (`niructl present on`; NIRUPRES does it for you) these
# modules disappear from the bar, so a shared screen shows no media titles,
# notifications, updates or other private status. They come back when
# presenting ends. Set [] to keep them all.
presenting_hide = ["media", "notifications", "agent", "share", "tailscale", "updates", "niruxupdate", "restart", "nirusec", "dictation", "tasks", "weather"]
# Desktop modes decide how much bar you see (each mode's `bar` in
# `niructl mode list --json`). A "quiet" mode (focus) hides these modules;
# "tray", "title" and "tabs" may be listed too. A "strict" mode (Strict focus)
# shows only the clock, whatever this says: click the clock ("End strict
# focus") or press Super+Ctrl+Escape to end it. [] keeps every module in a
# quiet mode. Needs NIRUWM 0.47 and NIRUBAR 0.44 (NIRUX 0.15.24): an older
# NIRUWM refuses the shared file with it, so it starts commented.
# quiet_hide = ["media", "weather", "sun", "updates", "niruxupdate", "restart", "nirusec", "notifications", "tasks", "agent", "share", "pulse", "uptime", "tray"]
# Missing input/provider stays visible even with "muted" visibility.
microphone_visibility = "always" # "always" or "muted"
# The desktop mode icon: "always", or "active" to hide it while the mode is default.
# mode_visibility = "always"
# The layout icon: "classic" (one icon and the layout's name) or "per-layout"
# (each layout's own glyph; needs a Nerd Font 3, else the classic icon).
# layout_icon = "classic"
# Left: information. Right: mute. Scroll: gain (never unmutes).
# Middle: input selector (nirulauncher --microphone).
# Workspace labels. Numbered labels are the default.
#
# Numbered (default):
tags = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
#
# Icon labels: comment out the numbered line and uncomment this one. Use a
# Nerd Font; the bar falls back to text per glyph. Super+1…0 still selects
# workspace 1…10.
# tags = ["\uf015", "\uf121", "\uf086", "\uf0c0", "\uf001", "\uf03d", "\uf0f3", "\uf0ac", "\uf013", "\uf02d"]
#
# Text labels: comment out the numbered line and uncomment this one. Empty
# entries keep the numeric label for that workspace.
# tags = ["web", "code", "chat", "term", "media", "", "", "", "", ""]
# Width of one workspace cell, in pixels.
cell_width = 30
# Workspace label preset. Only the labels change; the workspace count and the
# Super+1..0 shortcuts are identical in every preset.
#
#   1  numbers   1 2 3 4 5 6 7 8 9 10          (default)
#   2  icons     web code chat terminal mail folder ...   (needs a Nerd Font)
#   3  text      web ai ai ai term chat mail folder pchat term
#
# Default: 1. Unset or an unknown number keeps `tags` below, which is the
# same as preset 1 unless you set tags yourself.
# workspace_layout = 1
#
# Bar transparency. The bar paints opaque pixels; when this is true it also
# publishes _NET_WM_WINDOW_OPACITY, and the compositor (picom in NIRUX)
# blends it with the wallpaper. Without a compositor the bar stays opaque.
#
#   true   see-through bar in the current NIRUX look      (default)
#   false  fully opaque bar
#
# `opacity` is the percentage used when transparent is true. Values outside
# 1-100 fall back to the default instead of making the bar disappear.
# transparent = true
# opacity = 94
# Show the focused window title between the workspaces and the status.
title = true
title_max = 20
# Seconds before the title appears. With 2, switching through windows shows no
# titles at all and the one you settle on appears. 0 shows it at once. Only
# useful with `title = true`.
title_delay_seconds = 0
# Date and time.
show_date = true
show_time = true
date_format = "%Y-%m-%d"
time_format = "%H:%M"
# Separator between status modules.
separator = "|"
# Use Nerd Font glyphs for battery and network. Falls back per glyph.
icons = true
# Clicking a module opens a small panel with more detail.
popups = true
# Seconds before an open panel closes itself. 0 waits for a click or Escape.
popup_timeout_seconds = 6
# Characters kept from the media title before an ellipsis.
media_width = 32
# Width of the graph in the pulse panel, in characters.
graph_width = 24
# Minutes between package update checks. The result is cached in
# ~/.cache/nirubar/updates so the bar never runs a package query per redraw.
update_check_minutes = 30
# Let the bar own a system tray. Applications that show a tray icon appear in
# the bar without any other program. Set false if another tray is running.
tray = true

# Modules that show only while they are relevant and leave a moment after
# (media 20 seconds after a pause); the other modules keep their places. Set
# one to false to show it all the time, with an idle icon. Like quiet_hide
# these tables need NIRUWM 0.47 (NIRUX 0.15.24); without them every module
# here is contextual and the history is on.
# [bar.contextual]
# headset = true     # while a Bluetooth device reports its battery
# drives = true      # while a USB stick or SD card is plugged in
# recording = true   # while NIRUCLIP records (or needs attention)
# dictation = true   # while NIRUDICTATE listens or transcribes
# media = true       # while something plays
#
# The graphs in the pulse, uptime, network and battery panels (1 h, 6 h and
# 24 h): one sample a minute, kept in ~/.local/state/nirubar/history.
# [bar.history]
# enabled = true
# keep_hours = 24    # at most 24

# The powerhog module stays hidden until, on battery, one program really
# costs too much power: its average over window_seconds reaches cpu_percent
# of one core or wakeups a second (its threads put on a CPU). Then a red
# icon shows (no name); a click lists the costliest programs (no kill
# button). It leaves once the average falls under clear_percent, after at
# least min_shown_seconds. A browser's normal load never qualifies. On AC
# power nothing is sampled. The table needs NIRUBAR 0.46 and NIRUWM 0.51 or
# later in the shared file; the window keys need NIRUBAR 0.47 (the old
# sustain_seconds is still read as the window).
# [bar.powerhog]
# enabled = true
# cpu_percent = 80        # average share of one CPU core over the window
# wakeups = 2000          # or average wake-ups a second (0 = off)
# window_seconds = 120    # the averaging window (30-900)
# clear_percent = 50      # a shown program leaves under this average
# min_shown_seconds = 60  # and stays at least this long
# interval_seconds = 10   # a look at /proc this often, on battery only
# ignore = []             # program names never shown, e.g. ["reaper"]

# Which workspaces the bar shows and how they look (NIRUBAR 0.45, NIRUWM
# 0.50, NIRUX 0.15.31). Super+Alt+W cycles show, Super+Alt+Shift+W cycles
# style; the right click menu on the workspaces and
# `niructl bar workspaces show|style VALUE` choose directly. That choice is
# kept in ~/.local/state/nirubar/workspaces.toml for every screen until this
# table says something else. A workspace whose window asks for attention is
# always shown (a small mark with show = "none"); desktop modes still hide
# the workspaces as before.
#   show   all, occupied (with windows, and the active one), active, none
#   style  numbers (the tags above), retro (chrome block digits), icons,
#          words, roman (I to X)
#   icons  Nirufont icon names or role names (web, ai, terminal, teams,
#          outlook, mail, chat, filemanager, code, music) or one glyph
#   words  short words; a missing or empty entry shows the number
# [bar.workspaces]
# show = "all"
# style = "numbers"
# animate = true     # retro: the active digit lights up and grows in 150 ms
# icons = ["web", "ai", "ai", "ai", "terminal", "teams", "outlook", "mail", "chat", "filemanager"]
# words = ["w", "ai1", "ai2", "ai3", "term", "twrk", "mwrk", "mail", "chat", "fm"]

# ── Desktop modes ───────────────────────────────────────────────────────────
# The bar's mode menu, the launcher's Modes view and `niructl mode set NAME
# [--minutes N]` switch between: default (this computer's own settings;
# `normal` and `clear` mean the same), meeting, focus, strict (Strict focus),
# studio, evening, present, game and modes of your own. Every switch starts
# from this computer's baseline, ~/.config/niruwm/mode-baseline.toml (taken
# the first time a mode is chosen; `niructl mode baseline save` takes it
# again), so modes never stack. Super+Ctrl+Escape always goes back to default.
# Change a built-in mode key by key with [modes.NAME] and add your own with
# [[modes.custom]]; the keys are listed in the manual (Sound, notifications
# and studio mode: Desktop modes). Needs NIRUWM 0.47 (NIRUX 0.15.24).
#
# Meeting mode comes on by itself while a call app (a browser with Teams,
# Meet or Jitsi, Zoom, Discord, Slack ...) uses the microphone or a camera,
# and the mode and Do Not Disturb from before come back after the call. It
# never unmutes the microphone, a mode you choose during the call stays, and
# DAWs, Wine and JACK clients never count. NIRUWM 0.51 (NIRUX 0.15.33):
# [modes.auto_meeting]
# enabled = true
# start_seconds = 8
# end_seconds = 45
#
# [modes.focus]
# brightness_delta = -25
# minutes = 50
#
# [[modes.custom]]
# name = "reading"
# label = "Reading"
# icon = "night-light"
# description = "Warm and quiet for reading"
# brightness = 55
# night_light = 3400
# dnd = "on"
# bar = "quiet"

# ── Scratchpads ─────────────────────────────────────────────────────────────
# A scratchpad is a floating window you show and hide with one key, above
# whatever workspace you are on. Showing one hides the one that was shown; the
# key of the shown one hides it again. It is never part of a workspace, so it
# never moves or resizes your other windows.
#
#   Super+Shift+S            the default scratchpad below
#   Super+Alt+1 ... 9        scratchpad 1 ... 9 (NIRUDICTATE's agent mode keeps
#                            its opencode window in 9)
#   Super+Alt+Shift+1 ... 9  send the focused window to scratchpad 1 ... 9
#                            (on the window already there: take it back out)
#   Super+Shift+Space        on a scratchpad: make it a normal window again
#
# The default scratchpad (Super+Shift+S). `command` is started the first time
# and must give its window a class (--class, -class, --name or --app-id), which
# is how the window is recognised. width/height: share of the screen,
# 0.1 to 0.95, default 0.6.
[scratchpad]
command = ["niruterm", "--class", "scratchpad"]
width = 0.6
height = 0.6
# A shown scratchpad stays on top until you hide it with its key, even when
# the mouse moves onto another window (that window gets the keyboard focus,
# the scratchpad stays visible above it). Set this to true to hide the
# scratchpad instead as soon as another window gets the focus.
hide_on_focus_loss = false

# Numbered scratchpads need no settings: any window can be sent to any slot
# with Super+Alt+Shift+N. Add a [[scratchpad.slot]] to give a slot a program
# that starts the first time you press Super+Alt+N, or its own size. Each
# command needs its own class. Unset width/height use the values above.
#
# [[scratchpad.slot]]     # Super+Alt+1
# number = 1
# command = ["niruterm", "--class", "scratch-btop", "-e", "btop"]
# width = 0.8
# height = 0.8

# ── Window rules ────────────────────────────────────────────────────────────
# [[rules]]
# class = "localsend"
# floating = true
# center = true

# ── Key bindings ────────────────────────────────────────────────────────────
# Mouse: hold Super and drag with button 1 to move a window (a tiled window
# becomes floating), or button 3 to resize it from the nearest corner.
# Super+Shift+Space toggles floating and tiling again.
#
# Every default binding is listed below, so changing one is a single edit.
# An entry with the same keys replaces the default; a new keys entry adds a
# binding. Use action = "unbind" to disable a default binding. An optional
# description = "..." is what the cheat sheet (Super+/) shows for the key.
#
# Modifiers: super, shift, ctrl, alt.
# Keys: Return, space, Tab, Escape, Left/Right/Up/Down, Print, comma, period,
#       slash, minus, equal, backtick, F1..F35, or a single character.
#
# Actions:
#   terminal, terminal_alt, browser, launcher, launcher_unified,
#   launcher_keys (cheat sheet), launcher_emoji (emoji and symbols),
#   window_switcher, lock, start CMD, shell CMD,
#   focus_next, focus_prev, rotate_next, rotate_prev, move_next, move_prev,
#   tag N, movetotag N, toggletag N, togglemovetotag N, tag_next, tag_prev,
#   layout tile|left|monocle|centered|centeredfloat|floating|fibonacci|scroll,
#   scroll_columns 1|2|toggle,
#   layout_next, layout_prev,
#   inc_master, dec_master, inc_master_ratio, dec_master_ratio,
#   toggle_float, toggle_fullscreen, swap_next, swap_prev,
#   move_float left|right|up|down, resize_float dx dy,
#   media_key NAME, brightness_step N, nightlight_toggle, dnd_toggle, idle_toggle,
#   close, quit, reload, toggle_gaps, theme NAME,
#   focusmon N, tagmon N   (relative monitor step: -1 or 1)

[[keys]]
keys = "super+Return"
action = "terminal"

[[keys]]
keys = "super+shift+Return"
action = "terminal_alt"

[[keys]]
keys = "super+b"
action = "browser"

[[keys]]
keys = "super+p"
action = "launcher"

[[keys]]
keys = "super+shift+p"
action = "launcher_unified"

# The keybinding cheat sheet: every key in effect (programs such as
# NIRUDICTATE register theirs in ~/.local/share/niru/keys.d), searchable by
# words or by key. Enter runs one; Ctrl+R tells what a pressed key does.
[[keys]]
keys = "super+slash"
action = "launcher_keys"

# The same sheet on a key every layout has. Where "/" is Shift+7 (Swedish,
# German, …) Super+/ is the workspace 7 key and stays workspace 7, so use
# Super+F1 there.
[[keys]]
keys = "super+F1"
action = "launcher_keys"

# Emoji and symbols (©, →, °, €, typographic quotes). Enter pastes into the
# window you were using and restores the clipboard; Shift+Enter only copies;
# Tab changes the skin tone. `:name` in the launcher finds them too.
[[keys]]
keys = "super+period"
action = "launcher_emoji"

# Ready for a call? Camera, microphone, speakers, apps that need a restart and
# the way to Teams, checked in a few seconds; the answer comes as a notice.
[[keys]]
keys = "super+alt+m"
action = "shell nirux meet-check --notify"
description = "Meeting check: camera, microphone, speakers, network"

# Pick a color from the screen (arrows move 1 px, Shift 10 px; Tab switches
# hex/rgb/hsl; Esc cancels). The color is copied; the last 10 are in the
# launcher's Colors view.
[[keys]]
keys = "super+ctrl+c"
action = "shell nirushot pick"

# Screens. "Focus the next screen" moved from Super+period (now the emoji
# picker) to Super+Alt+period in NIRUWM 0.18, with Super+Alt+comma as its
# pair. Super+comma still focuses the previous screen; with two screens
# either key reaches the other one.
[[keys]]
keys = "super+alt+period"
action = "focusmon 1"

[[keys]]
keys = "super+alt+comma"
action = "focusmon -1"

[[keys]]
keys = "super+comma"
action = "focusmon -1"

[[keys]]
keys = "super+shift+period"
action = "tagmon 1"

[[keys]]
keys = "super+shift+comma"
action = "tagmon -1"

# Remember every open window (workspace, screen, floating) so the next login
# can start them again. Logging out saves too. Needs `restore_session = true`
# at the top of the file to bring them back.
[[keys]]
keys = "super+shift+w"
action = "save_session"

[[keys]]
keys = "super+w"
action = "window_switcher"

[[keys]]
keys = "super+Escape"
action = "lock"

[[keys]]
keys = "super+shift+q"
action = "launcher_unified"

[[keys]]
keys = "super+q"
action = "close"

[[keys]]
keys = "super+ctrl+shift+q"
action = "quit"

[[keys]]
keys = "super+r"
action = "reload"

# Workspaces: show, move, toggle.
[[keys]]
keys = "super+1"
action = "tag 1"

[[keys]]
keys = "super+2"
action = "tag 2"

[[keys]]
keys = "super+3"
action = "tag 3"

[[keys]]
keys = "super+4"
action = "tag 4"

[[keys]]
keys = "super+5"
action = "tag 5"

[[keys]]
keys = "super+6"
action = "tag 6"

[[keys]]
keys = "super+7"
action = "tag 7"

[[keys]]
keys = "super+8"
action = "tag 8"

[[keys]]
keys = "super+9"
action = "tag 9"

[[keys]]
keys = "super+0"
action = "tag 10"

[[keys]]
keys = "super+shift+1"
action = "movetotag 1"

[[keys]]
keys = "super+shift+2"
action = "movetotag 2"

[[keys]]
keys = "super+shift+3"
action = "movetotag 3"

[[keys]]
keys = "super+shift+4"
action = "movetotag 4"

[[keys]]
keys = "super+shift+5"
action = "movetotag 5"

[[keys]]
keys = "super+shift+6"
action = "movetotag 6"

[[keys]]
keys = "super+shift+7"
action = "movetotag 7"

[[keys]]
keys = "super+shift+8"
action = "movetotag 8"

[[keys]]
keys = "super+shift+9"
action = "movetotag 9"

[[keys]]
keys = "super+Tab"
action = "tag_next"

[[keys]]
keys = "super+shift+Tab"
action = "tag_prev"

# Focus and stacking.
[[keys]]
keys = "super+j"
action = "focus_next"

[[keys]]
keys = "super+k"
action = "focus_prev"

[[keys]]
keys = "super+Right"
action = "focus_next"

[[keys]]
keys = "super+Down"
action = "focus_next"

[[keys]]
keys = "super+Left"
action = "focus_prev"

[[keys]]
keys = "super+Up"
action = "focus_prev"

[[keys]]
keys = "super+shift+Right"
action = "rotate_next"

[[keys]]
keys = "super+shift+Left"
action = "rotate_prev"

# Layouts.
#   tile          master left, stack right
#   left          master right, stack left
#   monocle       one window fills the screen, others behind it
#   centered      master in the middle, stack either side
#   centeredfloat master centred at 70% height, others floating
#   fibonacci     spiral split
#   scroll        one/two columns, sliding horizontally
#   floating      nothing tiled, windows keep their own size
[[keys]]
keys = "super+t"
action = "layout tile"

[[keys]]
keys = "super+y"
action = "layout left"

[[keys]]
keys = "super+m"
action = "layout monocle"

[[keys]]
keys = "super+c"
action = "layout centered"

[[keys]]
keys = "super+u"
action = "layout centeredfloat"

[[keys]]
keys = "super+f"
action = "layout floating"

[[keys]]
keys = "super+ctrl+e"
action = "layout fibonacci"

# Scroll: one window per column, one or two adjacent columns visible.
[[keys]]
keys = "super+ctrl+s"
action = "layout scroll"

[[keys]]
keys = "super+ctrl+shift+s"
action = "scroll_columns toggle"

[[keys]]
keys = "super+ctrl+comma"
action = "layout_prev"

[[keys]]
keys = "super+ctrl+period"
action = "layout_next"

[[keys]]
keys = "super+h"
action = "dec_master_ratio"

[[keys]]
keys = "super+l"
action = "inc_master_ratio"

[[keys]]
keys = "super+i"
action = "inc_master"

[[keys]]
keys = "super+d"
action = "dec_master"

# Windows.
[[keys]]
keys = "super+shift+space"
action = "toggle_float"

[[keys]]
keys = "super+shift+e"
action = "toggle_fullscreen"

[[keys]]
keys = "super+g"
action = "toggle_gaps"

[[keys]]
keys = "super+ctrl+Left"
action = "move_float left"

[[keys]]
keys = "super+ctrl+Right"
action = "move_float right"

[[keys]]
keys = "super+ctrl+Up"
action = "move_float up"

[[keys]]
keys = "super+ctrl+Down"
action = "move_float down"

# Standalone desktop actions.
[[keys]]
keys = "super+shift+f"
action = "start nirufm"

[[keys]]
keys = "super+ctrl+t"
action = "launcher_unified"

[[keys]]
keys = "super+Print"
action = "shell nirushot --full"

[[keys]]
keys = "Print"
action = "shell nirushot --region"

[[keys]]
keys = "super+shift+Print"
action = "shell nirushot --window"

# ── Picture-in-picture ──────────────────────────────────────────────────────
# Super+Alt+P makes the focused window small and floating in a corner of its
# screen, on every workspace there, and puts it back as it was when pressed
# again. Super+Ctrl+P moves it to the next corner. A browser's own
# picture-in-picture window (YouTube's PiP button in Helium, Chromium or
# Firefox) goes to the corner by itself.
[pip]
# Width as a percentage of the screen width (10 to 60); the height follows
# the window's own shape (16:9 when it has none).
size = 25
# bottom-right, bottom-left, top-right or top-left.
corner = "bottom-right"
# false leaves browser picture-in-picture windows where the browser puts them.
auto = true
```

</details>

### ~/.config/niruwm/appearance.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `schema` | `1` | Components apply these semantic values, then a user theme file at ~/.config/niruwm/themes/NAME.toml takes precedence. |
| `[colors]` | `background` | `"0f0f10"` (commented example) |  |
| `[colors]` | `surface` | `"161618"` (commented example) |  |
| `[colors]` | `foreground` | `"e5e5e5"` (commented example) |  |
| `[colors]` | `muted` | `"a8a8a8"` (commented example) |  |
| `[colors]` | `border` | `"2a2a2d"` (commented example) |  |
| `[colors]` | `focus` | `"5a5a60"` (commented example) |  |
| `[colors]` | `accent` | `"5a5a60"` (commented example) |  |
| `[colors]` | `selected` | `"26262a"` (commented example) |  |
| `[colors]` | `success` | `"8fbf7f"` (commented example) |  |
| `[colors]` | `warning` | `"d7b36a"` (commented example) |  |
| `[colors]` | `error` | `"d77a7a"` (commented example) |  |
| `[colors]` | `disabled` | `"5a5a5e"` (commented example) |  |
| `[font]` | `size` | `15.0` |  |
| `[font]` | `path` | `"/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"` (commented example) |  |
| `[spacing]` | `gap` | `8` |  |
| `[spacing]` | `padding` | `12` |  |
| `[spacing]` | `margin` | `16` |  |
| `[spacing]` | `bar_height` | `28` |  |
| `[focus]` | `width` | `2` | Window border and focus ring width in pixels. |
| `[motion]` | `reduced` | `false` | Stop scrolling titles and other non-essential movement. |

<details><summary>The annotated example file (appearance.example.toml)</summary>

```toml
# NIRU appearance contract, schema 1.
# Location: ~/.config/niruwm/appearance.toml (XDG respected).
#
# Components apply these semantic values, then a user theme file at
# ~/.config/niruwm/themes/NAME.toml takes precedence. An unreadable or
# unsupported file is ignored, so a bad edit never replaces a working theme.
schema = 1

# Colour overrides are optional. Leave [colors] commented out so the selected
# NIRU theme (Noir, Nord, Satie or Carl Larsson) owns the palette. Uncomment a
# key to override that semantic colour in every component.
# [colors]
# background = "0f0f10"
# surface = "161618"
# foreground = "e5e5e5"
# muted = "a8a8a8"
# border = "2a2a2d"
# focus = "5a5a60"
# accent = "5a5a60"
# selected = "26262a"
# success = "8fbf7f"
# warning = "d7b36a"
# error = "d77a7a"
# disabled = "5a5a5e"

[font]
size = 15.0
# path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"   # your own font instead of Nirufont Mono

[spacing]
gap = 8
padding = 12
margin = 16
bar_height = 28

[focus]
# Window border and focus ring width in pixels.
width = 2

[motion]
# Stop scrolling titles and other non-essential movement.
reduced = false
```

</details>

### ~/.config/nirux/sounds.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `[sounds]` | `enabled` | `true` |  |
| `[sounds]` | `volume` | `35` |  |
| `[sounds]` | `startup` | `true` |  |
| `[sounds]` | `notification` | `true` |  |
| `[sounds]` | `update` | `true` |  |
| `[sounds]` | `shutdown` | `true` |  |
| `[sounds]` | `notification_cooldown_ms` | `2500` |  |
| `[sounds]` | `notification_exclude_apps` | `["nplay", "spotify"]` |  |
| `[sounds]` | `respect_mute` | `true` |  |
| `[sounds]` | `voice` | `true` | All other sounds stay tones. |
| `[sounds.system]` | `enabled` | `true` |  |
| `[sounds.system]` | `auth-fail` | `true` |  |
| `[sounds.system]` | `lock` | `false` |  |
| `[sounds.system]` | `unlock` | `false` |  |
| `[sounds.system]` | `lock-typing` | `true` | Typewriter keys while you type the password in NIRULOCK. |
| `[sounds.system]` | `meet-ready` | `true` | The result of nirux meet-check: ready for a call, or something to fix. |
| `[sounds.system]` | `meet-problem` | `true` |  |
| `[sounds.notifications]` | `enabled` | `true` |  |
| `[sounds.notifications]` | `timer-done` | `true` |  |
| `[sounds.notifications]` | `reminder` | `true` |  |
| `[sounds.feedback]` | `enabled` | `true` |  |
| `[sounds.feedback]` | `volume-up` | `true` |  |
| `[sounds.feedback]` | `volume-down` | `true` |  |
| `[sounds.feedback]` | `volume-limit` | `true` |  |
| `[sounds.feedback]` | `mute` | `true` |  |
| `[sounds.feedback]` | `unmute` | `true` |  |
| `[sounds.feedback]` | `brightness-up` | `false` |  |
| `[sounds.feedback]` | `brightness-down` | `false` |  |
| `[sounds.feedback]` | `screenshot` | `true` |  |
| `[sounds.feedback]` | `mic-mute` | `true` | The microphone muted and live again (niructl audio mic-mute). |
| `[sounds.feedback]` | `mic-unmute` | `true` |  |
| `[sounds.feedback]` | `record-start` | `true` | A screen recording (NIRUCLIP) starts and stops. |
| `[sounds.feedback]` | `record-stop` | `true` |  |
| `[sounds.feedback]` | `rate_limit_ms` | `80` |  |
| `[sounds.power]` | `enabled` | `true` |  |
| `[sounds.power]` | `power-plug` | `true` |  |
| `[sounds.power]` | `power-unplug` | `true` |  |
| `[sounds.power]` | `battery-low` | `true` |  |
| `[sounds.power]` | `battery-critical` | `true` |  |
| `[sounds.power]` | `battery-full` | `false` |  |
| `[sounds.power]` | `battery_low_percent` | `20` |  |
| `[sounds.power]` | `battery_critical_percent` | `5` |  |
| `[sounds.power]` | `battery_full_percent` | `100` |  |
| `[sounds.devices]` | `enabled` | `true` |  |
| `[sounds.devices]` | `device-connect` | `true` |  |
| `[sounds.devices]` | `device-disconnect` | `true` |  |
| `[sounds.devices]` | `usb` | `true` |  |
| `[sounds.devices]` | `audio` | `true` |  |
| `[sounds.devices]` | `displays` | `true` |  |
| `[sounds.devices]` | `bluetooth` | `false` |  |
| `[sounds.devices]` | `debounce_ms` | `1500` |  |
| `[sounds.dictation]` | `enabled` | `true` |  |
| `[sounds.dictation]` | `dictation-start` | `true` |  |
| `[sounds.dictation]` | `dictation-stop` | `true` |  |
| `[sounds.dictation]` | `dictation-done` | `false` |  |
| `[sounds.dictation]` | `dictation-error` | `true` |  |
| `[sounds.network]` | `enabled` | `true` |  |
| `[sounds.network]` | `network-down` | `true` |  |
| `[sounds.network]` | `network-up` | `true` |  |
| `[sounds.apps]` | `thunderbird` | `"mail"` |  |
| `[sounds.apps]` | `signal` | `"chat"` |  |

<details><summary>The annotated example file (sounds.example.toml)</summary>

```toml
[sounds]
enabled = true
volume = 35
startup = true
notification = true
update = true
shutdown = true
notification_cooldown_ms = 2500
notification_exclude_apps = ["nplay", "spotify"]
respect_mute = true
# A retro robot voice for a few rare, important events (battery, reminders,
# the meeting check, a wrong password, and "Goodbye" before the shutdown tune).
# All other sounds stay tones. Switch with: nirux sounds voice on|off
voice = true

# System sounds. startup, update and shutdown are switched in [sounds] above.
[sounds.system]
enabled = true
auth-fail = true
lock = false
unlock = false
# Typewriter keys while you type the password in NIRULOCK.
lock-typing = true
# The result of `nirux meet-check`: ready for a call, or something to fix.
meet-ready = true
meet-problem = true

# Notification sounds (the notification key in [sounds] above and the app
# sounds in [sounds.apps]), the bar timer and calendar reminders. Do Not
# Disturb silences notifications and reminders; a timer you set still sounds.
[sounds.notifications]
enabled = true
timer-done = true
reminder = true

# Feedback for keys you press. Volume ticks play on the new level, so you
# hear how loud it is; holding a key plays at most one tick per rate_limit_ms.
[sounds.feedback]
enabled = true
volume-up = true
volume-down = true
volume-limit = true
mute = true
unmute = true
brightness-up = false
brightness-down = false
screenshot = true
# The microphone muted and live again (niructl audio mic-mute).
mic-mute = true
mic-unmute = true
# A screen recording (NIRUCLIP) starts and stops.
record-start = true
record-stop = true
rate_limit_ms = 80

# Charger and battery. battery-low and battery-critical sound once per
# discharge when the battery falls to the given percentage.
[sounds.power]
enabled = true
power-plug = true
power-unplug = true
battery-low = true
battery-critical = true
battery-full = false
battery_low_percent = 20
battery_critical_percent = 5
battery_full_percent = 100

# Devices that come and go: USB, audio devices, monitors and, if you want,
# Bluetooth links. A burst (a dock) is one sound per debounce_ms.
[sounds.devices]
enabled = true
device-connect = true
device-disconnect = true
usb = true
audio = true
displays = true
bluetooth = false
debounce_ms = 1500

# NIRUDICTATE (an extra): start and stop of a dictation, the text being
# inserted, and a dictation that failed. Silent without NIRUDICTATE.
[sounds.dictation]
enabled = true
dictation-start = true
dictation-stop = true
dictation-done = false
dictation-error = true

# The connection is lost (no default route for a few seconds) and back.
# Never at login or right after a resume, and a flapping link is one sound.
[sounds.network]
enabled = true
network-down = true
network-up = true

# Per-app notification sounds. The key is the app name a notification is sent
# with (see `nirunotify --history`), compared case-insensitively. The value is
# a sound name, which plays NAME.ogg from ~/.config/nirux/sounds or the NIRUX
# sounds; a file path (absolute or ~/...); "default" for the normal
# notification sound; or "off" to keep the notification silent.
[sounds.apps]
thunderbird = "mail"
signal = "chat"
```

</details>

### ~/.config/nirux/keyboard.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `[keyboard]` | `enabled` | `true` | false: NIRUX never touches the keyboard lighting. |
| `[keyboard]` | `follow_modes` | `true` | false: only the theme look, no screensaver, lock, studio or game looks. |
| `[keyboard]` | `games` | `["nirux-thegame", "nirux-ii", "nirux-iii", "nirux-iv"]` | Programs that count as a game (process names). |
| `[keyboard]` | `idle_off_minutes` | `5` | Minutes without a key press or mouse movement before the keyboard goes dark (0 to 1440; 0: never). |
| `[keyboard]` | `recording_lamp` | `true` | A recording lamp while REAPER records or has a track armed (needs reaper-suite 1.4.0 or later; REAPER starts the lamp script itself). |
| `[keyboard]` | `notification_flash` | `true` | A short pulse for critical notifications and three red and white flashes for a VMA alert from NIRUTODAY. |
| `[keyboard]` | `flash_gap` | `10` | Seconds between two critical notification flashes (2 to 600), so a burst never strobes. |
| `[keyboard]` | `mic_lamp` | `true` | A short red flash when the default microphone is muted. |
| `[keyboard]` | `mic_glow` | `true` | And a dull red glow for as long as it stays muted. |
| `[keyboard]` | `camera_lamp` | `true` | A calm magenta glow while a camera is in use. |
| `[keyboard.theme]` | `color` | `"theme"` | "theme" (the theme accent), a hex colour "RRGGBB", or "keep". |
| `[keyboard.theme]` | `effect` | `"solid"` | solid, breathing, another effect (nirux keyboard effects lists them), or a number. |
| `[keyboard.theme]` | `brightness` | `180` | 0 to 255. |
| `[keyboard.theme]` | `speed` | `64` | 0 to 255: how fast an effect moves. |
| `[keyboard.screensaver]` | `effect` | `"breathing"` | While the screensaver runs: slow breathing in the accent. |
| `[keyboard.screensaver]` | `brightness` | `160` | A little dimmer than while you work. |
| `[keyboard.screensaver]` | `speed` | `40` | Slow. |
| `[keyboard.lock]` | `brightness` | `0` | While the screen is locked: dark. |
| `[keyboard.studio]` | `effect` | `"solid"` | While studio mode is on (a DAW is open): still. |
| `[keyboard.studio]` | `brightness` | `40` | Dim, so it does not distract. |
| `[keyboard.game]` | `effect` | `"cycle-left-right"` | While a NIRUX game runs: a rainbow wave across the keys. |
| `[keyboard.game]` | `brightness` | `255` | Full brightness. |
| `[keyboard.game]` | `speed` | `150` | Lively. |
| `[keyboard.recording]` | `color` | `"ff0000"` | While REAPER records: red. |
| `[keyboard.recording]` | `effect` | `"solid"` | Steady. |
| `[keyboard.recording]` | `brightness` | `255` | Full brightness. |
| `[keyboard.armed]` | `color` | `"ff0000"` | A track armed in REAPER, not recording: red. |
| `[keyboard.armed]` | `effect` | `"breathing"` | Breathing. |
| `[keyboard.armed]` | `brightness` | `90` | Dim. |
| `[keyboard.armed]` | `speed` | `24` | Slow. |
| `[keyboard.mic]` | `color` | `"ff0000"` | The microphone muted (after a short flash at full brightness): red. |
| `[keyboard.mic]` | `effect` | `"solid"` | Steady. |
| `[keyboard.mic]` | `brightness` | `45` | A dull glow. |
| `[keyboard.camera]` | `color` | `"ff00ff"` | A camera in use ("on air"): magenta. |
| `[keyboard.camera]` | `effect` | `"solid"` | Steady. |
| `[keyboard.camera]` | `brightness` | `70` | A calm glow. |
| `[keyboard.critical]` | `color` | `"theme"` | A critical notification: a short pulse in the theme accent. |
| `[keyboard.critical]` | `effect` | `"solid"` | The pulse is steady light that rises and falls. |
| `[keyboard.critical]` | `brightness` | `255` | The peak of the pulse. |
| `[keyboard.vma]` | `color` | `"ff0000"` | A VMA alert: three flashes of this colour and white. |
| `[keyboard.vma]` | `effect` | `"solid"` | Steady flashes. |
| `[keyboard.vma]` | `brightness` | `255` | Full brightness. |

<details><summary>The annotated example file (keyboard.example.toml)</summary>

```toml
# NIRUX keyboard lighting.
# Location: ~/.config/nirux/keyboard.toml (XDG respected). Read by nirux.
#
# The lighting of a QMK/VIA keyboard (Keychron and others) follows NIRUX: the
# theme accent while you work, and its own look while the screensaver runs,
# the screen is locked, studio mode is on or a NIRUX game is running. A
# Keychron also gets four status lights: recording in REAPER, a flash for
# critical notifications and VMA alerts, a muted microphone and a camera in
# use. Nothing here is needed: without this file NIRUX uses the values shown.
#
# Changes take effect within two seconds. Check with: nirux keyboard status
#
# Only the theme look is saved in the keyboard, and only when it changed, so
# the keyboard keeps it when you plug it into another computer. The other
# looks are never saved.
[keyboard]
# false: NIRUX never touches the keyboard lighting.
enabled = true
# false: only the theme look, no screensaver, lock, studio or game looks.
follow_modes = true
# Programs that count as a game (process names).
games = ["nirux-thegame", "nirux-ii", "nirux-iii", "nirux-iv"]
# Minutes without a key press or mouse movement before the keyboard goes
# dark (0 to 1440; 0: never). It is also dark at once while the display is
# off, and the first key press or mouse movement lights it again. The status
# lights (recording, armed, mic muted, camera) and the flashes still show;
# the login screen uses the same value. Dark is never saved in the keyboard.
idle_off_minutes = 5

# Status lights, only while a Keychron keyboard is connected (USB vendor
# 0x3434). With another keyboard, or none, they do not run at all.
# A recording lamp while REAPER records or has a track armed (needs
# reaper-suite 1.4.0 or later; REAPER starts the lamp script itself).
recording_lamp = true
# A short pulse for critical notifications and three red and white flashes
# for a VMA alert from NIRUTODAY. Normal notifications never flash.
notification_flash = true
# Seconds between two critical notification flashes (2 to 600), so a burst
# never strobes. A VMA has its own limit and always gets through.
flash_gap = 10
# A short red flash when the default microphone is muted.
mic_lamp = true
# And a dull red glow for as long as it stays muted.
mic_glow = true
# A calm magenta glow while a camera is in use.
camera_lamp = true

# Every look has the same four keys. A look leaves out what it shares with
# [keyboard.theme] and takes it from there. A keyboard that is not a Keychron
# has only off and solid by name; give other effects by number (VIA shows them).

# While you work.
[keyboard.theme]
# "theme" (the theme accent), a hex colour "RRGGBB", or "keep".
color = "theme"
# solid, breathing, another effect (nirux keyboard effects lists them), or a number.
effect = "solid"
# 0 to 255.
brightness = 180
# 0 to 255: how fast an effect moves.
speed = 64

[keyboard.screensaver]
# While the screensaver runs: slow breathing in the accent.
effect = "breathing"
# A little dimmer than while you work.
brightness = 160
# Slow.
speed = 40

[keyboard.lock]
# While the screen is locked: dark. A low value, such as 12, is a faint glow.
brightness = 0

[keyboard.studio]
# While studio mode is on (a DAW is open): still.
effect = "solid"
# Dim, so it does not distract.
brightness = 40

[keyboard.game]
# While a NIRUX game runs: a rainbow wave across the keys.
effect = "cycle-left-right"
# Full brightness.
brightness = 255
# Lively.
speed = 150

# The status lights, highest first: a flash, the lock, recording, armed,
# mic muted, camera, dark after idle_off_minutes, then the screensaver,
# studio mode, a game and the theme.

[keyboard.recording]
# While REAPER records: red.
color = "ff0000"
# Steady.
effect = "solid"
# Full brightness.
brightness = 255

[keyboard.armed]
# A track armed in REAPER, not recording: red.
color = "ff0000"
# Breathing.
effect = "breathing"
# Dim.
brightness = 90
# Slow.
speed = 24

[keyboard.mic]
# The microphone muted (after a short flash at full brightness): red.
color = "ff0000"
# Steady.
effect = "solid"
# A dull glow.
brightness = 45

[keyboard.camera]
# A camera in use ("on air"): magenta.
color = "ff00ff"
# Steady.
effect = "solid"
# A calm glow.
brightness = 70

[keyboard.critical]
# A critical notification: a short pulse in the theme accent.
color = "theme"
# The pulse is steady light that rises and falls.
effect = "solid"
# The peak of the pulse.
brightness = 255

[keyboard.vma]
# A VMA alert: three flashes of this colour and white.
color = "ff0000"
# Steady flashes.
effect = "solid"
# Full brightness.
brightness = 255
```

</details>

### ~/.config/niruwm/displays.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `automatic` | `true` (commented example) | Switch profiles automatically when screens are plugged in or out or the laptop lid closes. |
| `(top level)` | `startup_profile` | `"Desk"` (commented example) | Applied once at login (niructl display startup set NAME). |
| `[profile]` | `name` | `"Laptop"` |  |
| `[profile.outputs]` | `name` | `"eDP-1"` |  |
| `[profile.outputs]` | `mode` | `"preferred"` |  |
| `[profile.outputs]` | `position` | `"0x0"` |  |
| `[profile.outputs]` | `rotation` | `"normal"` |  |
| `[profile.outputs]` | `primary` | `true` |  |
| `[profile]` | `name` | `"Desk"` |  |
| `[profile.outputs]` | `name` | `"eDP-1"` |  |
| `[profile.outputs]` | `mode` | `"preferred"` |  |
| `[profile.outputs]` | `position` | `"0x0"` |  |
| `[profile.outputs]` | `rotation` | `"normal"` |  |
| `[profile.outputs]` | `primary` | `true` |  |
| `[profile.outputs]` | `name` | `"HDMI-1"` |  |
| `[profile.outputs]` | `mode` | `"2560x1440"` |  |
| `[profile.outputs]` | `rate` | `59.95` |  |
| `[profile.outputs]` | `position` | `"1920x0"` |  |
| `[profile.outputs]` | `rotation` | `"normal"` |  |
| `[profile.outputs]` | `primary` | `false` |  |
| `[profile.outputs.identity]` | `manufacturer` | `"DEL"` |  |
| `[profile.outputs.identity]` | `product_code` | `41234` |  |
| `[profile.outputs.identity]` | `model` | `"DELL U2723QE"` |  |
| `[profile.outputs.identity]` | `serial` | `"ABC1234"` |  |
| `[profile]` | `name` | `"Docked"` |  |
| `[profile.outputs]` | `name` | `"DP-2"` |  |
| `[profile.outputs]` | `mode` | `"preferred"` |  |
| `[profile.outputs]` | `position` | `"0x0"` |  |
| `[profile.outputs]` | `rotation` | `"normal"` |  |
| `[profile.outputs]` | `primary` | `true` |  |
| `[profile.outputs.identity]` | `manufacturer` | `"DEL"` |  |
| `[profile.outputs.identity]` | `product_code` | `41234` |  |
| `[profile.outputs.identity]` | `model` | `"DELL U2723QE"` |  |
| `[profile.outputs.identity]` | `serial` | `"ABC1234"` |  |
| `[profile.off]` | `name` | `"eDP-1"` |  |
| `[profile]` | `name` | `"Presentation"` |  |
| `[profile]` | `auto` | `false` |  |
| `[profile.outputs]` | `name` | `"HDMI-1"` |  |
| `[profile.outputs]` | `mode` | `"preferred"` |  |
| `[profile.outputs]` | `position` | `"0x0"` |  |
| `[profile.outputs]` | `rotation` | `"normal"` |  |
| `[profile.outputs]` | `primary` | `true` |  |

<details><summary>The annotated example file (displays.example.toml)</summary>

```toml
# NIRUX display profiles: ~/.config/niruwm/displays.toml.
#
# The easiest way to make one is to arrange the screens (NIRU Display, or
# xrandr) and save the result: `niructl display save NAME`, or Save as… in
# NIRU Display. Saving records each screen's identity (make, model and serial
# from its EDID), so the profile follows its screens even when connector names
# change. This file shows the format for writing or editing one by hand.
#
# Try a profile:   niructl display preview NAME [SECONDS]
# Keep it:         niructl display keep TOKEN   (the token is printed)
# Undo it:         niructl display revert TOKEN
# What fits now:   niructl display doctor
# Full reference:  https://github.com/nirucon/niruwm/blob/main/docs/display-profiles.md

# Switch profiles automatically when screens are plugged in or out or the
# laptop lid closes. Off unless set (niructl display automatic on|off).
# automatic = true

# Applied once at login (niructl display startup set NAME).
# startup_profile = "Desk"

[[profile]]
name = "Laptop"
[[profile.outputs]]
name = "eDP-1"
mode = "preferred"
position = "0x0"
rotation = "normal"
primary = true

# Laptop open next to one external screen. With an identity the entry follows
# that monitor to whatever connector it is on; without one it matches the
# connector name, exactly as profiles from before NIRUWM 0.17 do.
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
rate = 59.95
position = "1920x0"
rotation = "normal"
primary = false
[profile.outputs.identity]
manufacturer = "DEL"
product_code = 41234
model = "DELL U2723QE"
serial = "ABC1234"

# Lid closed on a dock: only the external screen. `off` names the screens the
# profile leaves off on purpose, so it also fits with the lid open.
[[profile]]
name = "Docked"
[[profile.outputs]]
name = "DP-2"
mode = "preferred"
position = "0x0"
rotation = "normal"
primary = true
[profile.outputs.identity]
manufacturer = "DEL"
product_code = 41234
model = "DELL U2723QE"
serial = "ABC1234"
[[profile.off]]
name = "eDP-1"

# A profile only for applying by hand: never chosen automatically.
[[profile]]
name = "Presentation"
auto = false
[[profile.outputs]]
name = "HDMI-1"
mode = "preferred"
position = "0x0"
rotation = "normal"
primary = true
```

</details>

### ~/.config/nirux/login.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `style` | `"haxxrain-calm"` | haxxrain-calm (default: the lock screen's rain, logo and clock), ascii, classic, chrome, deck or studio. |
| `(top level)` | `wallpaper` | `false` | true: the login wallpaper, darkened, under the look. |

<details><summary>The annotated example file (login.example.toml)</summary>

```toml
# NIRU Login (the login screen): ~/.config/nirux/login.toml.
# NIRUX writes /etc/nirulogin/theme.toml from it and the active theme.
# Change it with `nirux login style NAME`, `nirux login wallpaper on|off`
# or NIRUSETTINGS (Appearance, Login screen).

# haxxrain-calm (default: the lock screen's rain, logo and clock), ascii,
# classic, chrome, deck or studio. chrome, deck and studio need NIRULOGIN
# 0.4.0 or newer, haxxrain-calm 0.8.0; an older one shows ascii.
style = "haxxrain-calm"

# true: the login wallpaper, darkened, under the look.
wallpaper = false
```

</details>

### ~/.config/nirux/theme-apps.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `gtk3` | `true` | GTK 3: ~/.config/gtk-3.0/gtk.css and the dark preference in settings.ini. |
| `(top level)` | `gtk4` | `true` | GTK 4 and libadwaita: colours, dark or light, and the nearest accent. |
| `(top level)` | `qt` | `true` | Qt 5 and Qt 6 through qt5ct and qt6ct: a "nirux" colour scheme and, when you have none of your own, qt5ct.conf and qt6ct.conf. |
| `(top level)` | `browser` | `true` | Helium (and Chromium): the BrowserThemeColor policy, set to the accent. |
| `(top level)` | `btop` | `true` | btop: a "nirux" theme, selected when btop.conf names no theme of your own. |

<details><summary>The annotated example file (theme-apps.example.toml)</summary>

```toml
# NIRU theme in programs outside the suite: ~/.config/nirux/theme-apps.toml.
# Every program is on when this file is missing. Set one to false and NIRUX
# stops writing its colours and removes the files it generated for it (files
# you wrote yourself are never touched). Apply a change with
# `nirux theme-apps apply` or by changing the theme.

# Open GTK 3 programs show the new colours when they are started again.
# GTK 3: ~/.config/gtk-3.0/gtk.css and the dark preference in settings.ini.
gtk3 = true

# ~/.config/gtk-4.0/gtk.css, the dark preference, and the desktop colour
# scheme and accent (gsettings, read through the portal).
# GTK 4 and libadwaita: colours, dark or light, and the nearest accent.
gtk4 = true

# Qt 5 and Qt 6 through qt5ct and qt6ct: a "nirux" colour scheme and, when
# you have none of your own, qt5ct.conf and qt6ct.conf.
qt = true

# It applies to every user of this computer and locks the colour in the
# browser's own settings.
# Helium (and Chromium): the BrowserThemeColor policy, set to the accent.
browser = true

# btop: a "nirux" theme, selected when btop.conf names no theme of your own.
btop = true
```

</details>

### ~/.config/nirux/update.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `[update]` | `auto_reload` | `"unlock"` | A change takes effect at the next unlock. |
| `[update]` | `auto_reload_idle_minutes` | `10` | With auto_reload = "idle": minutes without keyboard or mouse input, 1 to 240. |

<details><summary>The annotated example file (update.example.toml)</summary>

```toml
# NIRUX after an update: when the running desktop loads the new programs.
# Location: ~/.config/nirux/update.toml (XDG respected). Read by NIRUWM and
# niructl (NIRUWM 0.52). Nothing here is needed: without this file NIRUX uses
# the values shown. Also in NIRUSETTINGS: System > Updates.
#
# `nirux update` run inside the NIRU session restarts NIRUWM in place at
# once. Run without the session's display (over SSH, by a rollout or the
# nightly update) it leaves a note, and the session reloads by itself at a
# safe moment: every window, workspace and layout stays, and a notification
# says "NIRUX updated to X: desktop reloaded". Never while the screen is
# locked, a fullscreen window is shown, the desktop is in a mode other than
# the default or evening one (meeting, focus, strict, studio, presenting,
# game), REAPER runs or NIRUCLIP or OBS records: it then waits for the next
# chance. Check with: niructl auto-reload status
[update]
# unlock: a few seconds after the next unlock.
# idle:   after the next unlock, or after auto_reload_idle_minutes without
#         input while the screen is unlocked, whichever comes first.
# off:    never by itself; run niructl restart-wm when it suits you.
# A change takes effect at the next unlock.
auto_reload = "unlock"
# With auto_reload = "idle": minutes without keyboard or mouse input, 1 to 240.
auto_reload_idle_minutes = 10
```

</details>

### ~/.config/nirubar/config.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `[weather]` | `location` | `"Stockholm"` |  |
| `[weather]` | `latitude` | `59.33` |  |
| `[weather]` | `longitude` | `18.07` |  |
| `[weather]` | `refresh_minutes` | `30` | Refresh interval in minutes. |
| `[calendar]` | `refresh_minutes` | `15` (commented example) |  |
| `[calendar]` | `days_ahead` | `7` (commented example) |  |
| `[calendar]` | `show_in_bar` | `false` (commented example) |  |
| `[popup_timeout]` | `calendar` | `0` (commented example) |  |
| `[popup_timeout]` | `volume` | `2` (commented example) |  |

<details><summary>The annotated example file (weather.example.toml)</summary>

```toml
# NIRUBAR's own settings: weather, calendar options and panel timeouts.
# Location: ~/.config/nirubar/config.toml (or $XDG_CONFIG_HOME/nirubar/).
# Add "weather" to [bar] modules in the shared niruwm config to show it.

[weather]
location = "Stockholm"
latitude = 59.33
longitude = 18.07
# Refresh interval in minutes. 30 is the default; stale data stays visible.
refresh_minutes = 30

# Calendar events in the clock popup. The feeds and their secret URLs live in
# ~/.config/nirubar/calendars.toml (see calendars.example.toml); these are
# the non-secret options, shown with their defaults.
# [calendar]
# refresh_minutes = 15   # 5 to 1440
# days_ahead = 7         # agenda: today and the next N days (0 to 31)
# show_in_bar = false    # next event within 12 h before the clock

# Per-panel timeouts in seconds, by [bar] modules name ("calendar" is the
# clock's panel, "tray" tray menus, "overflow" the +N list). 0 keeps a panel
# open until dismissed. Without an entry, reading panels (clock, weather,
# tasks, pulse, notifications) stay open and the rest use
# [bar] popup_timeout_seconds from the shared niruwm config.
# [popup_timeout]
# calendar = 0
# volume = 2
```

</details>

### ~/.config/nirulauncher/config.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `width` | `640` | Window width in pixels. |
| `(top level)` | `max_rows` | `12` | Maximum visible result rows. |
| `(top level)` | `row_height` | `26` | One result row, in pixels. |
| `(top level)` | `padding` | `12` | Inner padding, in pixels. |
| `(top level)` | `font_size` | `15.0` | Font size. |
| `(top level)` | `font_path` | `"/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"` (commented example) |  |
| `(top level)` | `terminal` | `["kitty"]` | Applications with Terminal=true are started through this argv array. |
| `(top level)` | `browser` | `["brave"]` (commented example) | Leave empty to use NIRUWM's browser from ~/.config/niruwm/config.toml, then $BROWSER, then xdg-open (the desktop's default browser). |
| `[search.sources]` | `id` | `"searx"` (commented example) |  |
| `[search.sources]` | `label` | `"SearXNG (home)"` (commented example) |  |
| `[search.sources]` | `url` | `"https://searx.example/search?q={query}"` (commented example) |  |
| `[search.sources]` | `alias` | `"sx"` (commented example) |  |
| `[search.sources]` | `id` | `"google"` (commented example) |  |
| `[search.sources]` | `label` | `"Google (no tracking)"` (commented example) |  |
| `[search.sources]` | `url` | `"https://www.google.com/search?q={query}&pws=0"` (commented example) |  |
| `[search.sources]` | `id` | `"grok"` (commented example) |  |
| `[search.sources]` | `enabled` | `false` (commented example) |  |
| `[search]` | `default` | `"duckduckgo"` (commented example) |  |
| `[search]` | `order` | `["duckduckgo", "github", "archwiki", "wikipedia"]` (commented example) |  |
| `[search]` | `aliases` | `{ gh = "github", aw = "archwiki", yt = "youtube" }` (commented example) |  |
| `[search]` | `favorites` | `["firefox.desktop", "Lock screen"]` (commented example) | Desktop-file IDs or action names pinned above search rank. |
| `[search]` | `rank_by_usage` | `true` (commented example) | Order equal search matches by how often and how recently they were launched (local history in ~/.local/state/nirulauncher/usage.tsv), and... |
| `[hints]` | `style` | `"letters"` (commented example) |  |
| `[note]` | `file` | `"~/Notes/inbox.md"` (commented example) |  |
| `[files]` | `enabled` | `true` (commented example) |  |
| `[files]` | `roots` | `["~"]` (commented example) |  |
| `[files]` | `backend` | `"auto"` (commented example) |  |
| `[files]` | `max_results` | `50` (commented example) |  |
| `[files]` | `show_hidden` | `false` (commented example) |  |
| `[files]` | `locate_db` | `"~/.cache/files.db"` (commented example) | A plocate/locate database to search instead of the system one (-d), e.g. |
| `[files]` | `exclude` | `[".cache", ".local/share/Trash", ".git", "node_modules", ...` (commented example) | exclude replaces this built-in list: names anywhere, or paths below a root when they contain a slash; * and ? match like a shell glob. |
| `[panel]` | `modules` | `["apps", "today", "system", "updates", "media", "clipboard",` (commented example) |  |
| `[panel]` | `app_rows` | `2` (commented example) | "notifications", "computers", "toggles", "power", "keys"] |
| `[panel]` | `search` | `["apps", "windows", "keys", "settings", "commands", "comp...` (commented example) |  |
| `[panel.computers]` | `hosts` | `["othala", "niruxwork", "nirumac"]` (commented example) |  |
| `[panel.computers]` | `hide` | `["homeassistant"]` (commented example) |  |
| `[panel.computers]` | `rows` | `2` (commented example) |  |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# NIRULAUNCHER settings.
# Location: ~/.config/nirulauncher/config.toml (or $XDG_CONFIG_HOME/nirulauncher/)
#
# Colours come from the suite theme selected in ~/.config/niruwm/config.toml.
# A user theme file in ~/.config/niruwm/themes/NAME.toml takes precedence.

# Window width in pixels. Clamped to the selected monitor.
width = 640
# Maximum visible result rows. The window grows with fewer results.
max_rows = 12
# One result row, in pixels.
row_height = 26
# Inner padding, in pixels.
padding = 12
# Font size. Use font_path for a specific font file.
font_size = 15.0
# font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"

# Applications with Terminal=true are started through this argv array.
terminal = ["kitty"]

# How a web search opens: the program, then the address.
# Leave empty to use NIRUWM's `browser` from ~/.config/niruwm/config.toml,
# then $BROWSER, then xdg-open (the desktop's default browser).
# browser = ["brave"]

# Web search engines, shown by Super+S. Every enabled engine is listed before
# anything is typed, and the first character already searches. Seventeen are
# built in and need no configuration:
# duckduckgo, brave, google, wikipedia, wikipedia-sv, youtube, github,
# archwiki, crates, docsrs, chatgpt, gemini, grok, copilot, discogs,
# musicbrainz, metal-archives. `nirulauncher --list-search` prints their ids,
# labels, templates and hosts.
#
# Add or override an engine with a `[[search.sources]]` entry. An id that
# matches a built-in replaces it in place; a new id is appended. `{query}` is
# replaced by the percent-encoded text (`{}` works too; a template with
# neither gets `?q=` appended). Only http(s) addresses are opened, so a typo
# cannot start a local program. `alias` selects the engine with
# "alias phrase" in the search field.
#
# [[search.sources]]
# id = "searx"
# label = "SearXNG (home)"
# url = "https://searx.example/search?q={query}"
# alias = "sx"
#
# [[search.sources]]
# id = "google"
# label = "Google (no tracking)"
# url = "https://www.google.com/search?q={query}&pws=0"
#
# To leave an engine out, turn it off by id:
#
# [[search.sources]]
# id = "grok"
# enabled = false

# Search preferences. `order` lists the ids shown first; the rest keep their
# built-in order. `default` is selected when the field is empty. `aliases`
# overrides a built-in alias without redefining the engine.
#
# [search]
# default = "duckduckgo"
# order = ["duckduckgo", "github", "archwiki", "wikipedia"]
# aliases = { gh = "github", aw = "archwiki", yt = "youtube" }

# A typed http:// or https:// address is offered as "Open address" above the
# engine rows. Enter on an empty field keeps the launcher open.

# Desktop-file IDs or action names pinned above search rank.
# favorites = ["firefox.desktop", "Lock screen"]

# Order equal search matches by how often and how recently they were launched
# (local history in ~/.local/state/nirulauncher/usage.tsv), and show up to five
# recent rows after the favourites when the field is empty. A better text
# match always wins over frequent use.
# rank_by_usage = true

# File search: `--files`, "Find files" in NIRU Actions, or `/ name` in the
# unified view. Every key is optional. Results come from plocate/locate when
# its database covers the roots, else fd/fdfind, else a bounded built-in walk
# (backend = "auto"); "plocate", "locate", "fd" and "builtin" choose one.
# Recently used files (~/.local/share/recently-used.xbel) come first.
#
# Window jump (Ctrl+Alt+W, nirulauncher --hints): "letters" or "numbers".
# [hints]
# style = "letters"

# Quick note (Super+Shift+N, nirulauncher --note): the inbox file.
# [note]
# file = "~/Notes/inbox.md"

# [files]
# enabled = true
# roots = ["~"]
# backend = "auto"
# max_results = 50
# show_hidden = false
# A plocate/locate database to search instead of the system one (-d), e.g.
# one built without root: updatedb.plocate -o ~/.cache/files.db -U ~ -l no
# locate_db = "~/.cache/files.db"
# `exclude` replaces this built-in list: names anywhere, or paths below a
# root when they contain a slash; `*` and `?` match like a shell glob.
# exclude = [".cache", ".local/share/Trash", ".git", "node_modules", "target",
#            "__pycache__", ".venv", ".mypy_cache", ".pytest_cache", ".tox",
#            ".gradle", ".npm", ".cargo", ".rustup"]

# NIRUPANEL (Super+Space, nirulauncher --panel): its modules, in order, out
# of apps, today, system, updates, media, clipboard, notifications,
# computers, toggles, power and keys, and the rows of apps (1 to 4).
# `clipboard` shows the newest NIRUCLIPBOARD entries (a click copies one
# back), `notifications` what NIRUNOTIFY showed since it started,
# `computers` your Tailscale computers (only when `tailscale` is installed);
# `keys` lets the search find NIRUWM's key bindings. A list without a module
# leaves it out. `search` is what the search field finds, shown in groups
# where the cards and computers are: apps, windows (open windows), keys,
# settings (every NIRUSETTINGS setting and the launcher's settings and
# actions), commands (the `nirux` and `niructl` commands of the manual),
# computers, clipboard (NIRUCLIPBOARD's history), notifications
# (NIRUNOTIFY's history), manual (topics of the NIRUX manual) and files (the
# [files] search, from two letters on); [] finds apps only. A list you wrote
# keeps exactly its groups.
# [panel]
# modules = ["apps", "today", "system", "updates", "media", "clipboard",
#            "notifications", "computers", "toggles", "power", "keys"]
# app_rows = 2
# search = ["apps", "windows", "keys", "settings", "commands", "computers",
#           "clipboard", "notifications", "manual", "files"]
#
# The computers module. Without `hosts` it shows this computer and the
# peers of the same Tailscale user (online first); `hosts` picks names and
# their order (the MagicDNS name or the host name), `hide` leaves names out,
# `rows` is how many rows of computers there are (1 to 4).
# [panel.computers]
# hosts = ["othala", "niruxwork", "nirumac"]
# hide = ["homeassistant"]
# rows = 2
```

</details>

### ~/.config/nirunotify/config.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `width` | `360` | Width of each notification surface, in pixels. |
| `(top level)` | `margin` | `12` | Gap from the screen edge and between stacked notifications. |
| `(top level)` | `max_visible` | `5` | Maximum visible notifications. |
| `(top level)` | `default_timeout_ms` | `6000` | Server-side default when a client sends -1. |
| `(top level)` | `max_timeout_ms` | `60000` | Upper bound for any timeout, including a client's persistent 0. |
| `(top level)` | `critical_timeout_ms` | `30000` | Urgent notifications use this timeout; they may also bypass DND if enabled. |
| `(top level)` | `critical_ignore_dnd` | `false` |  |
| `(top level)` | `dnd_allow` | `["Calendar", "nirureminder", "NIRU Reminder", "Reminders"]` | nirunotify --dnd meeting (the meeting work mode): only calls, reminders, urgent notifications and these apps pop up. |
| `(top level)` | `away_summary` | `true` | After a lock of at least this long, what came meanwhile is one "While you were away" card (urgent ones still show on their own). |
| `(top level)` | `away_after_minutes` | `10` |  |
| `(top level)` | `monitor` | `""` | Which screen notifications and the volume/brightness OSD use, chosen again for every one: empty or "focused" = the NIRUWM focused screen;... |
| `(top level)` | `font_path` | `"/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"` (commented example) |  |
| `(top level)` | `font_size` | `14.0` |  |
| `(top level)` | `position` | `"top-right"` | top-right, top-left, bottom-right or bottom-left. |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# NIRUNOTIFY settings.
# Location: ~/.config/nirunotify/config.toml (or $XDG_CONFIG_HOME/nirunotify/)
#
# Colours follow the active NIRUWM theme (`theme` in niruwm/config.toml) and
# update live after `niructl theme` or `niructl reload`. Font, margin and
# spacing come from niruwm/appearance.toml unless set explicitly below.

# Width of each notification surface, in pixels.
width = 360
# Gap from the screen edge and between stacked notifications.
margin = 12
# Maximum visible notifications. Older ones stay in memory history.
max_visible = 5
# Server-side default when a client sends -1.
default_timeout_ms = 6000
# Upper bound for any timeout, including a client's persistent 0.
max_timeout_ms = 60000
# Urgent notifications use this timeout; they may also bypass DND if enabled.
critical_timeout_ms = 30000
critical_ignore_dnd = false
# `nirunotify --dnd meeting` (the meeting work mode): only calls, reminders,
# urgent notifications and these apps pop up. App names as the sender gives
# them (case does not matter); [] = calls and reminders only. Calls are
# recognised by the freedesktop `call` category, the `x-nirux-call` hint or
# text such as "Incoming call". While the screen is presented or shared,
# nothing pops up at any DND level. Read at start (restart NIRUNOTIFY).
dnd_allow = ["Calendar", "nirureminder", "NIRU Reminder", "Reminders"]
# After a lock of at least this long, what came meanwhile is one
# "While you were away" card (urgent ones still show on their own).
away_summary = true
away_after_minutes = 10
# Which screen notifications and the volume/brightness OSD use, chosen again
# for every one: empty or "focused" = the NIRUWM focused screen; "pointer" =
# the screen under the pointer; "primary" = RandR primary; or an output name.
monitor = ""
# font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
font_size = 14.0
# top-right, top-left, bottom-right or bottom-left.
position = "top-right"
```

</details>

### ~/.config/nirufetch/config.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `logo` | `"distro"` | The mark beside the summary: "distro" (Debian, Arch, Void, Ubuntu, Fedora, Tux for others), "nirux" (the NIRUX rune) or "off". |
| `(top level)` | `logo_colors` | `"theme"` | Colours of the mark: "theme" (the theme accent, details in muted) or "distro" (the distribution's own colours). |
| `(top level)` | `palette` | `true` | A strip of the terminal's eight colours (normal over bright) under the summary. |
| `(top level)` | `fields` | `["os", "host", "nirux", "kernel", "uptime", "shell", "wm"...` (commented example) | Names: os host nirux kernel uptime init shell wm terminal cpu gpu memory swap disk display battery packages locale load extras theme |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# NIRUFETCH settings.
# Location: ~/.config/nirufetch/config.toml (or $XDG_CONFIG_HOME/nirufetch/)
# Every key is optional; colours always follow the active NIRUWM theme.

# The mark beside the summary: "distro" (Debian, Arch, Void, Ubuntu, Fedora,
# Tux for others), "nirux" (the NIRUX rune) or "off". It is shown only in a
# terminal wide enough for it (about 63 columns) and never in --compact.
# `--logo` and `--no-logo` override this for one run.
logo = "distro"

# Colours of the mark: "theme" (the theme accent, details in muted) or
# "distro" (the distribution's own colours).
logo_colors = "theme"

# A strip of the terminal's eight colours (normal over bright) under the
# summary. With the NIRUX terminal integration these are the theme's colours.
palette = true

# The rows of the default, --compact and --classic layouts, in this order.
# Without `fields` the default set is used; --full always shows everything.
# Names: os host nirux kernel uptime init shell wm terminal cpu gpu memory
# swap disk display battery packages locale load extras theme
# fields = ["os", "host", "nirux", "kernel", "uptime", "shell", "wm", "terminal", "cpu", "memory", "disk", "theme"]
```

</details>

### ~/.config/niruui/lock.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `font_path` | `"/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"` (commented example) | Sans Mono. |
| `(top level)` | `font_size` | `22.0` |  |
| `(top level)` | `layout` | `"haxxrain-calm"` | Without NIRUAUVI the needles rest. |
| `(top level)` | `visualizer` | `true` |  |
| `(top level)` | `visual` | `"auto"` | What the cava and ascii-cava layouts show where the spectrum is drawn (demo: "auto" means quotes in the scroller and the beat flash; attr... |
| `(top level)` | `spectrum_source` | `"auto"` | Where the spectrum comes from: "auto"     NIRUAUVI's shared service when niruauvi is installed (one capture for every visualiser, levelle... |
| `(top level)` | `spectrum_smoothing` | `"calm"` | How NIRUAUVI's spectrum moves (CAVA keeps its own smoothing): "calm"     small movements settle slowly, beats still rise at once (about 4... |
| `(top level)` | `quotes` | `["*"]` | Built-in: havamal-en, havamal-sv, stoic-en, stoic-sv. |
| `(top level)` | `prompt_echo` | `"count"` | How the prompt echoes the password: "count" shows one * per character (the default); "pulse" shows a fixed row of eight cells with one li... |
| `(top level)` | `show_hostname` | `false` | Show the machine's hostname under the clock. |
| `(top level)` | `show_afk` | `true` | The time away ("afk 12 min") under the password entry in the layouts with a prompt block (cava, minimal, terminal, runic, corner, ascii, ... |
| `(top level)` | `battery_saver` | `false` | On battery (NIRUWM's frugal mode) the lock looks as it does on the charger. |
| `(top level)` | `rune_font_path` | `"/usr/share/fonts/truetype/noto/NotoSansRunic-Regular.ttf"` (commented example) | Optional: use a specific runic font for the runic layout's ornament row (by default Nirufont Elderfuthark Carved, else Noto Sans Runic). |
| `(top level)` | `quote_runes` | `true` | The runic layout carves a Hávamál stanza (the havamal-* collections and ~/.config/niru/quotes.txt) in Nirufont Elderfuthark Carved over i... |
| `[pause_music]` | `enabled` | `true` |  |
| `[pause_music]` | `folder` | `"~/Music/SID"          (a whole HVSC is fine)` (commented example) | Searched recursively (directory entries only, at most 1.5 s, in the background). |
| `[pause_music]` | `folder` | `"~/.local/share/nirux/music"` |  |
| `[pause_music]` | `shuffle` | `true` | true (the default): a random first tune, then every tune once in a random order, never the same one twice in a row; a SID tune plays its ... |
| `[pause_music]` | `track_seconds` | `180` | DOCUMENTS directory) knows the length. |
| `[pause_music]` | `stop_on_display_off` | `true` |  |
| `[pause_music]` | `on` | `["manual"]` | Lock reasons that may play: manual (a key, the launcher, niructl lock in a terminal), idle (NIRUIDLE), suspend (lock before suspend), s... |
| `[board]` | `show_details` | `false` | false (the default): only times and generic words ("MEETING 14:00", "MUSIC PLAYING"), never a meeting's title or a track's name. |
| `[board]` | `flap_sound` | `false` | true: the flaps rattle quietly when a row changes (only while the display is on). |
| `[noir]` | `rain_sound` | `false` | Never SID. |
| `[afkclock]` | `style` | `"vfd"` | vfd (the default): cyan green, like a vacuum fluorescent display. |
| `[afkclock]` | `afk` | `true` | The time away under the clock, AFK HH:MM. |
| `[ready]` | `palette` | `"theme"` | theme (the default): the accent as the border, the theme's dark background and its text colour. |
| `[ready]` | `border` | `"wide"` | off, narrow or wide (the default). |
| `[ready]` | `crt` | `"subtle"` | off: sharp square pixels. |
| `[ready]` | `logo` | `true` | The NIRUX logo in block graphics at the top. |
| `[ready]` | `afk` | `true` | The time away the program prints under the time (AFK 00:42). |
| `[ready]` | `banner` | `""` | The first line, at most 38 characters; empty means **** NIRUX BASIC V0.15 **** with the installed NIRUX version. |
| `[ready]` | `real_figures` | `false` | true: this machine's memory and uptime instead of 64K RAM SYSTEM. |
| `[ascii]` | `scanlines` | `true` | ascii and ascii-cava: dark scanlines through a large banner. |
| `[hacker]` | `scanlines` | `true` | Every second screen line a little darker at 2x scale and more. |
| `[hacker]` | `boot` | `true` | The console boots ([ OK ] lines, handshake, progress bars) before its panes open; false opens them at once. |
| `[bbs]` | `dial` | `true` | The modem dials and the board comes in at line speed; false shows the board at once. |
| `[bbs]` | `redial` | `true` | Every 5 minutes the line drops (NO CARRIER) and the board is called again with a new message of the day; false stays connected. |
| `[jussi]` | `retune` | `true` | Every 5 minutes the radio tunes in again; false tunes once. |
| `[satie]` | `reload` | `true` | Every 5 minutes the picture loads again from tape; false loads once. |
| `[palette]` | `background` | `"000000"` |  |
| `[palette]` | `foreground` | `"e5e5e5"` |  |
| `[palette]` | `muted` | `"a8a8a8"` |  |
| `[palette]` | `border` | `"2a2a2d"` |  |
| `[palette]` | `focus` | `"5a5a60"` |  |
| `[palette]` | `warning` | `"d7b36a"` (commented example) | Failure feedback; defaults to the appearance contract's warning colour. |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# ~/.config/niruui/lock.toml; every setting is optional.
# The font: Nirufont Mono when installed, else JetBrains Mono, else DejaVu
# Sans Mono. A font_path you set wins (quotes then use it too).
# font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
font_size = 22.0

# ascii-cava | ascii | demo | attract | satie | jussi | bbs | hacker | hifi | board | noir | haxxrain | haxxrain-calm | afkclock | ready | cava | minimal | terminal | runic | corner
# ascii-cava ("NIRUX ascii"): the NIRUX banner typed out slowly
# on every screen like an old terminal, "A MINIMAL X11 DESKTOP" and a blinking
# cursor under it, in the theme's accent colour; the CAVA spectrum, as wide as
# the banner, while music plays; then the clock and the password prompt.
# ascii: the same without the spectrum.
# demo: a C64 demo on every screen: a chunky pixel NIRUX logo wobbling over
# raster bars and stars, and a sine scroller with the time, the tune and a
# quote along the bottom; the bars and logo flash on the beat while music
# plays. The clock and the prompt stay in the calm black middle.
# attract: an arcade cabinet in attract mode: NIRUX RAID, an original C64
# style shoot 'em up, plays itself in a framed 320x200 playfield (title,
# high scores, a game, GAME OVER, again); the tune shows as ARTIST - TITLE
# and explosions flash on the beat. The prompt stays on black below it.
# satie: a C64 tape loading screen of Erik Satie: his portrait loads cell
# by cell while loader stripes flicker in the border; NIRUX's Gymnopedie
# No. 1 (nirux-12-gymnopedie.ogg) is the pause music when installed.
# jussi: a 1950s radio broadcast, a tribute to Jussi Björling: a valve
# radio warms up, its needle sweeps the stations and settles on Stockholm
# while the green magic eye closes, and his portrait comes in line by line
# as a halftone print in the theme's colours above it; NIRUX's O helga
# natt (nirux-13-ohelganatt.ogg) is the pause music when installed.
# bbs: NIRUX BBS, a dial-up bulletin board: the modem dials and the board's
# ANSI screen arrives (Yggdrasil, the NIRUX logo, the system box, a quote as
# the message of the day, the tune), with a LOGIN:/PASSWORD: prompt; the
# pause music starts with a SID style modem handshake. [motion] reduced in
# ~/.config/niruwm/appearance.toml shows the board at once.
# hacker: the NIRUX intrusion console, a retro hacker's terminal: it boots
# (ICE, handshake, trace, hex dump, progress bars) and settles into panes
# (hex dump, a trace over a wire-frame globe of the nine realms, a packet
# sniffer, a dot-matrix clock, a quote, a signal that follows the music)
# with an ENTER PASSPHRASE: prompt, all in the theme's accent. [motion]
# reduced keeps it still.
# hifi: a 1970s hi-fi rack: two VU needles follow the left and right
# channel from NIRUAUVI with real meter ballistics, PEAK lamps light on loud
# peaks, and the cassette's reels turn while music plays; still in silence.
# Without NIRUAUVI the needles rest.
# board: a split-flap departure board: the date and clock, AWAY SINCE, NOW
# PLAYING, NEXT (your next meeting from NIRUBAR's calendars) and a quote;
# private by default, see [board] below.
# noir: a 1940s film noir room in black and white: rain on the window, the
# blinds' stripes, a passing car's lights, a quote typed on the wall; silent
# unless [noir] rain_sound = true.
# haxxrain: NIRUX haxxrain, binary rain (real ASCII bits of NIRUX, the
# tagline and the time away, AFK 17 MIN) in the theme's accent behind the
# chrome NIRUX logo, a band of plain text gliding by now and then, the
# prompt under the logo; no sound at all.
# haxxrain-calm (the default since NIRULOCK 0.50.0): haxxrain without the
# bands of text: the rain, the logo and the prompt with the clock; the other
# monitors show the clock under the logo; no sound at all. Frugal: what
# changes is put on the screen through MIT-SHM.
# afkclock: a big segment clock (HH:MM, about two thirds of the screen wide)
# in dim phosphor with scanlines and the unlit segments faintly showing, the
# colon blinking once a second, the time away under it (AFK 00:42), then the
# chrome NIRUX logo and the prompt; the other monitors show the clock under
# the logo. Style and time away in [afkclock] below. Near-zero CPU: only
# what changes is drawn. No sound at all.
# ready: an 8-bit home computer start screen: a wide border in the theme's
# accent, the NIRUX logo in block graphics, **** NIRUX BASIC V0.15 ****,
# READY., a small program that prints the time every second and the time
# away, and the password asked as a BASIC prompt (LOGIN, PASSWORD? with a
# blinking block cursor; a wrong one prints ?SYNTAX ERROR). Colours,
# border, CRT look and lines in [ready] below. Near-zero CPU. No sound.
# cava: a large clock above the spectrum or a quote.
layout = "haxxrain-calm"
visualizer = true
# What the cava and ascii-cava layouts show where the spectrum is drawn
# (demo: "auto" means quotes in the scroller and the beat flash; attract and
# satie: the beat flash only; jussi: the magic eye on the beat; bbs: the message of the day and the RD light;
# hacker: the message of the day and the analyser):
#   "auto"   the CAVA spectrum only while music or radio plays, otherwise a
#            quote from ~/.config/niru/quotes/ in cava, nothing in ascii-cava
#            (the default)
#   "music"  the spectrum while music plays, otherwise nothing
#   "cava"   the spectrum alone, as before 0.19 (CAVA runs whenever the display is on)
#   "quotes" quotes alone; CAVA never starts
#   "none"   neither (visualizer = false also means this)
visual = "auto"
# Where the spectrum comes from:
#   "auto"     NIRUAUVI's shared service when niruauvi is installed (one
#              capture for every visualiser, levelled bands, nothing at all
#              in silence), otherwise CAVA (the default)
#   "niruauvi" NIRUAUVI only (falls back to CAVA if the service cannot start)
#   "cava"     CAVA, as before 0.40
spectrum_source = "auto"
# How NIRUAUVI's spectrum moves (CAVA keeps its own smoothing):
#   "calm"     small movements settle slowly, beats still rise at once
#              (about 40 ms from sound to bar; the default)
#   "balanced" more of the music's detail, a little more restless
#   "direct"   the analysis almost as it is: least delay, most motion
spectrum_smoothing = "calm"
# Which quote collections (~/.config/niru/quotes/NAME.txt) to show, by name;
# "*" matches anything, "?" one character. One pattern or an array:
#   quotes = ["*"]                       every collection (the default)
#   quotes = "havamal-sv"                one collection
#   quotes = ["havamal-*", "stoic-en"]   several
# Built-in: havamal-en, havamal-sv, stoic-en, stoic-sv. See the README.
quotes = ["*"]

# How the prompt echoes the password: "count" shows one * per character (the
# default); "pulse" shows a fixed row of eight cells with one lit * that moves
# to a random cell on every key, so the length is never shown.
prompt_echo = "count"

# Show the machine's hostname under the clock. Off by default, so a locked
# screen in a shared place does not name the machine.
show_hostname = false

# The time away ("afk 12 min") under the password entry in the layouts with a
# prompt block (cava, minimal, terminal, runic, corner, ascii, ascii-cava, demo,
# attract, satie, jussi, hifi, board, noir). On by default; false leaves the
# row empty. afkclock has its own switch in [afkclock].
show_afk = true

# On battery (NIRUWM's frugal mode) the lock looks as it does on the charger.
# true shows a still scene on battery instead: an animated layout becomes
# minimal, without the spectrum or quotes, and with reduced motion.
battery_saver = false

# Optional: use a specific runic font for the runic layout's ornament row
# (by default Nirufont Elderfuthark Carved, else Noto Sans Runic). The runic
# layout omits its ornament if no rune font is available; it never draws
# missing-glyph boxes.
# rune_font_path = "/usr/share/fonts/truetype/noto/NotoSansRunic-Regular.ttf"

# The runic layout carves a Hávamál stanza (the havamal-* collections and
# ~/.config/niru/quotes.txt) in Nirufont Elderfuthark Carved over its Latin
# text, a new one every five minutes. Without that font the stanza shows as
# plain text. false: the old layout with only the ornamental rune row.
quote_runes = true

# Pause music while the screen is locked. On by default, but only for the
# lock reasons in `on` (see `nirulock --help`): by default only when you lock
# by hand, never on idle, suspend or a script's lock. Starts only when no
# other audio plays in the first seconds after locking; Esc, unlock, suspend
# and (by default) the display going off stop it for the rest of the lock.
[pause_music]
enabled = true
# Searched recursively (directory entries only, at most 1.5 s, in the
# background). The default is NIRUX's own music (eleven chiptunes and
# arrangements of Gymnopedie No. 1 and O helga natt, in Ogg Vorbis). The folder
# may hold .sid tunes (played by sidplayfp) and .ogg, .oga, .opus, .flac or
# .wav files (played by pw-play, ffplay or mpv, whichever is installed first),
# mixed; a tune without its player is skipped. For your own SID collection:
# folder = "~/Music/SID"          (a whole HVSC is fine)
folder = "~/.local/share/nirux/music"
# true (the default): a random first tune, then every tune once in a random
# order, never the same one twice in a row; a SID tune plays its default
# subtune. false: natural order (1-, 2-, 10-). Either way it loops.
shuffle = true
# Seconds per SID tune, unless the HVSC Songlengths.md5 in the folder (or its
# DOCUMENTS directory) knows the length. Audio files play to their end.
track_seconds = 180
stop_on_display_off = true
# Lock reasons that may play: manual (a key, the launcher, `niructl lock` in a
# terminal), idle (NIRUIDLE), suspend (lock before suspend), script
# (`niructl lock --silent`, SSH), session, and unspecified (an older caller
# that gives no reason). Leave it out for the default, ["manual"]. To play
# for automatic locks too: on = ["manual", "idle", "suspend"]
on = ["manual"]

# The board layout.
[board]
# false (the default): only times and generic words ("MEETING 14:00",
# "MUSIC PLAYING"), never a meeting's title or a track's name. true: the
# titles too.
show_details = false
# true: the flaps rattle quietly when a row changes (only while the display
# is on). Off by default.
flap_sound = false

# The noir layout.
[noir]
# true: a quiet rain loop while locked, in place of the pause music and
# under its rules ([pause_music] on, stops on unlock and with the display).
# Never SID. Off by default: the room is silent.
rain_sound = false

# The afkclock layout (NIRUSCREENSAVER's afkclock scene reads its own
# [afkclock] in screensaver.toml).
[afkclock]
# vfd (the default): cyan green, like a vacuum fluorescent display.
# amber: amber phosphor. flip: split-flap cards that turn over when the
# minute changes. accent: phosphor in the theme's accent colour.
style = "vfd"
# The time away under the clock, AFK HH:MM. false hides it.
afk = true

# The ready layout (NIRUSCREENSAVER's ready scene reads its own [ready] in
# screensaver.toml, or this one with follow_lock = true there).
[ready]
# theme (the default): the accent as the border, the theme's dark
# background and its text colour. classic: light blue on dark blue.
# amber, green: phosphor. mono: grey on black.
palette = "theme"
# off, narrow or wide (the default).
border = "wide"
# off: sharp square pixels. subtle (the default): a slight curvature and
# light scanlines. strong: more of both and darker corners.
crt = "subtle"
# The NIRUX logo in block graphics at the top.
logo = true
# The time away the program prints under the time (AFK 00:42).
afk = true
# The first line, at most 38 characters; empty means
# **** NIRUX BASIC V0.15 **** with the installed NIRUX version.
banner = ""
# true: this machine's memory and uptime instead of 64K RAM SYSTEM.
real_figures = false

# Switches of single layouts. Each is on by default, which is the layout's
# look as it always was.
[ascii]
# ascii and ascii-cava: dark scanlines through a large banner.
scanlines = true

[hacker]
# Every second screen line a little darker at 2x scale and more.
scanlines = true
# The console boots ([ OK ] lines, handshake, progress bars) before its
# panes open; false opens them at once.
boot = true

[bbs]
# The modem dials and the board comes in at line speed; false shows the
# board at once.
dial = true
# Every 5 minutes the line drops (NO CARRIER) and the board is called again
# with a new message of the day; false stays connected.
redial = true

[jussi]
# Every 5 minutes the radio tunes in again; false tunes once.
retune = true

[satie]
# Every 5 minutes the picture loads again from tape; false loads once.
reload = true

[palette]
background = "000000"
foreground = "e5e5e5"
muted = "a8a8a8"
border = "2a2a2d"
focus = "5a5a60"
# Failure feedback; defaults to the appearance contract's warning colour.
# warning = "d7b36a"
```

</details>

### ~/.config/niruui/screensaver.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `(top level)` | `scene` | `"haxxrain-calm"` | What is shown: "clock"     the clock with the spectrum or a quote (the layouts below) "photos"    a slide show from photos_folder, slow d... |
| `(top level)` | `shuffle` | `["clock", "photos", "dark"]` |  |
| `(top level)` | `photos_folder` | `"~/Pictures/Wallpapers/NIRU"` | PNG and JPEG pictures, two folder levels deep. |
| `(top level)` | `photos_seconds` | `20` |  |
| `(top level)` | `font_path` | `"/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"` (commented example) |  |
| `(top level)` | `font_size` | `22.0` |  |
| `(top level)` | `clock_size` | `88.0` |  |
| `(top level)` | `layout` | `"cava"` | minimal \| terminal \| runic \| corner \| cava cava uses the active NIRUX theme and visualises system audio through CAVA. |
| `(top level)` | `visualizer` | `true` |  |
| `(top level)` | `visual` | `"auto"` | What the cava layout shows where the spectrum is drawn: "auto"   the CAVA spectrum only while music or radio plays, otherwise a quote fro... |
| `(top level)` | `spectrum_source` | `"auto"` | Where the spectrum comes from: "auto"     NIRUAUVI's shared service when niruauvi is installed (one capture for every visualiser, levelle... |
| `(top level)` | `spectrum_smoothing` | `"calm"` | How NIRUAUVI's spectrum moves (CAVA keeps its own smoothing): "calm"     small movements settle slowly, beats still rise at once (about 4... |
| `(top level)` | `quotes` | `["*"]` | Built-in: havamal-en, havamal-sv, stoic-en, stoic-sv. |
| `(top level)` | `show_media` | `true` | Show "Artist – Title" of the playing MPRIS player under the spectrum (needs playerctl; followed only while the spectrum is live). |
| `(top level)` | `rune_font_path` | `"/usr/share/fonts/truetype/noto/NotoSansRunic-Regular.ttf"` (commented example) | Optional: use a specific runic font. |
| `(top level)` | `quote_runes` | `true` | The runic layout carves a Hávamál stanza (the havamal-* collections and ~/.config/niru/quotes.txt) in Nirufont Elderfuthark Carved over i... |
| `(top level)` | `idle_minutes` | `10` |  |
| `(top level)` | `lock_after_minutes` | `5` |  |
| `(top level)` | `dpms_off_minutes` | `0` |  |
| `(top level)` | `show_away_after_seconds` | `60` |  |
| `(top level)` | `dismiss_on_motion` | `false` | A key or click always dismisses the screen. |
| `(top level)` | `reduced_motion` | `false` | The screen fades in from black over 300 ms; true shows it at once, stops the photo drift and crossfade, and moves the dark line once a mi... |
| `(top level)` | `show_hostname` | `false` | Show the machine's hostname under the clock. |
| `(top level)` | `battery_saver` | `false` | On battery (NIRUWM's frugal mode) the chosen scene runs as on the charger. |
| `(top level)` | `follow_lock` | `false` | Show the lock's look: when NIRULOCK's layout (lock.toml) has a matching scene (ascii-cava and ascii: ascii, demo: c64, hifi, board, noir,... |
| `[afkclock]` | `style` | `"vfd"` | vfd (the default): cyan green, like a vacuum fluorescent display. |
| `[afkclock]` | `afk` | `true` | The time away under the clock, AFK HH:MM. |
| `[ready]` | `palette` | `"theme"` | theme (the default), classic (light blue on dark blue), amber, green, mono. |
| `[ready]` | `border` | `"wide"` | off, narrow or wide (the default). |
| `[ready]` | `crt` | `"subtle"` | off (sharp pixels), subtle (the default: slight curvature, light scanlines) or strong. |
| `[ready]` | `logo` | `true` | The NIRUX logo in block graphics at the top. |
| `[ready]` | `afk` | `true` | The time away the program prints. |
| `[ready]` | `banner` | `""` | The first line, at most 38 characters; empty: **** NIRUX BASIC V0.15 ****. |
| `[ready]` | `real_figures` | `false` | true: this machine's memory and uptime instead of 64K RAM SYSTEM. |
| `[palette]` | `background` | `"000000"` |  |
| `[palette]` | `foreground` | `"e5e5e5"` |  |
| `[palette]` | `muted` | `"a8a8a8"` |  |
| `[palette]` | `border` | `"2a2a2d"` |  |
| `[palette]` | `focus` | `"5a5a60"` |  |

<details><summary>The annotated example file (config.example.toml)</summary>

```toml
# ~/.config/niruui/screensaver.toml; every setting is optional.
# Change it here or with `niruscreensaver --set KEY VALUE` (comments are
# kept), or in the launcher: NIRUX Settings > Screensaver.

# What is shown:
#   "clock"     the clock with the spectrum or a quote (the layouts below)
#   "photos"    a slide show from photos_folder, slow drift and crossfade,
#               with a small clock; without pictures the clock is shown
#   "dark"      black, only "NIRUX - A MINIMAL X11 DESKTOP" gliding across
#               each screen
#   "dark-sid"  as dark, with the NIRUX music while nothing else plays: the
#               folder from NIRULOCK's [pause_music] (lock.toml), default
#               ~/.local/share/nirux/music (NIRUX's own chiptunes); .sid
#               tunes and .ogg/.opus/.flac/.wav files, shuffled like the
#               lock's (shuffle = false there plays them in natural order)
#   "ascii"     "NIRUX ascii": a large NIRUX banner in ASCII with "A MINIMAL
#               X11 DESKTOP" under it, centred on every screen in the
#               theme's accent colour, typed out behind a blinking cursor,
#               erased and typed again every minute after a short pause
#   "ascii-sid" as ascii, with the music like dark-sid
#   "demo"      a realtime demoscene demo by NIRUDEMO on each screen,
#               silent; dark where nirudemo is missing or fails
#   "c64"       NIRUX as a Commodore 64 demo on each screen, silent: BASIC
#               boot, then a bouncing logo with raster bars and a DYCP
#               scroller, a dot sphere with Lissajous balls and runes, and
#               Yggdrasil before a plasma; C64 colours picked by the theme
#   "c64-sid"   as c64, with the music like dark-sid, effects on the beat
#   "hifi"      a 1970s hi-fi rack: VU needles follow the left and right
#               channel from NIRUAUVI, the cassette's reels turn while music
#               plays; still in silence; silent itself
#   "board"     a split-flap departure board: date, clock, now playing, the
#               next meeting and a quote; titles only with NIRULOCK's
#               [board] show_details = true (lock.toml); silent
#   "noir"      a 1940s film noir room in black and white: rain on the
#               window, the blinds' stripes, a quote typed on the wall; silent
#   "haxxrain"  NIRUX haxxrain: binary rain (real ASCII bits) behind the
#               chrome NIRUX logo, a band of plain text gliding by now and
#               then; the logo moves every 150 seconds; silent
#   "haxxrain-calm"  haxxrain without the bands of text: the rain, the logo
#               and the clock under it, moving every 150 seconds; silent
#               (the default since NIRUSCREENSAVER 0.33.0)
#   "afkclock"  NIRUX afkclock: a big segment clock in dim phosphor
#               (scanlines, faint unlit segments, a blinking colon), the
#               time away under it (AFK 00:42) and the NIRUX logo above;
#               style and time away in [afkclock] below; silent, and it
#               draws only what changes
#   "ready"     NIRUX ready: an 8-bit home computer start screen (a border,
#               the NIRUX logo in block graphics, BASIC's banner and
#               READY.) that types LIST and RUN once a minute: the time,
#               the time away and the day's quote; [ready] below; silent
#   "shuffle"   one of the scenes in `shuffle`, a new pick every time
scene = "haxxrain-calm"
shuffle = ["clock", "photos", "dark"]
# PNG and JPEG pictures, two folder levels deep. A -4k file wins over the
# same -8k file (the NIRUX wallpaper sets).
photos_folder = "~/Pictures/Wallpapers/NIRU"
photos_seconds = 20

# font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
font_size = 22.0
clock_size = 88.0

# minimal | terminal | runic | corner | cava
# cava uses the active NIRUX theme and visualises system audio through CAVA.
layout = "cava"
visualizer = true
# What the cava layout shows where the spectrum is drawn:
#   "auto"   the CAVA spectrum only while music or radio plays, otherwise a
#            quote from ~/.config/niru/quotes/ (the default)
#   "cava"   the spectrum alone, as before 0.19 (CAVA runs whenever the display is on)
#   "quotes" quotes alone; CAVA never starts
#   "music"  the spectrum while music plays, otherwise nothing
#   "none"   neither (visualizer = false also means this)
visual = "auto"
# Where the spectrum comes from:
#   "auto"     NIRUAUVI's shared service when niruauvi is installed (one
#              capture for every visualiser, levelled bands, nothing at all
#              in silence), otherwise CAVA (the default)
#   "niruauvi" NIRUAUVI only (falls back to CAVA if the service cannot start)
#   "cava"     CAVA, as before 0.23
spectrum_source = "auto"
# How NIRUAUVI's spectrum moves (CAVA keeps its own smoothing):
#   "calm"     small movements settle slowly, beats still rise at once
#              (about 40 ms from sound to bar; the default)
#   "balanced" more of the music's detail, a little more restless
#   "direct"   the analysis almost as it is: least delay, most motion
spectrum_smoothing = "calm"
# Which quote collections (~/.config/niru/quotes/NAME.txt) to show, by name;
# "*" matches anything, "?" one character. One pattern or an array:
#   quotes = ["*"]                       every collection (the default)
#   quotes = "havamal-sv"                one collection
#   quotes = ["havamal-*", "stoic-en"]   several
# Built-in: havamal-en, havamal-sv, stoic-en, stoic-sv. See the README.
quotes = ["*"]
# Show "Artist – Title" of the playing MPRIS player under the spectrum
# (needs playerctl; followed only while the spectrum is live).
show_media = true

# Optional: use a specific runic font. Missing rune fonts simply omit the
# ornament; the saver never draws missing-glyph boxes.
# rune_font_path = "/usr/share/fonts/truetype/noto/NotoSansRunic-Regular.ttf"

# The runic layout carves a Hávamál stanza (the havamal-* collections and
# ~/.config/niru/quotes.txt) in Nirufont Elderfuthark Carved over its Latin
# text, a new one every five minutes. Without that font the stanza shows as
# plain text. false: the old layout with only the ornamental rune row.
quote_runes = true

idle_minutes = 10
lock_after_minutes = 5
dpms_off_minutes = 0
show_away_after_seconds = 60

# A key or click always dismisses the screen. Pointer motion does not, so a
# bumped desk does not wake it; set this to dismiss after the pointer has
# moved more than 24 px since the screen appeared.
dismiss_on_motion = false

# The screen fades in from black over 300 ms; true shows it at once, stops
# the photo drift and crossfade, and moves the dark line once a minute.
reduced_motion = false

# Show the machine's hostname under the clock. Off by default, so a screen in
# a shared place does not name the machine.
show_hostname = false

# On battery (NIRUWM's frugal mode) the chosen scene runs as on the charger.
# true shows the still dark scene on battery instead, without music.
battery_saver = false

# Show the lock's look: when NIRULOCK's layout (lock.toml) has a matching scene
# (ascii-cava and ascii: ascii, demo: c64, hifi, board, noir, haxxrain,
# haxxrain-calm, afkclock, ready), the saver shows that scene with the lock's
# own settings for it ([afkclock] or [ready] from lock.toml), so they look
# the same. Otherwise the scene above. Off by default.
follow_lock = false

# The afkclock scene.
[afkclock]
# vfd (the default): cyan green, like a vacuum fluorescent display.
# amber: amber phosphor. flip: split-flap cards that turn over when the
# minute changes. accent: phosphor in the theme's accent colour.
style = "vfd"
# The time away under the clock, AFK HH:MM. false hides it.
afk = true

# The ready scene (the same keys as NIRULOCK's [ready]).
[ready]
# theme (the default), classic (light blue on dark blue), amber, green, mono.
palette = "theme"
# off, narrow or wide (the default).
border = "wide"
# off (sharp pixels), subtle (the default: slight curvature, light
# scanlines) or strong.
crt = "subtle"
# The NIRUX logo in block graphics at the top.
logo = true
# The time away the program prints.
afk = true
# The first line, at most 38 characters; empty: **** NIRUX BASIC V0.15 ****.
banner = ""
# true: this machine's memory and uptime instead of 64K RAM SYSTEM.
real_figures = false

[palette]
background = "000000"
foreground = "e5e5e5"
muted = "a8a8a8"
border = "2a2a2d"
focus = "5a5a60"
```

</details>

### ~/.config/nirushare/webhooks.toml

| Section | Key | Example value | Meaning |
|---|---|---|---|
| `[webhook.friends]` | `url` | `"https://discord.com/api/webhooks/000000000000000000/repl...` |  |
| `[webhook.work-log]` | `url` | `"https://discord.com/api/webhooks/000000000000000000/repl...` |  |
| `[webhook.work-log]` | `username` | `"Niru"` |  |
| `[webhook.work-log]` | `avatar_url` | `"https://example.com/avatar.png"` |  |
| `[webhook.work-log]` | `embeds` | `false` |  |
| `[webhook.work-log]` | `max_file_mb` | `10` |  |

<details><summary>The annotated example file (webhooks.example.toml)</summary>

```toml
# NIRUSHARE Discord webhooks: ~/.config/nirushare/webhooks.toml
#
# There are no webhooks until you add them here. Keep this file private:
#     chmod 600 ~/.config/nirushare/webhooks.toml
# A webhook URL works like a password: anyone who has it can post to the
# channel. NIRUSHARE never prints, logs or queues the URL; everything else
# refers to a webhook by its name (send --to discord:NAME).
#
# Create a webhook in Discord: Server Settings -> Integrations -> Webhooks ->
# New Webhook -> Copy Webhook URL.
#
# The URLs below are placeholders and do not work.

[webhook.friends]
url = "https://discord.com/api/webhooks/000000000000000000/replace-with-the-token-from-discord"

[webhook.work-log]
url = "https://discord.com/api/webhooks/000000000000000000/replace-with-the-token-from-discord"
username = "Niru"                            # optional: the name shown on the message
avatar_url = "https://example.com/avatar.png"  # optional: the picture shown on the message
embeds = false                               # optional: no link previews (default true)
max_file_mb = 10                             # optional: the server's upload limit (default 10)

# A forum or thread: add ?thread_id=<id> to the URL.
```

</details>

<!-- end generated: config -->

## See also

- [Key bindings](15-key-bindings.md)
- [Command reference](16-commands.md)
- [Troubleshooting](13-troubleshooting.md)
