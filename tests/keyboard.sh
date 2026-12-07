#!/bin/sh
# nirux keyboard: device detection from a fake sysfs tree, the VIA packet
# bytes, the HSV conversion, the theme look saved to the keyboard's flash only
# when it changed, the modes (screensaver, lock, studio, game) without a
# single flash write, hot-plug, a silent wireless receiver, a keyboard without
# lighting, and the udev rule. The keyboards are fakes: a pseudo-terminal in
# raw mode stands in for /dev/hidrawN and a small responder answers like QMK.
# The Keychron status lights (0.12.412): a fake REAPER state file and process,
# a fake `pactl subscribe`, notifications from a fake `dbus-monitor --binary`,
# a fake camera open, their priorities and rate limits, and a VIA keyboard
# that is not a Keychron, which must ignore all four.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
WATCH_PID=
cleanup() {
  [ -z "$WATCH_PID" ] || kill "$WATCH_PID" 2>/dev/null || :
  for f in "$T"/responder-*.pid; do [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null || :; done
  rm -rf "$T"
}
trap cleanup EXIT HUP INT TERM
fail() {
  printf 'FAIL: %s\n' "$1" >&2
  for f in watch watch2; do [ ! -f "$T/$f.log" ] || sed "s/^/  $f: /" "$T/$f.log" >&2; done
  exit 1
}
command -v python3 >/dev/null 2>&1 || { echo 'SKIP: python3 is missing'; exit 0; }

# The runtime directory is a fake /run/user/UID ($T/runuser stands in for
# /run/user), so a shell without XDG_RUNTIME_DIR (SSH) can be tried too.
UIDN=$(id -u)
RUNDIR=$T/runuser/$UIDN
# The watcher runs from a copy of nirux, so an update can be simulated.
mkdir -p "$T/prefix/bin"
cp "$SOURCE/nirux" "$T/prefix/bin/nirux"
export HOME="$T/home" XDG_RUNTIME_DIR="$RUNDIR" NIRUX_KB_SYSFS="$T/sys" NIRUX_KB_DEV="$T/dev"
export NIRUX_KB_PROC="$T/proc" NIRUX_KB_RULE="$T/rule" NIRUX_KB_TICK=0.2 NIRUX_KB_TIMEOUT=0.3
export NIRUX_KB_SELF="$T/prefix/bin/nirux" NIRUX_KB_XPROP='' NIRUX_KB_RUN_USER="$T/runuser" PATH=/usr/bin:/bin
unset XDG_CONFIG_HOME XDG_STATE_HOME DISPLAY
mkdir -p "$HOME/.config/niruwm" "$RUNDIR" "$T/dev" "$T/proc" "$T/sys/class/hidraw"
chmod 700 "$RUNDIR"
printf 'theme = "niru-nord"\n' > "$HOME/.config/niruwm/config.toml"
SAVED=$HOME/.local/state/nirux/keyboard-saved.json

# The Python program, for the unit checks.
sed -n "/<<'NIRUX_KEYBOARD_PY'$/,/^NIRUX_KEYBOARD_PY$/p" "$SOURCE/nirux" | sed '1d;$d' > "$T/kb.py"
[ -s "$T/kb.py" ] || fail 'the keyboard program is in nirux'

# A D-Bus Notify call as dbus-monitor --binary writes it (little endian).
cat > "$T/dbusmsg.py" <<'PY'
import struct, sys
class W:
    def __init__(self):
        self.b = bytearray()
    def pad(self, n):
        while len(self.b) % n:
            self.b.append(0)
    def u(self, v):
        self.pad(4); self.b += struct.pack('<I', v)
    def i(self, v):
        self.pad(4); self.b += struct.pack('<i', v)
    def y(self, v):
        self.b.append(v)
    def s(self, t):
        t = t.encode(); self.u(len(t)); self.b += t + b'\0'
    def g(self, t):
        t = t.encode(); self.y(len(t)); self.b += t + b'\0'
def message(app, summary, urgency):
    body = W()
    body.s(app); body.u(0); body.s(''); body.s(summary); body.s('body\nline')
    body.u(0)
    body.u(0); at = len(body.b) - 4; body.pad(8); start = len(body.b)
    if urgency is not None:
        body.pad(8); body.s('urgency'); body.g('y'); body.y(urgency)
    body.pad(8); body.s('desktop-entry'); body.g('s'); body.s('x')
    struct.pack_into('<I', body.b, at, len(body.b) - start)
    body.i(-1)
    f = W()
    f.b += b'l\x01\x00\x01'; f.u(len(body.b)); f.u(7); f.u(0)
    fstart = len(f.b)
    for code, sig, val in ((1, 'o', '/org/freedesktop/Notifications'),
                           (2, 's', 'org.freedesktop.Notifications'),
                           (3, 's', 'Notify'), (8, 'g', 'susssasa{sv}i')):
        f.pad(8); f.y(code); f.g(sig)
        if sig == 'g':
            f.g(val)
        else:
            f.s(val)
    struct.pack_into('<I', f.b, 12, len(f.b) - fstart)
    f.pad(8)
    return bytes(f.b) + bytes(body.b)
if __name__ == '__main__':
    out = b''
    for spec in sys.argv[1:]:
        app, summary, urgency = spec.split('|')
        out += message(app, summary, None if urgency == '-' else int(urgency))
    sys.stdout.buffer.write(out)
PY

# 1. Units: the descriptor test, HSV, the accent, effect names, config.
python3 -I - "$T/kb.py" "$SOURCE/keyboard.example.toml" <<'PY' || fail 'unit checks'
import importlib.util, os, sys
spec = importlib.util.spec_from_file_location('kb', sys.argv[1])
kb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kb)
# QMK raw HID: Usage Page (0xFF60), Usage (0x61), Collection, ...
via = bytes.fromhex('0660ff0961a101097515002600ff95208102096215002600ff95209102c0')
boot = bytes.fromhex('05010906a101050719e029e71500250175019508810295017508810305081901'
                     '290595057501910295017503910395067508150025650507190029658100c0')
assert kb.is_via(via), 'VIA descriptor'
assert not kb.is_via(boot), 'boot keyboard descriptor'
assert kb.is_via(bytes.fromhex('0b610060ffa101c0')), 'extended usage'
assert not kb.is_via(bytes.fromhex('0660ff0962a101c0')), 'other vendor usage'
assert kb.rgb_to_hsv((255, 0, 0)) == (0, 255, 255)
assert kb.rgb_to_hsv((0, 255, 0)) == (85, 255, 255)
assert kb.rgb_to_hsv((0, 0, 255)) == (171, 255, 255)
assert kb.rgb_to_hsv((255, 255, 255)) == (0, 0, 255)
assert kb.rgb_to_hsv((0, 0, 0)) == (0, 0, 0)
assert kb.rgb_to_hsv((128, 64, 0))[0] == 21
# Theme accents: grey becomes the NIRUX amber, pale ones are lifted.
assert kb.led_color('5a5a60') == kb.led_color('e8a848') == (26, 216), kb.led_color('5a5a60')
assert kb.led_color('88c0d0') == (137, 172), kb.led_color('88c0d0')
assert kb.led_color('a63d2f') == (5, 219), kb.led_color('a63d2f')
assert kb.led_color('ff0000') == (0, 255)
# Effect names on a Keychron and on another QMK keyboard.
d = kb.Device('hidraw1', 0x3434, 0x1611, '', 'K1')
d.kind = 'rgb_matrix'
assert d.effect_number('breathing') == (2, None)
assert d.effect_number('Cycle Left Right') == (5, None)
assert d.effect_number('rainbow') == (5, None)
assert d.effect_number(7) == (7, None)
g = kb.Device('hidraw2', 0xfeed, 0x0001, '', 'Other')
g.kind = 'rgb_matrix'
n, note = g.effect_number('breathing')
assert n == 1 and note, 'unknown effects fall back to solid'
# The configuration: defaults, inheritance, bad values reported.
cfgdir = os.path.join(os.environ['HOME'], '.config', 'nirux')
os.makedirs(cfgdir, exist_ok=True)
with open(os.path.join(cfgdir, 'keyboard.toml'), 'w') as fh:
    fh.write('[keyboard]\nfollow_modes = true # c\n[keyboard.theme]\neffect = "breathing"\nbrightness = 90\n'
             '[keyboard.lock]\nbrightness = 12\n[keyboard.game]\nspeed = 300\nwobble = 1\n[colour]\n')
c = kb.Config()
assert c.looks['normal']['brightness'] == 90 and c.looks['normal']['effect'] == 'breathing'
assert c.looks['lock'] == {'color': 'theme', 'effect': 'breathing', 'brightness': 12, 'speed': 64}, c.looks['lock']
assert c.looks['studio']['effect'] == 'solid'
assert any('speed in [keyboard.game]' in p for p in c.problems) and any('wobble' in p for p in c.problems), c.problems
assert any('[colour]' in p for p in c.problems), c.problems
os.unlink(os.path.join(cfgdir, 'keyboard.toml'))
# The example file: valid, and the same as having no file.
with open(sys.argv[2]) as src, open(os.path.join(cfgdir, 'keyboard.toml'), 'w') as fh:
    fh.write(src.read())
c = kb.Config()
assert c.problems == [], c.problems
example = (c.enabled, c.follow_modes, c.games, c.looks)
os.unlink(os.path.join(cfgdir, 'keyboard.toml'))
c = kb.Config()
assert example == (c.enabled, c.follow_modes, c.games, c.looks), 'example = defaults'
# Modes: the lock wins, then the screensaver, studio mode, a game.
c = kb.Config()
assert kb.mode_from({'nirulock', 'niruscreensaver'}, True, c) == 'lock'
assert kb.mode_from({'niruscreensaver', 'nirux-ii'}, True, c) == 'screensaver'
assert kb.mode_from({'nirux-ii'}, True, c) == 'studio'
assert kb.mode_from({'nirux-ii'}, False, c) == 'game'
assert kb.mode_from(set(), False, c) == 'normal'
assert kb.studio_from('_NIRUWM_STUDIO(UTF8_STRING) = "on"')
assert not kb.studio_from('_NIRUWM_STUDIO(UTF8_STRING) = "off"')
# Status lights: the lock, then recording, armed, mic, camera, then the modes.
st = {'recording': 'r', 'armed': 'a', 'mic': 'm', 'camera': 'c'}
assert kb.light_from('lock', st, c) == 'lock'
assert kb.light_from('screensaver', st, c) == 'recording'
assert kb.light_from('studio', {'armed': 'a', 'mic': 'm', 'camera': 'c'}, c) == 'armed'
assert kb.light_from('game', {'mic': 'm', 'camera': 'c'}, c) == 'mic'
assert kb.light_from('screensaver', {'camera': 'c'}, c) == 'camera'
assert kb.light_from('studio', {}, c) == 'studio'
assert kb.light_from('normal', {'camera': None}, c) == 'normal'
assert kb.PRIORITY[:7] == ('flash', 'lock', 'recording', 'armed', 'mic', 'camera', 'screensaver')
assert kb.flash_allowed('vma', 'recording') and kb.flash_allowed('vma', 'lock')
assert not kb.flash_allowed('critical', 'recording') and not kb.flash_allowed('mic', 'lock')
assert kb.flash_allowed('critical', 'armed') and kb.flash_allowed('critical', 'screensaver')
frames = kb.flash_frames('vma', c)
assert len(frames) == 6 and [f[0]['color'] for f in frames] == ['ff0000', 'ffffff'] * 3, frames
assert sum(t for _, t in frames) < 2.5
pulse = kb.flash_frames('critical', c)
assert pulse[0][0]['color'] == 'theme' and max(f[0]['brightness'] for f in pulse) == 255
assert sum(t for _, t in pulse) < 1.0
assert kb.flash_frames('mic', c)[0][0]['brightness'] == 255
# Switches: mic_glow off keeps the flash but not the glow.
with open(os.path.join(cfgdir, 'keyboard.toml'), 'w') as fh:
    fh.write('[keyboard]\nmic_glow = false\ncamera_lamp = false\nflash_gap = 1\nrecording_lamp = 3\n'
             '[keyboard.camera]\ncolor = "00ff00"\n')
c2 = kb.Config()
assert not c2.lamp('mic') and c2.lamp('mic-flash') and not c2.lamp('camera') and c2.lamp('recording')
assert c2.flash_gap == 10 and any('flash_gap' in p for p in c2.problems), c2.problems
assert any('recording_lamp must be true or false' in p for p in c2.problems), c2.problems
assert c2.looks['camera']['color'] == '00ff00' and c2.looks['camera']['brightness'] == 70
assert kb.light_from('normal', {'mic': 'm', 'camera': 'c'}, c2) == 'normal'
os.unlink(os.path.join(cfgdir, 'keyboard.toml'))
# Notifications: VMA from NIRUTODAY, other critical ones, the rest nothing.
assert kb.flash_kind('NIRUTODAY', 'VMA \u00b7 Uddevalla', 2) == 'vma'
assert kb.flash_kind('NIRUTODAY', 'SMHI: Storm', 2) == 'critical'
assert kb.flash_kind('Battery', 'Low', 2) == 'critical'
assert kb.flash_kind('NIRUTODAY', 'VMA \u00b7 x', 1) is None
sys.path.insert(0, os.path.dirname(sys.argv[1]))
import dbusmsg
blob = dbusmsg.message('NIRUTODAY', 'VMA \u00b7 Uddevalla', 2) + dbusmsg.message('App', 'Hi', None)
msgs, rest = kb.dbus_split(blob[:-3])
assert len(msgs) == 1 and len(rest) == len(blob) - 3 - len(dbusmsg.message('NIRUTODAY', 'VMA \u00b7 Uddevalla', 2))
msgs, rest = kb.dbus_split(blob)
assert rest == b'' and [kb.notify_call(*m) for m in msgs] == [('NIRUTODAY', 'VMA \u00b7 Uddevalla', 2), ('App', 'Hi', 1)]
try:
    kb.dbus_split(b'garbage that is not d-bus')
    raise AssertionError('garbage is refused')
except kb.DBusError:
    pass
# Do not disturb: asked on NIRUNOTIFY's socket; critical_ignore_dnd lets them through.
import socket, threading
sock_path = os.path.join(os.environ['XDG_RUNTIME_DIR'], 'nirunotify-%d.sock' % os.getuid())
srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
srv.bind(sock_path)
srv.listen(4)
def serve():
    for _ in range(2):
        conn, _a = srv.accept()
        conn.recv(64)
        conn.sendall(b'dnd on\n')
        conn.close()
threading.Thread(target=serve, daemon=True).start()
assert kb.notify_dnd()
os.makedirs(os.path.join(os.environ['HOME'], '.config', 'nirunotify'), exist_ok=True)
with open(os.path.join(os.environ['HOME'], '.config', 'nirunotify', 'config.toml'), 'w') as fh:
    fh.write('critical_ignore_dnd = true\n')
assert not kb.notify_dnd()
srv.close()
os.unlink(sock_path)
assert not kb.notify_dnd()
# The REAPER state: only with a live REAPER process of ours.
proc = os.environ['NIRUX_KB_PROC']
state = kb.reaper_state_path()
assert state == os.path.join(os.environ['XDG_RUNTIME_DIR'], 'nirux-reaper-%d.state' % os.getuid())
with open(state, 'w') as fh:
    fh.write('recording 777\n')
assert kb.reaper_state() == (None, 777), 'no such process: off'
os.makedirs(os.path.join(proc, '777'))
with open(os.path.join(proc, '777', 'comm'), 'w') as fh:
    fh.write('reaper\n')
assert kb.reaper_state() == ('recording', 777)
with open(os.path.join(proc, '777', 'comm'), 'w') as fh:
    fh.write('bash\n')
assert kb.reaper_state() == (None, 777), 'a reused pid is not REAPER'
with open(state, 'w') as fh:
    fh.write('garbage\n')
assert kb.reaper_state() == (None, None)
os.unlink(state)
import shutil as _sh
_sh.rmtree(os.path.join(proc, '777'))
PY

# 1b. The runtime directory without XDG_RUNTIME_DIR (a shell over SSH):
# /run/user/UID when it is the user's own 0700 directory, else /tmp.
python3 -I - "$T/kb.py" "$T/rtu" <<'PY' || fail 'runtime directory checks'
import importlib.util, os, sys
spec = importlib.util.spec_from_file_location('kb', sys.argv[1])
kb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kb)
base = sys.argv[2]
uid = os.getuid()
mine = os.path.join(base, str(uid))
env = os.environ
assert kb.runtime_dir() == env['XDG_RUNTIME_DIR'], 'XDG_RUNTIME_DIR wins'
del env['XDG_RUNTIME_DIR']
env['NIRUX_KB_RUN_USER'] = base
assert kb.runtime_dir() == '/tmp', 'no /run/user/UID: /tmp'
os.makedirs(mine, mode=0o755)
os.chmod(mine, 0o755)
assert kb.runtime_dir() == '/tmp', 'a directory others can read is not used'
os.chmod(mine, 0o700)
assert kb.runtime_dir() == mine, kb.runtime_dir()
os.rmdir(mine)
os.makedirs(os.path.join(base, 'real'), mode=0o700)
os.symlink(os.path.join(base, 'real'), mine)
assert kb.runtime_dir() == '/tmp', 'a symlink is not followed'
PY

# A fake keyboard: MODE is keychron (rgb_matrix on channel 3), silent (a
# receiver whose keyboard is away) or nolight (VIA without lighting).
cat > "$T/responder.py" <<'PY'
import json, os, pty, select, sys, tty
mode, link, state_path, log_path = sys.argv[1:5]
master, slave = pty.openpty()
tty.setraw(slave)
os.symlink(os.ttyname(slave), link + '.tmp')
os.replace(link + '.tmp', link)
state = {'brightness': 255, 'effect': 5, 'speed': 127, 'hue': 0, 'sat': 255}
eeprom = dict(state)
saves = 0
def dump():
    with open(state_path + '.tmp', 'w') as fh:
        json.dump({'ram': state, 'eeprom': eeprom, 'saves': saves}, fh)
    os.replace(state_path + '.tmp', state_path)
dump()
buf = b''
while True:
    select.select([master], [], [])
    try:
        buf += os.read(master, 1024)
    except OSError:
        continue
    while len(buf) >= 33:
        pkt, buf = buf[:33], buf[33:]
        with open(log_path, 'a') as fh:
            fh.write(pkt.hex() + '\n')
        if mode == 'silent':
            continue
        p = bytearray(pkt[1:])
        cmd = p[0]
        if cmd == 0x01:
            p[1], p[2] = 0, 12
        elif cmd in (0x07, 0x08, 0x09) and mode == 'keychron' and p[1] == 3:
            vid = p[2]
            if cmd == 0x08:
                if vid == 1: p[3] = state['brightness']
                elif vid == 2: p[3] = state['effect']
                elif vid == 3: p[3] = state['speed']
                elif vid == 4: p[3], p[4] = state['hue'], state['sat']
            elif cmd == 0x07:
                if vid == 1: state['brightness'] = p[3]
                elif vid == 2: state['effect'] = p[3]
                elif vid == 3: state['speed'] = p[3]
                elif vid == 4: state['hue'], state['sat'] = p[3], p[4]
            else:
                eeprom = dict(state)
                saves += 1
        else:
            p[0] = 0xFF
        os.write(master, bytes(p))
        dump()
PY

# fake_device NAME MODE VID PID PRODUCT [VIA]: a sysfs entry and a responder.
# The sysfs entry is built aside and moved in at once, as the kernel shows a
# complete one: the watcher scans sysfs every tick, and a half-written report
# descriptor once made it ignore a keyboard for good (a flaky "recording lamp").
fake_device() {
  rm -rf "$T/sys-new"
  d=$T/sys-new/$1/device
  mkdir -p "$d"
  if [ "${6:-via}" = via ]; then
    printf '0660ff0961a101097515002600ff95208102096215002600ff95209102c0' | python3 -c 'import sys; sys.stdout.buffer.write(bytes.fromhex(sys.stdin.read()))' > "$d/report_descriptor"
  else
    printf '05010906a101050719e029e7c0' | python3 -c 'import sys; sys.stdout.buffer.write(bytes.fromhex(sys.stdin.read()))' > "$d/report_descriptor"
  fi
  printf 'DRIVER=hid-generic\nHID_ID=0003:0000%s:0000%s\nHID_NAME=%s\nHID_PHYS=usb-0000:00:14.0-1/input1\nHID_UNIQ=\n' "$3" "$4" "$5" > "$d/uevent"
  mv "$T/sys-new/$1" "$T/sys/class/hidraw/$1"
  [ "${6:-via}" = via ] || return 0
  python3 -I "$T/responder.py" "$2" "$T/dev/$1" "$T/state-$1.json" "$T/packets-$1" &
  echo $! > "$T/responder-$1.pid"
  i=0
  while [ ! -e "$T/dev/$1" ] || [ ! -s "$T/state-$1.json" ]; do
    i=$((i + 1)); [ "$i" -lt 100 ] || fail "responder $1 did not start"; sleep 0.05
  done
}
unplug() {
  kill "$(cat "$T/responder-$1.pid")" 2>/dev/null || :
  rm -rf "$T/sys/class/hidraw/${1:?}" "$T/dev/${1:?}" "$T/responder-$1.pid"
}
state() { # NAME EXPRESSION over d (ram, eeprom, saves)
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$T/state-$1.json" "$2"
}
wait_for() { # DESCRIPTION NAME EXPRESSION VALUE
  i=0
  while [ "$(state "$2" "$3")" != "$4" ]; do
    i=$((i + 1)); [ "$i" -lt 60 ] || fail "$1: $3 is $(state "$2" "$3"), not $4"; sleep 0.1
  done
}
kb() { sh "$SOURCE/nirux" keyboard "$@"; }

fake_device hidraw16 keychron 3434 1611 'Keychron Keychron K1 Ultra 8K'
fake_device hidraw12 silent 3434 d028 'Keychron Keychron Ultra-Link 8K'
fake_device hidraw20 nolight feed 0001 'Example VIA Pad'
fake_device hidraw3 keychron 3434 1611 'Keychron Keychron K1 Ultra 8K' boot

# 2. Detection and status: the VIA interfaces only, values read, notes.
out=$(kb status --json)
printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
devs = {x["hidraw"]: x for x in d["devices"]}
assert sorted(devs) == ["hidraw12", "hidraw16", "hidraw20"], sorted(devs)
k = devs["hidraw16"]
assert k["name"] == "Keychron K1 Ultra 8K" and k["vendor"] == "3434" and k["product"] == "1611"
assert k["protocol"] == 12 and k["lighting"] == "rgb_matrix" and k["channel"] == 3, k
assert k["values"] == {"brightness": 255, "effect": 5, "speed": 127, "hue": 0, "saturation": 255, "effect_name": "cycle-left-right"}, k["values"]
assert "no answer" in devs["hidraw12"]["note"]
assert devs["hidraw20"]["lighting"] is None and "no lighting" in devs["hidraw20"]["note"]
assert d["theme"] == "niru-nord" and d["accent"] == "88c0d0" and (d["hue"], d["saturation"]) == (137, 172)
assert d["mode"] == "normal" and d["rule"]["installed"] is False
' || fail "status --json: $out"
kb status | grep -q 'Keychron K1 Ultra 8K (3434:1611' || fail 'status names the keyboard'
kb effects | grep -q '  2  breathing' || fail 'effects lists Keychron effects'

# 3. The packet bytes: a leading report id 0, then the VIA command, 33 bytes.
pad() { python3 -c 'import sys; print(sys.argv[1].ljust(66, "0"))' "$1"; }
grep -qx "$(pad 0001)" "$T/packets-hidraw16" || fail 'protocol version packet'
grep -qx "$(pad 00080301)" "$T/packets-hidraw16" || fail 'get brightness packet'
grep -qx "$(pad 00080304)" "$T/packets-hidraw16" || fail 'get colour packet'
grep -qx "$(pad 00080201)" "$T/packets-hidraw20" || fail 'a keyboard without rgb_matrix is asked for rgblight'
! grep -q '^0007\|^0009' "$T/packets-hidraw16" || fail 'status writes nothing'
: > "$T/packets-hidraw16"

# 4. The theme look: set and saved once; a second time sends nothing.
kb theme >/dev/null
[ "$(state hidraw16 "d['ram']")" = "{'brightness': 180, 'effect': 1, 'speed': 64, 'hue': 137, 'sat': 172}" ] ||
  fail "theme look: $(state hidraw16 "d['ram']")"
[ "$(state hidraw16 "d['saves']")" = 1 ] || fail 'the theme look is saved'
grep -qx "$(pad 0007030201)" "$T/packets-hidraw16" || fail 'set effect packet'
grep -qx "$(pad 00070304""89ac)" "$T/packets-hidraw16" || fail 'set colour packet (hue 137, saturation 172)'
grep -qx "$(pad 00070301b4)" "$T/packets-hidraw16" || fail 'set brightness packet'
grep -qx "$(pad 000903)" "$T/packets-hidraw16" || fail 'save packet'
: > "$T/packets-hidraw16"
kb theme >/dev/null
! grep -q '^0007\|^0009' "$T/packets-hidraw16" || fail 'the same theme writes nothing'
[ -f "$SAVED" ] || fail 'the saved look is remembered'

# 5. set and mode: RAM only unless --save.
kb set --color ff0000 --effect breathing --brightness 100 >/dev/null
[ "$(state hidraw16 "d['ram']['effect'], d['ram']['hue'], d['ram']['brightness']")" = '(2, 0, 100)' ] || fail 'set'
[ "$(state hidraw16 "d['saves']")" = 1 ] || fail 'set without --save does not save'
kb set --brightness 300 2>/dev/null && fail 'brightness above 255 is refused'
kb mode lock >/dev/null
[ "$(state hidraw16 "d['ram']['brightness']")" = 0 ] || fail 'lock look is dark'
kb off >/dev/null
[ -f "$HOME/.local/state/nirux/keyboard-off" ] || fail 'off is remembered'
kb theme >/dev/null
[ ! -f "$HOME/.local/state/nirux/keyboard-off" ] || fail 'theme turns it back on'
[ "$(state hidraw16 "d['ram']['brightness'], d['saves']")" = '(180, 1)' ] || fail "theme after off: $(state hidraw16 "d['ram'], d['saves']")"

# 6. The watcher: modes without flash writes, a theme change saved once.
mkfifo "$T/udev.fifo" "$T/xprop.fifo"
exec 8<>"$T/udev.fifo" 9<>"$T/xprop.fifo"
NIRUX_KB_MONITOR="cat $T/udev.fifo" NIRUX_KB_XPROP="cat $T/xprop.fifo" \
  sh "$SOURCE/nirux" keyboard watch 2>"$T/watch.log" &
WATCH_PID=$!
i=0
while ! grep -q 'theme look' "$T/watch.log" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 60 ] || fail 'the watcher applies the theme look'; sleep 0.1
done
saves=$(state hidraw16 "d['saves']")
proc() { mkdir -p "$T/proc/$1"; printf '%s\n' "$2" > "$T/proc/$1/comm"; }
proc 4242 niruscreensaver
wait_for 'screensaver' hidraw16 "d['ram']['effect'], d['ram']['speed'], d['ram']['brightness']" '(2, 40, 160)'
proc 4243 nirulock
wait_for 'lock' hidraw16 "d['ram']['brightness']" 0
rm -rf "$T/proc/4242" "$T/proc/4243"
wait_for 'back from the lock' hidraw16 "d['ram']['brightness'], d['ram']['effect']" '(180, 1)'
printf '_NIRUWM_STUDIO(UTF8_STRING) = "on"\n' >&9
wait_for 'studio' hidraw16 "d['ram']['brightness'], d['ram']['effect']" '(40, 1)'
proc 4244 nirux-iii
sleep 0.5
[ "$(state hidraw16 "d['ram']['brightness']")" = 40 ] || fail 'studio mode wins over a game'
printf '_NIRUWM_STUDIO(UTF8_STRING) = "off"\n' >&9
wait_for 'game' hidraw16 "d['ram']['effect'], d['ram']['brightness'], d['ram']['speed']" '(5, 255, 150)'
rm -rf "$T/proc/4244"
wait_for 'back from the game' hidraw16 "d['ram']['effect'], d['ram']['brightness'], d['ram']['speed']" '(1, 180, 64)'
[ "$(state hidraw16 "d['saves']")" = "$saves" ] || fail 'no mode writes the flash'
# A theme change: the new accent is saved once.
printf 'theme = "niru-carl-larsson"\n' > "$HOME/.config/niruwm/config.toml"
wait_for 'theme change' hidraw16 "d['eeprom']['hue'], d['eeprom']['sat']" '(5, 219)'
[ "$(state hidraw16 "d['saves']")" = "$((saves + 1))" ] || fail 'a theme change is saved once'
proc 4245 niruscreensaver
wait_for 'screensaver in the new colour' hidraw16 "d['ram']['effect'], d['ram']['hue']" '(2, 5)'
rm -rf "$T/proc/4245"
wait_for 'theme again' hidraw16 "d['ram']['effect']" 1
[ "$(state hidraw16 "d['saves']")" = "$((saves + 1))" ] || fail 'returning to the theme look does not save again'

# 7. Hot-plug: unplugged and plugged in again (fresh from its flash).
printf 'UDEV  [100.1] remove   /devices/x/0003:3434:1611.0001/hidraw/hidraw16 (hidraw)\n' >&8
unplug hidraw16
sleep 0.4
fake_device hidraw16 keychron 3434 1611 'Keychron Keychron K1 Ultra 8K'
printf 'UDEV  [101.2] add      /devices/x/0003:3434:1611.0002/hidraw/hidraw16 (hidraw)\n' >&8
wait_for 'hot-plug' hidraw16 "d['ram']['effect'], d['ram']['hue'], d['ram']['brightness']" '(1, 5, 180)'
[ "$(state hidraw16 "d['saves']")" = 1 ] || fail 'a keyboard from another computer gets the theme saved'
# Plugged in during a game: the game look, no save until the theme returns.
proc 4246 nirux-thegame
printf 'UDEV  [102.0] remove   /devices/x/hidraw/hidraw16 (hidraw)\n' >&8
unplug hidraw16
sleep 0.3
fake_device hidraw16 keychron 3434 1611 'Keychron Keychron K1 Ultra 8K'
printf 'UDEV  [103.0] add      /devices/x/hidraw/hidraw16 (hidraw)\n' >&8
wait_for 'hot-plug during a game' hidraw16 "d['ram']['effect'], d['ram']['brightness']" '(5, 255)'
[ "$(state hidraw16 "d['saves']")" = 0 ] || fail 'no save while a game runs'
rm -rf "$T/proc/4246"
wait_for 'theme after the game' hidraw16 "d['ram']['effect'], d['saves']" '(1, 1)'
# A second keyboard appearing without a udev event is found by the scan.
fake_device hidraw21 keychron 3434 0b10 'Keychron Keychron Q1'
wait_for 'second keyboard' hidraw21 "d['ram']['effect'], d['ram']['brightness']" '(1, 180)'
[ "$(state hidraw16 "d['saves']")" = 1 ] || fail 'the first keyboard is left alone'

# 8. The hook signals the running watcher; off and theme reach it.
kb off >/dev/null
sleep 0.5
[ "$(state hidraw21 "d['ram']['brightness']")" = 0 ] || fail 'off'
proc 4247 niruscreensaver
sleep 0.5
[ "$(state hidraw21 "d['ram']['brightness']")" = 0 ] || fail 'off stays off during the screensaver'
rm -rf "$T/proc/4247"
kb theme >/dev/null
wait_for 'on again' hidraw21 "d['ram']['brightness']" 180
kb hook
grep -q 'stopped' "$T/watch.log" && fail 'the hook does not stop the watcher'
kb status | grep -q 'Watcher: running' || fail 'status sees the watcher'
# Over SSH: no XDG_RUNTIME_DIR and no DISPLAY. The status still finds the
# watcher (its lock is in /run/user/UID), and an update pokes it after the
# new generation is active, so it restarts into it; no second watcher starts.
ssh_kb() { env -u XDG_RUNTIME_DIR -u DISPLAY sh "$SOURCE/nirux" keyboard "$@"; }
ssh_kb status | grep -q "Watcher: running (pid $WATCH_PID)" || fail "status over SSH: $(ssh_kb status | grep Watcher)"
watchers() {
  n=0
  for p in $(pgrep -x nirux-keyboard || :); do
    tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qxF "NIRUX_KB_SYSFS=$T/sys" && n=$((n + 1))
  done
  echo "$n"
}
[ "$(watchers)" = 1 ] || fail "one watcher before the update: $(watchers)"
printf '# a new generation\n' >> "$T/prefix/bin/nirux"
(
  unset XDG_RUNTIME_DIR DISPLAY
  NIRUX_LIBRARY=1
  # shellcheck source=/dev/null
  . "$SOURCE/nirux"
  unset NIRUX_LIBRARY
  # shellcheck disable=SC2034 # read by keyboard_after_update in the sourced nirux
  ROOT='' BIN=$T/prefix/bin
  keyboard_after_update
)
i=0
while ! grep -q 'NIRUX was updated; restarting the watcher' "$T/watch.log"; do
  i=$((i + 1)); [ "$i" -lt 60 ] || fail 'an update over SSH restarts the watcher'; sleep 0.1
done
i=0
while [ "$(grep -c 'watching (NIRUX' "$T/watch.log")" -lt 2 ]; do
  i=$((i + 1)); [ "$i" -lt 60 ] || fail 'the watcher runs again after the update'; sleep 0.1
done
ssh_kb status | grep -q "Watcher: running (pid $WATCH_PID)" || fail 'the same watcher runs on'
ssh_kb hook
sleep 0.3
[ "$(watchers)" = 1 ] || fail "the hook over SSH starts no second watcher: $(watchers)"

# 9. Disabled: nothing is touched.
printf '[keyboard]\nenabled = false\n' > "$HOME/.config/nirux/keyboard.toml"
sleep 0.5
proc 4248 nirulock
sleep 0.6
[ "$(state hidraw21 "d['ram']['brightness']")" = 180 ] || fail 'disabled: the lock leaves the keyboard alone'
rm -rf "$T/proc/4248" "$HOME/.config/nirux/keyboard.toml"

# 10. The X display goes away: the watcher stops and leaves the theme look.
proc 4249 nirulock
wait_for 'lock before logout' hidraw21 "d['ram']['brightness']" 0
exec 9>&-
pkill -f "cat $T/xprop.fifo" 2>/dev/null || :
i=0
while kill -0 "$WATCH_PID" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 50 ] || fail 'the watcher stops with the X display'; sleep 0.1
done
WATCH_PID=
[ "$(state hidraw21 "d['ram']['brightness']")" = 180 ] || fail 'the keyboard is left in the theme look'
rm -rf "$T/proc/4249"
exec 8>&-

# 11. The udev rule and its probe helper.
(
  export NIRUX_LIBRARY=1 NIRUX_TEST_AS_ROOT=1 NIRUX_SYSTEM_ROOT="$T/root" NIRUX_PREFIX="$T/prefix"
  # shellcheck source=/dev/null
  . "$SOURCE/nirux"
  WORK=$T/work; mkdir -p "$WORK" "$T/root"
  install_keyboard_rule
  rule=$T/root$KEYBOARD_RULE
  grep -q 'SUBSYSTEM=="hidraw"' "$rule" || fail 'rule matches hidraw'
  grep -q 'TAG+="uaccess"' "$rule" || fail 'rule tags uaccess'
  grep -q "GROUP=\"$(id -g)\", MODE=\"0660\"" "$rule" || fail 'rule has the group fallback'
  grep -q "PROGRAM=\"/usr/libexec/nirux-via-probe %S%p\"" "$rule" || fail 'rule checks the interface'
  grep -qx "# NIRUX owner: $T/prefix" "$rule" || fail 'rule is owned'
  probe=$T/root$KEYBOARD_PROBE
  [ -x "$probe" ] || fail 'probe helper is executable'
  sh -n "$probe" || fail 'probe helper syntax'
  "$probe" "$T/sys/class/hidraw/hidraw21" || fail 'probe accepts the VIA interface'
  ! "$probe" "$T/sys/class/hidraw/hidraw3" || fail 'probe refuses the key interface'
  ! "$probe" "$T/sys/class/hidraw/missing" || fail 'probe refuses a missing device'
  remove_keyboard_rule
  [ ! -e "$rule" ] && [ ! -e "$probe" ] || fail 'uninstall removes the rule and the helper'
)

# 12. A keyboard nobody can open: a hint, not a crash.
chmod 000 "$T/dev/hidraw21" 2>/dev/null || :
if [ "$(id -u)" != 0 ] && [ ! -r "$(readlink -f "$T/dev/hidraw21")" ]; then
  kb status | grep -q 'run nirux update once' || fail 'status explains the missing rule'
fi
# 13. The Keychron status lights.
unplug hidraw21
unplug hidraw20
unplug hidraw16
unplug hidraw12
mkdir -p "$T/bin" "$T/sys/devices/cam0" "$T/sys/class/video4linux/video0" "$T/sys/class/video4linux/video1"
printf '0\n' > "$T/sys/class/video4linux/video0/index"
printf '1\n' > "$T/sys/class/video4linux/video1/index"
ln -s "$T/sys/devices/cam0" "$T/sys/class/video4linux/video0/device"
ln -s "$T/sys/devices/cam0" "$T/sys/class/video4linux/video1/device"
: > "$T/dev/video0"
: > "$T/dev/video1"
mkfifo "$T/udev2.fifo" "$T/pactl.fifo" "$T/dbus.fifo"
exec 5<>"$T/udev2.fifo" 6<>"$T/dbus.fifo" 7<>"$T/pactl.fifo"
printf 'Mute: no\n' > "$T/mute"
{
  printf '#!/bin/sh\necho "$*" >> "%s/pactl.calls"\n' "$T"
  printf 'case $1 in\n  subscribe) exec cat "%s/pactl.fifo" ;;\n  get-source-mute) cat "%s/mute" ;;\nesac\n' "$T" "$T"
} > "$T/bin/pactl"
printf '#!/bin/sh\necho "$*" >> "%s/dbus.calls"\nexec cat "%s/dbus.fifo"\n' "$T" "$T" > "$T/bin/dbus-monitor"
chmod 755 "$T/bin/pactl" "$T/bin/dbus-monitor"
reaper_state() { printf '%s %s\n' "$1" "$2" > "$RUNDIR/rs.tmp" && mv "$RUNDIR/rs.tmp" "$RUNDIR/nirux-reaper-$UIDN.state"; }
camera() { # PID COMM NODE: a process holding a camera node, then an open for inotify
  mkdir -p "$T/proc/$1/fd"; printf '%s\n' "$2" > "$T/proc/$1/comm"
  ln -sf "$T/dev/$3" "$T/proc/$1/fd/3"; : < "$T/dev/$3"
}
note() { python3 "$T/dbusmsg.py" "$@" >&6; }
count() { grep -c "$1" "$T/watch2.log" || :; }
look() { state "$1" "d['ram']['effect'], d['ram']['hue'], d['ram']['sat'], d['ram']['brightness']"; }
kbt() { PATH="$T/bin:$PATH" sh "$SOURCE/nirux" keyboard "$@"; }

# A VIA keyboard that is not a Keychron, with lighting: none of the four.
fake_device hidraw31 keychron feed 0002 'Example VIA Board'
proc 4400 reaper
reaper_state recording 4400
camera 4300 cheese video0
PATH="$T/bin:$PATH" DBUS_SESSION_BUS_ADDRESS="unix:path=$T/fake-bus" NIRUX_KB_MONITOR="cat $T/udev2.fifo" \
  sh "$SOURCE/nirux" keyboard watch 2>"$T/watch2.log" &
WATCH_PID=$!
wait_for 'the other keyboard gets the theme' hidraw31 "d['ram']['effect'], d['ram']['brightness']" '(1, 180)'
sleep 1
[ "$(look hidraw31)" = '(1, 5, 219, 180)' ] || fail "a non-Keychron ignores the status lights: $(look hidraw31)"
[ ! -e "$T/pactl.calls" ] && [ ! -e "$T/dbus.calls" ] || fail 'no pactl or dbus-monitor without a Keychron'
! grep -q 'status lights on' "$T/watch2.log" || fail 'no status lights without a Keychron'
kbt status | grep -q 'only with a Keychron' || fail 'status: the lights need a Keychron'
kbt mode recording | grep -q 'Keychron keyboards only' || fail 'mode recording on another keyboard'

# A Keychron arrives: recording wins over the camera; the other keyboard stays.
fake_device hidraw30 keychron 3434 0b10 'Keychron Keychron Q1'
wait_for 'recording lamp' hidraw30 "d['ram']['effect'], d['ram']['hue'], d['ram']['sat'], d['ram']['brightness']" '(1, 0, 255, 255)'
[ "$(state hidraw30 "d['saves']")" = 0 ] || fail 'the recording lamp is not saved'
grep -q 'status lights on: REAPER, mic, notifications, camera' "$T/watch2.log" || fail 'status lights start with a Keychron'
grep -q '^subscribe' "$T/pactl.calls" || fail 'pactl subscribe runs with a Keychron'
grep -q -- "--binary type='method_call',interface='org.freedesktop.Notifications',member='Notify'" "$T/dbus.calls" ||
  fail "dbus-monitor watches Notify: $(cat "$T/dbus.calls")"
[ "$(look hidraw31)" = '(1, 5, 219, 180)' ] || fail 'the other keyboard keeps the theme while recording'
out=$(kbt status --json)
printf '%s' "$out" | python3 -c '
import json, sys
d = json.load(sys.stdin)
assert d["light"] == "recording" and "REAPER (pid 4400) is recording" in d["reason"], d
assert d["status_lights"]["keychron"] is True and d["status_lights"]["switches"]["mic_glow"] is True
' || fail "status shows the light: $out"
kbt status | grep -q 'Light: recording (REAPER (pid 4400) is recording)' || fail 'status text'
# The lock wins over recording; back again after it.
proc 4401 nirulock
wait_for 'lock over recording' hidraw30 "d['ram']['brightness']" 0
rm -rf "$T/proc/4401"
wait_for 'recording after the lock' hidraw30 "d['ram']['brightness']" 255
# Armed: dim slow breathing red.
reaper_state armed 4400
wait_for 'armed' hidraw30 "d['ram']['effect'], d['ram']['hue'], d['ram']['brightness'], d['ram']['speed']" '(2, 0, 90, 24)'
# REAPER crashes with "armed" in its file: the file does not keep it red.
rm -rf "$T/proc/4400"
wait_for 'camera after REAPER is gone' hidraw30 "d['ram']['effect'], d['ram']['hue'], d['ram']['brightness']" '(1, 213, 70)'
# Mic muted: a flash, then the glow over the camera.
printf 'Mute: yes\n' > "$T/mute"
printf "Event 'change' on source #52\n" >&7
wait_for 'mic glow' hidraw30 "d['ram']['hue'], d['ram']['brightness']" '(0, 45)'
[ "$(count 'mic flash: the microphone was muted')" = 1 ] || fail 'muting flashes once'
grep -qx "$(pad 00070301ff)" "$T/packets-hidraw30" || fail 'the mute flash is at full brightness'
printf "Event 'change' on source #52\nEvent 'change' on source #52\n" >&7
printf 'Mute: no\n' > "$T/mute"
printf "Event 'change' on source #52\n" >&7
wait_for 'unmuted: camera again' hidraw30 "d['ram']['hue'], d['ram']['brightness']" '(213, 70)'
# The camera closes; a process holding only a metadata node does not count.
rm -rf "$T/proc/4300"
camera 4302 probe video1
: < "$T/dev/video0"
wait_for 'camera free' hidraw30 "d['ram']['effect'], d['ram']['hue'], d['ram']['brightness']" '(1, 5, 180)'
grep -q 'camera free' "$T/watch2.log" || fail 'the camera is free'
rm -rf "$T/proc/4302"
# Notifications: a burst of critical ones gives one pulse; normal ones none.
: > "$T/packets-hidraw30"
note 'Battery|Low|2' 'Mail|New|1' 'Battery|Lower|2' 'App|Hi|-' 'Battery|Lowest|2'
sleep 1.2
wait_for 'pulse ends in the theme' hidraw30 "d['ram']['brightness']" 180
[ "$(count 'critical flash: a critical notification from Battery')" = 1 ] || fail "one pulse for a burst: $(count 'critical flash:')"
[ "$(count 'critical flash skipped')" = 2 ] || fail 'the rest of the burst is skipped'
grep -qx "$(pad 00070301ff)" "$T/packets-hidraw30" || fail 'the pulse reaches full brightness'
note 'Battery|Again|2'
sleep 0.5
[ "$(count 'critical flash skipped (rate limit)')" -ge 1 ] || fail 'flash_gap holds the next one back'
[ "$(count 'critical flash:')" = 1 ] || fail 'no second pulse within flash_gap'
! grep -q 'from Mail\|from App' "$T/watch2.log" || fail 'normal notifications never flash'
# While recording only a VMA flashes: three times red and white.
proc 4410 reaper
reaper_state recording 4410
wait_for 'recording again' hidraw30 "d['ram']['hue'], d['ram']['brightness']" '(0, 255)'
: > "$T/packets-hidraw30"
note 'NIRUTODAY|VMA · Uddevalla|2'
sleep 0.4
note 'Battery|Recording|2'
sleep 2
[ "$(count 'vma flash: a VMA alert')" = 1 ] || fail 'a VMA flashes while recording'
grep -q 'critical flash \(held back (recording)\|skipped (another flash runs)\)' "$T/watch2.log" ||
  fail 'a critical notification does not flash while recording'
[ "$(grep -c "^$(pad 0007030400)" "$T/packets-hidraw30")" = 3 ] || fail 'three white flashes'
[ "$(look hidraw30)" = '(1, 0, 255, 255)' ] || fail "the recording lamp returns after the VMA: $(look hidraw30)"
# A VMA right after another is held back too (its own limit).
note 'NIRUTODAY|VMA · Uddevalla|2'
sleep 0.3
[ "$(count 'vma flash skipped (rate limit)')" = 1 ] || fail 'a second VMA within 20 s is held back'
# One save: the theme look, the first time it was shown (a keyboard new to
# this computer). The status lights never write the flash.
[ "$(state hidraw30 "d['saves']")" = 1 ] || fail 'the status lights never write the flash'
[ "$(look hidraw31)" = '(1, 5, 219, 180)' ] || fail 'the other keyboard ignored all four'
# REAPER exits cleanly: idle.
reaper_state idle 4410
wait_for 'idle' hidraw30 "d['ram']['brightness'], d['ram']['hue']" '(180, 5)'
# The Keychron goes: the helpers stop.
printf 'UDEV  [200.0] remove   /devices/x/hidraw/hidraw30 (hidraw)\n' >&5
unplug hidraw30
i=0
while ! grep -q 'status lights off' "$T/watch2.log"; do
  i=$((i + 1)); [ "$i" -lt 50 ] || fail 'the status lights stop without a Keychron'; sleep 0.1
done
sleep 0.3
! pgrep -f "cat $T/pactl.fifo" >/dev/null || fail 'pactl subscribe stops with the Keychron'
! pgrep -f "cat $T/dbus.fifo" >/dev/null || fail 'dbus-monitor stops with the Keychron'
kill "$WATCH_PID"
i=0
while kill -0 "$WATCH_PID" 2>/dev/null; do
  i=$((i + 1)); [ "$i" -lt 50 ] || fail 'the watcher stops'; sleep 0.1
done
WATCH_PID=
[ ! -e "$RUNDIR/nirux-keyboard-$UIDN.json" ] || fail 'the watcher removes its state file'
rm -rf "$T/proc/4410"
exec 5>&- 6>&- 7>&-

echo 'keyboard: ok'
