# Changelog

Earlier releases are described in their release notes and commit messages.

## 0.15.100 (2027-01-02)

- Pins nirux-audio 0.71.0 (NIRUDAW 1.21.0), NIRUWM 0.61.0 and
  NIRUVAULT 0.3.3.
- NIRUDDS, a new instrument (43 plugins): a dungeon synth ROMpler with
  sixteen parts, 153 dark voices of its own, four machine eras, dark 90s
  reverbs and a cassette master, your own SFZ, SoundFont, WAV or FLAC per
  part, and PART OUTPUTS in NIRUDAW (a track per part, named after what it
  plays).
- NIRUOMEN DUNGEON mode and the DUNGEON SYNTH and DUNGEON WINTER strip
  kits. The NIRU CC0 dungeon pack is on the home server as the sample
  collection "CC0 Instruments"; `nirux samples` puts it in
  `~/Music/Instruments/CC0 Instruments` when the collection is added to
  `samples.toml` (the new default place for that collection).
- NIRUDAW 1.21: MIDI take recovery, gapless MP3 and Ogg Vorbis drops with
  a LOSSY badge, STEM SPLIT (Spleeter's model, fetched once), a MIDI take
  from a bar line starts on that bar, and the NIRUSMARTEQ displays (LEARN,
  roles, styles, bands, curve) take clicks in NIRUDAW's editor again.
- NIRUWM 0.61: studio mode and the real-time shield keep the animated
  screensaver off (a plain blank instead; `[studio] screensaver`).
- Perf tools: `nirudaw rtbench`, `perf-gate` and `reaper-compare.sh` warn
  loudly without real-time priority and give no verdict (INVALID).
- NIRUVAULT 0.3.3: a project's MIDI take journal never syncs; NIRUDDS'
  sample links, its voice cache and STEM SPLIT's models stay on each
  computer.
- Manual, extras chapter: one "New in NIRUDAW 1.21" section; studio
  chapter: no screensaver while recording.

## 0.15.99 (2027-01-02)

- Pins nirux-audio 0.70.0 (NIRUDAW 1.20.0) and NIRUVAULT 0.3.2.
- NIRUDAW 1.20, recording: take recovery (a record journal, RECOVER n
  TAKES at the next open), a second copy of every take on another disk
  while recording (Settings, the device), and FREE TIME recording without
  a click, with the tempo map from the guide track offered afterwards.
- NIRUDAW 1.20, references: four reference slots (`Ctrl+Alt+Shift+R`),
  a loop region per reference, COMPARE (`Ctrl+Alt+Shift+C`: spectrum,
  width, crest, loudness range and loudness side by side) and a reference
  library in `~/.config/nirudaw/references/`.
- NIRUDAW 1.20, monitor: LISTEN (`Alt+L`, `Alt+Shift+L` off) with SIDE,
  LEFT, RIGHT, L-R SWAP, band solo LOW, MID and HIGH, EARBUDS, LAPTOP and
  CAR approximations and headphone CROSSFEED.
- NIRUDAW 1.20, STRIP KITS: matched strips over several tracks (DRUMS,
  GUITAR PACK, VOCALS, BASS and seven genre band kits) with routing,
  returns, whole-kit A/B, BALANCE and SAVE KIT.
- NIRUSMARTEQ, a new plugin (42 in all): an EQ that listens, with 25
  roles and genre styles; STRIP KITS put it on every part with the part's
  role and the kit's genre.
- NIRUVAULT 0.3.2 keeps the strip kits, NIRUSMARTEQ's own styles and the
  reference songs (as a library of their own, any size) the same on every
  computer; a project's record journal never travels.
- Manual, extras chapter: one "New in NIRUDAW 1.20" section, NIRUSMARTEQ
  in the extras table, and the NIRUDAW library lists what NIRUVAULT 0.3.2
  adds.

## 0.15.98 (2027-01-02)

- Pins nirux-audio 0.69.0 (NIRUDAW 1.19.0) and NIRUVAULT 0.3.1.
- NIRUDAW 1.19, mixing: a CPU bar on every insert and the five heaviest
  plugins in the CPU popover (timed only while you look), a MIX knob on
  every insert, plates for folders, returns, groups and VCAs, the returns
  right of the master in CONSOLE (or plate only, Settings > TIME), a
  ROUTING page (`Ctrl+Alt+X`) and picked tracks that move together.
- NIRUDAW 1.19, editing: NOTES (`Ctrl+Alt+N`), markers (`Shift+M`,
  `Alt+Left`/`Alt+Right`, the MARKERS panel), RIPPLE (`Alt+P`), razor
  edits over MIDI and automation, LOCK (`Ctrl+L`), COLOUR RULES, ACTION
  CHAINS and fuller layouts (`Shift+F5` to `F8`).
- NIRUDAW 1.19, export: one Export panel (RANGE PROJECT, SELECTION, LOOP,
  SONGS, PARTS, MARKERS, SIDES; SOURCE MIX, PICKED TRACKS, STEMS, BUS
  STEMS, EACH CLIP) with a sentence that says what will be written, genre
  levels and master presets (AMBIENT -14 to BLACK -10 LUFS), the
  deliverables BANDCAMP, STREAMING, MP3 320, CD (with CUE, CD-TEXT and
  DDP), VINYL, TAPE and ALL, release info written into the tags, an
  export queue, and loudness normalize and analysis for clips.
- NIRUDAW 1.19, sounds: SAMPLE MY INSTRUMENT and MIDI autosampling of
  hardware into NIRU-INST packs (NIRUSAMPLE's INSTRUMENT page), a media
  explorer with search, length, tempo, key, stars, SYNC and THRU, and a
  SPECTRUM view in Edit.
- NIRUVAULT 0.3.1 keeps NIRUDAW's action chains, the media explorer's
  stars and the new desk settings (returns, RIPPLE, colour rules) the same
  on every computer.
- Manual, extras chapter: one "New in NIRUDAW 1.19" section, and the
  NIRUDAW library lists what NIRUVAULT 0.3.1 adds.

## 0.15.97 (2027-01-01)

- Pins nirux-audio 0.68.0 (NIRUDAW 1.18.0): anticipative rendering, off by
  default. Tracks nothing live reaches are rendered about 200 ms ahead, as
  REAPER does; turn it on with `"anticipative": true` in NIRUDAW's
  `settings.json`. On othala in the balanced power profile at 128 frames
  about 200 dropouts in 20 seconds became none; on studio with a busy
  desktop NIRUDAW had none where REAPER 7.82 had 4.
- Manual, sound chapter: rendering ahead, how to turn it on, and the
  measurements (`rtbench --anticipative`, `perf-gate --anticipative`).

## 0.15.96 (2027-01-01)

- Pins nirux-audio 0.67.0 (NIRUDAW 1.17.0), NIRUWM 0.60.0, NIRUBAR 0.50.0,
  NIRUSETTINGS 0.27.0, NIRUVAULT 0.3.0 and reaper-suite 1.9.0.
- `fixaudio` (also `nirux audio fix`): when no program has sound because
  PipeWire's graph is stuck (othala: the Scarlett's driver ran no cycles
  while streams waited), it restarts PipeWire, pipewire-pulse and
  WirePlumber (systemd user services; on Void this session's own, as the
  session starts them), puts studio mode's buffer and rate back
  (`niructl studio reapply`, NIRUWM 0.60), plays a second of silence to the
  default output and waits until its driver runs again, then prints OK or
  what is wrong. `nirux audio check` and `nirux doctor` name a stuck graph
  and suggest it; `nirux doctor --fix` runs it. `tests/audio-fix.sh`.
- LocalSend: `nirux install` and interactive updates open TCP and UDP 53317
  from the local network (comment LocalSend) also when the stock LocalSend
  app is installed, not only when LocalSend is on in NIRU Share (othala's
  phone could not see it). `nirux doctor` says when LocalSend runs but the
  firewall blocks the port.
- ML Studio counts as a DAW: `nirux doctor` checks realtime audio on a
  computer with it, gentle copies pause while it runs, and the manual names
  the DAW order (NIRUDAW, REAPER, ML Studio) and its ALSA device
  (`default`, never `hw:`).
- CI runs `tests/audio-nic.sh` and `tests/audio-fix.sh`.
- nirux-audio 0.67, NIRUDAW 1.17: folder channels with their own look
  and whole names in every Mix look, a peak and average meter with a
  clip mark by every fader, a MIX LEVEL hint with GAIN STAGE, named mix
  versions A, B and C (EXPORT of every version, `--versions`), the
  SESSION line, BAKE ALL DRUMS and UNBAKE ALL, a question before a baked
  track's hidden source is lost, KIT OUTPUTS only for the drums a 1.x
  kit plays (SHOW ALL OUTPUTS for the rest), a shorter track menu, and
  FIT TO KIT asked instead of run after a kit change, and a LOADING card
  in the middle of the window while a project opens (play waits until it
  is ready, what failed is listed). Manual: NIRUDAW in
  docs/manual/12-extras.md.
- `nirux audio check` reports studio mode's real-time shield (NIRUWM
  0.60): what it holds while studio mode is on, what it will do here
  (with systemd: nice, the audio core and the app and background slices;
  without systemd, on Void: nice and the audio core only), `[studio]
  shield = false`, and a session that cannot give a raised nice back.
- `nirux audio check` warns when the audio driver runs at another rate
  than PipeWire's own (a player switched it to its file's rate), and
  when the running NIRUDAW's project is at another rate than the sound
  card (NIRUDAW 1.17 then refuses to play its audio: FIX RATE).
- Manual: the real-time shield, the sample rate and the perf gate in
  Studio mode; three new rows in Troubleshooting.
- `nirux audio check` warns when the network's default route goes through
  a USB network adapter on the same USB controller as the audio interface
  (othala's adapter shared the xHCI with the Scarlett): the traffic shares
  the audio interface's bus and can give xruns at 128 frames. It names the
  built-in port and prints the NetworkManager route metric commands with
  this computer's connection names. `nirux audio check --fix` runs them
  (only when the built-in port has a link and NetworkManager runs both),
  saving the old metrics; `--fix-undo` puts them back. `tests/audio-nic.sh`
  with fake sysfs and route trees.
- The bar's default modules gain NIRUBAR's `buffer` after `xruns`: studio
  mode's buffer (`REC 128`, `PLAY 256`) and who decides it.
- Manual: the `buffer` module (chapter 4), the bar and the network check in
  studio mode (chapter 10), REAPER switching to JACK when its ALSA device
  is gone (chapter 12, reaper-suite), troubleshooting rows (chapter 13),
  `nirux audio check --fix` (chapter 16), the configuration reference.
- Studio mode can set the CPU to full speed itself (NIRUWM 0.60,
  `[studio] cpu_performance`): `nirux install` and `nirux update` put
  `/etc/udev/rules.d/70-nirux-cpu-performance.rules` on every computer,
  which gives the `audio` group write access to each CPU's energy
  preference and governor (`nirux uninstall` removes it). `nirux audio
  check` says whether studio mode can set them here: writable, the rule
  missing, not applied yet, or you not in the `audio` group.
- Manual: The CPU at full speed, NIRUDAW 1.17's numbers on studio,
  othala and urdr, the perf gate's limits per host class and NIRUDAW
  against REAPER (Studio mode); three new rows in Troubleshooting.

## 0.15.95 (2027-01-01)

- nirux-audio 0.66.2, NIRUDAW 1.16.2: quitting NIRUDAW always ends the
  engine. On studio (6 cores, 5 worker threads) the engine hung at quit
  at about 90 % of one core, and the next window attached to it with no
  project and no audio device. The audio thread could run on a core a
  worker was pinned to, and waiting for that worker there kept it from
  ever running. The audio thread now keeps off the workers' cores, every
  wait on a worker is bounded, the workers stop before the device
  closes, a quitting engine closes its socket first (a new window starts
  a fresh engine, which waits for the old one), and a watchdog ends an
  engine that cannot close its device within 6 seconds.
- NIRUWM 0.59.1: a studio buffer hold ends when the holding program is
  gone. NIRUDAW names its process (`NIRUX_BUFFER_PID`); if it is killed
  before it lets go, studio mode gets its own size back within a few
  seconds instead of refusing other programs until a release by hand.
- Security: a failed `nirux update` (a wrong or missing sudo password
  while the new version applied) left the sudo password in
  `/tmp/.nirux-secret.*` and an askpass helper in `/tmp/.nirux-askpass.*`.
  Such files are now made 0600 (helpers 0700) in `$XDG_RUNTIME_DIR` (or
  `/dev/shm`), never `/tmp`, and removed on every exit: errors, Ctrl+C,
  TERM and HUP, also in the staged installer of the new version. A
  refused sudo no longer skips the cleanup. Update to 0.15.95 and check
  for old leftovers once: `ls /tmp/.nirux-secret.* /tmp/.nirux-askpass.*`
  (delete any you find). `tests/secret-cleanup.sh` covers it.

## 0.15.94 (2027-01-01)

- nirux-audio 0.66.1, NIRUDAW 1.16.1: crackles at 128 frames. Under
  PipeWire a USB interface writes a block when the whole graph is done and
  then holds little more than one block, so the tracks must be done in
  about 75 % of a 128 frame block. NIRUDAW kept a busy project on one core
  until it needed 65 % on average; its slowest blocks went over. The
  worker threads now come in at 28 % of the block at 128 frames (22 % at
  64, 45 % at 256), and one slow block keeps them in for 10 seconds. On
  othala's Scarlett 4i4 at 128 frames (`nirudaw rtbench --jack`, 16
  tracks, 2 armed with NIRURIG): 40 % to 14 % of the block on average,
  the slowest 1 % from 55 % to 21 %, dropouts in 100 seconds from 10 to 0.
- NIRUDAW 1.16.1: a PLAY BUFFER and a RECORD buffer (AUTO, 64 to 512) per
  device that really run. RECORD runs while a track is armed or a take
  records, PLAY otherwise, switched only while the transport stands
  still; the change is live under PipeWire. RAISE BUFFER raises PLAY. The
  CPU popover shows the running buffer and who holds it.
- NIRUWM 0.59.0: `niructl studio buffer record|play|toggle|N|release`
  and the key action `studio_buffer`. `[studio] pipewire_quantum` is the
  record buffer, the new `pipewire_quantum_play` the play buffer and
  `daw_buffer` lets NIRUDAW choose. Studio mode's forced quantum no
  longer beats the DAW's choice; whoever records holds the buffer and
  others are told who ("held: ... NIRUDAW records"), by hand always wins.
  A forced quantum left from a session that never turned off now ends
  with studio mode. REAPER in JACK mode switches with the command or the
  key.
- NIRUSETTINGS 0.26.0: Studio page: Record buffer, Play buffer, NIRUDAW
  chooses the buffer.
- `nirux audio check` says who decides the buffer: studio mode (holder,
  record and play size, how to switch for REAPER), a force nobody owns
  (and how to clear it), or each program.
- `nirux samples sync`, the samples watcher and `nirux backup` run at
  nice 19 and idle I/O and pause while studio mode is on (`--anyway`
  runs them at once, `NIRUX_GENTLE=0` turns it off).
- NIRUDAW 1.16.1: the drum editor's rows scroll (wheel, touchpad,
  PgUp/PgDn, Up/Down, a scroll bar), also in the Record + Edit split
  pane. NIRUDRUMS 2.0.1: MATCH LEVEL is saved with the project, a
  character change keeps your swaps and trims, the missing space in a
  kit message.
- Manual: the buffer model (chapter 10, The buffer: record and play
  size; worker threads at small buffers), NIRUDAW 1.16.1 (chapter 12),
  gentle sample sync and backup (chapters 11, 12, 16), troubleshooting
  rows for a buffer that "does not take" and crackles during a sync.

## 0.15.93 (2026-12-31)

- nirux-audio 0.66.0, NIRUDAW 1.16.0 and NIRUDRUMS 2.0.0: drums 2.
  Every NIRU-DS drum pack (format v1.1) plays in NIRUSAMPLE, NIRUDRUMS and
  NIRUDAW without a sidecar file, with mic layers, characters, General
  MIDI keys plus extra articulations from key 60, and an AUTO KIT;
  nirudaw pack-check DIR says what a pack holds. NIRUDRUMS 2.0 mixes
  drums from several packs in one kit, with MATCH LEVEL, SAVE KIT, a
  message that names a missing pack, and 19 stereo outputs.
- NIRUDAW 1.16.0: FEEL, a band's performance feel for drums, bass and
  keys (BAKE, RESTORE PRE-FEEL); drum pieces and KIT TO TRACKS (ONE MIDI
  TRACK with live pads, or SPLIT CLIPS); KIT OUTPUTS, a track per drum
  output; BAKE TO AUDIO and UNBAKE; DRUMMER in the drum editor (B:
  grooves, fills, VARY, phrases, .mid by role, CLEAN UP PADS). A kit
  change moves a DRUMMER part to the new kit by itself in one undo step,
  and LIMB CHECK (Shift+B) is kept per track in the project.
- NIRUDAW 1.16.0: sleeping plugins wake ahead of their clips, so several
  NIRURIG tracks whose clips start together no longer crackle at 128
  frames. File browsers go back up to the folder you came from, with
  crumbs and a `..` row in the sample panel.
- Manual: NIRUDAW 1.16 and NIRUDRUMS 2.0 (chapter 12: FEEL, drum packs,
  drum pieces, KIT TO TRACKS, NIRUDRUMS 2.0, KIT OUTPUTS, BAKE and
  UNBAKE, DRUMMER, LIMB CHECK, file browsers, pre-wake; nirudaw
  pack-check in the sample packs section), and waking plugins ahead in
  chapter 10.

## 0.15.92 (2026-12-30)

- nirux-audio 0.65.1, NIRUDAW 1.15.1: the audio thread is seen as real
  time. NIRUDAW read its class through glibc, which caches it, and
  compared it without the SCHED_RESET_ON_FORK flag PipeWire sets, so the
  CPU popover said the audio thread is not real time and the DSP workers
  stayed at priority 9. It asks the kernel now, until the thread is real
  time and every 2 s after, and the workers follow. Sleeping plugins are
  checked apart and seldom while the song plays: nirudaw rtbench --rig
  at 128 frames went from 92 dropouts in 20 s to 4.
- USB audio interfaces: the playback side drives PipeWire's clock (the
  endpoint with the finer packets drives, playback on a tie), for every
  USB interface. A WirePlumber file of your own that sets
  priority.driver wins. nirux audio check names the node that drives and
  warns when it is the capture side.
- NIRUWM 0.58.1: studio mode forces the buffer and rate again when
  PipeWire restarts, and the xrun watch follows the new process.
  NIRU-SESSIOND 0.1.5 is built from it.
- nirux wake HOST wakes a sleeping NIRUX machine with Wake-on-LAN
  through the home relay (nifelheim), waits for it and reports; --list
  shows the machines that can be woken, --setup makes this machine
  wakeable (wired card, Wake-on-LAN kept by a udev rule, the relay's
  wake list, BIOS reminders). niruxwork is never woken.
- Manual: choosing the buffer per computer (128 on a recording computer,
  256 elsewhere), the clock driver line, nirux wake (chapters 10, 11 and
  16).

## 0.15.91 (2026-12-30)

- nirux-audio 0.65.0, NIRUDAW 1.15.0: recording at 128 frames through
  plugins. The DSP worker threads run real time one step under the audio
  thread (they were at 9, under the interrupt threads), NIRUDAW keeps
  the CPUs within 50 us of waking while sound runs (cpu_wake_us in
  settings.json, 0 = off), delay lines are resident from the start, the
  CPU popover shows the slowest 1 % of blocks and the real-time state,
  and nirudaw rtbench measures the engine headless.
- nirux audio check (and nirux doctor on a computer with a DAW) says
  whether this computer records at a small buffer without dropouts, with
  advice. nirux install and update add
  /etc/udev/rules.d/70-nirux-audio-latency.rules so the audio group may
  keep the CPUs awake.
- NIRUWM 0.58.0: NIRUDAW turns studio mode on (nirudaw in the default
  daw_classes; set [studio] pipewire_quantum = 128 to record at 128
  frames), and the xrun warning leaves out the quantum switch
  (xrun_grace_seconds, 10). NIRU-SESSIOND 0.1.4 is built from it;
  NIRUSETTINGS 0.25.0 edits xrun_grace_seconds.
- Manual: recording at small buffers (chapters 10, 12, 13 and 16).
- `nirux audio check`, and the same lines in `nirux doctor` on a computer
  with a DAW (REAPER or NIRUX AUDIO): whether it records at a small buffer
  (128 frames) without dropouts. It reads the kernel's preemption model and
  threadirqs, the realtime priority and locked memory the session's
  PipeWire got, the audio groups, rtkit, PipeWire's audio thread and the
  USB and sound card interrupt threads under it, swappiness, the governor,
  energy preference and power profile, battery, the deepest CPU idle state,
  USB audio autosuspend and PipeWire's rate and quantum, with advice
  (reaper-suite --tune, studio mode). Read-only; it fails only when no
  realtime priority is possible at all (no limit and no rtkit). When the
  deepest idle state is slow it says whether NIRUDAW may hold the CPUs
  awake (the audio group can write /dev/cpu_dma_latency) and gives the
  udev rule otherwise.
- NIRUDAW may keep the CPUs awake while it plays: `nirux install` and
  `nirux update` put `/etc/udev/rules.d/70-nirux-audio-latency.rules` on
  every computer with an `audio` group (`KERNEL=="cpu_dma_latency",
  GROUP="audio", MODE="0660"`) and apply it at once. `nirux audio check`
  says whether the rule is there, whether you are in the audio group, and
  whether udev has applied it yet.
- Manual: recording at small buffers (`nirux audio check`, NIRUDAW's real
  time workers and CPU wake limit, `nirudaw rtbench`), studio mode for
  NIRUDAW and `xrun_grace_seconds`. tools/manual-gen.sh counts characters
  the same way with mawk and gawk, so tests/manual.sh passes on Debian
  without gawk.

## 0.15.90 (2026-12-30)

- See who keeps the screen awake: NIRUWM 0.57.0 publishes every wake
  lock and inhibitor, NIRUBAR 0.49.0 shows them in the new awake module,
  and niructl idle ignore COOKIE|APP drops one request.
- Studio mode on the charger: NIRUWM 0.57.0 asks once for the charger on
  battery (studio battery_notice) and uses the performance power profile
  once plugged in; the xrun watch (xrun_watch, xrun_limit 3 in
  xrun_window_seconds 30) warns in NIRUBAR 0.49.0 xruns module, niructl
  studio xruns [dismiss].
- Displays: niructl display doctor --fix moves profiles saved before
  screen identities to the new form; monitor KVM keys
  Super+Ctrl+Alt+1..9 switch a shared monitor input over DDC/CI, set up
  with nirux kvm [list|switch N|HOST|setup].
- Keyboard lighting goes dark after 5 minutes without input
  (idle_off_minutes in ~/.config/nirux/keyboard.toml, 0 = never) and at
  once while the display is off; status lights, flashes and the lock
  stay above it. NIRULOGIN 0.9.0 does the same at the login screen
  through nirux-core keyboard greeter.
- NIRULINK 0.4.0: pair the whole fleet on Tailscale identity (nirulink
  trust --fleet) and continue where you were on another machine.
- Sample packs on every DAW machine: nirux samples [status|sync|add
  PATH|on|off] shares NIRU Drum Samples and NIRU Instruments through
  nifelheim /srv/samples with rsync over SSH, only adding, never
  deleting or replacing; NIRUVAULT 0.2.0 leaves such folders alone (not
  managed, exclude).
- nirux-audio 0.64.0: NIRUSAMPLE MULTI plays multisampled instrument
  packs (SFZ, NIRU pack names, note-named folders) with key zones,
  velocity layers, round robins and articulations; NIRUDAW 1.14.0.
- NIRUSETTINGS 0.24.0 edits the new studio, bar and keyboard keys;
  NIRU-SESSIOND 0.1.3 is built from NIRUWM 0.57.0.

## 0.15.89 (2026-12-30)

- Screens come back by themselves: NIRUWM 0.56.0 lights a monitor back
  from a deep sleep, a KVM switch or on another connector, with
  automatic switching on or off, and tries again after 2 to 32 s; a
  screen without an EDID comes up upright. NIRULOGIN 0.8.1 lights every
  connected screen at the login screen, so no black greeter. NIRUBAR
  0.48.1 draws across the new width after a monitor swap.
- NIRUWM 0.56.0: a locked screen always goes dark, also while a program
  such as a Helium video tab holds a wake lock; the wake lock counts
  only while the screen is unlocked.
- NIRUWM 0.56.0: autostart and recipes wait after each app by its kind,
  [autostart] wait_terminal_ms (1000), wait_browser_ms (2000),
  wait_chat_ms (3000), wait_other_ms (0), and wait_after_ms per app;
  NIRUSETTINGS 0.23.0 edits them (Window manager, Autostart).
- NIRULINK 0.3.0: Helium's pinned tabs are the same on every paired
  machine, every page once; unpins propagate and are remembered for 30
  days; nirulink pins [status|list|sync|on|off] and pinned_tabs = on|off
  in ~/.config/nirulink/config. Restart Helium once after the update.
- NIRUTERM 0.8.0 and NIRUAUVI 0.4.0: the terminal visualiser fills the
  window, as sharp as the window up to full HD, at 60 fps; NIRUTERM
  stretches pictures to the asked columns and rows and no longer piles
  up placements (a whole core before).
- Sleep on systemd no longer hangs: 50-nirux-no-freeze.conf drop-ins for
  systemd-suspend, -hibernate, -suspend-then-hibernate and -hybrid-sleep
  set SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=false, so a login screen's X
  server is not frozen; nirux doctor checks them, not on Void.
- nirux audio studio-interfaces on|off|status (on by default):
  Focusrite, Behringer UMC, MOTU, RME and other USB studio interfaces
  use WirePlumber's pro-audio profile and never suspend, from NIRUX's
  own rule; your own rules win, WirePlumber is never restarted.
- nirux doctor and nirux update warn when the Helium in use is not the
  one NIRUX manages (such as Debian's helium-bin), name the package and
  its source and say how to switch; once NIRUX manages Helium, one on
  PATH no longer replaces it.
- nirux-audio 0.63.1: NIRUDAW 1.13.1, two saves in one second keep two
  versions.

## 0.15.88 (2026-12-29)

- NIRUTRIGGER 0.1.0: a drum and percussion trigger plugin. Layer,
  replace or fill hits with synth layers (SUB, NOISE, TOM TONE, CLICK,
  BOOM), your samples or NIRUDRUMS kit pieces; LEARN and AUTO split
  several sounds on one mic; sidechain KEY against bleed.
- NIRUDAW 1.13.0: TRIGGER... (track menu, TOOLS > AUDIO,
  Ctrl+Alt+Shift+T) renders to a plugin, a new audio track, one track
  per slot, NIRUDRUMS MIDI or a new take, as one undo step; nirudaw
  trigger on the shell.
- NIRUDAW 1.12.1: Super+Q, the close button and Ctrl+Q ask before
  unsaved work is lost (CANCEL is the default while recording); logout
  and shutdown save the project.
- NIRUDAW 1.12.1: the 20 bass sounds (FUNERAL WALL and more) in the
  NIRUBASS preset browser and BASS SOUND... in the track menu; TIMING
  CHECK measures the quantized takes.

## 0.15.87 (2026-12-29)

- NIRUBASS 0.1.0: a modelled electric bass, seven voices in E, B or F#
  standard with four or five strings, a bassist that picks strings and
  frets, keyswitches, 20 ready sounds with NIRURIG and REAPER FX chains
- NIRUDAW 1.12.0: NIRUBASS tracks (BASS tab, articulations) and BASS
  FOLLOW (Ctrl+Alt+B, nirudaw bass-follow) that writes a bass line from
  the kick, a guitar or chords
- NIRUDAW 1.12.0 automation: the lanes button glows with a count, a
  preview line on closed tracks, Alt+A, show all and hide all, open
  lanes saved with the project, safe remove, SHOW AUTOMATION LANE from
  Mix
- nirux-audio 0.62.0

## 0.15.86 (2026-12-28)

- - **NIRUDAW 1.11.0** (nirux-audio 0.61.0): TOOLS in the top bar and
  COMMANDS (Ctrl+K) hold every action; zoom buttons, scroll bars and the
  SONG row as a navigator; export RANGE (selection, loop, songs, parts),
  TAIL, 16-bit, LEVEL SONGS, RELEASE CHECK and QUICK MASTER bundles;
  project templates, named comps, buffer advice per device, several
  dropped audio files as new tracks; QUANTIZE AUDIO with LOCAL GROOVE,
  ONLY OFF BY, FLAM GUARD and presets, TIMING CHECK (Alt+Q), TEMPO MAP
  FROM TRACK (Alt+Shift+Q), and nirudaw timing, quantize and tempo-from.
  - **NIRUFM 0.14.4**: zip archives over 4 GB unpack whole (7-Zip first,
  the next tool when one fails); unpacking shows its progress and Esc
  stops it; the space is checked first. - **NIRUNANOK2 0.2.1**: a layer
  change that follows the focus is silent; switching by hand still shows
  a notice.

## 0.15.85 (2026-12-28)

- nirux-audio 0.60.0: NIRUMASTERLAB gets a five-step Start page, song
  starts inside a file (gapless digital cuts, CD frames), HEAR JOIN,
  problem spots with fix-only-there, checks that say where, album batch
  from the CLI, versions, a client package with feedback import, IN
  NIRUDAW round trip and an optional AI ASSIST page with an MCP server.
  NIRUDAW 1.10.2 adds nirudaw new --audio and nirudaw open.

## 0.15.84 (2026-12-28)

- nirux-audio 0.59.1: NIRUDAW 1.10 adds texture clip effects (reverse
  reverb, tape stop/start, varispeed, freeze, lofi), DENOISE and REMOVE
  HUM, QUANTIZE AUDIO with warp markers, and a CONSOLE mix view without
  limits. 1.10.1 imports long files whole (up to 3 h at 96 kHz), reads
  playback audio ahead, and zooms out to hours. NIRURACK 1.0.1 fixes the
  pack sync.

## 0.15.83 (2026-12-28)

- nirux-audio 0.58.0: new NIRURACK plugin and app (four slots of
  outboard captures, calibrated levels, A/B, 25 factory chains, 40 units
  pack from the depot), NIRUDAW hardware inserts (JACK, ping, print),
  CAPTURE of your own outboard, outboard channel strips and master
  characters, one velocity for many notes, per-lane heights, bus latency
  compensation. NIRURIG 1.4.1 can use NIRURACK units in RELIC and the
  NAM amp. Manual updated.

## 0.15.82 (2026-12-27)

- nirux-audio 0.57.0: NIRUDAW 1.8.0 adds strip presets (STRIP..., 22
  factory channel strips, SAVE STRIP AS..., NEW TRACK FROM STRIP...,
  level matched A/B with Ctrl+B) and master presets (MASTER...: nine
  targets on NIRUMASTER and nine stackable characters such as HEAT,
  SMOOTH, GLUE, TAPE and CASSETTE with an AMOUNT); NIRURIG 1.4.0 LIVE
  adds MIDI control and MIDI LEARN with foot controller profiles
  (Behringer FCB1010, M-Vave, Morningstar, Line 6 FBV), banks and set
  lists, gapless preset switching with spillover, the STAGE view (F11),
  the HOWL wah and DUAL alignment so mono sums no longer cancel; manual
  chapter 12

## 0.15.81 (2026-12-27)

- NIRUDAW 1.7.0 (nirux-audio 0.56.0): Ctrl+drag selection in the piano
  roll also while drawing, move several velocities together (Alt
  spreads, Shift fine), mouse selection and push/pull in the drum grid,
  a VEL chip for new hits, ALL DRUMS velocity lane, taller lanes.
- Drums on time: short samples in NIRUSAMPLE become drum one-shots at
  their own pitch, TRIM, the click lines up with the mix, late plugin
  latency (NAM captures) is compensated, TIME OFFSET per track.
- MAKE KIT FROM TRACKS and NEW KIT FROM FOLDER make NIRUDRUMS kits; long
  takes open in Edit without a pause.

## 0.15.80 (2026-12-27)

- NIRURIG 1.3.0 (nirux-audio 0.55.0): GROTTO, a convolution reverb pedal
  that plays real places and vintage reverb units from packs (IRs up to
  30 s), an IR space for the post reverb, tempo sync for the delay, step
  filter and modulation pedals, and NAM captures no longer pass DC.
- Older presets without captures sound exactly the same.

## 0.15.79 (2026-12-27)

- NIRURIG 1.2.0 (nirux-audio 0.54.0): presets can use real NAM captures
  and IRs from their pack, the RELIC capture pedal, and new synth pedals
  SPECTER (envelope filter), LATTICE (step filter), HALO (ring mod) and
  PULSAR (square synth). Missing captures fall back safely.
- Older presets sound exactly the same.

## 0.15.78 (2026-12-26)

- NIRUDAW 1.6.6: new tracks from the empty room below the tracks in
  Record (double-click: a track like the selected one; right-click: new
  audio, MIDI, NIRURIG track, bus, folder, from template, paste strip),
  track menu INSERT TRACK BELOW, ADD EFFECT, SHOW IN MIXER, ARM; insert
  chips with bypass and kind colour plus a right-click menu in every Mix
  look; named sends and one-click reverb and delay returns; a take
  recorded right after arming no longer lands one buffer early.
- NIRURIG 1.1.0: preset browser with sources (favorites, recent,
  factory, each pack), folding categories, search and descriptions;
  grouped pedal picker; delay pedals Ferric, Quartz, Aurora, Orbit (up
  to 10 s) and reverb pedals Coil, Obsidian, Nebula, Wraith; POST DELAY
  Ambient and Modern types, CHARACTER, STEREO and LONG x5. Older presets
  sound exactly the same.
- nirux-audio 0.53.0 pinned; manual updated.

## 0.15.77 (2026-12-26)

- NIRUDAW 1.6.5: I/O page (devices, numbered channels with names,
  mono/stereo pairs, per device, mapping by name), IN/OUT line, Tab
  rename, multi-select tracks with bulk folder/colour/size/delete, FX
  inserts in Mix, CPU popover with threads and heaviest plugins, narrow
  top bar and menus that fit. NIRURIG 1.0.2: about 4% less CPU,
  bit-identical sound.

## 0.15.76 (2026-12-25)

- nirux-audio 0.51.0: NIRUDAW 1.6.4 adds the CLICK menu (right click the
  click button: level, accent, six sounds, eighth or sixteenth
  subdivision, preview; also in Settings, TIME; never in renders) and a
  separate INPUT device choice in Settings, DEVICE with a clear hint
  when a device has no inputs.

## 0.15.75 (2026-12-25)

- nirux-audio 0.50.0: NIRUDAW 1.6.3 POLISH (split-profile audio
  interfaces such as a Scarlett 4i4 are one device with inputs,
  Record/Edit/Mix polish, repeatable offline renders) and NIRURIG 1.0.1
  (clicks land on the right control, ALBION amp renamed THAMES,
  standalone apps choose audio input and output).

## 0.15.74 (2026-12-25)

- NIRUDAW 1.6.2 ARRANGE (nirux-audio 0.49.0): snap modes GRID/BAR/FREE
  with finer, triplet and dotted grids, ADAPTIVE and magnetic snap;
  GLUE, GLUE TO RANGE and EXTEND CLIP TO RANGE; folder tracks with
  templates; hide and show tracks with a TRACKS panel; track sizes
  COMPACT to XL, zoom, FIT, FOCUS and saved views. Offline renders are
  now repeatable (NIRUSPACE).
- NIRURIG 1.0: a new guitar and bass rig plugin (CLAP, VST3, standalone
  app) with seven modelled amps, generated cabs with placed mics, NAM
  and IR slots, 14 pedals, 28 level-matched presets and preset packs.

## 0.15.73 (2026-12-25)

- NIRUDAW 1.6.1 STUDIO (nirux-audio 0.48.0): up to four cue (headphone)
  mixes set before the fader, with COPY MAIN MIX and MORE ME; a monitor
  section with MONO, DIM, MUTE, PHONE check, speaker sets A/B/C with
  trims and a correlation meter, never in exports; sidechain keys for
  NIRUCOMP, NIRUGATE and NIRUSHAPE; VCA faders; modulators (LFO, DRIFT,
  FOLLOWER, STEPS) on faders, pans, sends and plugin knobs with
  repeatable renders. Manual ch12.

## 0.15.72 (2026-12-24)

- NIRUDAW 1.6.0 (nirux-audio 0.47.0): ASSIST, an optional AI module that
  is off by default, with MANUAL, STEP and FULL levels, models from
  Anthropic, OpenAI, Google, DeepSeek, Mistral or any OpenAI-compatible
  server, and agent CLIs (Claude Code, OpenCode, Codex). Ready-made and
  own recipes, action cards with level-matched A/B in AI mix versions
  and USER MIX to go back, a privacy preview, a cost cap, audio excerpts
  only when approved per request, chat help, a style profile and the MCP
  server nirudaw mcp. Manual ch12.

## 0.15.71 (2026-12-24)

- NIRUDAW 1.5.2 (nirux-audio 0.46.0): SYNC LYRICS with local speech
  recognition (NIRUDICTATE, Swedish or English) and comp per lyric line,
  DRUMS TO MIDI, CLEAN TOMS, an AVX2 build picked at start, track
  workers that follow the processor's cores, a UI that draws 2 to 3
  times faster with a waveform cache, a machine profile with RE-MEASURE
  and nirudaw --bench. Manual ch12.

## 0.15.70 (2026-12-24)

- NIRUDAW 1.5.1 (nirux-audio 0.45.0): vocal tools (TAME ESSES, TAME
  PLOSIVES, REMOVE CLICKS, CLEAN VOCAL), VOCAL ALIGN, TIGHTEN DOUBLES,
  ALIGN PHASE, TUNING CHECK, SOUNDCHECK, KEEP DI with SWAP AMP, a TIME
  row with a dual counter and GO TO, lengths in bars and time, recording
  and tempo fixes (STRETCH TO TEMPO and PITCH no longer 21 ms late).
  Manual ch12.

## 0.15.69 (2026-12-24)

- NIRUDAW 1.5.0 (nirux-audio 0.44.0): record modes (FROM CURSOR with
  hidden pre-roll handles, PUNCH RANGE, PUNCH CLIP, rehearse, auto
  review), tempo and signature changes anywhere with audio kept at its
  time, a cable loopback self-test (`nirudaw loopback-test`), reamp,
  linked parts, audio quantize, tempo from playing, DISK AND MEDIA with
  collect and archive, DELETE UNUSED TAKES never touches saved versions.
  Manual ch12.

## 0.15.68 (2026-12-23)

- NIRUDAW 1.4.1 (nirux-audio 0.43.0): tape-style punch with take lanes
  (a punch over a clip is a new take comped old/new/old, record handles
  with 20 ms equal-power crossfades, smart boundaries, pre/post-roll
  with tape monitoring, punch on the fly, TAKES or REPLACE per track),
  crossfades per comp boundary you can drag, edit groups for multi-mic
  tracks, low-latency recording, record safe, disk time and clean stop,
  clip marks, a header tuner, take stars/colours, takes to tracks,
  delete unused takes and files, editing across several clips, poly
  aftertouch, range stretch/pitch/best take, part paste between
  projects.

## 0.15.67 (2026-12-23)

- NIRUDAW 1.4.0 (nirux-audio 0.42.0): song parts that build the song
  (duplicate, copy and paste whole sections across every track, FORM row
  to reorder the song), audio editing (right-click anywhere on a clip,
  ranges, split at the mouse, slip, nudge, zero crossings, true audio
  loops), audio tools (strip silence, transients, stretch to tempo,
  pitch, breaths, even out vocals, make an instrument, best take, gain
  envelope, auto crossfades), note editing (inspector, mute, chance and
  ratchet, strum, arpeggio, groove, scale rows), MIDI files and
  controller shapes; the version shows in the window.
- nirux banner says the settings were written only when the file
  changed; the greeting example in the manual shows Debian for othala.

## 0.15.66 (2026-12-23)

- NIRUGREET (NIRUTERM 0.7.1): a login banner on the console and over SSH
  and a two-line greeting in new terminal windows, in RETRO, RUNES or
  TEXT, with the machine's state and warnings; never for scp, rsync,
  sftp, git or commands over SSH. nirux banner, NIRUSETTINGS 0.22.0
  Terminal & login.
- NIRUDAW 1.3.0 (nirux-audio 0.41.0): songs and sections, a console you
  can hear, tempo, menus and track export, lyrics and voice cues, CPU
  popover and worker threads.

## 0.15.65 (2026-12-23)

- NIRUDAW 1.2.3 (nirux-audio 0.40.1): a track menu in Record and Mix
  (DUPLICATE TRACK, DUPLICATE WITHOUT CLIPS, RENAME, FREEZE, SAVE AS
  TEMPLATE, DELETE, colour swatches); DUPLICATE TRACK copies the exact
  sound (Ctrl+Alt+D, Alt+drag).
- NIRUDAW fixes: meters stay inside the track list and never paint over
  menus; input levels show only while armed or monitoring; FX panel
  buttons answer one click and the panel docks beside the views; Edit
  toolbar fits any width; unnamed tracks show the instrument; CONSOLE
  blanking plates; Live without parts explains what to do.
- NIRUDAW uses much less CPU while stopped: engine wakeups 520 to 182
  per second, UI wakeups 34 to 7, stopped engine CPU about halved.

## 0.15.64 (2026-12-22)

- NIRUVAULT 0.1.0 (new extra, nirux extras install niruvault): REAPER
  and NIRUDAW projects and sample libraries the same on every computer
  through your own server over SSH (nifelheim /srv/vault). Whole
  projects swapped in atomically, every version kept, conflicts keep
  both, deletes go to the server trash, open-elsewhere warnings, a
  window, the command line and an agent that starts with the session.
  Off until niruvault enable (which first backs up the folders on the
  server).
- NIRUBAR 0.48.0 (in NIRUWM 0.55.2): the vault module, NIRUVAULT's
  status icon with a menu (projects that need a look, Sync now, Pause,
  NIRUVAULT); added to existing default module lists.
- NIRUX AUDIO 0.39.0 (NIRUDAW 1.2.1) and reaper-suite 1.8.0: NIRUDAW and
  REAPER tell NIRUVAULT about opened, saved and closed projects, fetch
  the newest version before opening and warn when a project is open on
  another computer.

## 0.15.63 (2026-12-22)

- Photos and music from a home server: nirux media set SERVER mounts its
  read-only NFSv4 share on first use (systemd automount, autofs on Void;
  soft, gives up after about ten seconds, ten idle minutes), installs
  the NFS client, nirux media / media off, doctor line;
  ~/.config/nirux/media.toml
- NIRUFM 0.14.1: Photos on nifelheim in the side bar, freedesktop shared
  thumbnails (.sh_thumbnails) used as they are, thumbnails on screen
  first, x-large on HiDPI, year and month headings, EXIF date and GPS
  place in the viewer, next and previous photos read in the background,
  network folders read off the window's thread, the window comes first
  when the server does not answer
- NPLAY 2.5.0 and NIRUAMP 0.12.0: the server's music folders in the
  library, offline sources keep their tracks and say so, playing one
  answers at once
- NIRUBAR 0.47.1 (in NIRUWM 0.55.1) and nirux checkup: the disk warnings
  skip network filesystems
- Manual chapter 1: Photos and music from a home server

## 0.15.62 (2026-12-22)

- NIRUDAW 1.2.0 (nirux-audio 0.38.0), live and creativity: NIRUSAMPLE
  sounds again from Edit's keys, HEAR, taps and pads (the keys played
  the armed track, and a tap shorter than an audio block ended the voice
  before it began); a setlist in Live with the next song made ready,
  show mode with a big CPU warning, a big stage view, good-moment
  markers, parts that glide into their own mix over 1 to 16 bars, MIDI
  clock in (follow an MPC One), bars inserted, deleted and copied across
  the song, comping with crossfades, clip effects (reverse, half speed,
  stretch x4 to x50, transpose), retro capture of the last two minutes,
  NIRUOMEN's Generate in Edit, preset variation, slow automation shapes,
  a loudness-matched reference A/B in Mix, and zoom that glides
- Manual chapter 12: NIRUDAW 1.2

## 0.15.61 (2026-12-22)

- NIRUDAW 1.1.0 (nirux-audio 0.37.0): Mix in three looks, DEFAULT,
  COMPACT and CONSOLE (a vintage desk on NIRUSTRIP with VU needles and
  eight desk models), HEAT (an analogue desk's colour with a
  loudness-matched A/B), macro knobs, MP3 export, drum mode in Edit, a
  sample panel, project versions, an undo history list, track templates,
  sixteen named colours, wood cheeks and a hardware checklist on the
  TEST page
- NIRUEDITVIEW 0.8.0: PDF form filling: forms open lit, click and type
  on flat PDFs, editable placements with undo, snapping to lines, boxes
  and combs, ✓ ✗ ● marks, my details, a saved signature and
  initials, fillable or locked save, styles with embedded åäö fonts,
  pictures, make a flat form fillable, and a notice for XFA forms
- MP3 for NIRUDAW: the LAME runtime library is installed on every
  distribution (Debian libmp3lame0, Arch and Void lame)
- nirux update brings the selected vendor extras to the pinned versions
  as well (the nightly run only says what to run; NIRUX_UPDATE_EXTRAS=0
  skips it)
- Services restarted by an update no longer inherit its open files or
  environment; a wallpaper lock held by an old NIRUNANOK2 heals by
  itself

## 0.15.60 (2026-12-22)

- NIRUDAW 1.0.3 (nirux-audio 0.36.0): every track shows its instrument,
  preset and effects; a searchable preset list, preset keys
  (Ctrl+Left/Right) and an FX panel; render and freeze to audio;
  repeating MIDI clips; hear notes and step input in Edit; a TEST page
  for outputs, inputs and MIDI devices, offered at the first start; W
  goes to the start and F3 is Mix in Live too.

## 0.15.59 (2026-12-21)

- nirux-audio 0.35.0: NIRUDAW 1.0.2: the take grows on its track while
  it records (waveform and notes, like REAPER); REAPER's recording keys
  E (record, or throw the take away and again), Alt+E (stop and keep)
  and Shift+E (keep and again, a stacked take); new MIDI clips by
  dragging on an empty instrument lane, a double-click or Insert, opened
  in Edit with draw mode; every key can be changed in Settings, KEYS
  (search, swap, reset, MIDI learn; ~/.config/nirudaw/keys.toml); the
  FCB1010 records with reaper-suite's studio pedals; nanoKONTROL2 banks
  follow the selected track; MPK pads can choose Live parts; clearer
  note names and a status line that says what is going on
- nirunanok2 0.2.0: the nanoKONTROL2 drives NIRUDAW while NIRUDAW has
  the focus, as it drives REAPER (daw_classes)

## 0.15.58 (2026-12-21)

- nirux-audio 0.34.0: NIRUDAW 1.0.1, a polish release: smooth
  anti-aliased drawing everywhere (waveforms, curves, crisp grid and
  playhead), clear seven-segment figures (70 BPM no longer reads as 78)
  and a smooth Live clock, bigger labels for small laptops, track header
  icons with tooltips, a real piano keyboard in the piano roll, note and
  waveform previews in Record clips, a mixer without the gap before the
  master and about 40 % less CPU while playing, a keys card on ?, chase
  of held notes when playing from the middle of a clip, and a richer
  ENSAMVERK template; manual chapter 12

## 0.15.57 (2026-12-21)

- nirux-audio 0.33.0: NIRUDAW 1.0.0, a lean DAW (the app nirudaw) that
  records, edits, mixes and plays live with every NIRUX AUDIO plugin
  hosted inside it: four views on F1 to F4 (RECORD, EDIT, MIX, LIVE),
  automation written with TOUCH or LATCH from faders, plugin knobs and
  the MPK mini 3, export of mixes, stems and a REAPER project, the MPK
  mini 3, nanoKONTROL2 and FCB1010 without setup, and a backup laptop
  that follows on stage; the engine and the window are separate
  programs, so the sound goes on if the window crashes; manual chapters
  10 and 12, tip

## 0.15.56 (2026-12-20)

- nirux-audio 0.32.0: NIRUSVARTSYNTH, a dark instrument (CLAP, VST3 and
  the app nirusvartsynth) where the room is the instrument: eight
  impossible resonating objects struck, bowed, scraped or breathed into,
  a bed (VEIL) and a melody (WRAITH) that makes the bed sing along, a
  shadow of noise with the notes carved out of it, a ghost that plays
  old phrases back worn, all tuned to one key; eight macros on K1 to K8
  with MIDI learn, pads on channel 10, 63 presets; manual chapters 10
  and 12, tip

## 0.15.55 (2026-12-20)

- nirux spell status printed nothing (and failed) when the last folder
  it looked in had no dictionary; the test now runs the command itself

## 0.15.54 (2026-12-20)

- NIRUFM 0.13.0: servers over SFTP and SMB (Ctrl+K lists recent servers,
  ~/.ssh/config hosts and Tailscale devices with online state, Alt+B
  bookmarks, offline and slow servers told in plain words without
  freezing), look inside archives as read-only folders (zip, 7z, rar,
  iso, tar.gz/bz2/xz/zst), Pack as zip/tar.gz/tar.xz/tar.zst/7z, text
  search inside files (Ctrl+Shift+F), Shift+F6 move to the other pane,
  rename numbering {n:03:10:5}, {taken}, {parent}, checksum check
  against SHA256SUMS, own menu actions in ~/.config/nirufm/actions.toml
- NIRUSHARE 0.5.0: LocalSend protocol v2 (multicast discovery, HTTPS,
  send and receive), phones with the LocalSend app see this computer;
  trust known/ask/known-only, optional PIN, notification with
  Accept/Always/Decline, received files in the share inbox; nirushare
  localsend on/off/status/devices/send; off by default
- NIRUSETTINGS 0.21.0: System > LocalSend (NIRU Share); NIRULAUNCHER
  0.36.0: LocalSend devices and receiving toggle in the Share view
- NIRUNOTE 1.4.0: notes folder (~/Notes) with today's note (Ctrl+D),
  [[links]] and backlinks, tags, search over all notes (Ctrl+Alt+F),
  templates, table helpers (Ctrl+Alt+T, Tab), pasted pictures, export to
  PDF, HTML and DOCX, built-in Swedish/English spelling with per-note
  auto-detect and one-click dictionary install
- nirux spell [status|install sv|en [--user]]; hunspell and the Swedish
  dictionary installed by default (Debian/Void packages, Arch the
  checked LibreOffice dictionary); launcher entries Today's note and
  Search notes; LocalSend ports (TCP+UDP 53317) opened from the local
  network only when LocalSend is on and the firewall is on
- Manual: NIRUFM and LocalSend in chapter 1, NIRUNOTE in chapter 12,
  nirux spell in chapter 16

## 0.15.53 (2026-12-20)

- NIRUEDITVIEW 0.7.0: notes and marks on PDFs (H highlight, U underline,
  Shift+X strike out, N sticky note, Shift+D ink, A list), true
  redaction (R, pages with a box become pictures, text read again by
  OCR), tools (M: OCR searchable copy, smaller copy, lock with a
  password, pages as pictures), password prompt for locked PDFs, outline
  (B), links, two pages (2), print (Ctrl+P), recent files (Ctrl+O) and
  the last page kept; pictures: auto-enhance, colour, detail, watermark,
  frame, colour picker, HEIC/HEIF/AVIF and camera RAW, batch panel
  (Ctrl+B) and nirueditview
  batch/topdf/pages/ocr/compress/lock/redact/print
- NIRUFM 0.12.0: Batch edit pictures, Make one PDF of them and Make
  searchable (OCR) in the menu
- Packages: libheif, libraw and CUPS (lp) on Arch, Debian and Void;
  HEIC, HEIF and AVIF open in NIRUEDITVIEW when nothing else is set
- Manual: NIRUEDITVIEW in chapter 1

## 0.15.52 (2026-12-20)

- NIRUCLIP 0.16.0: video tools (niruclip tools window and niruclip tool
  trim, compress, convert, audio, rotate, gif, merge, speed), with a
  NIRUCLIP Video Tools menu entry that NIRUFM offers under Open with.
- Recording: sound only (--audio-only, profile podcast), keys and clicks
  on the screen (--show-keys, --show-clicks, profile tutorial), a cursor
  and click log beside screen recordings, --zoom-clicks, drawing on the
  screen (Super+Alt+A while recording), a replay buffer (niruclip
  --replay start, Super+Alt+Print saves) and camera background blur
  (--camera-blur, --blur-background FILE, local model).
- Editor: keyframes with easing, auto zoom to clicks, 9:16, 1:1 and 4:5
  films with reframing, freeze frames, reverse, stabilise, looks and
  .cube LUTs, green screen, editing copies for 4K.
- NIRU Launcher 0.35.0: Sound only, Tutorial, Draw on screen, Replay
  buffer, Save replay, Video tools and Video editor in the capture view.

## 0.15.51 (2026-12-20)

- RETROMODE (NIRUTERM 0.6.0): Super+Ctrl+R, nirux retromode or RETROMODE
  in the launcher opens NIRUTERM on the whole screen as an 8-bit home
  computer: the C64 profile with its border and colours, NIRUPIX 8 (an
  original 8x8 font with upper and lower case) at a scale chosen from
  the screen height, a CRT look with no idle CPU, READY. after each
  command in your own shell, and MUSIC ON/OFF/NEXT (SID tunes, stopped
  by the lock), LOAD "$",8, LIST, RUN, POKE 53280/53281/646, RETRO
  RESET, SYS 64738, HELP and EXIT. The same key closes it (NIRUWM
  0.55.0)
- NIRUSETTINGS 0.20.1: Appearance, RETROMODE (profile, scale, CRT look,
  music when it opens, SID folder)
- Manual: RETROMODE in chapter 1, nirux retromode in chapter 16, the key
  in chapter 15

## 0.15.50 (2026-12-20)

- New extra: nirutank 1.0.0, retro hidden-grid artillery on land: a
  campaign of fifteen missions in five theatres that unlocks new
  vehicles, the computer on three levels, two players at one computer,
  or LAN and Tailscale with placements verified at the end (nirux extras
  install nirutank); with the firewall on it allows LAN games (TCP 7466,
  UDP 7467) from the local network only
- NIRUCHESS and NIRUTANK share one firewall post hook

## 0.15.49 (2026-12-19)

- Smooth animations on AMD laptop screens: where the amdgpu driver
  drives an internal eDP panel that supports Panel Self Refresh, nirux
  update turns PSR off from the next boot (amdgpu.dcdebugmask with 0x10
  added: a GRUB drop-in on Debian, a marked block in /etc/default/grub
  on Arch and Void; other boot loaders are reported and left alone). PSR
  made the lock screen, the screensaver and typing stutter under Xorg.
  Other dcdebugmask bits are kept; [display] amd_psr = "keep" in
  ~/.config/nirux/display.toml keeps the driver default. nirux doctor
  reports it and nirux doctor --fix applies it. Manual chapter 9.

## 0.15.48 (2026-12-19)

- New extra NIRUNANOK2 0.1.3: the KORG nanoKONTROL2 for the desktop
  (volumes, per-program volume, NPLAY, NIRUAMP's equalizer, brightness,
  night light, workspaces, Do not disturb, NIRUDICTATE) and for REAPER
  while REAPER has the focus, with soft takeover, status lights and a
  settings app; the service starts with the session on every computer
  that has the extra. nirux sync item nanok2 carries the presets.
- reaper-suite 1.7.0: the nanoKONTROL2 layout for REAPER (track 1 to 8
  volume, pan, solo, mute, arm, transport, loop, markers) with LED
  feedback, applied by the studio keys step.
- NIRUWM 0.54.0: after a wake from display-off every screen is checked
  and a screen that did not wake (seen with a dock's MST ultrawide) is
  re-set once; [idle] display_wake_check = true | "mst" | false.

## 0.15.47 (2026-12-19)

- The GRUB menu and the boot splash are NIRUX haxxrain calm by default
  (NIRUSPLASH 0.3.0): the chrome NIRUX logo on black, the kernel list
  with an accent bar and a countdown; at start the logo fades in over a
  password field like the lock screen's, with bullets, unlocking... and
  a red line on a wrong password. The logo and colours come from
  NIRULOCK, drawn with the same code as the lock and login screens. New
  installs get it from niruboot; the update switches an existing machine
  once and keeps a later choice (nirux boot style ascii brings the typed
  banner back); a machine with the boot look off stays off. It shows at
  the next start

## 0.15.46 (2026-12-19)

- The login screen is NIRUX haxxrain calm by default (NIRULOGIN 0.8.0):
  binary rain behind the chrome NIRUX logo, the clock and the login
  form, with the same Tab order and the same safety net. New installs
  get it from the example config; the update sets login.toml style to
  haxxrain-calm once on every machine, keeping the file as
  login.toml.bak-haxxrain-calm-0.15.46; a later choice stays
- The haxxrain calm lock screen and screensaver show a steady AFK line
  (AFK 00:42) under the clock: fixed on the lock, and on the screensaver
  it moves only with the block (NIRULOCK 0.51.0, NIRUSCREENSAVER 0.34.0,
  NIRUKIT 0.16.0)
- NIRUSETTINGS 0.19.0 shows haxxrain-calm as the default login style and
  the new battery setting
- On battery the laptop stays on balanced down to 30 % (`[battery]
  power_saver_below_percent`), then power-saver with a notice; a desktop
  mode no longer pins power-saver from a baseline saved on battery
  (NIRUWM 0.53.0, niru-sessiond 0.1.2)

## 0.15.45 (2026-12-19)

- The lock screen and the screensaver are NIRUX haxxrain calm by default
  (NIRULOCK 0.50.0, NIRUSCREENSAVER 0.33.0): binary rain behind the
  chrome NIRUX logo with the clock under it, silent. New installs get it
  from the programs' defaults; the update sets lock.toml layout and
  screensaver.toml scene to haxxrain-calm once on every machine, keeping
  the files as *.bak-haxxrain-calm-0.15.45; a later choice stays
- NIRUSETTINGS 0.18.2 shows haxxrain-calm as the default lock layout and
  screensaver scene
- New extra: niruchess 1.0.1, retro pixel-art chess against the
  computer, at one computer, or over LAN and Tailscale (nirux extras
  install niruchess); with the firewall on it allows LAN games (TCP
  7464, UDP 7465) from the local network only

## 0.15.44 (2026-12-18)

- The desktop reloads by itself after an update installed at night or
  over SSH (NIRUWM 0.52.0, NIRUBAR 0.47.0), keeping every window:
  auto_reload in ~/.config/nirux/update.toml is unlock (the default, at
  the next unlock), idle (or after auto_reload_idle_minutes without
  input) or off; set it in NIRUSETTINGS 0.18.1 under System, Updates;
  niructl auto-reload status shows what waits
- nirux control install|update|status|remove: a control host such as a
  home server gets nirux sleep and nirux fleet without the NIRUX
  desktop; nirux control update --auto keeps it on the signed release
- nirux-audio 0.31.0: NIRU SYNC gives the apps NIRUDRONE, NIRUPULSE,
  NIRU 4T DARKNESS and NIRUDAMB one tempo, one beat and one PLAY without
  a DAW (SYNC AUTO or OFF, LAN mode off by default, CLOCK OUT sends MIDI
  clock to hardware such as the AKAI MPK mini 3's arpeggiator)
- NIRUPULSE Repeat Grid: on Beat (the default) held pads repeat on the
  song's grid lines; projects saved before 0.31 load on Key. NIRU 4T
  DARKNESS uses about 6 to 10 % less CPU with the same sound to the bit
- nirux-reapertheme 0.5.0 with NIRUSETTINGS 0.17: NIRUX Studio Wood
  follows the plugins' wood cheeks setting at once (nirux-reapertheme
  sync-wood), and the Reapertips layout's master strip and rail are
  fixed
- Flaky tests fixed (NIRUX timing tests, nirux-audio kit and capture
  tests); manual chapters 11, 12, 14, 15 and 16 and new tips

## 0.15.43 (2026-12-18)

- nirux-audio 0.30.0: hardware controllers without MIDI learn. Eight
  knobs sending CC 70 to 77 on any channel (an AKAI MPK mini 3 out of
  the box) move the eight main controls K1 to K8 of NIRUDRONE,
  NIRUPULSE, NIRUSOUNDSCAPES, NIRUMOOD, NIRU 4T DARKNESS, NIRUDAMB and
  NIRUDECAY, with soft takeover (K tags in the editors, lit while
  moving, an arrow while catching up); the moves are recorded as
  automation; NIRUDAMB's own MIDI learn keeps its CCs; NIRUDECAY gets a
  MIDI input for the knobs
- NIRUDRONE: Bend Glide (pitch bend glides slowly down to a fifth below
  and darkens), Pad Channel (notes 44 to 51, channel 10 by default, play
  the Arc events Break, Silence, Sub drop, Fifth, Freeze, Swell, Sink
  and Storm by hand) and Arc Depth. NIRUPULSE: ghosts on notes 44 to 51
  of the Ghost Channel (pad bank B) and the sustain pedal holds repeats
- The apps NIRUDRONE, NIRUPULSE and NIRU 4T DARKNESS listen to every
  hardware keyboard and controller by default (AUTO (HARDWARE) in the
  MIDI list), also one plugged in later, never to other programs', Midi
  Through or virtual ports; a picked port stays picked, old all-inputs
  settings move to AUTO. Projects saved before 0.30 sound as before
- Manual: Hardware controllers and the AKAI MPK mini 3 in chapter 12
  (with a pointer from chapter 10), NIRUDRONE, NIRUPULSE, NIRUDECAY and
  the apps' MIDI list updated, a tip

## 0.15.42 (2026-12-18)

- nirux sleep: put other NIRUX machines on the tailnet to sleep from the
  command line. It lists the online NIRUX machines with their state
  (free, idle time, or why they are busy), suspends the chosen ones
  after one question (`HOST...`, `--idle`, `--dry-run`, `--force`,
  `--yes`, `--verbose`) and checks that each one left Tailscale. Every
  machine checks itself first: recent keyboard or mouse use, REAPER or
  audio playing, cargo, rustc or nirurel, a NIRUX update or package
  manager, or a program that blocks sleep. Open SSH sessions never make
  a machine busy; `--verbose` notes them. Always a plain suspend, never
  hibernation
- The power polkit rule lets the NIRUX account suspend from an SSH
  session without a password; no hibernate, power-off, reboot or
  ignoring inhibitors. Installed by `nirux update` with sudo, so each
  machine needs one such update before it can be put to sleep
- nirux-audio 0.29.0: NIRUDRONE 2.0 (CLAP, VST3 and the new app
  nirudrone, in the launcher): five macros (Darkness, Texture, Motion,
  Distance, Decay), the Arc, a form over 3 to 30 minutes or 16 to 256
  bars (Descent, Ritual Rising, Storm and Void, Ebb, Long Night), five
  new sources (grains, choir, abyss, strings, weather), Key and Scale
  following the held notes, Freeze, the mod wheel adds Darkness,
  aftertouch Motion, the sustain pedal holds and freezes; an editor with
  MAIN, SOUND and SHAPE pages; 57 presets in twelve worlds, 1.x projects
  sound as before. The app plays a whole Arc with PLAY, holds, records
  to ~/Music/NIRUDRONE and plays from MIDI or the computer keys
- Manual: nirux sleep in chapter 11 and the command reference, NIRUDRONE
  in chapters 10 and 12, two tips

## 0.15.41 (2026-12-17)

- nirux-audio 0.28.0: NIRUPULSE (CLAP, VST3 and the app nirupulse, in
  the launcher), big ambient percussion played from MIDI where every hit
  is a small soundscape: eight pads of thirty original synthesized
  models or your own samples (up to four layers, Save kit, Find
  missing), distance, 1 to 12 players, a tempo swell, reverse, choke
  groups, hold to repeat in time, four macros, a master with drive,
  sweep, tape delay, a reverb up to a minute, degrade and glue, eight
  stereo pad outputs, 41 kits in eight worlds
- Manual: NIRUPULSE in chapters 10 and 12, a tip

## 0.15.40 (2026-12-17)

- nirux-audio 0.27.1: NIRUX AUDIO installs TONE3000 0.0.14, a free
  third-party NAM guitar and bass amp plugin (CLAP, VST3, LV2) and app
  by TONE3000 (MIT), unchanged from its own release at a pinned SHA-256,
  and keeps it up to date; a copy installed by hand is taken over.
  nirux-audio external list, status, install, update and remove; remove
  deletes only what it installed and keeps it off on later updates
- Manual: external plugins and how to opt out in chapter 12, a tip; the
  extras table shows reaper-suite 1.6.1

## 0.15.39 (2026-12-17)

- nirux-audio 0.27.0: two new plugins. NIRUDECAY (CLAP, VST3) captures a
  loop and lets it erode pass by pass like an old tape loop until a
  ghost remains, in four media (Ferric Loop, Worn Cassette, Wax Acetate,
  Steel Wire), with Freeze, Rewind, Reset, Print and Overdub; 18
  presets. NIRUOMEN (CLAP note effect, VST3 MIDI effect) is a slow
  generative composer that writes melody, voice-led chords, bass and a
  pedal tone as MIDI in a key, seeded and reproducible, and never leaves
  a note hanging; 16 presets. NIRU 4T DARKNESS: the loader no longer
  makes the audio thread wake it
- Manual: NIRUDECAY and NIRUOMEN in chapters 10 and 12, and a tip

## 0.15.38 (2026-12-17)

- nirux-reapertheme 0.4.0: NIRUX Studio Wood, a fourth REAPER theme:
  NIRUX Studio with narrow walnut or ebony cheeks at the ends of the
  transport and on the sides of the master strip, and a thin wood rail
  under each mixer strip's name, drawn by the NIRUX AUDIO cheek engine
  and following the plugins' cheeks setting (off looks like Studio);
  select it in REAPER under Options, Themes, NIRUX Studio Wood
- Manual: NIRUX Studio Wood in chapter 12

## 0.15.37 (2026-12-16)

- nirux-audio 0.26.0: NIRU 4T DARKNESS, a four-track composing
  instrument (CLAP, VST3) and standalone app (niru4tdarkness, in the
  launcher): eleven sources in six variants (abyss, choir, bowed metal,
  felt piano, vibraphone, strings, muted brass, upright bass,
  wavetables, tape loops, atmospheres), two effect slots per track, a
  cassette console, a master with a huge reverb, tape delay, tape
  machine, glue and limiter, eight morphing snapshots, Mutate,
  four-track bounce kept in the project, 62 presets
- nirux-audio 0.26.0: the reverb, tape, keys, synth, ambience, sampler
  and decoders are shared engines; the existing plugins sound exactly as
  before
- Manual: NIRU 4T DARKNESS in chapters 10 and 12, a new tip

## 0.15.36 (2026-12-16)

- NIRULOCK 0.49.0 / NIRUSCREENSAVER 0.32.0: `ready`, an 8-bit start
  screen (NIRUX logo in blocks, BASIC prompt, typing screensaver,
  optional CRT); [ready] palette, border, crt, logo, afk, banner,
  real_figures (NIRUKIT 0.15.0)
- NIRULOCK 0.49.0: `nirulock --preview [--config-file PATH]` (a window,
  never a lock); show_afk and layout switches ([ascii] scanlines,
  [hacker] scanlines/boot, [bbs] dial/redial, [jussi] retune, [satie]
  reload)
- NIRUSCREENSAVER 0.32.0: follow_lock (the lock's own scene and
  settings)
- NIRUSETTINGS 0.16.0: only the chosen layout's/scene's settings shown
  (visible_when), Preview (p) for the lock screen
- NIRULAUNCHER 0.34.0: ready rows and Follow the lock in the Screensaver
  view
- Manual: The ready layout, Layout switches, Preview the lock screen,
  Follow the lock's look; four new tips

## 0.15.35 (2026-12-16)

- nirux update (the target installer of an update) now writes the Monday
  nirux-report.timer too; 0.15.34 wrote it only on a fresh install, so
  updated hosts relied on the login and wake hooks alone.

## 0.15.34 (2026-12-16)

- nirux report week (--json): weekly report per host (battery health and
  change, power hogs sampled on battery, meeting/focus time, WM/bar
  crashes and restarts, boot to desktop, disk, pending updates), Monday
  notification, ~/.config/nirux/report.toml; yggdrasil posts one
  combined Discord report Monday 08:00, hosts with the webhook post a
  fallback when yggdrasil did not. Numbers and program names only.
- NIRULOCK 0.48.0 / NIRUSCREENSAVER 0.31.0 / NIRULAUNCHER 0.33.0:
  afkclock layout and scene (big segment clock, AFK time away, styles
  vfd, amber, flip, accent), about 0.3 % CPU on a 25 % quota.
- NIRUBAR 0.47.0: calmer powerhog icon (icon only, 120 s average over 80
  % of one core or 2000 wake-ups/s, hysteresis), day totals for the
  weekly report. NIRUWM 0.51.2: event record for the weekly report,
  bundles NIRUBAR 0.47.0.
- NIRUX AUDIO 0.25.0: wood cheeks (walnut, ebony, off) on every plugin.
  NIRUSETTINGS 0.15.0: settings for all of the above.

## 0.15.33 (2026-12-15)

- NIRUBAR 0.46.0: new powerhog module in the default list (after dnd).
  Hidden until the computer runs on battery and one program has cost
  over 25 % of a core or 200 wake-ups a second for 30 s; then it shows
  the program's name, and a click lists the costliest programs (CPU %,
  wake-ups a second) with System monitor and Power profile. Nothing is
  sampled on AC (kernel power_supply events wake it). [bar.powerhog] and
  NIRUSETTINGS Bar > Power hogs set the thresholds. Manual: chapter 4.
- NIRUWM 0.51.0: automatic meeting mode, on by default. When a call app
  (a browser with Teams, Meet or Jitsi, Zoom, Discord, Slack ...) uses
  the microphone or a camera for 8 s, meeting mode and its Do Not
  Disturb come on; 45 s after the call the mode and DND from before come
  back. A mode you choose during the call stays, meeting, strict,
  studio, present and game are left alone, and DAWs, Wine and JACK never
  count. [modes.auto_meeting] and NIRUSETTINGS Window manager > Meeting
  mode. Manual: chapter 10.
- NIRUX tips: at most one short low-priority tip a day at the first
  login or unlock (never while locked, in DND or a busy mode), always
  with your own keys, new features first after an update, tips about
  features in use skipped. Show more, Next tip and Turn off tips;
  niructl tip, niructl tip --list; NIRUSETTINGS System > Tips (daily,
  weekly, after updates). tests/tips.sh checks every tip before each
  release. NIRUNOTIFY 0.16.0 runs the tip actions. Manual: chapter 10.
- NIRUDEMO 0.5.0, NIRULOCK 0.47.0, NIRUSCREENSAVER 0.30.0: the demo and
  the hifi, board and noir lock layouts and screensaver scenes send
  their frames through shared memory (MIT-SHM, NIRUKIT 0.14.0); the demo
  draws a frame ahead. Same pixels, fewer wake-ups, far fewer late
  frames on a slow CPU; NIRU_NO_SHM=1 or a remote display keeps the old
  path.
- NIRUSETTINGS 0.14.1: Power hogs, Meeting mode during calls and Tips
  settings.

## 0.15.32 (2026-12-15)

- NIRULOCK 0.46.0 / NIRUSCREENSAVER 0.29.0 (NIRUKIT 0.14.0): the
  haxxrain lock and screensaver keep their even 15 frames a second on a
  slow CPU, such as a laptop on battery in its power saver. Each frame
  is drawn one frame ahead and handed to the X server through shared
  memory (MIT-SHM) instead of the X socket; at its deadline only the
  copy to the screen is left. The picture is pixel for pixel the same; a
  remote display without MIT-SHM works as before.
- New look haxxrain-calm (lock layout and screensaver scene): the
  haxxrain rain and chrome NIRUX logo without the bands of text gliding
  by; the lock keeps its prompt with the clock, the screensaver shows
  the clock under the logo. NIRUSETTINGS 0.13.0 offers it. Manual: the
  lock and screensaver chapter.

## 0.15.31 (2026-12-15)

- NIRUBAR 0.45.0 / NIRUWM 0.50.0: Super+Alt+W cycles which workspaces
  the bar shows (all, occupied: with windows and the active one, active,
  none) and Super+Alt+Shift+W their style (numbers, retro chrome block
  digits with a 150 ms transition of the active workspace, icons, words,
  roman). One choice for every screen, an OSD on each change, kept
  across restarts in ~/.local/state/nirubar/workspaces.toml;
  [bar.workspaces] (show, style, animate, icons, words) sets the
  defaults. A workspace asking for attention is always shown (a small
  mark under none); desktop modes still hide the workspaces as before. A
  right click on the workspaces chooses both; niructl bar workspaces
  show|style VALUE does it from a terminal.
- NIRUSETTINGS 0.12.0: the bar's default module list with dnd after
  mode; Bar > Workspaces with show, style, animate and editors for the
  icon (picker with preview) and word of each workspace.
- Manual: the bar chapter (which workspaces and their style),
  NIRUSETTINGS, regenerated keys, commands and configuration reference.

## 0.15.30 (2026-12-14)

- NIRUDEMO 0.4.1: a demo you start yourself (nirudemo, Super+Alt+D, the
  launcher) plays its music even while Do Not Disturb is on; DND is for
  notifications. The screensaver demo scene stays silent under DND, and
  --silent still turns the music off.
- NIRUWM 0.49.2 (0.49.1 included): niructl dnd without a word prints the
  Do Not Disturb status instead of panicking; niructl subcommands take
  their remaining arguments checked, so a missing argument is an error,
  never a panic. Bundles NIRUBAR 0.44.3.
- NIRUBAR 0.44.3 (0.44.2 included): the dnd bell (left click toggles Do
  Not Disturb, right click opens its panel) is in the default bar
  modules again, right after mode; nirux update adds it where [bar]
  follow_default_modules = true. It renders only when DND changes (a
  watch on NIRUNOTIFY's state folder), so the idle session keeps its
  wake-up rate.
- Manual: demo music and DND (chapter 6), niructl dnd (chapter 10), the
  bar's default list and Quick Settings (chapter 4), regenerated
  configuration reference, keys and niructl commands.

## 0.15.29 (2026-12-14)

- NIRUDEMO 0.4.0: the new default demo NIRUX - DEMO I - THE EPIC WM
  (Super+Alt+D, demo in the launcher, the screensaver demo scene):
  binary rain falls into the chrome NIRUX logo, copper bars and a sheen,
  a starfield and sine scroller with the logo bouncing on the beat, a
  key-change flash and a title card, synced to its music. The
  Ginnungagap demo is retired (its song stays; nirudemo ginnungagap
  plays the new demo).
- Song 14, Bifrost (nirux-14-bifrost.ogg): the NIRUX signature tune, an
  original C64-style piece for strictly three SID voices, E minor at 140
  BPM with a key change up, about three minutes, looped; installed with
  the NIRUX music in ~/.local/share/nirux/music.
- NIRUWM 0.49.0: Super+Shift+T reopens the last closed window on its
  workspace (the last 10, each press goes further back; niructl
  reopen-closed, niructl closed; [reopen] enabled = false turns it off).
  Bundles NIRUBAR 0.44.1, which accepts the new [reopen] table.
- Manual: the new demo and song (chapter 6), reopening closed windows
  (chapter 2), regenerated keys, niructl commands and configuration
  reference.

## 0.15.28 (2026-12-14)

- Idle chain: screensaver after 15 min, lock 5 min later, display off 5
  min after the lock on AC; on battery the lock and display-off come
  after 2 min each (NIRUWM 0.48.0, new [idle] *_battery keys). Plugging
  in or out takes effect at once, also while the screensaver or lock
  shows. Display-off is timed from the lock (also a lock by hand) or the
  last input at it. Values still at the old default 15 move to 5 once,
  with a config history entry.
- haxxrain: the lock spells NIRUX, A MINIMAL X11 DESKTOP and the AFK
  time; the screensaver adds the clock; the host name is gone; AFK
  counts from the last input (NIRUKIT 0.13.0, NIRULOCK 0.45.0,
  NIRUSCREENSAVER 0.28.0).
- NIRUSETTINGS 0.11.0 and NIRULAUNCHER 0.32.0 show the battery timers.

## 0.15.27 (2026-12-14)

- nirulock 0.44.0: NIRUX haxxrain, a new lock layout (layout =
  "haxxrain"): binary rain whose bits are the real ASCII of NIRUX, A
  MINIMAL X11 DESKTOP, the time and the host name, in the theme's
  accent, behind the chrome NIRUX logo; now and then a band resolves
  into plain text in the retro font and glides by; the prompt under the
  logo; completely silent
- niruscreensaver 0.27.0: the haxxrain scene, the same rain without the
  prompt; the logo dissolves into the rain and forms again elsewhere
  every 150 seconds
- nirusettings 0.10.1: haxxrain in the lock layouts and screensaver
  scenes
- NIRUKIT 0.12.0: the chrome logo and the haxxrain scene are shared code
  (NIRULOGIN keeps its own copy for now)

## 0.15.26 (2026-12-13)

- nirux-audio 0.24.0: NIRUDAMB All Notes Off (CC 123) lets every note go
  with its normal release (held, sustained, latched and RITUAL notes),
  All Sound Off (CC 120) stays the hard stop of every voice and tail; no
  hung notes after a Pitch or source change under held keys; Spectral
  Freeze spreads its work more evenly (lower worst-case cost, same
  sound)
- reaper-suite 1.6.1: reaper-suite --keys status lines its columns up
  (the Ctrl+Alt+C row)
- Keyboard lighting: the watcher reads keyboard.toml only after noting
  its change, so a file saved while it was reading is never taken half
  written

## 0.15.25 (2026-12-13)

- reaper-suite 1.6.0: REAPER studio keys written once per keys version
  while REAPER is closed (E delete and record again, Alt+E stop and
  save, Shift+E save and record again, C metronome, Shift+C count-in,
  Ctrl+Alt+C pre-roll, R arm, I input monitoring, N named track with an
  Auto Color prefix, Alt+M Send to MASTERLAB, F3 panic); keys you bound
  yourself are kept, reaper-kb.ini is backed up first
- A learnable Behringer FCB1010 layout (reaper-suite --pedal learn):
  bank 0 Record and bank 1 Tracks, expression pedals for master and
  metronome volume that glide; printable cheat sheet in the manual
- REAPER defaults version 3: pre-roll before recording, 2 measures;
  nirux update and nirux extras update run the new studio keys step
  (NIRUX_STUDIO_KEYS=0 skips it)

## 0.15.24 (2026-12-13)

- Desktop modes from this computer's own baseline (NIRUWM 0.47.0):
  Default, Meeting (Do Not Disturb for calls and reminders, microphone
  on, balanced power), Focus (Do Not Disturb, a little dimmer, a quiet
  bar, 25 min offered), Strict focus (the bar shows only date and clock,
  notifications held and shown afterwards, critical alerts still come
  through; leave it by clicking the clock, Super+Ctrl+Escape, niructl
  mode default or its timer), Studio (plus Do Not Disturb and
  performance), Evening (night light 2700 K, brightness 40 %, a little
  quieter), Present, Game and your own modes ([[modes.custom]],
  [modes.NAME]); modes never stack, persist across a restart and skip
  what a computer lacks; niructl mode baseline show|save|reset and Save
  current as this computer's default in NIRU Settings
- NIRUBAR 0.44.0: every panel follows one pattern (state, quick choices,
  items, More…); sliders for volume, microphone and brightness; a live
  microphone level meter; new menus for the microphone, brightness (per
  display, night light), Wi-Fi (nearby networks), Tailscale (exit node,
  copy IP, peers), displays, Do Not Disturb (30 min, 1 h, until morning,
  calls and reminders only), headset, drives, disk (biggest folders,
  clean up), recording, dictation, clock (note, timer), weather places,
  updates and restart; headset, drives, recording, dictation and media
  show only when relevant; 24 h history graphs for CPU and temperature,
  memory, network (today's totals) and battery with charge cycles
- NIRUNOTIFY 0.15.0: Do Not Disturb levels (meeting, hold with one
  summary card afterwards), timed Do Not Disturb (--minutes, --until)
  that survives a restart, nothing pops up while presenting, dnd_allow
- NIRULAUNCHER 0.31.1 (the new modes in the Modes view and in search),
  NIRUSETTINGS 0.10.0 (Work modes, the bar's quiet, contextual and
  history settings), NIRUTODAY 0.4.1 (a crash on an & next to multi-byte
  text in a feed)
- External monitor brightness over DDC/CI is opt-in: nirux extras
  install ddc (ddcutil, i2c-dev, i2c access; uninstall undoes only what
  NIRUX added); nirux doctor hints at it and --fix never installs it
  without the opt-in; niructl brightness list and --display
- Manual: bar menus, sliders, contextual modules, history graphs, quiet
  and strict bars, desktop modes with every key, Do Not Disturb levels,
  DDC brightness, commands and troubleshooting

## 0.15.23 (2026-12-13)

- Nirufont is the look of the whole suite: NIRUX installs Nirufont 0.1.1
  as a pinned, signature-checked component (per user, plus a system copy
  for the greeter) with a fontconfig snippet that only adds Nirufont
  Icons and the runes as fallbacks; your own font choices and system and
  browser fonts stay as they are; nirux doctor has one Nirufont check
- Apps use Nirufont Sans for text, Nirufont Mono in terminals and
  Nirufont Icons (Outline, Solid for alerts and active state) with the
  old fonts as fallback: NIRUBAR 0.43.0, NIRUWM 0.46.0, NIRUTERM 0.5.0
  with NIRUPROMPT, NIRULAUNCHER 0.30.0, NIRUNOTIFY 0.14.0, NIRUSETTINGS
  0.9.1, NIRULOCK 0.43.0 (runes option), NIRUSCREENSAVER 0.26.0, NIRUFM
  0.11.0, NIRULOGIN 0.7.0 and the other apps on NIRUKIT 0.11.0; old Font
  Awesome and Nerd glyph settings map to Nirufont icons
- JetBrains Mono, Font Awesome and the Nerd symbols stay installed for
  this release as fallback and can be dropped in a later release; no
  packages are removed; the manual describes Nirufont

## 0.15.22 (2026-12-13)

- nirux-audio 0.23.0: NIRUDAMB REGISTER moves every note in semitones,
  octaves or scale steps and folds notes above a CEILING or below a
  FLOOR; the app default (SETUP, shared with the plugin) is darker: 3
  semitones down under C4, chosen by measuring every patch. Patches, set
  lists and projects without their own register follow it, so they now
  play 3 semitones lower.
- NIRUDAMB custom PULSE kits on the new KIT page: pad names from files,
  rename, folder as kit, kit files, missing samples found again, collect
  for another machine, audition, per-pad edit, round robin and CHOP TO
  PULSE with field recording.
- NIRUDAMB Ambience source (six synthesized places) with four new
  patches; plugin projects (REAPER) keep the loopers' loops; Darkness
  from 0 no longer clicks; a patch change under a held key no longer
  hangs a note.

## 0.15.21 (2026-12-12)

- NIRUX AUDIO 0.22.0: NIRUDAMB decaying memory loopers on every channel
  (record, overdub, play, clear on the bar; each pass wears the loop
  like tape), the DESCENT macro that takes a patch down with a mapping
  per patch, and gestures that record DESCENT or any knob as a loop; the
  manual documents them

## 0.15.20 (2026-12-12)

- NIRUX AUDIO 0.21.0: NIRUDAMB RITUAL (the patch evolves on its own over
  10 to 40 minutes), KEY (every channel, PULSE and the keyboard in one
  root and mode, with chords and drift), stem recording in the app, CC
  120 apart from CC 123, unsaved marks for data edits and learn, and a
  lighter Spectral Freeze; the manual documents them

## 0.15.19 (2026-12-11)

- NIRUX AUDIO 0.20.0: NIRUDAMB scenes also hold the effects, Space,
  Breath and PULSE's bus; while a scene morphs, a channel it brings in
  starts at once and one it takes out leaves at the end (it was a short
  burst before); the factory patches play at about the same loudness
  (-17 LUFS within 3 LU).
- NIRUDAMB: PULSE follows the host's or the app's time signature (METER
  on LIVE) and has its own output; undo covers PULSE steps, scenes,
  routing and learn, and the host is told the project changed; no tick
  when a channel's drive starts; Space rooms are ready in the background
  and the convolver's peaks are a quarter of what they were at small
  buffers.
- NIRUDAMB app: only one runs at a time (starting it again brings the
  window up); no display is reported instead of playing silently; SETUP
  counts our own JACK overruns and hides raw and HDMI outputs behind
  ADVANCED; the MIDI page is one routing view; a fresh start opens Init;
  small window tiles show the whole editor.

## 0.15.18 (2026-12-11)

- NIRUX AUDIO 0.19.1: NIRUDAMB's Shimmer Down no longer runs away (Grain
  Reliquary and Backward Liturgy went silent after about 12 s with a
  chord held; every patch now holds a chord for 60 s and the shimmer
  tail still dies away).
- NIRUDAMB app: MIDI clock is followed between ticks, so PULSE plays
  every step once and on time (it doubled or lost hits and was up to 21
  ms off at 1024 frames); Song Position Pointer and Continue resume at
  the right place; MIDI input is time stamped by the ALSA sequencer.
- NIRUDAMB: --set FILE opens the set list on its first patch; computer
  keyboard notes (KEYS) end when the window loses the focus; a MIDI
  keyboard unplugged with keys or the pedal down lets them go; the KEYS
  octave and velocity text is readable and long LCD help wraps.

## 0.15.17 (2026-12-11)

- NIRUSPOT 0.3.0: the Spotify receiver reports the position you hear
  (corrected for the output latency) on a private status socket and uses
  a 40 ms output buffer instead of the sound server's default (about 145
  ms, played in 105 ms blocks). Measured in a private PipeWire: shown
  position within 2 to 3 ms of the heard audio (was 125 ms ahead), no
  dropouts with every core busy.
- NPLAY 2.3.0: shows that position while this computer's receiver plays
  Spotify (the Web API stays for other devices); pauses and resumes show
  at once. New setting spotify_local_output_buffer (ms, default 40).
- NIRUAMP 0.10.0: the spectrum places every NIRUAUVI frame by its
  capture time and draws on an even clock (up to 60 fps) with glide;
  per-bar jerk about half, click to bars about 10 ms at 30 fps.
  Settings: Smoothing (visualization_smoothing). The LED clock slews
  small corrections instead of jumping.

## 0.15.16 (2026-12-11)

- NIRUX AUDIO 0.19.0: NIRUDAMB gets PULSE, a dark rhythm channel (eight
  drum voices, a 16 to 64 step sequencer per voice, patterns per scene,
  fill and variation, a lo-fi drum bus, NIRUBEAT kit import), an FX slot
  per channel, Distance, Shimmer Down, Freeze, Space and Breath on the
  master, the audio input as a source, Resample loops, Stretch, MIDI
  routing per device, KEYS for laptop play, a key map, F1 help and undo;
  53 patches.
- Manual: NIRUDAMB PULSE, Input, Resample, effects, MIDI routing and
  KEYS in chapters 10 and 12.

## 0.15.15 (2026-12-11)

- NIRUPRES 3.1.1: clicking a layout in Choose layout adds the slide
  again, and clicking a slide in the presentation overview goes to it;
  the mouse wheel still scrolls the grid.
- NIRUPRES 3.1.1: keyboard selection in both grid dialogs (arrows, Page
  Up/Down, Home/End, Enter); the overview starts on the current slide.
- NIRUPRES 3.1.1: clicks and keys that arrived during drawing are
  handled at once instead of waiting for the next event.
- Manual: the grid dialog keys in chapter 12.

## 0.15.14 (2026-12-11)

- NIRUX AUDIO 0.18.0: NIRUDAMB, a dark ambient scene console. Six
  layered channels (drones, choirs, strings, brass, bowed metal, sub,
  textures, your samples), eight morphing scenes per patch, set lists,
  keyswitches and MIDI learn; CLAP and VST3, plus the standalone app
  nirudamb (in the launcher) that records to ~/Music/NIRUDAMB.
- Manual: NIRUDAMB in chapters 10 and 12; on a NIRUBOOT computer,
  ~/install-nirux installs the latest signed release (chapter 1).

## 0.15.13 (2026-12-11)

- NIRULOCK 0.42.2: the ascii and ascii-cava banner no longer drifts up
  to a character right when music starts (or a key is pressed) during
  the typing; every cell uses NIRUKIT 0.10.1's pen positions and typing
  steps draw rows whole, as a repaint does.
- NIRUSCREENSAVER 0.25.2: the ascii scene's banner uses the same pen
  positions and sits on the same pixels as the lock screen's.

## 0.15.12 (2026-12-10)

- NIRUWM 0.45.0 / NIRUBAR 0.42.0: brightness on the eye scale
  (brightnessctl -e style, exponent 4) in niructl and the bar, with the
  same number in both; [brightness] dim_below_floor (default true) dims
  in software below the backlight's floor (never black), applied
  together with the night light in one gamma change; niructl brightness
  info.
- NIRU Settings 0.8.0: create, change and remove binding modes on the
  Key bindings page exactly as NIRUWM reads them;
  brightness.dim_below_floor; drift test checks the mode syntax against
  NIRUWM.
- NIRULOCK 0.42.1 / NIRUSCREENSAVER 0.25.1: dead keys and Compose in the
  password field; --config exits 1 on a value that cannot be used and
  names key, value and what is allowed (a lock with bad values still
  locks with defaults). NIRUREMOTE 0.3.3: the password gate composes
  dead keys; own desktops use evdev keycodes (AltGr, arrows, Super,
  Menu).
- nirux fleet: the health probe finds the NIRU-SESSIOND idle task over
  SSH (void3 no longer reports 'niruidle not running').

## 0.15.11 (2026-12-10)

- NIRULOCK 0.42.0 and NIRUSCREENSAVER 0.25.0 (NIRUKIT 0.10.0): new lock
  layouts and screensaver scenes hifi (a 1970s hi-fi rack with VU
  needles from NIRUAUVI), board (a split-flap departure board, private
  by default: [board] show_details = false; flap_sound) and noir (a film
  noir room; [noir] rain_sound, off by default).
- NIRUAUVI 0.2.0: the window moves like the lock screen's spectrum
  (capture-time frames, even 60 fps clock, glide; smoothing calm,
  balanced, direct) and redraws only what changed: at full HD bars,
  mirror and Noir use under 10 % of a core (0.1.0: 60 to 70 %), scope
  and radial about a third. Silence still costs nothing.
- NPLAY 2.2.1 tags its players' streams (nplay.stream = true, mpv's
  stream named NPLAY) and NIRUAMP 0.9.1's EQ matches that tag, so
  NPLAY's music is found without reading the process tree.
- NIRUSETTINGS 0.7.0: every 0.15 setting (new lock layouts and
  board/noir switches, spectrum source and motion, tabs and remote bar
  modules, mode and layout icons, every NIRUWM layout, scroll, new key
  actions); its tests now compare the schemas with the real programs
  (pinned and main) in CI.
- NIRUBAR 0.41.4 (bundled by NIRUWM 0.44.1): a workspace saved with a
  NIRUWM 0.43 layout (bstack, deck, grid, ...) no longer makes the
  shared configuration invalid for the bar.
- Manual: chapter 06 (hifi, board, noir), 12 (NIRUAUVI 0.2, EQ, NIRU
  Settings), regenerated configuration reference.

## 0.15.10 (2026-12-10)

- NIRULOCK 0.41.0 and NIRUSCREENSAVER 0.24.0 (NIRUKIT 0.9.0): the
  NIRUAUVI spectrum is painted at an even 60 fps on the audio's own time
  line and smoothed (new spectrum_smoothing: calm, balanced, direct).
  Frame to frame it moves less than CAVA did (jerk 0.0026 against
  0.0045, the old path 0.038) and shows a beat after about 40 ms (CAVA
  about 88 ms). Manual: spectrum_smoothing.

## 0.15.9 (2026-12-10)

- NIRUAUVI 0.1.0 joins the extras: a smooth audio visualiser (bars,
  mirror, scope, radial, Noir) in a window or a terminal, and a shared
  analysis service. Against CAVA it is smoother, about 60 ms quicker and
  uses half the CPU and memory; it sends nothing in silence. NIRUAMP
  brings it along.
- NIRUAMP 0.9.0: a ten-band equalizer for everything NPLAY plays
  (Spotify through NIRUSPOT included) through a PipeWire filter; the
  Hi-Fi Deck's VU meters show real left and right levels, and the
  spectrum comes from NIRUAUVI. A finished NPLAY service process is no
  longer left behind as a zombie.
- NIRULOCK 0.40.0 and NIRUSCREENSAVER 0.23.0: new spectrum_source
  setting. auto (the default) takes the spectrum from NIRUAUVI when it
  is installed and from CAVA otherwise; CAVA stays the fallback.

## 0.15.8 (2026-12-10)

- NIRUSPOT 0.2.0: volume normalisation on by default (album gain for
  albums in order, else track gain; peak-capped, never clips); sleeps
  after 10 min without playback (leaves Spotify, no traffic or wakeups)
  and NPLAY wakes it on play; audio output closed while paused;
  --check-login.
- NPLAY 2.2.0: nirux handoff moves Spotify with Spotify Connect,
  mid-track without a restart (falls back to starting the track at the
  same second); every computer is its own Spotify device (NPLAY <host>);
  nplay --share-spotify-login HOST copies the login to your own
  computers over SSH, checked there before it is kept
  (--unshare-spotify-login removes it); Spotify follows the
  normalization setting.
- NIRUWM 0.44.0 / NIRU-SESSIOND 0.1.1: no zombie compositor after frugal
  or studio mode stops picom (found on niruxwork); the frugal mode
  message says truthfully what it does (screensaver and lock screen keep
  their look unless their own battery saver is on); new [battery]
  frugal_compositor = false keeps transparency on battery (NIRU Settings
  > Window manager > Battery and power). NIRUSETTINGS 0.6.2 shows the
  switch.

## 0.15.7 (2026-12-09)

- NPLAY 2.1.2 looks for its Spotify engine after PATH also beside itself
  and in ~/.local/bin, so NPLAY and NIRUAMP started from a launcher or a
  service with a short PATH still find the NIRUSPOT that nirux update
  installs (seen on Void).

## 0.15.6 (2026-12-09)

- NIRUSPOT 0.1.1: NIRUX 0.15.5 left NIRUSPOT out of the generation
  because its --version line ended in the librespot version instead of
  its own. 0.1.1 prints only 'niruspot 0.1.1', so nirux update now
  installs it with NPLAY and NIRUAMP on every host.

## 0.15.5 (2026-12-09)

- NIRUSPOT 0.1.0 joins the extras: NPLAY's local Spotify engine, a lean
  Spotify Connect receiver on the librespot crates (PulseAudio/PipeWire
  with ALSA fallback, no listening port, login stored once and reused).
  It is installed with NPLAY (and NIRUAMP) by nirux update on every
  host, so local Spotify now plays on Debian and Void too.
- NPLAY 2.1.1 prefers niruspot over librespot, reports the engine and
  whether the Spotify login is stored in nplay --doctor, and shows the
  engine's own error (authorization needed at once). NIRUAMP 0.8.1
  updates its Spotify texts.
- Manual: 12 extras has a NIRUSPOT section.

## 0.15.4 (2026-12-09)

- Security: NIRUREMOTE 0.3.2 confirms the lock on detach of an own
  desktop (the lock screen must hold pointer and keyboard) and fails
  closed: an unconfirmed desktop shows only a password gate (PAM) at the
  next attach, before any picture, input, clipboard, files or sound.
  NIRULOCK 0.39.2 takes the grabs from a busy desktop (an open menu) by
  releasing buttons, pressing Escape and unmapping popups, and adds
  --check-password.
- NIRUREMOTE 0.3.2: a copy made on the client while the viewer has focus
  reaches the host.
- NIRUBAR 0.41.3 (bundled by NIRUWM 0.43.3): popup icons get a measured
  column, so wide Font Awesome glyphs no longer overlap their labels.
- NIRULAUNCHER 0.29.2: file search and provider tests are deterministic
  under load.
- nirux doctor over plain SSH derives /run/user/UID and its session bus
  when XDG_RUNTIME_DIR is unset (no false PipeWire is not running).

## 0.15.3 (2026-12-09)

- NIRUBAR 0.41.2: the layout module shows one stable icon (Font Awesome
  th-large) and the layout's name again, on every host, also those with
  only Font Awesome 4 and no Nerd Font. Per-layout glyphs are opt-in
  with [bar] layout_icon = "per-layout" and fall back to the classic
  icon; a missing layout or mode glyph never becomes a lone letter. The
  Bluetooth icons are Font Awesome 4 glyphs too.
- NIRUWM 0.43.2: mode icons are Font Awesome 4 glyphs (clock,
  crosshairs, users, desktop, headphones, gamepad), and [bar]
  layout_icon is accepted.
- nirux doctor checks that an installed font covers the Font Awesome 4
  bar icons, and says when layout_icon = "per-layout" has no Nerd Font 3
  to draw from.

## 0.15.2 (2026-12-09)

- NIRUREMOTE 0.3.1: the first connection to a new own desktop no longer
  fails with "desktop ... does not answer" (found in the end-to-end test
  between two real hosts), and connect --kind desktop no longer warns
  about the host's locked screen, which an own desktop does not show.

## 0.15.1 (2026-12-09)

- NIRUREMOTE 0.3.0 (extra): the native viewer niruremote-viewer carries
  video (H.264 on the GPU with VA-API or OpenH264, sharp text once the
  picture stands still, rate adapted to the link), sound, the clipboard
  both ways and files (into ~/Downloads/niruremote) over one SSH
  channel. Own desktops (niruremote connect HOST --kind desktop): a
  private NIRUX desktop on the host in the size of the viewer, kept like
  a tmux session and locked with NIRULOCK when you leave. Saved RDP, VNC
  and SSH connections, passwords only in the login keyring. The extra
  now installs niruremote, niruremote-viewer and niruremote-desktop.
- NIRULAUNCHER 0.29.1: the Remote view (nirulauncher --remote) lists
  saved connections and the tailnet's machines with their state and
  connects to a screen, one monitor or an own desktop. NIRUBAR 0.41.1:
  the remote module shows the sessions this computer views with their
  link health and a Disconnect, and the privacy module shows who views
  this computer. NIRUWM 0.43.1 puts remote right before tailscale in the
  default bar modules (also in the NIRUX example config).
- Fixed: layout and mode icons drawn as a box on hosts whose fonts lack
  the glyphs. NIRUBAR takes an icon from any installed font that has it
  and otherwise shows the first letter, the deck layout uses a glyph
  every NIRUX Nerd Font has, the launcher's Modes view leaves out an
  icon no font has, and nirux doctor says when no installed font covers
  the bar icons.
- Fixed: nirux update over SSH (a fleet rollout) applies the theme to
  GTK, Qt and btop with the new nirux-core, so nirux theme-apps status
  is up to date right after the update.

## 0.15.0 (2026-12-09)

- More layouts (NIRUWM 0.43.0): bstack (Super+Ctrl+B), bstack-horizontal
  (Super+Ctrl+Shift+B), deck (Super+Ctrl+D), grid (Super+Ctrl+G) and
  gaplessgrid (Super+Ctrl+Shift+G); size weights per window in the stack
  (Super+Shift+L grows, Super+Shift+H shrinks, Super+Shift+O resets);
  window marks to jump back to a window. All of it survives niructl
  restart-wm.
- Scroll works like niri: columns of 1/3, 1/2, 2/3 or full width
  (Super+Ctrl+W), several windows per column (Super+Ctrl+I takes in,
  Super+Ctrl+X puts out), and the view glides to the focused column. The
  Super+E overview shows a Scroll workspace as a strip of its columns,
  with labelled cards for the columns off the screen.
- NIRULAYOUT 0.1.0, a new app: every layout as a card with a live
  diagram of the workspace you are on. Super+Alt+L, the Layouts row in
  NIRU Actions or the application menu.
- NIRUBAR 0.40.0: a tab row for monocle and deck workspaces (the new
  "tabs" module, added after "workspaces" in the default list), a layout
  quick list (right click opens NIRULAYOUT) and the mode picker, one
  icon for the desktop mode. The bar follows the window manager's event
  stream, so it changes at once and does not wake up while idle.
- Desktop modes in one place: normal, focus, meeting, present, studio
  and game, from the bar's mode picker, the new Modes view in NIRU
  Launcher 0.28.0 or niructl mode set NAME. Studio still turns on by
  itself with REAPER.
- niructl subscribe prints the window manager's state and every change
  as JSON lines, for scripts and the suite's own programs.
- The theme reaches programs outside the suite: GTK 3, GTK 4 and
  libadwaita, Qt 5 and Qt 6 (qt5ct and qt6ct are now installed), Helium
  (its accent colour, through a small root-owned helper) and btop. nirux
  theme-apps status shows what is managed; files you wrote yourself are
  never overwritten; ~/.config/nirux/theme-apps.toml turns programs off.
- NIRU-SESSIOND 0.1.0: the session daemon, the idle ladder, the
  clipboard history and the touchpad gestures run in one process instead
  of four, with a restart of a task that fails and the separate programs
  as a fallback. It takes over at the next login or niructl restart-wm.
- Log out and in once after this update: the session then sets the Qt
  theme variable and stops forcing GTK to Adwaita dark.

## 0.14.3 (2026-12-08)

- NIRUX AUDIO 0.17.1: no clicks when NIRUMASTERLAB Weight, NIRUBEAT Tape
  or NIRUVERB Swell move (smoothed and crossfaded); load-tolerant CPU
  cost tests.
- NIRUWM 0.42.2: on Void the session waits at most 0.4 s for the default
  audio output before the window manager starts (was up to about 1.5 s);
  bundles NIRUBAR 0.39.2.
- NIRUBAR 0.39.2: the bar and its panels set WM_CLASS nirubar/Nirubar.
- The nirux-core repair says "signature and checksum checked" only when
  the signature was verified; under NIRUX_SIGNATURES=warn it says what
  was not checked.
- Release files: each delta is made and listed in SHA256SUMS once.
  Performance gate: rebuilds its base image when the VM password is
  missing and exits 2 (not 1) when setup fails.

## 0.14.2 (2026-12-08)

- NIRUX AUDIO 0.17.0: NIRUKEYS plays the Salamander Grand Piano by
  default when its sample pack is installed (nirux-audio piano install,
  about 113 MB, SHA-256 checked) and the modelled grand otherwise. Saved
  projects and presets keep their instrument.

## 0.14.1 (2026-12-08)

- Phase 8 as described under 0.14.0, now published: the 0.14.0 tag
  stopped before publishing because NIRUWM 0.42.0 bundled NIRUBAR 0.39.0
  while NIRUX pins 0.39.1. NIRUWM 0.42.1 bundles NIRUBAR 0.39.1.

## 0.14.0 (2026-12-08, tagged but not published; released as 0.14.1)

- Phase 8 "it just works". Search and settings: NIRUPANEL (Super+Space)
  is the complete search (apps, files, settings, windows, commands,
  fleet, manual, clipboard, notifications) with a Top hit, a preview and
  actions; NIRULAUNCHER (Super+Shift+P) stays the quick picker, and both
  rank with one suite search engine (NIRUKIT 0.7.0). `nirulauncher
  --find` searches from the command line. No key binding changes
  (NIRULAUNCHER 0.27.0, NIRUWM 0.42.0).
- NIRUSETTINGS 0.6.1 is the one place for every setting: a System
  section (updates, backup, snapshots, NIRUPANEL), the NIRUX switches,
  `--show ID` to open a setting, and the same search engine.
- Notification centre: `nirunotify --center` shows the session's
  notifications grouped by app, with Open, Dismiss, Clear all and Do Not
  Disturb; the bar, NIRUPANEL and `niructl notifications` open it
  (NIRUNOTIFY 0.13.0, NIRUBAR 0.39.1, NIRUWM 0.42.0).
- NIRUX says on screen when it changes something by itself: frugal mode,
  the automatic power profile, the night light's evening and morning
  (NIRUWM 0.42.0) and the automatic rollback, each with a Settings… or
  What happened… button. `[notices] auto_changes = false` in
  `~/.config/niruwm/config.toml` keeps the first three quiet.
- Fast everywhere: a performance gate measures every release in an
  x240-class VM (time to greeter, login to WM, bar and wallpaper,
  launcher and panel open, session memory, idle wakeups) against a
  stored baseline (`nirurel suite --perf`, manual chapter 17). An idle
  bar sleeps until the next minute (NIRUBAR 0.39.1), the keyboard
  watcher wakes once a minute without a VIA keyboard, and the Polkit
  agent no longer starts the accessibility bus at login (NIRUWM 0.42.0).
- NIRUX AUDIO 0.16.0: thirty-one plugins, with NIRUUTIL (utility and
  meters), NIRUREPAIR (denoise, hum, de-click, de-clip), NIRUSHAPE
  (drawn shapes, trance gate, stutter), NIRUREF (loudness-matched
  reference tracks) and NIRUKEYS (pianos, electric pianos, organ, tape
  choir); new modes (NIRUCOMP multiband, NIRUEQ dynamic bells,
  NIRUMASTER clipper, NIRUDARK spectral freeze), MIDI CC in VST3,
  NIRUMASTERLAB delivery fixes, and an audio quality gate that every
  release passes.
- NIRUBAR 0.39.1: after presenting (or on battery with a long media
  title) the bar no longer keeps "+N" modules in overflow beside empty
  space; a still media title is cut to `media_width` and dropped modules
  come back when there is room.

## 0.13.3 (2026-12-08)

- Fix: nirux keyboard, nirux fleet and nirux extras work again. The
  installer of 0.13.2 never made the downloaded nirux-core executable,
  so no machine got it; this update installs it.
- A generation without a working nirux-core fetches the one of its own
  release the first time a command needs it, checked like an update
  (signed SHA256SUMS, then the checksum); NIRUX_CORE_HEAL=0 turns this
  off.
- An update over SSH starts the keyboard watcher on the running
  session's display when none runs.

## 0.13.2 (2026-12-08)

- Rust core for keyboard, fleet and extras: nirux keyboard (the lighting
  and its watcher), nirux fleet, the peer cache and nirux extras now run
  in nirux-core (protocol 2) instead of embedded Python and awk, with
  the same commands, output, JSON and files. nirux keyboard status takes
  about 12 ms instead of 53 ms and the keyboard helper about 1 MB
  instead of 19.5 MB; nirux fleet --json about 85 ms instead of 280 ms;
  vendor extras download in parallel through the content store. These
  commands no longer need Python.
- Fix: the suite's own apps (NIRUSETTINGS, NIRUNOTE, NIRUSYS, NIRUSTORE,
  NIRUTODAY, NIRUGAME, NIRUFLOW, NIRUSEC and the others linked from
  NIRUX generations) are listed in the launcher again (NIRULAUNCHER
  0.26.1).
- Battery saver is now opt-in for the screensaver and the lock screen:
  on battery they keep their full look; battery_saver = true in
  screensaver.toml or lock.toml (or NIRU Settings > Screensaver and Lock
  screen) brings back the still scenes (NIRUSCREENSAVER 0.22.1, NIRULOCK
  0.39.1, NIRUSETTINGS 0.5.2).
- Shared IPC and uevent: NIRUWM 0.41.1, NIRUBAR 0.38.1 and NIRUNOTIFY
  0.12.1 take the kernel uevent socket and the shared root property
  names from nirux-ipc 0.3.0 instead of copied code; no change in
  behaviour.
- The keys view lists Binding modes in NIRUWM's order (NIRULAUNCHER
  0.26.1). Tests across the suite run in a process group of their own
  and leave no processes behind.
- `nirux keyboard` is part of nirux-core now, in Rust, instead of a Python
  program inside the `nirux` script: the same commands, output, JSON,
  configuration and keyboard behaviour, without Python. `nirux keyboard
  status` answers in about 12 ms instead of 53 ms, and the session helper
  (`nirux-keyboard`) uses about 1 MB of memory instead of 19.5 MB. A watcher
  from the previous version restarts into the new one after the update.
- nirux-core 0.2.0, protocol 2 (the `keyboard` command). `nirux keyboard`
  says so when the installed nirux-core is missing or older; `nirux update`
  brings the new one.
- `nirux fleet` and the peer cache are now part of nirux-core (Rust,
  protocol 2): the same commands, table, `nirux fleet --json` (byte for
  byte), fleet.toml, fleet-known and fleet-pending. `nirux fleet --json` on
  six hosts: about 85 ms instead of 280 ms. Neither needs python3 any more.
- The peer cache also hands out the content store's files, and updates made
  by nirux-core ask the peer too (before only the shell's download path
  did). The server keeps its rules: Tailscale address only, Tailscale peers
  only, by checksum only, read-only, four transfers at a time.
- `nirux fleet top`: the load graph column lines up with multibyte blocks,
  and Ctrl+C quits like q with the terminal restored.
- `nirux fleet`, `nirux peer-cache` and the fleet-wide part of `nirux sync`
  say clearly when nirux-core is missing or too old instead of failing
  quietly.
- `nirux extras` runs in nirux-core (protocol 2): the same commands,
  output, exit status and state files, but `nirux extras update` and
  `nirux extras install NAME...` download the archives of all vendor
  extras at once (four at a time) before the installers run one after
  the other. With 8 vendor extras on a local test server: nothing to do
  0.10 s to 0.02 s; all 8 changed 0.45 s to 0.13 s, and 2.9 s to 0.7 s
  with 0.3 s per request. nirux-core grows by about 82 KB for it. Verified archives go through the
  content store: a reinstall before the next gc downloads nothing, and a
  broken download resumes. Pinned archives are checked against the
  manifest as before and never need a signature of their own.
- `nirux extras` needs nirux-core (every generation since 0.13.0 has it);
  without one it says so instead of falling back to the shell.
- nirux-core 0.2.0 with keyboard, fleet, peer cache and extras is 1.48 MB
  static (about 615 KB with zstd), up from 820 KB in NIRUX 0.13.1.

## 0.13.1 (2026-12-07)

- The suite's key standard in eleven more apps (NIRUKIT 0.6.0): ? or F1
  shows every key from the app's key table, Esc closes the top layer,
  Ctrl+Q or Ctrl+W quits, / or Ctrl+F finds where there is a search, and
  the keys each app had before keep working. HiDPI from one scale
  (NIRU_UI_SCALE, ui_scale in appearance.toml, Xft.dpi); the size at 96
  dpi is unchanged. In NIRUSID 0.2.0, NIRUGAME 0.4.0, niruprodrive
  0.4.0, NIRUTODAY 0.3.0, NIRUFLOW 1.2.0, NIRUDICTATE 0.6.0, NIRUSEC
  0.4.0, NIRU Display 0.6.0, NIRU Theme Selector 0.5.0 and NIRU
  Wallpaper 0.5.0.
- NIRU Login 0.6.0: F1 shows the greeter's keys (the login screen keeps
  every typing key), HiDPI from nirukit::look and the NIRUKIT error
  line; tested as the real greetd greeter.
- Manual: the key standard and HiDPI notes for these apps (chapters 8, 9
  and 12).

## 0.13.0 (2026-12-07)

- Update core in Rust: nirux-core (about 0.8 MB, static) does the heavy
  part of an update for nirux: four parallel downloads with retries and
  resume, zstd deltas, SHA-256 and minisign checks, staging and the
  atomic switch of the generation, and gc. Program files are kept once
  in a content store (othala: 805 MB to 426 MB). nirux keeps every
  command and does the work itself without the core (NIRUX_CORE=off).
- Automatic rollback: after two logins in a row on a new generation that
  never reached a healthy session (NIRUWM session 0.32.0 marks one after
  30 s), the next login goes back to the previous generation with the
  update's configuration snapshot; the nightly update skips that
  release. NIRUX_AUTO_ROLLBACK=0 turns it off. On a NIRUBOOT btrfs
  install a read-only snapshot of / is taken before OS packages change
  (newest three kept; NIRUX_SYSTEM_SNAPSHOT=0 turns it off).
- Release signatures are required: a release without a valid
  SHA256SUMS.minisig is refused and the current installation kept.
  NIRUX_SIGNATURES=warn accepts an unsigned release with a warning.
- Fleet: nirux peer-cache serve hands release files to the other NIRUX
  machines on the tailnet by checksum (NIRUX_MIRROR=peer:HOST, GitHub as
  fallback); nirux fleet --json adds session health, LAN and NPLAY
  fields; NIRUSTORE 0.2.0 has a Fleet view; nirurel 0.2.0 rolls out
  canary first with a health gate.
- An idle desktop sleeps: NIRUWM 0.41.0, NIRUBAR 0.38.0 and NIRUNOTIFY
  0.12.0 wake only when something changes (bar about 3.7 to 0.1 wakeups
  a second, niruwm about 1 to almost none, niruidle 5 to 0.02,
  nirunotify 2.2 to 0.1), and device events are filtered in the kernel.
- Lock before sleep: guarded again at once after an elogind wake; a
  killed locker's readiness marker is removed; on Void, zzz and zzz -Z
  lock every NIRUX session first (/etc/zzz.d hook).
- NIRUWM 0.41.0 for power users: focus and swap by direction, back and
  forth between workspaces, marks (Super+Alt+K), binding modes and
  chords (shown in the bar's layout module), resize by direction and
  niructl subscribe --json. No existing binding changed; new defaults
  only take free keys and never shadow your own. NIRUBAR 0.38.0 adds an
  optional rootname module (xsetroot -name).
- One key standard across the apps (NIRUKIT 0.6.0): ? or F1 shows every
  key, Esc closes the top layer, Ctrl+Q or Ctrl+W quits, / or Ctrl+F
  finds, plus a HiDPI scale (NIRU_UI_SCALE, ui_scale in appearance.toml,
  Xft.dpi). In NIRUFM 0.10.0, NIRUEDITVIEW 0.5.0, NIRUNOTE 1.2.0,
  NIRUSYS 0.2.0, NIRUSETTINGS 0.5.1, NIRUSTORE 0.2.0, NIRULAUNCHER
  0.26.0, NIRULOCK 0.39.0, NIRUNOTIFY 0.12.0 and NIRUSCREENSAVER 0.22.0.
- NIRULAUNCHER 0.26.0: nirulauncher --dmenu (and the nirudmenu link) is
  a drop-in for dmenu and rofi -dmenu in scripts.
- Tests run in a HOME of their own and never touch the real
  installation.

## 0.12.431 (2026-12-07)

- One bar process for every monitor: NIRUWM 0.40.0 starts one NIRUBAR
  0.37.0 (nirubar --all-monitors) for all screens, and it follows
  monitor changes in place instead of restarting. Screens come from
  RandR 1.5 monitors: mirrored outputs are one screen, an xrandr
  --setmonitor split gives two. Two monitors at idle: 8.6 MB and 8
  threads instead of 17.7 MB and 17.
- One session daemon: niructl session replaces five helpers (night
  light, power profile, display and place watchers, lock before sleep)
  and sleeps until something happens; on a laptop at idle 0.03 wakeups a
  second and 3.3 MB instead of 1.0 and 26 MB. It locks the screen before
  suspend through a logind delay inhibitor (systemd-logind and elogind).
  niructl session status shows each part; nirux doctor counts its night
  light as running.
- Frugal mode on battery ([battery] frugal, on by default on a laptop):
  the bar title stops scrolling, the screensaver and lock screen stay
  still and the compositor stops; all of it returns on AC. niructl
  frugal shows the state.
- nirux-ipc 0.2.0 is the one registry of the X11 names NIRUX programs
  share. niructl waits for the window manager's acknowledgements on X
  events (wait_ack) instead of polling: layout save 11.9 to 1.4 ms, lock
  until the lock window is up 46.8 to 32.2 ms. NIRULOCK 0.38.0,
  NIRUNOTIFY 0.11.0 and NIRULAUNCHER 0.25.0 use it; names and formats
  are unchanged, so old and new programs work together.
- NIRULAUNCHER 0.25.0 drops zbus: Wi-Fi and wired control use nirudbus,
  NIRUWM's small D-Bus client (binary 6.69 MB to 4.88 MB).
- Fixes: a bar that starts after another bar already reads PipeWire
  shows volume and microphone at once. Flaky tests fixed in NIRUBAR,
  NIRULAUNCHER, NIRUSCREENSAVER, nirux-ipc and NPLAY (X servers that
  reset between test clients, pipelined replies).

## 0.12.430 (2026-12-07)

- 0.12.428 was published without its checksum list (SHA256SUMS), so no
  machine could install it (0.12.429 was not published). 0.12.430 is the
  same release with the list restored and signed; what is new is
  described under 0.12.428 (GUI apps as generations, much smaller signed
  updates, nirux handoff, NIRUKIT 0.5.0).

## 0.12.429 (2026-12-07)

- 0.12.428 was published without its checksum list (SHA256SUMS), so no
  machine could install it. 0.12.429 is the same release with the list
  restored and signed; what is new is described under 0.12.428 (GUI apps
  as generations, much smaller signed updates, nirux handoff, NIRUKIT
  0.5.0).

## 0.12.428 (2026-12-07)

- Apps update and roll back with NIRUX: 18 GUI apps and extras are now
  part of the program generations (program, desktop entry, icon and data
  switch together; nirux rollback takes them back; status and doctor
  check them). Pins live in the manifest. NIRUSID, the REAPER suite,
  NIRUX audio, NIRUDICTATE and NIRUPRODRIVE keep their own installers.
  The first update moves installed extras into the generation and keeps
  the old files under ~/.local/share/nirux/legacy-apps/ for rollback.
  NIRUSEC and NIRUREMOTE install system files, so this update asks for
  sudo once (the nightly update waits). Dropped installer steps: the
  NIRUSEC cache warm-up, the NIRUNOTE hunspell download, the cleanup of
  old Python programs.
- Much smaller updates: archives are reproducible so the asset cache
  hits, the login wallpaper is no longer shipped twice, and programs
  come as zstd copies or zstd deltas against the installed version
  (0.12.425 to 0.12.426 measured 42.8 MB before, 0.94 MB now). NIRUSYS,
  NIRUSETTINGS, NIRUSTORE, the four games and NIRUX REAPERTHEME now come
  as separate files with a checksum list. minisign and zstd are
  installed with NIRUX.
- Signed releases: every release's checksum list is signed with the
  NIRUX key (minisign). A missing signature only warns in this release;
  an invalid signature, another key or another release is always
  refused.
- nirux handoff HOST (NIRULINK 0.2.0, new core component; NIRUWM
  0.39.0): another NIRUX machine's windows and workspaces open here as
  they were, with the song and queue (NPLAY 2.1, NIRUAMP 0.8), the
  terminal folder and live tmux sessions over SSH (NIRUTERM 0.4), the
  open note (NIRUNOTE 1.1), the clipboard through a secret filter, the
  files the programs name (up to 200 MB, --max-size; never overwritten)
  and Helium's windows and tabs. Restart Helium once after this update
  so it loads the NIRULINK extension. Pair once with nirux handoff trust
  HOST on both machines. The service listens only on Tailscale
  addresses, only once paired, and only for your own untagged machines;
  scrollback, unsaved text and private windows are never sent.
- NIRUKIT 0.5.0: NIRUBAR 0.36, NIRUNOTIFY 0.10, NIRULAUNCHER 0.24,
  NIRULOGIN 0.5, NIRULOCK 0.37, NIRUSCREENSAVER 0.20, NIRUFM 0.9,
  NIRUEDITVIEW 0.4, NIRUPRODRIVE 0.3, NIRUTHEMESELECTOR 0.4,
  NIRUWALLPAPER 0.4, NIRUDISPLAY 0.5 and NIRUDICTATE 0.5 use the shared
  toolkit: the same look, faster first frames (launcher about 3 ms,
  notifications 5 to 9 ms) and less memory. The theme selector and
  wallpaper windows now follow the built-in themes instead of always
  Noir.
- Fixes: a clock that stepped back a little no longer lets a repeated
  sound through the rate limit; the screensaver music shuffles like the
  lock's ([pause_music] shuffle = false in lock.toml for natural order);
  NIRUSEC 0.3.4 shows interface-bound and Tailscale addresses correctly
  in the ports view.

## 0.12.426 (2026-12-06)

- NIRUFM 0.8.0, NIRUEDITVIEW 0.3.0, NIRUPRODRIVE 0.2.0, NIRUTODAY 0.2.0
  and NIRUFLOW 1.1.0 are built on NIRUKIT 0.4.0: the same look, faster
  first frames (NIRUTODAY 18 to 5 ms, NIRUEDITVIEW 20 to 8 ms,
  NIRUPRODRIVE 46 to 29 ms) and less memory for NIRUTODAY and NIRUFLOW.
- NIRUSCREENSAVER 0.19.1: the shared lock-screen code follows NIRULOCK
  0.35.0; the -sid scenes show Title and Artist for tagged audio files.
- nirux keyboard finds the session watcher over SSH (/run/user/UID), and
  an update restarts the watcher into the new version, also over SSH,
  without ever starting a second one.
- NIRUX_SYSTEM_BROWSER=none ignores a Helium on PATH (used by the
  tests).

## 0.12.425 (2026-12-06)

- NIRUGAME 0.3.2: the installer fetches the matching prebuilt binary
  again (0.3.1 still installed 0.3.0).

## 0.12.424 (2026-12-06)

- NIRUSEC 0.3.3 and NIRUGAME 0.3.1 now run on NIRUKIT 0.3.0, the shared
  window shell, widgets and clipboard: the first frame shows sooner
  (about 26 ms) and each uses about half the memory.

## 0.12.423 (2026-12-06)

- NIRUSETTINGS 0.4.2, NIRUSTORE 0.1.3, NIRUSYS 0.1.2 and NIRUSID 0.1.2
  now use NIRUKIT, the shared window toolkit of the NIRUX GUI apps
  (github.com/nirucon/nirukit), instead of their own copies. They look
  the same pixel for pixel; golden images guard every NIRUKIT change.
- NIRUSID draws tile by tile like the other apps: about 5 MB less memory
  while it plays.
- NIRUSYS opens one X connection at the start instead of two.

## 0.12.422 (2026-12-06)

- NIRUWM 0.38.2: niruidle switches the display through DPMS itself
  instead of starting xset, and each idle step (screensaver, lock,
  display off) starts on time instead of up to five seconds late.
- NIRUSHARE 0.4.1: transfers are accepted only from untagged Tailscale
  nodes of your own user, identified by their tailnet names, and the
  sending node is remembered; a device that reports another device's
  hostname is refused.
- The keyboard watcher no longer leaves a [nirux] <defunct> process
  behind.
- nirux update --release with a version that was cleaned up says so at
  once and names the two releases that exist, instead of retrying
  downloads.

## 0.12.421 (2026-12-06)

- Release assets are downloaded once per update: the target apply reuses
  what staging fetched, and unchanged wallpapers and music archives come
  from a checksum-verified cache (~/.local/share/nirux/cache/assets).
- NIRULOCK 0.36.0: a lock that crashes (panic, abort, the OOM killer)
  locks again within about 0.1 s instead of leaving the desktop open.
- NIRUWM 0.38.1: screen events that change nothing (resume, DPMS wake,
  dock) no longer restart every bar or repaint the wallpapers.
- NIRUNOTIFY 0.9.1: sleeps until something happens instead of polling
  (about five times fewer idle wakeups); a popup covered right after a
  raise comes back on top.
- NIRUSTORE 0.1.2: release notes also cover versions whose GitHub
  release was cleaned up.
- The release workflow requires CI to have passed on the tagged commit
  instead of repeating its tests. Removing the boot look or the sleep
  tools from a test root never touches the real system.

## 0.12.420 (2026-12-05)

- NIRULOCK 0.35.0: a new lock layout, `jussi`, a 1950s radio broadcast
  made for the Jussi theme: a valve radio tunes in Stockholm with a green
  magic eye, and a portrait of Jussi Björling builds up as a halftone
  print in the theme's colours. Its pause music is O helga natt. Choose it
  in NIRUSETTINGS (0.4.1) or with `layout = "jussi"` in
  `~/.config/niruui/lock.toml`.
- NIRUDEMO 0.3.0: song 13, O helga natt (Adolphe Adam's Cantique de
  Noël, 1847), arranged in the SID sound (`nirux-13-ohelganatt.ogg`).
- nirusettings 0.4.1: the `jussi` lock layout.

## 0.12.419 (2026-12-05)

- nirux-audio 0.15.0: NIRUMASTERLAB makes you hear a change at once. A
  style, target or variant plays the moment you click it, level matched,
  on a loop of the loudest 15 seconds; listen through every style, star
  and compare blind; hold D for the delta and O for the original. A detail
  layer (ON switch per stage, band solo, full multiband, M/S EQ, EQ curve,
  limiter character, noise shaping, Punch, Restore, live analysis), real
  codec listening, streaming preview for eight platforms, a reference
  list, Ready as a main tab, a glossary, one key map, seven general styles
  and `nirumasterlab --batch`. Existing presets sound exactly as before.

## 0.12.418 (2026-12-02)

- NIRU Login has five looks: `ascii` (default), `classic`, and new in
  NIRULOGIN 0.4.0 `chrome` (the NIRUX logo in chrome letters over raster
  bars, like the NIRUX games), `deck` (a NIRUX AUDIO hi-fi panel with an
  LCD clock and lamp buttons) and `studio` (flat, like the NIRUX Studio
  REAPER theme). All of them use the active theme's colours and keep the
  same fields, keys and Tab order.
- `nirux login [status|style NAME|wallpaper on|off|sync|preview|styles]`.
  The choice lives in `~/.config/nirux/login.toml`; NIRUX writes
  `/etc/nirulogin/theme.toml` from it and the active theme (colours,
  optional wallpaper, style). Until now NIRUX never wrote that file, so NIRU
  Login always showed the built-in Noir colours.
- Every install and update writes the file (the nightly update lists a
  changed one as a root step), and a theme change or NIRUSETTINGS updates it
  without a password through one more exact sudo grant in
  `49-nirux-login-wallpaper`: `/usr/bin/tee /etc/nirulogin/theme.toml`, plus
  the login picture at `/usr/share/nirulogin/wallpaper.png`. Uninstall
  removes both.
- Safer login grants: every passwordless login grant (the theme file and the
  SDDM, LightDM and NIRU Login pictures) is now `/usr/bin/tee` with one fixed
  target, fed on stdin. Before, `/usr/bin/install` copied a file staged in
  `/tmp`; as root it followed a symbolic link there, so a process in the
  session could have copied a root-only file to a world-readable place
  without the password. Root now never reads a path the user chose, and the
  old rule is replaced at the next update. The look changes the next time the login screen starts; greetd
  needs no restart.
- The new looks need nirulogin 0.4.0, and the settings page (Appearance,
  Login screen: the style with a preview, and the login wallpaper) needs
  nirusettings 0.4.0, both pinned in this release.
- Tests: `tests/login-style.sh`.

## 0.12.417 (2026-12-02)

- Compiled extras install prebuilt: nirux-thegame, nirux-ii, nirux-iii,
  nirux-iv, nirusys, nirusettings, nirustore, nirux-audio and
  nirux-reapertheme come as a bundle from their GitHub release, built once
  on Debian 12, so `nirux extras install` and `update` take seconds instead
  of minutes and need no cargo. The pins carry the bundle's SHA-256 next
  to the source's; a bundle is never run before it matches its pin.
- When there is no bundle, it cannot be downloaded or verified, the
  computer is not x86_64 with glibc 2.34 or newer, or the prebuilt
  installer fails, NIRUX builds from the pinned source as before.
  `NIRUX_EXTRAS_FROM_SOURCE=1` always builds from source.
- New pins: nirux-thegame 0.3.1, nirux-ii 0.2.1, nirux-iii 0.1.1, nirux-iv
  0.1.1, nirusys 0.1.1, nirusettings 0.3.1, nirustore 0.1.1, nirux-audio
  0.14.2 and nirux-reapertheme 0.3.1 (the same programs, now with
  bundles).

## 0.12.416 (2026-12-02)

- nirux-audio 0.14.1: installs on Debian 13 again (0.14.0 failed to build
  NIRUMASTERLAB with Debian's Rust 1.85).

## 0.12.415 (2026-12-02)

- nirux-audio 0.14.0: NIRUMASTERLAB is easy to master with. A quick start
  (songs, style, how loud, where you release, MASTER ALBUM), a suggested
  preset from your mixes, reference matching, a Ready to release bar with
  FIX buttons, simpler tabs (MORE and PRO for the rest), one-click
  deliverable bundles, before and after at equal loudness, a mix input
  check, drag and drop, listening simulation and a smooth timeline
  playhead.
- reaper-suite 1.5.0: the REAPER action "NIRUX - Send to MASTERLAB"
  renders the regions as premasters and opens them in NIRUMASTERLAB
  (restart REAPER once to see it).

## 0.12.414 (2026-12-01)

- nirux-audio 0.13.0: NIRUMASTERLAB becomes a complete mastering suite. A
  timeline with editing tools and CD markers, typing straight into fields
  (any case, å, ä and ö, the clipboard), the window fills its tile, your
  own presets, snapshots and templates, side B with the same mastering as
  side A, a monitor section, tonal balance per style, CLAP and VST3 insert
  slots, mix revisions with a watch folder, CD burning and verification
  (cdrdao, cdparanoia), AAC and Opus, extended metadata, plant documents
  as PDF, collect and save, and an error scan.

## 0.12.413 (2026-12-01)

- nirux-audio 0.12.0: NIRUMASTERLAB, a mastering lab as an app
  (`nirumasterlab`, in the launcher) and a plugin. Albums with metadata,
  eight macros and 49 presets for the dark and heavy styles and vintage
  tape warmth, and deliverables for digital (WAV, FLAC, MP3), CD with DDP
  images (write and read), vinyl and tape, each with checks and a report.
  lame is installed for MP3 export. Also fixes NIRUMASTER's RESET and AUTO
  GAIN buttons.

## 0.12.412 (2026-12-01)

- Keyboard lighting: four status lights on a Keychron keyboard. They run
  only while a Keychron (USB vendor 0x3434) is connected; another QMK/VIA
  keyboard follows the theme as before, and without a Keychron nothing new
  runs. REAPER recording lights the keys solid red, an armed track gives a
  dim slow red breathing (with reaper-suite 1.4.0, which starts a small
  status script in REAPER; a REAPER that exits or crashes turns it off).
  A critical notification gives a short pulse in the accent and a VMA
  alert from NIRUTODAY three red and white flashes, read from the session
  bus without delaying notifications, at most one pulse every 10 seconds;
  while recording or locked only a VMA flashes. Muting the microphone gives
  a short red flash and a dull red glow while it stays muted (`pactl
  subscribe`). A camera in use gives a calm magenta glow (inotify on
  /dev/video*). The order is flash, lock, recording, armed, mic, camera,
  screensaver, studio, game, theme. Nothing of this is saved in the
  keyboard. Each light has a switch and a look in `keyboard.toml`;
  `nirux keyboard status` shows the light and why, and `nirux keyboard
  mode` previews the new looks and flashes. Manual chapter 10.

- reaper-suite 1.4.0: the NIRUX status lamp script in REAPER, which
  drives the recording lamp.

## 0.12.411 (2026-11-30)

- Keyboard lighting: a QMK keyboard with VIA, such as a Keychron, follows
  NIRUX. It shows the theme accent while you work and changes with the
  theme. It breathes slowly during the screensaver, goes dark while the
  screen is locked, is dim and still in studio mode and plays a rainbow
  wave while a NIRUX game runs. A keyboard that is plugged in, or a
  computer that wakes, gets the look within a second or two. Only the
  theme look is saved in the keyboard, and only when it changed.
  `nirux keyboard` shows the keyboards and has `theme`, `off`, `set`,
  `mode` and `effects`; `~/.config/nirux/keyboard.toml` tunes the looks or
  turns it off. `nirux update` installs a udev rule that gives the person
  at the computer access to the keyboard's VIA interface only. Manual
  chapter 10.

## 0.12.410 (2026-11-30)

- New extra: nirux-iv 0.1.0, NIRUX IV - The Firewall. The fourth NIRUX
  game, an original C64-style paddle and ball game: five zones of seven
  walls with a guardian each, weapons, power-ups and daemons, twelve new
  songs. `nirux extras install nirux-iv`.

## 0.12.409 (2026-11-30)

- nirux-reapertheme 0.3.0: a third REAPER theme, NIRUX Studio. Flat and
  modern in the colours of the NIRUX theme: matte surfaces, thin lines,
  line icons, slim gradient meters, accent-filled buttons and the track
  colour as a stripe. The theme hook rebuilds all three themes.

## 0.12.408 (2026-11-30)

- nirux-reapertheme 0.2.1: the start of each bar is now the strongest
  grid line in REAPER's arrange view and MIDI editor, then the beats, then
  the lines in between (they were the other way round).

## 0.12.407 (2026-11-30)

- nirux-audio 0.11.0: a file browser in every plugin that loads files,
  with your own places (shared in `~/.config/nirux-audio/places.toml`),
  folders, a path bar, filter, search in subfolders, favourites, recent
  files, sound lengths and rates, preview on one click and loading in
  place.

## 0.12.406 (2026-11-30)

- nirux-audio 0.10.0: sample kits. NIRUBEAT kits can carry a WAV per
  voice; `nirux-audio kits` makes NIRUBEAT kits and NIRUDRUMS SFZ kits from
  every machine folder in `~/Music/Drum-machines`, and MAKE KIT FROM FOLDER
  does one from inside NIRUBEAT. Voices step through variants of their
  kind, file lists preview on one click, and NIRUSAMPLE has PLAY/STOP and
  LOOP on every page. Editors upload only what changed, through MIT-SHM.

## 0.12.405 (2026-11-29)

- nirux-audio 0.9.0: NIRUSAMPLE becomes a sample studio. It records from
  the track input, the desktop or a single application (PipeWire), loads
  WAV, FLAC, MP3, Ogg and AIFF, edits with zoom, zero-crossing snap,
  undo and loop tools, repairs noise, hum and clicks, prints 35 effects
  into a new sample and keeps a sample library of 24-bit WAV files with
  categories, tags, root note and tempo.

## 0.12.404 (2026-11-29)

- New extra: nirux-iii 0.1.0, NIRUX III - Chambers of Doom. The third
  NIRUX game, a C64-style digging and falling-block puzzle game in ten
  chambers that grow from one screen to about ten, with the story of
  ECHO's shards, twelve new songs and a chamber editor for your own
  chambers. `nirux extras install nirux-iii`.

## 0.12.403 (2026-11-29)

- reaper-suite 1.3.0 fixes a serious bug in 1.2.0: on a REAPER whose
  reaper.ini names its main section `[reaper]` (the portable install on
  Debian and Void), the defaults added a second section and REAPER then
  lost its settings. 1.3.0 matches the section in any case and refuses any
  edit that would remove a line or add a section. Its defaults version 2
  also sets the project layout: projects in `~/Music/Reaper-projects`, one
  folder per project with Audio, Renders and Backups, peaks in `_Peaks`,
  unsaved recordings in `_Unsaved`.

## 0.12.402 (2026-11-29)

- reaper-suite 1.2.0: REAPER defaults for recording and NIRUX Auto Color.
  `nirux update` and `nirux extras update` run `reaper-suite --defaults
  --yes` once per defaults version, while REAPER is closed: new MIDI and
  imported items are not looped, timestamped backups and auto-save every
  5 minutes, recordings as 24-bit WAV in the project's Media folder, and
  tracks coloured by name prefix ("D: Kick" gold, S purple, B brown, G red,
  V blue, P straw, K green, FX grey). A setting changed afterwards is never
  written again. NIRUX_STUDIO_DEFAULTS=0 skips it.

## 0.12.401 (2026-11-29)

- nirux-reapertheme 0.2.0: a second theme, NIRUX Vintage, with backlit
  cream VU-style meters; NIRUVU, a needle VU meter shown in the mixer strip
  and chosen per channel with three REAPER actions; menus and dialogs in the
  theme colours; scrollbars in the plugin style (the timeline scrollbar of
  0.1.0 fell apart and is fixed); clearer items and MIDI notes; tidier
  mixer FX slots and readable values on selected tracks.

## 0.12.400 (2026-11-29)

- nirux-reapertheme 0.1.0 is a new extra: a REAPER theme drawn like the
  NIRUX AUDIO plugins (knobs, lamp buttons, meters, LCD transport, retro
  pixel icons) in the colours of the NIRUX theme. With Reapertips installed
  its layout is kept; otherwise the NIRUX layout places things the same way.
  `nirux extras install nirux-reapertheme`.
- The theme hook rebuilds the NIRUX REAPER theme in the background on every
  theme change, at login and after an update, when the extra is installed.

## 0.12.399 (2026-11-29)

- The reaper-suite extra downloads: its repository is public and the pin
  has the right checksum, so `nirux update` runs the realtime tuning that
  0.12.398 had to skip.

## 0.12.398 (2026-11-29)

- Studio mode for DAW work (NIRUWM 0.38.0): it turns on by itself while
  REAPER or another DAW is open and off when it closes, sets a small
  PipeWire buffer (256) while on, the performance profile on mains (the
  battery profile is kept), and puts everything back afterwards. DAW
  windows are opaque without shadows or fades, plugin windows stay where
  the DAW puts them and in their order, and dialogs are centred over their
  owner.
- picom: DAW windows are excluded from shadows and fades; a NIRUX-written
  picom.conf is migrated once (with a backup), edited files are left alone.
- reaper-suite 1.1.0 is a new extra: REAPER, SWS and ReaPack, and realtime
  tuning for Arch, Debian and Void (groups, limits, rtkit, USB audio awake,
  swappiness, a PipeWire profile). `nirux update` runs its tuning once per
  tuning version on computers with REAPER or NIRUX AUDIO; the bootloader is
  never touched (kernel options only with `reaper-suite --tune --kernel`).
- NIRUSETTINGS 0.3.0: a Studio section with the automatic mode, what it
  does, the PipeWire buffer and a realtime status with a Tune button.
- nirux-audio 0.8.0: NIRUMOOD, NIRUSTRIP and NIRUDRUMS (twenty-five
  plugins), tempo sweeps in NIRUSYNTH and NIRUFX, and a preset browser with
  search, favorites, recent and tags.

## 0.12.397 (2026-11-28)

- nirux-audio 0.7.1: NIRULOFI's noise bed follows the input by default
  (Noise Mode: Follow) and fades out in silence; NIRUSYNTH has 23 new
  presets (172): gothic sounds, Satie and lofi pianos and Retro SID.

## 0.12.396 (2026-11-28)

- nirux-audio 0.7.0: twenty-two plugins. New are NIRUCOMP (compressor with
  five characters) and NIRUSOUNDSCAPES (dark choirs and strings). NIRUBEAT
  kits are sounds only, with a PATTERNS view and four fat kits; NIRUSYNTH
  has 149 presets.

## 0.12.395 (2026-11-28)

- New extra **nirustore** 0.1.0: updates and app store in one retro window
  (system packages, NIRUX, the extras and Flatpak; search as you type).
  `nirux extras install nirustore`, then `nirustore`.
- nirux-audio 0.6.0: twenty plugins. New are NIRUDRONE (generative drones),
  NIRUDIST (eleven distortion circuits) and NIRULOFI (lo-fi media); NIRUBEAT
  gets three heavy industrial and goth kits; about 150 new presets and
  smoother filters across the suite.

## 0.12.394 (2026-11-28)

- nirux-audio 0.5.1: CLAP hosts setting many parameters at once while
  stopped no longer lose changes (NIRUBEAT, NIRUSYNTH); a new NIRUBEAT starts
  on Init's beat. All 17 plugins pass clap-validator.

## 0.12.393 (2026-11-28)

- nirux-audio 0.5.0: seventeen plugins. New are NIRUSAMPLE (sampler and
  granular instrument), NIRUSPACE (convolution reverb with capture),
  NIRUGATE (gate, transients, ducker with sidechain) and NIRUTUNER. NIRUBEAT
  gets MIDI note names for REAPER, a mixer, MIDI export and a song chain;
  NIRUSYNTH an arpeggiator; every control a help line. `nirux extras update`
  brings it.

## 0.12.392 (2026-11-28)

- nirux-audio 0.4.0: thirteen plugins. New are NIRUTUNE (natural pitch
  correction with Live and Edit modes) and NIRUMIX (a mix assistant across
  tracks with optional AI advice). NIRUBEAT gets 10 add-on kits and NIRUSYNTH
  33 new sounds with ten new wavetables. `nirux extras update` brings it.

## 0.12.391 (2026-11-28)

- nirux-audio 0.3.0: eleven plugins. New are NIRUMASTER (mastering chain
  with loudness meters and a true-peak limiter), NIRUDARK (obscure dark
  ambient and death industrial effects), NIRUSYNTH (a dark synthesizer) and
  NIRUBEAT (a ritual drum machine with its own sequencer, MIDI and separate
  outputs). `nirux extras update` brings it.

## 0.12.390 (2026-11-28)

- nirux-audio 0.2.0: seven plugins. New are NIRUVERB (dark reverb from
  rooms to the abyss), NIRUDELAY (tape, multi-head, BBD and digital echo),
  NIRUEQ (vintage and modern EQ with an analyser), NIRUFX (nine modulation
  modes), NIRUVOC (vocal chain with a resonance suppressor and a de-esser
  for hard S and T sounds) and NIRUNAM (NAM amp models and cabinet IRs with
  a TONE3000 library). NIRUTAPE's menus stay on top of the reels and its
  presets are stronger. `nirux extras update` brings it.

## 0.12.389 (2026-11-28)

- New extra `nirux-audio`: NIRUX AUDIO, audio plugins for REAPER and every
  Linux DAW as CLAP, VST3 and LV2, with one shared NIRUX editor that follows
  the theme colours. The first plugin is NIRUTAPE, warm vintage tape
  saturation and compression with 16 presets and no latency.
  `nirux extras install nirux-audio`.

## 0.12.388 (2026-11-27)

- nirux-ii 0.2.0: NIRUX II is complete. Stages 3 to 7 (The Archive
  Cathedral, The Cron Tower, The Frozen Cache, The Kernel Crypt and NULL's
  Keep) with five new bosses, the Reaper taking NIRUX's side, NULL in three
  phases, the ending and seven new songs.

## 0.12.387 (2026-11-27)

- New extra `nirux-ii`: NIRUX II - Night of the Daemons, the second NIRUX
  game. A gothic C64-style action platformer where NIRUX follows NULL into
  the Undercroft: the scarf is your life, the visor is a lamp, the cron
  bells ring. 0.1.1 has the prologue and stages 1 and 2 with their bosses.
  `nirux extras install nirux-ii`.

## 0.12.386 (2026-11-27)

- nirux-thegame 0.3.0: the hero. You are NIRUX, the silent guardian with
  the green chevron visor and the red scarf. A prologue when a game starts
  (Esc skips it), ECHO's briefing on every sector intro, a new song
  (Legend of Nirux), and an ending that tells where NULL fled and teases
  NIRUX II - NIGHT OF THE DAEMONS.

## 0.12.385 (2026-11-27)

- nirux-thegame 0.2.0: the full campaign. Eight sectors with mid-bosses, a
  three-stage finale through all three kinds of play and an ending with
  credits, 14 original songs, a Controls screen in the title and pause
  menus, and gamepads (PS3, PS4/PS5, Xbox, 8BitDo and ordinary USB pads),
  plugged in at any time. On foot, holding fire keeps your aim.

## 0.12.384 (2026-11-27)

- nirux-thegame 0.1.1: the game no longer ends the X session on AMD
  laptops. Its X server scaling (RENDER) made the amdgpu driver fault after
  about a minute; it now scales the picture itself and sends it with
  MIT-SHM like the rest of NIRUX.

## 0.12.383 (2026-11-27)

- New extra `nirux-thegame`: NIRUX, the game, an original C64-style
  shooter with SID-style music. 0.1.0 is a playable demo with three sectors
  (space shooter, isometric flight, on foot) and bosses, sharp whole-number
  scaling with a C64 border on any screen, saved progress and level select.
  `nirux extras install nirux-thegame`.

## 0.12.382 (2026-11-27)

- NIRUWM 0.37.19: windows from tray icons (Nextcloud, NIRUPRODRIVE and
  other hide-to-tray programs) behave. A window closed to the tray leaves
  the window lists and its workspace, so the bar no longer marks the
  workspace as occupied and a window manager crash no longer brings closed
  windows back as empty ghosts. A tray click opens the window on the
  workspace and screen you are on and focuses it, instead of the one it was
  closed on. A click on the empty desktop closes a tray popup. Moving to an
  empty second screen makes it the current one at once.
- NIRUPRODRIVE 0.1.6: a tray click or Escape is never missed (about one in
  ten was).

## 0.12.381 (2026-11-27)

- NIRUBAR 0.35.0: the weather module shows an icon (sun, moon at night,
  cloud, rain, snow or storm) and the temperature instead of words, and its
  panel names the place (NIRUSETTINGS, Bar, Weather place name) or says
  where to set it.
- The default bar is now the one niruxwork uses: the focused window's title
  is shown, quick panels stay 6 seconds, and the module list has `weather`
  before the clock while `agent`, `dnd` and `quicksettings` are opt-in (add
  them in the launcher's Bar view). A bar that follows the default list
  (`follow_default_modules = true`) gets the new list with this update.
- NIRUWM 0.37.18 bundles NIRUBAR 0.35.0 and carries the same defaults.
- NIRUSETTINGS 0.2.1 shows the new defaults.

## 0.12.380 (2026-11-27)

- NIRUWM 0.37.17: Qt programs show all their windows again. 0.37.12 to
  0.37.16 took every new Qt window for a tray icon, so the Nextcloud
  client's panel and Settings never opened. A tray click always opens the
  program's window; a tray popup or dialog nobody asked for is asked to
  close instead of being hidden behind the program's back; windows closed
  to the tray stay closed across `niructl restart-wm`; new
  `niructl debug windows`.
- NIRUBAR 0.34.3: a tray program that hangs or quits can no longer freeze
  the system tray, and two bars that start together never both read
  PipeWire.
- NIRULOCK 0.34.0: new lock layout `hacker`, the NIRUX intrusion console; the
  bbs and hacker screens show Å, Ä and Ö.
- NIRUTERM 0.3.0: paste protection (a paste that would run at once or uses
  sudo waits for Enter), Ctrl+Shift+N opens in the folder you are in,
  optional ligatures, and the scratchpad terminal remembers its folder.
- NIRUSETTINGS 0.2.0: scratchpads 1 to 9 picked from the installed
  programs, programs at login, window rules, editable key bindings with
  conflict warnings, screensaver preview and NIRUBAR's weather, timer,
  calendar and panel settings (273 settings and 4 lists).

## 0.12.379 (2026-11-26)

- NIRUPRES 3.1.0: Talk mode records only the presentation, the microphone
  and, if you like, a small camera bottom right. Your notes, timer and next
  slide stay in the presenter view and never reach the film, also on a
  single laptop screen (the slides are recorded from their own window, at
  1080p). A dialog picks slides + microphone + camera, slides + microphone,
  or camera + microphone, optionally with the sound of videos; the
  presenter view shows REC with the time and a live camera preview.
- NIRUCLIP 0.14.0: `--window-id` records a window's own picture, also when
  it is covered; `--webcam-size tiny`; the camera overlay costs about half
  the CPU it did.

## 0.12.378 (2026-11-26)

- NIRUWM 0.37.16: the idle lock can no longer be held off by a program.
  NIRUIDLE counts idle time from real input only (keys, buttons, pointer
  movement and touch, as raw XInput 2 events, plus pointer movement between
  polls). A program that resets the X server's idle clock, such as a browser
  window driven by a Playwright script, kept the screensaver and the lock
  away; programs that should keep the screen on still ask over D-Bus and
  show in `niructl idle status`.
- NIRULOCK 0.33.0: new lock layout `bbs`, NIRUX BBS: a dial-up bulletin
  board in ANSI art with a SID style modem handshake before the pause
  music.
- NIRUSETTINGS 0.1.1: the `attract`, `satie` and `bbs` lock layouts and the
  `c64` screensaver scenes can be picked, and every schema was checked
  against the current programs (224 settings).

## 0.12.377 (2026-11-26)

- `nirux extras list` and `nirux extras update` read an extra's version from
  the first line of its `--version`. NIRUSID prints its library on a second
  line, so it showed as "reSIDfp" or "SIDLite" and was rebuilt on every
  `nirux extras update`.

## 0.12.376 (2026-11-26)

- NIRULOCK 0.32.0: two new lock layouts, `attract` (an arcade cabinet in
  attract mode: NIRUX RAID, an original C64 style shoot 'em up, plays itself)
  and `satie` (a C64 tape loading screen of Erik Satie with Gymnopédie); the
  `demo` scroller names the tune by artist and title only.
- NIRUDEMO 0.2.0: Erik Satie's Gymnopédie No. 1 arranged for NIRUX in the
  SID sound joins the NIRUX music (`nirux-12-gymnopedie.ogg`).
- NIRUSCREENSAVER 0.19.0: new scenes `c64` and `c64-sid`, NIRUX as a
  Commodore 64 demo.

## 0.12.375 (2026-11-26)

- NIRUAMP's clock follows the music again: after a track change it started
  at the previous track's position (NPLAY 2.0.2), and NIRUAMP 0.7.1 now
  checks the position with NPLAY after a change and every 10 seconds.
- NIRUAMP 0.7.1: the Hi-Fi Deck VU meters fill their faces.

## 0.12.374 (2026-11-26)

- NIRULOCK 0.30.0: pause music is on by default for manual locks (idle,
  suspend, lid and script locks stay silent) and plays shuffled; new
  `layout = "demo"`, a C64 demo lock screen in the theme colours.
- NIRUPANEL (NIRULAUNCHER 0.23.0): one search for everything (apps, key
  bindings, settings and actions, computers, manual topics and files), and
  new clipboard and notifications cards.
- NIRUAMP 0.7.0: two new retro skins (Phosphor and Hi-Fi Deck) next to a
  polished Classic, switched with `K` or in Settings; a livelier, levelled
  spectrum; a quieter welcome sound (35 %, once per login, adjustable); a
  round of UX fixes.
- New extra NIRUSETTINGS 0.1.0: the NIRUX settings in one retro window.
  `nirux extras install nirusettings`.

## 0.12.373 (2026-11-25)

- New extra NIRUSYS 0.1.0: a retro, console-style system monitor in the
  NIRUX theme with phosphor graphs, a 24-hour history, alerts, a desktop
  widget and a mini strip, and the day the system was installed next to the
  uptime. `nirux extras install nirusys`.
- NIRUBAR 0.34.2 (the pulse module's System monitor action) and NIRUPANEL
  0.22.3 (a click on the SYSTEM card) open NIRUSYS when it is installed;
  NIRUWM 0.37.15 carries NIRUBAR 0.34.2. (0.12.372 was tagged without
  NIRUWM bundling the new NIRUBAR and was never released.)

## 0.12.371 (2026-11-25)

- A window that a program closes while its workspace is not in view (such as
  NIRUPRODRIVE's) no longer comes back black on that workspace, taking half
  of it: NIRUWM 0.37.14 honours the ICCCM withdrawal notice, and
  NIRUPRODRIVE 0.1.5 sends it.

## 0.12.370 (2026-11-25)

- NIRUSID 0.1.1: the installer makes NIRUSID the explicit default for SID
  files and no longer records itself as the player that opened them before.

## 0.12.369 (2026-11-25)

- **NIRUSID**, a new extra (`nirux extras install nirusid`): a retro SID
  music player with libsidplayfp, song lengths and STIL comments from the
  HVSC, raster bars, a chip view with oscilloscopes and a piano roll, a
  playlist, favourites, export to WAV and FLAC, MPRIS, and the NIRUX music.
  The library is `~/Music/SID` by default, and it becomes the player for
  `.sid` files.
- NIRUGAME 0.3.0: finds every ROM in your ROM folders (not only RetroArch
  playlists), detects the system and starts it with an installed core, tabs
  per system, box art, favourites and recently played, a cached index, and
  hands SID tracks to NIRUSID.
- NIRUPANEL (NIRULAUNCHER 0.22.2): your computers on Tailscale (online or
  offline, ssh, files, copy the address), key bindings in the search, and
  text that wraps instead of ending in "…".

## 0.12.368 (2026-11-25)

- NIRUTERM 0.2.1: with fish 4 the notification for a long command and the
  copied output know the command line (fish 4 names it in its own shell
  mark).

## 0.12.367 (2026-11-25)

- NIRUTERM 0.2.0: search the history (`Ctrl+Shift+F`), jump between
  commands (`Ctrl+Shift+Up`, `Ctrl+Shift+Down`) and copy the last command's
  output (`Ctrl+Shift+G`) through NIRUPROMPT's shell marks, open links and
  `file:line` paths with the keyboard (`Ctrl+Shift+E`), a notification when a
  long command ends in a window that is not in focus (`notify_after`), and a
  bell marks the workspace. Start-up time and memory are unchanged.
- NIRUEDITVIEW 0.2.0: find and copy text in PDFs (`Ctrl+F`, `Shift`+drag),
  fill in PDF forms (`E`), a pages view to turn, remove, move, merge and split
  pages (`P`), a copy without location and camera details (`Ctrl+L`, and `I`
  warns about GPS), save as JPG, PNG or WebP (`E`), make a picture the
  wallpaper (`Shift+W`), brightness and contrast (`L`) and straighten (`Z`).
- NIRUFM 0.7.0: rename many with patterns (`{n:03}`, `{name}`, `{ext}`,
  `{date}`), regular expressions and case, type to filter a folder, folder
  size and SHA-256 on demand in Properties (`Alt+S`), compare two panes
  (`Shift+F3`) and copy across (`F6`), and *Send to* NIRUSHARE devices, Proton
  Drive (with NIRUPRODRIVE) and e-mail. Letters now filter instead of jumping
  to a name.

## 0.12.366 (2026-11-25)

- NIRUFM 0.6.1: renaming you can edit (the name without its extension
  chosen, cursor, selection, mouse, clipboard, `Tab` to the next item), never
  over another file, case-only renames on USB drives, and rename several
  items at once with find, replace and numbering. The path bar, search and
  Connect form edit the same way. Pasting onto a name that exists asks:
  replace safely, keep both, skip or merge folders. New empty file
  (`Ctrl+Alt+N`) and new from `~/Templates`, redo (`Ctrl+Shift+Z`, `Ctrl+Y`),
  *Open with…* that can make a program the default, and permissions in
  Properties.
- The manual no longer describes Proton Drive menu entries in NIRUFM: they
  are not part of it yet.

## 0.12.365 (2026-11-25)

- The NIRUTODAY 0.1.1 extra installs: 0.12.364 pinned it with the wrong
  checksum, so `nirux extras update` refused it and nothing changed.

## 0.12.364 (2026-11-25)

- **NIRUPANEL** (NIRULAUNCHER 0.21.1, NIRUWM 0.37.13): `Super+Space` opens a
  panel in the middle of the screen with a retro logo, app search with icons,
  and modules for today (from NIRUTODAY), the system, updates, what NIRUAMP
  plays, quick switches and power. Choose the modules in `[panel]`; the
  launcher is unchanged. See the launcher chapter of the manual.
- NIRUTODAY 0.1.1: `nirutoday --brief`, today as JSON from the cache, for
  the panel.

## 0.12.363 (2026-11-25)

The 0.12.362 tag was not released (a generated manual input was left out).
Everything below ships in 0.12.363.

## 0.12.362 (2026-11-25, not released)

- NIRUWM 0.37.12: an application's tray icon is never handled as a window.
  A docked icon (NIRUPRODRIVE's, for one) could become a tile of its own,
  so a window alone on its workspace took only half the screen, and the icon
  vanished from the bar on other workspaces. Coming back to a workspace now
  gives the keyboard to the window last used there, also after a click on
  the bar, and not to whichever window the pointer rests over.
- NIRUDISPLAY 0.4.1: the mouse pointer has its white outline again; it was a
  black arrow, hard to see on a dark theme (for instance over Keep).

## 0.12.361 (2026-11-25)

- NIRUCLIP 0.13.1, the editor works like a full video editor: the camera
  plays live over the film, each clip's title and camera are bars of their
  own on lanes above the picture (drag to time them, double-click to place
  them), lanes can be hidden or muted, a transport bar (start, previous and
  next cut or marker, end, time with frames, loop, snapping, full screen),
  several clips chosen at once with copy, cut and paste, markers that become
  chapters in the export, J and L cuts, and a volume line on each clip's
  sound. A film that starts with a title card now has sound in the live
  preview.

## 0.12.360 (2026-11-24)

- NIRUCLIP 0.12.0: the camera on a video track of its own
  (`--camera-track separate`, the default when recording from the editor),
  picture in picture in the editor (move, size, shape, border, shadow, fade
  or slide in, off per clip, or any picture or film), the placing view (`E`)
  to drag the camera and the title into place on a rendered picture, and
  titles with new looks (lower third, neon, marker) and effects (slide up,
  slide in, pop, type itself).

## 0.12.359 (2026-11-24)

- **NIRUTODAY, a new extra:** today at a glance in a retro teletext look.
  SMHI weather, Sveriges Radio news (P4 Väst and Ekot, local news first),
  VMA and SMHI warnings with a notice, the electricity price per hour, name
  day, sunrise and sunset, and today's calendar events. LIVE plays P4 Väst
  in NIRUAMP. Traffic from Trafikverket is there once you add a free key.
  `nirux extras install nirutoday`.

## 0.12.358 (2026-11-24)

- **Netflix and other protected video in Helium.** `nirux update` downloads
  Google's Widevine module, checks it against the checksum Mozilla publishes
  for Firefox, and points Helium at it, so Netflix, Disney+, Max, Prime Video
  and Spotify on the web play. On by default; `nirux widevine off` removes it
  and `nirux widevine on` brings it back. `nirux doctor` shows the version.
  Helium itself is not changed, and a module you set up yourself is left
  alone. Quit and start Helium once after the update.
- Helium is pinned to 0.22.2.1 (was 0.21.2.1).

## 0.12.357 (2026-11-24)

- NIRUWM 0.37.11: a window closed to its tray (NIRUPRODRIVE, Nextcloud)
  frees its tile at once. The windows left on the workspace take the space
  and the keyboard, where before they kept their old size until the next
  workspace switch.

## 0.12.356 (2026-11-24)

- NIRUEDITVIEW is made the viewer for photos and PDFs by the update that
  installs it, not only by the one after.

## 0.12.355 (2026-11-24)

- **NIRUEDITVIEW, pictures and PDFs.** A new part of NIRUX and the viewer for
  photos and PDFs: the folder turns with the arrows (decoded ahead), a
  gallery, a slideshow, camera details, the trash, zoom and full screen.
  Simple edits (rotate, mirror, crop, resize, pen, arrow, box, text,
  pixelate) saved as a copy. PDFs get your signature, text, the date or a
  cross and are saved as a signed copy; the original stays as it was.
  NIRUX makes it the default for photos and PDFs once and keeps a viewer you
  choose later. NIRUEDITVIEW 0.1.0.

## 0.12.354 (2026-11-24)

- **No program starts twice at login.** An entry in `~/.config/autostart` for
  a program that NIRUWM's own autostart also starts (Nextcloud or Proton Mail
  Bridge listed in both) is left to NIRUWM's list, and the other entries start
  after it. NIRUWM 0.37.10.

## 0.12.353 (2026-11-24)

- **Autostart programs start, and come back after sleep.** Entries in
  `~/.config/autostart` (Nextcloud, niruprodrive and other tray programs)
  now start at every login; before, NIRUX did not run them. Programs that ran
  before a suspend and died with it are started again after the wake-up, at
  once and a minute later. `niructl autostart list` shows them. NIRUWM 0.37.9.
- **A laptop that sleeps at night is told when it falls behind.** At login and
  after a wake-up NIRUX checks for a newer release and for extras behind their
  pins; after more than a night of waiting, one notice with **Update now**
  runs the nightly update at once. `nirux update-check`.
- **Rollouts finish the extras too.** A password file handed to `nirux update`
  is left for its caller, so `nirux extras update` right after it can still
  use sudo (NIRUSEC on debian could not update its helper).
- **A window rule numbered from 1 is pointed out.** Rules count workspaces
  from 0, autostart and recipes from 1; `niruwm --check-config` warns when a
  rule and a recipe for the same program are one apart.
- **NIRUBAR 0.34.1:** restarting the bar no longer panics in its D-Bus thread.

## 0.12.352 (2026-11-24)

- **niruprodrive 0.1.4 stays up.** A small supervisor starts the service
  again when it is killed or stopped by a signal sent to it alone, and the
  signal and its sender are written to its log. A logout still ends it.
  `nirux extras update` on the computers that have it.

## 0.12.351 (2026-11-24)

- **Bluetooth on every bar, and pairing.** The `bluetooth` module is now in
  the default list (hidden on a computer without Bluetooth), with marks for
  off, on and connected, the connected device's name and battery, and
  **Pair a new device…**: a ten-second search lists the devices nearby, and
  Enter pairs, trusts and connects one. Forget a device in the launcher's
  Bluetooth view. `niructl bluetooth scan|pair|forget` from a terminal.
  NIRUBAR 0.34.0, NIRU Launcher 0.20.0, NIRUWM 0.37.8.
- **A timer you can use from its panel.** Start 5, 15, 25, 45 or 60 minutes,
  pause, add or take time and reset with a click or the keyboard; type
  minutes and press Enter to start that long, Space pauses.

## 0.12.350 (2026-11-24)

- **niruprodrive 0.1.3.** The cloud in the bar no longer stays black when
  the service starts before the bar, and it shows a dash until folders are
  chosen for backup.

## 0.12.349 (2026-11-24)

- **niruprodrive 0.1.2.** The window opens on the workspace you are on,
  also when it was hidden, minimised or open on another workspace.

- **NIRUBAR 0.33.0: panels you can use.** A module's panel now ends with
  what you can do, by click or with Up/Down and Return: mute, a volume
  level and the output device, the microphone input, play/pause/next,
  Bluetooth power and devices, power profiles, Wi-Fi, check for updates or
  upgrade in a terminal, clear notifications and Do Not Disturb, a system
  monitor. Rows that change something show the new state at once.
- **Faster and lighter.** A scrolling media title no longer re-reads every
  module 30 times a second, Bluetooth follows BlueZ's signals instead of a
  helper every two seconds, the power profile is read every 20 seconds and
  after a change, the load graph wakes once a second, and nothing polls
  NIRUNOTIFY's command line every second when its daemon is not running.
- **Easier:** scroll over the workspaces to move between them, volume steps
  stop at 100 % and are never lost, the CPU temperature in the load panel
  (accent from 80 °C, red from 90 °C), a red battery and a notice at 15 %
  and 7 %, middle-click on tray icons, and Quick Settings on one click.
  Manual chapter 4. NIRUWM 0.37.7 carries this NIRUBAR.

## 0.12.347 (2026-11-24)

- **niruprodrive 0.1.1.** Sign-in works right after `nirux extras install`
  (the service no longer runs in the installer's deleted temporary folder,
  which made Proton's CLI refuse with "no contact"), and the cloud in the
  bar is easier to see before sign-in.

## 0.12.346 (2026-11-24)

- **NIRUFM 0.4.0: select with the mouse.** Drag a band from blank space,
  or from beside a name, over the files; `Ctrl` adds, `Shift` flips, `Esc`
  puts the selection back, and the folder scrolls at its edges. Dragging
  files shows a label with the count and whether they move or copy, a
  folder held under the pointer opens, and `Esc` cancels.
- **New extra: niruprodrive 0.1.0.** Proton Drive backups of chosen folders
  per computer, sending, fetching and public links, a pixel cloud in the
  bar, and NIRUFM's menu and badges while it runs. A third-party
  application on Proton's own Proton Drive CLI.
  `nirux extras install niruprodrive`. Manual chapter 12.

## 0.12.345 (2026-11-23)

- **docker-stacks 1.0.1.** `docker-stacks list | head` ends quietly
  instead of reporting a broken pipe.

## 0.12.344 (2026-11-23)

- **New extra: docker-stacks 1.0.0.** Docker Compose stacks, containers,
  images, volumes and networks in one fast terminal view, rewritten in
  Rust: live state from Docker's events, links from ports and proxies,
  logs, shells, database dumps, safe uninstall, and the NIRU theme or a
  retro one. `nirux extras install docker-stacks`. Manual chapter 12.

## 0.12.343 (2026-11-23)

- **Rotate the stack has no dead step.** NIRUWM 0.37.6: a hidden
  scratchpad (or a fullscreen or withdrawn window) on the workspace counted
  as a place in the rotation, so every round had one press where nothing
  moved. Rotation now turns exactly the windows the layout tiles.

## 0.12.342 (2026-11-23)

- **NIRUCLIP Editor 0.11.** Titles in any installed font with colour,
  outline, shadow or box, nine places, timing and fades, and title cards;
  sound treatment for speech, heard live; the film levelled to −16 LUFS in
  two passes; music lowered under speech; microphone and desktop recorded on
  tracks of their own; cut pauses in one go; captions from the speech with
  NIRUDICTATE (Swedish or English, on this computer), burnt in or as a
  subtitle track; zoom into or hide part of the picture; a logo; and export
  to a size limit such as 10 MB for Discord. Manual chapter 7.

## 0.12.341 (2026-11-23)

- **Record from the NIRUCLIP Editor.** NIRUCLIP 0.10.0: Ctrl+R chooses full
  screen, a window, an area or the camera, the sound and microphone, the
  camera corner and size, and a countdown. The editor hides while it
  records and puts the film on the timeline when you stop. Manual
  chapter 7.

## 0.12.340 (2026-11-23)

- **NIRUCLIP Editor.** NIRUCLIP 0.9.0 adds `niruclip edit`: a fast video
  editor with a timeline (cut, split, trim, reorder), music, titles, speed,
  volume, fades, transitions and picture effects, a live mpv preview inside
  the window, and export to MP4, WebM, MKV, GIF or sound only. It is in the
  launcher as NIRUCLIP Editor and under Open with for videos. NIRUX installs
  `mpv` for its preview. Manual chapter 7, "Edit a video".

## 0.12.339 (2026-11-23)

- **`nirux browser-m365` and `nirux browser-addon` work outside an update.**
  Run on their own they installed the Helium policy but stopped before they
  recorded it, so the choice was not kept. They now get a work folder of
  their own.

## 0.12.338 (2026-11-23)

- **Teams and Microsoft 365 stay signed in in Helium.** `nirux browser-m365 on`
  installs a managed Helium policy that lets Microsoft's sign-in and the
  Microsoft 365 sites keep their cookies and open pop-ups, so the "sign in
  again" banner in Teams works (before, its button did nothing because
  Helium blocked the sign-in pop-up). Teams also gets the microphone, camera
  and notifications without asking each time. Other sites are unchanged. Off
  by default; the choice is kept across updates. Manual chapter 11.

## 0.12.337 (2026-11-23)

- **Super+Shift+J/K rotate the stack like dwm.** NIRUWM 0.37.5: the keys now
  turn every tiled window on the workspace one place and the focus stays
  where it is, as dwm's rotatestack does. Keep pressing `Super+Shift+K` and
  each window comes into the master (the middle of `centered`) in turn. The
  old swap is still there as `move_next` and `move_prev` for `[[keys]]`.
  `scroll` keeps its column move.
- **The display module no longer says Bottom-right on a single screen.**
  NIRUBAR 0.32.2: a laptop panel that is connected but switched off (docked
  with the lid shut) counted as a tiny screen in the corner, so the big
  screen was labelled as if it sat below and to the right of it. Switched-off
  outputs are now left out, and the module stays empty with one screen.

## 0.12.335 (2026-11-23)

- **Super+Shift+K gets any window into the middle of `centered`.** NIRUWM
  0.37.3: when a swap put another window under a mouse pointer that stood
  still, that window took the focus, so the next swap moved it instead. In
  the centered layout the middle is under the pointer, and it flipped between
  two windows. The focus now stays on the window you move; moving the mouse
  focuses as before.

## 0.12.334 (2026-11-22)

- **NPLAY shows the right album cover in NIRUTERM.** NIRUTERM 0.1.5: a
  program that sends a new picture under the same image id and size (NPLAY's
  cover at every track change) got the old, already scaled picture back, so
  the first cover stayed. The scaled copy is now tied to the picture itself.

## 0.12.333 (2026-11-22)

- **Screens follow the lid again after a restart.** NIRUWM 0.37.2: the
  display and place watchers keep a PID file. After a reboot the old file
  could name a process number that now belonged to another program, so the
  watchers thought they were running and quit: the lid and docking were not
  followed until the next login. The PID now only counts when it is a
  watcher.

## 0.12.332 (2026-11-22)

- **Recording films with the external camera when docked.** NIRUCLIP 0.8.1
  takes a camera on a USB port, hub or dock before the laptop's own when no
  camera is chosen. With the lid closed in a dock the built-in camera gave a
  black picture; now the docked webcam is used, and the built-in camera
  again when undocked.

## 0.12.331 (2026-11-22)

- **The NIRUX icons in file search too.** NIRU Launcher 0.19.0 shows the
  icon for each result's kind in file search (`Super+O` or `/ name`): the
  same theme-coloured NIRUICONS as in NIRUFM, also for Home and the usual
  home folders.

## 0.12.330 (2026-11-22)

- **NIRUX has its own icons.** NIRUFM 0.3.0 draws folders, places, drives and
  the common file types with NIRUICONS, a new set of 40 retro pixel icons in
  the style of the suite. They take the colours of the theme in effect, also
  your own themes, and a theme change recolours them at once. File types the
  set has no picture for take the Papirus icon in grey, so they sit quietly
  beside the set. The trash shows when it has something in it.
  `icons = "theme"` in `~/.config/nirufm/config.toml` goes back to the icon
  theme alone.

## 0.12.329 (2026-11-22)

- **Wallpapers look right on every screen.** With screens of different sizes
  (an ultrawide beside a laptop) each picture could land on the other screen
  and be stretched to fit it. NIRUWM 0.37.1 now builds one picture for the
  whole desktop with every screen's part in its exact place. The new default
  scale `smart` crops a little when the shapes are close and otherwise shows
  the whole picture over a blurred copy of itself, so nothing is stretched or
  cut off on ultrawide or portrait screens. An existing default `fill`
  becomes `smart` once; a scale chosen for one screen stays.
- **NPLAY 2.0.1 is native (Rust):** the service uses 7.6 MB instead of 31 MB
  and the player opens in a few milliseconds. Library, playlists, statistics,
  Spotify and settings carry over; NIRUAMP works with it as before.
- NIRUBAR 0.32.1, NIRUWALLPAPER 0.3.1 (the `smart` scale).

## 0.12.328 (2026-11-22)

- **NIRUSEC 0.3.2 updates with the nightly update.** Its installer asked for
  sudo even when nothing needed root, so the nightly update could not update
  it. It now needs root only for a new privileged helper, puts the helper in
  place first, and changes nothing when root is not available.

## 0.12.327 (2026-11-22)

- **The whole suite is fast and light.** Every extra is now a native program
  drawn on X11 like the core suite:

  | | Before | Now |
  |---|---|---|
  | NIRUNOTE 1.0.0 (was Python/Qt) | 275 ms, 86 MB | 20-28 ms, 14 MB |
  | NIRUPRES 3.0.0 (was Python/Qt) | 325-650 ms, 100 MB | 9-30 ms, 18-20 MB |
  | NIRUFLOW 1.0.0 (was Python/Qt) | 530 ms, 90 MB | 11-40 ms, 13 MB |
  | NIRUAMP 0.6.0 (was egui/GL) | 118 ms, 120 MB, 305% CPU playing | 28 ms, 8-10 MB, 2% playing |
  | NIRUSEC 0.3.0 (was egui) | 80-117 ms, 115 MB | 13-16 ms, 8 MB |
  | NIRUGAME 0.2.0 (was egui) | 62-114 ms, 115 MB | 20-24 ms, 8 MB |
  | NIRUDICTATE 0.4.0 settings (was egui) | 87 ms, 114 MB | 7-19 ms, 14 MB |

  Your files and settings keep working; updating an extra replaces the old
  install.
- **NIRUWM 0.37.0 and NIRUBAR 0.32.0:** the bar is event driven (sound,
  microphone, Tailscale, notifications, displays, drives): idle CPU for two
  bars went from 6-11% of a core to about 0.6%, and it no longer starts
  helper programs every few seconds. The clipboard history and touchpad
  gestures helpers are small native programs (under 1 MB, no CPU while idle)
  instead of Python.

## 0.12.326 (2026-11-22)

- **NIRUFM 0.2.4: bookmarks in your order.** Drag a bookmark in the side
  panel to move it; right-click for move up or down, rename, open in a new
  tab and remove. Folders get "Add to bookmarks" in their menu. Start time
  and memory are unchanged.
- **NIRUTERM 0.1.4:** `SHELL` inside is the shell NIRUTERM runs (fish), so
  nirufetch and other programs show fish and not the login shell.

## 0.12.325 (2026-11-22)

- **Everything that started in kitty starts in NIRUTERM.** Autostart,
  recipes, the scratchpad and key bindings that ran kitty are moved to
  NIRUTERM once (same window classes, so the window rules keep working).
  NIRUFM's terminal (F4 and terminal programs), the NIRUIO window, the
  update and shut down window and the launcher's agent window use NIRUTERM
  too. kitty stays on Super+Shift+Enter.
- **NIRUTERM 0.1.3** understands kitty's options (`--class`, `--hold`, a
  program right after the options), and **0.1.2** starts the same shell as
  kitty (fish in NIRUX): suggestions from the history as you type, Tab
  completion that ignores case, and the NIRUPROMPT prompt.
- **Updates download only what changed.** A program already on the computer
  with the release's checksum is copied instead of downloaded again.
- NIRUWM 0.36.3, NIRULAUNCHER 0.18.1, NIRUFM 0.2.3, NIRUIO 0.2.1.

## 0.12.324 (2026-11-22)

- **NIRUTERM on Super+Enter, kitty on Super+Shift+Enter.** An existing
  configuration with the old default (kitty and no alternative) is switched
  once; a terminal you chose yourself is kept.
- **An update no longer stops when the device queue is slow.** After new
  packages, NIRUX waits for the input devices to be refreshed. When another
  device kept that queue busy for more than ten seconds, the update stopped
  after the packages and the new version was never installed. It now waits up
  to 30 seconds, says so, and goes on.

## 0.12.323 (2026-11-22)

- **NIRUTERM 0.1.1:** a keyboard layout switched while the terminal is open
  takes effect at once (the keyboard map is read again when it changes).

## 0.12.322 (2026-11-22)

- **Folders open in NIRUFM after NIRUORG too.** A machine where NIRUORG was
  the file manager for folders kept pointing at it after it was removed; it
  is now replaced by NIRUFM like pcmanfm. Another chosen file manager stays.

## 0.12.321 (2026-11-22)

- **Super+Shift+F moves to NIRUFM on the first update.** The binding was
  only moved when nirufm was already installed, but the configuration is
  installed before the new programs are linked, so a machine updating from
  before 0.12.317 kept pcmanfm until the next update.

## 0.12.320 (2026-11-21)

- **NIRUTERM 0.1.0, the NIRUX terminal.** Installed beside kitty, which
  stays on `Super+Enter` for now: NIRUTERM in the launcher or `niruterm`.
  It opens in about 40 ms, uses 12 to 25 MB, follows the theme live, draws
  box lines as exact pixels and shows pictures (`niruterm icat FILE`, the
  kitty graphics protocol).
- **NIRUPROMPT:** the fish prompt now comes from `niruprompt` when it is
  installed, with the same layout as before plus styles (`niruprompt styles`,
  `niruprompt style runes`), aliases for bash and fish from
  `~/.config/nirux/aliases.toml`, and `niruprompt install bash` for the
  prompt and a large shared history in bash.
- **NIRUFM 0.2.2:** going between Recent and Home shows each one.

## 0.12.319 (2026-11-21)

- **NIRUFM 0.2.1:** Recent marks its own row in the side panel instead of
  Home, and its bar says "Recently used files".

## 0.12.318 (2026-11-21)

- **The nightly update keeps a release that needs a new package.** A package
  the release asks for but the root-owned list does not have yet waits for
  `nirux update` in a terminal; the doctor no longer counts it as a new
  problem, which rolled 0.12.317 (NIRUFM's thumbnail and PDF packages) back
  every night.

## 0.12.317 (2026-11-21)

- **NIRUFM, the new file manager (NIRUFM 0.2.0).** `Super+Shift+F` opens
  it, and folders that other programs open go there too. It starts in a few
  hundredths of a second, uses about 15 MB and is drawn in the NIRU theme:
  icons, thumbnails, compact and list views that each folder remembers, a
  gallery for photos and films, Space preview (pictures, PDF, text),
  search below a folder, tabs and two panes, drag and drop, the trash with
  undo, packing and unpacking, USB drives, sftp/ftp/smb servers, Nextcloud
  links and sync badges. `F1` shows every key.
- **pcmanfm and NIRUORG leave the suite.** A `nirux update` in a terminal
  removes pcmanfm and moves a `Super+Shift+F` binding that still started it
  to NIRUFM (a binding changed to something else is kept). `nirux extras
  update`, which the nightly update runs, removes NIRUORG with its own
  uninstaller; its settings stay.
- **Thumbnails and previews:** the runtime packages now include poppler
  (PDF), ffmpegthumbnailer (video) and the gdk-pixbuf thumbnailer.
- **NIRUWM 0.36.2:** NIRUFM is the default file manager of a new
  configuration.

## 0.12.316 (2026-11-21)

- **Dialogs that wait for you are shown (NIRUWM 0.36.1).** NIRUWM hides a
  dialog whose parent window is hidden, unless you just clicked the app in
  the tray, so tray apps cannot pop up windows by themselves. Qt names a
  hidden helper window as the parent of every parentless dialog, so the
  Nextcloud account wizard and its folder chooser stayed invisible. A modal
  dialog (one that waits for an answer) is now always shown.

## 0.12.315 (2026-11-21)

- **Links open in Helium again from other programs.** The Helium entry had
  its command in quotes, which `xdg-open` on Debian cannot read, so it gave
  up with "no method available". That broke the Nextcloud login and every
  link opened by a program that uses `xdg-open`. The command is now written
  without quotes (quotes are kept only for a path that needs them).

## 0.12.314 (2026-11-21)

- **Hardware video on Intel machines installed by NIRUBOOT.** Debian's
  non-free Intel video driver (`intel-media-va-driver-non-free`, which also
  encodes) now counts as the Intel driver, so hardware video in Helium turns
  on without swapping drivers.
- **`nirux doctor` on a new Debian 13.** polkit keeps `rules.d` readable by
  root only there, so the power rule cannot be seen from an account. Doctor
  says it was not checked instead of reporting it missing.

## 0.12.313 (2026-11-21)

- **A NIRUX demo (NIRUDEMO 0.1.0).** `Super+Alt+D`, `demo` in the launcher
  or `nirux demo` plays "Ginnungagap", a demoscene demo in the theme colours
  with its own music: stars, a turning N in fog, plasma with a sine scroller
  and a tunnel. Any key ends it. The launcher has a Demos view
  (NIRULAUNCHER 0.18.0), and the screensaver a silent `demo` scene
  (NIRUSCREENSAVER 0.18.0).
- **The NIRUX music.** Eleven original chiptunes in minor keys, from dark
  ambient to the C64 sound and calm Satie-like pieces, installed in
  `~/.local/share/nirux/music` (`nirux-1-ginnungagap` to `nirux-11-gimle`).
  They are the new default pause music of the lock and the music scenes of
  the screensaver (NIRULOCK 0.29.0); `folder = "~/Music/SID"` under
  `[pause_music]` plays your own SID tunes instead.
- **The screensaver on a key.** `Super+Alt+Z` starts the screensaver now
  (NIRUWM 0.36.0).

## 0.12.312 (2026-11-20)

- **Fewer voices, chosen by ear.** The voice now speaks only for battery low
  and critical, reminders, a ready meeting check and a wrong password. The
  network, timer, meeting problem, update, startup and Teams sounds are tones
  again. Shutdown says "Goodbye" and then plays its tune, and the logout waits
  up to 4.5 seconds for it (NIRUWM 0.35.1).

## 0.12.311 (2026-11-20)

- **A retro robot voice for rare events.** Battery low and critical, network
  lost and back, reminders, the timer, the meeting check, a wrong password,
  updates, startup and shutdown now speak in the espeak-ng voice of "You got
  mail". Every other sound stays a tone. `nirux sounds voice on|off` switches
  at once; your own sound files still win.
- **Teams notifications speak "Teams message" (NIRUNOTIFY 0.9.0).** A web
  page's notification names its site, so `[sounds.apps]` can give a site its
  own sound, for example `nirux sounds app teams.cloud.microsoft off`.

## 0.12.310 (2026-11-20)

- **No more device sounds from built-in hardware (NIRUNOTIFY 0.8.1).** A
  fingerprint reader that wakes when a finger comes near drops off USB and
  comes back, which played the connect and disconnect sounds. Devices on
  ports the firmware marks as built in are now silent; sticks, headsets and
  docks still sound.

## 0.12.309 (2026-11-20)

- **Web apps from a catalogue (NIRUWEBAPP 0.3.0).** `nirux install` now
  offers sets of web apps: `work` (Teams, Outlook, Outlook Calendar,
  Copilot, Loop, Planner, OneDrive), `ai` (Claude, ChatGPT, Gemini, Grok,
  Gemini Notebook), `google`, `proton`, `media` (YouTube, YouTube Music,
  SVT Play) and `other`, plus your own Nextcloud. `--webapps SET,...` and
  `--nextcloud ADDRESS` answer without asking, also on `nirux update`;
  `nirux webapps [add|check]` later. Addresses checked 2026-11-20; a
  service you already have is not added twice.
- **Profile groups.** The Google apps share one sign-in, the Proton apps
  another, apart from normal browsing; Microsoft 365 keeps the browser's
  own profile. `--profile-group NAME` for your own groups.
- **Addresses that move.** Every update moves a web app from a service's
  former address to its current one (`notebooklm.google.com` to
  `notebook.google.com`, `outlook.office.com` to `outlook.cloud.microsoft`).
  The weekly checkup warns about a web app whose address no longer answers
  or now leads elsewhere; `nirux webapps check` shows it at once.

## 0.12.308 (2026-11-20)

- **Sleep that saves to disk (NIRUSLEEP 0.1.0, new; NIRUWM 0.35.0).**
  `nirux hibernate on` gives a laptop an encrypted swap file of its own;
  after `[battery] hibernate_after_minutes` of sleep (120 by default, on
  battery) it saves its memory and switches off, and the disk password at
  the next start brings every window back. The suspend key, the power menu
  and the lid all use it. Every kernel and boot entry resumes; only on LUKS,
  never with kernel lockdown. `nirux hibernate delay|apply|doctor|off`.
  Tested on encrypted Debian, Arch and Void VMs (hibernate, resume on the
  splash, remove). Off until turned on.

## 0.12.307 (2026-11-20)

- **Shutting down in the NIRUX look (NIRUSPLASH 0.2.0).** Powering off and
  restarting show the banner, `[ ok ] session closed` and `[ .. ] powering
  off` (or `restarting`) with the blinking cursor, in the theme's colours.
  Debian and Arch use Plymouth's own shutdown units; Void gets a file in
  `/etc/runit/shutdown.d`. Tested on encrypted Debian, Arch and Void VMs.
- **While you were away (NIRUNOTIFY 0.8.0).** After a lock of 10 minutes or
  more, what came meanwhile is one card: how many per app with the newest
  line, and new files in Downloads, instead of a pile of popups. Urgent
  notifications still show on their own. `away_summary` and
  `away_after_minutes` in `~/.config/nirunotify/config.toml`.
- **Places: settings that follow the network (NIRUWM 0.34.0).**
  `niructl place save NAME` remembers the network you are on (the router's
  address and hardware address, cable or wifi); `niructl place set` chooses
  Do Not Disturb, a display profile and a sound output for it, and
  `places.toml` takes commands for arrival and leaving. The session's watcher
  follows route changes from the kernel, without NetworkManager too, and
  leaves a place only after 20 seconds without it. Manual chapter 10.

## 0.12.306 (2026-11-20)

- NIRUWM 0.33.3: the screens keep their layout through a suspend. Some
  graphics cards reset during a suspend (amdgpu does) and the screens came
  back side by side without rotation, so a screen set to inverted was upside
  down after the wake, and the watcher kept that as if it were your choice.
  For 45 seconds after a wake the layout from before the sleep is now put
  back, rotation included, also with automatic switching off.

## 0.12.305 (2026-11-19)

- NIRUSPLASH 0.1.2: the NIRUX boot look also on Arch installations that
  start a Unified Kernel Image from GRUB (GRUB 2.14 and later). There
  0.1.1 found no kernel line in the boot menu and safely kept the plain
  boot; now the image itself gets the splash, it is backed up and put back
  on any error, and `quiet splash` go into `/etc/kernel/cmdline` when they
  are missing.

## 0.12.304 (2026-11-19)

- **The NIRUX boot look (NIRUSPLASH 0.1.1, new).** The computer now starts
  in the same style as the lock and login screens. The GRUB menu shows the
  NIRUX banner and every installed kernel straight in the menu, so another
  kernel is one arrow key away. The boot splash types the banner in, and an
  encrypted disk asks for its password at `$ unlock disk` in the same look,
  with `[ .. ] unlocking` and `[ fail ] wrong password, try again`. Every
  update makes it in the colours of the active theme. `nirux boot` shows it,
  `nirux boot off` puts the plain boot back and `nirux boot apply` makes it
  again after a theme or monitor change. It never touches the boot loader
  binary, the disk encryption or the kernel; older kernels keep their
  previous initramfs as a fallback. NIRUBOOT installs it on new computers.

## 0.12.303 (2026-11-19)

- NIRULOGIN 0.3.1: the 0.3.0 login screen was built against a newer C
  library than Debian 12, Debian 13 and Void have, so 0.12.302 could not be
  installed there (an update stopped safely and kept the installed version).
  Everything else is as in 0.12.302 below.

## 0.12.302 (2026-11-19, withdrawn)

- **Meeting check: `Super+Alt+M` or `nirux meet-check`.** In about five
  seconds it checks the camera (one picture, thrown away), the speakers, the
  microphone level, apps that still run an old version, and how fast Teams
  answers, and tells you with a notice and a sound whether you are ready.
- **`nirux stale` and a restart symbol in the bar (NIRUBAR 0.31.0).** After an
  update, `nirux stale` names programs that still run their old version and
  what to do; the bar shows `↻` and the name while something waits, and a
  click restarts what can restart in place (NIRUWM, NIRUBAR) and tells you
  about the rest. Added to the bar once on existing installations.
- **`nirux fleet top`:** every NIRUX machine live, with a small load graph,
  memory, disk, lock state and what waits for a restart. `q` quits.
- **The login screen has the NIRUX ascii look (NIRULOGIN 0.3.0).** The banner
  is typed above the clock and the form; `style = "classic"` in
  `/etc/nirulogin/theme.toml` brings back the previous look.
- **Ten new event sounds, on by default** and switchable in `nirux sounds`,
  the launcher and `sounds.toml`: `mic-mute` and `mic-unmute` (NIRUWM
  0.33.1), `record-start` and `record-stop` (NIRUCLIP 0.8.0), `timer-done`
  and `reminder` (NIRUBAR 0.31.0), `network-down` and `network-up` (NIRUNOTIFY
  0.7.0, from the kernel's route changes, no polling), and `meet-ready` and
  `meet-problem`. An existing `sounds.toml` gets the new keys once.
  NIRUNOTIFY now honours the standard `suppress-sound` hint, so a timer or a
  reminder plays its own sound and not two.

## 0.12.301 (2026-11-19)

- The release of 0.12.300 stopped at a test (its stand-in program did not
  run on the build machine); 0.12.301 is the same release with that fixed.

## 0.12.300 (2026-11-19, not published)

- **An update never removes an app version that is running.** Updating
  Helium removed the directory of the version that was still open. Helium
  starts helper processes from that directory long after it started, so on
  niruxwork the camera never came up in Teams until Helium was restarted.
  Helium, LocalSend and OpenCode now keep an old version while any program
  runs from it (also when its files were already replaced), say so in the
  update and send a notice asking to restart the app; a later update removes
  the old version. NIRUX's own program generations were already kept while
  they run.

## 0.12.299 (2026-11-19)

- **A retro NIRUX lock screen by default (NIRULOCK 0.28.0).** The new
  default layout `ascii-cava` types the NIRUX banner slowly on every
  monitor like an old terminal, with "A MINIMAL X11 DESKTOP" and a blinking
  block cursor under it, the newest character glowing white and scanlines
  through a large banner. Under it, the CAVA spectrum as wide as the banner
  while music plays, then the password prompt, which works from the first
  moment. `ascii` is the same without the spectrum and now types at the
  same calm pace. `layout = "cava"` brings back the previous lock screen.
- **`nirux fleet set lock.KEY VALUE`** changes a lock screen setting on every
  machine, for example `nirux fleet set lock.layout cava`. A value NIRULOCK
  does not accept is rolled back on that host and reported.

## 0.12.298 (2026-11-19)

- **NIRUX ascii on the lock screen (NIRULOCK 0.27.0).** `layout = "ascii"`
  in `~/.config/niruui/lock.toml` types the NIRUX banner on every monitor
  when the screen locks, in the theme's accent colour, with the password
  prompt under it. `layout = "cava"` goes back to the spectrum. Manual,
  chapter 6.

## 0.12.297 (2026-11-19)

- The release of 0.12.296 stopped at a script check; 0.12.297 is the same
  release with that fixed.

## 0.12.296 (2026-11-19, not published)

- **One setting on every machine: `nirux fleet set KEY VALUE [HOST...]`.**
  It changes a NIRUWM setting such as `idle.screensaver_timeout` (through
  the new `niructl config set`, which keeps comments and checks the whole
  file first) or a screensaver setting (`screensaver.scene`) on this machine
  and every other NIRUX machine at once. The running sessions reload at
  once, also over SSH. A machine that is offline gets the setting later:
  at the next `nirux fleet` command, login or wake-up here while it is
  online. `nirux fleet pending` lists what waits.
- **Lock when your phone leaves (NIRUWM 0.33.0).** With
  `niructl proximity set NAME` the session locks when the paired phone has
  been out of Bluetooth reach for 30 seconds, also while a video or
  `niructl idle on` keeps the screen awake. It only locks after the phone
  was seen since the login or unlock, wakes the display for the password
  when the phone returns (it never unlocks) and does nothing with
  Bluetooth off. Off by default; see the manual, chapter 6.

## 0.12.295 (2026-11-18)

- **NIRUX ascii is centred on every screen and follows the theme
  (NIRUSCREENSAVER 0.17.1).** The banner is centred and sized for each
  monitor, shifted a little each time so the same pixels do not stay lit,
  and takes the theme's accent colour when it reads on black. It is erased
  backwards at a calm pace, line first, and the screen stays black for a few
  seconds before it is typed again.

## 0.12.294 (2026-11-18)

- **A new screensaver scene, NIRUX ascii (NIRUSCREENSAVER 0.17.0).**
  `ascii` shows a large NIRUX banner in ASCII with "A MINIMAL X11 DESKTOP"
  under it on a black screen, typed out one character at a time behind a
  block cursor that blinks once a second when the text is done. After a
  minute it is erased backwards and typed again somewhere else, so no pixel
  stays lit. `ascii-sid` does the same with C64 SID tunes, like `dark-sid`.
  Choose it in the launcher's Screensaver view or with
  `niruscreensaver --set scene ascii`.

## 0.12.292 (2026-11-18)

- **The microphone no longer disappears after a restart (NIRUIO 0.2.0,
  NIRUWM 0.32.4).** On some laptops the speaker amplifiers load their
  firmware while the sound service starts. WirePlumber then met the sound
  card half ready, kept only a profile with the speakers, and the microphone
  was gone (the bar showed "none") until the sound service was restarted.
  After each login NIRUX now checks once whether a card came up without its
  microphone or its output, and if so probes it again by restarting only
  WirePlumber. It does nothing when every card looks right. `niruio heal`
  does the same by hand, `niruio heal --force` probes every card again, and
  `niruio doctor` warns about such a card with the same fix.

## 0.12.291 (2026-11-17)

- **The night light no longer turns deep red during the evening (NIRUWM
  0.32.3).** The gradual schedule changes the temperature a little every 30
  seconds, and each change was laid on top of the previous one instead of
  replacing it, so the screen got redder and redder than the schedule said.
  Each step now starts from a neutral screen, so 3500 K looks like 3500 K.

## 0.12.290 (2026-11-17)

- **The shutdown sound is heard again (NIRUWM 0.32.2).** Logging out,
  shutting down or restarting ends every process in the session at once, the
  sound server too, so the shutdown sound was cut off before it started
  (always on Void, where the session runs its own PipeWire). NIRUX now plays
  it first and waits for it, at most about 3.5 seconds.

## 0.12.289 (2026-11-16)

- **NIRUWM 0.32.1: picture-in-picture.** `Super+Alt+P` puts the focused
  window small in a corner of its screen, on every workspace there and above
  the rest, without ever taking the focus; pressed again it goes back exactly
  as it was. `Super+Ctrl+P` moves it to the next corner. YouTube's own PiP
  button (Helium, Chromium, Brave, Firefox) lands in the corner by itself.
  `[pip] size`, `corner` and `auto`; `niructl pip toggle|corner`.
- **Smart gaps can be switched off.** A single tiled window still fills the
  screen without gap or border; `smart_gaps = false` keeps them.
- **A softer night light.** The gradual evening now fades in from daylight
  over 15 minutes instead of jumping, starts at 5500 K and stops at a
  moderate 3500 K at 22:00 (was 4500 K to 2700 K, which turned very red).
  Super+N continues the glide instead of jumping to the deepest value.
  Installations that still have the previous temperatures get the new ones
  once (`niructl config undo` goes back).
- **NIRUBAR 0.30.0: three new modules,** added to the default bar:
  - `drives`: USB sticks and SD cards (hidden without one); right-click
    unmounts and powers them off and says when they can be pulled out,
    middle-click opens them. Fixed disks (fstab, crypttab) are never shown.
  - `timer`: a focus and egg timer; scroll sets the minutes, right-click
    starts and pauses, middle-click resets, a notice and a short sound at the
    end, optional Do Not Disturb while it runs (`[timer]` in
    `~/.config/nirubar/config.toml`).
  - `headset`: the battery of connected Bluetooth devices, red with one
    notice at 15 %.

## 0.12.288 (2026-11-16)

- **NIRUSCREENSAVER 0.16.0: choose what the screensaver shows.** Besides the
  clock there are now four scenes:
  - `photos`: a slide show of the NIRUX wallpapers (or any folder), drifting
    slowly and crossfading, with a small clock in the corner.
  - `dark`: black, with only "NIRUX - A MINIMAL X11 DESKTOP" gliding across
    each screen.
  - `dark-sid`: the same with C64 SID tunes, played like the lock's pause
    music but also when the screensaver starts by itself. The music stops
    when the display goes off, when you come back and when the lock takes
    over.
  - `shuffle`: a new pick from your list every time.
- **NIRULAUNCHER 0.17.0: a Screensaver view** (NIRUX Settings,
  `nirulauncher --screensaver`) to choose and preview a scene, pick what
  shuffle may show and step through the clock and photo settings. The same
  from a terminal with `niruscreensaver --set KEY VALUE`; the settings file
  keeps its comments. See "Choose a scene" in `nirux manual screensaver`.

## 0.12.287 (2026-11-16)

- Supersedes 0.12.286, which was tagged but never published: NIRUWM ships its
  own NIRUBAR, and it is now 0.29.0 too (NIRUWM 0.31.6).
- **NIRUBAR 0.29.0: the same space after every icon.** Icons wider than a
  character (display, layout, brightness, Tailscale, updates, Wi-Fi) covered
  the space after them, so the text looked glued to the icon. They now take
  two character cells and sit centred in them. Works with any Nerd Font
  version, on Debian, Arch and Void.
- **Arrange the bar without editing the file.** NIRULAUNCHER 0.16.0 adds a
  Bar view (NIRUX Settings, `nirulauncher --bar`): Enter turns a module on or
  off, Alt+Up/Down moves it, and rows switch position, icons, window title,
  date, time, tray and panels. The same from a terminal with `nirubar
  --modules ...` and `nirubar --set KEY VALUE`. The configuration file stays
  the only description of the bar, with its comments; an arranged list sets
  `follow_default_modules = false`, so updates keep it.

## 0.12.285 (2026-11-15)

- **NIRUSCREENSAVER 0.15.0: the screensaver on every monitor.** With two or
  more monitors the clock, the panel and the away time sit in the middle of
  each one, not across the seam between them, and the bars no longer show
  through: the saver raises itself again whenever the window manager restacks
  its bars.

## 0.12.284 (2026-11-15)

- **Fonts stay out of a backup.** `~/.local/share/fonts` is no longer part of
  the default copy; add it with `include` if you want it.

## 0.12.283 (2026-11-15)

- **Backup files stay out of a backup.** Files and folders named `*.bak`,
  `*.bak-*`, `*.old`, `*.orig`, `*.rej`, `*~` or `*.swp` are left out of every
  copy, in both modes: an old `retroarch.bak-<date>` folder made a copy three
  times larger than it needed to be.

## 0.12.282 (2026-11-15)

- **A backup holds your settings, not your data.** By default a copy now holds
  `~/.config`, `~/.local/bin`, Thunderbird (without its copy of IMAP mail), your
  keys, NIRUX and the NIRU apps' files and the shell and X files in your home:
  some hundred MB instead of several GB. Documents and pictures belong in
  Nextcloud. Add paths with `include`, or set `what = "home"` in
  `~/.config/nirux/backup.toml` for the whole home directory as before.
- Program versions, Python environments, speech models, RetroArch assets,
  Nextcloud logs and saved wallpapers are left out in both modes.

## 0.12.281 (2026-11-15)

- **Backup keeps what makes the computer yours, not media.** Music, videos,
  films, downloads, Docker, Lutris, Heroic, Bottles and Wine are now left out
  too, as is Thunderbird's copy of IMAP mail (the server keeps it). Settings,
  keys, notes, projects, documents and pictures are kept as before.
- **`include` in `backup.toml` works.** It was documented but did nothing.
  `include = [ "Games/Saves" ]` now keeps the saves inside a folder that is
  otherwise left out.

## 0.12.280 (2026-11-15)

- **Backup** (`nirux backup`). Encrypted, compressed copies of your home directory,
  one file per copy, in `~/Nextcloud/Backup/nirux/<computer>/`; the two newest are
  kept. A computer takes part only after `nirux backup setup` (or `enabled = true`
  in `~/.config/nirux/backup.toml`). The nightly update makes a copy when one is
  due, weekly by default, at the lowest priority. Nextcloud folders, caches,
  browsers, games, ISO images and files over 1 GB are left out. The secret key lies
  passphrase-protected in `~/Nextcloud/Vault`; computers need only the public key
  to write a copy. `nirux backup restore` unpacks a copy into a new directory.
- **Move to a new computer** (`nirux migrate from HOST`). Brings the old
  computer's settings, keys and files from its newest copy, after a preview; keeps
  the new computer's display, sound and backup settings, keeps every file it
  replaces, takes a snapshot first and offers the old computer's extras.
- The `nirux` script is now built from parts in `src/` (`tools/build.sh`); the
  installed file is the same single script as before.

## 0.12.279 (2026-11-15)

- **The keyring follows a new password.** On Arch and Void, `passwd` changed
  the login password but not the keyring's, so the next login could not
  unlock the keyring and apps asked for the old password. NIRUX now adds one
  marked line, `-password optional pam_gnome_keyring.so`, to
  `/etc/pam.d/passwd` when neither that file nor a file it includes calls the
  keyring module. Debian already does this in `common-password` and is left
  alone. `nirux uninstall` removes only the line NIRUX added. Change your
  password with `passwd` in your own session; a password set by root
  (`sudo passwd USER`) cannot change the keyring, because the old password is
  not known.

## 0.12.278 (2026-11-14)

- **The compositor draws on the graphics card.** NIRUX's default
  `~/.config/picom.conf` used picom's xrender backend, which draws every frame
  on the processor inside Xorg. With empty workspaces, where only the wallpaper
  shows, the screen stopped keeping up: workspace changes looked ignored and
  the launcher stuttered, although NIRUWM switched at once. New files use
  `backend = "glx"` with `vsync = true`. A picom.conf that NIRUX wrote and that
  is still on xrender without a vsync line moves to glx once, at the next
  update; the old file is kept as `picom.conf.bak-xrender-0.12.278`, your own
  lines stay, and a later return to xrender is never undone. It applies at the
  next login.
- **Never without a compositor** (NIRUWM 0.31.4). Where glx cannot start, the
  session and `niructl compositor on` run picom on xrender instead.
- **The startup sound is heard on Void** (NIRUWM 0.31.4). It was played right
  after login, before the default output and the sound card were ready, and
  was lost. It now waits for them in the background.
- **Lock screen music on Void** (NIRULOCK 0.26.1). Void's sidplayfp 3.2.3 is
  built with sidlite only but still asks for reSIDfp, so every tune failed
  ("Requested SID emulation not built in") and the lock stayed silent.
  NIRULOCK reads what the player was built with and passes `--sidlite` there.

## 0.12.277 (2026-11-14)

- **No keyring prompt after login** (NIRUWM 0.31.3). The session hook added in
  0.12.276 woke the keyring that PAM starts at login even where that keyring
  could not unlock, and it then asked for a password, while the machine's own
  unlock (here a D-Bus service that unlocks the keyring by itself) never got
  to run. The hook is gone, and the session starts exactly as in NIRUWM 0.31.1.
  The keyring package and NIRU Login's PAM lines stay: where the keyring has
  the login password, logging in is all it takes.

## 0.12.276 (2026-11-14)

- **Saved logins survive a reboot.** NIRUX now installs gnome-keyring on Arch,
  Debian and Void (with `libpam-gnome-keyring` on Debian), and NIRU Login
  unlocks it with your password. Before, a machine without it
  made the Nextcloud client ask for its login after every reboot. On Arch and
  Void the greetd PAM file gets two marked lines once (Debian's file already
  has them), and removing NIRU Login takes them out again. The session hands
  its D-Bus to the keyring that PAM started, which Void needs (NIRUWM 0.31.2),
  and starts nothing when no keyring runs. `nirux doctor` says whether the
  keyring runs; after the first install, log out and in once.

## 0.12.275 (2026-11-14)

- **The sound doctor leaves working fallback profiles alone** (NIRUIO 0.1.1).
  A card in a fallback profile is reported once, not once per output and
  input, and only as information when its outputs and inputs work, as on the
  HP ZBook 8 G1a. It never offers Pro Audio or a profile that would lose the
  speakers or the microphone, so `niruio doctor --fix` and `nirux doctor --fix`
  no longer change such a card. Information and warnings never make
  `nirux doctor` fail; only real problems do.

## 0.12.274 (2026-11-14)

- **NIRUIO, the new sound tool** (core component, NIRUIO 0.1.0). One terminal
  window with every output, input, program and camera: live level meters,
  volume up to 150 %, mute, balance, the default device, ports and card
  profiles, ALSA microphone boost, a five second mic test, a meter per input of
  a multichannel interface such as the UMC1820, and moving a program to
  another device. `Super+Shift+A` (NIRUWM 0.31.1) opens it as a centred
  floating window, and the launcher's sound and actions views have an
  **Open NIRUIO** row (NIRU Launcher 0.15.0).
- **Remembered mutes are visible and reversible.** WirePlumber remembers volume
  and mute per media role and per program; one muted video in mpv mutes every
  video after it, because mpv tags them all as `Movie`. NIRUIO's Saved tab and
  `niruio saved` list these entries, and a reset (`niruio reset --silencing`)
  goes through WirePlumber itself, without playing anything.
- **A sound doctor.** `niruio doctor` follows the sound from the program to the
  device: the remembered role or program setting, a muted or silent device, a
  fallback card profile, an unplugged port, an ALSA switch that is off, a
  missing device, and for cameras access and which program holds them. Each
  finding has a fix; `niruio doctor --fix` applies them. `nirux doctor` shows
  its findings and `nirux doctor --fix` offers its fixes.
- **Cameras and NIRUCLIP.** NIRUIO's Cameras tab shows which program holds a
  camera, its formats and its controls (brightness, exposure, focus, white
  balance), a live preview (pictures in kitty), and sets NIRUCLIP's camera; the
  In tab sets the inputs NIRUCLIP records from a multichannel interface.
- **Bluetooth headsets** switch between hi-fi playback and headset mode with a
  microphone in NIRUIO's Cards tab, with the codec shown.

## 0.12.273 (2026-11-13)

- **The nightly update also runs behind a locked screen.** A desktop session
  that is left locked overnight now counts as away, so computers that stay
  logged in are updated too. An unlocked desktop, an SSH login or a text
  console still makes it wait, and it never logs you out or restarts the window
  manager. `nirux autoupdate` shows whether the computer counts as in use now.

## 0.12.272 (2026-11-13)

- **A night light that glides.** NIRUWM 0.30.0 adds `mode = "gradual"`, now the
  default: the evening starts at sunset but never before 19:00
  (`not_before`), at 4500 K (`start_temperature`), and grows warmer in steps
  too small to see until 2700 K (`temperature`) at 22:00 (`deepest_at`), or one
  hour after the start after a late summer sunset. In the morning it glides
  back to 6500 K over 30 minutes, done by sunrise or 07:00 (`off`), whichever
  is earlier. `Super+N` works as before; `niructl nightlight status` shows
  tonight's start, deepest time and morning.
- **Night-light edits apply within seconds.** The watcher reads `config.toml`
  again when it changes and applies the new settings at once, also a switch
  between `manual` and a schedule, without a new login. A file with a mistake
  keeps the last good settings.
- **Existing installations move to gradual once.** A `[nightlight]` that still
  has the previous defaults (`solar`, 2700 K, 20:00, 07:00, 6500 K, any
  location) becomes `gradual` with the new keys on the next `nirux update`;
  the file as it was goes to the config history (`niructl config undo`). Any
  other choice is kept, and setting `solar` again later is never undone.
- **NIRUBAR 0.28.0** accepts the new night-light keys in the shared file.

## 0.12.271 (2026-11-13)

- **Videos and calls keep the screen awake.** NIRUWM 0.29.0: NIRUIDLE answers
  programs that ask the screen to stay awake (Helium during a video or a Teams
  call, VLC), so the screensaver and idle lock wait while they play;
  `[idle] honor_app_inhibit = false` turns that off and `niructl idle status`
  lists the requests.
- **Screensaver history in the log.** NIRUIDLE, NIRUNOTIFY and the night light
  watcher now write to the session log also after a restart in place (they
  went to nowhere), and PATH no longer grows with every restart.
- **Video on the graphics card in Helium.** Videos in the managed Helium are
  decoded by the GPU instead of the CPU (measured: 1080p H264, VP9 and AV1 from
  about 95 % of a core to about 32 %); web calls such as Teams use the same
  decoder. NIRUX finds the
  card that drives the display, installs its VA-API and Vulkan drivers, checks
  them with `vainfo` and `vulkaninfo`, and only then starts Helium with the
  Vulkan video path. AMD and Intel are on by default, NVIDIA is opt-in;
  `[browser] hardware_video = "auto"|"on"|"off"` in the new NIRUX-only
  `~/.config/nirux/browser.toml`. `nirux doctor` shows the card, the formats it
  decodes and the flags; `nirux doctor --fix` installs what is missing. The
  nightly update never turns it on by itself the first time.
- **A Helium launcher.** `~/.local/bin/helium` is now a small NIRUX launcher
  that adds these flags (your own flags still win), not a link; it is
  rewritten on every install and update.
- The nightly update may now install Void packages whose names start with a
  capital letter (`Vulkan-Tools`).

## 0.12.270 (2026-11-13)

- **Presenting you can see.** NIRUPRES 2.4.0: the fade in and out now show in
  the presenter view too (in laptop mode they only happened behind it), aim
  Spotlight, Focus and Zoom by pointing at the current slide in the presenter
  view, and Next on the last slide fades to black. Fixes: notes size at start,
  keys with Ctrl/Shift, zoom near the edge, see-through windows under picom.

## 0.12.269 (2026-11-13)

- **Safe presenting in Teams.** NIRUPRES 2.3.0 names its windows so the share
  dialog cannot mix them up (`AUDIENCE · share this · NIRUPRES` and a red
  `PRIVATE presenter · do not share`), checks the share before you start, and
  gives a laptop presenter view with notes, next slide and timer on one screen.
- **Switch workspaces while you present.** NIRUWM keeps the shared audience
  window live while you look elsewhere (`_NIRUWM_KEEP_MAPPED`); before, the
  audience saw a frozen slide.
- **Presenting mode.** `niructl present on|off|status` turns on Do Not Disturb
  and hides private bar modules (`[bar] presenting_hide`); NIRUPRES uses it and
  it ends by itself if NIRUPRES stops.
- **Slides that fit.** Text shrinks to fit its box and never spills over;
  deck health marks slides that do not fit. New layouts: CODE, IMAGE +
  CAPTION, THREE COLUMN; tables wrap.
- NIRUWM 0.28.0, NIRUBAR 0.27.0, NIRUPRES 2.3.0 (extra).

## 0.12.268 (2026-11-13)

- **Nightly updates.** Between 03:00 and 05:00, when nobody is logged in, the
  computer updates its system packages, NIRUX, the extras and the apps by
  itself. `nirux doctor` runs before and after; if something got worse, the
  previous NIRUX and settings come back and a warning is posted. On battery it
  waits for the charger or 50 %. `nirux autoupdate status|last|disable` (on by
  default; Debian, Arch and Void).
- **Apps follow upstream.** Helium, LocalSend and OpenCode update to their
  newest stable release at every `nirux update`, verified against the
  publisher's checksum; the version NIRUX names is the lowest it installs
  (Helium 0.21.2.1, OpenCode 2.2.7). `--apps pinned` keeps the pins.
- **Disk warning in the bar.** A red disk icon left of the gear appears when
  the disk is 90 % full (`[bar] disk_warn`); a click runs `nirux clean`, which
  shows what it would remove and asks first.
- **Fixes after sleep.** After a wake-up NIRUX checks Wi-Fi, sound, screens
  and Tailscale and repairs the common failures; a notice only when it fixed
  something or could not (`nirux resume-check`).
- **Battery health.** The battery panel shows the health in percent of the
  design capacity, the charge cycles and a graph of the last 24 hours.
- **What's new after an update.** The first login on a new version shows its
  highlights once, with a button to the manual (`nirux whats-new`).
- **The bar follows the NIRUX defaults.** Every `nirux update` keeps
  `[bar] modules` on the default list and order, which now includes `updates`
  (system package count) and `disk`; the previous list stays in the settings
  history (`niructl config undo`). `follow_default_modules = false` keeps your
  own list.
- NIRUWM 0.27.1, NIRUBAR 0.26.1.

## 0.12.267 (2026-11-12)

- `nirux extras update` installs NIRUDICTATE 0.3.0 (voice commands); 0.12.266
  had the wrong checksum for it and kept 0.2.1.

## 0.12.266 (2026-11-12)

- **Voice commands: `Super+Alt+Space`** (NIRUDICTATE 0.3.0, an extra). Say
  "öppna terminalen", "open the browser", "gå till arbetsyta tre", "lås
  skärmen", "höj volymen", "anteckning köp mjölk" and more, in Swedish or
  English. A fixed, local list, no AI and never an arbitrary command; closing
  a window and the power commands ask first. `nirudictate command list` shows
  every phrase.
- **Workspace overview: `Super+E`.** Every workspace on every screen as a
  small picture with its window titles; a digit, the arrows or a click go
  there. Pictures stay in memory, only for you, and are deleted when the
  screen locks (NIRUWM 0.26.0, NIRULAUNCHER 0.14.0).
- **`niructl do ACTION`** runs any key binding's action by name from a script
  (`niructl do terminal`, `niructl do tag 3`); it never starts arbitrary
  programs.
- **Privacy dot in the bar.** A red dot while an app uses the microphone, a
  camera or NIRUCLIP screen recording; click it to see which (NIRUBAR
  0.25.0). Added to existing bars once.
- **The power profile follows the charger:** `power-saver` on battery,
  `balanced` on the charger, on laptops. `[battery] auto_profile`,
  `profile_on_battery`, `profile_on_ac`; a profile you pick yourself holds
  until the next plug or unplug, and studio mode still wins.
- **Typewriter clicks in the lock screen** while you type the password
  (`lock-typing`, on by default; `nirux sounds toggle lock-typing` turns it
  off). NIRULOCK 0.26.0, NIRUNOTIFY 0.6.0, which can also pick between
  `EVENT-2.ogg`, `EVENT-3.ogg` variants of any sound.
- **`nirux doctor --fix`** repairs what doctor finds and can safely fix:
  missing packages, the backlight and battery udev rules, a missing bar,
  notification daemon, idle daemon or night-light schedule, and PipeWire
  user services. It asks once (`--yes` for scripts).
- Fixed: after the 0.12.264 update the night light schedule did not start
  until the next login; restarting NIRUWM in place now starts a missing
  night-light or power-profile watcher.

## 0.12.265 (2026-11-12)

- The window jump (`Ctrl+Alt+W`) shows the letters on its labels; in
  0.12.264 they were plain boxes (NIRULAUNCHER 0.13.1).

## 0.12.264 (2026-11-12)

- **Jump to a window: `Ctrl+Alt+W`.** Every visible window on every screen
  gets a short label; type it and that window has the focus. Letters by
  default (home row first), or numbers with `[hints] style = "numbers"` in
  `~/.config/nirulauncher/config.toml` (NIRULAUNCHER 0.13.0).
- **Quick note: `Super+Shift+N`.** One line, added to `~/Notes/inbox.md`
  (`[note] file`) with the time, for NIRUNOTE or any editor. Before `Enter`,
  `↑`/`↓` choose whether it also goes to a Discord webhook or a trusted
  device through NIRUSHARE.
- **The night light follows the sun by default:** warm, reddish 2700 K from
  sunset to sunrise. `Super+N` switches it by hand until the next sunset or
  sunrise; `mode = "manual"` turns the schedule off. Without a location it
  uses Stockholm's. `nirux update` moves a file that still has the old
  defaults (manual, 3400 K) to the schedule once. The schedule changes the
  temperature without notifications.
- **Battery charge limit, 80 % by default** (`[battery] charge_limit`, 100
  for no limit). It is set at every login by `niructl battery`; *Charge to
  100 % once* in Quick Settings (or `niructl battery full`) lasts until the
  next login. It needs firmware support, which `niructl battery status` and
  `nirux doctor` report; many HP models lack it. NIRUX installs a udev rule
  so the limit can be set without root; log in again after the first
  installation. `nirux update` adds the `[battery]` section to the file.

## 0.12.263 (2026-11-12)

- **Settings history and undo.** NIRUWM 0.25.1 keeps every version of
  `config.toml` that loads (the last 30, in
  `~/.local/state/niruwm/config-history/`). `niructl config history` lists
  them with the sections each one changed, `niructl config undo` goes back
  one version (again for one more), `niructl config restore N` picks one and
  `niructl config diff N` shows what changed since. Each command prints the
  change and asks first; `--yes` applies at once. The file being replaced is
  kept first, so every step can be undone, and the session reloads.
- **What you have changed.** `niructl config diff` lists only the values
  that differ from the defaults (changed, added, removed); `--all` also names
  the default keys your file does not have.
- **Reset one part.** `niructl config reset bar` (any section, a key such as
  `bar.modules`, or `all`) takes that part from the NIRUX example, comments
  included, and leaves the rest of the file alone. The picture folders NIRUX
  chose for this machine are kept. `reset all` also works when the file no
  longer parses.
- **The bar reset no longer loses the previous backup.** `nirubar
  --reset-config` (NIRUBAR 0.24.0) runs the reset above, keeps the old file
  in the history instead of overwriting one backup file, and reloads the bars
  itself.
- **`Super+A`, Appearance:** *Undo the last settings change*, *Settings
  history* and *Settings that differ from the defaults* (NIRULAUNCHER 0.12.1).
- **New default bar modules** for new installations and resets: workspaces,
  dictation, recording, scratchpad, layout, media, volume, microphone,
  brightness, display, tailscale, network, wifi, mode, battery, niruxupdate,
  agent, nirusec, dnd, quicksettings, share and clock. Modules for something
  that is not installed (NIRUDICTATE, NIRUSEC, Tailscale, a battery) show
  nothing. An existing `modules` list is not changed.

## 0.12.262 (2026-11-11)

- **An update no longer removes the NIRUX Signature pictures.** The update
  that installs the release's own Noir picture removed other NIRUX pictures
  it did not recognise, and the Signature set (0.12.258) was missing from the
  list it keeps. Run `nirux wallpapers download signature` once if your
  Signature pictures are gone.

## 0.12.261 (2026-11-11)

- **The bar keeps your settings with the Signature wallpaper style (NIRUBAR
  0.23.2, NIRUWM 0.24.4).** NIRUBAR did not know `[wallpaper] theme_style`,
  which `nirux wallpapers style signature` writes. It refused every reload,
  and from 0.12.260 a restarted bar fell back to the default modules. It now
  accepts the key, and when the bar itself has to fall back it says so in a
  notification. `tests/config-contract.sh` checks every key NIRUWM writes
  against NIRUBAR.
- **New wallpapers for seven themes, same colours, new style:** Nord, Forest
  Vigil, Blood of Urðr, Root and Stone, Blue Horizon, The Norns and Winter
  Nights (4K and 8K, nirux-wallpapers v1.2.0). `nirux update` replaces the
  old pictures of the themes you have; a picture you changed yourself stays.
  Satie, Carl Larsson, the extras and Signature are unchanged.

## 0.12.260 (2026-11-11)

(0.12.259 did not publish: NIRUWM had to bundle the new NIRUBAR.)
Nothing to fiddle with after an install:

- **A typing error in the settings no longer logs you out (NIRUWM 0.24.3,
  NIRUBAR 0.23.1).** A stray character in `config.toml` used to stop the bar
  and, at the next login, end the session straight back at the login screen.
  Now both start with the last settings that worked (or the defaults), and a
  notification says where the error is, such as `config.toml line 213`. Fix
  it and reload with `Super+Shift+R`.
- **Tailscale at install.** `nirux install` asks (default yes), installs and
  starts Tailscale on Void, Arch and Debian and shows the link that adds the
  computer to your network. `--tailscale yes|no` chooses it without asking;
  an update changes nothing unless the flag is given.
- **Touchpads tap from the start.** On machines with a touchpad: one finger
  clicks, two right-click, three middle-click, tap and drag, two-finger
  scrolling, and no taps while typing, also on the login screen.
- **Void: sound on every start.** A sound card whose firmware loads late
  (Intel SOF laptops) appeared while runit handed udevd over and stayed
  root-only, so PipeWire offered only "Dummy Output". The new runit service
  `nirux-udev-replay` replays those device events once at start.
- Manual chapters 1 and 13.

## 0.12.258 (2026-11-11)

- **A new default wallpaper.** The Noir picture is now a misty Swedish lake
  (photo by Nicklas Rudolfsson, 2025), 4K and 8K. It replaces the old one on
  update unless you changed the file yourself.
- **NIRUX Signature (NIRUWM 0.24.1).** Every built-in theme can show the same
  photograph toned in its own colours instead of its own artwork:
  `nirux wallpapers style signature` (downloads the 47 MiB pack the first
  time), `Alt+S` in NIRU Theme Selector 0.3.0 or `S` in NIRU Wallpaper 0.3.0.
  Art stays the default; the login screen follows the chosen style.
- Manual chapter 8 and docs/WALLPAPERS.md: Art or Signature.

## 0.12.257 (2026-11-11)

- **Void: elogind no longer restarts every second.** At boot the login
  screen asked for logind before runit had started elogind, D-Bus started a
  copy of its own, and the runit service failed in a loop for as long as the
  machine ran. NIRUX now installs a D-Bus activation file that asks runit to
  start its supervised elogind instead. It takes effect at the next start.

## 0.12.256 (2026-11-11)

- **`nirux checkup` and the Wi-Fi helper no longer ask for a password on
  Void.** sudo uses the last matching rule, and Void's wheel rule sorted
  after the NIRUX rules. The rules are now `zz-nirux-checkup` and
  `zz-nirux-wifi` in `/etc/sudoers.d`, which sort last (sudo and sudo-rs).

## 0.12.255 (2026-11-11)

- **A weekly checkup on every computer (`nirux checkup`).** Monday 07:00,
  or at start when it was missed: disks and the EFI partition, SMART and
  NVMe health, failed services, reboot needed, waiting and security updates,
  NIRUX behind, snapshot age, OOM kills, time sync, Tailscale, firewall and
  battery health. It also cleans the package cache, unused packages and old
  kernels, the journal, coredumps, old temporary files and thumbnails. The
  last three reports are kept, and with a webhook each computer posts its
  report to Discord. Root-owned helper, systemd timer or runit service.
- `smartmontools` (and `pacman-contrib` on Arch) are now installed with NIRUX.
- Manual chapter 11: Weekly checkup.

## 0.12.254 (2026-11-10)

- **NIRUFETCH 0.3.0: a distribution mark in the theme's colours.** A small
  Debian, Arch, Void, Ubuntu or Fedora mark (Tux for others) beside the
  summary, a strip of the terminal colours, and the machine model (`Host`).
  `--full` adds the init system and names displays as xrandr does.
  `~/.config/nirufetch/config.toml` turns the mark off, picks the NIRUX rune
  or the distribution's colours, hides the strip, and chooses the rows.
- Manual chapter 12 and the configuration reference cover the new settings.

## 0.12.253 (2026-11-10)

- **A new volume and brightness OSD (NIRUNOTIFY 0.5.0).** An icon, the name,
  the value in large type and a level bar in the theme accent that glides to
  the new level. A held key keeps the same box, `Muted` shows the last level
  greyed out, and pressing against 0 % or 100 % lights the bar briefly.
- **Notifications and the OSD appear on the focused screen.** Before, the
  screen was chosen once when the session started, so with several screens
  they could land on the wrong screen or across two. They now follow the
  NIRUWM focused screen, keep clear of that screen's bar only, and move at
  once on hotplug or docking. `monitor = "pointer"`, `"primary"` or an output
  name in `nirunotify/config.toml` choose differently.
- Manual chapter 10: the OSD and screen choice.

## 0.12.252 (2026-11-10)

- **Closing the lid while docked locks (NIRUWM 0.23.3).** With external
  screens the laptop stays awake as before, but the screen now locks.
  `[idle] lock_on_lid_close = false` turns it off. Undocked, the lid locks and
  suspends as before.

## 0.12.251 (2026-11-10)

- **An update waiting for the unlock is not lost (NIRUWM 0.23.2).** When the
  screen was locked again within seconds of an unlock, the in-place restart
  gave up until the next login; it now waits for the next unlock.
- The sound rate limit no longer depends on a printf in a command
  substitution (a held volume key could tick twice).

## 0.12.250 (2026-11-10)

- **Locking works while the screensaver is up (NIRUWM 0.23.1).** A manual
  lock, `Super+Shift+Escape` or the lock before a lid-close suspend failed
  while NIRUSCREENSAVER held the pointer; the screensaver is now closed first.
- **The display no longer goes dark before the lock.** The X server's own
  10-minute blank and DPMS timers are kept at zero, so the idle ladder
  (screensaver, lock, display off) runs as configured.
- Manual chapter 6: these fixes, lid behaviour when docked, and how to make
  the idle lock come sooner.

## 0.12.249 (2026-11-10)

- **Updates without logging out (NIRUWM 0.23.0).** `nirux update` inside a
  session now runs `niructl restart-wm`: the window manager, bars and changed
  helpers restart in place with every window, workspace, layout and scratchpad
  kept. A locked screen stays locked; the restart waits for the unlock. A
  session on NIRUWM older than 0.23.0 needs one last login.
- **`lock_after_screensaver = 0` locks.** It locks at `screensaver_timeout`
  instead of only showing the screensaver.
- **Calendar reminders (NIRUBAR 0.23.0).** A notification before timed events,
  10 minutes by default; `remind_minutes` in `calendars.toml` (0 = off).
- **NIRUNOTE 0.7.1.** Full CommonMark and GitHub Markdown in the preview
  (tables, footnotes, alerts, highlighted code), `--read-only`, `--heading`,
  find in the preview, back after links, faster on big files. `nirux manual`
  opens read-only at the chosen heading.
- **Fleet health.** `nirux fleet` has a HEALTH column: disk, failed units,
  stale sessions and lock readiness (also in `--json`).
- **Multichannel inputs (NIRUCLIP 0.7.0, NIRULAUNCHER 0.11.0).** Record one
  input or a pair of an interface such as the UMC1820 with `--mic-channels`;
  the launcher's Capture view shows a Mic inputs row only when such an
  interface is present.

## 0.12.248 (2026-11-09)

- **Panels you read stay open (NIRUBAR 0.22.1, NIRUWM 0.22.4).** The calendar,
  weather, tasks, pulse and notifications panels stay until you close them
  (click or Escape); quick-glance panels still close after
  `popup_timeout_seconds`. Per-panel timeouts in `[popup_timeout]` of
  `~/.config/nirubar/config.toml`.
- **Calendar changes apply by themselves.** `calendars.toml` is re-read when
  it changes and on `niructl reload`; new calendars are fetched at once.
- The manual (chapter 4) describes calendar events and panel timeouts.

## 0.12.247 (2026-11-09)

- **NIRUCLIP 0.6.1: the HP laptop camera no longer switches off after a
  second.** NIRUCLIP turned the camera's dynamic exposure framerate off for a
  steady 30 fps; the HP 5MP camera answers that with its privacy image. The
  setting is now opt-in (`camera_steady_framerate = true`).

## 0.12.246 (2026-11-09)

- **The NIRUX manual.** A thorough English manual ships with every release
  and matches the installed version: `nirux manual [TOPIC]`, Super+Shift+F1 or
  the launcher's Manual view (NIRU Launcher 0.10.0, NIRUWM 0.22.3). Key
  bindings, niructl commands and the configuration reference are generated
  and checked before each release.
- **Calendar events in the clock popup (NIRUBAR 0.21.0).** Read-only Google
  Calendar (or any iCal) feeds from `~/.config/nirubar/calendars.toml` (mode
  600): dots on days with events, the next days listed, a click opens the
  calendar on that date. See the manual, chapter 4.
- **NIRUCLIP 0.6.0:** `--mic SOURCE` and `--list-mics` record from a chosen
  microphone without changing the system default; `mic = "..."` per profile.

- **The NIRUX manual.** An English manual in `docs/manual/` (16 chapters:
  getting started, windows and layouts, workspaces and scratchpads, the bar,
  the launcher, lock and screensaver, capture, themes, displays, sound and
  notifications, updates, extras, troubleshooting, and generated configuration,
  key binding and command references). It ships with every release as
  `nirux-manual.tar.xz` and is installed read-only into the program generation
  (`~/.local/share/nirux/current/manual`), so it matches the installed
  programs, works offline and follows a rollback.
- **`nirux manual [TOPIC]`** opens it: the index, or a chapter or heading by
  number, name, heading text, `CHAPTER#ANCHOR` or a Swedish word (`lås`,
  `skärmdump`, `studioläge`). It uses NIRUNOTE when installed, else `xdg-open`,
  else `less` at the heading. `--list` lists the chapters, `--path` prints the
  directory, `--where TOPIC` prints the file and line. `nirux status` names the
  installed manual.
- **Generated sections stay current.** `tools/manual-gen.sh` regenerates the
  key bindings (`niructl keys --markdown` for a fresh NIRUX configuration), the
  niructl command list and the configuration reference from vendored inputs in
  `tools/manual-inputs/`; `--refresh` fetches them for the versions pinned in
  `manifest`. `tests/manual.sh` (CI and the release workflow) fails on a stale
  section or input, a `nirux` command without an entry, a broken link or
  anchor, or a long dash.

## 0.12.245 (2026-11-09)

- **The lock screen plays SID music only when you lock it yourself
  (NIRULOCK 0.25.0, NIRUWM 0.22.1, NIRU Launcher 0.9.0).** Super+Escape, the
  launcher, Quick Settings and `niructl lock` typed in a terminal are manual
  locks; idle locks, suspend, lid and scripts (`niructl lock --silent`) lock
  silently. Esc still returns to the quotes. `[pause_music] on = [...]`
  changes which locks play.
- **Super+Ctrl+O** copies the text in a screen region (`nirushot ocr`).

- **Text from the screen (NIRUSHOT 0.7.0).** `nirushot ocr` reads the text in
  a selected region (Swedish and English) and copies it. tesseract with Swedish
  and English data is now installed with NIRUX on Debian, Arch and Void.

- **GitLab mirror as a fallback source.** When GitHub still fails after its
  retries, a NIRUX release asset (and the latest-release lookup) comes from the
  public backup mirror on GitLab.com (`gitlab.com/rudolfsson/<repo>`, generic
  packages at the same repo/version/file). SHA256SUMS still has to match.
  `NIRUX_MIRROR=none` turns it off.

- **Configuration snapshots: `nirux snapshot` and `nirux restore`.** Every
  `nirux update` first saves the suite configuration to
  `~/.local/state/nirux/snapshots/<time>-<from>-to-<to>.tar.gz` with a
  manifest (file list, sizes, SHA-256). A newer target installer takes it
  when the running installer predates snapshots. `nirux extras update` (when
  it installs something) and `nirux reset-config` take one too. Included: the
  suite's and the extras' config directories, picom/kitty/fish files NIRUX
  writes, registered keys and launcher favourites. Left out: nirushare (upload
  token), token/password-like files (reported), files over 16 MiB, caches,
  state and music. `[snapshots] keep = 3` and `strict = false` in
  `~/.config/nirux/snapshots.toml`; a failed snapshot warns and the update
  goes on unless strict. `nirux snapshot [--note TEXT]`, `nirux snapshot list`,
  `nirux restore [ID|latest] [--dry-run] [--yes]`: a file list with line
  counts, y/N, a safety snapshot first, and what to reload afterwards.
  `nirux rollback` now points to restore for configuration.
- **`nirux sync`: share settings between your NIRUX machines.** Over the
  `nirux fleet` SSH access: `sync status [HOST...]` (same, changed, only here,
  only there and excluded per item, by content hash), `sync push HOST...|--all
  [ITEM...]` and `sync pull HOST [ITEM...]` with a preview, y/N (`--yes`,
  `--dry-run`) and a snapshot on the receiving machine first (a backup tarball
  on an older NIRUX). Items: quotes, keys.d, theme, lock, launcher, sounds and
  sid; `[sync] items`/`exclude` in `~/.config/nirux/sync.toml`. NIRUWM's
  `config.toml` is never copied whole (monitors and displays are per machine);
  only its `theme` key travels. Display profiles, secrets, state and caches
  are never synced, and nothing is deleted on the receiver. rsync when both
  ends have it, else tar over SSH; no new dependencies. From a machine
  without NIRUX, `sync status HOST1 HOST2` compares the hosts with each other.
- New tests `tests/snapshot.sh` and `tests/sync.sh` (fake ssh, remote homes
  as local directories) run in CI and are shellchecked.

## 0.12.244 (2026-11-09)

- **Studio mode (NIRUWM 0.20.0, NIRUBAR 0.20.0, NIRU Launcher 0.8.0).**
  `niructl studio on|off|toggle`, a Quick Settings row, the `studio_toggle`
  action and the phrases "studio mode"/"studioläge": pauses idle locking for
  the session, turns on Do Not Disturb, stops the compositor and sets the
  performance power profile; off restores exactly what it changed. The bar
  shows it. Optional `[studio]` settings, including auto-enable for REAPER
  (off by default).
- **NIRU Launcher 0.8.0:** a window swallowing toggle in Quick Settings and
  NIRU Actions; no "/ for files" hint when file search is off; optional
  `[files] locate_db`, and real plocate verified.
- **NIRUCLIP 0.5.1: the camera recovers.** A camera that is unplugged or
  stalls during a recording is reattached when it returns (the screen keeps
  recording meanwhile); the camera check always runs before a recording, also
  with a short countdown; the HP "camera off" placeholder makes NIRUCLIP reopen
  the camera in another mode.

- **`nirux fleet`: see and update all your NIRUX machines.** `nirux fleet`
  (or `fleet status`, `--json`) lists the Linux Tailscale peers that have
  NIRUX, asked in parallel with a short timeout: online/offline, version,
  behind the latest release, relogin needed (running NIRUWM/NIRUBAR not the
  active generation's binary), locked, distribution, uptime and last update.
  Offline machines seen before are listed with their last version; machines
  without SSH key access show *no access*. `nirux fleet update HOST...|--all|--behind`
  runs `nirux update` (and `nirux extras update` when extras are selected)
  host by host over `ssh -t`, so sudo asks in your terminal, and never logs
  anyone out. `nirux fleet setup` is a one-time, confirmed helper that creates
  an ed25519 key if needed, runs `ssh-copy-id` and verifies key login; it
  changes no Tailscale, sshd or PAM settings. Hosts can be fixed with
  `[fleet] hosts`/`exclude` in `~/.config/nirux/fleet.toml`. Remote commands
  are `sh -s` with the script on standard input, so a fish login shell works.
  New test `tests/fleet.sh`.

## 0.12.243 (2026-11-09)

- **`nirux update` survives GitHub 504s.** GitHub caches a failed response
  per URL, so retrying the same download failed the same way for minutes and
  updates stopped with a 504. Every attempt now asks with its own query (same
  asset, same checksum), up to eight attempts with a short backoff
  (`NIRUX_FETCH_ATTEMPTS` changes the count). A failed download leaves no
  partial file. New test `tests/fetch-retry.sh`.

## 0.12.242 (2026-11-09)

- **NIRUWM 0.19.1: tiles stay below floating windows.** A tiled window that
  took the focus (the pointer crossing into it, a click, a new window) went to
  the very top, so a NIRUSHOT review window or an Open/Save dialog that
  overlapped two tiles ended up half under one of them. A focused tile now
  stays below every floating window; only its own dialogs go on top.
- **Super+O** opens the NIRU Launcher file search.

## 0.12.241 (2026-11-09)

- **NIRUWM 0.19.0: urgent windows and window swallowing.**
  - A window that asks for attention (the urgency hint or
    `_NET_WM_STATE_DEMANDS_ATTENTION`) gets the theme's attention colour on its
    border and its workspace cell in NIRUBAR. `Super+Shift+U` jumps to the most
    recent one, switching screen, workspace or scratchpad as needed;
    `niructl urgent` lists them.
  - A graphical program started from a terminal takes the terminal's place, and
    the terminal comes back when the program closes. On by default for common
    terminals; `[swallow]` in `config.toml` changes it and
    `niructl swallow on|off|toggle` switches it for the session. Existing
    configuration files need no changes.
- **NIRUBAR 0.19.0** paints urgent workspace cells and marks an urgent
  scratchpad. NIRUWM 0.19.0 bundles it.
- **NIRU Launcher 0.6.0: file search.** Type `/` and a query in the launcher,
  or choose *Find files* in NIRU Actions. Searches the home folder (hidden
  folders, caches and build folders skipped) with recent files first; Enter
  opens, Ctrl+Enter opens the folder, Shift+Enter copies the path.

## 0.12.240 (2026-11-08)

- Supersedes 0.12.239, which was tagged but not published: NIRUWM bundles
  NIRUBAR, so the new NIRUBAR needs NIRUWM 0.18.3 (bundles NIRUBAR 0.18.91;
  no window manager changes).
- **NIRUCLIP 0.4.0: the camera works properly.** It used to record whatever
  mode the camera driver last used, YUYV 640x480 on most webcams (camera-only
  clips were 640x480 at about 40 kb/s with many repeated frames). It now asks
  for MJPEG 1280x720 for the overlay and 1920x1080 for camera-only, skips
  infrared and metadata nodes, and keeps camera, screen and microphone on one
  clock, so the overlay face no longer lags the voice by about 0.3 s.
  A camera that shows its privacy image (such as HP's crossed-out camera),
  freezes, stops delivering frames or is in use by another program is
  detected during the countdown and while recording, and reported in a
  notification, `niruclip --status`, NIRUBAR and NIRU Launcher. The overlay
  is sized from the video height with the camera's aspect, rounded (or
  circle/rect) with a thin theme-coloured border, and can be mirrored. New:
  `--check-camera`, `--preview`, `--export mp4|gif` and `--share`.
- **NIRU Launcher 0.5.1:** the capture view (`--clip`) has Check camera,
  Camera preview, Last recording to MP4/GIF and Share last recording, and
  shows a camera problem while recording.
- **NIRUBAR 0.18.91:** the recording timer shows `· cam off` or `· cam !`
  when NIRUCLIP reports a camera problem.

## 0.12.238 (2026-11-08)

- **NIRULOCK 0.23.1 and NIRUSCREENSAVER 0.14.1:** includes everything listed
  for 0.12.237, which was tagged but never published because GitHub's
  release downloads failed (504) during its release check. Also, Esc during
  the pause music now brings the quote back within about a second. Before,
  a flat spectrum stayed for about six seconds while the audio detector's
  silence window ran out. Other music that is really playing keeps the
  spectrum.

## 0.12.237 (2026-11-08)

- **NIRULOCK 0.23.0 and NIRUSCREENSAVER 0.14.0:** a cleaner, properly centred
  lock and idle screen, with the same elements, colours and fonts. Every
  line is centred by its glyph ink; before, the clock sat 5–8 px right of
  centre and "password:" 3 px left. The `cava` layout is one evenly spaced
  column at the optical centre of the prompt output. Rows for a failure or
  PAM message, Caps Lock and the pause-music line are reserved, so the entry
  never moves, and typing no longer slides it. Long PAM messages wrap to two
  lines, the music line is cut to the panel, quotes wrap evenly, and the
  spectrum lines up with its bars. CAVA pacing is unchanged.

## 0.12.236 (2026-11-08)

- **NIRULOCK 0.22.2:** pause music was silent on sessions started from a text
  console (void), although the lock showed the tune: sidplayfp's own
  `/dev/tty` keyboard handling got it stopped by SIGTTOU as a background
  process group. The player now runs in its own session without a terminal.

## 0.12.235 (2026-11-08)

- **NIRULOCK 0.22.1 and NIRUSCREENSAVER 0.13.1:** the CAVA spectrum is smooth
  now, like NIRUAMP's. It was repainted on a 30 fps timer of its own that
  drifted against CAVA's clock, so a frame was shown twice and another skipped
  every second or so (in bursts lasting several seconds) and each frame was up
  to 34 ms late. Each CAVA frame is now painted the moment it arrives: no
  repeated or skipped frames and 0.1 ms from arrival to paint. Silence pause,
  display-off stop and pause music are unchanged.

## 0.12.234 (2026-11-08)

- **NIRUWM 0.18.1:** on Swedish, German and other layouts where `/` is
  Shift+7, the new Super+/ cheat-sheet key took over Super+7, which opened the
  cheat sheet instead of workspace 7. Now the binding for what a key types
  without Shift wins, so Super+7 is workspace 7 again, and **Super+F1** opens
  the cheat sheet on every layout. The dropped key is named in the session
  log.
- `config.example.toml` and the README list Super+F1.

## 0.12.233 (2026-11-08)

New keys, a color picker and pause music on the lock screen.

- **NIRUWM 0.18.0:** `niructl keys --json` is the live source for a
  keybinding cheat sheet; `[[keys]]` takes an optional `description`; programs
  register their own keys in `~/.local/share/niru/keys.d/<app>.toml`.
  New default keys:
  - `Super+/` keybinding cheat sheet;
  - `Super+.` emoji and symbols;
  - `Super+Ctrl+C` color picker.
  - **Moved:** "focus the next screen" is now `Super+Alt+.` (it was `Super+.`),
    with `Super+Alt+,` as its pair. `Super+,` still focuses the previous
    screen. Add one `[[keys]]` entry to get the old key back.
  - Bundles NIRUBAR 0.18.90 (unchanged).
- **NIRULAUNCHER 0.5.0:** the cheat sheet (`--keys`: grouped, search by words
  or key, Enter runs, Ctrl+R tells what a combo does, clashes flagged), the
  emoji and symbol picker (`--emoji`, `:name` in the launcher; recents, skin
  tones, Enter pastes and restores the clipboard, Shift+Enter copies) and a
  Colors view (`--colors`) of the last ten picked colors.
- **NIRUSHOT 0.6.0:** `nirushot pick`, a freeze-frame color picker with a
  loupe; arrows move 1 px (Shift: 10 px), Tab cycles hex/rgb/hsl, Esc cancels.
- **NIRULOCK 0.22.0:** optional `[pause_music]` (off by default): SID tunes
  from `~/Music/SID` through `sidplayfp` while locked and nothing else plays;
  Esc stops it, and it always stops before suspend.
- **NIRUDICTATE 0.2.1** (extra): registers its shortcuts in the cheat sheet.
- **New dependency `sidplayfp`:** Debian and Void install the distribution
  package. On Arch it is AUR only: NIRUX uses paru or yay when installed, or
  builds it with `makepkg` (perl and the autotools included). A failed build
  only warns and is not retried by every update.
- `config.example.toml` lists the new keys and the moved screen keys.
