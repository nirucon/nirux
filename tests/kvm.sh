#!/bin/sh
# nirux kvm hands the work to niructl kvm (NIRUWM 0.57): every argument as
# given, a missing ddcutil stops setup and switch with the extras hint, and
# a NIRUWM without niructl kvm says so. Offline, with a fake niructl.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
mkdir -p "$TEST/prefix/bin" "$TEST/path"
printf '#!/bin/sh\nprintf "%%s|" "$@" >> %s/calls\necho >> %s/calls\n' "$TEST" "$TEST" > "$TEST/prefix/bin/niructl"
chmod 755 "$TEST/prefix/bin/niructl"
for p in sh env cat printf echo mkdir rm dirname uname id grep sed awk tr head; do
  [ -x "/usr/bin/$p" ] && ln -sf "/usr/bin/$p" "$TEST/path/$p" || ln -sf "/bin/$p" "$TEST/path/$p" 2>/dev/null || :
done
run() { env PATH="$TEST/path" NIRUX_PREFIX="$TEST/prefix" sh "$SOURCE/nirux" kvm "$@"; }
run > /dev/null || fail 'nirux kvm (list) failed'
grep -qx 'kvm|help|' "$TEST/calls" || fail 'no capability check'
grep -qx 'kvm|' "$TEST/calls" || fail "list was not handed on: $(cat "$TEST/calls")"
run setup > "$TEST/out" 2>&1 && fail 'setup without ddcutil'
grep -q 'nirux extras install ddc' "$TEST/out" || fail "no extras hint: $(cat "$TEST/out")"
printf '#!/bin/sh\nexit 0\n' > "$TEST/path/ddcutil"; chmod 755 "$TEST/path/ddcutil"
: > "$TEST/calls"
run setup --input '2=0x0f:othala:Display Port' > /dev/null || fail 'setup failed'
grep -qx 'kvm|setup|--input|2=0x0f:othala:Display Port|' "$TEST/calls" || fail "arguments changed: $(cat "$TEST/calls")"
run switch 2 > /dev/null || fail 'switch failed'
grep -qx 'kvm|switch|2|' "$TEST/calls" || fail 'switch not handed on'
printf '#!/bin/sh\n[ "$2" = help ] && exit 1\nexit 0\n' > "$TEST/prefix/bin/niructl"
run list > "$TEST/out" 2>&1 && fail 'an old NIRUWM was accepted'
grep -q 'NIRUWM 0.57 or later' "$TEST/out" || fail "no version hint: $(cat "$TEST/out")"
echo 'kvm: ok'
