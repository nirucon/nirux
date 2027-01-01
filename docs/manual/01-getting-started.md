# Getting started

What NIRUX is, how to install it, and the handful of keys you need on the first day.

## What NIRUX is

NIRUX is a keyboard-first X11 desktop for Debian, Arch and Void Linux (x86_64,
glibc): the tiling window manager NIRUWM, the bar NIRUBAR, NIRU Launcher,
notifications, lock screen, screensaver, screenshots, screen recording, themes,
wallpaper and display tools, installed and updated together by the `nirux` command
as one verified set. Optional apps, the *extras*, are installed separately.

NIRUX is beta and is made by one person for his own machines. Read
[Status and how it is made](README.md#status-and-how-it-is-made) before you rely on it.

## Install

As your normal user, not in a root shell:

```sh
git clone https://github.com/nirucon/nirux
cd nirux
./nirux install
```

On a computer installed with [NIRUBOOT](https://github.com/nirucon/niruboot), run
`~/install-nirux` instead: it installs the latest **release** rather than a git
checkout. It checks the minisign signature of the release's `SHA256SUMS` with the
NIRUX release key (with OpenSSL when minisign is missing) and the installer's
checksum before it runs `nirux install`, and passes on the Tailscale answer from
the first login. `NIRUX_VERSION=X.Y.Z ~/install-nirux` picks a release.

The installer asks for sudo, installs the runtime packages, downloads the release,
checks every file against its SHA-256 sum and installs under `~/.local`. A fresh
install asks about the Helium browser, LocalSend, OpenCode, Tailscale and Papirus
icons, and uses **NIRU Login** as the login screen unless you already have a
display manager:

```sh
./nirux install --display-manager auto|startx|nirulogin|sddm|lightdm
```

The runtime packages include **gnome-keyring**, a small store for saved logins.
The login screen unlocks it with your password, so apps such as the Nextcloud
client keep their logins across reboots. It needs a few megabytes of memory and
no processor time while idle. Change your password with `passwd` in your own
session and the keyring's password follows it.

**Tailscale** (default yes) joins the computer to your private network, so
`nirux fleet`, nirushare and SSH reach it from your other machines. The
installer installs and starts it and shows a link: open it on any device to add
the computer. `Ctrl+C` skips the link; run `sudo tailscale up` later.
`--tailscale no` leaves it out, and an existing Tailscale is never removed.

**Web apps** open sites such as Teams, Gmail or Claude in their own windows,
with their own icons in the launcher (NIRUWEBAPP, chapter 12). The installer
lists the sets and asks which ones you want (default `ai media`), then asks
for your Nextcloud address (empty skips it):

| Set | Web apps |
|---|---|
| `work` | Microsoft 365: Teams, Outlook, Outlook Calendar, Copilot, Loop, Planner, OneDrive |
| `ai` | Claude, ChatGPT, Gemini, Grok, Gemini Notebook |
| `google` | Gmail, Google Calendar, Google Drive |
| `proton` | Proton Mail, Calendar, Drive and Pass |
| `media` | YouTube, YouTube Music, SVT Play |
| `other` | Spotify, Discord, GitHub, Excalidraw |

`--webapps work,ai` (or `all`, or `none`) and `--nextcloud ADDRESS` answer
without asking; a noninteractive install adds none. Both also work with
`nirux update`, and `nirux webapps add` adds more later.

On a laptop with a touchpad, tapping works from the start, also on the login
screen: one finger clicks, two fingers right-click, three fingers middle-click,
tap and drag moves things, and two fingers scroll. Turn tapping off with
`niructl input set-pointer tap off`.

From a text console without a display manager, start the session with
`startx "$HOME/.local/bin/niruwm-session"`.

The commands are in `~/.local/bin`. Until you have logged in to NIRUWM once, that
directory may not be on your `PATH` (Arch and Void do not add it), so use
`~/.local/bin/nirux` in the terminal you installed from.

## First login

1. Log out, or reboot into NIRU Login. NIRU Login always starts NIRUWM; with SDDM or
   LightDM, choose the **NIRUWM** session.
2. You get an empty desktop with the bar at the top. Press `Super+Enter` for a
   terminal (kitty with fish).
3. Press `Super+F1` for the cheat sheet of every key binding.
4. Run `nirux doctor` once. It checks the programs, the session, PAM, audio, capture
   and the configuration, and inside the session also the window manager and bar.

`Super` is the Windows key.

From the next day on, NIRUX shows one short tip at the first login or unlock
of the day; see [NIRUX tips](10-sound-notifications-studio.md#nirux-tips).

## The essentials

| Keys | Action |
|---|---|
| `Super+Enter` | Terminal |
| `Super+P` | Applications |
| `Super+Shift+P` | Applications, windows, actions and settings in one view |
| `Super+A` | NIRU Actions: settings, maintenance and diagnostics by name |
| `Super+F1` | Cheat sheet of all keys (`Super+/` where `/` is its own key) |
| `Super+Shift+F1` | This manual: search chapters and headings |
| `Super+Q` | Close the focused window |
| `Super+1` to `Super+9`, `Super+0` | Go to workspace 1 to 10 |
| `Super+Shift+1` to `Super+Shift+9` | Move the window to a workspace |
| `Super+J` / `Super+K` | Focus the next / previous window |
| `Super+T` / `Super+M` / `Super+F` | Tile / monocle / floating layout |
| `Super+Shift+Space` | Float the window, or tile it again |
| `Super+Shift+S` | Show or hide the scratchpad terminal |
| `Super+V` | Clipboard history |
| `Super+S` | Web search |
| `Super+.` | Emoji and symbols |
| `Print` | Screenshot of a region |
| `Super+Escape` | Lock the screen |
| `Super+Shift+R` | Reload the configuration |
| `Super+Ctrl+Shift+Q` | Log out |

The complete list is in [Key bindings](15-key-bindings.md).

## The cheat sheet

`Super+F1` opens every key binding in effect, grouped and searchable, including your
own overrides and keys that programs such as NIRUDICTATE register.

| Keys | In the cheat sheet |
|---|---|
| Type | Search by words or by key name |
| `Enter` | Run the selected binding |
| `Ctrl+R` | Press a key to see what it does |
| `Esc` | Close |

Clashes between bindings are flagged. On Swedish and similar layouts `/` is
`Shift+7`, so `Super+/` does not reach the cheat sheet there: use `Super+F1`.

## Keys inside the apps

The NIRUX apps answer the same few keys the same way:

| Keys | In every app |
|---|---|
| `?`, `F1` | Show the app's keys |
| `Esc` | Close the top layer: a pop-up, the search, a dialog, then the window of a short-lived app |
| `Ctrl+Q` | Quit |
| `Ctrl+W` | Close the window (quit, in an app with one window) |
| `/`, `Ctrl+F` | Find |

The help each app shows is made from the same table as its keys, so it is
always right. Keys an app had before keep working. Where an app already used one
of these keys for something else, that stays: in NIRUFM `/` starts typing a path
and `Ctrl+W` closes a tab (`Ctrl+F` finds); in a text field `?` and `/` type
themselves. The lock screen, the screensaver and the notifications do not take
these keys: every key belongs to the password, any key ends the screensaver.

On a HiDPI screen the apps grow by one scale: `NIRU_UI_SCALE` (0.75 to 2.5, `1`
turns it off), else `ui_scale` in `appearance.toml` (see
[Fine-tune with appearance.toml](08-themes-and-wallpapers.md#fine-tune-with-appearancetoml)),
else the X resource `Xft.dpi` divided by 96.

## Do things by name

Most settings have no key of their own. Open NIRU Actions (`Super+A`) and type what
you want: *wifi*, *bluetooth*, *displays*, *theme*, *sound*, *lock*, *focus mode*,
*volume up*. Phrases resolve to native actions on the machine, with no account,
model or network request. See [The launcher](05-launcher.md).

The bar's Quick Settings button opens volume, microphone, Wi-Fi, Bluetooth,
displays, power profile, themes, Do Not Disturb, keep-awake, night light and lock in
one view. See [The bar and Quick Settings](04-bar-and-quick-settings.md).

## Files and folders

`Super+Shift+F` opens **NIRUFM**, the file manager of NIRUX. It starts in a few
hundredths of a second, uses about 10 MB of memory and follows the theme. Press
`?` or `F1` in it for every key (also over the gallery).

- **Views:** icons, thumbnails, compact and a detailed list (`Ctrl+1` to `Ctrl+4`
  or the buttons at the top right). Each folder remembers its view; a folder of
  photos opens as thumbnails. `Ctrl+wheel` zooms.
- **Files:** `Ctrl+C`, `Ctrl+X`, `Ctrl+V`, `Delete` (to the trash), `Ctrl+Z`
  (undo) and `Ctrl+Shift+Z` or `Ctrl+Y` (redo), drag and drop to folders, tabs
  and other programs. `Ctrl+Alt+N` makes a new empty file; the right-click menu
  also makes one from a template in `~/Templates`.
- **Names that exist:** pasting, moving or dropping onto a name that exists
  asks: Replace (the old one goes to the trash only once the new one is
  complete), Keep both (" (2)"), Skip, or Merge for a folder onto a folder,
  for this one or all remaining. Undo puts it all back.
- **Rename:** `F2` selects the name without its extension, so typing
  replaces it; the field has a cursor, selection, word keys (`Ctrl+←` `→`),
  the mouse and the clipboard, and `Tab` goes on to the next item. A rename
  never replaces another file. The path bar (`Ctrl+L`), search (`Ctrl+F`)
  and the Connect form edit the same way.
- **Rename many:** `F2` with several items selected. *Find* (empty means the
  whole name) and *Replace* take `{n}`, `{n:03}` (three digits),
  `{n:03:10:5}` (from 10 in steps of 5), `{name}`, `{ext}`, `{date}`,
  `{taken}` (the day a photo was taken, from EXIF) and `{parent}` (the
  folder's name); `Alt+R` makes Find a regular expression (`$1` for groups)
  and `Alt+C` changes the case (lower, UPPER, Title). The preview shows every
  new name, clashes are shown in red and refused, and one `Ctrl+Z` undoes it
  all.
- **Type to filter:** typing in a folder shows only the names that contain
  what you typed; case and accents do not matter. `Backspace` removes a
  letter, `Esc` shows everything again and `/` starts typing a path. The first
  match is selected, so `Enter` opens it.
- **Mouse:** drag a band from blank space, or from beside a name, to select
  several files; `Ctrl` adds to the selection, `Shift` flips what the band
  covers and `Esc` puts it back. While files are dragged a label beside the
  pointer says whether they move or copy (`Ctrl` copies, `Shift` moves), a
  folder held under the pointer for a moment opens, the folder scrolls at its
  edges and `Esc` cancels.
- **Look:** `Space` previews a picture, PDF or text; `Enter` on a photo (or
  `Ctrl+G`) opens the gallery with a film strip, slideshow and full screen.
- **Find:** `Ctrl+F` searches the names in the folder and everything below
  it; `Ctrl+Shift+F` searches the text inside the files (`Tab` in the field
  switches between the two). Case and accents do not matter and every word
  must be on the same line. A text hit is listed as `folder/file:LINE  the
  line`, with how many more lines match. Binary files, files over 50 MB and
  `.git`, `node_modules` and `target` folders are skipped.
- **Properties** (`Alt+Enter`): read, write and run boxes for owner, group
  and others, and `X` to make a script executable. Nothing is counted by
  itself: `C` (*Count size*) counts a folder, `S` computes the SHA-256 and
  `Ctrl+C` copies it. When a checksum file lies beside the file
  (`SHA256SUMS`, `NAME.sha256`), the sum is checked against it at once:
  "✓ matches" or "✗ DIFFERS". `Alt+S` opens the sheet already counting.
- **Two panes:** `F3` opens them, `Shift+F3` compares them (`+` only on this
  side, an arrow for the newer copy, a bar for the older) and selects what
  the other side lacks; `F6` copies the selection to the other pane and
  `Shift+F6` moves it. The right-click menu can also unpack an archive into
  the other pane.
- **Send to** in the right-click menu: a NIRUSHARE device or all of them,
  Proton Drive (upload, or copy a link) when NIRUPRODRIVE is installed, and
  e-mail with the files attached.
- **Work:** tabs (`Ctrl+T`), a terminal here (`F4`). *Open with…* lists every
  program for the type and can make one the default (*Always open … with
  it*, kept in `~/.config/mimeapps.list`).
- **Archives:** `Enter` on a zip, 7z, rar, iso or tar (gz, bz2, xz, zst)
  looks inside it like a folder, read only: preview, gallery, copy out, drag
  out and `F6` all work, and the path bar shows `Downloads / photos.zip /
  sub`. `Ctrl+E` unpacks it (inside an archive: all of it, beside the
  archive); `Backspace` at its top goes back to the archive. `Space` on an
  archive lists what is in it without unpacking. *Pack as…* in the
  right-click menu packs into zip, tar.gz, tar.xz, tar.zst (small and fast,
  the default) or 7z. Archives up to 4 GB unpacked can be looked inside;
  the look is kept in `~/.cache/nirufm/archives` and removed when NIRUFM
  closes. Unpacking shows its progress in the status bar and `Esc` stops
  it, leaving nothing behind; there must be room for the unpacked size. Zip
  archives of any size, also over 4 GB, are unpacked by 7-Zip (from NIRUFM
  0.14.2).
- **Your own actions:** commands of your own in the right-click menu, from
  `~/.config/nirufm/actions.toml`:

  ```toml
  [[action]]
  name = "Convert to MP3"
  command = "ffmpeg -n -i %f %n.mp3"
  types = ["audio/*"]        # or extensions = ["wav", "flac"]
  multiple = true            # also folders = true, terminal = true
  ```

  `%f` is each file (the command runs once per file), `%F` all of them,
  `%n` the file without its extension and `%d` the folder; every value is
  quoted for the shell, so any name is safe. `terminal = true` runs it in
  your terminal to see what it prints; otherwise a failure shows the last
  line the command printed.
- **Drives and servers:** USB sticks appear under DEVICES; click to mount,
  ⏏ to eject. `Ctrl+K` (or *Connect to server…*) lists the servers you used
  lately, the hosts in `~/.ssh/config` and the devices of your Tailscale
  network with their online state: `Up` and `Down` pick one, `Enter` (or a
  double-click) connects. SFTP uses your own SSH config, keys and agent, as
  `ssh HOST` does, and opens your home folder there; `sftp://host/folder`
  and `smb://host/share/folder` open that folder, and an SMB server asks
  for a user name and password when it wants one. *Add to bookmarks*
  (`Alt+B`) keeps the server in the side panel, and `Ctrl+D` in a folder on
  a server bookmarks its address, so the bookmark connects again by itself.
  A server that is off, asleep or unknown is told at once in plain words; a
  folder on a slow or lost server is read without freezing the window
  ("Reading", then "No answer": `F5` tries again, the side panel
  disconnects).
- **Recent** in the side panel lists the files and folders you used lately.
- **Bookmarks:** `Ctrl+D` or "Add to bookmarks" on a folder. Drag them in the
  side panel to put them in order; right-click one to move it up or down,
  rename it, open it in a new tab or remove it.
- **Nextcloud:** in a synced folder the right-click menu copies the public or
  internal link and opens sharing, and badges show what is synced.
- **Icons:** folders, places, drives and the common file types have NIRUX's
  own retro pixel icons (NIRUICONS) in the colours of the theme, and a theme
  change recolours them at once. Other file types take the Papirus icon in
  grey. To use the icon theme alone, in its own colours, put
  `icons = "theme"` in `~/.config/nirufm/config.toml`.

Folders that other programs open ("show in folder") open in NIRUFM too.

## Photos and music from a home server

A home server that shares its photos and music over NFS (the owner's is
nifelheim) shows up on every NIRUX computer as a folder, with nothing to log
in to and no web app in between:

    nirux media set nifelheim

writes `~/.config/nirux/media.toml`, installs the NFS client (nfs-common on
Debian, nfs-utils on Arch, nfs-utils and autofs on Void) and sets up the
mount (it asks for your password once). The server's share appears at
`/mnt/nifelheim`, read-only:

- **NIRUFM** gets a **Photos on nifelheim** place under Network in the side
  bar (`/mnt/nifelheim/photos`).
  Thumbnails come ready-made from the server (a freedesktop shared thumbnail
  repository, `.sh_thumbnails` in each photo folder), so a month of photos
  shows at once; the gallery has year and month headings, and the viewer
  shows the date the photo was taken and, when the photo has one, the place
  as coordinates. Folders on the server are read in the background: a slow or
  absent server never freezes the window.
- **NPLAY** and **NIRUAMP** add the music folders (`/mnt/nifelheim/music`
  by default) to the library (`nirux_media = off` in NPLAY's `config.ini`
  leaves them out). When the server is away the tracks stay in the library,
  NIRUAMP's Settings say "music on nifelheim: offline, tracks kept", playing
  one says so at once, and the next scan picks everything up again when the
  server is back ([Extras](12-extras.md)).

The share is mounted when a program first looks inside it and let go after ten
idle minutes. Nothing waits for it at boot or login; when the server does not
answer, opening the folder gives up after about ten seconds with an error, and
the bar and `nirux checkup` never look at network folders.

```toml
# ~/.config/nirux/media.toml
[media]
server = "nifelheim"          # name or address; empty = off
# mount = "/mnt/nifelheim"    # default: /mnt/ + the server's first name label
#                             # (/mnt/media for an address)
# photos = ["photos"]         # folders below the mount for NIRUFM's Photos place
# music = ["music"]           # folders below the mount for NPLAY's library
```

| Command | What it does |
|---|---|
| `nirux media` | The setting, whether the share is mounted now and whether the server answers |
| `nirux media set SERVER [--mount PATH]` | Turn it on (or change the server); `PATH` must be under `/mnt` or `/media` |
| `nirux media off` | Remove NIRUX's mount again |

`nirux update` keeps the mount in step with the file, so editing
`media.toml` by hand and running `nirux update` works as well. `nirux doctor`
reports a server that is set but not mounted.

## Send to phones: LocalSend

NIRU Share speaks the LocalSend protocol (NIRUSHARE 0.5 or newer). Phones and
computers with the free LocalSend app (Android, iPhone, Windows, macOS, Linux)
can send files, folders and text to NIRUX, and NIRUX can send to them, without
a cloud service and without the LocalSend app on the NIRUX side. Everything
stays on the local network.

**Turn it on.** It is off until you turn it on: NIRUSETTINGS, System,
*LocalSend (NIRU Share)*, *Receive with LocalSend*; or *Receive with LocalSend*
in the Share view of the launcher (`nirulauncher --share`); or
`nirushare localsend on` in a terminal. The computer then appears in
LocalSend's list on the phone under its host name (*Name others see* changes
it).

**Receive.** Pick the computer in LocalSend on the phone and send. A device
you have not accepted before is asked about in a notification: *Accept*,
*Always accept from …* or *Decline* (after two minutes it counts as declined).
Files go to `~/Downloads` (or the folder you chose), never overwrite one
another (`name (1).ext`), and land in the NIRU Share inbox, where a notification
opens them. A text message is shown in a notification; *Copy* puts it on
the clipboard.

**Who may send** (*Accept transfers*):

| Choice | Known devices | Other devices |
| --- | --- | --- |
| known devices directly (default) | accepted at once | asked in a notification |
| ask every time | asked | asked |
| known devices only | accepted at once | declined without asking |

A known device is recognised by its certificate fingerprint, not by its name,
so another phone cannot pose as yours by taking its name. A *PIN* can be
required on top: the phone asks for it, and three wrong tries block that
device for ten minutes. `nirushare localsend known` lists the known devices,
`nirushare localsend known remove NAME` forgets one.

**Send.** The launcher's Share view lists every LocalSend device nearby as
*Share clipboard with NAME* (or the pending screenshot or recording, when the
view was opened from NIRUSHOT or NIRUCLIP). LocalSend must be open on the
phone; the receiver accepts as usual. From a terminal:

```sh
nirushare localsend devices --scan        # who is nearby (LocalSend open)
nirushare localsend send --to Pixel photo.jpg Album/
nirushare localsend send --to Pixel --text 'the wifi password is in the note'
nirushare localsend send --to Pixel --clipboard
nirushare localsend status                # on or off, name, folder, port
```

`--to` takes a device name or its fingerprint; `--pin` answers a receiver that
asks for a PIN.

**Firewall.** LocalSend uses TCP and UDP port 53317. With the firewall on
(NIRUSEC), `nirux update` allows both from the local network only (the rule
comment is `LocalSend`) when LocalSend is on in NIRU Share or the LocalSend
app is installed (NIRUX 0.15.96); the nightly update only reminds you, and
`nirux doctor` says when LocalSend runs but the firewall blocks the port. Over Tailscale it works already, but phones find the
computer only on the same local network.

**The LocalSend app as well.** While the stock LocalSend app runs on this
computer it owns port 53317, and NIRU Share pauses its own LocalSend service
until the app is closed (`nirushare localsend status` says *paused*). Both can
stay installed. `nirux remove localsend` removes the app when NIRU Share is
enough.

Settings are in `~/.config/nirushare/localsend.toml` (written by NIRUSETTINGS
and `nirushare localsend set KEY VALUE`): `enabled`, `alias`, `accept`
(`known`, `ask`, `known-only`), `pin`, `folder`, `max_size_mb` and `https`. The
certificate the devices recognise is kept next to it; delete
`localsend-cert.der` and `localsend-key.der` to get a new identity (the phones
then ask again).

## Pictures and PDFs: NIRUEDITVIEW

Photos and PDFs open in **NIRUEDITVIEW**, from NIRUFM, the launcher or any
program (`nirueditview FILE` in a terminal; a folder opens its gallery). It
follows the theme, uses a few tens of megabytes and shows every key with `?` or
`F1` (only the keys of the kind of file that is open).

- **Look through:** the arrows (or a click at the left or right edge) turn to
  the next picture in the folder, already decoded in the background. The
  wheel zooms at the pointer, `0` fits, `1` is actual size, a drag moves
  around, a double click or `F` goes full screen. Photos are turned upright
  from their camera data and animated GIFs play.
- **Gallery and slideshow:** `G` shows the folder as thumbnails (shared with
  NIRUFM); `S` or `F5` starts a slideshow in full screen, `Space` pauses and
  `+` `-` set the pace. `O` sorts by name, date or size, `I` shows the size,
  the date taken and the camera, `Delete` moves a file to the trash after
  asking, `Ctrl+C` copies the picture.
- **Simple edits:** `R` rotates, `H` mirrors, `C` crops (drag a frame,
  `Enter`), `P` pen, `A` arrow, `B` box, `T` text, `X` pixelates faces or
  number plates, `K` changes the ink, `Ctrl+R` resizes and `Ctrl+Z` undoes.
  `L` changes brightness (`Up`, `Down`) and contrast (`Left`, `Right`), and
  `Z` straightens a photo (`Left`, `Right` turn it over a grid, `Enter` cuts it
  straight); both can be undone. `Ctrl+S` saves a copy beside the original
  (`photo-edited.jpg`); `Ctrl+Shift+S` replaces the original after asking.
  `E` saves a copy as JPG with a quality (`jpg 85`), PNG or WebP.
- **Privacy:** `I` warns in colour when a photo stores where it was taken
  (GPS). `Ctrl+L` saves `photo-private.jpg` without the location and the
  camera details; the picture itself is copied unchanged and stays upright.
- **More picture edits:** `Shift+A` enhances light, contrast and colour in
  one key. `Shift+L` changes saturation (`Up`, `Down`) and warmth (`Left`,
  `Right`), `D` blurs (`Left`) or sharpens (`Right`), `W` puts a watermark
  (type a text, or drop a logo picture on the window; `Left` `Right` choose
  the corner, `Up` `Down` the size, `PgUp` `PgDn` the strength) and
  `Shift+F` a frame (width and colour). Each is shown before `Enter` makes
  it. `Shift+C` is a colour picker: a click copies the colour as `#rrggbb`.
- **HEIC, AVIF and camera RAW:** phone photos (HEIC, HEIF, AVIF) and RAW
  files (DNG, CR2, CR3, NEF, ARW, ORF, RW2, RAF and more) open like any
  photo. Edits of them are saved as JPEG.
- **Many pictures at once:** `M` marks a picture (`Ctrl+A` all, `Ctrl+click`
  in the gallery), `Ctrl+B` (or `B` in the gallery) opens the batch: resize,
  convert (JPEG with a quality, PNG, WebP), rename by a pattern (`{name}`,
  `{n:3}`, `{date}`), leave out the location, write photos upright, or make
  one PDF of them. It runs in the background (`Esc` stops it) and writes to
  a new folder `batch-DATE` beside the pictures, so the originals stay and
  undoing is removing that folder. In NIRUFM, right-click pictures for
  "Batch edit pictures…" and "Make one PDF of them".
- **Recent files and printing:** `Ctrl+O` lists the files opened lately (also
  shown when NIRUEDITVIEW starts without a file), and a PDF opens on the page
  it was left on. `Ctrl+P` prints a picture or a PDF: printer, pages and
  copies.
- **Wallpaper:** `Shift+W` makes the picture the desktop wallpaper through
  NIRUWALLPAPER.
- **Find and copy in a PDF:** `Ctrl+F` or `/` finds text: every match is highlighted,
  `Enter` goes to the next and `Shift+Enter` to the one before. Hold `Shift`
  and drag over text, then `Ctrl+C` copies it. A scanned PDF has no text
  until it is made searchable (`M`, then `O`).
- **Notes and marks on a PDF:** `H` highlights, `U` underlines and `Shift+X`
  strikes out text (drag over it, or choose it first with `Shift`), `N` puts
  a sticky note where you click, `Shift+D` draws freehand, `K` changes their
  colour. `A` lists them: `Enter` goes to one, `E` changes its text, `Delete`
  removes it. They are standard PDF annotations that every PDF program shows.
  `Ctrl+S` saves `form-annotated.pdf` beside the original.
- **Redact a PDF:** `R` and a drag over what must go (or choose text, then
  `R`; or find it with `Ctrl+F`, then `M` and `R` for every place). `Ctrl+S`
  asks, then saves `form-redacted.pdf` where it is really removed, not just
  covered: the pages with a black box become pictures, and their other text
  is read again so it can still be found.
- **PDF tools** (`M`): `O` makes a scan searchable (OCR, Swedish and
  English), `C` a smaller copy, `L` a copy locked with a password, `I` and
  `J` every page as a PNG or JPEG picture. A PDF locked with a password asks
  for it when it opens. `B` shows the outline (bookmarks), a click follows a
  link (web links open in the browser) and `2` shows two pages side by side.
- **Without the window:** `nirueditview batch`, `topdf`, `pages`, `ocr`,
  `compress`, `lock`, `redact` and `print` do the same in a terminal
  (`nirueditview --help`).
- **Fill in a PDF form:** a form opens with its fields softly lit up
  (required ones in red). Click a field and type; `Tab` and `Shift+Tab` go on
  in the PDF's order and `Ctrl+Enter` to the next empty field. Check boxes
  tick with a click or `Space`, lists open under the field. On a flat PDF or
  a scan, `E` shows the fill bar: click anywhere and type. Text snaps onto
  the line you clicked, into a box, and one character per box in a row of
  boxes; `X` (or the bar's ✓ ✗ ●) ticks a box with a click. Everything stays
  editable (click a text to change it, drag, `Delete`), and `Ctrl+Z` and
  `Ctrl+Y` undo and redo every step.
- **My details** (`Ctrl+D`): your name, address, phone, e-mail,
  personnummer and so on, kept only on this computer in
  `~/.config/nirueditview/details.toml` (mode 600). A field that asks for one
  shows it underneath (a click or `Ctrl+Space` puts it in), and
  `Ctrl+Shift+D` fills every empty field they fit.
- **Save a filled form:** `Ctrl+S` saves `name (filled).pdf`, still
  fillable; `Ctrl+Shift+S` saves `name (filled, locked).pdf` with the values
  drawn into the pages. The original is never changed. The bar's Save menu
  also makes a flat form fillable (`name (fillable).pdf`). XFA forms (Adobe
  Reader only) are not supported; type on their pages instead.
- **PDF pages:** `P` shows every page. `R` turns a page, `Delete` removes it,
  `Shift` and the arrows move it, `M` adds another PDF at the end (or drop one
  on the window), `E` saves some pages (`2-5`) as a new file, `Ctrl+Z` undoes
  and `Ctrl+S` saves `form-pages.pdf`. The original is never changed.
- **Sign a PDF:** `S` puts your signature on the page with one click,
  settled on the signing line under the pointer, and `Shift+I` your
  initials (`Ctrl+E` then puts them on every page). The first time you draw
  them with the mouse, the touchpad, a pen or a finger (or drop a picture);
  they are kept in `~/.local/share/nirueditview/` (mode 600). `D` puts
  today's date (`2026-12-22`; `D` on a date changes its format), `Shift+P` a
  picture, `Shift+T` sets the font, size, colour (black or blue) and
  alignment. Drag to move, drag the corner to resize, `Delete` removes, and
  `Ctrl+S` saves `name (filled).pdf` beside the original, which is left as
  it was. The signature is a picture on the page, like a scanned one, not a
  cryptographic signature.

NIRUX makes NIRUEDITVIEW the viewer for photos (JPEG, PNG, GIF, WebP, BMP,
TIFF, and HEIC, HEIF and AVIF when nothing else opens them) and PDFs once; what opened them before is written in
`~/.local/share/nirux/viewer-default`. To choose another viewer later, use
"Open with" in NIRUFM or `xdg-mime default other.desktop image/jpeg`; NIRUX
keeps that choice.

## The terminal: NIRUTERM and NIRUPROMPT

`Super+Enter` opens **NIRUTERM**, the NIRUX terminal, and `Super+Shift+Enter`
opens kitty. NIRUTERM opens in about 40 ms, uses 12 to 25 MB, follows the
theme live and shows pictures with `niruterm icat FILE` (or `icat FILE`).
Ctrl+Shift+C and Ctrl+Shift+V copy and paste, Ctrl+Shift+N opens a window in
the same folder (the folder the shell or the program in front is in), Ctrl+click
opens a link.

- **Paste protection:** a paste that would run at once (it has a line break and
  the program does not take bracketed paste) or that contains `sudo`, `su`,
  `doas`, `pkexec`, `run0` or a download piped into a shell waits in a box that
  shows its first lines: `Enter` pastes, `Esc` (or `Ctrl+C`) cancels. Ordinary
  single lines paste at once. `paste_protection = false` in
  `~/.config/niruterm/config.toml` turns it off.
- **Ligatures:** `ligatures = true` joins operators such as `->`, `!=` and `=>`
  in programming fonts that have them (off by default; letters are never joined).
- **The scratchpad terminal remembers its folder** across restarts and logins
  (`remember_folder = false` turns it off; only the path is kept, in
  `~/.local/state/niruterm/scratchpad-folder`).

- **Search the history:** `Ctrl+Shift+F` opens a search bar and highlights every
  match; `Enter` (or `Up`) goes to the one above, `Shift+Enter` (or `Down`) to
  the one below, `Esc` closes. Lower case matches either case.
- **Jump between commands:** `Ctrl+Shift+Up` and `Ctrl+Shift+Down` go to the
  previous and next prompt, and `Ctrl+Shift+G` copies the last command's
  output. This works in fish, and in bash after `niruprompt install bash`.
- **Open with the keyboard:** `Ctrl+Shift+E` puts a letter on every link and
  file path on the screen; type it to open it. `file.rs:42` opens in your
  editor at that line (`editor = "nvim"` in `~/.config/niruterm/config.toml`,
  else `$VISUAL` or `$EDITOR`). A capital letter types the text at the prompt.
- **Long commands:** a command that ran for 10 seconds or more and ends while
  the window is not in focus sends a notification, "Command finished" or
  "Command failed". `notify_after = 30` changes the time and `0` turns it off.
  A bell in a window that is not in focus marks its workspace in the bar.

To swap them back, set
`terminal = ["kitty"]` and `terminal_alt = ["niruterm"]` under Programs in
`~/.config/niruwm/config.toml`.

NIRUTERM starts the same shell as kitty, fish in NIRUX. As you type, fish
suggests the rest of a command from your history in grey: the Right arrow (or
Ctrl+F) takes it, Alt+Right takes one word. Tab completes commands, options
and file names, and ignores upper and lower case when nothing matches
exactly; Tab twice shows a menu. The Up arrow searches the history for what
you have typed so far, and Ctrl+R searches all of it. Everything that
started in kitty (autostart, the scratchpad, key bindings) starts in NIRUTERM.

**NIRUPROMPT** draws the fish prompt and works in bash too:

```sh
niruprompt styles                 # preview: nirux, runes, ascii, powerline, minimal, c64
niruprompt style runes            # choose one
niruprompt alias add gs git status   # an alias for bash and fish
niruprompt install bash           # the prompt, aliases and a large shared history in bash
```

**Icons in the prompt.** NIRUTERM draws in Nirufont Mono (`ligatures = true` takes Nirufont Mono Lig; a `font` you set wins) and tells the programs in it whether its font has the Nirufont icons (`NIRUFONT_ICONS=1` or `0`). The nirux, powerline and minimal styles then show icons for the git state (branch, staged, changed, untracked, conflict, ahead and behind, stash), a read-only folder, the exit status, jobs, SSH, root and a Python venv. `icons = "auto"` (the default) in `~/.config/nirux/prompt.toml` shows them only where the terminal says it can; elsewhere (kitty, SSH, the console) the prompt keeps its plain look. `niruprompt icons nirufont` always shows them, `niruprompt icons classic` never; `NIRUPROMPT_ICONS` overrides it for one shell. `git_untracked = false` skips counting untracked files in very large work trees.

## The login banner and the terminal greeting

**NIRUGREET** (`nirugreet`, part of NIRUTERM) greets you with the machine's
name and how it is doing. It comes in two sizes:

- **The login banner** (full) at a login on the console or over SSH, both
  OpenSSH and Tailscale SSH, in bash, zsh and fish: the name in large
  letters, the type or a tagline of your own, then the system (OS and
  kernel), uptime and load, temperature (and fan), memory, the disks (`/`
  and real mounts such as `/home` or `/srv`), the LAN and Tailscale
  addresses, the battery (charge and health), the NIRUX version, and *all
  well* or the warnings.
- **The terminal greeting** (compact, two lines) when a NIRUTERM window
  opens, and in a new kitty window through the shell:

```
▐OTHALA▌ WORKSTATION · NIRUX 0.15.66 · READY.
Debian 13 · up 3d 9h · load 1.20 · 52°C · mem 37% · / 28% · ● all well
```

It is shown once and never where it would be in the way: not for commands
over SSH (`ssh host cmd`), scp, sftp, rsync, git or NIRUVAULT, not in a
shell started inside another one, not in tmux or screen, not in the
scratchpad or the dropdown terminal, and not in a window started to run a
command. Under about 70 columns the full banner becomes the compact one; on
the Linux console it uses plain ASCII, and `NO_COLOR` turns the colours off.
It reads only local files and never the network; it draws in about a
millisecond.

There are three name styles:

- **RETRO** (the default): the name in a chunky pixel font, a home computer
  header such as `**** NIRUX OTHALA ****` with the real RAM and cores, thin
  raster bars and `READY.`. Its colours follow the theme, or *classic*
  (light blue on blue).
- **RUNES**: the name in shadowed block letters and in Elder Futhark under it.
- **TEXT**: the name in plain block letters.

RETROMODE always uses its own retro greeting.

**Warnings** show in amber or red: failed services (systemd, or runit on
Void), a reboot that is due (a new kernel), a disk nearly full, a battery
below 70 % of its design capacity, a newer NIRUX than the installed one,
and whatever a server writes to `/run/nirux/health` (lines starting with
`warn:` or `bad:`). The slow checks run every ten minutes in the background
(`nirugreet-refresh`), so a login never waits for them.

**Settings.** NIRUSETTINGS > *Terminal & login* has them all, with a preview
of each style (`p`). The look is the machine's: the name style, the RETRO
colours, the machine type (found by itself: a battery makes a laptop, no
display manager a server, anything else a workstation; or set it), a tagline
of your own (such as *realm of mist and ice*), the login banner on or off
and Show warnings. They live in `/etc/nirux/greet.toml`, are never synced
between machines, and are written through `nirux banner sync`. The greeting
of a new terminal window is yours: `greeting = "compact"` (the default),
`"full"` or `"off"` in `~/.config/niruterm/config.toml`.

```sh
nirux banner                  # the login banner now
nirux banner --compact        # the terminal greeting
nirux banner preview          # every style, full and compact
nirux banner set style runes  # then: nirux banner sync
nirux banner set tagline "realm of mist and ice"
nirux banner status
```

A machine without NIRUX (a server) can have the banner alone:
`sudo tools/greet-install.sh --type server --tagline "..."` from the
NIRUTERM repository installs `nirugreet`, the login hooks and the timer.

## RETROMODE: the terminal as a home computer

`Super+Ctrl+R` (or `nirux retromode`, or *RETROMODE* in the launcher) opens
NIRUTERM on the whole screen as an 8-bit home computer of the early eighties:
a light blue border, light blue text on blue, a blinking block cursor, and
`READY.` when a command has finished. The start screen shows this machine's
memory and free memory. `Super+Ctrl+R` again (or `EXIT`) closes it. The
first profile is `c64`; a bare `nirux retromode` opens the one used last.

The characters are NIRUPIX 8, a NIRUX 8x8 pixel font with upper and lower
case, at a whole-number scale picked from the screen height (about 30 rows;
the columns fill the width). `Ctrl+Plus` and `Ctrl+Minus` change the scale,
`Ctrl+0` picks it again. The CRT look adds scan lines and a soft glow; an
idle screen uses no CPU, only the cursor blinks.

Your own shell (fish, with your configuration) runs everything you type.
These commands are RETROMODE's own, in any case:

| Command | |
|---|---|
| `MUSIC ON` / `MUSIC OFF` / `MUSIC NEXT` | SID tunes from `~/Music/SID` with sidplayfp; they stop when the screen locks and when RETROMODE closes |
| `LOAD "$",8` | This folder as a disk directory |
| `LOAD "NAME",8` | Go into a folder |
| `LIST` / `RUN` / `RUN 20` | The commands typed so far as lines 10, 20, 30; run the last one, or line 20, again |
| `POKE 53280,X` / `POKE 53281,X` / `POKE 646,X` | Border, background and text colour (0 to 15), kept for next time |
| `RETRO RESET` | The first colours again |
| `SYS 64738` | A cold start: the start screen |
| `HELP` / `EXIT` | The commands; back to NIRUX |

Settings: Appearance, RETROMODE in NIRUSETTINGS, or
`~/.config/niruterm/retromode.toml`:

```toml
profile = "last"        # or c64
scale = 0               # 0 picks it from the screen height
crt = true              # scan lines and glow
music_on_start = false  # MUSIC ON as it opens
music_folder = "~/Music/SID"
```

## Read this manual

```sh
nirux manual             # the table of contents (or Super+Shift+F1)
nirux manual lock        # a chapter
nirux manual scratchpads # a heading
nirux manual --list      # all chapters
```

It opens in NIRUNOTE when that is installed, else in your default viewer, else in
`less`. The manual installed with each release matches the installed programs and
works offline. From the launcher: NIRU Actions, type *manual*. See
[Command reference](16-commands.md#reading-this-manual).

## Where things are

| Path | What |
|---|---|
| `~/.config/niruwm/config.toml` | Window manager, bar, keys, idle, wallpaper |
| `~/.config/niruwm/appearance.toml` | Fonts, colours, spacing (optional) |
| `~/.config/niruui/lock.toml`, `screensaver.toml` | Lock screen and screensaver |
| `~/.config/nirux/` | Sounds, fleet, sync and snapshot settings |
| `~/.local/share/nirux/current` | The active program generation |
| `~/.local/state/niruwm/session.log` | Session and window manager log |

All files and keys are in [Configuration reference](14-configuration-reference.md).

## See also

- [Windows and layouts](02-windows-and-layouts.md)
- [The launcher](05-launcher.md)
- [Keeping NIRUX up to date](11-updates.md)
- [Troubleshooting](13-troubleshooting.md)
