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
# The program is Python (python3 is a NIRUX package) kept in this file, so the
# script stays one file.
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
  command -v python3 >/dev/null 2>&1 || return 0
  "$BIN/nirux" keyboard hook </dev/null >/dev/null 2>&1 || :
}

keyboard_command() {
  [ "$(id -u)" != 0 ] || die 'run nirux keyboard as your user, not as root'
  command -v python3 >/dev/null 2>&1 || die 'nirux keyboard needs python3'
  kb_self=$(keyboard_self)
  NIRUX_KB_SELF=$kb_self NIRUX_KB_VERSION=$VERSION \
    NIRUX_KB_RULE=${NIRUX_KB_RULE:-$ROOT$KEYBOARD_RULE} exec python3 -I - "$@" <<'NIRUX_KEYBOARD_PY'
"""nirux keyboard: the lighting of QMK/VIA keyboards follows NIRUX.

It talks the VIA protocol (version 9 and later, custom value channels) over
the keyboard's raw HID interface (usage page 0xFF60, usage 0x61): a 32-byte
report per command, and the keyboard answers each with a report that starts
with the same bytes.

  0x01                          protocol version
  0x07 CHANNEL VALUE DATA...    set a lighting value (RAM only)
  0x08 CHANNEL VALUE            get a lighting value
  0x09 CHANNEL                  save the channel to EEPROM

Channels: 3 rgb_matrix, 2 rgblight, 1 backlight. Values: 1 brightness,
2 effect, 3 effect speed, 4 colour (hue, saturation). A keyboard answers 0xFF
in the first byte for a channel it does not have.

Only the theme look is ever saved, and only when it changed, so the flash
is written once per theme change and not for every screensaver. The status
lights of a Keychron (recording, notification flashes, mic, camera) are RAM
only, like the modes.
"""
import errno
import fcntl
import json
import os
import select
import shlex
import shutil
import signal
import socket
import stat
import struct
import subprocess
import sys
import threading
import time


def reap_inherited():
    """dash writes a long here-document from a child process. `exec python3`
    makes that child ours, and nothing else waits for it: without this it
    stays a `[nirux] <defunct>` for as long as the watcher runs. Nothing has
    been started yet, so every child now came with the exec: one that has
    not ended yet is waited for in the background, never at startup."""
    try:
        with open('/proc/self/task/%d/children' % os.getpid()) as f:
            pids = [int(p) for p in f.read().split()]
    except (OSError, ValueError):
        return
    for pid in pids:
        try:
            if os.waitpid(pid, os.WNOHANG)[0] == 0:
                threading.Thread(target=reap_later, args=(pid,), daemon=True).start()
        except ChildProcessError:
            pass


def reap_later(pid):
    try:
        os.waitpid(pid, 0)
    except ChildProcessError:
        pass


reap_inherited()

ENV = os.environ
SYS = ENV.get('NIRUX_KB_SYSFS', '/sys')
DEV = ENV.get('NIRUX_KB_DEV', '/dev')
PROC = ENV.get('NIRUX_KB_PROC', '/proc')
HOME = ENV.get('HOME') or '/'
CONFIG_HOME = ENV.get('XDG_CONFIG_HOME') or os.path.join(HOME, '.config')
STATE_HOME = ENV.get('XDG_STATE_HOME') or os.path.join(HOME, '.local', 'state')
STATE = os.path.join(STATE_HOME, 'nirux')


def runtime_dir():
    """The user's runtime directory: $XDG_RUNTIME_DIR, else /run/user/UID
    when it is the user's own private directory (a shell over SSH often has
    no XDG_RUNTIME_DIR, yet the session's watcher keeps its lock there), and
    only then /tmp. Without this `nirux keyboard status` over SSH said the
    watcher was not running, and an update over SSH could not poke it."""
    env = ENV.get('XDG_RUNTIME_DIR')
    if env:
        return env
    uid = os.getuid()
    path = os.path.join(ENV.get('NIRUX_KB_RUN_USER', '/run/user'), str(uid))
    try:
        st = os.stat(path, follow_symlinks=False)
    except OSError:
        return '/tmp'
    if stat.S_ISDIR(st.st_mode) and st.st_uid == uid and stat.S_IMODE(st.st_mode) == 0o700:
        return path
    return '/tmp'


RUNTIME = runtime_dir()
CONFIG = os.path.join(CONFIG_HOME, 'nirux', 'keyboard.toml')
NIRUWM = os.path.join(CONFIG_HOME, 'niruwm')
SAVED = os.path.join(STATE, 'keyboard-saved.json')
PAUSED = os.path.join(STATE, 'keyboard-off')
LOCK = os.path.join(RUNTIME, 'nirux-keyboard-%d.lock' % os.getuid())
RULE = ENV.get('NIRUX_KB_RULE', '/etc/udev/rules.d/70-nirux-keyboard.rules')
TIMEOUT = float(ENV.get('NIRUX_KB_TIMEOUT', '0.5'))
TICK = float(ENV.get('NIRUX_KB_TICK', '2'))
SELF = ENV.get('NIRUX_KB_SELF', '')
VERSION = ENV.get('NIRUX_KB_VERSION', '')

CMD_PROTOCOL, CMD_SET, CMD_GET, CMD_SAVE = 0x01, 0x07, 0x08, 0x09
UNHANDLED = 0xFF
V_BRIGHTNESS, V_EFFECT, V_SPEED, V_COLOR = 1, 2, 3, 4
CHANNELS = ((3, 'rgb_matrix'), (2, 'rgblight'), (1, 'backlight'))

# Keychron's rgb_matrix effects, as its VIA definitions list them (the same
# list on the K, Q, V and C boards with RGB, the Ultra 8K boards included).
KEYCHRON = ['off', 'solid', 'breathing', 'band-spiral-val', 'cycle-all',
            'cycle-left-right', 'cycle-up-down', 'rainbow-moving-chevron',
            'cycle-out-in', 'cycle-out-in-dual', 'cycle-pinwheel',
            'cycle-spiral', 'dual-beacon', 'rainbow-beacon',
            'jellybean-raindrops', 'pixel-rain', 'typing-heatmap',
            'digital-rain', 'reactive-simple', 'reactive-multiwide',
            'reactive-multinexus', 'splash', 'solid-splash', 'per-key-rgb',
            'mix-rgb']
# Other QMK boards number their effects by what the firmware enables; only
# these two are the same everywhere.
GENERIC_MATRIX = ['off', 'solid']
RGBLIGHT = ['off', 'solid', 'breathing']
BACKLIGHT = ['solid', 'breathing']
ALIASES = {'none': 'off', 'solid-color': 'solid', 'static': 'solid',
           'rainbow': 'cycle-left-right', 'wave': 'cycle-left-right'}

LOCKERS = {'nirulock', 'slock', 'i3lock', 'xsecurelock', 'xlock'}
SAVERS = {'niruscreensaver'}
GAMES = ['nirux-thegame', 'nirux-ii', 'nirux-iii', 'nirux-iv']
MODES = ('normal', 'screensaver', 'lock', 'studio', 'game')
# The status lights, only on a Keychron: persistent ones in priority order
# (below the lock, above the screensaver) and the short flashes.
KEYCHRON_VID = 0x3434
STATUS = ('recording', 'armed', 'mic', 'camera')
FLASHES = ('critical', 'vma')
LOOKS = MODES + STATUS + FLASHES
# Highest first. A flash is a short overlay over all of them.
PRIORITY = ('flash', 'lock', 'recording', 'armed', 'mic', 'camera',
            'screensaver', 'studio', 'game', 'normal')

DEFAULTS = {
    'theme': {'color': 'theme', 'effect': 'solid', 'brightness': 180, 'speed': 64},
    'screensaver': {'effect': 'breathing', 'brightness': 160, 'speed': 40},
    'lock': {'brightness': 0},
    'studio': {'effect': 'solid', 'brightness': 40},
    'game': {'effect': 'cycle-left-right', 'brightness': 255, 'speed': 150},
    'recording': {'color': 'ff0000', 'effect': 'solid', 'brightness': 255},
    'armed': {'color': 'ff0000', 'effect': 'breathing', 'brightness': 90, 'speed': 24},
    'mic': {'color': 'ff0000', 'effect': 'solid', 'brightness': 45},
    'camera': {'color': 'ff00ff', 'effect': 'solid', 'brightness': 70},
    'critical': {'color': 'theme', 'effect': 'solid', 'brightness': 255},
    'vma': {'color': 'ff0000', 'effect': 'solid', 'brightness': 255},
}
LOOK_KEYS = ('color', 'effect', 'brightness', 'speed')
# [keyboard] switches of the status lights, all on by default.
SWITCHES = ('recording_lamp', 'notification_flash', 'mic_lamp', 'mic_glow', 'camera_lamp')
FLASH_GAP = 10          # seconds between two critical notification flashes
VMA_GAP = 20            # seconds between two VMA flashes
MIC_GAP = 2             # seconds between two mute flashes
CAMERA_SETTLE = 0.5     # a camera opened for less than this is a probe

# The NIRUX themes and their focus colour (the same table as NIRUWM and the
# NIRUX AUDIO kit). A grey accent gets the NIRUX amber, as in the plugins.
BUILTIN = {
    'niru-noir': '5a5a60', 'niru-nord': '88c0d0', 'niru-satie': 'b08d7d',
    'niru-carl-larsson': 'a63d2f', 'niru-forest-vigil': '8aa87e',
    'niru-blood-of-urdr': 'c96050', 'niru-root-and-stone': 'c19768',
    'niru-blue-horizon': '86aec8', 'niru-the-norns': 'c9c2b9',
    'niru-winter-nights': 'd8c4aa',
}
AMBER = 'e8a848'

QUIET = False


def say(text):
    if not QUIET:
        print(text, flush=True)


def log(text):
    sys.stderr.write('%s nirux keyboard: %s\n' % (time.strftime('%Y-%m-%d %H:%M:%S'), text))
    sys.stderr.flush()


def die(text, code=1):
    sys.stderr.write('nirux keyboard: %s\n' % text)
    sys.exit(code)


# ── A small TOML reader (the subset NIRUX writes) ────────────────────────────
def _strip_comment(line):
    out, quote = [], None
    for ch in line:
        if quote:
            out.append(ch)
            if ch == quote:
                quote = None
        elif ch in '"\'':
            quote = ch
            out.append(ch)
        elif ch == '#':
            break
        else:
            out.append(ch)
    return ''.join(out).strip()


def _value(text):
    text = text.strip()
    if len(text) >= 2 and text[0] == text[-1] and text[0] in '"\'':
        return text[1:-1]
    if text in ('true', 'false'):
        return text == 'true'
    if text.startswith('[') and text.endswith(']'):
        inner = text[1:-1].strip()
        return [_value(p) for p in _split_list(inner)] if inner else []
    try:
        return int(text, 0)
    except ValueError:
        pass
    try:
        return float(text)
    except ValueError:
        return text


def _split_list(text):
    parts, cur, quote = [], [], None
    for ch in text:
        if quote:
            cur.append(ch)
            if ch == quote:
                quote = None
        elif ch in '"\'':
            quote = ch
            cur.append(ch)
        elif ch == ',':
            parts.append(''.join(cur))
            cur = []
        else:
            cur.append(ch)
    if ''.join(cur).strip():
        parts.append(''.join(cur))
    return [p for p in (x.strip() for x in parts) if p]


def read_toml(path):
    """{section: {key: value}}; top-level keys are in section ''."""
    data = {'': {}}
    try:
        with open(path, encoding='utf-8', errors='replace') as fh:
            lines = fh.read().splitlines()
    except OSError:
        return None
    section = ''
    for raw in lines:
        line = _strip_comment(raw)
        if not line:
            continue
        if line.startswith('[') and line.endswith(']'):
            section = line.strip('[]').strip()
            data.setdefault(section, {})
            continue
        if '=' not in line:
            continue
        key, value = line.split('=', 1)
        data.setdefault(section, {})[key.strip().strip('"')] = _value(value)
    return data


# ── Colours ──────────────────────────────────────────────────────────────────
def parse_hex(text):
    text = str(text).strip().lstrip('#')
    if len(text) != 6:
        return None
    try:
        return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))
    except ValueError:
        return None


def rgb_to_hsv(rgb):
    """QMK HSV: hue, saturation and value each 0..255."""
    r, g, b = (c / 255.0 for c in rgb)
    mx, mn = max(r, g, b), min(r, g, b)
    d = mx - mn
    if d == 0:
        h = 0.0
    elif mx == r:
        h = ((g - b) / d) % 6
    elif mx == g:
        h = (b - r) / d + 2
    else:
        h = (r - g) / d + 4
    s = 0.0 if mx == 0 else d / mx
    return (int(round(h * 256 / 6)) % 256, int(round(s * 255)), int(round(mx * 255)))


def led_color(hexrgb):
    """The theme accent as LED hue and saturation. LEDs wash a pale colour out
    to white, so a grey accent becomes the NIRUX amber and the saturation of
    every accent is lifted halfway to full."""
    rgb = parse_hex(hexrgb) or parse_hex(AMBER)
    h, s, _ = rgb_to_hsv(rgb)
    if s < 0.18 * 255:
        h, s, _ = rgb_to_hsv(parse_hex(AMBER))
    return h, min(255, int(round(127.5 + s / 2)))


def theme_accent():
    """(theme name, accent hex) the way the NIRUX components resolve it."""
    cfg = read_toml(os.path.join(NIRUWM, 'config.toml')) or {'': {}}
    name = str(cfg[''].get('theme') or 'niru-noir')
    if not name or any(not (c.isalnum() or c in '-_') for c in name):
        name = 'niru-noir'
    accent = None
    user = read_toml(os.path.join(NIRUWM, 'themes', name + '.toml'))
    if user and parse_hex(user[''].get('focus', '')):
        accent = str(user['']['focus']).lstrip('#')
    if not accent:
        accent = BUILTIN.get(name, BUILTIN['niru-noir'])
    app = read_toml(os.path.join(NIRUWM, 'appearance.toml'))
    if app and str(app[''].get('schema', '')) == '1':
        colors = app.get('colors', {})
        for key in ('accent', 'focus'):
            if parse_hex(colors.get(key, '')):
                accent = str(colors[key]).lstrip('#')
                break
    return name, accent.lower()


# ── Configuration ────────────────────────────────────────────────────────────
class Config:
    def __init__(self):
        self.problems = []
        data = read_toml(CONFIG) or {'': {}}
        top = data.get('keyboard', {})
        for key in data.get('', {}):
            self.problems.append('%s belongs in [keyboard]' % key)
        self.enabled = top.get('enabled', True) is not False
        self.follow_modes = top.get('follow_modes', True) is not False
        games = top.get('games', GAMES)
        self.games = [str(g) for g in games] if isinstance(games, list) else list(GAMES)
        self.switch = {}
        for key in SWITCHES:
            value = top.get(key, True)
            if not isinstance(value, bool):
                self.problems.append('%s must be true or false' % key)
                value = True
            self.switch[key] = value
        gap = top.get('flash_gap', FLASH_GAP)
        if isinstance(gap, bool) or not isinstance(gap, int) or not 2 <= gap <= 600:
            self.problems.append('flash_gap must be 2 to 600 seconds')
            gap = FLASH_GAP
        self.flash_gap = gap
        for key in top:
            if key not in ('enabled', 'follow_modes', 'games', 'flash_gap') + SWITCHES:
                self.problems.append('unknown key %s' % key)
        self.looks = {}
        theme = dict(DEFAULTS['theme'])
        theme.update(self._section(data, 'keyboard.theme'))
        self.looks['normal'] = theme
        for mode in LOOKS[1:]:
            look = dict(theme)
            look.update(DEFAULTS[mode])
            look.update(self._section(data, 'keyboard.' + mode))
            self.looks[mode] = look
        for section in data:
            if section not in ('', 'keyboard') and section[9:] not in DEFAULTS:
                self.problems.append('unknown section [%s]' % section)

    def lamp(self, light):
        """Is the status light LIGHT (or a flash kind) switched on?"""
        if light in ('recording', 'armed'):
            return self.switch['recording_lamp']
        if light == 'mic':
            return self.switch['mic_lamp'] and self.switch['mic_glow']
        if light == 'mic-flash':
            return self.switch['mic_lamp']
        if light == 'camera':
            return self.switch['camera_lamp']
        if light in FLASHES:
            return self.switch['notification_flash']
        return True

    def _section(self, data, name):
        out = {}
        for key, value in data.get(name, {}).items():
            if key not in LOOK_KEYS:
                self.problems.append('unknown key %s in [%s]' % (key, name))
            elif key in ('brightness', 'speed'):
                if isinstance(value, int) and not isinstance(value, bool) and 0 <= value <= 255:
                    out[key] = value
                else:
                    self.problems.append('%s in [%s] must be 0 to 255' % (key, name))
            elif key == 'color':
                if str(value) in ('theme', 'keep') or parse_hex(value):
                    out[key] = str(value)
                else:
                    self.problems.append('color in [%s] must be "theme" or a hex colour' % name)
            else:
                out[key] = value
        return out


def stamp(paths):
    out = []
    for p in paths:
        try:
            st = os.stat(p)
            out.append((p, st.st_mtime_ns, st.st_size, st.st_ino))
        except OSError:
            out.append((p, None))
    return tuple(out)


def config_stamp():
    name = theme_accent()[0]
    return stamp([CONFIG, PAUSED, os.path.join(NIRUWM, 'config.toml'),
                  os.path.join(NIRUWM, 'appearance.toml'),
                  os.path.join(NIRUWM, 'themes', name + '.toml')])


# ── Devices ──────────────────────────────────────────────────────────────────
def is_via(descriptor):
    """Does a HID report descriptor have the QMK raw HID collection?"""
    i, page = 0, 0
    data = descriptor
    while i < len(data):
        b = data[i]
        if b == 0xFE:  # long item
            if i + 1 >= len(data):
                break
            i += 3 + data[i + 1]
            continue
        size = (0, 1, 2, 4)[b & 3]
        tag = b & 0xFC
        value = int.from_bytes(data[i + 1:i + 1 + size], 'little')
        i += 1 + size
        if tag == 0x04:
            page = value
        elif tag == 0x08:
            if size == 4 and (value >> 16) == 0xFF60 and (value & 0xFFFF) == 0x61:
                return True
            if page == 0xFF60 and value == 0x61:
                return True
    return False


class Silent(Exception):
    """The device did not answer in time."""


class Device:
    def __init__(self, name, vid, pid, uniq, product):
        self.name, self.vid, self.pid = name, vid, pid
        self.uniq, self.product = uniq, product
        self.node = os.path.join(DEV, name)
        self.fd = None
        self.buf = b''
        self.protocol = None
        self.channel = None
        self.kind = None
        self.last = None    # the values last read or written

    @property
    def keychron(self):
        return self.vid == KEYCHRON_VID

    @property
    def key(self):
        base = '%04x:%04x' % (self.vid, self.pid)
        return base + (':' + self.uniq if self.uniq else '')

    @property
    def label(self):
        return '%s (%04x:%04x, %s)' % (self.product or 'keyboard', self.vid, self.pid, self.node)

    def effects(self):
        if self.kind == 'rgb_matrix':
            return KEYCHRON if self.vid == 0x3434 else GENERIC_MATRIX
        if self.kind == 'rgblight':
            return RGBLIGHT
        if self.kind == 'backlight':
            return BACKLIGHT
        return []

    def effect_name(self, number):
        table = self.effects()
        if self.kind == 'backlight':
            return table[1] if number else table[0]
        return table[number] if 0 <= number < len(table) else 'effect-%d' % number

    def effect_number(self, name):
        """(number, note); an effect this keyboard has not got falls back to solid."""
        if isinstance(name, int) and not isinstance(name, bool):
            return max(0, min(255, name)), None
        text = str(name).strip().lower().replace(' ', '-').replace('_', '-')
        if text.isdigit():
            return min(255, int(text)), None
        text = ALIASES.get(text, text)
        table = self.effects()
        if self.kind == 'backlight':
            return (1 if text == 'breathing' else 0), None
        if text in table:
            return table.index(text), None
        return 1, 'effect %s is not known for this keyboard; using solid' % text

    def open(self):
        if self.fd is None:
            self.fd = os.open(self.node, os.O_RDWR | os.O_NONBLOCK | os.O_CLOEXEC | os.O_NOCTTY)
            self.buf = b''

    def close(self):
        if self.fd is not None:
            try:
                os.close(self.fd)
            except OSError:
                pass
        self.fd = None

    def _drain(self):
        while select.select([self.fd], [], [], 0)[0]:
            try:
                if not os.read(self.fd, 64):
                    break
            except BlockingIOError:
                break
        self.buf = b''

    def tx(self, *payload, timeout=None):
        """Send one command and return the keyboard's 32-byte answer."""
        self.open()
        self._drain()
        os.write(self.fd, bytes([0]) + bytes(payload).ljust(32, b'\0'))
        match = {CMD_PROTOCOL: 1, CMD_SAVE: 2}.get(payload[0], 3)
        echo = bytes(payload[1:match])
        deadline = time.monotonic() + (TIMEOUT if timeout is None else timeout)
        while True:
            left = deadline - time.monotonic()
            if left <= 0:
                raise Silent()
            if not select.select([self.fd], [], [], left)[0]:
                continue
            try:
                chunk = os.read(self.fd, 64)
            except BlockingIOError:
                continue
            if not chunk:
                raise OSError(errno.ENODEV, 'device went away')
            self.buf += chunk
            while len(self.buf) >= 32:
                report, self.buf = self.buf[:32], self.buf[32:]
                if report[0] in (payload[0], UNHANDLED) and report[1:match] == echo:
                    return report

    def probe(self):
        """Protocol version and the lighting channel; raises Silent or OSError."""
        answer = self.tx(CMD_PROTOCOL)
        self.protocol = (answer[1] << 8) | answer[2]
        self.channel = self.kind = None
        for channel, kind in CHANNELS:
            answer = self.tx(CMD_GET, channel, V_BRIGHTNESS)
            if answer[0] != UNHANDLED:
                self.channel, self.kind = channel, kind
                break

    def read(self):
        if not self.channel:
            return {}
        ch = self.channel
        out = {'brightness': self.tx(CMD_GET, ch, V_BRIGHTNESS)[3],
               'effect': self.tx(CMD_GET, ch, V_EFFECT)[3]}
        if self.kind != 'backlight':
            out['speed'] = self.tx(CMD_GET, ch, V_SPEED)[3]
            color = self.tx(CMD_GET, ch, V_COLOR)
            out['hue'], out['saturation'] = color[3], color[4]
        self.last = dict(out)
        return out

    def write(self, look, current=None):
        """Set the values of LOOK that differ; returns how many were sent."""
        if not self.channel:
            return 0
        cur = dict(self.read() if current is None else current)
        ch, sent = self.channel, 0
        self.last = None  # unknown until every value below is through
        if look.get('effect') is not None and cur.get('effect') != look['effect']:
            self.tx(CMD_SET, ch, V_EFFECT, look['effect'])
            sent += 1
        if self.kind != 'backlight':
            if look.get('hue') is not None and (cur.get('hue'), cur.get('saturation')) != (look['hue'], look['saturation']):
                self.tx(CMD_SET, ch, V_COLOR, look['hue'], look['saturation'])
                sent += 1
            if look.get('speed') is not None and cur.get('speed') != look['speed']:
                self.tx(CMD_SET, ch, V_SPEED, look['speed'])
                sent += 1
        if look.get('brightness') is not None and abs(cur.get('brightness', -9) - look['brightness']) > 2:
            self.tx(CMD_SET, ch, V_BRIGHTNESS, look['brightness'])
            sent += 1
        for key in ('effect', 'hue', 'saturation', 'speed', 'brightness'):
            if look.get(key) is not None:
                cur[key] = look[key]
        self.last = cur
        return sent

    def save(self):
        if self.channel:
            self.tx(CMD_SAVE, self.channel)


def read_text(path):
    try:
        with open(path, encoding='utf-8', errors='replace') as fh:
            return fh.read()
    except OSError:
        return ''


def device_at(name):
    base = os.path.join(SYS, 'class', 'hidraw', name, 'device')
    try:
        with open(os.path.join(base, 'report_descriptor'), 'rb') as fh:
            descriptor = fh.read()
    except OSError:
        return None
    if not is_via(descriptor):
        return None
    info = {}
    for line in read_text(os.path.join(base, 'uevent')).splitlines():
        if '=' in line:
            k, v = line.split('=', 1)
            info[k] = v
    vid = pid = 0
    parts = info.get('HID_ID', '').split(':')
    if len(parts) == 3:
        try:
            vid, pid = int(parts[1], 16), int(parts[2], 16)
        except ValueError:
            pass
    product = info.get('HID_NAME', '').strip()
    # "Keychron Keychron K1 Ultra 8K": the vendor is repeated in the name.
    words = product.split(' ', 1)
    if len(words) == 2 and words[1].startswith(words[0] + ' '):
        product = words[1]
    return Device(name, vid, pid, info.get('HID_UNIQ', '').strip(), product)


def hidraw_names():
    try:
        names = os.listdir(os.path.join(SYS, 'class', 'hidraw'))
    except OSError:
        return []
    return sorted((n for n in names if n.startswith('hidraw')),
                  key=lambda n: int(n[6:]) if n[6:].isdigit() else 0)


def find_devices():
    return [d for d in (device_at(n) for n in hidraw_names()) if d]


# ── Looks ────────────────────────────────────────────────────────────────────
def resolve(dev, spec, accent):
    """A configured look as numbers for DEV, plus notes."""
    look, notes = {}, []
    color = spec.get('color', 'theme')
    if color == 'theme':
        look['hue'], look['saturation'] = led_color(accent)
    elif color != 'keep':
        h, s, _ = rgb_to_hsv(parse_hex(color))
        look['hue'], look['saturation'] = h, s
    if 'effect' in spec:
        look['effect'], note = dev.effect_number(spec['effect'])
        if note:
            notes.append(note)
    for key in ('brightness', 'speed'):
        if key in spec:
            look[key] = spec[key]
    if dev.kind == 'backlight':
        look.pop('hue', None)
        look.pop('saturation', None)
        look.pop('speed', None)
    return look, notes


def look_key(look):
    return [look.get(k) for k in ('effect', 'hue', 'saturation', 'speed', 'brightness')]


def same(values, look):
    for key in ('effect', 'hue', 'saturation', 'speed'):
        if look.get(key) is not None and values.get(key) != look[key]:
            return False
    if look.get('brightness') is not None and abs(values.get('brightness', -9) - look['brightness']) > 2:
        return False
    return True


OFF = {'brightness': 0}


def load_saved():
    try:
        with open(SAVED, encoding='utf-8') as fh:
            data = json.load(fh)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def store_saved(data):
    os.makedirs(STATE, exist_ok=True)
    tmp = SAVED + '.%d' % os.getpid()
    with open(tmp, 'w', encoding='utf-8') as fh:
        json.dump(data, fh, sort_keys=True)
    os.replace(tmp, SAVED)


def apply_theme(dev, cfg, accent, arrival=None):
    """Put the theme look on DEV and save it when the keyboard's flash does not
    hold it yet. ARRIVAL is what the keyboard showed when it was first seen
    (fresh from its flash), or None. Returns (sent, saved)."""
    theme, _ = resolve(dev, cfg.looks['normal'], accent)
    current = dev.read()
    sent = dev.write(theme, current)
    saved = load_saved()
    want = look_key(theme)
    need = saved.get(dev.key) != want
    if arrival is not None:
        if same(arrival, theme):
            need = False
        elif not need:
            # Our own mode look (a watcher restarted during the screensaver):
            # the flash still holds the theme.
            own = any(same(arrival, resolve(dev, cfg.looks[m], accent)[0]) for m in LOOKS[1:])
            need = not own
    if need:
        dev.save()
        saved[dev.key] = want
        store_saved(saved)
    elif saved.get(dev.key) != want:
        saved[dev.key] = want
        store_saved(saved)
    return sent, need


# ── Mode detection ───────────────────────────────────────────────────────────
def running_names(wanted):
    uid = os.getuid()
    found = set()
    try:
        pids = os.listdir(PROC)
    except OSError:
        return found
    for pid in pids:
        if not pid.isdigit():
            continue
        path = os.path.join(PROC, pid)
        try:
            if os.stat(path).st_uid != uid:
                continue
            with open(os.path.join(path, 'comm'), encoding='utf-8', errors='replace') as fh:
                comm = fh.read().strip()
        except OSError:
            continue
        if comm in wanted:
            found.add(comm)
    return found


def mode_from(names, studio, cfg):
    if not cfg.follow_modes:
        return 'normal'
    if names & LOCKERS:
        return 'lock'
    if names & SAVERS:
        return 'screensaver'
    if studio:
        return 'studio'
    if names & {g[:15] for g in cfg.games}:
        return 'game'
    return 'normal'


def watched_names(cfg):
    return LOCKERS | SAVERS | {g[:15] for g in cfg.games}


def xprop_command(spy):
    override = ENV.get('NIRUX_KB_XPROP')
    if override is not None:
        return shlex.split(override) if override else None
    if not ENV.get('DISPLAY'):
        return None
    cmd = ['xprop', '-root']
    if spy:
        cmd.append('-spy')
    return cmd + ['_NIRUWM_STUDIO']


def studio_from(line):
    return '"on"' in line


def studio_now():
    cmd = xprop_command(False)
    if not cmd:
        return False
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=2).stdout
    except (OSError, subprocess.SubprocessError):
        return False
    return studio_from(out)


def current_mode(cfg):
    return mode_from(running_names(watched_names(cfg)), studio_now(), cfg)


# ── Status lights (Keychron only) ────────────────────────────────────────────
def light_from(mode, status, cfg):
    """The persistent light of a Keychron: the lock first, then the status
    lights that are on and switched on (recording, armed, mic, camera), then
    the mode (screensaver, studio, game, normal). STATUS maps a light to the
    reason it is on, or to nothing."""
    if mode == 'lock':
        return 'lock'
    for light in STATUS:
        if status.get(light) and cfg.lamp(light):
            return light
    return mode


def flash_allowed(kind, light):
    """While recording or locked only a VMA flash shows."""
    return kind == 'vma' or light not in ('recording', 'lock', 'off')


def flash_frames(kind, cfg):
    """A flash as [(look spec, seconds)]: a short pulse in the accent for a
    critical notification, three red and white flashes for a VMA, and a short
    red flash when the microphone is muted."""
    if kind == 'critical':
        look = cfg.looks['critical']
        peak = look.get('brightness', 255)
        steps = ((0.3, 0.06), (0.65, 0.06), (1.0, 0.25), (0.65, 0.06), (0.3, 0.06))
        return [(dict(look, brightness=int(peak * f)), t) for f, t in steps]
    if kind == 'vma':
        red = cfg.looks['vma']
        white = dict(red, color='ffffff')
        return [(red, 0.3), (white, 0.3)] * 3
    if kind == 'mic':
        return [(dict(cfg.looks['mic'], effect='solid', brightness=255), 0.35)]
    return []


def proc_comm(pid):
    """The command name of one of our own processes, or None."""
    path = os.path.join(PROC, str(pid))
    try:
        if os.stat(path).st_uid != os.getuid():
            return None
        with open(os.path.join(path, 'comm'), encoding='utf-8', errors='replace') as fh:
            return fh.read().strip()
    except OSError:
        return None


def reaper_state_path():
    """Where the NIRUX status lamp in REAPER (reaper-suite) writes its state."""
    return os.path.join(RUNTIME, 'nirux-reaper-%d.state' % os.getuid())


def reaper_state():
    """('recording' or 'armed' or None, pid). A state whose REAPER is gone
    (exited, crashed) counts as nothing, so a stale file never keeps the lamp
    on."""
    words = read_text(reaper_state_path()).split()
    if len(words) != 2 or not words[1].isdigit():
        return None, None
    pid = int(words[1])
    if words[0] not in ('recording', 'armed'):
        return None, pid
    comm = proc_comm(pid)
    if not comm or not comm.lower().startswith('reaper'):
        return None, pid
    # A REAPER killed a moment ago can linger as a zombie.
    stat = read_text(os.path.join(PROC, str(pid), 'stat'))
    if stat.rpartition(')')[2].split()[:1] in (['Z'], ['X']):
        return None, pid
    return words[0], pid


def tool(name):
    return shutil.which(name, path=ENV.get('PATH') or os.defpath)


def mic_muted(pactl):
    """Is the default source muted? None when it cannot be told."""
    if not pactl:
        return None
    try:
        out = subprocess.run([pactl, 'get-source-mute', '@DEFAULT_SOURCE@'], capture_output=True,
                             text=True, timeout=2, stdin=subprocess.DEVNULL).stdout
    except (OSError, subprocess.SubprocessError):
        return None
    out = out.strip().lower()
    if not out.startswith('mute:'):
        return None
    return out.split(':', 1)[1].strip() in ('yes', 'true', '1')


def video_nodes():
    """The camera capture nodes (/dev/videoN), without the V4L metadata
    nodes: a node with index 1 or more beside an index 0 node of the same
    device (a UVC camera's second node carries only metadata)."""
    try:
        names = [n for n in os.listdir(DEV) if n.startswith('video') and n[5:].isdigit()]
    except OSError:
        return []
    info = {}
    for name in names:
        base = os.path.join(SYS, 'class', 'video4linux', name)
        index = read_text(os.path.join(base, 'index')).strip()
        link = os.path.join(base, 'device')
        info[name] = (index, os.path.realpath(link) if os.path.exists(link) else None)
    out = []
    for name, (index, parent) in info.items():
        if index not in ('', '0') and parent and any(
                o != name and p == parent and i == '0' for o, (i, p) in info.items()):
            continue
        out.append(os.path.join(DEV, name))
    return sorted(out, key=lambda p: int(p.rsplit('video', 1)[1]))


def camera_users(nodes):
    """[(pid, command)] of our own processes that have a camera open. Other
    users' processes cannot be seen (and are not yours)."""
    targets = set(nodes)
    if not targets:
        return []
    uid, me, found = os.getuid(), os.getpid(), []
    try:
        pids = os.listdir(PROC)
    except OSError:
        return found
    for pid in pids:
        if not pid.isdigit() or int(pid) == me:
            continue
        base = os.path.join(PROC, pid)
        try:
            if os.stat(base).st_uid != uid:
                continue
            fds = os.listdir(os.path.join(base, 'fd'))
        except OSError:
            continue
        for fd in fds:
            try:
                if os.readlink(os.path.join(base, 'fd', fd)) in targets:
                    found.append((int(pid), proc_comm(pid) or '?'))
                    break
            except OSError:
                continue
    return sorted(found)


def notify_dnd():
    """Is NIRUNOTIFY's do not disturb on, without critical notifications
    breaking through it (critical_ignore_dnd)? Asked on its control socket."""
    path = os.path.join(RUNTIME, 'nirunotify-%d.sock' % os.getuid())
    if not os.path.exists(path):
        return False
    reply = b''
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
            sock.settimeout(0.3)
            sock.connect(path)
            sock.sendall(b'dnd status\n')
            while len(reply) < 256:
                chunk = sock.recv(256)
                if not chunk:
                    break
                reply += chunk
    except OSError:
        return False
    if b'dnd on' not in reply:
        return False
    cfg = read_toml(os.path.join(CONFIG_HOME, 'nirunotify', 'config.toml')) or {'': {}}
    return cfg[''].get('critical_ignore_dnd') is not True


# ── inotify, through the C library (no module needed) ───────────────────────
IN_CLOSE_WRITE, IN_CLOSE_NOWRITE, IN_OPEN, IN_MOVED_TO = 0x8, 0x10, 0x20, 0x80
IN_CREATE, IN_DELETE, IN_IGNORED = 0x100, 0x200, 0x8000


class Inotify:
    def __init__(self):
        import ctypes
        import ctypes.util
        self.libc = ctypes.CDLL(ctypes.util.find_library('c') or None, use_errno=True)
        self.fd = self.libc.inotify_init1(os.O_NONBLOCK | os.O_CLOEXEC)
        if self.fd < 0:
            raise OSError(ctypes.get_errno(), 'inotify_init1')

    def add(self, path, mask):
        wd = self.libc.inotify_add_watch(self.fd, os.fsencode(path), mask)
        return wd if wd >= 0 else None

    def remove(self, wd):
        self.libc.inotify_rm_watch(self.fd, wd)

    def read(self):
        """[(wd, mask, name)] of what happened."""
        out = []
        while True:
            try:
                data = os.read(self.fd, 65536)
            except (BlockingIOError, InterruptedError):
                return out
            if not data:
                return out
            i = 0
            while i + 16 <= len(data):
                wd, mask, _cookie, size = struct.unpack_from('iIII', data, i)
                name = data[i + 16:i + 16 + size].split(b'\0', 1)[0].decode(errors='replace')
                out.append((wd, mask, name))
                i += 16 + size

    def close(self):
        try:
            os.close(self.fd)
        except OSError:
            pass


# ── D-Bus messages from `dbus-monitor --binary` ──────────────────────────────
class DBusError(Exception):
    pass


_ALIGN = {'y': 1, 'g': 1, 'v': 1, 'n': 2, 'q': 2, 'b': 4, 'i': 4, 'u': 4, 'h': 4,
          's': 4, 'o': 4, 'a': 4, 'x': 8, 't': 8, 'd': 8, '(': 8, '{': 8}
_FIXED = {'n': ('h', 2), 'q': ('H', 2), 'b': ('I', 4), 'i': ('i', 4), 'u': ('I', 4),
          'h': ('I', 4), 'x': ('q', 8), 't': ('Q', 8), 'd': ('d', 8)}


def _type_end(sig, i):
    """The index just after the single complete type at SIG[i]."""
    if i >= len(sig):
        raise DBusError('signature ends early')
    c = sig[i]
    if c == 'a':
        return _type_end(sig, i + 1)
    if c in '({':
        close = ')' if c == '(' else '}'
        j = i + 1
        while j < len(sig) and sig[j] != close:
            j = _type_end(sig, j)
        if j >= len(sig):
            raise DBusError('unbalanced signature')
        return j + 1
    if c not in _ALIGN:
        raise DBusError('unknown type %r' % c)
    return i + 1


class _Unmarshal:
    def __init__(self, data, little, pos=0):
        self.d, self.p, self.e = data, pos, '<' if little else '>'

    def align(self, n):
        self.p = (self.p + n - 1) // n * n
        if self.p > len(self.d):
            raise DBusError('message too short')

    def fixed(self, fmt, size):
        self.align(size)
        if self.p + size > len(self.d):
            raise DBusError('message too short')
        v = struct.unpack_from(self.e + fmt, self.d, self.p)[0]
        self.p += size
        return v

    def text(self, size):
        if self.p + size + 1 > len(self.d):
            raise DBusError('message too short')
        v = self.d[self.p:self.p + size].decode('utf-8', errors='replace')
        self.p += size + 1
        return v

    def value(self, sig, i=0):
        """(value, index after its type)."""
        c = sig[i]
        if c == 'y':
            if self.p >= len(self.d):
                raise DBusError('message too short')
            self.p += 1
            return self.d[self.p - 1], i + 1
        if c in _FIXED:
            fmt, size = _FIXED[c]
            return self.fixed(fmt, size), i + 1
        if c in 'so':
            return self.text(self.fixed('I', 4)), i + 1
        if c == 'g':
            size, _ = self.value('y')
            return self.text(size), i + 1
        if c == 'v':
            inner, _ = self.value('g')
            if not inner or _type_end(inner, 0) != len(inner):
                raise DBusError('bad variant')
            return self.value(inner)[0], i + 1
        if c == 'a':
            size = self.fixed('I', 4)
            end = _type_end(sig, i + 1)
            self.align(_ALIGN[sig[i + 1]])
            stop = self.p + size
            if stop > len(self.d):
                raise DBusError('array too long')
            if sig[i + 1] == 'y':  # bytes (an icon): no loop over them
                self.p = stop
                return self.d[stop - size:stop], end
            items = []
            while self.p < stop:
                items.append(self.value(sig, i + 1)[0])
            return items, end
        if c in '({':
            self.align(8)
            close = ')' if c == '(' else '}'
            j, items = i + 1, []
            while sig[j] != close:
                v, j = self.value(sig, j)
                items.append(v)
            return tuple(items), j + 1
        raise DBusError('unknown type %r' % c)


def dbus_split(buf):
    """Split whole messages off BUF: ([(header fields, body bytes, little)], rest)."""
    out = []
    while len(buf) >= 16:
        if buf[0:1] not in (b'l', b'B'):
            raise DBusError('not a D-Bus message stream')
        little = buf[0:1] == b'l'
        e = '<' if little else '>'
        body_len = struct.unpack_from(e + 'I', buf, 4)[0]
        fields_len = struct.unpack_from(e + 'I', buf, 12)[0]
        head = (16 + fields_len + 7) // 8 * 8
        total = head + body_len
        if total > 64 * 1024 * 1024:
            raise DBusError('message too large')
        if len(buf) < total:
            break
        try:
            fields = dict(_Unmarshal(buf[:head], little, 12).value('a(yv)')[0])
        except (DBusError, IndexError, TypeError, ValueError):
            fields = {}
        out.append((buf[1], fields, buf[head:total], little))
        buf = buf[total:]
    return out, buf


def notify_call(kind, fields, body, little):
    """(app, summary, urgency) of an org.freedesktop.Notifications.Notify
    call, or None for anything else."""
    if kind != 1 or fields.get(3) != 'Notify' or fields.get(2) != 'org.freedesktop.Notifications':
        return None
    if fields.get(8) != 'susssasa{sv}i':
        return None
    try:
        r = _Unmarshal(body, little)
        app = r.value('s')[0]
        r.value('u')
        r.value('s')
        summary = r.value('s')[0]
        r.value('s')
        r.value('as')
        hints = dict(r.value('a{sv}')[0])
    except (DBusError, IndexError, TypeError, ValueError):
        return None
    urgency = hints.get('urgency', 1)
    return app, summary, urgency if isinstance(urgency, int) else 1


def flash_kind(app, summary, urgency):
    """'vma' for a VMA from NIRUTODAY (it fetches only your county's), 'critical'
    for another critical notification, None for the rest."""
    if urgency != 2:
        return None
    if app == 'NIRUTODAY' and summary.startswith('VMA'):
        return 'vma'
    return 'critical'


class Bytes:
    """A child's binary output, read without blocking."""
    def __init__(self, proc):
        self.proc, self.fd, self.buf = proc, proc.stdout.fileno(), b''

    def read(self):
        try:
            chunk = os.read(self.fd, 65536)
        except BlockingIOError:
            return b''
        return None if not chunk else chunk


def watcher_state_path():
    return os.path.join(RUNTIME, 'nirux-keyboard-%d.json' % os.getuid())


def read_watcher_state():
    try:
        with open(watcher_state_path(), encoding='utf-8') as fh:
            data = json.load(fh)
        return data if isinstance(data, dict) else None
    except (OSError, ValueError):
        return None


# ── Watcher lock ─────────────────────────────────────────────────────────────
def watcher_pid():
    """The PID of the running watcher, or None."""
    try:
        fd = os.open(LOCK, os.O_RDONLY | os.O_CLOEXEC | os.O_NOFOLLOW)
    except OSError:
        return None
    try:
        try:
            fcntl.flock(fd, fcntl.LOCK_SH | fcntl.LOCK_NB)
        except OSError:
            text = os.read(fd, 64).decode(errors='replace').split()
            return int(text[0]) if text and text[0].isdigit() else -1
        fcntl.flock(fd, fcntl.LOCK_UN)
        return None
    finally:
        os.close(fd)


def poke_watcher():
    pid = watcher_pid()
    if pid and pid > 0:
        try:
            os.kill(pid, signal.SIGUSR1)
            return True
        except OSError:
            return False
    return False


# ── Commands ─────────────────────────────────────────────────────────────────
def rule_installed():
    return os.path.isfile(RULE)


def open_hint(dev, err):
    if isinstance(err, PermissionError):
        if rule_installed():
            return 'no access to %s yet; unplug and replug the keyboard, or log out and in' % dev.node
        return 'no access to %s; run nirux update once to install the keyboard rule' % dev.node
    return 'cannot use %s: %s' % (dev.node, err.strerror or err)


def survey(cfg, accent, with_values=True):
    out = []
    for dev in find_devices():
        entry = {'device': dev.node, 'hidraw': dev.name, 'vendor': '%04x' % dev.vid,
                 'product': '%04x' % dev.pid, 'name': dev.product, 'serial': dev.uniq,
                 'access': os.access(dev.node, os.R_OK | os.W_OK), 'protocol': None,
                 'lighting': None, 'channel': None, 'values': None, 'note': None}
        try:
            dev.probe()
            entry['protocol'] = dev.protocol
            entry['lighting'] = dev.kind
            entry['channel'] = dev.channel
            if not dev.kind:
                entry['note'] = 'no lighting that VIA can set (no rgb_matrix, rgblight or backlight)'
            elif with_values:
                values = dev.read()
                values['effect_name'] = dev.effect_name(values['effect'])
                entry['values'] = values
                entry['effects'] = 'keychron' if dev.effects() is KEYCHRON else dev.kind
        except Silent:
            entry['note'] = 'no answer (a wireless receiver answers only while its keyboard is connected through it)'
        except OSError as err:
            entry['note'] = open_hint(dev, err)
        finally:
            dev.close()
        out.append((dev, entry))
    return out


def cmd_status(args):
    cfg = Config()
    name, accent = theme_accent()
    h, s = led_color(accent)
    mode = current_mode(cfg)
    paused = os.path.exists(PAUSED)
    pid = watcher_pid()
    devices = survey(cfg, accent)
    keychron = any(dev.keychron and e['lighting'] for dev, e in devices)
    light = reason = None
    if keychron and cfg.enabled:
        seen = read_watcher_state() if pid else None
        if seen and seen.get('keychron') and seen.get('pid') == pid:
            light, reason = seen.get('light'), seen.get('reason')
        elif paused:
            light, reason = 'off', MODE_REASONS['off']
        else:
            status = status_now(cfg)
            light = light_from(mode, status, cfg)
            reason = status.get(light) or MODE_REASONS.get(light, light)
    if '--json' in args:
        print(json.dumps({
            'enabled': cfg.enabled, 'follow_modes': cfg.follow_modes, 'off': paused,
            'mode': mode, 'light': light, 'reason': reason,
            'status_lights': {'keychron': keychron, 'switches': cfg.switch,
                              'flash_gap': cfg.flash_gap},
            'theme': name, 'accent': accent, 'hue': h, 'saturation': s,
            'watcher': {'running': bool(pid), 'pid': pid if pid and pid > 0 else None},
            'rule': {'installed': rule_installed(), 'path': RULE},
            'config': {'path': CONFIG, 'problems': cfg.problems},
            'devices': [e for _, e in devices]}, indent=2))
        return 0
    state = 'off (nirux keyboard theme turns it back on)' if paused else (
        'on, following NIRUX' if cfg.enabled else 'disabled in %s' % CONFIG)
    print('Keyboard lighting: %s' % state)
    print('Mode: %s%s' % (mode, '' if cfg.follow_modes else ' (follow_modes = false)'))
    if light:
        print('Light: %s (%s)' % (light, reason))
    elif cfg.enabled and not keychron:
        print('Status lights: only with a Keychron keyboard (none connected)')
    print('Theme: %s, accent #%s, keyboard hue %d saturation %d' % (name, accent, h, s))
    print('Watcher: %s' % ('running (pid %d)' % pid if pid and pid > 0 else 'running' if pid else 'not running'))
    print('Rule: %s' % ('installed' if rule_installed() else 'missing (run nirux update)'))
    for problem in cfg.problems:
        print('Config: %s' % problem)
    if not devices:
        print('No VIA keyboard found.')
    for dev, e in devices:
        print('')
        print(dev.label)
        if e['protocol'] is not None:
            print('  VIA protocol %d, lighting %s' % (e['protocol'], e['lighting'] or 'none'))
        v = e['values']
        if v:
            line = '  brightness %d, effect %d %s' % (v['brightness'], v['effect'], v['effect_name'])
            if 'speed' in v:
                line += ', speed %d, hue %d, saturation %d' % (v['speed'], v['hue'], v['saturation'])
            print(line)
        if e['note']:
            print('  %s' % e['note'])
    return 0


def each_device(action):
    """Run ACTION(dev) on every VIA keyboard with lighting; returns how many."""
    done = 0
    for dev in find_devices():
        try:
            dev.probe()
            if not dev.kind:
                say('%s: no lighting that VIA can set' % dev.label)
                continue
            action(dev)
            done += 1
        except Silent:
            pass
        except OSError as err:
            say('%s: %s' % (dev.label, open_hint(dev, err)))
        finally:
            dev.close()
    return done


def cmd_theme(args):
    cfg = Config()
    if not cfg.enabled:
        say('Keyboard lighting is disabled in %s.' % CONFIG)
        return 0
    try:
        os.unlink(PAUSED)
    except OSError:
        pass
    _, accent = theme_accent()

    def act(dev):
        arrival = dev.read()
        _, saved = apply_theme(dev, cfg, accent, arrival)
        say('%s: theme look%s' % (dev.label, ', saved' if saved else ''))
    n = each_device(act)
    if not poke_watcher():
        start_watcher()
    if not n:
        say('No VIA keyboard answered.')
    return 0


def cmd_off(args):
    os.makedirs(STATE, exist_ok=True)
    with open(PAUSED, 'w', encoding='utf-8') as fh:
        fh.write('off\n')

    def act(dev):
        dev.write(OFF)
        say('%s: off' % dev.label)
    each_device(act)
    poke_watcher()
    return 0


def cmd_set(args):
    spec, save = {}, False
    i = 0
    while i < len(args):
        a = args[i]
        if a == '--save':
            save = True
        elif a in ('--color', '--colour', '--effect', '--brightness', '--speed') and i + 1 < len(args):
            value = args[i + 1]
            i += 1
            key = 'color' if a.startswith('--col') else a[2:]
            if key in ('brightness', 'speed'):
                if not value.isdigit() or int(value) > 255:
                    die('%s takes 0 to 255' % a, 2)
                spec[key] = int(value)
            elif key == 'color':
                if value not in ('theme', 'accent') and not parse_hex(value):
                    die('--color takes a hex colour (RRGGBB) or theme', 2)
                spec[key] = 'theme' if value == 'accent' else value
            else:
                spec[key] = value
        else:
            die('usage: nirux keyboard set [--color RRGGBB|theme] [--effect NAME|N] '
                '[--brightness 0-255] [--speed 0-255] [--save]', 2)
        i += 1
    if not spec:
        die('nirux keyboard set needs at least one of --color, --effect, --brightness, --speed', 2)
    spec.setdefault('color', 'keep')
    _, accent = theme_accent()

    def act(dev):
        look, notes = resolve(dev, spec, accent)
        for note in notes:
            say('%s: %s' % (dev.label, note))
        dev.write(look)
        if save:
            dev.save()
        say('%s: set%s' % (dev.label, ' and saved' if save else ''))
    if not each_device(act):
        say('No VIA keyboard answered.')
        return 1
    return 0


def cmd_mode(args):
    if len(args) != 1 or args[0] not in LOOKS:
        die('usage: nirux keyboard mode %s' % '|'.join(LOOKS), 2)
    cfg = Config()
    _, accent = theme_accent()
    name = args[0]

    def act(dev):
        if name in STATUS + FLASHES and not dev.keychron:
            say('%s: the %s light is for Keychron keyboards only' % (dev.label, name))
            return
        if name in FLASHES:
            before = dev.read()
            for spec, seconds in flash_frames(name, cfg):
                dev.write(resolve(dev, spec, accent)[0], dev.last)
                time.sleep(seconds)
            dev.write(before)
            say('%s: %s flash (shown once)' % (dev.label, name))
            return
        look, notes = resolve(dev, cfg.looks[name], accent)
        for note in notes:
            say('%s: %s' % (dev.label, note))
        dev.write(look)
        say('%s: %s look (not saved)' % (dev.label, name))
    each_device(act)
    return 0


def cmd_effects(args):
    rows = []
    for dev in find_devices():
        try:
            dev.probe()
            rows.append({'device': dev.node, 'name': dev.product, 'lighting': dev.kind,
                         'effects': [{'number': i, 'name': n} for i, n in enumerate(dev.effects())]})
        except (Silent, OSError):
            continue
        finally:
            dev.close()
    if '--json' in args:
        print(json.dumps(rows, indent=2))
        return 0
    if not rows:
        print('No VIA keyboard answered.')
    for row in rows:
        print('%s (%s, %s):' % (row['name'], row['device'], row['lighting'] or 'no lighting'))
        for e in row['effects']:
            print('  %3d  %s' % (e['number'], e['name']))
    return 0


def start_watcher():
    """Start the session watcher in the background when this is a desktop
    session (an X display) and none runs; True when one runs now."""
    if watcher_pid():
        return True
    if not (ENV.get('DISPLAY') and SELF and xprop_command(True)):
        return False
    os.makedirs(STATE, exist_ok=True)
    logpath = os.path.join(STATE, 'keyboard.log')
    try:
        if os.path.getsize(logpath) > 256 * 1024:
            os.replace(logpath, logpath + '.old')
    except OSError:
        pass
    with open(logpath, 'a', encoding='utf-8') as logfh, open(os.devnull, 'rb') as null:
        subprocess.Popen([SELF, 'keyboard', 'watch'], stdin=null, stdout=logfh,
                         stderr=logfh, start_new_session=True, close_fds=True)
    return True


def cmd_hook(args):
    """From the theme hook (login, theme change, NIRUX update): tell the
    watcher, or start it, or apply the theme look once without a session."""
    cfg = Config()
    if poke_watcher() or not cfg.enabled:
        return 0
    if start_watcher():
        return 0
    if not os.path.exists(PAUSED):
        global QUIET
        QUIET = True
        return cmd_theme([])
    return 0


# ── The session watcher ──────────────────────────────────────────────────────
class Lines:
    def __init__(self, proc):
        self.proc, self.fd, self.buf = proc, proc.stdout.fileno(), b''

    def read(self):
        """New complete lines, or None at end of file."""
        try:
            chunk = os.read(self.fd, 4096)
        except BlockingIOError:
            return []
        if not chunk:
            return None
        self.buf += chunk
        *lines, self.buf = self.buf.split(b'\n')
        return [l.decode(errors='replace') for l in lines]


def spawn(cmd, binary=False, env=None):
    if not cmd:
        return None
    try:
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                stdin=subprocess.DEVNULL, close_fds=True, env=env)
    except OSError as err:
        log('cannot start %s: %s' % (cmd[0], err))
        return None
    os.set_blocking(proc.stdout.fileno(), False)
    return Bytes(proc) if binary else Lines(proc)


def stop_reader(reader):
    if not reader:
        return
    try:
        reader.proc.terminate()
        reader.proc.wait(timeout=1)
    except subprocess.TimeoutExpired:
        reader.proc.kill()
    except OSError:
        pass
    try:
        reader.proc.stdout.close()
    except OSError:
        pass


class Slot:
    def __init__(self, dev):
        self.dev = dev
        self.state = 'new'      # new, ok, silent, denied, nolight
        self.applied = None     # the look key last put on it
        self.arrival = None     # the values it showed when first seen
        self.retry = 0.0
        self.tries = 0


def status_reasons(reaper, muted, cameras):
    st = {}
    state, pid = reaper
    if state == 'recording':
        st['recording'] = 'REAPER (pid %d) is recording' % pid
    elif state == 'armed':
        st['armed'] = 'REAPER (pid %d) has a track armed' % pid
    if muted:
        st['mic'] = 'the default microphone is muted'
    if cameras:
        st['camera'] = 'a camera is in use by %s' % ', '.join(
            '%s (pid %d)' % (comm, pid) for pid, comm in cameras)
    return st


def status_now(cfg):
    """The status lights as they are now, asked directly (for `status`)."""
    reaper = reaper_state() if cfg.switch['recording_lamp'] else (None, None)
    muted = mic_muted(tool('pactl')) if cfg.switch['mic_lamp'] else None
    cameras = camera_users(video_nodes()) if cfg.switch['camera_lamp'] else []
    return status_reasons(reaper, muted, cameras)


MODE_REASONS = {'lock': 'the screen is locked', 'screensaver': 'the screensaver runs',
                'studio': 'studio mode is on', 'game': 'a NIRUX game runs',
                'normal': 'the theme look', 'off': 'nirux keyboard off'}


def holds(pid, targets):
    fd_dir = os.path.join(PROC, str(pid), 'fd')
    try:
        fds = os.listdir(fd_dir)
    except OSError:
        return False
    for fd in fds:
        try:
            if os.readlink(os.path.join(fd_dir, fd)) in targets:
                return True
        except OSError:
            continue
    return False


class Sensors:
    """The inputs of the status lights. They run only while a Keychron is
    connected and the keyboard lighting is on; without one, none of this
    starts and nothing costs anything."""

    def __init__(self, watcher):
        self.w = watcher
        self.running = None     # the switches they run with, or None
        self.ino = None
        self.wds = {}           # watch -> 'runtime', 'dev' or a camera node
        self.reaper = (None, None)
        self.pactl = None
        self.mic = None         # `pactl subscribe`
        self.mic_retry = 0.0
        self.mic_due = None
        self.mic_first = True
        self.mic_event = False
        self.muted = None
        self.bus = None         # `dbus-monitor --binary`
        self.bus_buf = b''
        self.bus_retry = None
        self.nodes = []
        self.cam_due = None
        self.cam_poll = False
        self.cameras = []

    def status(self):
        """{light: why it is on} for the status lights that are on now."""
        return status_reasons(self.reaper, self.muted, self.cameras)

    def sync(self, want, cfg, now):
        key = tuple(cfg.switch[k] for k in SWITCHES) if want else None
        if key == self.running:
            return
        self.stop()
        if key is not None:
            self.start(cfg, now)
            self.running = key

    def start(self, cfg, now):
        try:
            self.ino = Inotify()
        except (OSError, AttributeError) as err:
            self.ino = None
            log('no inotify (%s); the REAPER state and the cameras are looked at every %g s' % (err, TICK))
        parts = []
        if cfg.switch['recording_lamp']:
            if self.ino:
                wd = self.ino.add(RUNTIME, IN_CLOSE_WRITE | IN_MOVED_TO | IN_DELETE)
                if wd is not None:
                    self.wds[wd] = 'runtime'
            self.reaper = reaper_state()
            parts.append('REAPER')
        if cfg.switch['mic_lamp']:
            self.pactl = tool('pactl')
            self.mic_retry = now
            parts.append('mic' if self.pactl else 'mic (no pactl)')
        if cfg.switch['notification_flash']:
            self.bus_retry = now
            parts.append('notifications')
        if cfg.switch['camera_lamp']:
            self.watch_cameras()
            self.cam_due = now
            parts.append('camera')
        log('status lights on: %s' % (', '.join(parts) or 'all switched off'))

    def stop(self):
        if self.running is None:
            return
        stop_reader(self.mic)
        stop_reader(self.bus)
        if self.ino:
            self.ino.close()
        was = self.status()
        self.__init__(self.w)
        log('status lights off%s' % (' (%s)' % ', '.join(sorted(was)) if was else ''))

    def watch_cameras(self):
        for wd, what in list(self.wds.items()):
            if what != 'runtime':
                if self.ino:
                    self.ino.remove(wd)
                del self.wds[wd]
        self.nodes = video_nodes()
        self.cam_poll = self.ino is None
        if not self.ino:
            return
        wd = self.ino.add(DEV, IN_CREATE | IN_DELETE)
        if wd is not None:
            self.wds[wd] = 'dev'
        for node in self.nodes:
            wd = self.ino.add(node, IN_OPEN | IN_CLOSE_WRITE | IN_CLOSE_NOWRITE)
            if wd is None:
                self.cam_poll = True  # no read access to watch it: look every tick
            else:
                self.wds[wd] = node

    def fds(self):
        return [r for r in (self.ino.fd if self.ino else None,
                            self.mic.fd if self.mic else None,
                            self.bus.fd if self.bus else None) if r is not None]

    def deadlines(self):
        out = [d for d in (self.mic_due, self.cam_due) if d is not None]
        if self.running is not None:
            if self.pactl and not self.mic:
                out.append(self.mic_retry)
            if self.bus_retry is not None and not self.bus:
                out.append(self.bus_retry)
        return out

    def handle(self, ready, now):
        """Read what is ready; True when a light may have changed."""
        changed = False
        if self.ino and self.ino.fd in ready:
            rescan = camera = False
            state_name = os.path.basename(reaper_state_path())
            for wd, mask, name in self.ino.read():
                what = self.wds.get(wd)
                if what == 'runtime':
                    if name == state_name:
                        new = reaper_state()
                        if new != self.reaper:
                            self.reaper = new
                            changed = True
                elif what == 'dev':
                    if name.startswith('video'):
                        rescan = True
                elif what:
                    if mask & IN_IGNORED:
                        self.wds.pop(wd, None)
                    else:
                        camera = True
            if rescan:
                self.watch_cameras()
                camera = True
            if camera and self.cam_due is None:
                self.cam_due = now + CAMERA_SETTLE
        if self.mic and self.mic.fd in ready:
            lines = self.mic.read()
            if lines is None:
                stop_reader(self.mic)
                self.mic = None
                self.mic_retry = now + 5.0
                log('pactl subscribe ended; starting it again in 5 s')
            else:
                due = False
                for line in lines:
                    if ' on source #' in line:
                        self.mic_event = due = True
                    elif ' on server' in line:
                        due = True
                if due and self.mic_due is None:
                    self.mic_due = now + 0.1
        if self.bus and self.bus.fd in ready:
            chunk = self.bus.read()
            if chunk is None:
                stop_reader(self.bus)
                self.bus, self.bus_buf = None, b''
                self.bus_retry = now + 10.0
                log('dbus-monitor ended; starting it again in 10 s')
            elif chunk:
                self.bus_buf += chunk
                try:
                    messages, self.bus_buf = dbus_split(self.bus_buf)
                except DBusError as err:
                    log('dbus-monitor: %s; starting it again' % err)
                    stop_reader(self.bus)
                    self.bus, self.bus_buf, messages = None, b'', []
                    self.bus_retry = now + 1.0
                for kind, fields, body, little in messages:
                    call = notify_call(kind, fields, body, little)
                    flash = flash_kind(*call) if call else None
                    if flash == 'vma':
                        self.w.flash_request('vma', 'a VMA alert')
                    elif flash:
                        self.w.flash_request('critical', 'a critical notification from %s' % (call[0] or 'an app'))
        return changed

    def bus_env(self):
        env = dict(ENV)
        if env.get('DBUS_SESSION_BUS_ADDRESS'):
            return env
        bus = os.path.join(RUNTIME, 'bus')
        if os.path.exists(bus):
            env['DBUS_SESSION_BUS_ADDRESS'] = 'unix:path=' + bus
            return env
        return None

    def poll(self, now):
        """Start what is due and ask what is due; True when a light may have changed."""
        if self.running is None:
            return False
        changed = False
        if self.pactl and not self.mic and now >= self.mic_retry:
            self.mic = spawn([self.pactl, 'subscribe'])
            if self.mic:
                self.mic_due, self.mic_first = now, True
            else:
                self.mic_retry = now + 30.0
        if self.bus_retry is not None and not self.bus and now >= self.bus_retry:
            monitor, env = tool('dbus-monitor'), self.bus_env()
            if not monitor or not env:
                log('no %s: no notification flashes' % ('dbus-monitor' if not monitor else 'session bus'))
                self.bus_retry = None
            else:
                self.bus = spawn([monitor, '--session', '--binary',
                                  "type='method_call',interface='org.freedesktop.Notifications',member='Notify'"],
                                 binary=True, env=env)
                self.bus_retry = None if self.bus else now + 30.0
        if self.mic_due is not None and now >= self.mic_due:
            self.mic_due = None
            muted = mic_muted(self.pactl)
            if muted is not None and muted != self.muted:
                if muted and not self.mic_first and self.mic_event:
                    self.w.flash_request('mic', 'the microphone was muted')
                self.muted = muted
                changed = True
            self.mic_first = self.mic_event = False
        if self.cam_due is not None and now >= self.cam_due:
            self.cam_due = None
            users = camera_users(self.nodes)
            if users != self.cameras:
                log('camera %s' % ('in use: %s' % ', '.join('%s (pid %d)' % (c, p) for p, c in users)
                                   if users else 'free'))
                self.cameras = users
                changed = True
        return changed

    def tick(self, now):
        """Every few seconds: is REAPER still there, is the camera still held."""
        if self.running is None:
            return False
        changed = False
        if self.w.cfg.switch['recording_lamp']:
            new = reaper_state()
            if new != self.reaper:
                self.reaper = new
                changed = True
        if self.cam_poll:
            if self.cam_due is None:
                self.cam_due = now
        elif self.cameras and self.cam_due is None:
            # A close the inotify watch missed: check only the holders.
            targets = set(self.nodes)
            if not any(holds(pid, targets) for pid, _ in self.cameras):
                self.cam_due = now
        return changed


class Watcher:
    def __init__(self):
        self.cfg = Config()
        self.theme, self.accent = theme_accent()
        self.stamp = config_stamp()
        self.slots = {}
        self.ignored = set()
        self.studio = False
        # Until xprop has said whether studio mode is on (it answers at
        # once), no look is put on: a session in studio mode would otherwise
        # flash the theme look first.
        self.studio_wait = 0.0
        self.stop = False
        self.refresh = False
        self.mode = 'normal'
        self.light, self.reason = 'normal', MODE_REASONS['normal']
        self.flash = None
        self.last_flash = {}
        self.published = None
        self.next_tick = 0.0
        self.sensors = Sensors(self)
        self.paused = os.path.exists(PAUSED)
        self.clock = self._clock_gap()
        self.self_stamp = self._self_stamp()

    @staticmethod
    def _clock_gap():
        try:
            return time.clock_gettime(time.CLOCK_BOOTTIME) - time.monotonic()
        except (AttributeError, OSError):
            return 0.0

    @staticmethod
    def _self_stamp():
        if not SELF:
            return None
        try:
            real = os.path.realpath(SELF)
            st = os.stat(real)
            return (real, st.st_mtime_ns, st.st_size)
        except OSError:
            return None

    # Devices
    def scan(self):
        names = set(hidraw_names())
        self.ignored &= names
        for name in list(self.slots):
            if name not in names:
                self.drop(name)
        for name in names:
            if name not in self.slots and name not in self.ignored:
                self.add(name)

    def add(self, name, delay=0.0):
        dev = device_at(name)
        if not dev:
            self.ignored.add(name)
            return
        self.ignored.discard(name)
        old = self.slots.get(name)
        if old:
            old.dev.close()
        slot = Slot(dev)
        slot.retry = time.monotonic() + delay
        self.slots[name] = slot

    def drop(self, name):
        slot = self.slots.pop(name, None)
        if slot:
            slot.dev.close()
            if slot.state == 'ok':
                log('%s went away' % slot.dev.label)
            # A keyboard that leaves its cable may come back through its
            # receiver: ask the silent ones again soon.
            for other in self.slots.values():
                if other.state == 'silent':
                    other.retry = time.monotonic() + 1.5
                    other.tries = 0

    def service(self, slot, now):
        """Probe a new or silent device when it is due; True when usable."""
        if slot.state == 'ok':
            return True
        if slot.state == 'nolight' or now < slot.retry:
            return False
        dev = slot.dev
        try:
            dev.probe()
        except Silent:
            dev.close()
            slot.state = 'silent'
            slot.tries += 1
            slot.retry = now + min(60.0, 3.0 * slot.tries)
            return False
        except PermissionError:
            dev.close()
            slot.state = 'denied'
            slot.tries += 1
            slot.retry = now + (2.0 if slot.tries < 10 else 60.0)
            if slot.tries == 1:
                log('%s: no access (is the NIRUX keyboard rule installed?)' % dev.label)
            return False
        except OSError:
            dev.close()
            self.slots.pop(dev.name, None)
            return False
        if not dev.kind:
            slot.state = 'nolight'
            log('%s: VIA %d, no lighting that VIA can set' % (dev.label, dev.protocol))
            dev.close()
            return False
        try:
            slot.arrival = dev.read()
        except (Silent, OSError):
            dev.close()
            slot.state = 'silent'
            slot.retry = now + 3.0
            return False
        slot.state = 'ok'
        slot.applied = None
        log('%s: VIA %d, %s%s' % (dev.label, dev.protocol, dev.kind,
                                  ', status lights' if dev.keychron else ''))
        return True

    def keychron(self):
        return any(s.state == 'ok' and s.dev.keychron for s in self.slots.values())

    # Looks
    def target(self, slot):
        if self.paused:
            return 'off', OFF
        name = self.mode
        if slot.dev.keychron:
            if self.flash:
                spec = self.flash['frames'][self.flash['i']][0]
                look, _ = resolve(slot.dev, spec, self.accent)
                return 'flash-%s-%d' % (self.flash['kind'], self.flash['i']), look
            name = self.light
        look, _ = resolve(slot.dev, self.cfg.looks[name], self.accent)
        return name, look

    def apply(self, slot):
        dev = slot.dev
        name, look = self.target(slot)
        key = [name, self.accent] + look_key(look)
        if key == slot.applied:
            return
        try:
            if name == 'normal':
                sent, saved = apply_theme(dev, self.cfg, self.accent, slot.arrival)
                slot.arrival = None
                log('%s: theme look (%d changes%s)' % (dev.label, sent, ', saved' if saved else ''))
            elif name.startswith('flash-'):
                dev.write(look, dev.last)  # quick: the values are known
            else:
                sent = dev.write(look)
                log('%s: %s look (%d changes)' % (dev.label, name, sent))
            slot.applied = key
        except Silent:
            slot.state = 'silent'
            slot.retry = time.monotonic() + 3.0
            dev.close()
        except OSError:
            dev.close()
            self.slots.pop(dev.name, None)

    def relight(self):
        if not self.cfg.enabled or time.monotonic() < self.studio_wait:
            return
        for slot in list(self.slots.values()):
            if slot.state == 'ok':
                self.apply(slot)

    def update_light(self):
        status = self.sensors.status() if self.sensors.running is not None else {}
        light = light_from(self.mode, status, self.cfg)
        self.light = light
        self.reason = status.get(light) or MODE_REASONS.get(light, light)
        self.publish()

    def publish(self):
        """What the Keychron shows, for `nirux keyboard status`."""
        light, reason = self.light, self.reason
        if self.paused:
            light, reason = 'off', MODE_REASONS['off']
        if self.flash:
            light, reason = 'flash', '%s flash: %s' % (self.flash['kind'], self.flash['why'])
        data = {'light': light, 'reason': reason, 'mode': self.mode,
                'keychron': self.sensors.running is not None,
                'status': self.sensors.status(), 'pid': os.getpid()}
        if data == self.published:
            return
        self.published = data
        path = watcher_state_path()
        try:
            tmp = path + '.%d' % os.getpid()
            with open(tmp, 'w', encoding='utf-8') as fh:
                json.dump(data, fh, sort_keys=True)
            os.replace(tmp, path)
        except OSError:
            pass

    def flash_request(self, kind, why):
        """Start a flash on the Keychron, unless held back or too soon."""
        now = time.monotonic()
        if not self.cfg.enabled or self.paused or self.sensors.running is None:
            return
        if not self.cfg.lamp('mic-flash' if kind == 'mic' else kind):
            return
        if not flash_allowed(kind, self.light):
            log('%s flash held back (%s): %s' % (kind, self.light, why))
            return
        if kind == 'critical' and notify_dnd():
            log('critical flash held back (do not disturb): %s' % why)
            return
        gap = {'vma': VMA_GAP, 'critical': self.cfg.flash_gap, 'mic': MIC_GAP}[kind]
        last = [self.last_flash.get(kind)]
        if kind == 'critical':
            last.append(self.last_flash.get('vma'))
        last = [t for t in last if t is not None]
        if last and now - max(last) < gap:
            log('%s flash skipped (rate limit): %s' % (kind, why))
            return
        if self.flash and (kind != 'vma' or self.flash['kind'] == 'vma'):
            log('%s flash skipped (another flash runs): %s' % (kind, why))
            return
        frames = flash_frames(kind, self.cfg)
        self.last_flash[kind] = now
        self.flash = {'kind': kind, 'why': why, 'frames': frames, 'i': 0, 'next': now + frames[0][1]}
        log('%s flash: %s' % (kind, why))
        self.publish()
        self.relight()

    def step_flash(self, now):
        if not self.flash or now < self.flash['next']:
            return
        self.flash['i'] += 1
        if self.flash['i'] >= len(self.flash['frames']):
            self.flash = None
        else:
            self.flash['next'] = now + self.flash['frames'][self.flash['i']][1]
        self.publish()
        self.relight()

    def reload(self):
        self.cfg = Config()
        self.theme, self.accent = theme_accent()
        self.paused = os.path.exists(PAUSED)
        self.stamp = config_stamp()

    def check_self(self):
        now = self._self_stamp()
        if self.self_stamp and now and now != self.self_stamp:
            return True
        return False

    def run(self):
        sig_r, sig_w = os.pipe()
        os.set_blocking(sig_w, False)
        os.set_blocking(sig_r, False)
        signal.set_wakeup_fd(sig_w)

        def on_signal(num, _frame):
            if num == signal.SIGUSR1:
                self.refresh = True
            else:
                self.stop = True
        for num in (signal.SIGUSR1, signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
            signal.signal(num, on_signal)

        monitor_cmd = ENV.get('NIRUX_KB_MONITOR')
        monitor_cmd = shlex.split(monitor_cmd) if monitor_cmd else [
            'udevadm', 'monitor', '--udev', '--subsystem-match=hidraw']
        monitor = spawn(monitor_cmd)
        xprop = spawn(xprop_command(True))
        if xprop:
            self.studio_wait = time.monotonic() + 1.5
        log('watching (NIRUX %s, %s)' % (VERSION or '?', 'udev events' if monitor else 'polling'))
        self.scan()
        reexec = False
        while not self.stop:
            sensor_fds = self.sensors.fds()
            fds = [sig_r] + [r.fd for r in (monitor, xprop) if r] + sensor_fds
            now = time.monotonic()
            retries = [s.retry for s in self.slots.values()
                       if s.state in ('new', 'silent', 'denied')]
            deadlines = [self.next_tick] + retries + self.sensors.deadlines()
            if self.flash:
                deadlines.append(self.flash['next'])
            wait = max(0.01, min(deadlines) - now)
            try:
                ready = select.select(fds, [], [], wait)[0]
            except InterruptedError:
                ready = []
            heavy = False
            if sig_r in ready:
                heavy = True
                try:
                    os.read(sig_r, 64)
                except OSError:
                    pass
            if monitor and monitor.fd in ready:
                heavy = True
                lines = monitor.read()
                if lines is None:
                    log('udev monitor ended; polling instead')
                    monitor = None
                else:
                    for line in lines:
                        self.udev_line(line)
            if xprop and xprop.fd in ready:
                heavy = True
                lines = xprop.read()
                if lines is None:
                    log('the X display is gone; stopping')
                    break
                for line in lines:
                    self.studio = studio_from(line)
                    self.studio_wait = 0.0
            now = time.monotonic()
            changed = self.sensors.handle(ready, now) if any(fd in ready for fd in sensor_fds) else False
            if heavy or now >= self.next_tick or any(r <= now for r in retries):
                self.tick()
                self.next_tick = time.monotonic() + TICK
            elif self.sensors.poll(now) or changed:
                self.update_light()
                self.relight()
            self.step_flash(time.monotonic())
            if self.refresh:
                self.refresh = False
                self.reload()
                if self.check_self():
                    reexec = True
                    break
        for reader in (monitor, xprop):
            stop_reader(reader)
        self.sensors.stop()
        self.flash = None
        try:
            os.unlink(watcher_state_path())
        except OSError:
            pass
        if reexec and SELF:
            log('NIRUX was updated; restarting the watcher')
            for slot in self.slots.values():
                slot.dev.close()
            os.execv(SELF, [SELF, 'keyboard', 'watch'])
        # Leave the keyboard in the theme look, never dark.
        self.mode = self.light = 'normal'
        for slot in list(self.slots.values()):
            if slot.state == 'ok' and self.cfg.enabled:
                self.apply(slot)
            slot.dev.close()
        log('stopped')
        return 0

    def udev_line(self, line):
        parts = line.split()
        if len(parts) < 4 or parts[0] != 'UDEV':
            return
        action, path = parts[2], parts[3]
        name = path.rsplit('/', 1)[-1]
        if not name.startswith('hidraw'):
            return
        self.ignored.discard(name)
        if action == 'remove':
            self.drop(name)
        elif action in ('add', 'change', 'bind'):
            slot = self.slots.get(name)
            if action == 'add' or not slot or slot.state != 'ok':
                self.add(name, 0.2)

    def tick(self):
        now = time.monotonic()
        self.scan()
        gap = self._clock_gap()
        if gap - self.clock > 3.0:
            log('the computer woke up; applying the look again')
            for name in list(self.slots):
                self.add(name, 1.0)
        self.clock = gap
        new = config_stamp()
        if new != self.stamp:
            self.reload()
        if not self.cfg.enabled:
            self.sensors.sync(False, self.cfg, now)
            self.flash = None
            return
        if now < self.studio_wait:
            return
        usable = [s for s in list(self.slots.values()) if self.service(s, now)]
        self.sensors.sync(not self.paused and self.keychron(), self.cfg, now)
        if not usable:
            self.flash = None
            return
        self.sensors.tick(now)
        self.sensors.poll(now)
        self.mode = mode_from(running_names(watched_names(self.cfg)), self.studio, self.cfg)
        self.update_light()
        for slot in usable:
            if slot.state == 'ok':
                self.apply(slot)


def cmd_watch(args):
    if os.getuid() == 0:
        die('the keyboard watcher runs as the desktop user, not as root')
    os.makedirs(os.path.dirname(LOCK), exist_ok=True)
    fd = os.open(LOCK, os.O_RDWR | os.O_CREAT | os.O_CLOEXEC | os.O_NOFOLLOW, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return 0  # another watcher runs
    os.ftruncate(fd, 0)
    os.write(fd, ('%d\n' % os.getpid()).encode())
    try:
        with open('/proc/self/comm', 'w') as fh:
            fh.write('nirux-keyboard')
    except OSError:
        pass
    return Watcher().run()


def main(argv):
    global QUIET
    if '--quiet' in argv:
        QUIET = True
        argv = [a for a in argv if a != '--quiet']
    cmd = argv[0] if argv else 'status'
    args = argv[1:]
    table = {'status': cmd_status, 'theme': cmd_theme, 'on': cmd_theme, 'off': cmd_off,
             'set': cmd_set, 'mode': cmd_mode, 'effects': cmd_effects, 'hook': cmd_hook,
             'watch': cmd_watch}
    if cmd == '--json':
        cmd, args = 'status', ['--json'] + args
    if cmd not in table:
        die('usage: nirux keyboard [status|theme|on|off|set ...|mode MODE|effects] [--json]', 2)
    return table[cmd](args)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
NIRUX_KEYBOARD_PY
}
