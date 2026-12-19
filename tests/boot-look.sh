#!/bin/sh
# NIRUX 0.15.47: the boot look is haxxrain-calm, with the logo and colours
# NIRULOCK draws for the active theme (nirulock --boot-look DIR). An older
# NIRULOCK, or none, gives no look (nirusplash then uses its own copy); the
# fingerprint tells an update when the look changed; nirux boot style takes
# only the two styles. Offline, with stub programs.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1
mkdir -p "$HOME" "$TEST/bin"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# A NIRULOCK with --boot-look.
cat > "$TEST/bin/new-lock" <<'STUB'
#!/bin/sh
[ "$1" = --boot-look ] || exit 2
mkdir -p "$2" && printf 'PNG' > "$2/logo.png" && printf 'accent = "e8a848"\n' > "$2/look.toml"
STUB
# One from before 0.52: an unknown argument.
printf '#!/bin/sh\necho "nirulock: unknown argument" >&2\nexit 2\n' > "$TEST/bin/old-lock"
chmod 755 "$TEST/bin/new-lock" "$TEST/bin/old-lock"

d=$(boot_look_dir "$TEST/bin/new-lock" "$TEST/look")
[ "$d" = "$TEST/look" ] || fail "no look from a NIRULOCK that writes one: '$d'"
s1=$(boot_look_sum "$d")
[ "${#s1}" = 16 ] || fail "fingerprint: $s1"
printf 'accent = "33cc66"\n' > "$TEST/look/look.toml"
[ "$(boot_look_sum "$d")" != "$s1" ] || fail 'another colour gives the same fingerprint'
d=$(boot_look_dir "$TEST/bin/old-lock" "$TEST/look")
[ -z "$d" ] || fail "an old NIRULOCK gave a look: '$d'"
[ ! -e "$TEST/look" ] || fail 'a stale look was left'
d=$(boot_look_dir "$TEST/bin/missing" "$TEST/look")
[ -z "$d" ] || fail 'a missing NIRULOCK gave a look'
[ "$(boot_look_sum '')" = bundled ] || fail 'no look is not "bundled"'

# nirux boot style: only haxxrain-calm and ascii.
if (boot_command style vaporwave >/dev/null 2>&1); then fail 'an unknown boot style was taken'; fi
BOOT_SPLASH_STATE=$TEST/state
[ "$(boot_command style)" = haxxrain-calm ] || fail 'no state is not haxxrain-calm'
printf 'style=ascii\n' > "$BOOT_SPLASH_STATE"
[ "$(boot_command style)" = ascii ] || fail 'the recorded style is not shown'
echo 'boot-look: ok'
