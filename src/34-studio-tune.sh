# Realtime audio for the computers that record. reaper-suite owns the
# persistent tuning (realtime group, limits, rtkit, the PipeWire profile,
# swappiness, USB audio kept awake, the CPU governor where no power profile
# daemon exists); NIRUWM's studio mode owns the session while a DAW is open.
# On a computer with REAPER, reaper-suite or NIRUX AUDIO, `nirux update` and
# `nirux extras update` run `reaper-suite --tune --yes` once per tuning
# version, with the password NIRUX already holds (through askpass, never in an
# argument or the environment). It never touches the bootloader (`--yes`
# without `--kernel`), and a tuning that fails is reported and tried again
# with the next update; it never fails the update. NIRUX_STUDIO_TUNE=0 turns
# it off.
STUDIO_TUNE_MARK=$STATE/studio-tuning
studio_tune_bin() {
  if [ -x "$HOME/.local/bin/reaper-suite" ]; then say "$HOME/.local/bin/reaper-suite"
  else command -v reaper-suite 2>/dev/null
  fi
}
# REAPER (package, Cockos' /opt install or reaper-suite's tarball) or NIRUX AUDIO.
studio_tune_daw_present() {
  command -v reaper >/dev/null 2>&1 && return 0
  for st_dir in "$HOME/.local/opt/reaper" /opt/REAPER; do
    [ -d "$st_dir" ] && return 0
  done
  extras_selected nirux-audio
}
# The tuning version an installed reaper-suite offers; empty when it is too
# old to have `--tune-status` (1.0.0) or its answer cannot be read.
studio_tune_version() {
  "$1" --tune-status --json 2>/dev/null |
    python3 -c 'import json, sys; print(int(json.load(sys.stdin)["tuning_version"]))' 2>/dev/null
}
studio_tune() {
  [ "${NIRUX_STUDIO_TUNE:-1}" != 0 ] || return 0
  st_bin=$(studio_tune_bin || :)
  if [ -z "$st_bin" ]; then
    if studio_tune_daw_present; then
      say 'REAPER tuning: reaper-suite is not installed; nirux extras install reaper-suite tunes this computer for realtime audio.'
    fi
    return 0
  fi
  command -v python3 >/dev/null 2>&1 || { say 'REAPER tuning: skipped (python3 is missing)'; return 0; }
  st_want=$(studio_tune_version "$st_bin" || :)
  if [ -z "$st_want" ]; then
    # reaper-suite 1.0.0 has no unattended tuning. Bring it to the pinned
    # release when NIRUX pins a newer one; a failure only leaves it as it is.
    st_pin=$(extras_row reaper-suite 2>/dev/null | awk '{print $3}')
    st_have=$(extras_installed_version reaper-suite 2>/dev/null || :)
    if [ -n "$st_pin" ] && [ "$st_have" != "$st_pin" ] && [ "${NIRUX_AUTO:-0}" != 1 ]; then
      say "REAPER tuning: updating reaper-suite ${st_have:-?} to $st_pin first."
      # shellcheck disable=SC2034 # read by sudo_secret_forget inside die
      if ! ( SUDO_SECRET_BORROWED=1; extras_install_one reaper-suite ); then
        say 'REAPER tuning: reaper-suite could not be updated; skipped this time.'
        return 0
      fi
      st_bin=$(studio_tune_bin || :)
      st_want=$(studio_tune_version "$st_bin" || :)
    fi
    if [ -z "$st_want" ]; then
      say "REAPER tuning: reaper-suite ${st_have:-} is too old for unattended tuning; run nirux extras install reaper-suite."
      return 0
    fi
  fi
  st_done=$(cat "$STUDIO_TUNE_MARK" 2>/dev/null || :)
  [ "$st_done" != "$st_want" ] || return 0
  if [ "${NIRUX_AUTO:-0}" = 1 ]; then
    # The nightly update holds no password; the next update in a terminal
    # (or NIRUSETTINGS' Studio page) applies it.
    say "REAPER tuning $st_want: waits for nirux update in a terminal."
    return 0
  fi
  say "REAPER tuning $st_want: realtime group, limits, rtkit, PipeWire profile, USB audio (reaper-suite --tune --yes; the bootloader is left alone)..."
  st_log=$(mktemp "${TMPDIR:-/tmp}/nirux-tune.XXXXXX") || { say 'REAPER tuning: no temporary file; skipped'; return 0; }
  st_rc=0
  if [ "$(id -u)" != 0 ] && [ -n "${SUDO_SECRET_FILE:-}" ] && [ -f "$SUDO_SECRET_FILE" ]; then
    st_helper=$(mktemp "${TMPDIR:-/tmp}/.nirux-askpass.XXXXXX") || { rm -f "$st_log"; return 0; }
    chmod 700 "$st_helper" 2>/dev/null || :
    printf '#!/bin/sh\ncat "%s"\n' "$SUDO_SECRET_FILE" > "$st_helper" || :
    SUDO_ASKPASS=$st_helper "$st_bin" --tune --yes < /dev/null > "$st_log" 2>&1 || st_rc=$?
    rm -f "$st_helper"
  else
    # No held password: reaper-suite uses only a sudo credential that is
    # already there (`sudo -n`) and checks it once.
    env -u SUDO_ASKPASS "$st_bin" --tune --yes < /dev/null > "$st_log" 2>&1 || st_rc=$?
  fi
  sed 's/^/  /' "$st_log" || :
  rm -f "$st_log"
  if [ "$st_rc" = 0 ]; then
    if mkdir -p "$STATE" && printf '%s\n' "$st_want" > "$STUDIO_TUNE_MARK"; then
      say "REAPER tuning $st_want: done."
    else
      say "REAPER tuning $st_want: done (the marker could not be written; it runs again next time)."
    fi
  else
    say "REAPER tuning $st_want did not finish (exit $st_rc); NIRUX tries again with the next update, or run reaper-suite --tune."
  fi
  return 0
}
# REAPER studio defaults (reaper-suite 1.2.0 and later): no looping of new
# MIDI and imported items, timestamped backups and auto-save, projects in
# ~/Music/Reaper-projects with Audio, Renders and Backups, 24-bit WAV, and NIRUX Auto Color (tracks
# coloured by name prefix, "D: Kick"). reaper-suite writes them once per
# defaults version, only while REAPER is closed and with a backup, and never
# again once applied, so later changes by the user stay. No password is
# needed. Exit 75 (REAPER open) and 76 (REAPER never started) wait for the
# next update. NIRUX_STUDIO_DEFAULTS=0 turns it off.
STUDIO_DEFAULTS_MARK=$STATE/studio-defaults
studio_defaults_version() {
  "$1" --defaults-status --json 2>/dev/null |
    python3 -c 'import json, sys; print(int(json.load(sys.stdin)["defaults_version"]))' 2>/dev/null
}
studio_defaults() {
  [ "${NIRUX_STUDIO_DEFAULTS:-1}" != 0 ] || return 0
  sd_bin=$(studio_tune_bin || :)
  [ -n "$sd_bin" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  sd_want=$(studio_defaults_version "$sd_bin" || :)
  # An older reaper-suite has no defaults; `nirux extras update` brings it to the pin.
  [ -n "$sd_want" ] || return 0
  sd_done=$(cat "$STUDIO_DEFAULTS_MARK" 2>/dev/null || :)
  [ "$sd_done" != "$sd_want" ] || return 0
  sd_log=$(mktemp "${TMPDIR:-/tmp}/nirux-defaults.XXXXXX") || return 0
  sd_rc=0
  "$sd_bin" --defaults --yes < /dev/null > "$sd_log" 2>&1 || sd_rc=$?
  case $sd_rc in
    0)
      sed 's/^/  /' "$sd_log" || :
      if mkdir -p "$STATE" && printf '%s\n' "$sd_want" > "$STUDIO_DEFAULTS_MARK"; then
        say "REAPER defaults $sd_want: done (project folders in ~/Music/Reaper-projects, no loop on new items, backups, 24-bit WAV, NIRUX Auto Color)."
      else
        say "REAPER defaults $sd_want: done (the marker could not be written; it runs again next time)."
      fi ;;
    75) say "REAPER defaults $sd_want: REAPER is open; they are written with the next update while REAPER is closed." ;;
    76) say "REAPER defaults $sd_want: REAPER has not been started yet; they are written with the next update." ;;
    *)
      sed 's/^/  /' "$sd_log" || :
      say "REAPER defaults $sd_want did not finish (exit $sd_rc); NIRUX tries again with the next update, or run reaper-suite --defaults." ;;
  esac
  rm -f "$sd_log"
  return 0
}
