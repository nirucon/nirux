#!/bin/sh
# Event and per-app notification sounds. No audio device, X server or network.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

HOME=$TEST/home
XDG_CONFIG_HOME=$HOME/.config
NIRUX_PREFIX=$TEST/prefix
export HOME XDG_CONFIG_HOME NIRUX_PREFIX
unset NIRUX_SOUNDS NIRUX_SUDO_PASSWORD NIRUX_SUDO_SECRET_FILE 2>/dev/null || :
SOUNDS=$NIRUX_PREFIX/share/nirux/sounds
CONFIG=$XDG_CONFIG_HOME/nirux/sounds.toml
LOG=$TEST/played
mkdir -p "$HOME" "$SOUNDS" "$TEST/bin"
for name in startup notification update shutdown mail chat auth-fail lock unlock lock-typing \
  volume-up volume-down volume-limit mute unmute brightness-up brightness-down screenshot \
  power-plug power-unplug battery-low battery-critical battery-full device-connect device-disconnect \
  dictation-start dictation-stop dictation-done dictation-error \
  mic-mute mic-unmute record-start record-stop timer-done reminder network-down network-up \
  meet-ready meet-problem; do
  printf 'OggS %s\n' "$name" > "$SOUNDS/$name.ogg"
done
mkdir -p "$SOUNDS/levels"
for level in 000 010 020 030 040 050 060 070 080 090 100; do
  printf 'OggS up %s\n' "$level" > "$SOUNDS/levels/volume-up-$level.ogg"
  printf 'OggS down %s\n' "$level" > "$SOUNDS/levels/volume-down-$level.ogg"
done

# A fake player records the file it was asked to play; a fake wpctl reports an
# unmuted sink so the host's real mute state cannot change the result.
cat > "$TEST/bin/pw-play" <<'EOF'
#!/bin/sh
for arg do last=$arg; done
printf '%s\n' "$last" >> "$PLAYED_LOG"
EOF
cat > "$TEST/bin/wpctl" <<'EOF'
#!/bin/sh
printf 'Volume: 0.50\n'
EOF
# A fake NIRUNOTIFY answers `--dnd status` from $FAKE_DND (default off).
cat > "$TEST/bin/nirunotify" <<'FAKE'
#!/bin/sh
[ "$1 $2" = "--dnd status" ] && printf 'dnd %s\n' "${FAKE_DND:-off}"
exit 0
FAKE
chmod +x "$TEST/bin/pw-play" "$TEST/bin/wpctl" "$TEST/bin/nirunotify"
PATH=$TEST/bin:$PATH
PLAYED_LOG=$LOG
export PATH PLAYED_LOG

nirux() { sh "$SOURCE/nirux" "$@"; }
# OUTPUT_HAS PATTERN COMMAND...: run COMMAND to the end into a file, then grep
# it. In `nirux ... | grep -q` grep quits at the first match and nirux writes
# on into a closed pipe; where SIGPIPE is ignored (a CI runner can start jobs
# that way) every such write prints "printf: I/O error".
output_has() {
  oh_pattern=$1; shift
  "$@" > "$TEST/output" && grep -q -- "$oh_pattern" "$TEST/output"
}

# The player runs in the background; wait for its line. A loaded CI runner can
# take well over two seconds to start it, which made this test flaky ("got
# 'silence'"), so the wait is generous: it only lasts long when a test fails.
played() {
  i=0
  while [ "$i" -lt 300 ]; do
    [ -s "$LOG" ] && break
    i=$((i + 1)); sleep 0.05
  done
  sleep 0.05
  result=$(tail -n 1 "$LOG" 2>/dev/null || :)
  : > "$LOG"
  printf '%s' "$result"
}
expect() {
  label=$1 want=$2
  got=$(played)
  [ "$got" = "$want" ] || fail "$label: expected '${want:-silence}', got '${got:-silence}'"
}
nothing() {
  sleep 0.3
  [ ! -s "$LOG" ] || fail "$1: expected silence, played $(cat "$LOG")"
}
# QUIET LABEL COMMAND...: run a command that must stay silent. There is no
# retry: the "printf: I/O error" lines once blamed for empty reads of
# sounds.toml came from this test's own `| grep -q` pipelines (see
# output_has), and a retry hid a real fault, a clock that stepped back
# between two plays letting a repeat through the rate limit.
quiet() {
  label=$1; shift
  "$@"
  nothing "$label"
}
# Play and expect, with one retry. The feedback ticks failed now and then on
# GitHub runners with "got 'silence'" (once next to a "printf: I/O error" from
# the runner), which never reproduced locally, also not under parallel load.
# A transient miss is retried once after clearing the rate-limit stamps; a tick
# that never plays still fails.
play_expect() {
  label=$1 want=$2; shift 2
  nirux sounds play "$@"
  got=$(played)
  if [ -z "$got" ]; then
    printf 'note: %s: no sound on the first try, retrying once\n' "$label" >&2
    rm -f "$SOUNDS"/.feedback-stamp-*
    sleep 0.25
    nirux sounds play "$@"
    got=$(played)
  fi
  [ "$got" = "$want" ] || fail "$label: expected '${want:-silence}', got '${got:-silence}'"
}
reset_cooldowns() { rm -f "$SOUNDS"/.notification-stamp*; }

# A new configuration has the per-app defaults.
nirux sounds status > "$TEST/status"
grep -q '^\[sounds\.apps\]' "$CONFIG" || fail 'new config has no [sounds.apps]'
grep -q '^thunderbird = "mail"' "$CONFIG" || fail 'new config has no Thunderbird mapping'
grep -q '^signal = "chat"' "$CONFIG" || fail 'new config has no Signal mapping'
grep -q 'signal = chat' "$TEST/status" || fail 'status does not list app sounds'
# The notifications note follows the real Do Not Disturb state.
grep -q '^notifications: on · silent while Do Not Disturb is on$' "$TEST/status" || fail 'status notes DND wrongly while it is off'
output_has '^notifications: on · silent now: Do Not Disturb is on$' env FAKE_DND=on sh "$SOURCE/nirux" sounds status || fail 'status does not say DND silences notifications now'

# Cooldown checks must not depend on how fast the runner is: a slow GitHub
# runner took longer than the 2.5 s default between two plays ("same sound
# within cooldown ... played"). Expiry is tested by removing the stamps.
grep -q '^notification_cooldown_ms' "$CONFIG" || fail 'new config has no notification_cooldown_ms'
sed -i 's/^notification_cooldown_ms = .*/notification_cooldown_ms = 60000/' "$CONFIG"

# App names are matched case-insensitively, as nirunotify sends them.
nirux sounds play notification --app Thunderbird; expect thunderbird "$SOUNDS/mail.ogg"
nirux sounds play notification --app Signal; expect 'signal right after mail' "$SOUNDS/chat.ogg"
nirux sounds play notification --app kitty; expect 'unmapped app' "$SOUNDS/notification.ogg"
quiet 'same sound within cooldown' nirux sounds play notification
rm -f "$SOUNDS/.notification-stamp"
nirux sounds play notification; expect 'no app' "$SOUNDS/notification.ogg"

# Each sound has its own rate limit.
quiet 'mail within cooldown' nirux sounds play notification --app Thunderbird
nirux sounds test notification --app Thunderbird; expect 'test ignores cooldown' "$SOUNDS/mail.ogg"
reset_cooldowns

# Excluded apps stay silent; disabled notification sounds stay silent.
quiet 'excluded app' nirux sounds play notification --app NPLAY
nirux sounds toggle notification > /dev/null
quiet 'notification sounds off' nirux sounds play notification --app Signal
nirux sounds toggle notification > /dev/null
reset_cooldowns

# A missing app sound falls back to the notification sound.
rm -f "$SOUNDS/chat.ogg"
nirux sounds play notification --app Signal; expect 'missing chat.ogg' "$SOUNDS/notification.ogg"
printf 'OggS chat\n' > "$SOUNDS/chat.ogg"
reset_cooldowns

# A user sound with the same name wins over the NIRUX sound.
mkdir -p "$XDG_CONFIG_HOME/nirux/sounds"
printf 'OggS mine\n' > "$XDG_CONFIG_HOME/nirux/sounds/mail.ogg"
nirux sounds play notification --app thunderbird; expect 'user mail.ogg' "$XDG_CONFIG_HOME/nirux/sounds/mail.ogg"
rm -f "$XDG_CONFIG_HOME/nirux/sounds/mail.ogg"
reset_cooldowns

# The app command: path, off, default and remove, without disturbing [sounds].
printf 'OggS path\n' > "$HOME/ping.ogg"
# The tilde is literal on purpose: NIRUX expands it, not the shell.
# shellcheck disable=SC2088
nirux sounds app signal '~/ping.ogg' > /dev/null
nirux sounds play notification --app Signal; expect 'path value' "$HOME/ping.ogg"
reset_cooldowns
nirux sounds app signal off > /dev/null
quiet 'app off' nirux sounds play notification --app Signal
nirux sounds app discord chat > /dev/null
nirux sounds play notification --app discord; expect 'added app' "$SOUNDS/chat.ogg"
reset_cooldowns
nirux sounds app signal remove > /dev/null
grep -q '^signal' "$CONFIG" && fail 'remove left the Signal entry'
nirux sounds play notification --app Signal; expect 'removed app' "$SOUNDS/notification.ogg"
reset_cooldowns
if nirux sounds app 'bad name!' chat > /dev/null 2>&1; then fail 'invalid app name accepted'; fi
if nirux sounds app signal 'bad"value' > /dev/null 2>&1; then fail 'invalid sound accepted'; fi

# Changing a [sounds] key keeps it in [sounds], not in [sounds.apps].
nirux sounds off > /dev/null
nirux sounds on > /dev/null
awk '/^\[sounds\.apps\]/{apps=1} apps && /^enabled/{bad=1} END{exit bad}' "$CONFIG" ||
  fail 'a [sounds] key was written into [sounds.apps]'
[ "$(awk '/^\[/{exit} /^enabled/{n++} END{print n+0}' "$CONFIG")" = 1 ] || fail 'enabled key duplicated in [sounds]'

# A configuration from before per-app sounds gets the table once.
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true
volume = 35
notification = true
notification_cooldown_ms = 60000
respect_mute = true
EOF
nirux sounds status > /dev/null
nirux sounds status > /dev/null
[ "$(grep -c '^\[sounds\.apps\]' "$CONFIG")" = 1 ] || fail 'migration did not add exactly one [sounds.apps]'
grep -q '^volume = 35' "$CONFIG" || fail 'migration changed existing keys'
reset_cooldowns
nirux sounds play notification --app Thunderbird; expect 'migrated config' "$SOUNDS/mail.ogg"

# An existing, deliberately empty table is never refilled.
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true

[sounds.apps]
EOF
nirux sounds status > /dev/null
grep -q '^thunderbird' "$CONFIG" && fail 'an empty user table was refilled'
reset_cooldowns
nirux sounds play notification --app Thunderbird; expect 'empty table' "$SOUNDS/notification.ogg"

# Machine-readable status for the launcher.
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true
volume = 40
notification_exclude_apps = ["nplay"]

[sounds.apps]
thunderbird = "mail"
signal = "off"
discord = "nosuchsound"
EOF
nirux sounds status --json > "$TEST/status.json"
python3 - "$TEST/status.json" "$SOUNDS" <<'PY' || fail 'status --json is wrong'
import json, sys
data = json.load(open(sys.argv[1]))
sounds = sys.argv[2]
assert data["schema"] == 1 and data["enabled"] is True and data["volume"] == 40, data
assert data["events"]["notification"] is True, data
assert data["exclude"] == ["nplay"], data
apps = {a["app"]: a for a in data["apps"]}
assert apps["thunderbird"]["state"] == "ok" and apps["thunderbird"]["file"] == sounds + "/mail.ogg", apps
assert apps["signal"]["state"] == "silent", apps
assert apps["discord"]["state"] == "missing", apps
PY

# --- System, feedback, power and device sounds -----------------------------
rm -f "$CONFIG" "$CONFIG.bak"
nirux sounds status > "$TEST/status"
for table in system notifications feedback power devices dictation network apps; do
  [ "$(grep -c "^\[sounds\.$table\]" "$CONFIG")" = 1 ] || fail "new config lacks exactly one [sounds.$table]"
done
grep -q '^feedback: on' "$TEST/status" || fail 'status does not show categories'
cmp -s "$CONFIG" "$SOURCE/sounds.example.toml" || fail 'a new sounds.toml differs from sounds.example.toml'
grep -q '^  volume-up: on' "$TEST/status" || fail 'status does not show feedback events'
grep -q '^  brightness-up: off' "$TEST/status" || fail 'brightness is not off by default'
grep -q '^  battery-full: off' "$TEST/status" || fail 'battery-full is not off by default'
grep -q '^  lock: off' "$TEST/status" || fail 'lock is not off by default'
grep -q '^dictation: on' "$TEST/status" || fail 'status does not show the dictation category'
grep -q '^  dictation-start: on' "$TEST/status" || fail 'dictation-start is not on by default'
grep -q '^  dictation-done: off' "$TEST/status" || fail 'dictation-done is not off by default'
grep -q '^network: on' "$TEST/status" || fail 'status does not show the network category'
for event in mic-mute mic-unmute record-start record-stop timer-done reminder network-down network-up \
  meet-ready meet-problem; do
  grep -q "^  $event: on" "$TEST/status" || fail "$event is not on by default"
done

nirux sounds list > "$TEST/list"
for event in startup update shutdown auth-fail lock unlock lock-typing notification volume-up volume-down \
  volume-limit mute unmute brightness-up brightness-down screenshot power-plug power-unplug \
  battery-low battery-critical battery-full device-connect device-disconnect \
  dictation-start dictation-stop dictation-done dictation-error \
  mic-mute mic-unmute record-start record-stop timer-done reminder network-down network-up \
  meet-ready meet-problem; do
  grep -q " $event " "$TEST/list" || fail "list lacks $event"
  nirux sounds test "$event" > /dev/null
  expect "test $event" "$SOUNDS/$event.ogg"
done
if nirux sounds test nosuch > /dev/null 2>&1; then fail 'unknown event accepted'; fi

# Defaults: off events stay silent when played, on events play.
quiet 'brightness off by default' nirux sounds play brightness-up
quiet 'battery-full off by default' nirux sounds play battery-full
nirux sounds play power-plug; expect 'power-plug' "$SOUNDS/power-plug.ogg"
nirux sounds play auth-fail; expect 'auth-fail' "$SOUNDS/auth-fail.ogg"
nirux sounds play dictation-start; expect 'dictation-start' "$SOUNDS/dictation-start.ogg"
quiet 'dictation-done off by default' nirux sounds play dictation-done

# The volume tick follows the level, rounded to the nearest 10 % step.
play_expect 'tick at 47 %' "$SOUNDS/levels/volume-up-050.ogg" volume-up --level 47
sleep 0.25
play_expect 'tick at 08 %' "$SOUNDS/levels/volume-down-010.ogg" volume-down --level 08
sleep 0.25
play_expect 'tick at 100 %' "$SOUNDS/levels/volume-up-100.ogg" volume-up --level 100
sleep 0.25
play_expect 'tick above 100 %' "$SOUNDS/levels/volume-up-100.ogg" volume-up --level 9999
sleep 0.25
play_expect 'tick without level' "$SOUNDS/volume-up.ogg" volume-up

# A stamp in the future (the clock stepped back) does not silence the tick.
printf '%s\n' 99999999999999 > "$SOUNDS/.feedback-stamp-volume-up"
sleep 0.25
nirux sounds play volume-up; expect 'tick after a clock step back' "$SOUNDS/volume-up.ogg"

# Held keys: one tick per rate_limit_ms per event (a long limit here, so a
# slow runner cannot let the second tick through by taking longer than 80 ms).
sed -i 's/^rate_limit_ms = .*/rate_limit_ms = 60000/' "$CONFIG"
# A clock that stepped back a little right after a tick (its stamp is now a
# second ahead) still holds the next tick back. Before, a step back of any
# size, even 1 ms between two plays, let the repeat through.
rm -f "$SOUNDS"/.feedback-stamp-*
printf '%s\n' "$(($(date +%s%3N) + 1000))" > "$SOUNDS/.feedback-stamp-volume-down"
nirux sounds play volume-down; nothing 'repeat after a small clock step back'
rm -f "$SOUNDS"/.feedback-stamp-*
: > "$LOG"
nirux sounds play volume-down; nirux sounds play volume-down
sleep 0.3
i=0; while [ ! -s "$LOG" ] && [ "$i" -lt 300 ]; do i=$((i + 1)); sleep 0.05; done; sleep 0.3
[ "$(wc -l < "$LOG")" = 1 ] || fail "rate limit let a second tick through ($(wc -l < "$LOG") ticks)"
sed -i 's/^rate_limit_ms = .*/rate_limit_ms = 80/' "$CONFIG"
rm -f "$SOUNDS"/.feedback-stamp-*
: > "$LOG"
nirux sounds toggle feedback > /dev/null
grep -q '^enabled = false' "$CONFIG" || fail 'category toggle did not write enabled = false'
sleep 0.1
quiet 'feedback category off' nirux sounds play volume-up
nirux sounds play power-plug; expect 'other categories unaffected' "$SOUNDS/power-plug.ogg"
nirux sounds toggle feedback > /dev/null

# Toggling an event writes it in its category table; legacy keys stay in [sounds].
nirux sounds toggle device-connect > /dev/null
awk '/^\[sounds\.devices\]/{d=1;next} /^\[/{d=0} d && /^device-connect = false/{ok=1} END{exit !ok}' "$CONFIG" ||
  fail 'event toggle did not land in [sounds.devices]'
quiet 'device-connect toggled off' nirux sounds play device-connect
nirux sounds toggle device-connect > /dev/null
nirux sounds toggle startup > /dev/null
awk '/^\[/{exit} /^startup = false/{ok=1} END{exit !ok}' "$CONFIG" || fail 'startup toggle left [sounds]'
quiet 'startup toggled off' nirux sounds play startup
nirux sounds toggle startup > /dev/null

# Every event, the old ones included, can be replaced by the user's file.
for event in startup notification update shutdown volume-up screenshot; do
  printf 'OggS mine\n' > "$XDG_CONFIG_HOME/nirux/sounds/$event.ogg"
done
reset_cooldowns
nirux sounds play startup; expect 'user startup.ogg' "$XDG_CONFIG_HOME/nirux/sounds/startup.ogg"
nirux sounds play notification --app kitty; expect 'user notification.ogg' "$XDG_CONFIG_HOME/nirux/sounds/notification.ogg"
nirux sounds play update; expect 'user update.ogg' "$XDG_CONFIG_HOME/nirux/sounds/update.ogg"
nirux sounds play shutdown; expect 'user shutdown.ogg' "$XDG_CONFIG_HOME/nirux/sounds/shutdown.ogg"
sleep 0.1
nirux sounds play volume-up --level 30; expect 'user tick beats the levels' "$XDG_CONFIG_HOME/nirux/sounds/volume-up.ogg"
nirux sounds play screenshot; expect 'user screenshot.ogg' "$XDG_CONFIG_HOME/nirux/sounds/screenshot.ogg"
output_has 'screenshot .*(yours)' nirux sounds list || fail 'list does not mark the user file'
rm -f "$XDG_CONFIG_HOME/nirux/sounds/"*.ogg
reset_cooldowns

# A muted sink silences everything when respect_mute is on.
printf '#!/bin/sh\nprintf "Volume: 0.50 [MUTED]\\n"\n' > "$TEST/bin/wpctl"
quiet 'muted sink' nirux sounds play power-unplug
sed 's/^respect_mute = true/respect_mute = false/' "$CONFIG" > "$TEST/c" && cat "$TEST/c" > "$CONFIG"
nirux sounds play power-unplug; expect 'respect_mute off' "$SOUNDS/power-unplug.ogg"
sed 's/^respect_mute = false/respect_mute = true/' "$CONFIG" > "$TEST/c" && cat "$TEST/c" > "$CONFIG"
printf '#!/bin/sh\nprintf "Volume: 0.50\\n"\n' > "$TEST/bin/wpctl"

# A category may set its own volume.
awk '{print} /^\[sounds\.power\]$/{print "volume = 70"}' "$CONFIG" > "$TEST/c" && cat "$TEST/c" > "$CONFIG"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "$PLAYED_LOG"\n' > "$TEST/bin/pw-play"
nirux sounds play power-plug; expect 'power volume' "--volume=0.70 $SOUNDS/power-plug.ogg"
nirux sounds play auth-fail; expect 'global volume' "--volume=0.35 $SOUNDS/auth-fail.ogg"
printf '#!/bin/sh\nfor arg do last=$arg; done\nprintf "%%s\\n" "$last" >> "$PLAYED_LOG"\n' > "$TEST/bin/pw-play"

# Migration: a 0.12.218 configuration keeps every choice, gains the category
# tables once, and keeps a backup.
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true
volume = 20
startup = false
notification = true
update = true
shutdown = true
notification_cooldown_ms = 60000
respect_mute = true

[sounds.apps]
thunderbird = "mail"
signal = "off"
EOF
cp "$CONFIG" "$TEST/before.toml"
nirux sounds status > /dev/null
nirux sounds list > /dev/null
cmp -s "$CONFIG.bak" "$TEST/before.toml" || fail 'migration kept no backup of the old file'
head -n "$(wc -l < "$TEST/before.toml")" "$CONFIG" | cmp -s - "$TEST/before.toml" || fail 'migration changed existing lines'
for table in system notifications feedback power devices apps; do
  [ "$(grep -c "^\[sounds\.$table\]" "$CONFIG")" = 1 ] || fail "migration did not add exactly one [sounds.$table]"
done
[ "$(grep -c '^signal' "$CONFIG")" = 1 ] || fail 'migration touched [sounds.apps]'
quiet 'migrated startup = false kept' nirux sounds play startup
nirux sounds play volume-up; expect 'migrated config gets feedback' "$SOUNDS/volume-up.ogg"
quiet 'migrated app choice kept' nirux sounds play notification --app Signal

# A user's own category table is never refilled or overridden.
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true

[sounds.feedback]
volume-up = false

[sounds.power]
EOF
nirux sounds status > /dev/null
[ "$(grep -c '^\[sounds\.feedback\]' "$CONFIG")" = 1 ] || fail 'user feedback table duplicated'
[ "$(grep -c '^\[sounds\.power\]' "$CONFIG")" = 1 ] || fail 'user power table duplicated'
quiet 'user volume-up = false' nirux sounds play volume-up
sleep 0.1
nirux sounds play volume-down; expect 'unset key uses the default' "$SOUNDS/volume-down.ogg"
nirux sounds play battery-low; expect 'empty power table uses defaults' "$SOUNDS/battery-low.ogg"

# An existing table gains the events added since, once, after its last key;
# its own keys and a key set in [sounds] are left alone.
grep -q '^volume-up = false$' "$CONFIG" || fail 'migration changed volume-up = false'
awk '/^\[sounds\.feedback\]/{f=1;next} /^\[/{f=0} f && /^mic-mute = true$/{n++} END{exit n != 1}' "$CONFIG" ||
  fail 'migration did not add mic-mute once to [sounds.feedback]'
cat > "$CONFIG" <<'EOF'
[sounds]
enabled = true
record-stop = false

# Mine.
[sounds.feedback]
volume-up = false

# Next table.
[sounds.system]
meet-ready = false
EOF
cp "$CONFIG" "$TEST/before.toml"
nirux sounds status > "$TEST/status"
nirux sounds status > /dev/null
cmp -s "$CONFIG.bak" "$TEST/before.toml" || fail 'key migration kept no backup'
awk '/^\[sounds\.feedback\]/{f=1;next} /^\[/{f=0} f && /^(mic-mute|mic-unmute|record-start) = true$/{n++} END{exit n != 3}' "$CONFIG" ||
  fail 'key migration did not add the feedback events once'
[ "$(grep -c '^record-stop' "$CONFIG")" = 1 ] || fail 'key migration added a key already set in [sounds]'
[ "$(grep -c '^meet-ready' "$CONFIG")" = 1 ] || fail 'key migration duplicated meet-ready'
grep -q '^meet-problem = true$' "$CONFIG" || fail 'key migration did not add meet-problem'
awk '/^record-start = true$/{getline; if ($0 != "") exit 1; getline; if ($0 != "# Next table.") exit 1; ok=1} END{exit !ok}' "$CONFIG" ||
  fail 'key migration did not insert after the last key of the table'
grep -q '^  record-stop: off' "$TEST/status" || fail 'record-stop = false in [sounds] was lost'
grep -q '^  meet-ready: off' "$TEST/status" || fail 'meet-ready = false was lost'
nirux sounds play mic-mute; expect 'migrated mic-mute' "$SOUNDS/mic-mute.ogg"
quiet 'record-stop off in [sounds]' nirux sounds play record-stop
nirux sounds play network-up; expect 'network-up' "$SOUNDS/network-up.ogg"

# Do Not Disturb holds back a reminder, not a timer you set.
quiet 'reminder during Do Not Disturb' env FAKE_DND=on sh "$SOURCE/nirux" sounds play reminder
FAKE_DND=on nirux sounds play timer-done; expect 'timer-done during Do Not Disturb' "$SOUNDS/timer-done.ogg"
nirux sounds play reminder; expect 'reminder' "$SOUNDS/reminder.ogg"
FAKE_DND=on nirux sounds test reminder > /dev/null; expect 'reminder test during Do Not Disturb' "$SOUNDS/reminder.ogg"

nirux sounds status --json > "$TEST/status.json"
python3 - "$TEST/status.json" <<'PY' || fail 'status --json categories are wrong'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["schema"] == 1, data
assert set(data["categories"]) == {"system", "notifications", "feedback", "power", "devices", "dictation", "network"}, data
assert data["categories"]["network"]["events"] == ["network-down", "network-up"], data
assert data["categories"]["notifications"]["events"] == ["notification", "timer-done", "reminder"], data
assert data["events"]["meet-problem"] is True and data["events"]["record-stop"] is False, data
assert "mic-mute" in data["categories"]["feedback"]["events"], data
assert data["categories"]["dictation"]["events"] == ["dictation-start", "dictation-stop", "dictation-done", "dictation-error"], data
assert data["events"]["dictation-done"] is False and data["events"]["dictation-start"] is True, data
assert "volume-up" in data["categories"]["feedback"]["events"], data
assert data["events"]["volume-up"] is False and data["events"]["volume-down"] is True, data
assert data["events"]["brightness-up"] is False and data["events"]["startup"] is True, data
PY

# The voice sounds: `nirux sounds voice on|off` puts the voice or the tone in
# place as EVENT.ogg (the file every player reads); a tone's variants step
# aside while the voice speaks, and teams.ogg exists only with the voice on.
mkdir -p "$SOUNDS/voice" "$SOUNDS/tones"
printf 'OggS voice battery-low\n' > "$SOUNDS/voice/battery-low.ogg"
printf 'OggS voice teams\n' > "$SOUNDS/voice/teams.ogg"
cp "$SOUNDS/battery-low.ogg" "$SOUNDS/tones/battery-low.ogg"
printf 'OggS battery-low 2\n' > "$SOUNDS/battery-low-2.ogg"
cp "$SOUNDS/battery-low-2.ogg" "$SOUNDS/tones/battery-low-2.ogg"
nirux sounds voice on > /dev/null
grep -q '^voice = true' "$CONFIG" || fail 'voice on did not set voice = true'
grep -q 'voice battery-low' "$SOUNDS/battery-low.ogg" || fail 'voice on left the tone in place'
[ ! -e "$SOUNDS/battery-low-2.ogg" ] || fail 'a tone variant stayed beside the voice'
grep -q 'OggS volume-up' "$SOUNDS/volume-up.ogg" || fail 'voice on touched a sound without a voice'
output_has '^voice: on' nirux sounds voice status || fail 'voice status'
output_has '^voice: on (2 events speak' nirux sounds status || fail "status voice line: $(grep '^voice' "$TEST/output")"
# A web notification from Teams (APP@SITE from NIRUNOTIFY) speaks; another
# site and an older APP-only name keep the notification sound.
nirux sounds play notification --app 'Helium@teams.cloud.microsoft'; expect 'teams site' "$SOUNDS/teams.ogg"
reset_cooldowns
nirux sounds play notification --app 'Helium@mail.google.com'; expect 'other site' "$SOUNDS/notification.ogg"
reset_cooldowns
# The app part still decides exclusions and the app's own entry.
nirux sounds play notification --app 'Thunderbird@example.org'; expect 'app entry behind a site' "$SOUNDS/mail.ogg"
reset_cooldowns
quiet 'excluded app behind a site' nirux sounds play notification --app 'spotify@open.spotify.com'
# A site entry in [sounds.apps] wins over the built-in Teams sound.
nirux sounds app teams.cloud.microsoft off > /dev/null
grep -q '^"teams.cloud.microsoft" = "off"$' "$CONFIG" || fail 'a site entry is not a quoted key'
output_has '^  teams.cloud.microsoft = off' nirux sounds status || fail 'status does not list the site entry'

quiet 'site entry off' nirux sounds play notification --app 'Helium@teams.cloud.microsoft'
nirux sounds app teams.cloud.microsoft remove > /dev/null
! grep -q 'teams.cloud.microsoft' "$CONFIG" || fail 'remove left the site entry'

reset_cooldowns
nirux sounds voice off > /dev/null
grep -q '^voice = false' "$CONFIG" || fail 'voice off did not set voice = false'
grep -q 'OggS battery-low$' "$SOUNDS/battery-low.ogg" || fail 'voice off did not bring the tone back'
[ -e "$SOUNDS/battery-low-2.ogg" ] || fail 'voice off did not bring the tone variant back'
[ ! -e "$SOUNDS/teams.ogg" ] || fail 'teams.ogg stayed with the voice off'
nirux sounds play notification --app 'Helium@teams.cloud.microsoft'; expect 'teams without voice' "$SOUNDS/notification.ogg"
reset_cooldowns
# The user's own file wins with the voice on.
nirux sounds voice on > /dev/null
mkdir -p "$XDG_CONFIG_HOME/nirux/sounds"
printf 'OggS mine teams\n' > "$XDG_CONFIG_HOME/nirux/sounds/teams.ogg"
nirux sounds play notification --app 'Helium@teams.cloud.microsoft'; expect 'own teams.ogg' "$XDG_CONFIG_HOME/nirux/sounds/teams.ogg"
rm -f "$XDG_CONFIG_HOME/nirux/sounds/teams.ogg"
reset_cooldowns

printf 'PASS: event, feedback, power, device, dictation, voice and per-app sounds\n'
