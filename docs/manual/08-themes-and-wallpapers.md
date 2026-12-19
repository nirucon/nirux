# Themes and wallpapers

This chapter covers the NIRU themes, theme packs, NIRU Theme Selector, the `niructl theme` commands, `appearance.toml`, the terminal colours, the colours of programs outside the suite (GTK, Qt, Helium, btop), and wallpapers: NIRU Wallpaper, `niructl wallpaper`, the optional wallpaper downloads and the login screen picture.

## How themes work

One theme is active at a time, and it is followed everywhere: NIRUWM's borders, NIRUBAR, NIRU Launcher, NIRUNOTIFY, NIRULOCK, NIRUSCREENSAVER, NIRUSHOT, NIRUFM and its icons, the toolkit apps that choose *Follow NIRUX*, the kitty and fish colours, GTK, Qt, Helium and btop (see [Programs outside the suite](#programs-outside-the-suite)) and, unless you chose your own picture, the wallpaper and the login screen.

- The active theme is the `theme` key at the top of `~/.config/niruwm/config.toml`.
- Built-in themes are compiled into NIRUWM, so they always work.
- User themes, from a theme pack or imported by you, are files in `~/.config/niruwm/themes/NAME.toml`. A user file with the same name as a built-in theme replaces that theme.

## The built-in themes

| Theme id | Name |
|---|---|
| `niru-noir` | Niru Noir (the default) |
| `niru-nord` | Niru Nord |
| `niru-satie` | Niru Satie |
| `niru-carl-larsson` | Niru Carl Larsson |
| `niru-forest-vigil` | Niru Forest Vigil |
| `niru-blood-of-urdr` | Niru Blood of Urdr |
| `niru-root-and-stone` | Niru Root and Stone |
| `niru-blue-horizon` | Niru Blue Horizon |
| `niru-the-norns` | Niru The Norns |
| `niru-winter-nights` | Niru Winter Nights |

NIRUX ships the Noir wallpaper. The other nine themes' wallpapers are an optional download (see [Download the optional wallpapers](#download-the-optional-wallpapers)); without it a theme paints its background colour instead.

## Change the theme

With the mouse: open **NIRU Theme Selector** from NIRU Launcher (`Super+P`, or the unified launcher `Super+Shift+P`), or run `niruthemeselector`.

From a terminal:

```sh
niructl themes                 # every theme: id, name, origin; * marks the active one
niructl theme niru-nord        # switch theme
```

`niructl themes` also says when a theme is hidden, has no wallpaper installed, or is invalid (with the reason). A theme change reaches the running bar, launcher and other components without a reload, and runs the terminal hook (see [Terminal colours](#terminal-colours)).

`niructl theme NAME` also repairs a `config.toml` that lacks sections: missing sections are restored from the example, the previous file is kept as `config.toml.bak`, and a file that is not valid TOML is refused instead of overwritten. This part works without a running session, for example over ssh.

## NIRU Theme Selector

NIRU Theme Selector shows every theme as a small desktop preview with its wallpaper, bar, window frame and palette. Choosing a card only changes the preview; **Apply** switches the theme through `niructl`. For 15 seconds after an apply, **Undo** puts the previous theme back. NIRU Theme Selector is beta.

| Keys | Action |
|---|---|
| Typing | Filter the grid by name or id (`?` and `/` type too while the grid has the focus) |
| `Esc` | Clear the filter; with no filter, close the window |
| `Tab` / `Shift+Tab` | Move between cards, actions and filter chips |
| Arrows, `PageUp` / `PageDown`, `Home` / `End` | Choose a theme (only the preview changes) |
| `Enter` or double-click | Apply the selected theme |
| `Space` | Press the focused control |
| `Ctrl+Z` | Undo the last apply (within 15 s) |
| `Alt+A` / `Alt+I` / `Alt+H` / `Alt+D` | Apply / import / hide or show / remove |
| `Alt+V` | Show the hidden themes |
| `Alt+R` | Reload the list |
| `Alt+S` | Theme pictures: Art or NIRUX Signature (also the label in the key row) |
| `Ctrl+Q` / `Ctrl+W` / `Alt+Q` | Close |
| `F1` (and `?` away from the grid) | Show the keys |
| `Ctrl+F` (and `/` away from the grid) | Back to the grid and its filter |

The filter chips are **All**, **Built-in**, **User** and **Hidden**. In the import form, `Ctrl+V` pastes, `Ctrl+B` opens **Browse...** (starting in `~/Downloads`), `Ctrl+R` toggles replacing a user theme with the same id, and `Enter` imports.

```sh
niruthemeselector status       # active theme and catalogue
niruthemeselector list         # available themes
```

## Install a theme pack

Theme packs are separate repositories named `nirux-theme-*`, for example the Carl Larsson and Erik Satie colour variants, Evert Taube, Piaf Noir and the two Hackerman themes. The list is in the [NIRUX README](https://github.com/nirucon/nirux#readme).

1. Clone the pack and run its installer:

   ```sh
   git clone https://github.com/nirucon/nirux-theme-evert-taube
   cd nirux-theme-evert-taube
   ./install.sh
   ```

2. Select it in NIRU Theme Selector (it is listed under **User**), or with `niructl theme ID`; `niructl themes` shows the id.

## Import, remove, hide and show themes

```sh
niructl theme-import ~/mytheme.toml                       # id from the file name
niructl theme-import ~/mytheme.toml --id my-theme --wallpaper ~/wall.png
niructl theme-import ~/mytheme.toml --id my-theme --replace
niructl theme-remove my-theme      # user themes only
niructl theme-hide niru-satie      # hide a built-in theme from the lists
niructl theme-show niru-satie
niructl theme-catalog              # every theme as JSON (for scripts and GUIs)
```

- The id may use letters, digits, `-` and `_`. It cannot be a built-in id unless you replace an existing user override.
- `--wallpaper` takes a PNG only. It is copied to the theme wallpaper folder as `nirux-wallpaper-ID-4k.png` (a leading `niru-` is dropped from the id).
- Built-in themes cannot be removed, only hidden. The active theme cannot be removed or hidden until you apply another one.
- The hidden list is kept in `~/.config/niruwm/theme-preferences.toml`.
- Imported theme files are data and are never executed.

### The theme file format

```toml
# ~/.config/niruwm/themes/my-theme.toml
name = "My Theme"
background = "2e3440"
foreground = "eceff4"
muted = "9aa5b1"
border = "3b4252"
focus = "88c0d0"
# urgent = "ebcb8b"   # optional: the attention colour for urgent windows
```

Colours are six hex digits without `#`. Every key except `urgent` is required. A theme without `urgent` gets the attention colour from `appearance.toml`, or one derived from its background.

## Fine-tune with appearance.toml

`~/.config/niruwm/appearance.toml` is an optional file of semantic values that every component reads: colour overrides, font, spacing, focus width and reduced motion. Start from [appearance.example.toml](https://github.com/nirucon/nirux/blob/main/appearance.example.toml).

```toml
schema = 1

# [colors]            # uncomment a key to override it in every component
# accent = "5a5a60"

[font]
size = 15.0
# path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"   # your own font instead of Nirufont Mono

[spacing]
gap = 8
padding = 12
margin = 16
bar_height = 28

[focus]
width = 2             # window border and focus ring, in pixels

[motion]
reduced = false       # true stops scrolling titles and other movement
```

- The `[colors]` keys are `background`, `surface`, `foreground`, `muted`, `border`, `focus`, `accent`, `selected`, `success`, `warning`, `error` and `disabled`.
- Colour overrides apply to the built-in themes. A user theme file takes precedence over them.
- For NIRUWM, `gap`, `border_width` (from `[focus] width`), `bar_height`, `font_size` and `font_path` in `config.toml` win; the appearance values are used only when `config.toml` does not set them.
- An unreadable file or an unsupported `schema` is ignored, so a bad edit never breaks a working theme.
- `ui_scale`, at the top of the file (before any table), sets the HiDPI scale of the NIRUX apps: a number from 0.75 to 2.5 (`ui_scale = 1.5`), or `"auto"` to take it from the monitor's physical size, rounded to a quarter. Without it the apps follow `Xft.dpi` / 96; the environment variable `NIRU_UI_SCALE` wins over both. The physical size is only used with `"auto"`, so a laptop never changes size by itself.

Every key with its default is in [14-configuration-reference.md](14-configuration-reference.md).

## Fonts: Nirufont

NIRUX draws its text and icons with **Nirufont**, the suite's own font family ([nirucon/nirufont](https://github.com/nirucon/nirufont)). It is the same on Arch, Debian and Void.

| Family | Used for |
|---|---|
| Nirufont Mono | The bar, NIRUWM's window titles and tabs, NIRUTERM and kitty, code and lists in the apps |
| Nirufont Sans | The launcher's lists, NIRU Settings, notifications, the lock screen's quotes and labels, the browser start page, the login screen |
| Nirufont Icons | The icons, also merged into Mono and Sans: Outline normally, Solid for alerts and active states (a muted microphone, a critical battery, recording, unread notifications) |
| Nirufont Elderfuthark Carved and Line | The runes: the lock screen's Hávamál in runes, and any rune in other programs as a fallback |

- `nirux update` installs the version the release pins in `~/.local/share/fonts/nirufont` (checked against the signed checksum list like every program), writes `~/.config/fontconfig/conf.d/60-nirux-nirufont.conf` and updates the font cache. With a NIRUX login screen a copy goes to `/usr/local/share/fonts/nirufont`, because the greeter runs as another user.
- The fontconfig file changes nothing for other programs: it only adds the Nirufont icons and runes at the end of the fallback list of `sans-serif`, `serif` and `monospace` (so an icon or rune no other font has is still drawn), and names the older fonts to use when a Nirufont family is missing. Your own system and browser fonts stay as they are. A copy you changed is kept by updates; to change it, edit a copy under another name.
- **Your choice wins.** A font you set (`font_path` in `config.toml` or `[font] path` in `appearance.toml`, a font in an app's own settings) is used instead of Nirufont. The icons then come from Nirufont Icons, so they still match.
- **Fallback.** The older fonts stay installed: JetBrains Mono, Font Awesome, the Nerd Font symbols and Noto Sans. When Nirufont is missing (a damaged install), every app falls back to them and to its older icons, and to letters where no font has an icon. `nirux doctor` reports it; `nirux update` or `nirux repair` installs Nirufont again.
- Where the icons show: every bar module and its panels, the layout and mode icons (`niructl layouts --json` and `niructl mode list --json` also give `nirufont_icon` and `icon_name`), the launcher's views and modes, the notification popups, centre and OSD (urgency, volume, brightness, microphone, night light), NIRU Settings' sections, NIRUFM's places and file types in the sidebar, list and compact views (the icon view keeps its larger pictures), the lock screen and login screen, NIRUPROMPT, and the extras (NIRUNOTE, NPLAY, NIRUAMP, NIRUSHOT, NIRUCLIP). `NIRUAMP_NO_NIRUFONT=1` gives NIRUAMP its older look. Web app icons made before Nirufont are redrawn with `niruwebapp refresh`.
- The icons have stable names (`battery-60`, `wifi-3`, `layout-tile`) and codepoints from U+100000; the map is in the Nirufont release (`icons/nirufont-icons.tsv`, `icons/nirufont-icons.bash` for shell scripts).

## Terminal colours

NIRUX colours kitty and fish from the active theme. On every theme change, at login and after an install or update, `nirux-theme-hook` (in `~/.local/bin`) writes:

| File | Used by |
|---|---|
| `~/.config/nirux/theme/kitty.conf` | Included by NIRUX's kitty configuration; open kitty windows reload it at once |
| `~/.config/nirux/theme/fish.fish` | Read by NIRUX's fish setup; open shells pick it up at the next prompt |

Both files are generated: do not edit them. Noir, Nord, Satie and Carl Larsson have their own terminal palettes. Other themes get a dark or light base palette (chosen from how bright the background is) with the theme's own background, foreground, muted, border and focus colours. The same hook also updates the login screen picture, unless you chose one (see [The login screen picture](#the-login-screen-picture)). With the nirux-reapertheme extra it also rebuilds the NIRUX REAPER themes and REAPER's menu colours in the new colours (see [nirux-reapertheme](12-extras.md#nirux-reapertheme-reaper-theme)).

## Programs outside the suite

The same hook carries the theme to programs NIRUX does not make. `nirux-core theme-apps` writes their colour files in a few milliseconds on every theme change, at login and after an update; the programs that need a helper (gsettings, the browser grant) run in the background, so a theme change never waits for them. An update applies the files itself once the new programs are active, also when it runs over SSH without the desktop session (a fleet rollout); gsettings then goes to the running session, and with no session running it waits for the next login (`nirux theme-apps status` says *pending* until then).

| Program | What NIRUX writes | When open windows change |
|---|---|---|
| GTK 3 | `~/.config/gtk-3.0/gtk.css` (colour rules over Adwaita) and the dark or light preference in `~/.config/gtk-3.0/settings.ini` | When the program is started again |
| GTK 4 and libadwaita | `~/.config/gtk-4.0/gtk.css` (the libadwaita colour variables and the older named colours), the dark or light preference in `~/.config/gtk-4.0/settings.ini`, and the desktop colour scheme and accent through gsettings | Colours: when the program is started again. Dark or light: at once where the desktop portal passes the change on |
| Qt 5 and Qt 6 | A `nirux` colour scheme in `~/.config/qt5ct/colors/` and `~/.config/qt6ct/colors/`, and `qt5ct.conf` and `qt6ct.conf` that select it | At once: qt5ct and qt6ct reload a changed scheme |
| Helium (and Chromium) | The `BrowserThemeColor` policy in `/etc/chromium/policies/managed/nirux-theme.json`, set to the theme's accent | Within seconds; otherwise open `chrome://policy` and press *Reload policies*, or restart Helium |
| btop | A `nirux` theme in `~/.config/btop/themes/`, selected in `btop.conf` | At btop's next start (btop has no reload signal) |

What works and what does not:

- **GTK 3** recolours windows, header bars, buttons, entries, lists, selections, menus, switches, sliders and links. It is drawn over Adwaita, so a program with a theme of its own (`gtk-theme-name` other than Adwaita) shows its theme with NIRU colours where the two agree. From the next login the session no longer sets `GTK_THEME=Adwaita:dark` when GTK follows the theme, so a light theme such as Carl Larsson gives light GTK programs.
- **libadwaita** (GNOME programs, zenity) takes every colour from the generated `gtk.css`. The dark or light choice goes through gsettings (`org.gnome.desktop.interface color-scheme`), which `xdg-desktop-portal-gtk` passes on. libadwaita 1.6 and newer also read an accent from the portal: GNOME offers nine named accents, so NIRUX picks the nearest one (grey themes such as Noir get *slate*); the exact accent still comes from `gtk.css`. NIRUX sets these two values only when the theme changes, so a colour scheme you choose by hand stays until the next theme change. Plain GTK 4 programs without libadwaita follow only dark or light.
- **Qt** needs qt5ct and qt6ct, which NIRUX installs, and `QT_QPA_PLATFORMTHEME=qt5ct`, which the session sets from the next login (qt6ct answers to that name too, so one setting reaches Qt 5 and Qt 6 programs). Programs that bring their own palette or style, such as KDE programs with a KDE colour scheme, keep it. The Nextcloud client follows the palette in its settings windows.
- **Helium** reads policies only from `/etc/chromium/policies`, which belongs to root, and there is no per-user policy. NIRUX therefore installs a root-owned helper, `/usr/libexec/nirux-browser-theme`, which accepts six hex digits and writes a file with this one policy, and a sudo grant for exactly that helper (`/etc/sudoers.d/zz-nirux-browser-theme`). Both arrive with `nirux update`; until then `nirux doctor` says *waiting*. The policy applies to every user of the computer and locks the colour in Helium's *Customize* panel; set `browser = false` to choose the colour yourself.
- **btop** gets the theme only while `btop.conf` names no theme of your own (`Default`, empty or `nirux`). The background is left to the terminal, which already has the theme.

NIRUX never overwrites a file you wrote. Every generated file starts with a line that contains `NIRUX generated (managed)`; a file without it is left alone and `nirux doctor` lists it as *not managed (user file)*. To keep your own edits in a generated file, delete that first line: from then on the file is yours. Saving in the qt5ct or qt6ct window does the same to `qt5ct.conf` or `qt6ct.conf`; NIRUX then still keeps the `nirux` colour scheme up to date, so a configuration that selects it keeps following the theme. In the two GTK `settings.ini` files NIRUX changes only `gtk-application-prefer-dark-theme`, and `gtk-theme-name` when it is `Adwaita-dark`.

Turn a program off in `~/.config/nirux/theme-apps.toml` (all are on without the file; every key is in the [configuration reference](14-configuration-reference.md#configniruxtheme-appstoml)):

```toml
# ~/.config/nirux/theme-apps.toml
gtk3 = true
gtk4 = true
qt = true
browser = false   # keep Helium's own colour
btop = true
```

A program set to `false` loses the files NIRUX generated for it at the next `nirux theme-apps apply` or theme change. See what is managed with `nirux theme-apps status` (also part of `nirux doctor`).

## Wallpapers

NIRUWM sets and rotates the wallpaper; NIRU Wallpaper and `niructl wallpaper` are the controls. All settings live in `[wallpaper]` in `~/.config/niruwm/config.toml`, and they are written for you by these tools.

You have three choices:

- **Follow the theme** (the default): the active theme's own picture, so a theme change also changes the wallpaper.
- **Another theme picture**: keep the theme but show a different picture from the installed set, for example a Carl Larsson colour variant.
- **Your own picture** from `~/Pictures/Wallpapers` (or the folder in `[wallpaper] dir`).

By default every screen shows the same picture, scaled for its own size. A screen can have its own picture.

### Art or Signature

A theme's picture comes in two styles:

- **Art** (the default): each theme's own artwork, from Carl Larsson to Forest Vigil.
- **Signature**: the same photograph for every theme, the NIRUX Noir picture (photo by Nicklas Rudolfsson, 2025) toned in that theme's own colours. The whole suite then looks like one family, and a theme change still changes the colours of the picture.

Switch with `Alt+S` in NIRU Theme Selector, `S` (or the **Theme picture** button) in NIRU Wallpaper, or from a terminal:

```sh
nirux wallpapers style signature   # downloads the Signature pack (about 47 MiB) the first time
nirux wallpapers style art
nirux wallpapers style toggle
niructl wallpaper style toggle     # the same switch, once the pack is installed
```

The choice is `theme_style` in `[wallpaper]`. A theme without a Signature picture (your own themes) keeps its artwork. The login screen follows the same style.

### NIRU Wallpaper

Open **Wallpaper** in NIRU Launcher, or run `niruwallpaper`. It shows previews of the theme pictures (under **Official themes**) and your own (under **My wallpapers**), a map of the screens when you have more than one, the scale preview and the rotation interval. Choose, then **Apply**. NIRU Wallpaper is beta.

| Keys | Action |
|---|---|
| `Tab` / `Shift+Tab` | Move between controls |
| Arrows (or `H` `J` `K` `L`) | Choose a picture in the grid |
| `PageUp` / `PageDown`, `Home` / `End` | Move a page, or to the first or last picture |
| `Space` | Choose the picture, or press the focused control |
| `Enter` | Apply, or press the focused control |
| `Ctrl+D` | Discard the staged change |
| `A` | Back to the picture grid |
| `S` | Theme pictures: Art or NIRUX Signature (also the **Theme picture** button) |
| `D` | Move the focus back (with nothing focused: discard) |
| `?` / `F1` | Show the keys |
| `Esc`, `q`, `Ctrl+Q` or `Ctrl+W` | Close (`Esc` and `q` close the Add pictures list first) |

**Add pictures...** under **My wallpapers** lists the PNG, JPEG, WebP and BMP files in your Pictures and Downloads folders and copies the ones you mark into the wallpaper folder. Originals are never moved.

```sh
niruwallpaper status       # the settings and what each screen shows
niruwallpaper list         # available wallpapers
niruwallpaper set PATH     # apply one picture to every screen
```

### Wallpapers from the terminal

```sh
niructl wallpaper status                 # theme, picture, and why it is what it is
niructl wallpaper list
niructl wallpaper set ~/Pictures/Wallpapers/fjord.jpg   # your own picture, kept across theme changes
niructl wallpaper follow-theme on        # back to the theme's picture
niructl wallpaper follow-theme off
niructl wallpaper mode random            # random, fixed or single
niructl wallpaper rotation 30            # minutes between changes; 0 turns rotation off
niructl wallpaper scale smart            # smart, fill, fit, stretch or center
niructl wallpaper style toggle           # Art or Signature theme pictures
niructl wallpaper apply                  # set the wallpaper again now
```

**On several screens of different shapes** each screen gets its own picture, sized for that screen. The default scale, `smart`, crops a little when the picture and the screen have a similar shape (16:9 on 16:10) and otherwise shows the whole picture, sharp in the middle, over a blurred copy of itself that fills the rest (16:9 on an ultrawide 21:9 or a portrait screen): nothing is stretched or cut off. A screen can have its own scale in the Wallpaper view or under `[[wallpaper.outputs]]`.

`wallpaper set` switches to `mode = "single"`, which keeps that picture across theme changes. `follow-theme on` turns following back on and changes `single` to `fixed`; the file stays in the config, so `wallpaper mode single` returns to it.

### One screen, its own picture

```sh
niructl wallpaper output list                   # screens with source, mode and scale
niructl wallpaper output set DP-1 image PATH    # this screen's own picture
niructl wallpaper output set DP-1 scale fit
niructl wallpaper output set DP-1 mode theme    # this screen follows the theme
niructl wallpaper output set DP-1 inherit       # back to the common settings
niructl wallpaper output reset DP-1             # remove the screen's entry
```

Screens are named by their RandR output name (`eDP-1`, `HDMI-1`), so a cable moved to another port is a different screen. An unplugged screen keeps its entry and gets its picture back when it returns to the same port.

### The [wallpaper] settings

| Key | Default | Meaning |
|---|---|---|
| `enabled` | `true` | NIRUWM owns the background; `false` when another program sets it |
| `dir` | `"~/Pictures/Wallpapers"` | Folder for your own pictures (jpg, jpeg, png, webp, bmp) |
| `mode` | `"random"` | `random`: a new picture each rotation; `fixed`: one picture kept; `single`: always `file` |
| `file` | `""` | The picture for `single` |
| `rotation_minutes` | `10` | Minutes between changes; `0` turns rotation off |
| `scale` | `"fill"` | `fill` (crop), `fit` (letterbox), `stretch` or `center` |
| `files` | `[]` | Rotate through these files instead of the whole folder |
| `shuffle_on_start` | `true` | A fresh picture at login, even in `fixed` mode |
| `follow_theme` | `true` | Use the theme's picture; a `single` file is never overridden |
| `theme_dir` | `"~/Pictures/Wallpapers/NIRU"` | Where the theme pictures are |
| `theme_style` | `"art"` | `art`: each theme's artwork; `signature`: the NIRUX Signature photo in the theme's colours |

While `follow_theme` is on and the mode is not `single`, a screen without its own picture shows the theme's picture. To rotate through your own pictures, turn follow-theme off and use `random` mode.

## Download the optional wallpapers

```sh
nirux wallpapers status              # how many theme and extra pictures are installed
nirux wallpapers download themes     # the nine optional theme wallpapers (4K and 8K) and Signature
nirux wallpapers download theme nord # one theme only
nirux wallpapers download signature  # NIRUX Signature, ten themes, 4K (about 47 MiB)
nirux wallpapers download extras     # Carl Larsson and Erik Satie colour variants
nirux wallpapers download carl-larsson
nirux wallpapers download satie
nirux wallpapers download all
nirux wallpapers remove              # remove them again (Noir and your own files stay)
```

The theme set is about 375 MiB and the two extra packs about 254 MiB together. Downloads are verified against pinned sizes and SHA-256 checksums, and pictures already installed are reused. When a release brings a new version of a theme picture you already have, `nirux update` downloads it and replaces the old one; a picture you changed yourself is kept. Run from a session, the active theme's picture is refreshed when the download finishes; no logout is needed. The pictures go to `Wallpapers/NIRU` in your XDG Pictures folder. Opening NIRU Wallpaper never downloads anything.

## The login screen picture

The login screen follows the theme: the theme hook copies the theme's picture to the NIRUX SDDM or LightDM greeter on every theme change. To choose a picture yourself:

```sh
nirux login-wallpaper list           # PNG pictures in Wallpapers/NIRU; * marks your choice
nirux login-wallpaper set nirux-wallpaper-nord-4k.png   # a name there, or a path
nirux login-wallpaper reset          # back to following the theme
nirux login-wallpaper sync           # copy the theme's picture now
```

The picture must be a PNG, and it appears at the next start of the login screen. A picture chosen with `set` is never replaced by a theme change until you `reset`. `nirux login-wallpaper` works with the NIRUX SDDM and LightDM greeters; NIRU Login takes its colours and picture from `/etc/nirulogin/theme.toml`.

## The login screen look (NIRU Login)

NIRU Login, the NIRUX login screen, comes in six looks. All of them have the same fields, keys and messages: the username, the password with the keyboard layout in its placeholder, the layout switch (F2 or Ctrl+Space), Power off and Restart behind a confirmation, the Caps Lock warning, and Tab to move between them. Every look works with the keyboard alone.

`F1` shows the keys of the login screen; `Esc`, `F1` or a click outside closes the list, and keys pressed while it is up do nothing. The standard keys of the NIRUX apps do not apply here: `?` and `/` type into the field, `Esc` clears the password (or cancels an extra question) and `Ctrl+Q` and `Ctrl+W` do nothing, since the login screen cannot be quit. The login screen follows the suite's HiDPI scale (`NIRU_UI_SCALE`, `ui_scale`, `Xft.dpi`).

| Look | What it shows |
|---|---|
| `haxxrain-calm` (default) | The same picture as the lock screen and the screensaver: binary rain in the theme's accent on black behind the chrome NIRUX logo, the clock under it, then the form. The rain never runs into the form or the controls. No time away is shown |
| `ascii` | The NIRUX banner typed out in `#` characters above the clock and the form, the default before NIRUX 0.15.46 |
| `classic` | The plain NIRUX title and tagline of the first NIRU Login |
| `chrome` | The NIRUX logo in shaded chrome letters over raster bars, like the title screens of the NIRUX games; it appears with a short loading flicker, then stands still with a rare glint |
| `deck` | A hi-fi front panel like NIRUX AUDIO: the clock and date on a dot-matrix LCD, the form in recessed slots, lamp buttons for signing in, the keyboard layout, Power off and Restart |
| `studio` | Flat and modern like the NIRUX Studio REAPER theme: a large clock, a card with the form, thin lines and line icons |

Every look takes its colours from the active theme, light or dark. Choose one in NIRUSETTINGS (Appearance, Login screen) or with `nirux login`:

```sh
nirux login                    # the current look, the wallpaper setting and what is installed
nirux login style deck         # haxxrain-calm, ascii, classic, chrome, deck or studio
nirux login wallpaper on       # the login wallpaper, darkened, under the look (off by default)
nirux login preview [STYLE]    # show the login screen in a window; nothing is signed in or powered off
nirux login sync               # write the login screen's theme file again now
```

The choice is kept in `~/.config/nirux/login.toml` (`style` and `wallpaper`). NIRUX turns it, with the colours of the active theme, into `/etc/nirulogin/theme.toml`, which only root may write: `nirux login style` asks for the sudo password once, and since NIRUX 0.12.418 a theme change and NIRUSETTINGS update the file without a password through a sudo rule that allows exactly that one copy. Every `nirux update` writes it as well, and the nightly update lists a changed file as a root step for the next `nirux update`. The new look appears the next time the login screen starts (after logging out or a restart); greetd does not need a restart. The new looks need NIRULOGIN 0.4.0 or newer (`haxxrain-calm` 0.8.0); an older NIRU Login shows `ascii` for them. A look that does not fit a very small screen, or that fails to draw, is replaced by `ascii`, so the login screen always works.

### haxxrain-calm at login by default

Since NIRUX 0.15.46 the login screen matches the lock screen and the screensaver: `haxxrain-calm` is the default look on new installs, and a `login.toml` without a `style` gets it too. The first update to 0.15.46 also switches an existing `style` once to `haxxrain-calm`: only that line changes, the file as it was is kept as `~/.config/nirux/login.toml.bak-haxxrain-calm-0.15.46`, and a marker in `~/.local/share/nirux` makes sure it happens only once. Choose another look afterwards (NIRUSETTINGS or `nirux login style NAME`) and it stays. The update writes `/etc/nirulogin/theme.toml` from it, so the new look shows the next time the login screen starts.

## The boot look: GRUB and the boot splash

Since NIRUX 0.12.304 the computer starts in the same style as the lock and login screens. NIRUSPLASH makes both parts for your screen and your theme's colours.

Since NIRUX 0.15.47 (NIRUSPLASH 0.3.0) the boot look is **haxxrain-calm** by default, like the lock screen, the screensaver and the login screen, without the rain:

- **The GRUB menu.** The chrome NIRUX logo on black, in the same place and colours as on the lock and login screens, and under it every installed kernel (newest first, each with its recovery entry) with a bar in the accent beside the chosen one, then the countdown. The arrow keys stop the countdown, Enter starts the chosen entry, `e` edits it and `c` opens GRUB's console, as always.
- **The boot splash** (Plymouth). The same logo fades in once; nothing else moves. A computer with an encrypted disk asks for the password in a field like the lock screen's, with a dot for each character, then `unlocking...`; a wrong password shows `wrong password, try again` in red under the field. Shutting down or restarting shows the logo and `powering off...` or `restarting...`.

The logo is drawn by NIRULOCK (`nirulock --boot-look`, the same code as the lock and login screens) in the colours of the active theme; a computer without it yet (a fresh NIRUBOOT install) gets the logo in the NIRUX default colours that comes with NIRUSPLASH, and the next `nirux update` puts the theme's colours in. Updating to NIRUX 0.15.47 switches the boot look to haxxrain-calm once; a style you choose afterwards stays, and a boot look you turned off stays off.

```sh
nirux boot style               # the boot look's style
nirux boot style ascii         # back to the typed NIRUX banner (kept by updates)
nirux boot style haxxrain-calm # the chrome logo (the default)
```

The `ascii` style is the boot look from before 0.15.47:

- **The GRUB menu.** The NIRUX banner and "A MINIMAL X11 DESKTOP" with the cursor, and under them every installed kernel straight in the menu (newest first, each with its recovery entry), then the firmware settings. The arrow keys stop the three-second countdown, Enter starts the chosen entry, `e` edits it and `c` opens GRUB's console, as always.
- **The boot splash** (Plymouth). The banner is typed in, the cursor blinks, and a computer with an encrypted disk asks for the password at a prompt in the same style: `$ unlock disk` followed by a dot for each character, `[ .. ] unlocking` once you press Enter, and `[ fail ] wrong password, try again` when it was wrong. Esc shows the start-up messages instead.
- **Shutting down and restarting** (since NIRUX 0.12.307). The banner and the line appear at once, then `[ ok ] session closed` and `[ .. ] powering off` (or `[ .. ] restarting`) with the blinking cursor, until the screen goes dark.

Every install and update refreshes the boot look in the colours of the active theme (after a theme change, run `nirux boot apply` to have it at once). Computers installed with NIRUBOOT have it from the first start.

```sh
nirux boot              # on or off, the screen size, the kernel with the splash
nirux boot apply        # make it again now (new theme, new monitor)
nirux boot off          # the plain GRUB menu and text boot; updates leave it off
nirux boot on           # back on
nirux boot doctor       # check every part
```

What it changes, and what it never touches:

- It changes GRUB's theme (`/boot/grub/themes/nirux`), a marked block at the end of `/etc/default/grub` (theme, screen size, a three-second menu, `quiet splash`), Plymouth's theme and `/etc/plymouth/plymouthd.conf`, and the initramfs of the newest kernel. On Void it also stops the splash before the login screen (`/etc/runit/core-services/99-nirusplash.sh`) and asks dracut for the Plymouth module.
- It never touches the EFI partition, the boot loader itself, the disk encryption, `/etc/crypttab` or the kernel. Every file is made beside the old one and checked (`grub.cfg` with `grub-script-check`) before it replaces it; any error puts everything back. Originals are kept in `/var/lib/nirusplash/backup`, and the log is `/var/log/nirusplash.log`.
- **Older kernels keep the initramfs they had**, so the menu always has an entry made without the splash. If the splash ever fails, choose an older kernel or a recovery entry in the GRUB menu, or press Esc during the start to see the plain text prompt; the password is the same.
- The keyboard at the password prompt is the one the initramfs loads (Swedish on computers made by NIRUBOOT); the splash does not change it.

## Troubleshooting

- **The wallpaper no longer follows the theme.** Run `niructl wallpaper status`, which says why, then `niructl wallpaper follow-theme on`.
- **A theme shows only a colour.** Its picture is not installed: `nirux wallpapers download theme NAME`.
- **NIRU Wallpaper says NIRUWM does not own the wallpaper.** `[wallpaper] enabled = false` in `config.toml`; set it to `true` and press `Super+R`.
- **The wallpaper folders are wrong** (for example after renaming your Pictures folder): `nirux repair-wallpaper` rewrites `dir` and `theme_dir` and keeps a backup of `config.toml`.
- **The GRUB menu or the splash looks wrong after a new monitor or theme.** `nirux boot apply`. `nirux boot doctor` names any missing part.
- **A GTK, Qt or btop program keeps its old colours.** GTK 3, libadwaita and btop programs take a new theme when they start; Qt programs at once. `nirux theme-apps status` names each file; *not managed (user file)* means the file is yours and NIRUX leaves it alone.
- **Helium does not follow the theme.** `nirux theme-apps status` says *waiting* until `nirux update` has installed the browser helper; then open `chrome://policy` and press *Reload policies*.
- **Rotation does nothing.** A `single` picture keeps one image, and a screen that follows the theme shows the theme's picture.

## See also

- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [06-lock-and-screensaver.md](06-lock-and-screensaver.md)
- [09-displays.md](09-displays.md)
- [14-configuration-reference.md](14-configuration-reference.md)
- [16-commands.md](16-commands.md)
