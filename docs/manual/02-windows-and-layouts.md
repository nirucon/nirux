# Windows and layouts

This chapter covers how NIRUWM places windows: the thirteen layouts, the master area, size weights (cfacts), tabs, gaps, focus and stacking, reopening closed windows, floating, fullscreen and sticky windows, window rules, swallowing, urgency, the mouse and saving a session. NIRUWM is beta: the core is in daily use, while newer pieces such as the Scroll layout still get regular fixes.

## How tiling works

NIRUWM is a dwm-style tiling window manager. Every workspace has one layout, and the layout decides where each tiled window goes. You never drag windows into place: you open them and the layout arranges them.

- Most layouts have a **master area** (normally one large window) and a **stack** (the rest).
- The order of windows matters: the first window in the order is the master, the rest follow in the stack.
- A new window joins the end of the order, so the master stays where it is. In the Scroll layout a new window opens in the column right after the focused one.
- A single tiled window fills the work area without gaps or a border (smart gaps). Monocle, and Scroll with one column, also draw no border. Set `smart_gaps = false` at the top of `config.toml` to keep the gap and border for it too.
- Moving the mouse onto a window gives it the keyboard focus.

The settings for all of this live in `~/.config/niruwm/config.toml`. After an edit, press `Super+R` or run `niructl reload`. See [14-configuration-reference.md](14-configuration-reference.md) for every key.

## Choose a layout

Each key sets the layout of the focused workspace only. Every other workspace, on every screen, keeps its own layout.

| Keys | Layout | What it does |
|---|---|---|
| `Super+T` | `tile` | Master left, stack right (the default) |
| `Super+Y` | `left` | Master right, stack left |
| `Super+Ctrl+B` | `bstack` | Master on top, stack side by side below |
| `Super+Ctrl+Shift+B` | `bstack-horizontal` | Master on top, stack in rows below |
| `Super+M` | `monocle` | One window fills the screen, the rest behind it (tabs) |
| `Super+Ctrl+D` | `deck` | Master left, the stack on top of each other right (tabs) |
| `Super+C` | `centered` | Master in the middle, stack on either side |
| `Super+U` | `centeredfloat` | Master centred at 70% height, the rest floating |
| `Super+Ctrl+G` | `grid` | Equal cells in rows and columns |
| `Super+Ctrl+Shift+G` | `gaplessgrid` | A grid whose last columns fill the space of missing cells |
| `Super+Ctrl+E` | `fibonacci` | Spiral split, each window half of the rest |
| `Super+F` | `floating` | Nothing is tiled, windows keep their own size |
| `Super+Ctrl+S` | `scroll` | Columns on a strip wider than the screen |
| `Super+Ctrl+.` | | Next layout |
| `Super+Ctrl+,` | | Previous layout |

`Super+Ctrl+.` and `Super+Ctrl+,` cycle in the order of the table. The same from a terminal:

```sh
niructl layouts              # every layout with its key, in cycling order
niructl layouts --json       # the same for scripts: name, label, key, icon, description
niructl layout set monocle   # set the focused workspace's layout (niructl layout monocle works too)
niructl layout next          # also: layout prev
niructl layout show          # the layouts stored in config.toml
niructl layout save          # write the current layouts to config.toml now
```

The layout name on the command line is the one in the second column (`centeredfloat`, not "centered floating").

A layout choice is written to `[monitors] layouts` at once, so it survives a crash and a logout. To choose starting layouts in advance, see [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md#give-workspaces-their-own-layout).

### Tabs: monocle and deck

Monocle shows one window at a time; deck shows the master and one window of the stack, the others behind it. NIRUBAR's `tabs` module lists those windows as tabs (in deck the master is not a tab). `Super+J` and `Super+K` go to the next and the previous tab: they are the normal focus keys, which in these layouts step through the windows behind each other. Clicking a tab focuses its window (`niructl window focus ID`).

### The Scroll layout

Scroll puts the windows in columns on a horizontal strip that can be wider than the screen, as in niri. Each column is 1/3, 1/2, 2/3 or the full width of the screen, and holds one or more windows above each other. The view glides to the focused column, only as far as needed: with half-width columns A B C D, moving focus right goes `A B`, then `B C`, then `C D`. By default every column is half the width, so two are on the screen, as before NIRUWM 0.43. A single window fills the work area.

| Keys | Action |
|---|---|
| `Super+Ctrl+S` | Switch the workspace to Scroll |
| `Super+Ctrl+W` | The focused column's next width: 1/3, 1/2, 2/3, full |
| `Super+Ctrl+Shift+W` | The previous width |
| `Super+Ctrl+I` | Take the first window of the next column into this column |
| `Super+Ctrl+X` | Put the focused window back in a column of its own |
| `Super+Ctrl+Shift+C` | Centre the focused column |
| `Super+Ctrl+Shift+S` | The workspace's default width: half or full (and forget the widths set per column) |
| `Super+J` / `Super+K` | Focus the next or previous window (the view follows) |
| `Super+Alt+Left` / `Right` | Focus the column to the left or right |
| `Super+Alt+Up` / `Down` | Focus the window above or below in the column |
| `Super+Shift+J` / `Super+Shift+K` | Move the focused column one place right or left |
| `Super+Alt+Shift+Left` / `Right` | Move the focused column left or right |
| `Super+Alt+Shift+Up` / `Down` | Move the window up or down in its column |

In the last column `Super+Ctrl+I` does the opposite: the window joins the column on its left.

```sh
niructl layout scroll width 2/3   # also 1/3, 1/2, full, next, prev
niructl do scroll_consume         # Super+Ctrl+I
niructl do scroll_expel           # Super+Ctrl+X
niructl layout columns 1|2|toggle # the default width: full or half
```

The view moves in a short animation (`[scroll] animation_ms`, default 160; `0` jumps). `[scroll] center = "always"` keeps the focused column in the middle of the screen. Columns, their widths and the view survive `niructl restart-wm`. Columns outside the view stay managed: they are listed in the window switcher (`Super+W`, `Alt+Tab`), and activating one brings its column into view.

The overview (`Super+E`) shows a Scroll workspace as a strip of all its columns. Columns outside the view are not on the screen, so there is no picture of them: the overview draws them as labelled placeholders with the program and window title.

## Resize the master area

| Keys | Action |
|---|---|
| `Super+H` | Narrower master area |
| `Super+L` | Wider master area |
| `Super+I` | One more window in the master area |
| `Super+D` | One window fewer in the master area |

The ratio changes in steps of 0.05. Ratio and count belong to the focused workspace only and are saved beside its layout as `master_ratios` and `nmasters` in `[monitors]`. The top-level `master_ratio` (default `0.55`, range 0.1 to 0.9) is only the starting value for workspaces that have none.

```sh
niructl layout ratio set 0.6     # the master ratio of the focused workspace
niructl layout master set 2      # two windows in the master area
```

### Size weights (cfacts)

In `tile`, `left`, `bstack`, `bstack-horizontal` and `deck` every window in the stack (and among several masters) has a size weight, as dwm's cfacts patch: a window with weight 2 gets twice the height (or width, in bstack) of one with weight 1.

| Keys | Action |
|---|---|
| `Super+Shift+L` | Grow the focused window (weight + 0.25, at most 4) |
| `Super+Shift+H` | Shrink it (weight - 0.25, at least 0.25) |
| `Super+Shift+O` | Back to weight 1 |

`niructl layout cfact 1.5` sets the weight of the focused window. The weight stays with the window, also through `niructl restart-wm`.

## Pick a layout with NIRULAYOUT

NIRULAYOUT (`nirulayout`, NIRUX 0.15.0 and later) shows every layout as a card with a small diagram of the workspace you are on: the diagrams are drawn with the number of windows really on it (at least 1, at most 8), its master ratio and master count, and for Scroll its column width, so you see what a layout will do before you choose it. Each card has the layout's name, key and description; the layout in use is marked **in use**.

Open it with `Super+Alt+L`, the **Layouts** row of NIRU Actions (`Super+A`, type `layouts`), the application menu, or `nirulayout` in a terminal. It opens as a small floating window in the middle of the screen with the focus; pressing `Super+Alt+L` again closes it.

| Keys | Action |
|---|---|
| Arrows, `H` `J` `K` `L`, `Tab` | Select a layout |
| `Home`, `End` | The first or last layout |
| `Enter` | Use the layout on this workspace and close |
| `Space`, a click | Use the layout and keep the window open, to compare |
| `-`, `+` | Narrower or wider master area (also the buttons below the cards) |
| `D`, `I` | One window fewer or more in the master area |
| `1` `2` `3` `4`, `W` | Scroll column width 1/3, 1/2, 2/3 or full; the next width (Scroll only) |
| `?`, `F1` | Show every key |
| `Esc` | Close the help, then the window |

`+` and `-` are keys of their own on the Swedish layout; on a US keyboard `=` works for `+`. While the window is open it follows the desktop: open or close a window, switch workspace or change the layout with a key, and the diagrams change with it.

NIRULAYOUT keeps no layout state of its own: the list comes from `niructl layouts --json` and every change goes through the same `niructl layout` commands as the keys, so the window, the keys and the bar never disagree. For scripts, `nirulayout --list` prints each layout's name, label, key and description (tab-separated) and `nirulayout --list --json` the same as JSON.

## Gaps and borders

| Key | Default | Meaning |
|---|---|---|
| `gap` | `8` | Space between windows, in pixels |
| `smart_gaps` | `true` | A single tiled window (or monocle) gets no gap and no border |
| `border_width` | `2` | Border around each window, in pixels; `0` draws none |
| `master_ratio` | `0.55` | Default master share for new workspaces |

`Super+G` turns gaps off. Pressing it again sets them to 8 px. The change lasts until the next reload, which brings back the `gap` from the file.

The focused window's border uses the theme's focus colour. `gap`, `border_width` and `bar_height` can also come from `appearance.toml` when `config.toml` does not set them (see [08-themes-and-wallpapers.md](08-themes-and-wallpapers.md)).

## Focus, move and close windows

| Keys | Action |
|---|---|
| `Super+J` / `Super+Right` / `Super+Down` | Focus the next window |
| `Super+K` / `Super+Left` / `Super+Up` | Focus the previous window |
| `Super+Shift+J` / `Super+Shift+Right` / `Super+Shift+Down` | Rotate the stack down, the focus stays |
| `Super+Shift+K` / `Super+Shift+Left` / `Super+Shift+Up` | Rotate the stack up, the focus stays |
| `Super+W` / `Alt+Tab` / `` Super+` `` | Window switcher |
| `Super+Q` | Close the window |
| `Super+Shift+T` | Reopen the last closed window on its workspace (again: the one before) |

Rotating works like dwm's rotatestack: every tiled window on the workspace moves one place in the order and the focus stays on the window it was on. Each press of `Super+Shift+K` brings the next window into the master position (the middle in `centered`), so you keep pressing until the window you want is there. Floating windows are not part of the order and are not moved. In `scroll` the keys move the focused window one column instead. The focus stays put even when the layout puts another window under a mouse pointer that stands still (in `centered` the master sits right under it); moving the mouse focuses the window under it as usual.

In `[[keys]]` the actions are `focus_next`, `focus_prev`, `rotate_next` and `rotate_prev`. `move_next` and `move_prev` (also called `swap_next` and `swap_prev`) swap only the focused window with its neighbour, the way these keys worked before NIRUWM 0.37.5; bind them to a key of your own if you prefer that.

### Focus and move by direction

NIRUWM 0.41 can also go by direction: to the window that is really to the left, right, above or below, and on to the next screen at the edge.

| Keys | Action |
|---|---|
| `Super+Alt+Left` / `Right` / `Up` / `Down` | Focus the nearest window in that direction |
| `Super+Alt+Shift+Left` / `Right` / `Up` / `Down` | The focused window trades places with that window |

- Tiled layouts go by what you see: from the master, right is the stack, and up and down move through the stack.
- Monocle and Scroll go by the window order.
- From a floating window the other floating windows come first; two floating windows that swap trade their positions and keep their sizes.
- At the edge of a screen the focus goes to the neighbouring screen, and a swap moves the window there.

```sh
niructl focus left       # also right, up, down
niructl swap right
niructl resize right     # wider: a floating window by 20 px, or the master area
```

In `[[keys]]` the actions are `focus_dir DIR`, `swap_dir DIR` and `resize DIR`. The older keys (`Super+J`, `Super+K` and the rest) are unchanged.

### Resize mode: Super+Alt+R

`Super+Alt+R` starts the resize mode: the arrow keys or `H`, `J`, `K` and `L` resize the focused window (a floating window grows or shrinks, a tiled one moves the border between master and stack), and `Escape` or `Return` end it. The bar's layout module shows `[resize]` meanwhile, and only the resize keys are taken: every other key goes to the program. Locking the screen also ends the mode. `niructl keymode` prints the current mode, `niructl keymode default` ends it.

You can make modes of your own, and key sequences (chords) such as `Super+X` then `T`. Both are described in [15-key-bindings.md](15-key-bindings.md#binding-modes-and-chords).

### Reopen a closed window: Super+Shift+T

Closed a window by mistake? `Super+Shift+T` starts it again, as in a web browser (NIRUWM 0.49.0 and later). NIRUWM remembers the last 10 closed windows: the program's command line and working directory (read when the window opened) and the screen and workspace it was on. The newest one starts again in its directory, and its window lands on its old workspace, which is shown with the window focused. Each press goes one window further back, and a window that has been reopened is no longer on the list.

```sh
niructl reopen-closed    # the same as Super+Shift+T
niructl closed           # the remembered windows, newest first (--json for scripts)
```

What it does not remember: dialogs and other transient windows, scratchpads, the NIRUX overlays (lock, screensaver, demo, launcher, bar, notifications and the like), windows without a process id, and programs started through a shell or interpreter wrapper (`sh -c ...`, `python3 script.py`), which cannot be started again reliably. A program that quits with several windows open becomes one entry. It reopens the program, not its contents: a browser or editor restores what it restores itself. The window is placed on its workspace when it appears within 10 seconds with the same process or window class; a program that hands its window to another process or class opens where new windows normally go. The list lives in memory; it survives `niructl restart-wm` but not a new login. The action is `reopen_closed` in `[[keys]]`; turn the feature off with:

```toml
[reopen]
enabled = false
```

### Marks: jump back to a window

A mark is a letter or digit you give a window, as in vim. `Super+Alt+K` and then a letter marks the focused window; `Super+Alt+G` and the same letter goes back to it, on whichever workspace or screen it is. While NIRUWM waits for the letter the bar shows `[mark set]` or `[mark goto]`; `Escape` cancels.

```sh
niructl mark set a       # mark the focused window a
niructl mark jump a      # go to it (mark goto a is the same)
niructl mark swap a      # it trades places with the focused window
niructl mark clear a
niructl mark list        # every mark (--json for scripts)
```

`Super+Alt+Shift+K` removes the focused window's mark. A mark stays on its window until you move it to another window or clear it, also through `niructl restart-wm` and an update. `niructl debug windows` shows each window's mark. `Ctrl+Alt+W`, which jumps to a visible window by the label drawn on it, is a different thing and works as before.

## Floating windows

A floating window keeps its own size and position above the tiled ones. Dialogs float by themselves, and so do the NIRU settings windows (NIRU Theme Selector, NIRU Wallpaper).

A dialog or tool window opens where its program puts it, always above the window it belongs to; one that leaves its place to the window manager opens centred over that window. The floating window you bring to the front stays in front when other windows open or close. Moving a window to another workspace or screen takes its dialogs and tool windows along. REAPER and other DAWs, with their plugin windows, are described in [10-sound-notifications-studio.md](10-sound-notifications-studio.md#reaper-and-other-daws).

| Keys | Action |
|---|---|
| `Super+Shift+Space` | Floating on or off for the focused window |
| `Super+Ctrl+Left` / `Right` / `Up` / `Down` | Move the window 20 px (a tiled window becomes floating) |
| `Super+Ctrl+Shift+Left` / `Right` | Shrink or grow it horizontally by 20 px |
| `Super+Ctrl+Shift+Up` / `Down` | Shrink or grow it vertically by 20 px |
| `Super+F` | Floating layout: nothing on this workspace is tiled |

For other steps, bind `move_float DX DY` or `resize_float DX DY` yourself, for example `action = "resize_float 50 0"`.

## Fullscreen

`Super+Shift+E` turns fullscreen on or off for the focused window. A fullscreen window covers the whole screen, including the bar, and has no border. Programs that ask for fullscreen themselves (a video player, a browser's F11) get the same treatment, also when they ask before their window first appears.

## Sticky windows

`Super+Alt+S` makes the focused window sticky: it stays visible on every workspace of its screen. A sticky window always floats, so it is useful for a small video, a clock or a chat window. Press `Super+Alt+S` again to make it normal. Scratchpads cannot be made sticky; they follow you anyway (see [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)).

## Picture-in-picture: a small video in the corner

`Super+Alt+P` makes the focused window small and floating in a corner of its screen. It stays visible on every workspace of that screen, above the other windows, and a workspace switch never moves the keyboard focus to it, so you keep working while a video, a video call or a build log plays in the corner. Press `Super+Alt+P` on it again to put it back exactly as it was: tiled or floating, at its old size, on the workspace you are looking at. `Super+Ctrl+P` moves it to the next corner (clockwise).

**YouTube and other web video.** Use the browser's own picture-in-picture: the PiP button in YouTube's player, or right-click the video twice and choose *Picture in picture*. NIRUWM recognises the browser's PiP window (Helium, Chromium, Brave and Firefox) and puts it in the corner by itself, without taking the focus from the page. In a video call you can also put the whole call window in the corner with `Super+Alt+P`.

```toml
[pip]
size = 25                # width in percent of the screen (10 to 60); the height keeps the window's shape
corner = "bottom-right"  # bottom-right, bottom-left, top-right or top-left
auto = true              # false: leave browser PiP windows where the browser puts them
```

`niructl pip toggle` and `niructl pip corner` do the same from a terminal or a script. A PiP window keeps its place through `niructl restart-wm`.

## Window rules

A rule sets how a window starts, matched by its window class. Add one `[[rules]]` table per rule in `~/.config/niruwm/config.toml`:

```toml
[[rules]]
class = "localsend"
floating = true
center = true

[[rules]]
class = "Signal"
workspace = 8        # counts from 0: 8 is workspace 9

[[rules]]
class = "kitty"
opacity = 92         # percent, needs the compositor
```

| Key | Default | Meaning |
|---|---|---|
| `class` | (required) | Text that must appear in the window's `WM_CLASS` (instance or class name). Case-sensitive |
| `workspace` | current | Workspace to open on, counted from 0 (`0` is workspace 1) |
| `floating` | `false` | Open floating instead of tiled |
| `center` | `false` | Centre a floating window on its screen when it first appears |
| `sticky` | `false` | Open sticky (and floating) |
| `opacity` | none | Compositor opacity, 1 to 100 percent |

The first rule whose `class` matches wins, and rules apply only when a window first appears. `[autostart]` and `[[recipes]]` count workspaces from 1, rules from 0: `niruwm --check-config` warns when a rule and a recipe or autostart entry for the same program are one apart. To find a class, run `xprop WM_CLASS` and click the window. Opacity needs picom running (`niructl compositor status`).

## Window swallowing

A program started from a terminal (`mpv`, `zathura`, `feh` and so on) takes the terminal's place: same workspace, same position in the order, the terminal's size if the terminal floated. The terminal is hidden until the program's window closes, then it comes back in place with the focus. Swallowing is on by default.

```sh
niructl swallow status
niructl swallow off          # this session only
niructl swallow on
niructl swallow toggle
```

`niructl swallow` lasts until the next login. To change it for every login, set `[swallow]`:

```toml
[swallow]
enabled = true                       # default
# terminals = ["kitty", "XTerm"]     # replaces the built-in list
# exclude = ["firefox", "mpv"]       # replaces the built-in list
```

Terminal and exclude classes match either part of `WM_CLASS`, in any case. The built-in terminals are kitty, Alacritty, st, XTerm, UXTerm, foot, wezterm, URxvt, ghostty, konsole, gnome-terminal and xfce4-terminal. The built-in exclude list covers xev, the common browsers (firefox, chromium, brave-browser, helium) and the NIRU tools (nirulauncher, nirunotify, nirulock, nirushot, niruclip). Dialogs, scratchpads, other terminals and windows that a rule sends to a workspace never swallow. For `[[keys]]`, the action is `swallow_toggle`.

## Urgent windows

A window that asks for attention (a terminal bell, a chat message) is marked unless it already has the focus: its border and its workspace cell in NIRUBAR take the theme's attention colour.

| Keys | Action |
|---|---|
| `Super+Shift+U` | Go to the window that asked for attention most recently |

```sh
niructl urgent               # windows that asked for attention, newest last
niructl urgent --json
niructl urgent focus         # the same as Super+Shift+U
```

Going to the window switches screen and workspace, or shows its scratchpad, and clears the mark. A window inside a scratchpad is listed as `scratchpad`.

## Use the mouse

| Input | Action |
|---|---|
| Move the pointer onto a window | Focus it |
| `Super` + left-drag | Move the window; a tiled window becomes floating |
| `Super` + right-drag | Resize the window from the nearest corner |
| Click inside a window or the bar | Normal interaction, no `Super` needed |

A dragged window can cross to another screen. It lands on the screen it overlaps most. If it was tiled and that screen's workspace uses a tiling layout, it is tiled there again; otherwise it stays floating where you dropped it. `Super+Shift+Space` tiles a floating window again.

## Save and restore the session

NIRUWM can remember which programs were open, on which screen and workspace, and whether they floated, and start them again at the next login. The programs' own state (browser tabs, an editor's files) is up to the programs.

1. Turn restoring on at the top of `~/.config/niruwm/config.toml`:

   ```toml
   restore_session = true    # default: false
   ```

2. Press `Super+Shift+W` to save the open windows now. Logging out saves too.

```sh
niructl save-session         # save now (without a running WM: list what is saved)
niructl save                 # the same as Super+Shift+W
niructl clear-session        # forget the saved session
```

The saved session is `~/.local/state/niruwm/session.tsv`. When a session is restored, `[autostart]` does not run, so programs are not opened twice. Programs in `~/.config/autostart` (tray programs such as Nextcloud or niruprodrive write their entry there) start at every login, restored session or not, unless they already run or `[autostart]` starts the same program; `niructl autostart list` shows them all. One that dies while the computer sleeps is started again after the wake-up. If the window manager crashes, `niruwm-session` starts it again and every open window keeps its workspace and scratchpad; this is separate from saving.

### Programs at login: autostart and recipes

`[autostart]` in `~/.config/niruwm/config.toml` opens programs once at login, grouped by workspace in workspace order; `[[recipes]]` open a set of programs from the launcher in the same way. Since NIRUWM 0.56.0 the next program waits after each one by its kind, so a terminal, a browser and Discord no longer start on top of each other:

```toml
[autostart]
enabled = true
wait_terminal_ms = 1000   # after niruterm, kitty and other terminals
wait_browser_ms = 2000    # after Helium and other browsers, niruwebapp and webapp wrappers
wait_chat_ms = 3000       # after Discord and its clients (vesktop, webcord, legcord)
wait_other_ms = 0         # after anything else

[[autostart.apps]]
workspace = 3
class = "helium"
command = ["helium"]
wait_after_ms = 4000      # this app's own wait (0 = none); wins over its kind
```

The waits are in milliseconds (0 to 30000) and count from the moment the program's window appeared, or from its start when the entry has no `class`. The kind comes from the command (through `env` and `flatpak run`) or the `class`. A program without a `class` keeps its 250 ms spacing unless its kind waits longer, and the wait after the last program of a workspace group overlaps `settle_seconds`: the longer one counts. Switching workspace yourself still stops the sequence at once, also during `settle_seconds`. NIRUSETTINGS (0.23.0 and later) has the four waits under Autostart and a **Wait after it** field per program.

## Rescue lost windows

After a screen is unplugged or a display layout changes, a floating window can end up outside every connected screen.

```sh
niructl windows rescue --dry-run   # list the windows that are off-screen
niructl windows rescue             # move them back
```

Rescued windows go to the screen under the mouse pointer, near its top-left corner. Windows in hidden Scroll columns are not lost and are left alone.

## Change or add a binding

Every key above can be replaced or removed with `[[keys]]` in `config.toml`:

```toml
[[keys]]
keys = "super+shift+f"
action = "start thunar"
description = "Open Thunar"   # shown in the cheat sheet

[[keys]]
keys = "super+g"
action = "unbind"
```

An entry with the same keys replaces the default, and `action = "unbind"` removes it. Modifiers are `super`, `shift`, `ctrl` and `alt`. Every action is listed in the comments of [config.example.toml](https://github.com/nirucon/niruwm/blob/main/config.example.toml), and every default key in [15-key-bindings.md](15-key-bindings.md). Press `Super+/` or `Super+F1` for the cheat sheet of every key in effect. On Swedish, German and similar layouts `/` is `Shift+7`, so `Super+/` is the workspace 7 key there: use `Super+F1`.

Some keys exist only on some machines. `Super+Ctrl+Alt+1` to `Super+Ctrl+Alt+9` switch a shared monitor to another computer (NIRUWM 0.57); they are bound only when `~/.config/niruwm/kvm.toml` names a monitor, do nothing while it is not connected, and show in the cheat sheet only while it is (see [A monitor with a built-in KVM switch](09-displays.md#a-monitor-with-a-built-in-kvm-switch)). They come before your own `[[keys]]`, so an entry of yours on the same keys still wins.

## See also

- [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)
- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [09-displays.md](09-displays.md)
- [14-configuration-reference.md](14-configuration-reference.md)
- [15-key-bindings.md](15-key-bindings.md)
- [16-commands.md](16-commands.md)
