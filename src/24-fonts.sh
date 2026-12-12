# ── Nirufont: the fonts of the suite ────────────────────────────────────────
# Nirufont (nirucon/nirufont) is a core component like the programs: the
# manifest pins it ("nirufont VERSION"), its release is signed like theirs
# (SHA256SUMS.minisig, "release:nirufont VERSION") and its one asset is the
# font archive nirufont-VERSION.tar.gz. It installs no program: the apply step
# puts its TTF files in the user's font folder, writes a fontconfig file and
# updates the font cache. When NIRUX manages the login screen, a copy goes to
# /usr/local/share/fonts/nirufont too, because the greeter is another user.
# The apps ask for Nirufont first and keep the fonts the suite used before
# (JetBrains Mono, Font Awesome, the Nerd Font symbols, Noto Sans) as their
# fallback, so a computer without Nirufont still draws every screen.
# docs/manual: the Fonts chapter.
FONTS_USER_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/fonts/nirufont
FONTS_SYSTEM_DIR=$ROOT/usr/local/share/fonts/nirufont
FONTS_CONF=${XDG_CONFIG_HOME:-$HOME/.config}/fontconfig/conf.d/60-nirux-nirufont.conf
# The faces the suite needs; an archive without one of them is refused.
FONTS_REQUIRED='NirufontMono-Regular.ttf NirufontMono-Bold.ttf NirufontSans-Regular.ttf NirufontSans-SemiBold.ttf NirufontIcons-Outline.ttf NirufontIcons-Solid.ttf NirufontElderfutharkCarved-Regular.ttf NirufontElderfutharkLine-Regular.ttf'
# The families fontconfig must resolve to a Nirufont file (doctor).
FONTS_FAMILIES='Nirufont Mono|Nirufont Sans|Nirufont Icons|Nirufont Elderfuthark Carved|Nirufont Elderfuthark Line'

# The pinned Nirufont version of a manifest; empty when it pins none (a
# release from before Nirufont).
fonts_pinned() { # MANIFEST
  awk '$1 == "nirufont" && NF == 2 {print $2; exit}' "$1" 2>/dev/null || :
}
# The release file of Nirufont VERSION.
fonts_archive_name() { say "nirufont-$1.tar.gz"; }

# Unpack the verified archive of VERSION into DIR/ttf and check it: the
# required faces, nothing outside the release folder, the version it states.
fonts_unpack() { # VERSION DIR
  fu_archive=$WORK/download/nirufont/$(fonts_archive_name "$1")
  [ -f "$fu_archive" ] || die "release nirufont $1 is missing $(fonts_archive_name "$1")"
  rm -rf "$2"
  mkdir -p "$2" || die 'could not create the font extraction directory'
  # Only the release folder's own files: no absolute paths, no "..".
  if tar -tzf "$fu_archive" | grep -v "^nirufont-$1/" | grep -q .; then
    die "nirufont $1: the archive holds files outside nirufont-$1/"
  fi
  tar -xzf "$fu_archive" -C "$2" --no-same-owner "nirufont-$1/ttf" "nirufont-$1/VERSION" \
    || die "could not extract nirufont $1"
  # VERSION reads "0.1.1 2026-12-12": the version, then the release date.
  [ "$(awk 'NR == 1 {print $1}' "$2/nirufont-$1/VERSION")" = "$1" ] || die "nirufont archive is not version $1"
  for fu_face in $FONTS_REQUIRED; do
    [ -s "$2/nirufont-$1/ttf/$fu_face" ] || die "nirufont $1 is missing $fu_face"
  done
  mv "$2/nirufont-$1/ttf" "$2/ttf" && say "$1" > "$2/VERSION" && rm -rf "$2/nirufont-$1"
}
# Staging: the archive was downloaded and checked like every release file;
# it must also unpack to a complete set before the generation is built.
fonts_verify_staged() { # VERSION
  fonts_unpack "$1" "$WORK/fonts-check"
  rm -rf "$WORK/fonts-check"
}

# The fontconfig file NIRUX owns. It does not change what other programs
# pick: the generic families (sans-serif, serif, monospace) only gain the
# Nirufont icons and runes at the end of their fallback list, so a character
# no other font has (an icon in a terminal, a rune in a web page) is drawn.
# Asking for a Nirufont family that is missing (a broken install) gives the
# font the suite used before.
fonts_conf_text() {
  cat <<'EOF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<!-- NIRUX owner: nirufont. Written by nirux; edit a copy under another name.
     The NIRUX apps ask for Nirufont by name. This file only adds the icons and
     the runes as the last fallback of the generic families, and names the
     fonts used when a Nirufont family is missing. -->
<fontconfig>
  <alias binding="weak">
    <family>sans-serif</family>
    <default><family>Nirufont Icons</family><family>Nirufont Elderfuthark Line</family></default>
  </alias>
  <alias binding="weak">
    <family>serif</family>
    <default><family>Nirufont Icons</family><family>Nirufont Elderfuthark Line</family></default>
  </alias>
  <alias binding="weak">
    <family>monospace</family>
    <default><family>Nirufont Icons</family><family>Nirufont Elderfuthark Line</family></default>
  </alias>
  <alias binding="same">
    <family>Nirufont Mono</family>
    <accept><family>JetBrains Mono</family><family>DejaVu Sans Mono</family></accept>
  </alias>
  <alias binding="same">
    <family>Nirufont Mono Lig</family>
    <accept><family>Nirufont Mono</family><family>JetBrains Mono</family></accept>
  </alias>
  <alias binding="same">
    <family>Nirufont Sans</family>
    <accept><family>Inter</family><family>Noto Sans</family><family>DejaVu Sans</family></accept>
  </alias>
  <alias binding="same">
    <family>Nirufont Elderfuthark Carved</family>
    <accept><family>Nirufont Elderfuthark Line</family></accept>
  </alias>
</fontconfig>
EOF
}
fonts_conf_owned() {
  [ -f "$FONTS_CONF" ] && grep -q '<!-- NIRUX owner: nirufont\.' "$FONTS_CONF" 2>/dev/null
}

# Copy the faces of DIR/ttf into DEST (Nirufont files only: other fonts in
# the folder stay). True when something changed.
fonts_copy() { # DIR DEST
  fc_changed=1
  if [ -d "$2" ] && [ "$(cat "$2/VERSION" 2>/dev/null || :)" = "$(cat "$1/VERSION")" ]; then
    fc_changed=0
    for fc_face in "$1"/ttf/Nirufont*.ttf; do
      cmp -s "$fc_face" "$2/${fc_face##*/}" || { fc_changed=1; break; }
    done
  fi
  [ "$fc_changed" = 1 ] || return 1
  mkdir -p "$2" || die "could not create $2"
  rm -f "$2"/Nirufont*.ttf
  cp "$1"/ttf/Nirufont*.ttf "$2"/ || die "could not install the fonts in $2"
  chmod 644 "$2"/Nirufont*.ttf
  cp "$1/VERSION" "$2/VERSION" && chmod 644 "$2/VERSION"
  return 0
}

# Apply: the pinned Nirufont for this user, the fontconfig file, the cache,
# and the system copy for the login screen.
install_fonts() {
  if_version=$(fonts_pinned "$WORK/generation/manifest")
  [ -n "$if_version" ] || return 0
  if_dir=$WORK/fonts-unpack
  fonts_unpack "$if_version" "$if_dir"
  if_changed=0
  fonts_copy "$if_dir" "$FONTS_USER_DIR" && if_changed=1
  if [ ! -f "$FONTS_CONF" ] || fonts_conf_owned; then
    fonts_conf_text > "$WORK/nirufont.conf"
    if ! cmp -s "$WORK/nirufont.conf" "$FONTS_CONF"; then
      mkdir -p "${FONTS_CONF%/*}" || die 'could not create the fontconfig folder'
      install -m 644 "$WORK/nirufont.conf" "$FONTS_CONF" || die 'could not install the fontconfig file'
      if_changed=1
    fi
  else
    say "Keeping $FONTS_CONF (changed by hand)"
  fi
  if [ "$if_changed" = 1 ] && command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "${FONTS_USER_DIR%/*}" >/dev/null 2>&1 || :
    say "Installed Nirufont $if_version"
  fi
  fonts_system_apply "$if_dir" "$if_version"
  rm -rf "$if_dir"
}
# The login screen runs as the greeter's user, who cannot read this user's
# fonts: with a NIRUX greeter the same files go to /usr/local/share/fonts.
fonts_system_apply() { # DIR VERSION
  fs_greeter=0
  [ -f "$ROOT/usr/local/bin/nirulogin" ] && fs_greeter=1
  { [ -f "$ROOT/etc/sddm.conf.d/50-nirux.conf" ] || [ -f "$ROOT/usr/share/lightdm/lightdm-gtk-greeter.conf.d/50-nirux.conf" ]; } && fs_greeter=1
  [ "$fs_greeter" = 1 ] || return 0
  if [ "$(cat "$FONTS_SYSTEM_DIR/VERSION" 2>/dev/null || :)" = "$2" ]; then
    fs_same=1
    for fs_face in "$1"/ttf/Nirufont*.ttf; do
      cmp -s "$fs_face" "$FONTS_SYSTEM_DIR/${fs_face##*/}" || { fs_same=0; break; }
    done
    [ "$fs_same" = 0 ] || return 0
  fi
  as_root install -d -m 755 "$FONTS_SYSTEM_DIR" || { say 'nirux: could not install Nirufont for the login screen' >&2; return 0; }
  for fs_face in "$1"/ttf/Nirufont*.ttf "$1/VERSION"; do
    as_root install -m 644 "$fs_face" "$FONTS_SYSTEM_DIR/${fs_face##*/}" || :
  done
  # The nightly update leaves root steps for later; the cache is then
  # rebuilt by fontconfig itself when the greeter starts.
  [ "${NIRUX_AUTO:-0}" = 1 ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] ||
    as_root fc-cache -f "$FONTS_SYSTEM_DIR" >/dev/null 2>&1 || :
}
# Uninstall: what NIRUX put in place, and nothing else.
fonts_uninstall() {
  if [ -f "$FONTS_USER_DIR/VERSION" ]; then
    rm -f "$FONTS_USER_DIR"/Nirufont*.ttf "$FONTS_USER_DIR/VERSION"
    rmdir "$FONTS_USER_DIR" 2>/dev/null || :
  fi
  ! fonts_conf_owned || rm -f "$FONTS_CONF"
  if [ -f "$FONTS_SYSTEM_DIR/VERSION" ]; then
    as_root rm -rf "$FONTS_SYSTEM_DIR" || :
  fi
  ! command -v fc-cache >/dev/null 2>&1 || fc-cache -f >/dev/null 2>&1 || :
}

# The installed Nirufont version (the user's copy); empty when none.
fonts_installed_version() { cat "$FONTS_USER_DIR/VERSION" 2>/dev/null || :; }
# doctor: one line per finding, "ok", "warn" or "fail" first. Installed, the
# pinned version, fontconfig resolves every family to a Nirufont file, and
# the icons are in the fonts the bar uses (Mono with its icons merged in).
fonts_doctor() { # PINNED_VERSION
  fd_pinned=$1
  fd_installed=$(fonts_installed_version)
  if [ -z "$fd_installed" ] && [ -z "$fd_pinned" ]; then
    say 'ok fonts: this NIRUX release pins no Nirufont (the apps use JetBrains Mono, Font Awesome and Noto Sans)'
    return 0
  fi
  if [ -z "$fd_installed" ]; then
    say "fail fonts: Nirufont is not installed (the apps use the older fonts: JetBrains Mono, Font Awesome, Noto Sans); run nirux update or nirux repair"
    return 0
  fi
  if [ -n "$fd_pinned" ] && [ "$fd_installed" != "$fd_pinned" ]; then
    say "warn fonts: Nirufont $fd_installed is installed but this release pins $fd_pinned; run nirux update"
  fi
  if ! command -v fc-match >/dev/null 2>&1; then
    say 'warn fonts: fc-match is missing (install fontconfig); cannot check the font families'
    return 0
  fi
  fd_bad=
  fd_ifs=$IFS; IFS='|'
  for fd_family in $FONTS_FAMILIES; do
    fd_got=$(fc-match -f '%{family[0]}' "$fd_family" 2>/dev/null || :)
    [ "$fd_got" = "$fd_family" ] || fd_bad="$fd_bad, $fd_family"
  done
  IFS=$fd_ifs
  if [ -n "$fd_bad" ]; then
    say "fail fonts: fontconfig does not find ${fd_bad#, } (run fc-cache -f, or nirux repair)"
    return 0
  fi
  # The icons: the NIRUX logo and a bar icon must be in Nirufont Mono, Outline
  # and Solid, as fontconfig sees them.
  fd_missing=
  for fd_cp in 100000 100106 108106; do
    fc-list "Nirufont Mono:style=Regular:charset=$fd_cp" file 2>/dev/null | grep -q . || fd_missing="$fd_missing U+$fd_cp"
  done
  if [ -n "$fd_missing" ]; then
    say "fail fonts: Nirufont Mono lacks the icons$fd_missing (a damaged install: nirux repair)"
    return 0
  fi
  if [ -f "$FONTS_CONF" ] && ! fonts_conf_owned; then
    say "ok fonts: Nirufont $fd_installed (the fontconfig file $FONTS_CONF was changed by hand and is kept)"
  else
    say "ok fonts: Nirufont $fd_installed; Mono, Sans, Icons and the runes resolve, the icons render"
  fi
}
