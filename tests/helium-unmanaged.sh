#!/bin/sh
# A Helium NIRUX does not manage (a distribution package such as Debian's
# helium-bin from pkg.helium.computer, or a file of the user's in the prefix):
# nirux update and nirux doctor warn, name the package and its source, explain
# how to switch, and remove nothing. Once NIRUX manages its own Helium, one on
# PATH no longer takes its place. Offline, with stand-in package tools.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1 NIRUX_SYSTEM_BROWSER=none
mkdir -p "$HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ROOT=$TEST/system
BIN=$TEST/prefix/bin
STATE=$TEST/state
mkdir -p "$BIN" "$STATE" "$TEST/opt/helium" "$TEST/usr-bin" "$TEST/tools" "$ROOT/etc/apt/sources.list.d"
# The Debian package: /usr/bin/helium -> /opt/helium/helium.
printf '#!/bin/sh\necho "Helium 0.7.1.1"\n' > "$TEST/opt/helium/helium"
chmod 755 "$TEST/opt/helium/helium"
ln -s "$TEST/opt/helium/helium" "$TEST/usr-bin/helium"
printf 'deb [signed-by=/usr/share/keyrings/helium.gpg] https://pkg.helium.computer/apt stable main\n' \
  > "$ROOT/etc/apt/sources.list.d/helium.list"
printf 'deb http://deb.debian.org/debian trixie main\n' > "$ROOT/etc/apt/sources.list.d/debian.list"
cat > "$TEST/tools/dpkg-query" <<EOF
#!/bin/sh
[ "\$1" = -S ] || exit 2
case "\$2" in "$TEST/opt/helium/helium") echo "helium-bin: \$2"; exit 0 ;; esac
echo "dpkg-query: no path found matching pattern \$2" >&2; exit 1
EOF
chmod 755 "$TEST/tools/dpkg-query"
PATH=$TEST/tools:$TEST/usr-bin:$PATH
# shellcheck disable=SC2034 # read by the nirux functions sourced above
OS=debian

# Found, with its package and source, unless NIRUX_SYSTEM_BROWSER=none.
[ "$(NIRUX_SYSTEM_BROWSER='' browser_unmanaged)" = "$TEST/usr-bin/helium" ] || fail 'the Helium on PATH is not found'
! browser_unmanaged >/dev/null || fail 'NIRUX_SYSTEM_BROWSER=none does not ignore it'
[ "$(browser_unmanaged_package "$TEST/usr-bin/helium")" = helium-bin ] || fail 'the package is not found through the link'
[ "$(browser_unmanaged_sources)" = "$ROOT/etc/apt/sources.list.d/helium.list" ] || fail "sources: $(browser_unmanaged_sources)"

out=$(NIRUX_SYSTEM_BROWSER='' browser_unmanaged_note "$TEST/usr-bin/helium")
for want in "warning: the Helium at $TEST/usr-bin/helium ($TEST/opt/helium/helium) is not the one NIRUX manages (package helium-bin)." \
    'hardware video with VA-API' 'sudo apt remove helium-bin' 'its package source: /etc/apt/sources.list.d/helium.list' \
    'nirux update --browser helium' 'NIRUX_SYSTEM_BROWSER=none nirux update --browser helium' 'NIRUX removes nothing by itself'; do
  printf '%s\n' "$out" | grep -qF -- "$want" || { printf '%s\n' "$out"; fail "the warning lacks: $want"; }
done
[ -x "$TEST/opt/helium/helium" ] && [ -f "$ROOT/etc/apt/sources.list.d/helium.list" ] || fail 'something was removed'
echo 'PASS: the warning names the package, the source and both ways to switch'

# Arch and Void name their own commands.
out=$(OS=arch NIRUX_SYSTEM_BROWSER='' browser_unmanaged_note "$TEST/usr-bin/helium")
printf '%s\n' "$out" | grep -qF 'sudo pacman -R helium-bin' || fail "arch: $out"
out=$(OS=void NIRUX_SYSTEM_BROWSER='' browser_unmanaged_note "$TEST/usr-bin/helium")
printf '%s\n' "$out" | grep -qF 'sudo xbps-remove helium-bin' || fail "void: $out"
# A Helium no package owns.
printf '#!/bin/sh\n' > "$TEST/usr-bin/helium-hand"; chmod 755 "$TEST/usr-bin/helium-hand"
out=$(browser_unmanaged_note "$TEST/usr-bin/helium-hand")
printf '%s\n' "$out" | grep -qF "remove the Helium at $TEST/usr-bin/helium-hand" || fail "no package: $out"
! printf '%s\n' "$out" | grep -q 'package helium' || fail "no package, yet one is named: $out"

# nirux doctor: warns unless Helium is opted out.
out=$(NIRUX_SYSTEM_BROWSER='' browser_unmanaged_doctor)
printf '%s\n' "$out" | grep -q '^warning: the Helium at' || fail "doctor: $out"
browser_policy_set none
[ -z "$(NIRUX_SYSTEM_BROWSER='' browser_unmanaged_doctor)" ] || fail 'doctor warned with Helium opted out'
browser_policy_set helium

# Update output: the warning comes with "Using the existing Helium".
out=$(BROWSER_EFFECTIVE=helium NIRUX_SYSTEM_BROWSER='' browser_install)
printf '%s\n' "$out" | grep -qF "Using the existing Helium at $TEST/usr-bin/helium" || fail "update: $out"
printf '%s\n' "$out" | grep -qF 'is not the one NIRUX manages' || fail "update did not warn: $out"
echo 'PASS: doctor and update warn'

# A file of the user's own as the prefix's helium.
printf '#!/bin/sh\n' > "$BIN/helium"; chmod 755 "$BIN/helium"
[ "$(browser_unmanaged)" = "$BIN/helium" ] || fail 'a foreign prefix helium is not reported'
out=$(browser_unmanaged_note "$BIN/helium")
printf '%s\n' "$out" | grep -qF "warning: $BIN/helium is not NIRUX's Helium launcher" || fail "prefix: $out"
printf '%s\n' "$out" | grep -qF "move $BIN/helium away" || fail "prefix: $out"
[ -f "$BIN/helium" ] || fail 'the prefix helium was removed'
rm -f "$BIN/helium"

# NIRUX's own Helium: a Helium later on PATH no longer replaces it, and
# nothing is warned about.
mkdir -p "$STATE/browser-current"
printf '#!/bin/sh\necho "Helium 0.8.0.1"\n' > "$STATE/browser-current/helium"
chmod 755 "$STATE/browser-current/helium"
ln -s "$STATE/browser-current/helium" "$BIN/helium"
browser_managed || fail 'the managed Helium is not recognised'
! NIRUX_SYSTEM_BROWSER='' browser_unmanaged >/dev/null || fail 'a Helium on PATH replaced the managed one'
[ "$(NIRUX_SYSTEM_BROWSER='' browser_path)" = "$BIN/helium" ] || fail 'browser_path is not the managed Helium'
[ -z "$(NIRUX_SYSTEM_BROWSER='' browser_unmanaged_doctor)" ] || fail 'doctor warned about a managed Helium'
echo 'PASS: Helium that NIRUX does not manage'
