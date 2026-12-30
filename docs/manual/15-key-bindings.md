# Key bindings

Every key binding of a fresh NIRUX installation, grouped as in the cheat sheet.
The cheat sheet itself (`Super+F1`, or `Super+/` where `/` is its own key) always
shows the keys in effect on your machine, including your own `[[keys]]` and the keys
that extras such as NIRUDICTATE register.

On Swedish and similar layouts `/` is `Shift+7`, so `Super+/` is not reachable as
one chord: use `Super+F1`.

## Change a key binding

Add a `[[keys]]` entry to `~/.config/niruwm/config.toml`, then reload with
`Super+Shift+R` or `niructl reload`:

```toml
[[keys]]
keys = "super+shift+n"
action = "spawn kitty -e nplay"
```

The actions a binding can use are listed in the comment above the `[[keys]]`
entries in `config.example.toml`; see
[Configuration reference](14-configuration-reference.md). In the cheat sheet,
`Ctrl+R` tells you what a pressed key does, and clashes are flagged.

## Binding modes and chords

NIRUWM 0.41 and later. A **binding mode** is a set of keys that replaces the normal
keys until you leave it, as in i3. Add `mode = "NAME"` to the keys of the mode and a
key that enters it; `Escape` and `Return` always leave a mode:

```toml
[[keys]]
keys = "super+alt+x"
action = "mode windows"

[[keys]]
keys = "n"
action = "tag_next"
mode = "windows"

[[keys]]
keys = "p"
action = "tag_prev"
mode = "windows"
```

While a mode lasts only its keys are taken; everything else goes to the program, and
the bar shows the mode after the layout (`tile [windows]`). The built-in `resize` mode
(`Super+Alt+R`) works the same way. An entry with `mode = "resize"` and the same keys
replaces one of its keys. `niructl keymode` prints the mode and `niructl keymode
default` leaves it; locking the screen leaves it too.

Write a mode's keys into `config.toml` only when every computer that reads the file
runs NIRUWM 0.41 or later: an older NIRUWM does not know `mode` and would bind `n` and
`p` above everywhere.

NIRU Settings (0.8.0 and later) edits binding modes on its Key bindings page,
written exactly as NIRUWM reads them. The "Binding modes" group lists every mode with
the key that enters it, how many keys it has and the keys that leave it (`Escape` and
`Return` unless the mode binds them), tagged NIRUWM or YOURS. "Add a binding mode"
asks for a name (lower-case letters, digits, `-` and `_`, not `default`), the key
that enters it and the key that leaves it (default `Escape`). `Return` on a mode
opens it: rename your own mode (its keys move along), change the entry key, add an
exit key, or "Add a key to this mode". `Delete` removes your own mode with its keys,
or switches the resize mode off by releasing `Super+Alt+R`; `r` brings NIRUWM's
resize mode back. Every key form has a Mode field, and keys inside a mode are listed
as "Resize mode: H". A chord inside a mode is refused.

A **chord** is a sequence of up to four keys, separated by spaces. After the first key
NIRUWM waits two seconds for the next one (the bar shows `[chord]`); any other key ends
it without doing anything:

```toml
[[keys]]
keys = "super+x t"
action = "terminal"

[[keys]]
keys = "super+x b"
action = "browser"
```

Chords are for the normal keys, not inside a mode. A chord of yours that starts with a
default key (say `super+alt+g t`) replaces that default; a chord that starts with
another key of your own is not used. The cheat sheet lists chords as `Super+X, T`.

## Tabs and Scroll keys

There are no separate tab keys. In the monocle and deck layouts the windows behind each
other are tabs (NIRUBAR's `tabs` module shows them), and the normal focus keys
`Super+J` and `Super+K` go to the next and the previous tab. In Scroll,
`Super+Alt+Left` and `Super+Alt+Right` go from column to column and `Super+Alt+Up`
and `Super+Alt+Down` within a column; `Super+Ctrl+W` changes the column's width,
`Super+Ctrl+I` and `Super+Ctrl+X` take a window into the column and put it out again
(see [02-windows-and-layouts.md](02-windows-and-layouts.md#the-scroll-layout)).

Every new key of NIRUWM 0.43 uses `Super` with `Ctrl`, `Shift` or `Alt` and a letter,
so all of them work on Swedish and other layouts where `[`, `]`, `/` and `=` need
`AltGr`.

## Monitor KVM keys

`Super+Ctrl+Alt+1` to `Super+Ctrl+Alt+9` switch a shared monitor's input to the
computer recorded for that number (NIRUWM 0.57). They are not in the list below:
they are bound only when `~/.config/niruwm/kvm.toml` names a monitor (`nirux kvm
setup`), do nothing while it is not connected and are in the cheat sheet only while
it is. `modifiers = "super+alt"` in that file gives `Super+Alt+N` instead, in place of
the numbered scratchpads (see [09-displays.md](09-displays.md#a-monitor-with-a-built-in-kvm-switch)).

## All key bindings

<!-- generated: keys (tools/manual-gen.sh; do not edit by hand) -->

The key bindings of a fresh NIRUX installation: NIRUWM 0.58.1 defaults with
the `[[keys]]` of the NIRUX `config.example.toml`. Your own `[[keys]]` and the keys
that extras register are added on top; `Super+F1` shows the keys in effect.

### Apps and launchers

| Keys | Action |
|---|---|
| `Super+Space` | NIRUPANEL: search everything, today, system, updates, media and switches |
| `Super+A` | NIRU Actions: maintenance, diagnostics, contexts and OpenCode |
| `Super+S` | Web search: type a phrase, Enter opens it |
| `Super+V` | Clipboard history |
| `Super+Shift+F1` | The NIRUX manual (search and read) |
| `Super+O` | Find files in the home folder |
| `Ctrl+Alt+W` | Jump to a visible window by its label |
| `Super+Shift+N` | Quick note to the inbox (also to Discord or a device) |
| `Super+Shift+A` | Sound, microphones and cameras (NIRUIO) |
| `Super+Shift+B` / `Super+Shift+M` / `Super+Shift+P` / `Super+Shift+Q` / `Super+Ctrl+T` | Unified launcher: apps, windows, actions and settings |
| `Alt+Tab` / `` Super+` `` / `Super+W` | Window switcher |
| `Super+Alt+D` | Play the NIRUX demo (any key ends it) |
| `Super+Ctrl+R` | RETROMODE: the retro terminal, open or close (C64) |
| `Super+Enter` | Open a terminal |
| `Super+Shift+Enter` | Open the alternative terminal |
| `Super+B` | Open the web browser |
| `Super+P` | Application launcher |
| `Super+/` / `Super+F1` | Keybinding cheat sheet (this list) |
| `Super+.` | Emoji and symbol picker |
| `Super+Alt+M` | Meeting check: camera, microphone, speakers, network |
| `Super+Shift+F` | Open the file manager (NIRUFM) |

### Session

| Keys | Action |
|---|---|
| `Super+Shift+Escape` | Lock, then suspend the computer |
| `Super+Ctrl+Escape` | End strict focus or any desktop mode |
| `Super+Shift+R` / `Super+Ctrl+Shift+R` / `Super+R` | Reload the configuration |
| `Super+N` | Night light on or off |
| `Super+Shift+D` | Do Not Disturb on or off |
| `Super+Shift+C` | Keep the screen awake on or off |
| `Super+Alt+Z` | Start the screensaver now |
| `Super+Shift+W` | Save the open windows as the session |
| `Super+Escape` | Lock the screen |
| `Super+Ctrl+Shift+Q` | Log out (end the session) |

### Layouts

| Keys | Action |
|---|---|
| `Super+Ctrl+B` | Layout: Bottom stack (masters on top) |
| `Super+Ctrl+Shift+B` | Layout: Bottom stack in rows |
| `Super+Ctrl+D` | Layout: Deck (stack as tabs beside the master) |
| `Super+Ctrl+G` | Layout: Grid |
| `Super+Ctrl+Shift+G` | Layout: Gapless grid |
| `Super+Alt+L` | Pick a layout from live diagrams (NIRULAYOUT) |
| `Super+Shift+L` | Grow the window in the stack (size weight) |
| `Super+Shift+H` | Shrink the window in the stack (size weight) |
| `Super+Shift+O` | Reset the window's size weight |
| `Super+Ctrl+W` | Scroll: next column width (1/3, 1/2, 2/3, full) |
| `Super+Ctrl+Shift+W` | Scroll: previous column width |
| `Super+Ctrl+I` | Scroll: take the next column's window into this one |
| `Super+Ctrl+X` | Scroll: move the window out to a column of its own |
| `Super+Ctrl+Shift+C` | Scroll: centre the focused column |
| `Super+Alt+B` | Bar: top, bottom, hidden |
| `Super+Alt+W` | Bar workspaces: all, with windows, active only, none |
| `Super+Alt+Shift+W` | Bar workspace style: numbers, retro, icons, words, roman |
| `Super+T` | Layout: Tile |
| `Super+Y` | Layout: Left stack |
| `Super+M` | Layout: Monocle (one window at a time) |
| `Super+C` | Layout: Centered master |
| `Super+U` | Layout: Centered floating master |
| `Super+F` | Layout: Floating |
| `Super+Ctrl+E` | Layout: Fibonacci spiral |
| `Super+Ctrl+S` | Layout: Scroll |
| `Super+Ctrl+Shift+S` | Scroll layout: one or two visible columns |
| `Super+Ctrl+,` | Previous layout |
| `Super+Ctrl+.` | Next layout |
| `Super+H` | Narrower master area |
| `Super+L` | Wider master area |
| `Super+I` | One more window in the master area |
| `Super+D` | One window fewer in the master area |
| `Super+G` | Gaps between windows on or off |

### Scratchpads

| Keys | Action |
|---|---|
| `Super+Shift+S` | Show or hide the default scratchpad |
| `Super+Alt+1…9` | Show or hide scratchpad 1…9 |
| `Super+Alt+Shift+1…9` | Send the window to scratchpad 1…9, or take it back |

### Focus and windows

| Keys | Action |
|---|---|
| `Super+Alt+S` | Sticky (on every workspace) on or off |
| `Super+Alt+P` | Picture-in-picture: small in a corner on every workspace, or back |
| `Super+Ctrl+P` | Picture-in-picture to the next corner |
| `Super+Shift+J` / `Super+Shift+Down` / `Super+Shift+Right` | Rotate the stack down, the focus stays |
| `Super+Shift+K` / `Super+Shift+Up` / `Super+Shift+Left` | Rotate the stack up, the focus stays |
| `Super+Shift+U` | Go to the window that asked for attention (urgent) |
| `Super+Shift+T` | Reopen the last closed window on its workspace |
| `Super+Alt+Left` | Focus the window to the left (and the next screen) |
| `Super+Alt+Shift+Left` | Swap the window with the one to the left (or move it to the next screen) |
| `Super+Alt+Right` | Focus the window to the right (and the next screen) |
| `Super+Alt+Shift+Right` | Swap the window with the one to the right (or move it to the next screen) |
| `Super+Alt+Up` | Focus the window above (and the next screen) |
| `Super+Alt+Shift+Up` | Swap the window with the one above (or move it to the next screen) |
| `Super+Alt+Down` | Focus the window below (and the next screen) |
| `Super+Alt+Shift+Down` | Swap the window with the one below (or move it to the next screen) |
| `Super+Alt+K` | Mark the window: press a letter or digit next |
| `Super+Alt+G` | Go to a marked window: press its letter next |
| `Super+Alt+Shift+K` | Remove the window's mark |
| `Super+Alt+.` | Focus the next screen |
| `Super+Alt+,` / `Super+,` | Focus the previous screen |
| `Super+Shift+.` | Move the window to the next screen |
| `Super+Shift+,` | Move the window to the previous screen |
| `Super+Q` | Close the window |
| `Super+J` / `Super+Right` / `Super+Down` | Focus the next window |
| `Super+K` / `Super+Left` / `Super+Up` | Focus the previous window |
| `Super+Shift+Space` | Floating on or off |
| `Super+Shift+E` | Fullscreen on or off |

### Workspaces

| Keys | Action |
|---|---|
| `Super+E` | Overview of every workspace, with thumbnails |
| `Super+Ctrl+1…9` / `Super+Ctrl+0` | Go to workspace 1…9 / 10 |
| `Super+Ctrl+Shift+1…9` / `Super+Ctrl+Shift+0` | Move the window to workspace 1…9 / 10 and follow it |
| `Super+Shift+1…9` / `Super+Shift+0` | Move the window to workspace 1…9 / 10 |
| `Super+Backspace` | Back to the workspace used before this one |
| `Super+1…9` / `Super+0` | Go to workspace 1…9 / 10 |
| `Super+Tab` | Next workspace |
| `Super+Shift+Tab` | Previous workspace |

### Floating windows

| Keys | Action |
|---|---|
| `Super+Ctrl+Shift+Left` | Shrink a floating window horizontally |
| `Super+Ctrl+Shift+Right` | Grow a floating window horizontally |
| `Super+Ctrl+Shift+Up` | Shrink a floating window vertically |
| `Super+Ctrl+Shift+Down` | Grow a floating window vertically |
| `Super+Ctrl+Left` | Move a floating window left |
| `Super+Ctrl+Right` | Move a floating window right |
| `Super+Ctrl+Up` | Move a floating window up |
| `Super+Ctrl+Down` | Move a floating window down |

### Binding modes

| Keys | Action |
|---|---|
| `Super+Alt+R` | Enter the resize mode |
| `Resize mode: Left` / `Resize mode: H` | Narrower (a floating window, or the tiled column) |
| `Resize mode: Down` / `Resize mode: J` | Taller (a floating window) |
| `Resize mode: Up` / `Resize mode: K` | Shorter (a floating window) |
| `Resize mode: Right` / `Resize mode: L` | Wider (a floating window, or the tiled column) |
| `Resize mode: Escape` / `Resize mode: Enter` | Leave the binding mode |

### Screenshots and color

| Keys | Action |
|---|---|
| `Super+Ctrl+O` | Copy the text in a screen region (OCR) |
| `Super+Ctrl+C` | Pick a color from the screen and copy it |
| `Super+Print` | Screenshot of the whole screen, then review |
| `Print` | Screenshot of a region, then review |
| `Super+Shift+Print` | Screenshot of the active window, then review |

### Hardware keys

| Keys | Action |
|---|---|
| `XF86AudioRaiseVolume` | Volume up |
| `XF86AudioLowerVolume` | Volume down |
| `XF86AudioMute` | Mute or unmute |
| `XF86AudioPlay` | Play or pause |
| `XF86AudioPause` | Pause |
| `XF86AudioNext` | Next track |
| `XF86AudioPrev` | Previous track |
| `XF86MonBrightnessUp` | Screen brightness up (5 %) |
| `XF86MonBrightnessDown` | Screen brightness down (5 %) |


<!-- end generated: keys -->

## See also

- [Getting started](01-getting-started.md)
- [Windows and layouts](02-windows-and-layouts.md)
- [Command reference](16-commands.md)
