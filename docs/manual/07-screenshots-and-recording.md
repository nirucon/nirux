# Screenshots and recording

NIRUSHOT takes screenshots, lets you annotate them, picks colours from the screen and copies text from it (OCR). NIRUCLIP records the screen, a region or the camera, with microphone and desktop audio. This chapter covers the keys, the review window, the colour picker, OCR and recording.

## Take a screenshot

| Keys | Captures |
|---|---|
| `Print` | A region you drag out |
| `Super+Print` | The whole screen (all monitors) |
| `Super+Shift+Print` | The active window |

The capture is copied to the clipboard at once, then the review window opens. Even if you cancel the review, the original stays pasteable and no file is written.

From a terminal:

```sh
nirushot --region                          # select a region (the default)
nirushot --window                          # the active window
nirushot --full                            # all monitors
nirushot --region --delay 3                # wait three seconds first
nirushot --full --copy                     # clipboard only, no review
nirushot --region --save ~/Pictures/shot.png
nirushot --full --save shot.png --review   # save to that path from the review
nirushot --no-notify                       # no notification after saving
```

Without `--copy` or `--save` the capture opens in review. `--save PATH` writes that file, `--copy` skips review, `--review` opens review anyway.

The region selector draws a thick amber border. `Escape` in the selector cancels without a capture.

## Review and annotate

The review window is a centred floating window on the monitor that holds the capture. It takes the keyboard focus but grabs nothing, so the screen lock can always take over; the review stays open underneath with your edits.

| Keys | Action |
|---|---|
| `c`, then drag | Crop |
| `r`, then drag | Rectangle |
| `a`, then drag | Arrow |
| `m`, then drag | Opaque black mask |
| `h`, then drag | Highlight (everything outside is dimmed to 50 %) |
| `t`, then click | One line of text; `Enter` places it, `Escape` cancels |
| `1` to `6` or the swatches | Colour: theme focus colour, red, yellow, green, white, black |
| `w` or the picker | Thin, medium or thick stroke (S/M/L text size with the text tool) |
| `v` | View/pan mode: drag the image |
| Middle-drag, or hold `Space` and drag | Pan with any tool |
| Mouse wheel, `+`, `=`, `-` | Zoom |
| `0` or `f` | Fit |
| `Ctrl+Z` | Undo |
| `Ctrl+Shift+Z` or `Ctrl+Y` | Redo |
| `Delete` | Remove the last annotation (undoable) |
| `s`, `Ctrl+S` or `Enter` | Save and copy |
| `y` or `Ctrl+C` | Copy without saving |
| `o` | Copy the text in the image as shown (OCR); the review stays open |
| `u` | Share with NIRUSHARE (devices, or Discord webhooks after a preview) |
| `Escape` | Discard (first cancels a drag in progress) |

Saved screenshots go to `~/Pictures/Screenshot-YYYY-MM-DD_HH-MM-SS.png`; an existing name gets `-2`, `-3` and so on. Saving or copying an edited image replaces the clipboard with the edited version. After saving, a notification offers Open, Copy and Show in folder (when `notify-send` supports actions).

Editing is non-destructive: every crop, mark and text is an operation over the untouched capture, with up to 100 undo steps. The mask is always opaque black, never a blur, because a blur can leak what is underneath.

## Pick a colour from the screen

Press `Super+Ctrl+C` (or run `nirushot pick`). The screen freezes, and a loupe next to the pointer shows the 11x11 pixels around it magnified ten times, with a crosshair and the value.

| Keys | Action |
|---|---|
| Mouse | Move the crosshair |
| Arrow keys | Move one pixel |
| `Shift`+arrow keys | Move ten pixels |
| `Tab` / `Shift+Tab` | Format: `#rrggbb`, `rgb(r, g, b)`, `hsl(h, s%, l%)` |
| Left click, `Enter` or `Space` | Pick |
| `Escape` or right click | Cancel |

The value is printed, copied and shown in a notification. The last ten colours are kept in `~/.local/state/nirushot/colors.json`; see them with `nirulauncher --colors` (`Enter` copies the hex value).

```sh
nirushot pick --format hsl     # start in hsl() instead of #rrggbb
nirushot pick --no-copy --no-notify --no-history
```

The picker gives up after 60 seconds without input, never opens over a lock, and exits 0 after a pick, 1 when cancelled, 2 on an error.

## Copy text from the screen (OCR)

Press `Super+Ctrl+O` (or run `nirushot ocr`). The screen freezes; drag over the text. `tesseract` reads it in Swedish and English, and the text is copied. The notification shows the first line and the character count, with **Copy again** and **Undo** (puts back what the clipboard held before) where the notification daemon supports actions. `Escape` or a right click cancels.

In the review window, `o` does the same for the image as you edited it (after crops and masks).

```sh
nirushot ocr --check                    # tesseract version, installed and missing languages
nirushot ocr --languages swe+eng --psm 6
nirushot ocr --geometry 800x200+100+100 # a fixed region, for scripts
nirushot ocr --image page.png           # read a file, no screen
```

NIRUX 0.12.245 installs tesseract with Swedish and English data on Debian, Arch and Void. Nothing leaves the machine: the region is written to a private temporary directory and removed right after.

Optional settings in `~/.config/nirushot/config.toml`:

```toml
[ocr]
languages = "swe+eng"   # tesseract codes joined with +
psm = 3                 # page segmentation; 6 suits one block, 7 one line
keep_newlines = true    # false joins everything into one line
```

| Key | Default | Meaning |
|---|---|---|
| `languages` | `"swe+eng"` | OCR languages |
| `psm` | `3` | tesseract page segmentation mode, 0 to 13 |
| `keep_newlines` | `true` | Keep line breaks in the copied text |

If OCR misreads small or styled text, select tighter or try `psm = 6` or `psm = 7`. Without the `swe` data, å, ä and ö come out wrong; `nirushot ocr --check` tells you.

The capture sound is switched with `nirux sounds toggle screenshot` (see [10-sound-notifications-studio.md](10-sound-notifications-studio.md)).

## Record the screen

NIRUCLIP is alpha: recording, pause/resume and recovery work, but `--window` records a fixed rectangle (`--window-id` records one window's own content) and camera/audio results depend a lot on the hardware.

NIRUWM has no default recording key. Start a recording from:

- the capture view: `nirulauncher --clip` (also a middle click on the bar's `recording` module);
- a terminal, with `niruclip`.

The capture view offers Full screen, Region, Webcam only, the four camera corners, Sound only, Tutorial, Draw on screen, Replay buffer on/off, Save replay, Video tools, Video editor, your saved profiles, Stop, Check camera, Camera preview, MP4/GIF export, Share and Recover. Its recordings start with a 3-second countdown.

While recording, the bar's `recording` module shows `● rec MM:SS` (`○ paused MM:SS` while paused). Right-click it to stop and save.

```sh
niruclip --full --audio mic               # full screen and microphone
niruclip --region --audio both            # drag a region; microphone and desktop audio
niruclip --full --webcam corner --corner bottom-right --webcam-size large
niruclip --webcam-only --audio mic        # camera only
niruclip --window-id 0x1a00003 --audio mic --webcam corner --webcam-size tiny
                                          # one window's content, also when covered
niruclip --profile screen-camera
niruclip --pause
niruclip --resume
niruclip --stop
niruclip --status                         # add --json for scripts
```

`--full` records the primary RandR output (`--screen OUTPUT` picks another). Recordings go to `~/Videos/NIRUCLIP-YYYY-MM-DD_HH-MM-SS.mkv` (or `--output PATH`, or the `NIRUCLIP_OUTPUT` directory). Existing files are never overwritten.

To get a key, add a binding to `~/.config/niruwm/config.toml`, for example:

```toml
[[keys]]
keys = "super+alt+r"
action = "shell niruclip --stop"
description = "Stop and save the NIRUCLIP recording"
```

Check that the key is free first with `Super+F1` and `Ctrl+R`.

## Tutorials, drawing and the replay buffer

*(NIRUCLIP 0.16)*

```sh
niruclip --profile tutorial                  # screen + mic, shortcuts and clicks shown, zoomed copy
niruclip --full --show-keys --show-clicks    # keys you press and your clicks on the screen
niruclip --full --zoom-clicks                # also NAME-zoom.mp4 that glides in where you click
niruclip --audio-only --audio mic            # sound only, a podcast: NAME.mka
niruclip --annotate                          # draw on the screen
niruclip --replay start                      # keep the last 30 s
niruclip --replay save                       # write them to a file
niruclip --replay stop
niruclip --blur-background ~/Videos/talk.mkv # NAME-blur.mp4 with the background blurred
```

**Keys and clicks.** `--show-keys` shows the keys you press in a small pill at the bottom of the screen, so they are in the recording. `shortcuts` (the default value) shows only combinations with Ctrl, Alt or Super and keys such as Enter, Tab, Escape and the arrows, never what you type in a text; `all` shows everything. `--show-clicks` draws a short ring where you click. Nothing else changes: clicks go through to the window below.

**The input log.** Every screen recording also gets `NAME.input.json` beside it: the cursor, the clicks and the shortcuts on the recording's own clock. The editor's auto zoom (`G`) uses it; `--no-input-track` (or `track_input = false`) turns it off.

**Draw on the screen.** While recording, `Super+Alt+A` opens a drawing layer (also `niruclip --annotate`, with or without a recording):

| Key | Action |
|---|---|
| drag | draw |
| `1` to `6` | colour: accent, red, amber, green, white, black |
| `P`, `A`, `R`, `E` | pen, arrow, rectangle, ellipse |
| `+`, `-` | wider, thinner |
| `Z`, right click | undo |
| `C` | clear |
| `Esc` | keep the drawing, give the mouse back |
| `Q` | clear and close |

`Super+Alt+A` again draws more. The layer closes when the recording stops. NIRUCLIP grabs the key only while a recording runs; `annotate_key` in `~/.config/niruclip/config.toml` changes it (`""` grabs nothing).

**Sound only.** `--audio-only` records no picture: the microphone (treated for speech: rumble filter, light noise reduction, de-essing and gentle compression, with the raw track kept), the desktop, or both. The built-in profile `podcast` does it with the microphone. `--voice off` keeps the microphone untreated.

**Replay buffer.** Off until you start it. `niruclip --replay start` keeps the last 30 seconds of the screen and the desktop sound in a small ring under `~/.cache/niruclip`; `Super+Alt+Print` (while it runs) or `niruclip --replay save` writes them to `~/Videos/NIRUCLIP-replay-DATE.mkv` without encoding again, and `niruclip --replay stop` ends it and removes the ring. `--replay-seconds 5..300` and `--replay-audio none|mic|desktop|both` (or `replay_seconds`, `replay_audio` and `replay_key` in the config) change it. The capture view has *Replay buffer on/off* and *Save replay*.

**Background blur.** `--camera-blur` makes, after saving, a copy `NAME-blur.mp4` where what is behind you on the camera is blurred; `niruclip --blur-background FILE` does it for any recording or camera video. A small person model built into NIRUCLIP finds you, on the CPU; nothing is downloaded or sent anywhere. The blur is not live: the recording itself keeps the camera on its own track, and the copy is made in the background.

## Video tools

*(NIRUCLIP 0.16)* Quick jobs without opening the editor: `niruclip tools` (the **NIRUCLIP Video Tools** menu entry, *Video tools* in the capture view, or *Open with* in NIRUFM) opens a small window: open or drop a file, pick a tool, mark a part with `I` and `O`, and press Enter. Jobs run in the background with a notification at the end, and continue when the window closes. The same tools work in a terminal:

```sh
niruclip tool trim film.mp4 --from 1:05 --to 2:30          # lossless, starts at a keyframe
niruclip tool trim film.mp4 --from 1:05 --to 2:30 --exact  # to the frame
niruclip tool compress film.mp4 --size 25M                 # under 25 MB
niruclip tool convert film.mkv --to mp4
niruclip tool audio film.mp4 --format mp3                  # the sound only
niruclip tool rotate phone.mp4 --by auto                   # fix a phone video's turn
niruclip tool gif film.mp4 --from 4 --to 9 --width 480
niruclip tool merge a.mp4 b.mp4 c.mp4
niruclip tool speed film.mp4 --factor 2 --mute
```

Results go next to the source with a describing name (`film-trim.mp4`, `film-25MB.mp4`); a file is never overwritten. `niruclip tool --help` lists every option.

## Recording options

| Option | Values |
|---|---|
| Mode | `--full` (default), `--region`, `--window`, `--window-id ID`, `--webcam-only` |
| `--audio` | `none`, `mic` (default), `desktop`, `both` |
| `--mic` | A source name, part of its description, or `default` |
| `--mic-channels` | Inputs of a multichannel interface: `3` (mono), `1,2` (stereo pair) or `all` |
| `--webcam` | `off`, `corner`, `only` |
| `--corner` | `top-left`, `top-right`, `bottom-left`, `bottom-right` |
| `--webcam-size` | `tiny`, `small`, `medium` (default), `large`: 16, 20, 26 or 34 % of the video height |
| `--camera-preview` | Keep a small live picture of the camera for a presenter view (NIRUPRES Talk mode) |
| `--camera` | A device, or `auto` (a plugged-in camera, USB or dock, before the built-in one; infrared sensors skipped) |
| `--camera-shape` | `rounded` (default), `circle`, `rect` |
| `--camera-border` | `theme` (default), `none`, or `RRGGBB` |
| `--mirror`, `--no-mirror` | Mirror the camera (default: not mirrored, so text reads correctly) |
| `--camera-track` | `burned` (default: in the picture), `separate` (its own video track: the screen stays clean and the editor places the camera), `both` |
| `--preset` | `share` (default, up to 1080p), `small` (up to 720p), `quality`; never upscales |
| `--encoder` | `auto` (default: VAAPI when a probe succeeds), `software`, `vaapi` |
| `--countdown` | `0` to `10` seconds (default 3) |
| `--output PATH` | A file or directory |
| `--screen OUTPUT` | A connected RandR output |
| `--profile NAME` | A saved or built-in profile |
| `--no-notify` | No desktop notifications (also `NIRUCLIP_NOTIFY=0`) |
| `--audio-only` | Sound only, saved as `.mka` (`--voice on` or `off`) |
| `--show-keys` | `shortcuts`, `all`, `off` (default) |
| `--show-clicks` | Show each click as a ring |
| `--zoom-clicks` | After saving, a copy that zooms to the clicks (`NAME-zoom.mp4`) |
| `--camera-blur` | After saving, a copy with the camera background blurred (`NAME-blur.mp4`) |
| `--no-input-track` | No `NAME.input.json` cursor and click log |

`--audio both` mixes microphone and desktop audio at full level with a peak limiter that only acts when the sum would clip.

`--window-id ID` *(NIRUCLIP 0.14)* records the content of one X window (the id as `xdotool` or `xwininfo` print it, decimal or `0x` hex) instead of a part of the screen. It uses the X Composite extension, so no compositor is needed, and it records the window's own picture also while other windows cover it, on a hidden workspace or outside every screen. Camera, microphone, pause and resume and the camera recovery work as with the screen, on the same clock. A window that is resized later is fitted into the size it had at the start, with black bars; when the window closes the recording stops and is saved. NIRUPRES Talk mode records its slides this way.

## Choose the microphone

*(NIRUCLIP 0.6.0)*

```sh
niruclip --list-mics                       # input sources; * marks the system default
niruclip --list-mics --json
niruclip --full --audio mic --mic webcam   # this recording only
niruclip --full --audio both --mic UMC1820
```

`--mic` takes an exact source name, or a case-insensitive part of the description (`webcam`, `UMC1820`), or `default`. It applies to `--audio mic` and the microphone half of `--audio both`; the system default is never changed. The order of precedence is `--mic`, then the profile's `mic`, then the top-level `mic` in the config, then the system default.

If the chosen microphone is not there, NIRUCLIP records from the system default and says so in a notification during the countdown; it never refuses to record because of the microphone. `--status` shows which microphone was used.

### Inputs of a multichannel interface

An audio interface with more than two inputs (for example a Behringer UMC1820 with 18) records only its first two by default. Choose the inputs you want with `--mic-channels`, or `mic_channels` at the top of the config or in a profile:

```sh
niruclip --list-mics                                      # shows "18 channels: AUX0 AUX1 ..." per source
niruclip --full --audio mic --mic UMC1820 --mic-channels 3    # input 3 alone, as mono
niruclip --full --audio mic --mic UMC1820 --mic-channels 1,2  # inputs 1 and 2 as stereo, 1 left
```

Inputs are numbered from 1 like the labels on the interface. `all`, or no setting, records as before. With `--audio both` a mono input goes to both sides before the mix. The system default and the PipeWire routing are never changed. If the source has fewer inputs than asked for, NIRUCLIP says so and records the microphone as usual. `--list-mics` shows the channel hint only for sources with more than two channels, and `--status` names the inputs that were used.

In the launcher's Capture view (`nirulauncher --clip`) a **Mic inputs** row appears only when such an interface is present. `Enter` opens a list of all inputs, each input as mono and each pair (1+2, 3+4 ...) as stereo. The choice is remembered per interface in `~/.local/state/nirulauncher/clip-inputs.tsv` and passed to every recording started from the Capture view, including profiles that use that interface and set no `mic_channels` of their own. NIRUCLIP's config is never written.

NIRUIO's **In** tab shows a meter for every input of the interface and sets the inputs NIRUCLIP records for every recording: select the interface and press `n`. That writes `mic` and `mic_channels` at the top of `~/.config/niruclip/config.toml`; a profile with its own `mic_channels` still wins. See [NIRUIO](10-sound-notifications-studio.md#niruio-devices-programs-cameras-and-the-sound-doctor).

## Use the camera

```sh
niruclip --check-camera                       # is the picture usable?
niruclip --preview --camera-shape circle --mirror   # live preview of the overlay; q closes
```

The countdown and the running recording check the camera. They detect a privacy image (for example a crossed-out camera), a frozen picture, a camera that sends no frames, or one another program uses, and report it in a notification, in `--status`, in the bar (`· cam off`, `· cam !`) and in the launcher.

To see every camera, which program holds it, its formats and its controls (brightness, exposure, focus, white balance and the others it has), and a live preview, open NIRUIO's **Cameras** tab (`Super+Shift+A`, then `4`). `n` there makes the selected camera NIRUCLIP's default (`camera =` at the top of its config); the camera is only opened while the preview is on. See [NIRUIO](10-sound-notifications-studio.md#niruio-devices-programs-cameras-and-the-sound-doctor).

**Camera recovery.** If the camera is unplugged or stops sending frames:

- a screen recording continues without the camera at once and takes it back if it returns within 10 seconds;
- a camera-only recording waits up to 10 seconds, then saves what was recorded.

A camera that shows its firmware placeholder is closed and reopened in another mode (twice by default) before NIRUCLIP warns. The result is always one playable file; each switch shows as a short jump.

If the picture is a crossed-out camera or black, that is the camera's own privacy image: press the camera key (often `F10` on HP laptops), open the shutter or check the BIOS setting, then run `niruclip --check-camera`. "Camera is in use by ..." means a browser or video call holds it.

Recovery settings, at the top of `~/.config/niruclip/config.toml`:

| Key | Default | Meaning |
|---|---|---|
| `camera_reconnect_seconds` | `10` | Wait this long for a lost camera; `0` turns recovery off |
| `camera_stall_seconds` | `2` | No new frame for this long counts as lost (0.5 to 30) |
| `camera_reopen_attempts` | `2` | Reopens on a placeholder or frozen picture; `0` only warns |
| `camera_reopen_autosuspend` | `true` | Keep USB autosuspend off while reopening, when allowed without root |
| `camera_steady_framerate` | `false` | Turn the camera's dynamic exposure framerate off for a steady 30 fps in low light; leave off on HP 5MP laptop cameras, which then show their privacy image |

## Profiles

Built-in profiles:

| Profile | Captures |
|---|---|
| `screen-mic` | Full screen and microphone |
| `screen-camera` | Full screen with camera overlay and microphone |
| `camera-mic` | Camera only with microphone |
| `screen-desktop` | Full screen with desktop audio |
| `podcast` | Sound only: the microphone, treated for speech |
| `tutorial` | Full screen and microphone, shortcuts and clicks shown, a copy that zooms to the clicks |

Save the current options as a profile, list them, and use one:

```sh
niruclip --full --audio desktop --save-profile demo
niruclip --list-profiles
niruclip --profile demo
```

Profiles live in `~/.config/niruclip/config.toml`. Options on the command line override the profile.

```toml
schema = 1
default_profile = "screen-mic"   # used when no --profile is given
encoder = "auto"
mic = "default"

[profiles.demo]
description = "Custom capture profile"
mode = "full"                    # full, region, window, webcam-only
audio = "desktop"                # none, mic, desktop, both
mic = "UMC1820"                  # optional
mic_channels = "1,2"             # optional, multichannel inputs
webcam = "off"                   # off, corner, only
corner = "bottom-right"
webcam_size = "medium"
preset = "share"
countdown = 3
camera_shape = "circle"
camera_mirror = false
camera_border = "theme"

[profiles.screen-camera]         # same name as a built-in: changes only these keys
mic = "webcam"
```

`camera`, `camera_shape`, `camera_mirror` and `camera_border` can also be set at the top level as defaults for every recording. A `/dev/v4l/by-path/` device path keeps pointing at the same USB port.

## Export and share

```sh
niruclip --export mp4                 # MP4 next to the last recording, lossless and instant
niruclip --export mp4 --from 3 --to 9 # trimmed (re-encoded for an exact cut)
niruclip --export gif --from 3 --to 9 # 12 fps, up to 720 px wide, at most 30 s by default
niruclip --export mp4 --input ~/Videos/NIRUCLIP-2026-11-09_10-00-00.mkv
niruclip --share                      # export MP4 and open NIRU Share with it
```

The MKV itself is never changed.

## Edit a video

NIRUCLIP has an editor for recordings and other videos: cut, split, trim and
reorder clips, add music, titles in any font, effects and transitions, zoom
in or hide a part of the picture, make speech sound clear and even, cut
pauses, add captions and a logo, and export, without another program. The
sources are never changed.

```sh
niruclip edit                        # empty: Open (Ctrl+O) or Import (Ctrl+I) from Videos
niruclip edit ~/Videos/NIRUCLIP-*.mkv
niruclip edit film.niruclip          # a saved project
```

It is also in the launcher as **NIRUCLIP Editor**, and under *Open with* for
video files in NIRUFM. The preview is mpv inside the window (NIRUX installs
it); the editor itself uses next to no processor time while it waits.

The window shows the imported media on the left, the preview in the middle
with the transport bar under it, the settings of the selected clip on the
right and the timeline at the bottom. The timeline has five lanes: titles,
camera, picture, sound and music. F1 lists every key.

The transport bar has buttons for the start, the previous cut or marker,
play, the next cut or marker and the end, the time with frames
(`00:01:23:12`), and switches for **Loop**, **Snap** and **Full** screen.

| Keys | Action |
|---|---|
| `Space`, `J` `K` `L` | Play or pause; back 2 s, pause, play (`L` again: faster) |
| `←` `→`, `Shift+←` `→` | One frame, one second |
| `↑` `↓`, `Home` `End` | Previous or next cut or marker, start or end of the film |
| `S` | Split the clip at the playhead |
| `I`, `O`, `X`, `C` | Mark the start and end of a part; cut it out, or keep only it |
| `Delete` | Remove the chosen clips or the marked part; on a lane, the title or the camera |
| `Ctrl+click`, `Shift+click` | Choose more clips; panel changes apply to all of them |
| `Ctrl+C`, `Ctrl+X`, `Ctrl+V`, `Ctrl+A` | Copy, cut, paste at the playhead, choose all clips |
| `Alt+←` `→` | Move the clip earlier or later |
| `M`, `T` | Mute the chosen clips; write a title over the clip (`\|` starts a new line) |
| `B` | Set or remove a marker at the playhead (a chapter) |
| `Ctrl+T` | A title card: text on a colour |
| `E` | Place the title and the camera on the picture |
| `P` | Preview with titles, effects and transitions |
| `R`, `N` | Loop the film or the marked part; snapping on or off |
| `F`, `F11` | The picture full screen (`Esc` or a double click comes back) |
| `Tab` | Timeline, settings panel, media list |
| `Ctrl+O`, `Ctrl+I`, `Ctrl+M` | Open, import, add music |
| `Ctrl+S`, `Ctrl+E`, `Ctrl+Z` | Save, export, undo (`Ctrl+Y` redo) |
| `Ctrl+R` | Record from the editor |
| `Ctrl+F` | The whole film: loudness, music under speech, logo, caption size |
| `Ctrl+K` | Cut pauses |
| `Ctrl+L` | Captions from the speech |

With the mouse, drag media to the timeline, drag clips to reorder them and
their edges to trim, and Shift+drag on the ruler to mark a part. The wheel
scrolls the timeline; with Ctrl it zooms.

**The lanes.** Each clip's title and camera are bars of their own above the
picture. They belong to their clip, like connected clips, so they move
with it when you cut, move or delete. Drag their ends to change when they
come and go, and the middle to move them within the clip. A click shows
their settings, a double click opens the placing view, and `Delete`
removes the title or turns the camera off (a faint bar stays; double-click
it to turn the camera on). A double click on the title lane over a clip
writes a title. The switch at the start of each lane hides the titles or
the camera, or mutes the sound or the music, in the preview and in the
export.

**Sound.** The line across a clip's sound is its volume: drag it up or
down, and a double click sets 100 %. Drag where the sound changes over from
one clip to the next off the cut for a J cut (the next clip's sound starts
early, to the left) or an L cut (the previous clip's sound runs on, to the
right); *Sound cut* in the panel does the same, and a double click puts it
back on the cut. J and L cuts are heard in `P` and the export.

**Markers.** `B` sets a marker at the playhead, shown as a flag on the
ruler; `B` on a marker removes it, as does a right click. Click a flag to
go there and double-click it to name it. Markers follow their clip. An
export to MP4, MKV or WebM carries them as chapters, and a
`.chapters.txt` beside the film lists them as `0:00 Intro` lines for a
video description; each chapter is at least 10 seconds, as video sites
ask.

A clip has speed (0.25 to 4 times), volume and mute, fade in and out, a
transition from the clip before (cross fade, dissolve, through black or
white, wipes, slides, circle, pixelize), brightness, contrast, colour,
blur, sharpen, rotation, mirroring, cropping, a zoom, a hidden part and a
title. The panel shows only what applies; the rest of a group appears once
its first setting is used. In the panel, `Enter` on a start or a length
takes it from the playhead. With several clips chosen, a change in the
panel applies to each of them that has the setting.

The live preview plays every cut, with the camera where and when each clip
shows it (as a plain rectangle). The camera plays from a copy of its track
that is made once in the background, so it appears a moment after a
recording is first opened. `P` renders a few seconds around the playhead
(or the marked part) with titles, every effect and the camera's shape,
exactly as it will be exported.

**Titles.** Any installed font (the list shows each name in its own
letters), regular, bold, italic or bold italic, eight colours, nine places
or anywhere you drag it, and a size; when it starts, how long it lasts and a
fade. Seven looks: a box behind, an outline, a shadow, plain, a lower third
(a bar in an accent colour beside a dark box), neon and marker. Five
effects: appear or fade, slide up, slide in, pop and type itself. Templates
set a heading, a name tag, a subtitle bar, a lower third, a neon heading, a
marker, a pop heading or a typewriter in one go. `Ctrl+T` (or **+ Card**)
adds a title card: text on a colour of its own, as a clip.

**The camera as picture in picture.** Record with `--camera-track
separate` (the record dialog's *Camera track*; recording from the editor
uses it by default) and the camera is kept on a video track of its own: the
screen stays clean and every clip shows the camera where it was recorded.
Per clip, in the *Picture in picture* group, it can be moved and sized, be
rounded, a circle or a rectangle, get another border or none and a soft
shadow, fade or slide in, show for only part of the clip, or be turned off,
for instance where the camera should not be seen. *Shows* can also put any
picture or film of the project there instead. `niruclip --export mp4` of
such a recording puts the camera back in its corner.

**Placing (`E`).** One picture of the clip, rendered exactly as it will be
exported, with the camera and the title on it: drag them where they belong,
the wheel or `+` `−` sizes the one chosen, the arrows nudge it, and single
keys change it (camera: `S` shape, `B` border, `D` shadow, `E` effect, `R`
as recorded; title: `L` look, `E` effect, `C` colour, `B` accent, `R` back
to the bottom). `Tab` switches between them, `Delete` hides the camera in
this clip or removes the title, `Ctrl+Z` undoes, `Enter` closes.

**Sound for speech.** A clip's treatment is Voice (rumble out, light noise
reduction, softer s sounds, an even level), Voice in a noisy room, or Even
out for other sound, and is heard live in the preview. A NIRUCLIP
recording with both microphone and desktop sound keeps them on tracks of
their own, so the treatment works on the voice alone and the desktop sound
has its own level. Recordings made from the editor with a microphone get
Voice from the start. Under `Ctrl+F` the whole film is measured and
levelled to −16 LUFS (speech and web, the default), −14 (streaming) or
−23 (broadcast), and music can be lowered a little or a lot while someone
speaks.

**Cut pauses.** `Ctrl+K` finds the silences longer than a chosen length,
marks them red on the timeline and cuts them with `Enter`, keeping a little
air around the speech. `Ctrl+Z` brings them back.

**Captions.** `Ctrl+L` makes captions from the speech in Swedish or
English with NIRUDICTATE, on this computer, in the background. It needs
the NIRUDICTATE extra and a model (`nirudictate models install sv-small`).
The captions follow every later edit and can be corrected in the list. At
export they are left out, burnt into the picture, or added as a subtitle
track with an `.srt` file beside the film.

**Zoom and hide.** Draw a rectangle on a still of the clip to glide into
that part for a while, or to blur, pixelate or black out a part (an
e-mail address, a password field). **Logo**: a picture over the whole film
in a corner, with size and strength, under `Ctrl+F`.

**Record from the editor.** `Ctrl+R` (or **Record**) chooses full screen
and which screen, a window, an area or the camera only; no sound, the
microphone and which one, desktop sound or both; the camera in a corner and
its size; a countdown; and whether the film goes at the end or at the
playhead. The editor hides while it records, so it is not in the film. For
a window or an area it waits the countdown first, so you can switch
workspace before you click. Stop as usual, from the bar or with
`niruclip --stop`: the editor comes back with the recording on the
timeline. The choices are remembered.

**Formats.** Import anything ffmpeg reads: mkv, mp4, mov, webm, avi, mpg,
ts and more, sound (mp3, wav, flac, ogg, opus, m4a) and pictures (png, jpg,
webp). Export to MP4, a small MP4 to share, WebM, MKV, GIF, or sound only as
MP3, WAV, FLAC or Opus, at the original size or 2160p to 480p. A size
limit (8, 10 for Discord, 25 for mail, 50 or 100 MB) encodes in two passes
so the file lands just under it, with a smaller picture when needed. With a
part marked, only that part is exported. Exports run in the background with
progress in the top bar and a notification when done, and never overwrite
a file.

**Folders and projects.** Open and Import start in Videos and exports go
there; both can be changed under Settings. Ctrl+S saves a small
`.niruclip` project next to your videos. An unsaved project is kept every
20 seconds and offered when the editor starts again.

`niruclip edit --export film.niruclip --format webm --height 720` renders a
saved project without opening a window; `--limit 10` fits it in 10 MB and
`--captions burn` or `--captions track` adds the captions.

**More in NIRUCLIP 0.16.** Keyframes for zoom, position, opacity and volume
with five easings (`A` adds one, `Shift+A` removes it, `,` and `.` jump
between them). Auto zoom to the clicks of a NIRUCLIP recording (`G`, or
`niruclip edit --export REC.mkv --auto-zoom`). Film shapes 16:9, 9:16, 1:1
and 4:5 (`Ctrl+F`) with each clip filled, fitted on a blurred copy or
fitted with bars. Freeze frames (`H`), clips played backwards, stabilisation,
colour looks and `.cube` LUTs, and green screen for picture in picture.
Films larger than 2560x1440 get a smaller editing copy in the background so
the preview stays smooth; the export uses the original.

## Recover an interrupted recording

Recordings are written as `.part.mkv` and renamed only when they contain a usable video. If a recording ends unexpectedly (crash, killed encoder, power loss):

```sh
niruclip --status
niruclip --recover
```

`--recover` validates and restores the partial file, joins the segments of a paused recording, and after a power loss remuxes the file losslessly. The bar's `recording` module offers recovery on a right click, and the capture view has **Recover interrupted recording**.

NIRUCLIP warns below 2 GB free space and stops cleanly (or does not start) below 500 MB. It never deletes a recording.

## Files

| Path | Purpose |
|---|---|
| `~/Pictures/Screenshot-*.png` | Saved screenshots |
| `~/.config/nirushot/config.toml` | Optional `[ocr]` settings |
| `~/.local/state/nirushot/colors.json` | The last ten picked colours |
| `~/Videos/NIRUCLIP-*.mkv` | Recordings (`*.part.mkv` while recording), exports next to them |
| `~/.config/niruclip/config.toml` | Profiles, default profile, encoder, microphone, camera recovery |
| `~/.local/state/niruclip/session.json` | Recording state, read by the bar and the launcher |
| `~/.config/niruclip/edit.toml` | Editor folders, last export choices, pause and caption settings, recent projects |
| `~/.local/state/niruclip/autosave.niruclip` | The editor's unsaved project |
| `~/.cache/niruclip/` | Editor thumbnails and sound waves (safe to delete) |

## See also

- [05-launcher.md](05-launcher.md)
- [04-bar-and-quick-settings.md](04-bar-and-quick-settings.md)
- [10-sound-notifications-studio.md](10-sound-notifications-studio.md)
- [15-key-bindings.md](15-key-bindings.md)
- [16-commands.md](16-commands.md)
