#!/bin/sh
# A named release that GitHub no longer has (only the two newest are kept) is
# refused at once with the versions that exist; an existing release or an
# unanswered check goes on as before.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
mkdir -p "$TEST/bin" "$TEST/home"
# A curl whose HEAD check answers $CODE and whose release list names two tags.
cat > "$TEST/bin/curl" <<'CURL'
#!/bin/sh
for arg in "$@"; do
  case "$arg" in
    -w) printf '%s' "$CODE"; exit 0 ;;
    *api.github.com*releases*) printf '[{"tag_name": "v0.12.421"}, {"tag_name": "v0.12.420"}]\n'; exit 0 ;;
  esac
done
exit 22
CURL
chmod +x "$TEST/bin/curl"
export PATH="$TEST/bin:$PATH" HOME="$TEST/home" NIRUX_LIBRARY=1
. "$SOURCE/nirux"
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

export CODE=404
if (release_missing_check 0.12.300) 2>"$TEST/err"; then fail 'a missing release was not refused'; fi
grep -q 'NIRUX 0.12.300 is not available' "$TEST/err" || fail 'no explanation for a missing release'
grep -q ': 0.12.421, 0.12.420\.' "$TEST/err" || fail "the available releases were not named: $(cat "$TEST/err")"
grep -q 'nirux rollback' "$TEST/err" || fail 'no way back was offered'

for CODE in 200 000 ''; do
  export CODE
  (release_missing_check 0.12.421) 2>"$TEST/err" || fail "check stopped an update with answer '$CODE'"
  [ ! -s "$TEST/err" ] || fail "check printed for answer '$CODE'"
done
echo 'release-missing: ok'
