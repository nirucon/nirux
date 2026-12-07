#!/bin/sh
# NIRUX 0.12.278: picom draws on the graphics card. A new picom.conf uses glx
# with vsync; one that NIRUX wrote and that is still on xrender moves to glx
# once, with a copy; the user's own files and a later return to xrender are
# left alone.
# Offline: nothing outside a temporary HOME is touched.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state XDG_CACHE_HOME=$HOME/.cache
export NIRUX_LIBRARY=1
mkdir -p "$XDG_CONFIG_HOME"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
CONF=$XDG_CONFIG_HOME/picom.conf
MARKER=$STATE/picom-glx-0.12.278
old_default() {
  cat > "$CONF" <<'EOF'
# NIRUX default compositor. Edit or remove this file freely.
backend = "xrender";
inactive-opacity = 0.94;
active-opacity = 1.0;
shadow = true;
shadow-radius = 12;
shadow-opacity = 0.35;
EOF
}

# 1. A new file: glx with vsync, and the old migration leaves it alone.
mkdir -p "$TEST/bin"; printf '#!/bin/sh\nexit 0\n' > "$TEST/bin/picom"; chmod +x "$TEST/bin/picom"
PATH=$TEST/bin:$PATH install_picom_config >/dev/null
grep -qx 'backend = "glx";' "$CONF" || fail 'new file is not on glx'
grep -qx 'vsync = true;' "$CONF" || fail 'new file has no vsync'
cp "$CONF" "$TEST/new"; migrate_picom_backend >/dev/null
cmp -s "$CONF" "$TEST/new" || fail 'migration changed a new glx file'
echo 'OK   a new picom.conf draws on the graphics card'

# 2. NIRUX's old default, with the user's own lines after it: moved once.
rm -f "$MARKER"; old_default
printf "shadow-exclude = [ \"class_g = 'Steam'\" ];\n" >> "$CONF"
cp "$CONF" "$TEST/before"
migrate_picom_backend >/dev/null
grep -qx 'backend = "glx";' "$CONF" || fail 'old default not moved to glx'
grep -qx 'vsync = true;' "$CONF" || fail 'vsync not added'
grep -q "class_g = 'Steam'" "$CONF" || fail 'user lines lost'
cmp -s "$CONF.bak-xrender-0.12.278" "$TEST/before" || fail 'no exact copy kept'
[ "$(grep -c '^backend' "$CONF")" = 1 ] || fail 'backend line duplicated'
echo 'OK   NIRUX'"'"'s old xrender default moves to glx, user lines and a copy kept'

# 3. A return to xrender after the migration is never undone.
sed -i 's/^backend = "glx";/backend = "xrender";/; /^vsync/d' "$CONF"
cp "$CONF" "$TEST/back"; migrate_picom_backend >/dev/null
cmp -s "$CONF" "$TEST/back" || fail 'a later choice of xrender was undone'
echo 'OK   a later return to xrender is kept'

# 4. The user's own file (no NIRUX header) or one with vsync is not touched.
rm -f "$MARKER"; printf 'backend = "xrender";\nshadow = false;\n' > "$CONF"; cp "$CONF" "$TEST/own"
migrate_picom_backend >/dev/null
cmp -s "$CONF" "$TEST/own" || fail "the user's own picom.conf was changed"
rm -f "$MARKER"; old_default; printf 'vsync = false;\n' >> "$CONF"; cp "$CONF" "$TEST/vs"
migrate_picom_backend >/dev/null
cmp -s "$CONF" "$TEST/vs" || fail 'a file with its own vsync choice was changed'
echo 'OK   own files and own vsync choices are left alone'

# NIRUX 0.12.398: DAW windows (marked _NIRUWM_DAW by NIRUWM) have no shadow
# and no fading. A new file has the lines; NIRUX's own previous file gets
# them once, with a copy; every other file is the user's and is left alone.
DAWMARK=$STATE/picom-daw-0.12.398
daw_lines() { grep -c '_NIRUWM_DAW = 1' "$CONF" || :; }
rm -f "$CONF"; PATH=$TEST/bin:$PATH install_picom_config >/dev/null
grep -qx 'shadow-exclude = \[ "_NIRUWM_DAW = 1" \];' "$CONF" || fail 'new file has no DAW shadow-exclude'
grep -qx 'fade-exclude = \[ "_NIRUWM_DAW = 1" \];' "$CONF" || fail 'new file has no DAW fade-exclude'
cp "$CONF" "$TEST/daw-new"; rm -f "$DAWMARK"; migrate_picom_daw >/dev/null
cmp -s "$CONF" "$TEST/daw-new" || fail 'the DAW migration changed a new file'
[ ! -e "$CONF.bak-0.12.398" ] || fail 'a copy was made of a new file'
echo 'OK   a new picom.conf leaves DAW windows without shadow and fading'

# The old xrender default goes through both migrations in one update.
rm -f "$MARKER" "$DAWMARK"; old_default; chmod 640 "$CONF"; cp "$CONF" "$TEST/xr"
migrate_picom_backend >/dev/null; cp "$CONF" "$TEST/glx"; migrate_picom_daw >/dev/null
cmp -s "$CONF.bak-0.12.398" "$TEST/glx" || fail 'no exact copy of the previous default'
cmp -s "$CONF" "$TEST/daw-new" || fail 'the migrated default differs from a new one'
[ "$(stat -c %a "$CONF")" = 640 ] || fail 'the file mode changed'
[ -e "$DAWMARK" ] || fail 'no DAW marker'
migrate_picom_daw >/dev/null; rm -f "$DAWMARK"; migrate_picom_daw >/dev/null
[ "$(daw_lines)" = 2 ] || fail 'the DAW lines were added twice'
echo 'OK   NIRUX'"'"'s previous default gets the DAW lines once, with a copy'

# A NIRUX file the user changed, or the user's own file: untouched, a hint.
rm -f "$CONF.bak-0.12.398"
for own in edited own steam; do
  rm -f "$DAWMARK"
  case $own in
    edited) cp "$TEST/glx" "$CONF"; printf 'shadow-radius = 20;\n' >> "$CONF" ;;
    own) printf 'backend = "glx";\nshadow = false;\n' > "$CONF" ;;
    steam) cp "$TEST/glx" "$CONF"; printf 'shadow-exclude = [\n  "class_g = '"'"'Steam'"'"'"\n];\n' >> "$CONF" ;;
  esac
  cp "$CONF" "$TEST/before-$own"
  out=$(migrate_picom_daw 2>&1)
  cmp -s "$CONF" "$TEST/before-$own" || fail "a $own picom.conf was changed"
  [ ! -e "$CONF.bak-0.12.398" ] || fail "a copy was made of a $own file"
  printf '%s' "$out" | grep -q '_NIRUWM_DAW' || fail "no hint for a $own file"
  # A file with its own shadow-exclude list must not be told to add a
  # second one: picom refuses a file with a setting twice.
  if [ "$own" = steam ]; then
    printf '%s' "$out" | grep -q 'to the shadow-exclude list' || fail 'the hint asks for a second shadow-exclude'
  fi
  [ -z "$(migrate_picom_daw 2>&1)" ] || fail "the hint for a $own file came twice"
done
# A symbolic link is never followed.
rm -f "$DAWMARK" "$CONF"; cp "$TEST/glx" "$TEST/target"; ln -s "$TEST/target" "$CONF"
migrate_picom_daw >/dev/null
cmp -s "$TEST/target" "$TEST/glx" || fail 'a linked picom.conf was changed'
rm -f "$CONF"
echo 'OK   own and edited files and links are left alone, with one hint'
echo 'PASS picom backend'
