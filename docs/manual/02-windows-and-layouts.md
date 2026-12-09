# Windows and layouts

This chapter covers how NIRUWM places windows: the eight layouts, the master area, gaps, focus and stacking, floating, fullscreen and sticky windows, window rules, swallowing, urgency, the mouse and saving a session. NIRUWM is beta: the core is in daily use, while newer pieces such as the Scroll layout still get regular fixes.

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
| `Super+M` | `monocle` | One window fills the screen, the rest behind it |
| `Super+C` | `centered` | Master in the middle, stack on either side |
| `Super+U` | `centeredfloat` | Master centred at 70% height, the rest floating |
| `Super+Ctrl+E` | `fibonacci` | Spiral split, each window half of the rest |
| `Super+F` | `floating` | Nothing is tiled, windows keep their own size |
| `Super+Ctrl+S` | `scroll` | One window per column, one or two columns visible |
| `Super+Ctrl+.` | | Next layout |
| `Super+Ctrl+,` | | Previous layout |

`Super+Ctrl+.` and `Super+Ctrl+,` cycle in the order of the table. The same from a terminal:

```sh
niructl layouts              # every layout with its key, in cycling order
niructl layout monocle       # set the focused workspace's layout
niructl layout show          # the layouts stored in config.toml
niructl layout save          # write the current layouts to config.toml now
```

The layout name on the command line is the one in the second column (`centeredfloat`, not "centered floating").

A layout choice is written to `[monitors] layouts` at once, so it survives a crash and a logout. To choose starting layouts in advance, see [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md#give-workspaces-their-own-layout).

### The Scroll layout

Scroll keeps one window per column on a horizontal strip and shows one or two adjacent columns. Focus slides the view only as far as needed: with columns A B C D and two visible, moving focus right goes `A B`, then `B C`, then `C D`. A single window fills the work area.

| Keys | Action |
|---|---|
| `Super+Ctrl+S` | Switch the workspace to Scroll |
| `Super+Ctrl+Shift+S` | One or two visible columns (toggle) |
| `Super+J` / `Super+K` | Focus the next or previous column (the view follows) |
| `Super+Shift+J` / `Super+Shift+K` | Move the window one column right or left |

```sh
niructl layout columns 1       # one column
niructl layout columns 2       # two columns (the default)
niructl layout columns toggle
```

`layout columns` works only while Scroll is active. The layout name is saved; the column mode is not, and returns to two columns after a restart. When the work area is narrower than 480 px, two-column mode falls back to one column. Columns outside the view stay managed: they are listed in the window switcher (`Super+W`, `Alt+Tab`), and activating one there brings its column into view.

## Resize the master area

| Keys | Action |
|---|---|
| `Super+H` | Narrower master area |
| `Super+L` | Wider master area |
| `Super+I` | One more window in the master area |
| `Super+D` | One window fewer in the master area |

The ratio changes in steps of 0.05. Ratio and count belong to the focused workspace only and are saved beside its layout as `master_ratios` and `nmasters` in `[monitors]`. The top-level `master_ratio` (default `0.55`, range 0.1 to 0.9) is only the starting value for workspaces that have none.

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

### Marks: jump back to a window

A mark is a letter or digit you give a window, as in vim. `Super+Alt+K` and then a letter marks the focused window; `Super+Alt+G` and the same letter goes back to it, on whichever workspace or screen it is. While NIRUWM waits for the letter the bar shows `[mark set]` or `[mark goto]`; `Escape` cancels.

```sh
niructl mark set a       # mark the focused window a
niructl mark goto a      # go to it
niructl mark swap a      # it trades places with the focused window
niructl mark clear a
niructl mark list        # every mark (--json for scripts)
```

A mark stays on its window until you move it to another window or clear it, also through `niructl restart-wm` and an update.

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

## See also

- [03-workspaces-monitors-scratchpads.md](03-workspaces-monitors-scratchpads.md)
- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [09-displays.md](09-displays.md)
- [14-configuration-reference.md](14-configuration-reference.md)
- [15-key-bindings.md](15-key-bindings.md)
- [16-commands.md](16-commands.md)
