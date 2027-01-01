# ── USB studio interfaces: the pro-audio profile (nirux audio) ──────────────
# WirePlumber's default (ACP) profiles split a multichannel USB interface into
# separate "analog surround" capture and playback devices; a DAW then runs
# them as two devices and gets xruns at small buffers (seen with a Focusrite
# Scarlett 4i4 at 128 and 256 frames). The pro-audio profile keeps every
# channel of the interface on one device. NIRUX writes one WirePlumber rule
# of its own in the user's configuration that puts the known studio
# interfaces below in pro-audio and never suspends their nodes (so the first
# note is not lost while the interface wakes). Any other card (laptop
# speakers, HDMI, webcams, USB microphones) is left alone.
#
# The same file lets the playback side of every USB audio interface drive
# the graph's clock (0.15.92). WirePlumber gives capture nodes the higher
# priority.driver (2009 against 1009, 2500 against 1500 in pro-audio), so a
# USB interface's input clocked PipeWire; at 128 frames that gave xruns a
# playback-driven graph does not (othala, a Scarlett 4i4: 20 to 30 a minute
# against about one). The rule raises USB playback nodes to 3000. Where the
# card's capture endpoint sends finer packets than its playback one
# (/proc/asound/cardN/stream0, "Data packet interval"), capture keeps
# driving: the endpoint with the shortest interval drives, playback on a tie.
# A WirePlumber file of the user's own that sets priority.driver wins: the
# driver part is left out then.
#
# The file is NIRUX's own (40-nirux-studio-interfaces.conf, or the Lua file
# 51-nirux-studio-interfaces.lua for WirePlumber 0.4); the user's files are
# never touched. A family the user already has a rule of their own for (any
# other WirePlumber file that names it) is left out, so a hand-made rule
# always wins. The latency settings stay with reaper-suite (PipeWire's
# quantum) and NIRUDAW; this rule only chooses the profile.
#
# WirePlumber reads it when it starts: NIRUX never restarts it (that would
# stop the sound that plays). Update, `nirux audio` and `nirux doctor` say
# when a restart or a new login is needed. On by default;
# `nirux audio studio-interfaces off` removes the file and remembers it.
STUDIO_IF_POLICY=$STATE/studio-interfaces
STUDIO_IF_CONF=40-nirux-studio-interfaces.conf
STUDIO_IF_LUA=51-nirux-studio-interfaces.lua
# priority.driver for USB playback nodes (WirePlumber: capture 2009, pro-audio
# capture 2500), and for a capture node whose packets are finer.
STUDIO_IF_PLAYBACK_DRIVER=3000
STUDIO_IF_CAPTURE_DRIVER=3100
studio_if_wp_dir() { say "${XDG_CONFIG_HOME:-$HOME/.config}/wireplumber"; }
studio_if_conf_path() { say "$(studio_if_wp_dir)/wireplumber.conf.d/$STUDIO_IF_CONF"; }
studio_if_lua_path() { say "$(studio_if_wp_dir)/main.lua.d/$STUDIO_IF_LUA"; }
# The interface families: a label, then the starts of the ALSA card names
# (after "usb-", as udev names the vendor and model) that belong to it.
studio_if_families() {
  cat <<'FAMILIES'
Focusrite Scarlett|Focusrite_Scarlett
Focusrite Clarett USB|Focusrite_Clarett
Behringer UMC|BEHRINGER_UMC Behringer_UMC
MOTU M2, M4, UltraLite|MOTU_M2 MOTU_M4 MOTU_UltraLite
RME Babyface, Fireface UC and UCX|RME_Babyface RME_Fireface_UC
PreSonus Studio, AudioBox|PreSonus_Studio PreSonus_AudioBox
Audient iD, EVO|Audient_iD audient_iD Audient_EVO audient_EVO
SSL 2, SSL 2+|Solid_State_Logic_SSL
Arturia AudioFuse, MiniFuse|ARTURIA_AudioFuse Arturia_AudioFuse ARTURIA_MiniFuse Arturia_MiniFuse
Steinberg UR|Yamaha_Corporation_Steinberg_UR Steinberg_UR
Universal Audio Volt|Universal_Audio_Volt
Native Instruments Komplete Audio|Native_Instruments_Komplete_Audio
Zoom UAC, L-series|ZOOM_Corporation_UAC ZOOM_Corporation_L
FAMILIES
}
studio_if_policy() {
  case "$(sed -n '1p' "$STUDIO_IF_POLICY" 2>/dev/null)" in off) say off ;; *) say on ;; esac
}
# major.minor of the installed WirePlumber; empty when it is not installed.
# NIRUX_WIREPLUMBER_VERSION (a version, or none) is for tests.
studio_if_wp_version() {
  case "${NIRUX_WIREPLUMBER_VERSION:-}" in
    none) return 0 ;;
    ?*) say "$NIRUX_WIREPLUMBER_VERSION"; return 0 ;;
  esac
  command -v wireplumber >/dev/null 2>&1 || return 0
  wv=$(wireplumber --version 2>/dev/null | sed -n 's/.*libwireplumber \([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | tail -n 1)
  say "${wv:-0.5}"
}
# Files other than NIRUX's own that hold WirePlumber rules.
studio_if_user_files() {
  su_dir=$(studio_if_wp_dir)
  for su_file in "$su_dir"/wireplumber.conf.d/*.conf "$su_dir"/main.lua.d/*.lua \
      "${NIRUX_SYSTEM_ROOT:-}"/etc/wireplumber/wireplumber.conf.d/*.conf \
      "${NIRUX_SYSTEM_ROOT:-}"/etc/wireplumber/main.lua.d/*.lua; do
    [ -f "$su_file" ] || continue
    case "${su_file##*/}" in "$STUDIO_IF_CONF"|"$STUDIO_IF_LUA") continue ;; esac
    say "$su_file"
  done
}
# LABEL|FILE for every family a rule of the user's own already names.
studio_if_user_ruled() {
  sr_files=$(studio_if_user_files)
  [ -n "$sr_files" ] || return 0
  studio_if_families | while IFS='|' read -r sr_label sr_prefixes; do
    for sr_prefix in $sr_prefixes; do
      sr_hit=$(printf '%s\n' "$sr_files" | while IFS= read -r sr_file; do
        if grep -qiF "$sr_prefix" "$sr_file" 2>/dev/null; then say "$sr_file"; break; fi
      done)
      [ -z "$sr_hit" ] || { say "$sr_label|$sr_hit"; break; }
    done
  done
}
# The prefixes NIRUX's rule covers: every family without a rule of the user's.
studio_if_prefixes() {
  sp_skip=$(studio_if_user_ruled | cut -d '|' -f 1)
  studio_if_families | while IFS='|' read -r sp_label sp_prefixes; do
    printf '%s\n' "$sp_skip" | grep -qxF "$sp_label" && continue
    for sp_prefix in $sp_prefixes; do say "$sp_prefix"; done
  done
}
studio_if_labels() {
  sl_skip=$(studio_if_user_ruled | cut -d '|' -f 1)
  studio_if_families | while IFS='|' read -r sl_label _; do
    printf '%s\n' "$sl_skip" | grep -qxF "$sl_label" || say "$sl_label"
  done
}
# The packet interval (us) of the PLAYBACK or CAPTURE endpoint in a USB
# card's stream file ("Data packet interval: 125 us"); empty when none.
studio_if_interval() { # FILE Playback|Capture
  awk -v want="$2:" '
    $1 == "Playback:" || $1 == "Capture:" { on = ($1 == want) }
    on && /Data packet interval:/ { print $4; exit }' "$1" 2>/dev/null
}
# The udev ID_ID of ALSA card N ("usb-Focusrite_Scarlett_4i4_USB_D8...-00"):
# WirePlumber names the card's nodes after it (alsa_input.ID.pro-input-0).
studio_if_card_id() { # N
  command -v udevadm >/dev/null 2>&1 || return 0
  udevadm info -q property -p "/class/sound/card$1" 2>/dev/null | sed -n 's/^ID_ID=//p' | head -n 1
}
# USB cards with both directions: "N|ID|playback us|capture us".
studio_if_usb_streams() {
  for su_card in "$(audio_proc)"/asound/card[0-9]*; do
    [ -f "$su_card/usbid" ] || continue
    su_n=${su_card##*/card}
    su_play=; su_cap=
    for su_stream in "$su_card"/stream[0-9]*; do
      [ -f "$su_stream" ] || continue
      [ -n "$su_play" ] || su_play=$(studio_if_interval "$su_stream" Playback)
      [ -n "$su_cap" ] || su_cap=$(studio_if_interval "$su_stream" Capture)
    done
    [ -n "$su_play" ] && [ -n "$su_cap" ] || continue
    say "$su_n|$(studio_if_card_id "$su_n")|$su_play|$su_cap"
  done
}
# The IDs of the USB cards whose capture endpoint has the shorter packet
# interval: their capture side keeps driving.
studio_if_capture_drives() {
  studio_if_usb_streams | while IFS='|' read -r _ sd_id sd_play sd_cap; do
    [ -n "$sd_id" ] || continue
    case "$sd_play$sd_cap" in *[!0-9]*) continue ;; esac
    [ "$sd_cap" -lt "$sd_play" ] && say "$sd_id"
  done
}
# A card ID as a regular expression that matches it (anything but letters,
# digits, "_" and "-" may be any character).
studio_if_id_re() { printf '%s' "$1" | sed 's/[^A-Za-z0-9_-]/./g'; }
# The first WirePlumber file of the user's own that sets priority.driver.
studio_if_user_driver() {
  studio_if_user_files | while IFS= read -r sd_file; do
    if grep -q 'priority\.driver' "$sd_file" 2>/dev/null; then say "$sd_file"; break; fi
  done
}
# Whether NIRUX's rule sets the driver (no rule of the user's own does).
studio_if_driver_on() { [ -z "$(studio_if_user_driver)" ]; }
# WirePlumber 0.5: SPA-JSON, "~" is a regular expression.
studio_if_conf() {
  sc_prefixes=$(studio_if_prefixes)
  sc_driver=no
  studio_if_driver_on && sc_driver=yes
  [ -n "$sc_prefixes" ] || [ "$sc_driver" = yes ] || return 1
  say "# NIRUX owner: $PREFIX"
  say '# Written by nirux; replaced on update. nirux audio studio-interfaces off'
  say '# removes it. Known USB studio interfaces use the pro-audio profile (all'
  say '# channels on one device) and their nodes never suspend. A family named in'
  say '# a WirePlumber file of your own is left out here, so your rule wins.'
  studio_if_labels | sed 's/^/#   /'
  if [ "$sc_driver" = yes ]; then
    say '# The playback side of every USB audio interface drives the clock, unless'
    say '# its capture endpoint has the finer packets (/proc/asound/card*/stream0).'
    say '# A file of your own that sets priority.driver leaves this part out.'
  fi
  say 'monitor.alsa.rules = ['
  if [ -n "$sc_prefixes" ]; then
    say '  {'
    say '    matches = ['
    for sc_p in $sc_prefixes; do say "      { device.name = \"~alsa_card.usb-$sc_p.*\" }"; done
    say '    ]'
    say '    actions = { update-props = { device.profile = "pro-audio" } }'
    say '  }'
    say '  {'
    say '    matches = ['
    for sc_p in $sc_prefixes; do
      say "      { node.name = \"~alsa_input.usb-$sc_p.*\" }"
      say "      { node.name = \"~alsa_output.usb-$sc_p.*\" }"
    done
    say '    ]'
    say '    actions = { update-props = { session.suspend-timeout-seconds = 0 } }'
    say '  }'
  fi
  if [ "$sc_driver" = yes ]; then
    say '  {'
    say '    matches = [ { node.name = "~alsa_output.usb-.*" } ]'
    say "    actions = { update-props = { priority.driver = $STUDIO_IF_PLAYBACK_DRIVER } }"
    say '  }'
    sc_caps=$(studio_if_capture_drives)
    if [ -n "$sc_caps" ]; then
      say '  {'
      say '    matches = ['
      for sc_id in $sc_caps; do say "      { node.name = \"~alsa_input.$(studio_if_id_re "$sc_id").*\" }"; done
      say '    ]'
      say "    actions = { update-props = { priority.driver = $STUDIO_IF_CAPTURE_DRIVER } }"
      say '  }'
    fi
  fi
  say ']'
}
# WirePlumber 0.4: Lua, "matches" is a glob. The file is named after
# 50-alsa-config.lua, which sets alsa_monitor.rules first.
studio_if_lua() {
  sc_prefixes=$(studio_if_prefixes)
  sc_driver=no
  studio_if_driver_on && sc_driver=yes
  [ -n "$sc_prefixes" ] || [ "$sc_driver" = yes ] || return 1
  say "-- NIRUX owner: $PREFIX"
  say '-- Written by nirux; replaced on update. nirux audio studio-interfaces off'
  say '-- removes it. Known USB studio interfaces use the pro-audio profile and'
  say '-- their nodes never suspend. A family named in a WirePlumber file of your'
  say '-- own is left out here, so your rule wins.'
  studio_if_labels | sed 's/^/--   /'
  if [ "$sc_driver" = yes ]; then
    say '-- The playback side of every USB audio interface drives the clock, unless'
    say '-- its capture endpoint has the finer packets (/proc/asound/card*/stream0).'
    say '-- A file of your own that sets priority.driver leaves this part out.'
  fi
  if [ -n "$sc_prefixes" ]; then
    say 'table.insert(alsa_monitor.rules, {'
    say '  matches = {'
    for sc_p in $sc_prefixes; do say "    { { \"device.name\", \"matches\", \"alsa_card.usb-$sc_p*\" } },"; done
    say '  },'
    say '  apply_properties = { ["device.profile"] = "pro-audio" },'
    say '})'
    say 'table.insert(alsa_monitor.rules, {'
    say '  matches = {'
    for sc_p in $sc_prefixes; do
      say "    { { \"node.name\", \"matches\", \"alsa_input.usb-$sc_p*\" } },"
      say "    { { \"node.name\", \"matches\", \"alsa_output.usb-$sc_p*\" } },"
    done
    say '  },'
    say '  apply_properties = { ["session.suspend-timeout-seconds"] = 0 },'
    say '})'
  fi
  if [ "$sc_driver" = yes ]; then
    say 'table.insert(alsa_monitor.rules, {'
    say '  matches = { { { "node.name", "matches", "alsa_output.usb-*" } } },'
    say "  apply_properties = { [\"priority.driver\"] = $STUDIO_IF_PLAYBACK_DRIVER },"
    say '})'
    sc_caps=$(studio_if_capture_drives)
    if [ -n "$sc_caps" ]; then
      say 'table.insert(alsa_monitor.rules, {'
      say '  matches = {'
      for sc_id in $sc_caps; do say "    { { \"node.name\", \"matches\", \"alsa_input.$sc_id*\" } },"; done
      say '  },'
      say "  apply_properties = { [\"priority.driver\"] = $STUDIO_IF_CAPTURE_DRIVER },"
      say '})'
    fi
  fi
}
studio_if_owned() {
  grep -qxF "# NIRUX owner: $PREFIX" "$1" 2>/dev/null || grep -qxF -- "-- NIRUX owner: $PREFIX" "$1" 2>/dev/null
}
# Remove NIRUX's file; prints "removed: PATH" when one was removed.
studio_if_drop() {
  if [ -f "$1" ] && studio_if_owned "$1"; then rm -f "$1" && say "removed: $1"; fi
  rmdir "${1%/*}" 2>/dev/null || :
}
# Write FILE from the generator; prints "written: PATH" when it changed. A file of
# the same name that NIRUX did not write is kept.
studio_if_write() { # FILE GENERATOR
  sw_tmp=$(mktemp "${TMPDIR:-/tmp}/.nirux-wp.XXXXXX") || return 1
  if ! "$2" > "$sw_tmp"; then
    rm -f "$sw_tmp"
    studio_if_drop "$1"
    return 0
  fi
  if [ -f "$1" ] && ! studio_if_owned "$1"; then
    rm -f "$sw_tmp"
    say "nirux: $1 is not NIRUX's; the studio interface rule was not written" >&2
    return 1
  fi
  if [ -f "$1" ] && same_file "$sw_tmp" "$1"; then rm -f "$sw_tmp"; return 0; fi
  mkdir -p "${1%/*}" && install -m 644 "$sw_tmp" "$1" || { rm -f "$sw_tmp"; return 1; }
  rm -f "$sw_tmp"
  say "written: $1"
}
# Bring the files in line with the policy and the WirePlumber version; prints
# the files that changed.
studio_if_sync() {
  ss_version=$(studio_if_wp_version)
  if [ "$(studio_if_policy)" = off ] || [ -z "$ss_version" ]; then
    studio_if_drop "$(studio_if_conf_path)"
    studio_if_drop "$(studio_if_lua_path)"
    return 0
  fi
  case "$ss_version" in
    0.[0-4]|0.[0-4].*)
      studio_if_drop "$(studio_if_conf_path)"
      studio_if_write "$(studio_if_lua_path)" studio_if_lua ;;
    *)
      studio_if_drop "$(studio_if_lua_path)"
      studio_if_write "$(studio_if_conf_path)" studio_if_conf ;;
  esac
}
studio_if_restart_hint() {
  if command -v systemctl >/dev/null 2>&1 && systemctl --user cat wireplumber.service >/dev/null 2>&1; then
    say '  WirePlumber reads it when it starts: log out and in, or, while no sound plays, run systemctl --user restart wireplumber'
  else
    say '  WirePlumber reads it when it starts: log out and in again'
  fi
}
# install and update: never fails the update, never restarts WirePlumber.
studio_if_apply() {
  sa_changed=$(studio_if_sync 2>/dev/null) || :
  [ -n "$sa_changed" ] || return 0
  if [ "$(studio_if_policy)" = on ] && { [ -f "$(studio_if_conf_path)" ] || [ -f "$(studio_if_lua_path)" ]; }; then
    say 'Studio interfaces: USB audio interfaces such as Focusrite, MOTU and Behringer UMC use the pro-audio profile, and the playback side of a USB interface drives the audio clock (nirux audio studio-interfaces status).'
  else
    say 'Studio interfaces: the NIRUX WirePlumber rule was removed.'
  fi
  studio_if_restart_hint
}
# Seconds since WirePlumber started for this user; empty when it does not run.
studio_if_wp_age() {
  sa_pid=$(pgrep -u "$(id -u)" -x wireplumber 2>/dev/null | head -n 1)
  [ -n "$sa_pid" ] || return 0
  ps -o etimes= -p "$sa_pid" 2>/dev/null | tr -d ' '
}
# True when NIRUX's file is newer than the running WirePlumber.
studio_if_restart_needed() {
  for sn_file in "$(studio_if_conf_path)" "$(studio_if_lua_path)"; do
    [ -f "$sn_file" ] || continue
    sn_age=$(studio_if_wp_age)
    case "$sn_age" in ''|*[!0-9]*) return 1 ;; esac
    sn_mtime=$(stat -c %Y "$sn_file" 2>/dev/null) || return 1
    [ "$sn_mtime" -gt $(( $(date +%s) - sn_age )) ] && return 0
  done
  return 1
}
studio_if_status() {
  ss_version=$(studio_if_wp_version)
  say "studio interfaces: $(studio_if_policy)"
  if [ -z "$ss_version" ]; then say 'WirePlumber: not installed; nothing is written'; return 0; fi
  say "WirePlumber: $ss_version"
  for ss_file in "$(studio_if_conf_path)" "$(studio_if_lua_path)"; do
    [ -f "$ss_file" ] && studio_if_owned "$ss_file" && say "rule: $ss_file"
  done
  if [ "$(studio_if_policy)" = on ]; then
    say 'pro-audio profile, never suspended:'
    studio_if_labels | sed 's/^/  /'
  fi
  studio_if_user_ruled | while IFS='|' read -r su_label su_file; do
    say "left to your own rule: $su_label ($su_file)"
  done
  if [ "$(studio_if_policy)" = on ]; then
    ss_own=$(studio_if_user_driver)
    if [ -n "$ss_own" ]; then
      say "clock driver: left to your own rule ($ss_own)"
    else
      say 'clock driver: the playback side of USB audio interfaces'
      studio_if_capture_drives | while IFS= read -r ss_id; do
        say "  except $ss_id: its capture endpoint has the finer packets and drives"
      done
    fi
  fi
  if studio_if_restart_needed; then
    say 'WirePlumber started before the rule was written:'
    studio_if_restart_hint
  fi
}
studio_if_doctor() {
  [ -n "$(studio_if_wp_version)" ] || return 0
  if [ "$(studio_if_policy)" = off ]; then
    say 'studio interfaces: off (nirux audio studio-interfaces on)'
    return 0
  fi
  if [ -f "$(studio_if_conf_path)" ] || [ -f "$(studio_if_lua_path)" ]; then
    if studio_if_restart_needed; then
      say 'studio interfaces: the pro-audio rule is newer than the running WirePlumber'
      studio_if_restart_hint
    else
      say 'studio interfaces: USB studio interfaces use the pro-audio profile'
    fi
  elif [ -z "$(studio_if_prefixes)" ]; then
    say 'studio interfaces: every family has a rule of your own'
  else
    say 'studio interfaces: the NIRUX WirePlumber rule is missing; run nirux audio studio-interfaces on'
  fi
}
# uninstall
studio_if_remove() {
  studio_if_drop "$(studio_if_conf_path)" >/dev/null
  studio_if_drop "$(studio_if_lua_path)" >/dev/null
  rm -f "$STUDIO_IF_POLICY"
}
# `nirux audio studio-interfaces on|off|status`, `nirux audio check`
audio_command() {
  case "${1:-}" in
    check)
      case "${2:-}" in
        '') doctor_session_env; audio_rt_doctor ;;
        --fix) doctor_session_env; ac_rc=0; audio_rt_doctor || ac_rc=$?; say; audio_nic_fix || ac_rc=1; return "$ac_rc" ;;
        --fix-undo) audio_nic_fix_undo ;;
        *) die 'usage: nirux audio check [--fix|--fix-undo]' ;;
      esac ;;
    fix) shift; audio_fix "$@" ;;
    studio-interfaces)
      shift
      case "${1:-status}" in
        status) studio_if_status ;;
        on|off)
          mkdir -p "$STATE" || die "could not create $STATE"
          printf '%s\n' "$1" > "$STUDIO_IF_POLICY" || die 'could not save the studio interface choice'
          ac_changed=$(studio_if_sync) || die 'could not write the WirePlumber rule'
          if [ "$1" = on ] && [ -z "$(studio_if_wp_version)" ]; then
            say 'WirePlumber is not installed; the rule is written once it is (nirux update)'
          elif [ -n "$ac_changed" ]; then
            say "$ac_changed"
            studio_if_restart_hint
          else
            say "studio interfaces: $1 (nothing changed)"
          fi ;;
        *) die 'usage: nirux audio studio-interfaces on|off|status' ;;
      esac ;;
    ''|-h|--help|help)
      say 'usage: nirux audio studio-interfaces on|off|status'
      say '  USB studio interfaces (Focusrite, MOTU, RME, Behringer UMC and more) in'
      say "  WirePlumber's pro-audio profile, their nodes never suspended (on by default)"
      say 'usage: nirux audio check [--fix|--fix-undo]'
      say '  whether this computer records at a small buffer without dropouts: kernel,'
      say '  realtime limits, rtkit, power, CPU idle states, USB audio, PipeWire, the'
      say '  network beside the audio interface (read-only); --fix makes the built-in'
      say '  network port the default route when a USB adapter shares the audio'
      say "  interface's USB controller (NetworkManager), --fix-undo puts it back"
      say 'usage: nirux audio fix   (also: fixaudio)'
      say '  no sound anywhere: restarts PipeWire, pipewire-pulse and WirePlumber, puts'
      say "  studio mode's buffer back and checks that the default output runs again" ;;
    *) die "audio: unknown command $1 (studio-interfaces, check, fix)" ;;
  esac
}
