# ── Keyboard lighting: nirux keyboard (docs: manual chapter 10) ─────────────
# The lighting of QMK/VIA keyboards (Keychron and others) follows NIRUX: the
# theme accent in a calm look, and its own look for the screensaver, the lock,
# studio mode and the NIRUX games. NIRUX talks the VIA protocol over the
# keyboard's raw HID interface; it never changes the keymap.
#
# Three parts:
#   - a udev rule (install and update, sudo) that lets the person at the
#     computer use the VIA interface of a keyboard and nothing else: a root
#     helper checks the report descriptor for usage page 0xFF60, usage 0x61;
#   - the session watcher, `nirux keyboard watch`, started by the theme hook at
#     login. It listens to udev (`udevadm monitor`, the same on systemd-udevd
#     and eudev) for keyboards that are plugged in, to the X root window
#     (`xprop -spy`) for studio mode, looks for the screensaver, the locker and
#     the games among the user's processes every two seconds while a keyboard
#     is there, and notices a wake-up from the clocks;
#   - the commands below.
# With a Keychron keyboard (USB vendor 0x3434) connected, four status lights
# come on top (NIRUX 0.12.412): a recording lamp for REAPER (a state file the
# reaper-suite startup script writes, watched with inotify), a short flash for
# critical notifications and VMA alerts (`dbus-monitor` on the session bus,
# read only), a mic lamp (`pactl subscribe`) and a camera "on air" glow
# (inotify on /dev/video*). None of them runs without a Keychron.
# Every VIA keyboard goes dark after idle_off_minutes (5) without input, and
# at once when the display goes off; the first key press or mouse movement
# lights it again (NIRUX 0.15.90). The watcher reads the input from the X
# server itself (XInput 2 raw events, the clock of niruidle). At the login
# screen NIRULOGIN runs `nirux-core keyboard greeter` for the same, from the
# copy that install_login_keyboard_helper (61-greeters.sh) puts beside it.
# The program is `nirux-core keyboard` (core/src/keyboard/, Rust); this file
# keeps the udev rule, the update hook and the wrapper that starts it.
KEYBOARD_RULE=/etc/udev/rules.d/70-nirux-keyboard.rules
KEYBOARD_PROBE=/usr/libexec/nirux-via-probe

install_keyboard_rule() {
  {
    say '#!/bin/sh'
    say "# NIRUX owner: $PREFIX"
    say '# Called by the NIRUX keyboard udev rule with the hidraw device path in'
    say '# /sys: exit 0 when its report descriptor has the QMK raw HID (VIA)'
    say '# collection, usage page 0xFF60 and usage 0x61.'
    say 'd=$1/device/report_descriptor'
    say '[ -r "$d" ] || exit 1'
    say "od -An -v -tx1 \"\$d\" | tr -s ' \\n' '  ' | grep -q ' 06 60 ff 09 61'"
  } > "$WORK/via-probe"
  write_system "$ROOT$KEYBOARD_PROBE" "$WORK/via-probe"
  as_root chmod 0755 "$ROOT$KEYBOARD_PROBE" || :
  kb_gid=$(id -g)
  {
    say "# NIRUX owner: $PREFIX"
    say '# Keyboard lighting (nirux keyboard): the person at the computer (uaccess,'
    say '# logind or elogind) and the NIRUX user'"'"'s group may use the VIA interface'
    say '# of QMK keyboards, such as Keychron. Only that interface matches, never'
    say '# the one that carries the key presses.'
    say "ACTION==\"add|change\", SUBSYSTEM==\"hidraw\", KERNEL==\"hidraw*\", PROGRAM=\"$KEYBOARD_PROBE %S%p\", TAG+=\"uaccess\", GROUP=\"$kb_gid\", MODE=\"0660\""
  } > "$WORK/keyboard.rules"
  as_root mkdir -p "$ROOT/etc/udev/rules.d"
  write_system "$ROOT$KEYBOARD_RULE" "$WORK/keyboard.rules"
  as_root chmod 0644 "$ROOT$KEYBOARD_RULE" || :
  [ -z "$ROOT" ] || return 0
  as_root udevadm control --reload-rules >/dev/null 2>&1 || :
  as_root udevadm trigger --action=change --subsystem-match=hidraw >/dev/null 2>&1 || :
}
remove_keyboard_rule() {
  remove_system "$ROOT$KEYBOARD_RULE"
  remove_system "$ROOT$KEYBOARD_PROBE"
}

# This script's path, for the watcher to start (and restart after an update).
keyboard_self() {
  if [ -n "${NIRUX_KB_SELF:-}" ]; then say "$NIRUX_KB_SELF"; return 0; fi
  case "$0" in
    /*) say "$0" ;;
    */*) say "$PWD/$0" ;;
    *) command -v "$0" 2>/dev/null || say "$BIN/nirux" ;;
  esac
}

# After the new generation is active, tell the session's keyboard watcher so
# it restarts into it. The theme hook (install_terminal) runs before the
# activation, when `nirux` still is the old program, so its poke alone
# never moves the watcher on. This runs as the user who runs the update, the
# desktop user, also over SSH: the watcher's lock is found in /run/user/UID
# without XDG_RUNTIME_DIR, and without a DISPLAY no second watcher is started.
keyboard_after_update() {
  [ -z "$ROOT" ] || return 0
  [ "$(id -u)" != 0 ] || return 0
  [ -x "$BIN/nirux" ] || return 0
  if [ -n "${DISPLAY:-}" ]; then
    "$BIN/nirux" keyboard hook </dev/null >/dev/null 2>&1 || :
    return 0
  fi
  # Over SSH (a rollout) there is no DISPLAY. A running watcher is told
  # through its lock; when none runs (NIRUX 0.13.2 could not start one), it
  # starts on the display of this user's running NIRUWM.
  kau_display='' kau_xauth='' kau_bus=''
  for kau_pid in $(pgrep -u "$(id -u)" -x niruwm 2>/dev/null); do
    kau_env=$(tr '\0' '\n' < "/proc/$kau_pid/environ" 2>/dev/null) || continue
    kau_display=$(say "$kau_env" | sed -n 's/^DISPLAY=//p' | head -n 1)
    [ -n "$kau_display" ] || continue
    kau_xauth=$(say "$kau_env" | sed -n 's/^XAUTHORITY=//p' | head -n 1)
    kau_bus=$(say "$kau_env" | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p' | head -n 1)
    break
  done
  if [ -z "$kau_display" ]; then
    "$BIN/nirux" keyboard hook </dev/null >/dev/null 2>&1 || :
    return 0
  fi
  set -- DISPLAY="$kau_display"
  [ -z "$kau_xauth" ] || set -- "$@" XAUTHORITY="$kau_xauth"
  [ -z "$kau_bus" ] || set -- "$@" DBUS_SESSION_BUS_ADDRESS="$kau_bus"
  env "$@" "$BIN/nirux" keyboard hook </dev/null >/dev/null 2>&1 || :
}

# The nirux-core that runs `nirux keyboard`: NIRUX_CORE (a path, for tests),
# the one beside this script (a generation's bin), then the installed one. It
# must speak this script's protocol; an older one cannot run the command.
keyboard_core() { # SELF
  kc_found=
  for kc_candidate in "${NIRUX_CORE:-}" "${1%/*}/nirux-core" "$STATE/current/bin/nirux-core"; do
    [ -n "$kc_candidate" ] && [ "$kc_candidate" != off ] && [ -f "$kc_candidate" ] && [ -x "$kc_candidate" ] || continue
    kc_protocol=$("$kc_candidate" protocol 2>/dev/null || :)
    if [ "$kc_protocol" = "$NIRUX_CORE_PROTOCOL" ]; then
      say "$kc_candidate"
      return 0
    fi
    [ -n "$kc_found" ] || kc_found="$kc_candidate (protocol ${kc_protocol:-unknown})"
  done
  # A generation of NIRUX 0.13.2 has no core: fetch the release's own.
  if nirux_core_heal >&2; then
    say "$STATE/current/bin/nirux-core"
    return 0
  fi
  if [ -n "$kc_found" ]; then
    die "nirux keyboard needs nirux-core protocol $NIRUX_CORE_PROTOCOL, but $kc_found does not speak it; run nirux update"
  fi
  die 'nirux keyboard needs nirux-core, which is not installed; run nirux update'
}

keyboard_command() {
  [ "$(id -u)" != 0 ] || die 'run nirux keyboard as your user, not as root'
  kb_self=$(keyboard_self)
  kb_core=$(keyboard_core "$kb_self") || exit 1
  NIRUX_KB_SELF=$kb_self NIRUX_KB_VERSION=$VERSION \
    NIRUX_KB_RULE=${NIRUX_KB_RULE:-$ROOT$KEYBOARD_RULE} exec "$kb_core" keyboard "$@"
}
