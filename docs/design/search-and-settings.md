# Search, settings and "the system says what it did"

Phase 8a of the NIRUX roadmap ("Allt bara funkar"). Owner decision
2026-12-08. This note is the contract between the parts; the manual
describes what users see.

## Goals

1. NIRUPANEL (`Super+Space`, `nirulauncher --panel`) is the complete GUI
   search: apps, files, settings (every NIRUSETTINGS setting), windows,
   commands and actions, fleet computers, the manual, clipboard history and
   notifications, with a preview and actions for the result that has the
   focus. First results within 30 ms of a key press on othala.
2. NIRULAUNCHER (`Super+Shift+P`, `--actions`) stays the quick keyboard
   picker. Both use one search engine and one ranking, so the same words give
   the same best answer. No key binding changes.
3. NIRUSETTINGS is the one place for every setting, including the ones that
   today need a file edit or a `nirux` command.
4. When the system changes something by itself it says so on screen, with
   how to change it.
5. NIRUNOTIFY gets a notification centre with history, opened from the bar
   and from the panel.

## 1. One engine: `nirukit::search`

A new module in NIRUKIT (std only, no new dependencies), used by NIRULAUNCHER
(launcher views and panel) and NIRUSETTINGS (its search field).

- `fold(&str)` and `fold_char(char)`: lowercase and diacritics folded
  (`é` to `e`, `å`/`ä` to `a`). Moved from the launcher's `compose.rs`.
- `Fields`: the five texts a row is matched on (name, label, group, detail,
  keywords), exact and folded, built once per row.
- `term_rank`: the launcher's tested order (exact name, prefix, whole word,
  substring, metadata, then fuzzy subsequence from three letters), exact
  text ahead of folded text. A query's score is the sum over its words; every
  word must match.
- `Usage`: launch frecency (moved from the launcher's `usage.rs`), used only
  as a tie-breaker inside one text-match score.
- `rank(entries, query, usage, opts)`: favourites, text score, frecency,
  shorter label, label, index. Generic over a small `Entry` trait so the
  launcher's `Item` and NIRUSETTINGS' rows rank the same way.
- `highlight`: which characters to underline.
- `Kind` (App, Window, Action, Setting, Command, Key, Computer, Manual, Clip,
  Notification, File) and `best_of`: the one ranking across kinds. A row's
  place is its text score first; between equal scores the kind order above
  decides (an app before a setting with the same name). This is how the
  panel picks its **Top hit** and how the unified launcher view orders its
  flat list, so both show the same first answer.

The launcher's `rank.rs` keeps its mode-specific rules (keys, emoji, fixed
orders) and calls the kit for everything else. Unit tests for the order move
with the code; the launcher keeps tests that pin its views.

## 2. One catalogue: `nirulauncher` `catalog`

What can be found is defined once, in the launcher's `catalog` module, and
both the unified view and the panel read it:

| Kind | Source | Enter | Other actions |
|---|---|---|---|
| App | desktop entries | start | |
| Window | `_NET_CLIENT_LIST` | focus it | close (asks) |
| Action | the launcher's action rows (views, NIRU Actions) | run / open view | |
| Setting | NIRUSETTINGS schema files (`~/.local/share/nirusettings/schema/*.toml`, read directly, no process) | `nirusettings --show ID` | copy the id |
| Command | `nirux` and `niructl` commands (a table built into the launcher, checked against the manual by a test) | run in a terminal | copy |
| Key | `niructl keys --json` | run the binding | |
| Computer | `tailscale status --json` | ssh | files, copy address, copy name |
| Manual | `nirux manual --path` headings | open the topic | |
| Clip | NIRUCLIPBOARD history | copy back | |
| Notification | `nirunotify` history (socket) | open the centre | |
| File | the Files view's search (worker, cancelled by a newer query) | open | folder, copy path |

`nirulauncher --find QUERY [--json] [--kinds a,b] [--limit N]` prints the
merged ranking without a window. Tests and the speed benchmark use it, and it
is the reference the panel's Top hit is checked against.

## 3. NIRUPANEL

- Typing shows a **Top hit** band, the app tiles, then the groups (windows,
  settings, actions and commands, key bindings, computers, manual,
  clipboard, notifications) on the left and files on the right.
- A **preview** line block under the results for the focused row: a
  setting's current value, default, help and file; a file's size, date and
  first lines (text files, read on a worker, at most 4 KiB); a clipboard
  entry's text; a window's workspace and class; a computer's address, system
  and last seen; a command's description; a manual topic's first lines.
- Its **actions** are listed in the preview's last line with their keys
  (`Enter`, `Shift+Enter`, `Ctrl+C`), and a right click does the copy action
  as before.
- Speed: every in-memory source is read on workers right after the first
  frame (not on the first letter), ranking is in memory, files stay on their
  cancellable worker. `NIRUPANEL_DEBUG=1` prints the time from key press to
  ranked rows; a test fails when it exceeds 30 ms in the Xvfb test on othala.

## 4. NIRUSETTINGS: every setting

- `nirusettings --show ID` opens the window at the setting's section with the
  setting selected (raises a running window the same way as `SECTION`).
- New schema coverage for settings that today need a file edit or a `nirux`
  command: battery saver and frugal mode, extras, fleet, backup, updates,
  night light and power, and the rest found by an audit (listed in the
  NIRUSETTINGS change log). A setting that is a `nirux` command rather than a
  file key is a schema entry with an `apply` mode that runs that command.
- The lock page label is shortened to fit 1100 px.

## 5. Automatic changes say so

When NIRUX changes something without being asked it sends one ordinary
desktop notification, through NIRUNOTIFY when it runs:

- app name `NIRUX`, category `x-nirux.auto`, low urgency, 6 s;
- summary: what changed ("Frugal mode on: on battery");
- body: how to change it;
- hint `x-nirux-open` = `nirusettings --show ID` (label hint
  `x-nirux-open-label`, default "Settings…"): NIRUNOTIFY makes it a button and
  runs it itself, also from the centre after the sender is gone. Only
  `nirusettings`, `nirulauncher` and `nirux manual` with plain arguments are
  allowed there.

IDs: frugal mode `niruwm:battery.frugal`, the automatic power profile
`niruwm:battery.auto_profile`, night light `niruwm:nightlight.mode`. The
automatic rollback is not a config key (`NIRUX_AUTO_ROLLBACK`): its button
opens `nirux manual rollback`.

Sent once per transition (never on every poll), and not while the screen is
locked (NIRUNOTIFY's away card collects it). Covered: frugal mode on battery,
night light start and end of a gradual change, the automatic power profile,
an automatic rollback after a failed update. One setting turns the frugal, power and night
light notices off (`[notices] auto_changes` in NIRUWM's config, default on). The bar shows its existing hint for
frugal mode; nothing else on the bar changes.

## 6. Notification centre

- NIRUNOTIFY keeps its history in memory only (as today, 100 entries, now
  with time, urgency and whether the sender still listens for an action).
  Nothing is written to disk.
- `nirunotify --center` toggles a centre window: newest first, grouped by
  app, with the time, do not disturb, **Clear all** and per row **Open**
  (invokes the default action when the sender still listens) and **Dismiss**.
  Keyboard: arrows, `Enter`, `Delete`, `Ctrl+L` clears, `Esc` closes.
- Opened from the bar (a click on the notification module, or the clock's
  menu when that module is off), from the panel (notifications card and the
  Notification search kind), and `niructl notifications` for scripts. No new
  key binding.

## Tests

- Kit: unit tests for folding, term rank, frecency, `best_of`.
- Launcher: unit tests for the catalogue and the panel's preview text;
  `tests/panel.sh` in Xvfb finds a setting, a window, a command and a clip,
  and checks the Top hit equals `--find`; a timing test for 30 ms.
- NIRUSETTINGS: schema tests for the new entries, `--show` in Xvfb, golden
  image for the shortened lock label.
- NIRUNOTIFY: socket tests for the history fields, the centre in Xvfb.
- NIRUX: the manual tests.
