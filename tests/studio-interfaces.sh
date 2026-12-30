#!/bin/sh
# nirux audio studio-interfaces: the NIRUX WirePlumber rule that puts known USB
# studio interfaces in the pro-audio profile and never suspends their nodes.
# The pattern list, WirePlumber 0.5 (SPA-JSON) and 0.4 (Lua), idempotence,
# the opt-out, a rule of the user's own winning, and uninstall. Offline: a test
# home only; WirePlumber is never started or restarted.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none NIRUX_WIREPLUMBER_VERSION=0.5
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# Never a real WirePlumber: no running one, no systemd user unit.
pgrep() { return 1; }
systemctl() { return 1; }
conf=$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/40-nirux-studio-interfaces.conf
lua=$XDG_CONFIG_HOME/wireplumber/main.lua.d/51-nirux-studio-interfaces.lua

# The pattern list: every family the rule is for, and no other card.
studio_if_families > "$TEST/families"
for family in 'Focusrite Scarlett' 'Focusrite Clarett' 'Behringer UMC' MOTU RME PreSonus Audient SSL Arturia Steinberg 'Universal Audio Volt' 'Komplete Audio' Zoom; do
  grep -q "^[^|]*$family" "$TEST/families" || fail "no family for $family"
done
studio_if_families | cut -d '|' -f 2 | tr ' ' '\n' > "$TEST/prefixes"
! grep -v '^[A-Za-z0-9_-][A-Za-z0-9_-]*$' "$TEST/prefixes" || fail 'a prefix has a character that is special in a pattern'
[ "$(sort "$TEST/prefixes" | uniq -d)" = '' ] || fail 'a prefix is listed twice'
# Card names: the ones that must match and the ones that must not.
matches() { # CARD-NAME: true when a prefix of the list starts it
  while IFS= read -r p; do case "$1" in "alsa_card.usb-$p"*) return 0 ;; esac; done < "$TEST/prefixes"
  return 1
}
for card in Focusrite_Scarlett_4i4_USB_D8YPN0B0A1B2C3-00 Focusrite_Scarlett_2i2_USB-00 \
    Focusrite_Clarett+_4Pre-00 BEHRINGER_UMC1820_A1B2C3D4-00 BEHRINGER_UMC204HD_192k-00 \
    MOTU_M4_M4AC1234-00 MOTU_M2_M2AE1234-00 MOTU_UltraLite-mk5_UL5LFE1234-00 \
    RME_Babyface_Pro_FS_12345678-00 RME_Fireface_UCX_II_12345678-00 PreSonus_Studio_24c_SC1234-00 \
    Audient_iD14-00 audient_iD4-00 Solid_State_Logic_SSL_2+-00 ARTURIA_AudioFuse-00 \
    Arturia_MiniFuse_2_1234-00 Yamaha_Corporation_Steinberg_UR22C-00 Steinberg_UR22mkII-00 \
    Universal_Audio_Volt_276_1234-00 Native_Instruments_Komplete_Audio_6_1234-00 \
    ZOOM_Corporation_UAC-2_000000000000-00 ZOOM_Corporation_L-8-00; do
  matches "alsa_card.usb-$card" || fail "a studio interface is not matched: $card"
done
for card in pci-0000_00_1f.3 pci-0000_01_00.1 usb-RODE_Microphones_RODE_NT-USB-00 \
    usb-046d_HD_Pro_Webcam_C920_ABCDEF-02 usb-Generic_USB_Audio-00 usb-Blue_Microphones_Yeti_Stereo_Microphone-00 \
    usb-SteelSeries_Arctis_7-00 usb-C-Media_Electronics_Inc._USB_Audio_Device-00 \
    usb-Focusrite_Vocaster_One-00 usb-Logitech_G_PRO_X_Gaming_Headset-00; do
  ! matches "alsa_card.$card" || fail "a card that is not a studio interface is matched: $card"
done
echo 'PASS: the pattern list covers the studio interfaces and nothing else'

# On by default: install writes the 0.5 rule, once.
out=$(studio_if_apply)
[ -f "$conf" ] || fail 'no WirePlumber 0.5 rule after an update'
[ ! -e "$lua" ] || fail 'a 0.4 Lua rule beside the 0.5 one'
printf '%s\n' "$out" | grep -q 'pro-audio profile' || fail "update said: $out"
printf '%s\n' "$out" | grep -q 'log out and in' || fail "update did not say how to apply it: $out"
studio_if_owned "$conf" || fail 'the rule is not marked as NIRUX'\''s'
grep -q '^monitor.alsa.rules = \[$' "$conf" || fail 'no monitor.alsa.rules'
grep -qF '{ device.name = "~alsa_card.usb-Focusrite_Scarlett.*" }' "$conf" || fail 'Scarlett card not matched'
grep -qF '{ node.name = "~alsa_input.usb-Focusrite_Scarlett.*" }' "$conf" || fail 'Scarlett capture node not matched'
grep -qF '{ node.name = "~alsa_output.usb-BEHRINGER_UMC.*" }' "$conf" || fail 'UMC playback node not matched'
grep -qF 'device.profile = "pro-audio"' "$conf" || fail 'no pro-audio profile'
grep -qF 'session.suspend-timeout-seconds = 0' "$conf" || fail 'nodes still suspend'
! grep -qi 'quantum\|api.alsa.period-size\|api.alsa.headroom' "$conf" || fail 'the rule repeats latency settings'
[ "$(grep -c 'device.name = ' "$conf")" = "$(wc -l < "$TEST/prefixes" | tr -d ' ')" ] || fail 'not one card pattern per prefix'
if command -v spa-json-dump >/dev/null 2>&1; then
  spa-json-dump "$conf" > "$TEST/conf.json" 2>&1 || { cat "$TEST/conf.json"; fail 'spa-json-dump cannot read the rule'; }
  python3 -c 'import json, sys; json.load(open(sys.argv[1]))' "$TEST/conf.json" || fail 'the rule is not valid SPA-JSON'
  echo 'PASS: spa-json-dump reads the rule'
fi
# 0.15.92: the playback side of every USB interface drives the clock.
grep -qF '{ node.name = "~alsa_output.usb-.*" }' "$conf" || fail 'USB playback nodes not matched for the driver'
grep -qF 'priority.driver = 3000' "$conf" || fail 'no playback driver priority'
! grep -qF 'priority.driver = 3100' "$conf" || fail 'a capture driver without a card that needs one'
sum=$(sha256sum "$conf"); touch -d '2001-01-01' "$conf"
out=$(studio_if_apply)
[ -z "$out" ] || fail "a second update said: $out"
[ "$(sha256sum "$conf")" = "$sum" ] || fail 'a second update changed the rule'
[ "$(stat -c %Y "$conf")" = "$(date -d '2001-01-01' +%s)" ] || fail 'a second update rewrote the rule'
echo 'PASS: WirePlumber 0.5 rule written once, on by default'

# A rule of the user's own for a family wins: that family is left out, the
# user's file is never touched. The owner's Scarlett rule on othala:
mkdir -p "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d"
own=$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/53-scarlett-pro-audio.conf
cat > "$own" <<'OWN'
monitor.alsa.rules = [
  { matches = [ { device.name = "~alsa_card.usb-Focusrite_Scarlett_4i4.*" } ]
    actions = { update-props = { device.profile = "pro-audio" } } }
]
OWN
# and a UMC1820 rule in the 0.4 style, in /etc.
mkdir -p "$NIRUX_SYSTEM_ROOT/etc/wireplumber/main.lua.d"
printf 'table.insert(alsa_monitor.rules, { matches = {{{ "device.name", "matches", "alsa_card.usb-BEHRINGER_UMC1820*" }}}, apply_properties = { ["api.alsa.use-acp"] = false } })\n' \
  > "$NIRUX_SYSTEM_ROOT/etc/wireplumber/main.lua.d/51-umc1820.lua"
own_sum=$(sha256sum "$own")
studio_if_apply > /dev/null
! grep -q 'Focusrite_Scarlett' "$conf" || fail 'the Scarlett family is still in NIRUX'\''s rule'
! grep -q 'UMC' "$conf" || fail 'the UMC family is still in NIRUX'\''s rule'
grep -q 'MOTU_M4' "$conf" || fail 'other families went too'
[ "$(sha256sum "$own")" = "$own_sum" ] || fail "the user's rule was changed"
out=$(studio_if_status)
printf '%s\n' "$out" | grep -qF "left to your own rule: Focusrite Scarlett ($own)" || fail "status: $out"
printf '%s\n' "$out" | grep -qF 'left to your own rule: Behringer UMC' || fail "status: $out"
echo "PASS: a rule of the user's own wins and is never touched"
rm -f "$own" "$NIRUX_SYSTEM_ROOT/etc/wireplumber/main.lua.d/51-umc1820.lua"

# A card whose capture endpoint has the finer packets keeps capture driving;
# equal intervals (the Scarlett: 125 us both ways) give playback.
export NIRUX_AUDIO_PROC=$TEST/proc
card() { # N ID PLAYBACK_US CAPTURE_US
  mkdir -p "$NIRUX_AUDIO_PROC/asound/card$1"
  printf '1234:5678\n' > "$NIRUX_AUDIO_PROC/asound/card$1/usbid"
  printf 'Playback:\n  Interface 1\n    Data packet interval: %s us\nCapture:\n  Interface 2\n    Data packet interval: %s us\n' "$3" "$4" \
    > "$NIRUX_AUDIO_PROC/asound/card$1/stream0"
  printf '%s %s\n' "$1" "$2" >> "$TEST/card-ids"
}
studio_if_card_id() { awk -v n="$1" '$1 == n { print $2 }' "$TEST/card-ids" 2>/dev/null; }
: > "$TEST/card-ids"
card 4 usb-Focusrite_Scarlett_4i4_USB_D88VHDR252929B-00 125 125
card 5 'usb-Odd_Box_2+2-00' 1000 125
[ "$(studio_if_capture_drives)" = 'usb-Odd_Box_2+2-00' ] || fail "capture drives: $(studio_if_capture_drives)"
studio_if_apply > /dev/null
grep -qF '{ node.name = "~alsa_input.usb-Odd_Box_2.2-00.*" }' "$conf" || fail "the odd card's capture does not drive: $(cat "$conf")"
grep -qF 'priority.driver = 3100' "$conf" || fail 'no capture driver priority'
! grep -q 'alsa_input.usb-Focusrite_Scarlett_4i4_USB' "$conf" || fail 'a tie went to capture'
studio_if_status | grep -qF 'except usb-Odd_Box_2+2-00: its capture endpoint has the finer packets' || fail "status: $(studio_if_status)"
rm -rf "$NIRUX_AUDIO_PROC"; : > "$TEST/card-ids"
studio_if_apply > /dev/null
! grep -qF 'priority.driver = 3100' "$conf" || fail 'the capture driver stayed after the card went'
# A file of the user's own that sets priority.driver (othala's
# 54-scarlett-playback-drives.conf) wins: the driver part is left out.
drv=$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/54-scarlett-playback-drives.conf
cat > "$drv" <<'OWN'
monitor.alsa.rules = [
  { matches = [ { node.name = "~alsa_output.usb-Focusrite_Scarlett_4i4.*" } ]
    actions = { update-props = { priority.driver = 3000 } } }
]
OWN
studio_if_apply > /dev/null
! grep -q 'priority.driver' "$conf" || fail 'the driver part stayed beside a rule of the user'\''s own'
grep -q 'MOTU_M4' "$conf" || fail 'the profile part went with the driver part'
studio_if_status | grep -qF "clock driver: left to your own rule ($drv)" || fail "status: $(studio_if_status)"
rm -f "$drv"
studio_if_apply > /dev/null
grep -qF 'priority.driver = 3000' "$conf" || fail 'the driver part did not come back'
studio_if_status | grep -qF 'clock driver: the playback side of USB audio interfaces' || fail "status: $(studio_if_status)"
echo 'PASS: the playback side drives, a finer capture endpoint and a rule of your own win'

# A file of the same name that NIRUX did not write is kept.
studio_if_apply > /dev/null
cp "$conf" "$TEST/ours"
printf 'monitor.alsa.rules = []\n' > "$conf"
studio_if_apply > /dev/null 2>&1 || :
[ "$(cat "$conf")" = 'monitor.alsa.rules = []' ] || fail 'a foreign file of the same name was replaced'
cp "$TEST/ours" "$conf"

# WirePlumber 0.4: the Lua rule instead, the 0.5 one removed.
NIRUX_WIREPLUMBER_VERSION=0.4.13 studio_if_apply > /dev/null
[ -f "$lua" ] || fail 'no 0.4 Lua rule'
[ ! -e "$conf" ] || fail 'the 0.5 rule stayed on WirePlumber 0.4'
grep -qxF -- "-- NIRUX owner: $PREFIX" "$lua" || fail 'the Lua rule is not marked'
grep -qF '{ { "device.name", "matches", "alsa_card.usb-Focusrite_Scarlett*" } },' "$lua" || fail 'Lua: Scarlett card'
grep -qF '{ { "node.name", "matches", "alsa_output.usb-MOTU_M4*" } },' "$lua" || fail 'Lua: MOTU node'
grep -qF 'apply_properties = { ["device.profile"] = "pro-audio" },' "$lua" || fail 'Lua: profile'
grep -qF 'apply_properties = { ["session.suspend-timeout-seconds"] = 0 },' "$lua" || fail 'Lua: suspend'
[ "$(grep -c '^table.insert(alsa_monitor.rules, {$' "$lua")" = 3 ] || fail 'Lua: not three rules'
grep -qF '{ { { "node.name", "matches", "alsa_output.usb-*" } } },' "$lua" || fail 'Lua: playback driver'
grep -qF 'apply_properties = { ["priority.driver"] = 3000 },' "$lua" || fail 'Lua: driver priority'
[ "$(tr -cd '{' < "$lua" | wc -c)" = "$(tr -cd '}' < "$lua" | wc -c)" ] || fail 'Lua: unbalanced braces'
if command -v luac >/dev/null 2>&1; then luac -p "$lua" || fail 'Lua: syntax'; fi
NIRUX_WIREPLUMBER_VERSION=0.5.8 studio_if_apply > /dev/null
[ -f "$conf" ] && [ ! -e "$lua" ] || fail 'back on 0.5 the files did not switch'
echo 'PASS: WirePlumber 0.4 gets the Lua rule'

# Opt-out: off removes the rule and is remembered by the next update.
out=$(audio_command studio-interfaces off)
[ ! -e "$conf" ] || fail 'off left the rule'
printf '%s\n' "$out" | grep -qF "removed: $conf" || fail "off said: $out"
[ "$(studio_if_policy)" = off ] || fail 'off was not remembered'
studio_if_apply > /dev/null
[ ! -e "$conf" ] || fail 'an update brought the rule back after off'
studio_if_doctor | grep -q 'studio interfaces: off' || fail 'doctor does not say off'
out=$(audio_command studio-interfaces on)
[ -f "$conf" ] || fail 'on did not write the rule'
printf '%s\n' "$out" | grep -qF "written: $conf" || fail "on said: $out"
[ "$(audio_command studio-interfaces on)" = 'studio interfaces: on (nothing changed)' ] || fail 'on twice changed something'
studio_if_doctor | grep -q 'use the pro-audio profile' || fail 'doctor does not report the rule'
! (audio_command studio-interfaces maybe) 2>/dev/null || fail 'a bad choice was accepted'
echo 'PASS: on, off and status'

# A WirePlumber that started before the rule: status and doctor say restart.
pgrep() { echo 4242; }
ps() { echo '  3600'; }
touch "$conf"
studio_if_doctor | grep -q 'newer than the running WirePlumber' || fail 'doctor did not ask for a restart'
studio_if_status | grep -q 'started before the rule' || fail 'status did not ask for a restart'
ps() { echo '  1'; }
touch -d '2001-01-01' "$conf"
! studio_if_status | grep -q 'started before the rule' || fail 'restart asked for an old rule'
unset -f pgrep ps

# No WirePlumber: nothing written, nothing said by doctor.
rm -f "$conf"
NIRUX_WIREPLUMBER_VERSION=none studio_if_apply > /dev/null
[ -z "$(NIRUX_WIREPLUMBER_VERSION=none studio_if_doctor)" ] || fail 'doctor spoke without WirePlumber'
[ ! -e "$conf" ] || fail 'a rule without WirePlumber'

# Uninstall removes the rule and the choice.
studio_if_apply > /dev/null
studio_if_remove
[ ! -e "$conf" ] && [ ! -e "$lua" ] && [ ! -e "$STUDIO_IF_POLICY" ] || fail 'uninstall left the rule'
echo 'PASS: studio interfaces in the pro-audio profile'
