# ── Apps in program generations ─────────────────────────────────────────────
# Optional apps (the extras with class `app` in the manifest) live in program
# generations like the core components: a selected app's programs, desktop
# entries, icons and data are staged into the generation, checked, and
# activated with it by the one `current` switch, so `nirux rollback` takes them
# back too. docs/design/gui-generations.md describes the model.
#
# Manifest line: NAME VERSION app repo=REPO (sums=SHA256|bundle=SHA256) source=SHA256
# sums= pins the release's SHA256SUMS (and through it every per-file asset),
# bundle= the prebuilt REPO-VERSION-x86_64-linux.tar.gz.

mf_class() { awk -v n="$2" '$1 == n && NF > 2 {print $3; exit}' "$1" 2>/dev/null || :; }
mf_version() { awk -v n="$2" '$1 == n {print $2; exit}' "$1" 2>/dev/null || :; }
mf_field() {
  awk -v n="$2" -v k="$3=" '$1 == n && NF > 2 {
    for (i = 4; i <= NF; i++) if (index($i, k) == 1) { print substr($i, length(k) + 1); exit }
  }' "$1" 2>/dev/null || :
}
# What each app brings besides its version: the integration facts, one per
# line (the pins are in the manifest). A release may ship the same lines as a
# `nirux-app` asset, which then takes precedence.
#   bin SRC                 a program (verified with --version)
#   desktop SRC             a desktop entry; Exec/TryExec point at $BIN
#   icon SRC                an icon (svg: scalable, png: 256x256)
#   mime SRC                a shared-mime package
#   data SRC DEST           a data directory, linked as one under ~/.local/share
#   config SRC DEST         copied to ~/.config/DEST once, when it is missing
#   root SRC TARGET MODE    a system file, installed with sudo
#   pkg OS PACKAGE...       runtime packages
#   needs APP               another app that is selected with this one
#   gendesktop NAME         an entry NIRUX writes (app_gendesktop_NAME)
#   post HOOK               app_post_HOOK runs after a version change
# SRC is a release asset (sums=), a path in the bundle (bundle=), or
# src:PATH in the pinned source archive.
app_spec_builtin() {
  case "$1" in
    nirunote)
      # NIRUNOTE 1.4: two launcher entries for the notes folder besides the
      # editor itself (today's note and the search over all notes).
      say 'bin nirunote'; say 'desktop nirunote.desktop'; say 'icon nirunote.svg'
      say 'gendesktop nirunote_daily'; say 'gendesktop nirunote_search' ;;
    niruflow|nirugame|nirutoday)
      say "bin $1"; say "desktop $1.desktop"; say "icon $1.svg" ;;
    nirupres)
      say 'bin nirupres'; say 'desktop nirupres.desktop'; say 'icon nirupres.svg'; say 'mime nirupres.xml' ;;
    nplay)
      say 'bin nplay'; say 'gendesktop nplay'; say 'config config.example.ini nplay/config.ini'
      say 'pkg debian mpv'; say 'pkg arch mpv'; say 'pkg void mpv'; say 'needs niruspot' ;;
    niruspot)
      # NPLAY's local Spotify engine (librespot crates); one glibc binary that
      # links the PulseAudio client library and ALSA.
      say 'bin niruspot'
      say 'pkg debian libpulse0'; say 'pkg arch libpulse alsa-lib'; say 'pkg void libpulseaudio alsa-lib' ;;
    niruamp)
      say 'bin niruamp'; say 'desktop src:assets/niruamp.desktop'; say 'icon src:assets/niruamp.svg'; say 'needs nplay'
      say 'needs niruauvi' ;;
    niruauvi)
      # The audio visualiser and its shared analysis service (spectrum and
      # levels for NIRUAMP, NIRULOCK and NIRUSCREENSAVER); one glibc binary
      # that loads the PulseAudio client library at run time.
      say 'bin niruauvi'; say 'desktop niruauvi.desktop'; say 'icon niruauvi.svg'
      say 'pkg debian libpulse0'; say 'pkg arch libpulse'; say 'pkg void libpulseaudio' ;;
    nirusec)
      say 'bin nirusec'; say 'desktop nirusec.desktop'; say 'icon nirusec.svg'
      say 'root nirusec /usr/local/libexec/nirusec-helper 755'
      say 'root se.nirucon.nirusec.policy /usr/share/polkit-1/actions/se.nirucon.nirusec.policy 644'
      say 'pkg debian ufw pkexec'; say 'pkg arch ufw polkit'; say 'pkg void ufw polkit' ;;
    niruremote)
      # An SSH peer runs niruremote (and the own-desktop helper beside it)
      # without ~/.local/bin on its PATH; the viewer runs on this machine.
      say 'bin niruremote'; say 'bin niruremote-viewer'; say 'bin niruremote-desktop'
      say 'root niruremote /usr/local/bin/niruremote 755'
      say 'root niruremote-desktop /usr/local/bin/niruremote-desktop 755' ;;
    docker-stacks) say 'bin docker-stacks' ;;
    niruchess)
      # One glibc binary (X11 and ALSA); network games need the LAN ports
      # open when the firewall is on (app_post_niruchess).
      say 'bin niruchess'; say 'desktop niruchess.desktop'; say 'icon niruchess.svg'; say 'post niruchess' ;;
    nirutank)
      # One glibc binary (X11 and ALSA), like NIRUCHESS; network games need
      # the LAN ports open when the firewall is on (app_post_nirutank).
      say 'bin nirutank'; say 'desktop nirutank.desktop'; say 'icon nirutank.svg'; say 'post nirutank' ;;
    nirunanok2)
      # The KORG nanoKONTROL2 service and its settings app, two static
      # programs; the service starts with the session (app_post_nirunanok2).
      say 'bin nirunanok2d'; say 'bin nirunanok2'; say 'desktop nirunanok2.desktop'; say 'icon nirunanok2.svg'
      say 'post nirunanok2' ;;
    niruvault)
      # One static program: the window, the command line, the agent and the
      # server side; the agent starts with the session (app_post_niruvault).
      say 'bin niruvault'; say 'desktop niruvault.desktop'; say 'icon niruvault.svg'; say 'post niruvault' ;;
    nirusys|nirustore|nirux-thegame|nirux-ii|nirux-iii|nirux-iv)
      say "bin prebuilt/$1"; say "desktop assets/$1.desktop"; say "icon assets/$1.svg" ;;
    nirusettings)
      say 'bin prebuilt/nirusettings'; say 'desktop assets/nirusettings.desktop'; say 'icon assets/nirusettings.svg'
      say 'data schema nirusettings/schema' ;;
    nirux-reapertheme) say 'bin prebuilt/nirux-reapertheme'; say 'post reapertheme' ;;
    *) return 1 ;;
  esac
}
# The facts in effect: a staged `nirux-app` descriptor, else the table.
app_spec() {
  if [ -n "${2:-}" ] && [ -f "$2/nirux-app" ]; then
    grep -v '^[[:space:]]*\(#\|$\)' "$2/nirux-app"
  else
    app_spec_builtin "$1"
  fi
}
app_gendesktop_nplay() {
  printf '[Desktop Entry]\nType=Application\nName=NPLAY\nComment=Terminal-native music player\nExec=%s/nplay\nTerminal=true\nCategories=Audio;AudioVideo;Player;\n' "$BIN"
}
app_gendesktop_nirunote_entry() { # NAME COMMENT ARGS KEYWORDS
  printf '[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nExec=%s/nirunote %s\nIcon=nirunote\nTerminal=false\nCategories=Utility;TextEditor;\nKeywords=%s\nStartupWMClass=nirunote\n' \
    "$1" "$2" "$BIN" "$3" "$4"
}
app_gendesktop_nirunote_daily() {
  app_gendesktop_nirunote_entry "Today's note" "Open today's note in the NIRUNOTE notes folder (Ctrl+D in NIRUNOTE)" --daily 'daily;journal;today;diary;notes;'
}
app_gendesktop_nirunote_search() {
  app_gendesktop_nirunote_entry 'Search notes' 'Search the text of every note in the NIRUNOTE notes folder' --search= 'search;find;notes;vault;wiki;'
}
# NIRUX's REAPER theme follows the NIRUX theme once REAPER has been set up.
app_post_reapertheme() {
  for apr_dir in "${XDG_CONFIG_HOME:-$HOME/.config}/REAPER" "$HOME/.local/opt/reaper"; do
    [ -f "$apr_dir/reaper.ini" ] || continue
    "$BIN/nirux-reapertheme" install --theme current >/dev/null 2>&1 ||
      say 'nirux-reapertheme could not refresh the REAPER theme; run: nirux-reapertheme install --theme current'
    return 0
  done
}

# The network games (NIRUCHESS: TCP 7464 and UDP 7465; NIRUTANK: TCP 7466
# and UDP 7467) host on a TCP port and find games on the LAN by UDP
# announcements. With the firewall on (NIRUSEC, ufw) both are allowed from
# the local network only; tailscale0 is open in every NIRUSEC profile
# already. ufw skips rules it has, so this is safe to repeat.
NIRUX_LAN4='10.0.0.0/8 172.16.0.0/12 192.168.0.0/16 169.254.0.0/16'
NIRUX_LAN6='fc00::/7 fe80::/10'
app_lan_ports() { # LABEL ID TCP-PORT UDP-PORT [HINT WHAT]
  # HINT: the command the nightly update names; WHAT: what the ports are for.
  apc_root=${NIRUX_SYSTEM_ROOT:-}
  grep -qs '^ENABLED=yes' "$apc_root/etc/ufw/ufw.conf" || return 0
  command -v ufw >/dev/null 2>&1 || return 0
  apc_hint=${5:-nirux extras install $2}
  apc_what=${6:-LAN games}
  if [ "$NIRUX_AUTO" = 1 ]; then
    say "$1: the firewall is on; run $apc_hint once in a terminal to allow $apc_what (Tailscale works already)"
    return 0
  fi
  apc_nets=$NIRUX_LAN4
  grep -qs '^IPV6=yes' "$apc_root/etc/default/ufw" && apc_nets="$apc_nets $NIRUX_LAN6"
  apc_ok=1
  for apc_net in $apc_nets; do
    as_root ufw allow in proto tcp from "$apc_net" to any port "$3" comment "$1" >/dev/null 2>&1 || apc_ok=0
    as_root ufw allow in proto udp from "$apc_net" to any port "$4" comment "$1" >/dev/null 2>&1 || apc_ok=0
  done
  if [ "$apc_ok" = 1 ]; then
    if [ -n "${6:-}" ]; then
      say "$1: $apc_what allowed through the firewall from the local network (TCP $3, UDP $4)"
    else
      say "$1: network games allowed through the firewall from the local network (TCP $3, UDP $4)"
    fi
  else
    say "$1: could not add the firewall rules; $apc_what need TCP $3 and UDP $4 open (Tailscale works already)"
  fi
}
app_post_niruchess() { app_lan_ports NIRUCHESS niruchess 7464 7465; }
app_post_nirutank() { app_lan_ports NIRUTANK nirutank 7466 7467; }

# LocalSend in NIRU Share (NIRUSHARE 0.5): phones and computers with the
# LocalSend app find this computer by UDP multicast on port 53317 and send
# to it over TCP 53317. When LocalSend is turned on in NIRU Share
# (~/.config/nirushare/localsend.toml: enabled = true) and the firewall is
# on, both are allowed from the local network only, with the comment
# LocalSend. The stock LocalSend app (NIRUX installs it by default, or one
# of your own on PATH or as a Flatpak) uses the same port and gets the same
# rules (0.15.96: othala's phone could not see it). Neither: nothing is
# opened (rules added before stay). Install and every interactive update
# run this; the nightly update only says what to run.
# NIRUX_LOCALSEND_STOCK (yes/no) replaces the look for the app in tests.
localsend_stock_installed() {
  case "${NIRUX_LOCALSEND_STOCK:-}" in yes) return 0 ;; no) return 1 ;; esac
  [ -x "$STATE/localsend/current/localsend_app" ] && return 0
  command -v localsend_app >/dev/null 2>&1 && return 0
  command -v localsend >/dev/null 2>&1 && return 0
  command -v flatpak >/dev/null 2>&1 && flatpak info org.localsend.localsend_app >/dev/null 2>&1
}
localsend_share_enabled() {
  grep -qsE '^[[:space:]]*enabled[[:space:]]*=[[:space:]]*true([[:space:]]|#|$)' \
    "${XDG_CONFIG_HOME:-$HOME/.config}/nirushare/localsend.toml"
}
share_localsend_ports() {
  localsend_share_enabled || localsend_stock_installed || return 0
  app_lan_ports LocalSend nirushare 53317 53317 'nirux update' 'phones with LocalSend'
}
# `nirux doctor`: LocalSend runs (the app or NIRU Share listens on 53317)
# while ufw is on but has no rule for the port, so phones cannot find this
# computer. ufw's rules are root's: read them when readable, else ask sudo
# without a password prompt, else only a hint. NIRUX_LOCALSEND_LISTEN
# (yes/no) and NIRUX_LOCALSEND_RULES (a file) replace ss and ufw in tests.
localsend_port_doctor() {
  lpd_root=${NIRUX_SYSTEM_ROOT:-}
  grep -qs '^ENABLED=yes' "$lpd_root/etc/ufw/ufw.conf" || return 0
  lpd_listen=${NIRUX_LOCALSEND_LISTEN:-}
  if [ -z "$lpd_listen" ]; then
    lpd_listen=no
    if command -v ss >/dev/null 2>&1 && ss -Hlntu 2>/dev/null | awk '{ print $5 }' | grep -q ':53317$'; then
      lpd_listen=yes
    elif pgrep -u "$(id -u)" -x localsend_app >/dev/null 2>&1; then
      lpd_listen=yes
    fi
  fi
  [ "$lpd_listen" = yes ] || return 0
  lpd_rules=
  if [ -n "${NIRUX_LOCALSEND_RULES:-}" ]; then
    lpd_rules=$(cat "$NIRUX_LOCALSEND_RULES" 2>/dev/null) || lpd_rules=
  elif [ -r "$lpd_root/etc/ufw/user.rules" ]; then
    lpd_rules=$(cat "$lpd_root/etc/ufw/user.rules" 2>/dev/null)
  elif command -v sudo >/dev/null 2>&1; then
    lpd_rules=$(sudo -n ufw status 2>/dev/null) || lpd_rules=
  fi
  if [ -z "$lpd_rules" ]; then
    say 'LocalSend runs and the firewall is on; if phones cannot see this computer, run nirux update once (it allows TCP and UDP 53317 from the local network)'
    return 0
  fi
  if printf '%s\n' "$lpd_rules" | grep -Eq '(dport 53317|53317/(tcp|udp)|^53317 |allow (tcp|udp|any) 53317)'; then
    say 'LocalSend: TCP and UDP 53317 allowed through the firewall'
    return 0
  fi
  say 'LocalSend runs but the firewall blocks port 53317, so phones cannot see this computer: run nirux update once in a terminal (it allows TCP and UDP 53317 from the local network only)'
  return 1
}

# NIRUNANOK2's service starts with every session through an XDG autostart
# entry (NIRUWM's niructl autostart runs it at login and after a wake-up;
# TryExec skips it once the extra is removed), and an update replaces the
# running service with the new program at once. The service finds the
# session's display, bus and runtime directory from NIRUWM itself, so this
# works from an update over SSH; with no NIRUWM running it is left to the
# autostart entry at the next login.
app_post_nirunanok2() {
  apn_dir="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
  apn_file="$apn_dir/nirunanok2d.desktop"
  apn_entry=$(printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=NIRUNANOK2' \
    'Comment=KORG nanoKONTROL2 service of NIRUX' 'Exec=nirunanok2d' 'TryExec=nirunanok2d' \
    'NoDisplay=true' 'X-NIRUX-Managed=nirunanok2')
  if [ ! -f "$apn_file" ] || grep -q '^X-NIRUX-Managed=nirunanok2' "$apn_file"; then
    if [ "$(cat "$apn_file" 2>/dev/null)" != "$apn_entry" ]; then
      mkdir -p "$apn_dir" && printf '%s\n' "$apn_entry" > "$apn_file" ||
        say 'NIRUNANOK2: could not write the autostart entry; the service will not start with the session'
    fi
  fi
  [ -x "$BIN/nirunanok2d" ] || return 0
  [ "${NIRUX_SYSTEM_ROOT:-}" = "" ] || return 0
  # Only into a running session: the service takes the session's
  # environment from NIRUWM. Without a session, its autostart entry starts
  # it at the next login.
  [ "${NIRUX_NANOK2_ANY_SESSION:-}" = 1 ] || pgrep -u "$(id -u)" -x niruwm >/dev/null 2>&1 || return 0
  # Never with this update's descriptors or environment (see session_spawn).
  session_spawn "$BIN/nirunanok2d" --replace || :
}

# NIRUVAULT's agent starts with every session through an XDG autostart entry
# (TryExec skips it once the extra is removed), and an update replaces a
# running agent with the new program. The agent only syncs once the owner
# turned it on (`niruvault init --enable`); until then it sleeps.
app_post_niruvault() {
  apv_dir="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
  apv_file="$apv_dir/niruvault-agent.desktop"
  apv_entry=$(printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=NIRUVAULT agent' \
    'Comment=Keeps DAW projects in sync through the vault' 'Exec=niruvault agent --replace' 'TryExec=niruvault' \
    'NoDisplay=true' 'X-NIRUX-Managed=niruvault')
  if [ ! -f "$apv_file" ] || grep -q '^X-NIRUX-Managed=niruvault' "$apv_file"; then
    if [ "$(cat "$apv_file" 2>/dev/null)" != "$apv_entry" ]; then
      mkdir -p "$apv_dir" && printf '%s\n' "$apv_entry" > "$apv_file" ||
        say 'NIRUVAULT: could not write the autostart entry; the agent will not start with the session'
    fi
  fi
  [ -x "$BIN/niruvault" ] || return 0
  [ "${NIRUX_SYSTEM_ROOT:-}" = "" ] || return 0
  # REAPER's side (reaper-suite 1.8+): the script that tells NIRUVAULT about
  # opened, saved and closed projects. It respects `reaper-suite --vault off`
  # and needs REAPER neither closed nor running.
  apv_rs=$(studio_tune_bin) || apv_rs=
  if [ -n "$apv_rs" ] && "$apv_rs" --help 2>/dev/null | grep -q -- '--vault'; then
    PATH=$BIN:$PATH "$apv_rs" --vault auto </dev/null >/dev/null 2>&1 ||
      say 'NIRUVAULT: reaper-suite --vault auto did not finish; run it by hand for REAPER'
  fi
  # Only into a running session (the agent needs its runtime folder);
  # otherwise the autostart entry starts it at the next login.
  [ "${NIRUX_VAULT_ANY_SESSION:-}" = 1 ] || pgrep -u "$(id -u)" -x niruwm >/dev/null 2>&1 || return 0
  session_spawn "$BIN/niruvault" agent --replace || :
}

# "NAME VERSION sums=SHA" or "... bundle=SHA": the identity of a staged app.
app_identity() {
  ai_v=$(mf_version "$1" "$2"); ai_s=$(mf_field "$1" "$2" sums); ai_b=$(mf_field "$1" "$2" bundle)
  valid_version "$ai_v" || return 1
  if [ -n "$ai_s" ]; then say "$2 $ai_v sums=$ai_s"
  elif [ -n "$ai_b" ]; then say "$2 $ai_v bundle=$ai_b"
  else return 1
  fi
}
# The selected apps of MANIFEST and the apps they need, sorted.
apps_wanted() {
  [ -f "$EXTRAS_SELECTED" ] || return 0
  while read -r aw_n; do
    [ -n "$aw_n" ] || continue
    [ "$(mf_class "$1" "$aw_n")" = app ] || continue
    say "$aw_n"
    app_spec_builtin "$aw_n" 2>/dev/null | awk '$1 == "needs" {print $2}' || :
  done < "$EXTRAS_SELECTED" | while read -r aw_x; do
    if [ "$(mf_class "$1" "$aw_x")" = app ]; then say "$aw_x"; fi
  done | LC_ALL=C sort -u
}
# Runtime packages of the selected apps for OS.
apps_packages() {
  ap_m=$(extras_manifest)
  [ -n "$ap_m" ] || return 0
  for ap_n in $(apps_wanted "$ap_m"); do
    app_spec_builtin "$ap_n" 2>/dev/null | awk -v os="$1" '$1 == "pkg" && $2 == os {for (i = 3; i <= NF; i++) print $i}' || :
  done | LC_ALL=C sort -u
}
# Remove an app's files from a generation that is being built.
app_unstage() {
  [ -f "$2/apps/$1" ] || return 0
  awk '$1 == "file" {print $2}' "$2/apps/$1" | while read -r au_p; do
    case "$au_p" in ''|/*|*..*) continue ;; esac
    rm -rf "${2:?}/$au_p"
  done
  rm -f "$2/apps/$1"
}
# Copy an app with the same identity from an existing generation.
app_reuse() {
  for ar_rec in "$STATE"/generations/*/apps/"$1"; do
    [ -f "$ar_rec" ] || continue
    [ "$(sed -n 1p "$ar_rec")" = "$2" ] || continue
    ar_gen=${ar_rec%/apps/*}
    ar_ok=1
    for ar_p in $(awk '$1 == "file" {print $2}' "$ar_rec"); do
      [ -e "$ar_gen/$ar_p" ] || { ar_ok=0; break; }
    done
    [ "$ar_ok" = 1 ] || continue
    for ar_p in $(awk '$1 == "file" {print $2}' "$ar_rec"); do
      mkdir -p "$(dirname "$3/$ar_p")"
      rm -rf "${3:?}/$ar_p"
      cp -pR "$ar_gen/$ar_p" "$3/$ar_p" || return 1
    done
    cp -p "$ar_rec" "$3/apps/$1" || return 1
    return 0
  done
  return 1
}
# The sources an app needs from its release (not src: ones, not generated).
app_release_sources() {
  app_spec "$1" "${2:-}" | awk '
    $1 == "bin" || $1 == "desktop" || $1 == "icon" || $1 == "mime" || $1 == "data" || $1 == "config" || $1 == "root" {
      if (index($2, "src:") != 1) print $2 }' | LC_ALL=C sort -u
}
app_sum_of() { # SUMSFILE NAME: the checksum of NAME (also listed as assets/NAME)
  awk -v n="$2" -v a="assets/$2" '{ f = $2; sub(/^\*/, "", f) } f == n || f == a { print $1; exit }' "$1"
}
# Per-file release: the pinned SHA256SUMS, then each asset (or the same bytes
# from a generation, or rebuilt from a delta) checked against it. The pin
# anchors the list, so it needs no signature of its own. Files land in DIR/files.
app_fetch_sums() {
  afs_repo=$2; afs_ver=$3; afs_pin=$4; afs_dir=$5
  afs_base=https://github.com/nirucon/$afs_repo/releases/download/v$afs_ver
  mkdir -p "$afs_dir/files"
  # nirux-core: the descriptor first (it names the files), then the files.
  if core_fetch --dir "$afs_dir" --out "$afs_dir/files" --repo "$afs_repo" --version "$afs_ver" --pin "$afs_pin" '?nirux-app'; then
    # shellcheck disable=SC2046 # file names, one per word
    core_fetch --dir "$afs_dir" --out "$afs_dir/files" --repo "$afs_repo" --version "$afs_ver" --pin "$afs_pin" \
      $(app_release_sources "$1" "$afs_dir/files") && return 0
  fi
  fetch "$afs_base/SHA256SUMS" "$afs_dir/SHA256SUMS" || die "could not download the checksums of $afs_repo $afs_ver"
  [ "$(sha256sum "$afs_dir/SHA256SUMS" | cut -d ' ' -f1)" = "$afs_pin" ] ||
    die "the checksums of $afs_repo $afs_ver do not match the NIRUX pin; nothing changed"
  # An optional descriptor travels with the release.
  if [ -n "$(app_sum_of "$afs_dir/SHA256SUMS" nirux-app)" ]; then
    fetch "$afs_base/nirux-app" "$afs_dir/files/nirux-app" || die "could not download the descriptor of $afs_repo"
    [ "$(sha256sum "$afs_dir/files/nirux-app" | cut -d ' ' -f1)" = "$(app_sum_of "$afs_dir/SHA256SUMS" nirux-app)" ] ||
      die "checksum mismatch for the descriptor of $afs_repo; nothing changed"
  fi
  afs_said=0
  for afs_f in $(app_release_sources "$1" "$afs_dir/files"); do
    afs_sum=$(app_sum_of "$afs_dir/SHA256SUMS" "$afs_f")
    [ "${#afs_sum}" = 64 ] || die "$afs_repo $afs_ver lists no checksum for $afs_f"
    afs_out=$afs_dir/files/$afs_f
    mkdir -p "$(dirname "$afs_out")"
    afs_have=0
    for afs_c in "$STATE"/generations/*/bin/"$afs_f"; do
      [ -f "$afs_c" ] && [ ! -L "$afs_c" ] || continue
      [ "$(sha256sum "$afs_c" | cut -d ' ' -f1)" = "$afs_sum" ] || continue
      cp "$afs_c" "$afs_out" && afs_have=1 && break
    done
    if [ "$afs_have" = 0 ]; then
      if [ "$afs_said" = 0 ]; then say "Downloading $afs_repo $afs_ver..."; afs_said=1; fi
      # A delta against the app's program in a generation, when the release
      # has one (docs/design/update-pipeline.md); the pinned list checks it.
      release_fetch "$afs_dir" "$afs_base" "$afs_f" "$afs_out" "$afs_sum" ||
        die "could not download $afs_f of $afs_repo $afs_ver"
    fi
    [ "$(sha256sum "$afs_out" | cut -d ' ' -f1)" = "$afs_sum" ] || die "checksum mismatch for $afs_f of $afs_repo; nothing changed"
  done
}
# Prebuilt bundle: checked against the pin, then every file taken from it
# against the bundle's own MANIFEST. Nothing in it is run except the programs'
# --version.
app_fetch_bundle() {
  afb_repo=$2; afb_ver=$3; afb_pin=$4; afb_dir=$5
  [ "${NIRUX_EXTRAS_ARCH:-$(uname -m)}" = x86_64 ] || die "$1 is published for x86_64 only"
  afb_glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
  [ -n "$afb_glibc" ] || die "$1 needs glibc (this computer has none)"
  afb_name=$afb_repo-$afb_ver-x86_64-linux
  mkdir -p "$afb_dir/files" "$afb_dir/unpack"
  if [ -f "$ASSET_CACHE/$afb_pin" ] && cp "$ASSET_CACHE/$afb_pin" "$afb_dir/$afb_name.tar.gz" 2>/dev/null &&
     [ "$(sha256sum "$afb_dir/$afb_name.tar.gz" | cut -d ' ' -f1)" = "$afb_pin" ]; then
    touch "$ASSET_CACHE/$afb_pin" 2>/dev/null || :
  else
    say "Downloading $afb_repo $afb_ver..."
    fetch "https://github.com/nirucon/$afb_repo/releases/download/v$afb_ver/$afb_name.tar.gz" "$afb_dir/$afb_name.tar.gz" ||
      die "could not download $afb_name.tar.gz"
    [ "$(sha256sum "$afb_dir/$afb_name.tar.gz" | cut -d ' ' -f1)" = "$afb_pin" ] ||
      die "$afb_name.tar.gz does not match the NIRUX pin; nothing changed"
    asset_cache_keep "$afb_dir" "$afb_name.tar.gz"
  fi
  tar -xzf "$afb_dir/$afb_name.tar.gz" -C "$afb_dir/unpack" || die "could not unpack $afb_name.tar.gz"
  afb_root=$afb_dir/unpack/$afb_name
  afb_m=$afb_root/MANIFEST
  [ -f "$afb_m" ] || die "$afb_name.tar.gz has no MANIFEST"
  [ "$(awk '$1 == "version" {print $2}' "$afb_m")" = "$afb_ver" ] || die "$afb_name.tar.gz is not version $afb_ver"
  afb_floor=$(awk '$1 == "glibc" {print $2}' "$afb_m")
  if [ -z "$afb_floor" ] || ! version_at_least "$afb_glibc" "$afb_floor"; then
    die "$1 $afb_ver needs glibc ${afb_floor:-?} (this computer has $afb_glibc)"
  fi
  [ ! -f "$afb_root/nirux-app" ] || cp "$afb_root/nirux-app" "$afb_dir/files/nirux-app"
  for afb_s in $(app_release_sources "$1" "$afb_dir/files"); do
    case "$afb_s" in /*|*..*) die "$1: invalid bundle path $afb_s" ;; esac
    # A file, or every file of a directory, as listed in the MANIFEST.
    afb_list=$(awk -v p="$afb_s" '$1 == "sha256" && ($3 == p || index($3, p "/") == 1) {print $2, $3}' "$afb_m")
    [ -n "$afb_list" ] || die "$afb_name.tar.gz lists no $afb_s"
    printf '%s\n' "$afb_list" | while read -r afb_sum afb_path; do
      case "$afb_path" in /*|*..*) die "$1: invalid bundle path $afb_path" ;; esac
      [ -f "$afb_root/$afb_path" ] && [ ! -L "$afb_root/$afb_path" ] || die "$afb_name.tar.gz is missing $afb_path"
      [ "$(sha256sum "$afb_root/$afb_path" | cut -d ' ' -f1)" = "$afb_sum" ] || die "checksum mismatch for $afb_path in $afb_name; nothing changed"
      mkdir -p "$(dirname "$afb_dir/files/$afb_path")"
      cp "$afb_root/$afb_path" "$afb_dir/files/$afb_path"
    done || exit 1
  done
  rm -rf "$afb_dir/unpack"
}
# Files only the source tree has (src:PATH), from the pinned source archive.
app_fetch_source() {
  afsrc_repo=$2; afsrc_ver=$3; afsrc_pin=$4; afsrc_dir=$5
  [ -n "$(app_spec "$1" "$afsrc_dir/files" | awk 'index($2, "src:") == 1')" ] || return 0
  case "$afsrc_pin" in *[!0-9a-f]*|'') die "$1 needs files from its source, but has no source= pin" ;; esac
  mkdir -p "$afsrc_dir/src"
  fetch "https://github.com/nirucon/$afsrc_repo/archive/refs/tags/v$afsrc_ver.tar.gz" "$afsrc_dir/source.tar.gz" ||
    die "could not download the source of $afsrc_repo $afsrc_ver"
  [ "$(sha256sum "$afsrc_dir/source.tar.gz" | cut -d ' ' -f1)" = "$afsrc_pin" ] ||
    die "the source of $afsrc_repo $afsrc_ver does not match the NIRUX pin; nothing changed"
  tar -xzf "$afsrc_dir/source.tar.gz" -C "$afsrc_dir/src" || die "could not unpack the source of $afsrc_repo"
  afsrc_top=$(find "$afsrc_dir/src" -mindepth 1 -maxdepth 1 -type d | head -n 1)
  for afsrc_p in $(app_spec "$1" "$afsrc_dir/files" | awk 'index($2, "src:") == 1 {print substr($2, 5)}'); do
    case "$afsrc_p" in /*|*..*) die "$1: invalid source path $afsrc_p" ;; esac
    [ -f "$afsrc_top/$afsrc_p" ] && [ ! -L "$afsrc_top/$afsrc_p" ] || die "the source of $afsrc_repo has no $afsrc_p"
    mkdir -p "$(dirname "$afsrc_dir/files/src:$afsrc_p")"
    cp "$afsrc_top/$afsrc_p" "$afsrc_dir/files/src:$afsrc_p"
  done
  rm -rf "$afsrc_dir/src" "$afsrc_dir/source.tar.gz"
}
# Put the verified files of app NAME into generation GEN and write its record.
app_place() {
  apl_n=$1; apl_files=$2; apl_gen=$3; apl_id=$4
  apl_rec=$apl_gen/apps/.$apl_n.new
  say "$apl_id" > "$apl_rec"
  apl_bins=$(app_spec "$apl_n" "$apl_files" | awk '$1 == "bin" {n = split($2, p, "/"); print p[n]}')
  app_spec "$apl_n" "$apl_files" | while read -r apl_kind apl_a apl_b apl_c; do
    case "$apl_kind" in
      bin)
        apl_t=bin/${apl_a##*/}
        install -m 755 "$apl_files/$apl_a" "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "bin ${apl_a##*/}" >> "$apl_rec" ;;
      desktop|gendesktop)
        if [ "$apl_kind" = gendesktop ]; then
          apl_t=share/applications/$apl_a.desktop
          mkdir -p "$apl_gen/share/applications"
          "app_gendesktop_$apl_a" > "$apl_gen/$apl_t"
        else
          apl_t=share/applications/${apl_a##*/}
          mkdir -p "$apl_gen/share/applications"
          cp "$apl_files/$apl_a" "$apl_gen/$apl_t.tmp"
          for apl_bin in $apl_bins; do
            sed -e "s|^Exec=$apl_bin\$|Exec=$BIN/$apl_bin|" -e "s|^Exec=$apl_bin |Exec=$BIN/$apl_bin |" \
              -e "s|^TryExec=$apl_bin\$|TryExec=$BIN/$apl_bin|" "$apl_gen/$apl_t.tmp" > "$apl_gen/$apl_t.tmp2"
            mv -f "$apl_gen/$apl_t.tmp2" "$apl_gen/$apl_t.tmp"
          done
          mv -f "$apl_gen/$apl_t.tmp" "$apl_gen/$apl_t"
        fi
        chmod 644 "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "link $apl_t" >> "$apl_rec" ;;
      icon)
        case "$apl_a" in *.png) apl_t=share/icons/hicolor/256x256/apps/${apl_a##*/} ;; *) apl_t=share/icons/hicolor/scalable/apps/${apl_a##*/} ;; esac
        mkdir -p "$(dirname "$apl_gen/$apl_t")"
        install -m 644 "$apl_files/$apl_a" "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "link $apl_t" >> "$apl_rec" ;;
      mime)
        apl_t=share/mime/packages/${apl_a##*/}
        mkdir -p "$apl_gen/share/mime/packages"
        install -m 644 "$apl_files/$apl_a" "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "link $apl_t" >> "$apl_rec"; say 'mime' >> "$apl_rec" ;;
      data)
        case "$apl_b" in ''|/*|*..*) die "$apl_n: invalid data destination $apl_b" ;; esac
        apl_t=share/$apl_b
        mkdir -p "$(dirname "$apl_gen/$apl_t")"
        rm -rf "${apl_gen:?}/$apl_t"
        cp -R "$apl_files/$apl_a" "$apl_gen/$apl_t"
        chmod -R a+rX,go-w "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "link $apl_t" >> "$apl_rec" ;;
      config)
        case "$apl_b" in ''|/*|*..*) die "$apl_n: invalid config destination $apl_b" ;; esac
        apl_t=share/nirux-app-config/$apl_n/${apl_a##*/}
        mkdir -p "$(dirname "$apl_gen/$apl_t")"
        install -m 644 "$apl_files/$apl_a" "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "config $apl_t $apl_b" >> "$apl_rec" ;;
      root)
        case "$apl_b" in /*) ;; *) die "$apl_n: a system file needs an absolute path" ;; esac
        case "$apl_c" in 644|755) ;; *) die "$apl_n: unsupported mode $apl_c" ;; esac
        apl_t=root/$apl_n/${apl_a##*/}
        mkdir -p "$apl_gen/root/$apl_n"
        install -m "$apl_c" "$apl_files/$apl_a" "$apl_gen/$apl_t"
        say "file $apl_t" >> "$apl_rec"; say "root $apl_t $apl_b $apl_c" >> "$apl_rec" ;;
      post) say "post $apl_a" >> "$apl_rec" ;;
      pkg|needs) ;;
      *) say "nirux: $apl_n: unknown descriptor line '$apl_kind' ignored" >&2 ;;
    esac
  done || exit 1
  mv -f "$apl_rec" "$apl_gen/apps/$apl_n"
}
# Stage one app of MANIFEST into GEN: reuse, or download and check, then
# verify that every program reports the pinned version.
app_stage() {
  as_n=$1; as_m=$2; as_gen=$3
  as_id=$(app_identity "$as_m" "$as_n") || die "$as_n has no valid pin in the manifest"
  mkdir -p "$as_gen/apps" "$as_gen/bin"
  if [ -f "$as_gen/apps/$as_n" ] && [ "$(sed -n 1p "$as_gen/apps/$as_n")" = "$as_id" ]; then return 0; fi
  app_unstage "$as_n" "$as_gen"
  as_v=$(mf_version "$as_m" "$as_n")
  if app_reuse "$as_n" "$as_id" "$as_gen"; then
    say "$as_n $as_v is already on this computer."
  else
    as_repo=$(mf_field "$as_m" "$as_n" repo); [ -n "$as_repo" ] || as_repo=$as_n
    as_dir=$WORK/download/app-$as_n
    rm -rf "$as_dir"; mkdir -p "$as_dir"
    case "$as_id" in
      *" sums="*) app_fetch_sums "$as_n" "$as_repo" "$as_v" "${as_id##*=}" "$as_dir" ;;
      *) app_fetch_bundle "$as_n" "$as_repo" "$as_v" "${as_id##*=}" "$as_dir" ;;
    esac
    app_fetch_source "$as_n" "$as_repo" "$as_v" "$(mf_field "$as_m" "$as_n" source)" "$as_dir"
    app_place "$as_n" "$as_dir/files" "$as_gen" "$as_id"
    rm -rf "$as_dir"
  fi
  for as_b in $(awk '$1 == "bin" {print $2}' "$as_gen/apps/$as_n"); do
    # The version is the last word of the first line ("NIRUX II 0.2.1").
    as_rep=$("$as_gen/bin/$as_b" --version 2>/dev/null | awk 'NF && v == "" {v = $NF} END {print v}') || as_rep=
    [ "$as_rep" = "$as_v" ] || die "$as_b does not report the pinned version $as_v (it says ${as_rep:-nothing})"
  done
}
# Make GEN hold exactly the selected apps of MANIFEST. An app that cannot be
# staged keeps the version of the active generation, when there is one, so a
# broken app release never stops a NIRUX update.
apps_stage_all() {
  asa_m=$1; asa_gen=$2
  mkdir -p "$asa_gen/apps"
  asa_want=$(apps_wanted "$asa_m")
  for asa_rec in "$asa_gen"/apps/*; do
    [ -f "$asa_rec" ] || continue
    asa_n=${asa_rec##*/}
    printf '%s\n' "$asa_want" | grep -qxF "$asa_n" || app_unstage "$asa_n" "$asa_gen"
  done
  for asa_n in $asa_want; do
    if ( app_stage "$asa_n" "$asa_m" "$asa_gen" ); then continue; fi
    app_unstage "$asa_n" "$asa_gen"
    asa_cur=$STATE/current/apps/$asa_n
    if [ -f "$asa_cur" ] && app_reuse "$asa_n" "$(sed -n 1p "$asa_cur")" "$asa_gen"; then
      say "nirux: $asa_n could not be updated; the installed $(awk 'NR == 1 {print $2}' "$asa_cur") stays." >&2
    else
      say "nirux: $asa_n could not be installed; it is left out of this generation." >&2
    fi
  done
}
# Does the active generation hold exactly the selected apps at their pins?
apps_current_matches() {
  [ -d "$STATE/current/apps" ] || return 1
  acm_want=$(apps_wanted "$1")
  for acm_n in $acm_want; do
    [ -f "$STATE/current/apps/$acm_n" ] || return 1
    [ "$(sed -n 1p "$STATE/current/apps/$acm_n")" = "$(app_identity "$1" "$acm_n")" ] || return 1
  done
  for acm_rec in "$STATE"/current/apps/*; do
    [ -f "$acm_rec" ] || continue
    printf '%s\n' "$acm_want" | grep -qxF "${acm_rec##*/}" || return 1
  done
}

# ── Side effects that follow the active generation ──────────────────────────
# One link per desktop entry, icon, MIME package and data directory, through
# `current`, so switching generations switches them all. Only links that
# point into the generations are touched; a user's own file is kept.
apps_sync_links() {
  asl_cur=$STATE/current
  asl_want=$(cat "$asl_cur"/apps/* 2>/dev/null | awk '$1 == "link" {print $2}' | LC_ALL=C sort -u) || asl_want=
  asl_changed=0
  if [ -f "$STATE/app-links" ]; then
    while read -r asl_p; do
      asl_dst=${XDG_DATA_HOME:-$HOME/.local/share}/${asl_p#share/}
      [ -L "$asl_dst" ] && [ "$(readlink "$asl_dst")" = "$asl_cur/$asl_p" ] || continue
      [ -e "$asl_dst" ] && continue
      rm -f "$asl_dst"; asl_changed=1
    done < "$STATE/app-links"
  fi
  for asl_p in $asl_want; do
    asl_dst=${XDG_DATA_HOME:-$HOME/.local/share}/${asl_p#share/}
    if [ -L "$asl_dst" ]; then
      [ "$(readlink "$asl_dst")" != "$asl_cur/$asl_p" ] || continue
      case "$(readlink "$asl_dst")" in "$STATE"/*) ;; *) say "kept $asl_dst: it is not a NIRUX link"; continue ;; esac
    elif [ -e "$asl_dst" ]; then
      say "kept $asl_dst: it is not a NIRUX link (remove it to use the one from the app)"
      continue
    fi
    mkdir -p "$(dirname "$asl_dst")"
    ln -s "$asl_cur/$asl_p" "$asl_dst.nirux.$$" && mv -Tf "$asl_dst.nirux.$$" "$asl_dst" || {
      rm -f "$asl_dst.nirux.$$"; say "could not link $asl_dst"; continue
    }
    asl_changed=1
  done
  mkdir -p "$STATE"
  { [ ! -f "$STATE/app-links" ] || cat "$STATE/app-links"; printf '%s\n' "$asl_want"; } | awk 'NF' | LC_ALL=C sort -u |
    while read -r asl_p; do [ ! -L "${XDG_DATA_HOME:-$HOME/.local/share}/${asl_p#share/}" ] || say "$asl_p"; done > "$STATE/app-links.new" || :
  mv -f "$STATE/app-links.new" "$STATE/app-links"
  [ "$asl_changed" = 1 ] || return 0
  if command -v update-desktop-database >/dev/null 2>&1 && [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/applications" ]; then
    update-desktop-database "${XDG_DATA_HOME:-$HOME/.local/share}/applications" >/dev/null 2>&1 || :
  fi
  if command -v update-mime-database >/dev/null 2>&1 && [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/mime/packages" ]; then
    update-mime-database "${XDG_DATA_HOME:-$HOME/.local/share}/mime" >/dev/null 2>&1 || :
  fi
  return 0
}
# A system file of an app. Ownership is the checksum beside it (as for
# icons): a file NIRUX did not write is saved as FILE.nirux-backup first and
# put back when the app goes.
app_root_record() { say "$(dirname "$1").nirux-owned/$(basename "$1").sha256"; }
app_write_root() {
  awr_src=$1; awr_t=$2; awr_mode=$3
  awr_rec=$(app_root_record "$awr_t")
  awr_sum=$(sha256sum "$awr_src" | cut -d ' ' -f1)
  # These files and their records are world-readable, so a system that is
  # already current needs no sudo at all (the nightly update never asks).
  if [ -f "$awr_t" ]; then
    awr_have=$(sha256sum "$awr_t" 2>/dev/null | cut -d ' ' -f1)
    if [ "$awr_have" = "$awr_sum" ] && [ "$(stat -c %a "$awr_t" 2>/dev/null)" = "$awr_mode" ]; then return 0; fi
    if ! grep -qxF "$awr_have" "$awr_rec" 2>/dev/null && [ ! -f "$awr_t.nirux-backup" ]; then
      as_root cp -p "$awr_t" "$awr_t.nirux-backup"
    fi
  fi
  as_root install -d -m 755 "$(dirname "$awr_t")"
  as_root install -m "$awr_mode" "$awr_src" "$awr_t"
  awr_tmp=$(mktemp "${TMPDIR:-/tmp}/nirux-own.XXXXXX") || return 1
  say "$awr_sum" > "$awr_tmp"
  as_root install -d -m 755 "$(dirname "$awr_rec")"
  as_root install -m 644 "$awr_tmp" "$awr_rec"
  rm -f "$awr_tmp"
}
app_remove_root() {
  arr_rec=$(app_root_record "$1")
  if [ -f "$1" ]; then
    arr_have=$(sha256sum "$1" 2>/dev/null | cut -d ' ' -f1)
    if grep -qxF "$arr_have" "$arr_rec" 2>/dev/null; then
      if [ -f "$1.nirux-backup" ]; then as_root mv -f "$1.nirux-backup" "$1"
      else as_root rm -f "$1"
      fi
    fi
  fi
  if [ -f "$arr_rec" ]; then
    as_root rm -f "$arr_rec"
    as_root rmdir "$(dirname "$arr_rec")" 2>/dev/null || :
  fi
}
# Make the system files match generation GEN: install what its apps declare
# (only when the bytes differ, so nothing needs sudo when all is current) and
# remove what NIRUX installed for an app GEN does not hold.
apps_root_sync() {
  ars_gen=$1
  ars_lines=$(cat "$ars_gen"/apps/* 2>/dev/null | awk '$1 == "root" {print $2, $3, $4}') || ars_lines=
  ars_want=
  if [ -n "$ars_lines" ]; then
    ars_want=$(printf '%s\n' "$ars_lines" | awk '{print $2}')
    printf '%s\n' "$ars_lines" | while read -r ars_rel ars_t ars_mode; do
      app_write_root "$ars_gen/$ars_rel" "$ROOT$ars_t" "$ars_mode" || exit 1
    done || die 'could not install the system files of the apps; nothing was activated'
  fi
  if [ -f "$STATE/app-root-files" ]; then
    while read -r ars_t; do
      [ -n "$ars_t" ] || continue
      printf '%s\n' "$ars_want" | grep -qxF "$ars_t" || app_remove_root "$ROOT$ars_t"
    done < "$STATE/app-root-files"
  fi
  mkdir -p "$STATE"
  if [ -n "$ars_want" ]; then printf '%s\n' "$ars_want" > "$STATE/app-root-files"; else rm -f "$STATE/app-root-files"; fi
}
# Defaults an app reads from ~/.config, copied once when the user has none.
apps_configs() {
  for ac_rec in "$STATE"/current/apps/*; do
    [ -f "$ac_rec" ] || continue
    awk '$1 == "config" {print $2, $3}' "$ac_rec" | while read -r ac_src ac_dst; do
      ac_t=${XDG_CONFIG_HOME:-$HOME/.config}/$ac_dst
      [ ! -e "$ac_t" ] && [ ! -L "$ac_t" ] || continue
      mkdir -p "$(dirname "$ac_t")" && install -m 600 "$STATE/current/$ac_src" "$ac_t" || :
    done
  done
}
# Hooks of apps whose version changed since generation OLD.
apps_post() {
  for ap_rec in "$STATE"/current/apps/*; do
    [ -f "$ap_rec" ] || continue
    [ "$(sed -n 1p "$ap_rec")" != "$(sed -n 1p "$1/apps/${ap_rec##*/}" 2>/dev/null)" ] || continue
    for ap_hook in $(awk '$1 == "post" {print $2}' "$ap_rec"); do
      case "$ap_hook" in reapertheme|niruchess|nirutank|nirunanok2|niruvault) "app_post_$ap_hook" || : ;; esac
    done
  done
}
# The files an app had before it moved into generations (plain files in
# ~/.local/bin and ~/.local/share) are kept under legacy-apps/NAME when the
# first generation that holds the app is activated, so a rollback to a
# generation from before can put them back.
apps_adopt_legacy() {
  aal_gen=$1; aal_old=$2
  for aal_rec in "$aal_gen"/apps/*; do
    [ -f "$aal_rec" ] || continue
    aal_n=${aal_rec##*/}
    [ ! -f "$aal_old/apps/$aal_n" ] || continue
    aal_paths=$( { awk '$1 == "bin" {print "B " $2}' "$aal_rec"; awk '$1 == "link" {print "D " $2}' "$aal_rec"; } )
    aal_d=$STATE/legacy-apps/$aal_n
    aal_i=0
    printf '%s\n' "$aal_paths" | while read -r aal_k aal_p; do
      case "$aal_k" in B) aal_dst=$BIN/$aal_p ;; D) aal_dst=${XDG_DATA_HOME:-$HOME/.local/share}/${aal_p#share/} ;; *) continue ;; esac
      [ -e "$aal_dst" ] && [ ! -L "$aal_dst" ] || continue
      if [ "$aal_i" = 0 ]; then rm -rf "$aal_d"; mkdir -p "$aal_d/files"; fi
      aal_i=$((aal_i + 1))
      mv -f "$aal_dst" "$aal_d/files/$aal_i" && say "$aal_i $aal_dst" >> "$aal_d/paths"
    done
    [ ! -f "$aal_d/paths" ] || say "Moved $aal_n into the program generations (its earlier files are kept for nirux rollback)."
  done
}
# After switching to a generation from before apps lived in generations, put
# the kept files back, so the older nirux finds the host it left.
apps_restore_legacy() {
  [ -L "$STATE/current" ] && [ ! -d "$STATE/current/apps" ] || return 0
  [ -d "$STATE/legacy-apps" ] || return 0
  for arl_d in "$STATE/legacy-apps"/*/; do
    [ -f "$arl_d/paths" ] || continue
    while read -r arl_i arl_dst; do
      [ -e "$arl_d/files/$arl_i" ] || continue
      if [ -L "$arl_dst" ] || [ ! -e "$arl_dst" ]; then
        rm -f "$arl_dst"; mkdir -p "$(dirname "$arl_dst")"
        mv -f "$arl_d/files/$arl_i" "$arl_dst"
      fi
    done < "$arl_d/paths"
    arl_n=${arl_d%/}
    say "Restored the earlier files of ${arl_n##*/}."
    rm -rf "$arl_n"
  done
  rmdir "$STATE/legacy-apps" 2>/dev/null || :
}
# Everything that follows `current` after it moved (rollback, a downgrade
# handed to an older installer, doctor --fix).
apps_after_switch() {
  if [ -d "$STATE/current/apps" ]; then
    # Forward over the migration again: the earlier files are kept once more.
    apps_adopt_legacy "$(readlink -f "$STATE/current")" "$(readlink -f "$STATE/previous" 2>/dev/null || :)"
    # A program the other generation lacked has no front link yet.
    for aas_p in "$STATE"/current/bin/*; do
      [ -f "$aas_p" ] || continue
      aas_f=$BIN/${aas_p##*/}
      [ ! -e "$aas_f" ] && [ ! -L "$aas_f" ] || continue
      mkdir -p "$BIN"
      ln -s "$STATE/current/bin/${aas_p##*/}" "$aas_f"
    done
  fi
  apps_sync_links
  apps_root_sync "$STATE/current"
  apps_restore_legacy
  nirulink_browser_sync "$(readlink -f "$STATE/previous" 2>/dev/null || :)"
}
# Build a new generation of the installed release that holds exactly the
# selected apps, and activate it (nirux extras install/uninstall/update).
apps_rebuild() {
  [ -L "$STATE/current" ] || die 'NIRUX is not installed here; run nirux install first'
  arb_m=$STATE/current/manifest
  [ -n "$(awk 'NF > 2 && $3 == "app"' "$arb_m" 2>/dev/null)" ] ||
    die 'the installed NIRUX release predates apps in generations; run nirux update first'
  if apps_current_matches "$arb_m"; then apps_say_current; return 0; fi
  [ "$LOCKED" = 1 ] || lock
  RELEASE=$(awk '$1 == "suite" {print $2}' "$arb_m")
  arb_src=$(readlink -f "$STATE/current")
  rm -rf "$WORK/generation"
  # Generations are never written in place, so hard links are safe and cost
  # no space; a copy is the fallback.
  cp -al "$arb_src" "$WORK/generation" 2>/dev/null || { rm -rf "$WORK/generation"; cp -a "$arb_src" "$WORK/generation"; } ||
    die 'could not prepare a new program generation'
  OS=${OS:-$(distro)}
  apps_provision
  apps_stage_all "$arb_m" "$WORK/generation"
  # An app that could not be staged keeps its installed version, which can
  # leave the generation exactly as it is: then nothing is activated.
  if [ "$(apps_identities "$WORK/generation")" = "$(apps_identities "$arb_src")" ]; then
    rm -rf "$WORK/generation"
    apps_say_current
    return 0
  fi
  activate
}
apps_identities() { for ai_rec in "$1"/apps/*; do [ ! -f "$ai_rec" ] || sed -n 1p "$ai_rec"; done; }
apps_say_current() {
  for asc_rec in "$STATE"/current/apps/*; do
    [ ! -f "$asc_rec" ] || say "$(awk 'NR == 1 {print $1, $2}' "$asc_rec") is current"
  done
}
# Install missing runtime packages of the selected apps (the nightly update
# leaves them for the root helper).
apps_provision() {
  ap_missing=
  for ap_pkg in $(apps_packages "$OS"); do
    distribution_package_present "$ap_pkg" || ap_missing="$ap_missing $ap_pkg"
  done
  [ -n "$ap_missing" ] || return 0
  if [ "$NIRUX_AUTO" = 1 ]; then
    # shellcheck disable=SC2086 # fixed package names, one per word
    auto_want_packages $ap_missing
    return 0
  fi
  say "Installing packages the apps need:$ap_missing"
  install_packages "${ap_missing# }" || die 'could not install the packages the apps need'
}
gen_apps_status() {
  [ -d "$STATE/current/apps" ] || return 0
  as_res=0
  for as_rec in "$STATE"/current/apps/*; do
    [ -f "$as_rec" ] || continue
    as_line="app $(awk 'NR == 1 {print $1, $2}' "$as_rec")"
    as_bad=
    for as_b in $(awk '$1 == "bin" {print $2}' "$as_rec"); do
      [ -x "$BIN/$as_b" ] || as_bad="$as_bad $BIN/$as_b"
    done
    for as_p in $(awk '$1 == "link" {print $2}' "$as_rec"); do
      [ -e "${XDG_DATA_HOME:-$HOME/.local/share}/${as_p#share/}" ] || as_bad="$as_bad ${XDG_DATA_HOME:-$HOME/.local/share}/${as_p#share/}"
    done
    if [ -n "$as_bad" ]; then say "$as_line: missing$as_bad (nirux doctor --fix)"; as_res=1
    else say "$as_line"
    fi
  done
  return "$as_res"
}
