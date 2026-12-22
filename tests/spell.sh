#!/bin/sh
# shellcheck disable=SC2034 # variables are read by the sourced nirux functions
# nirux spell and the dictionaries NIRUNOTE 1.4 checks
# spelling with. The desktop packages carry Swedish and English on Debian and
# Void; on Arch, which packages no Swedish Hunspell dictionary, install/update
# puts the pinned download in /usr/share/hunspell (checked by SHA-256, owned
# through a sidecar record) unless a Swedish dictionary is already there. A
# download that fails or does not match installs nothing and never stops the
# update; the nightly update leaves it pending; uninstall removes only NIRUX's
# files. Offline: the "pinned" files are local fakes with their own sums.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_DATA_HOME=$HOME/.local/share NIRUX_LIBRARY=1
export NIRUX_SYSTEM_SNAPSHOT=0 NIRUX_FETCH_ATTEMPTS=1
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/work" "$TEST/dl/sv_SE"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
WORK=$TEST/work
NIRUX_AUTO=0
SYS=$NIRUX_SYSTEM_ROOT
HS=$SYS/usr/share/hunspell

# The real pins: three Swedish files and two English ones, 64-hex sums.
[ "$(spell_pinned sv | wc -l)" = 3 ] || fail "Swedish pins"
[ "$(spell_pinned en | wc -l)" = 2 ] || fail "English pins"
spell_pinned sv | awk '$3 !~ /^[0-9a-f]{64}$/ {exit 1}' || fail "a pinned sum is not SHA-256"
# Package names per distribution, also in the desktop packages.
[ "$(spell_packages_for debian sv)" = 'hunspell hunspell-sv' ] || fail "debian sv"
[ "$(spell_packages_for void sv)" = 'hunspell hunspell-sv' ] || fail "void sv"
[ -z "$(spell_packages_for arch sv)" ] || fail "arch has no Swedish package"
[ "$(spell_packages_for arch en)" = 'hunspell hunspell-en_us' ] || fail "arch en"
for os in debian void; do
  distribution_packages_for "$os" | tr ' ' '\n' | grep -qx hunspell-sv || fail "$os desktop packages lack hunspell-sv"
done
for os in arch void; do
  distribution_packages_for "$os" | tr ' ' '\n' | grep -qx lame || fail "$os desktop packages lack lame (MP3 export)"
done
distribution_packages_for debian | tr ' ' '\n' | grep -qx libmp3lame0 || fail "debian desktop packages lack libmp3lame0 (MP3 export)"
distribution_packages_for arch | tr ' ' '\n' | grep -qx hunspell-en_us || fail "arch desktop packages lack hunspell-en_us"

# Fake pins: local files with their own sums.
printf 'SET UTF-8\n' > "$TEST/dl/sv_SE/sv_SE.aff"
printf '1\nhej\n' > "$TEST/dl/sv_SE/sv_SE.dic"
printf 'license\n' > "$TEST/dl/sv_SE/LICENSE_sv_SE.txt"
sum() { sha256sum "$TEST/dl/sv_SE/$1" | cut -d ' ' -f1; }
spell_pinned() {
  [ "$1" = sv ] || return 0
  say "sv_SE/sv_SE.aff sv_SE.aff $(sum sv_SE.aff)"
  say "sv_SE/sv_SE.dic sv_SE.dic $(sum sv_SE.dic)"
  say "sv_SE/LICENSE_sv_SE.txt LICENSE_sv_SE.txt $(sum LICENSE_sv_SE.txt)"
}
export NIRUX_SPELL_DICT_URL="file://$TEST/dl" NIRUX_SPELL_APPLY=1

# Not Arch: nothing.
OS=debian spell_apply
[ ! -e "$HS/sv_SE.dic" ] || fail "spell_apply wrote on Debian"
# Arch, no Swedish dictionary: installed and owned.
OS=arch
spell_apply > "$TEST/out"
[ -s "$HS/sv_SE.dic" ] && [ -s "$HS/sv_SE.aff" ] || fail "not installed on Arch"
spell_pinned_ours sv || fail "not owned"
grep -q 'Swedish dictionary' "$TEST/out" || fail "no message"
[ "$(spell_found sv)" = "$HS/sv_SE" ] || fail "spell_found: $(spell_found sv)"
spell_status > "$TEST/status" || fail "status with Swedish"
grep -q "^Swedish  sv_SE" "$TEST/status" || fail "status: $(cat "$TEST/status")"
grep -q '^English  missing' "$TEST/status" || fail "status English"
# Again: unchanged files are not rewritten.
touch -d '2001-01-01' "$HS/sv_SE.dic"
spell_apply >/dev/null
[ "$(date -r "$HS/sv_SE.dic" +%Y)" = 2001 ] || fail "rewrote an unchanged dictionary"
# Uninstall removes NIRUX's files only.
spell_remove
[ ! -e "$HS/sv_SE.dic" ] || fail "remove left the dictionary"
# A dictionary from elsewhere is left alone (and spell_remove keeps it).
mkdir -p "$HS"; printf 'SET UTF-8\n' > "$HS/sv_SE.aff"; printf '1\nmine\n' > "$HS/sv_SE.dic"
spell_apply >/dev/null
grep -q mine "$HS/sv_SE.dic" || fail "replaced another dictionary"
spell_remove
grep -q mine "$HS/sv_SE.dic" || fail "removed another dictionary"
rm -f "$HS/sv_SE.aff" "$HS/sv_SE.dic"
# A download that does not match: nothing installed, the update goes on.
printf 'tampered\n' >> "$TEST/dl/sv_SE/sv_SE.dic"
spell_pinned() {
  [ "$1" = sv ] || return 0
  say "sv_SE/sv_SE.aff sv_SE.aff $(sum sv_SE.aff)"
  say "sv_SE/sv_SE.dic sv_SE.dic 0000000000000000000000000000000000000000000000000000000000000000"
}
spell_apply 2> "$TEST/err" || fail "a bad download stopped the update"
[ ! -e "$HS/sv_SE.dic" ] && [ ! -e "$HS/sv_SE.aff" ] || fail "installed a bad download"
grep -q 'does not match' "$TEST/err" || fail "no checksum message: $(cat "$TEST/err")"
# The nightly update leaves it for the next nirux update.
NIRUX_AUTO=1
spell_apply
grep -q 'Swedish spelling dictionary' "$PENDING_SYSTEM" || fail "not pending"
NIRUX_AUTO=0
# --user: the user's folder, no root.
spell_pinned() {
  [ "$1" = sv ] || return 0
  say "sv_SE/sv_SE.aff sv_SE.aff $(sum sv_SE.aff)"
}
spell_install sv 1 >/dev/null || fail "--user install"
[ -s "$XDG_DATA_HOME/nirunote/dictionaries/sv_SE.aff" ] || fail "--user wrote nothing"
# The command line.
( spell_command install fr ) 2>/dev/null && fail "accepted fr"
usage | grep -q 'nirux spell' || fail "usage"

# The command itself runs under set -eu: a language without a dictionary in
# the last folder looked at must still get its line (0.15.54 printed nothing).
mkdir -p "$XDG_DATA_HOME/nirunote/dictionaries"
printf 'SET UTF-8\n' > "$XDG_DATA_HOME/nirunote/dictionaries/sv_SE.aff"
printf '1\nhej\n' > "$XDG_DATA_HOME/nirunote/dictionaries/sv_SE.dic"
out=$(sh "$SOURCE/nirux" spell status 2>&1) || fail "nirux spell status failed with Swedish present: $out"
printf '%s\n' "$out" | grep -q '^Swedish .*sv_SE' || fail "nirux spell status has no Swedish line: $out"
printf '%s\n' "$out" | grep -q '^English' || fail "nirux spell status has no English line: $out"
echo "spell: ok"
