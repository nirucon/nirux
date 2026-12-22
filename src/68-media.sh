# ── Photos and music from a home server: nirux media (docs: chapter 12) ────
# A media server (the owner's nifelheim) shares its photos and music over
# NFSv4, read-only. With a server named in ~/.config/nirux/media.toml, NIRUX
# mounts it on first use under /mnt/NAME and lets go of it again after ten
# idle minutes:
#
#   [media]
#   server = "nifelheim"        # name or address; empty or missing = off
#   mount = "/mnt/nifelheim"    # default /mnt/ + the server's first name
#                               # label (/mnt/media for an address)
#   photos = ["photos"]         # folders below the mount: NIRUFM's Photos place
#   music = ["music"]           # NPLAY's library folders
#
# The mount waits for nothing at boot or login: systemd mounts it when a
# program first looks inside (an automount; Void: autofs), gives up after
# about 10 seconds when the server does not answer, and a soft mount answers
# an error instead of hanging when the server goes away later. The bar's disk
# warning and nirux checkup skip network filesystems.
#
#   nirux media [status]           the setting, the mount and the server
#   nirux media set SERVER [--mount PATH]   write media.toml and apply (sudo)
#   nirux media off                remove NIRUX's mount (sudo)
#
# Packages: nfs-common (Debian), nfs-utils (Arch), nfs-utils + autofs (Void).
# Debian starts rpcbind with nfs-common; NFSv4 needs no rpcbind, so NIRUX
# stops it again when its own install brought it.
MEDIA_OPTIONS='ro,soft,timeo=30,retrans=2,retry=0,noatime,nosuid,nodev,noexec'
MEDIA_IDLE=600
MEDIA_MARK='# NIRUX media: [media] in ~/.config/nirux/media.toml (nirux media)'
MEDIA_AUTOFS_MAP=/etc/autofs/auto.nirux-media

media_config() { say "$NIRUX_CONFIG/media.toml"; }
media_server() { toml_value "$(media_config)" media server; }
media_is_address() {
  case "$1" in
    *:*) return 0 ;;
    *[!0-9.]*) return 1 ;;
    *) return 0 ;;
  esac
}
# The mount point: the setting, or /mnt/ + the server's first name label.
media_mount() {
  mm_m=$(toml_value "$(media_config)" media mount)
  if [ -n "$mm_m" ]; then say "${mm_m%/}"; return 0; fi
  mm_s=${1:-$(media_server)}
  if media_is_address "$mm_s"; then say /mnt/media; else say "/mnt/${mm_s%%.*}"; fi
}
# A server name or address NIRUX writes into system files: letters, digits,
# dots, dashes and (IPv6) colons only.
media_server_ok() {
  case "$1" in
    ''|-*|*[!A-Za-z0-9.:-]*) return 1 ;;
  esac
}
# Mount points under /mnt or /media, plain characters, no .. parts.
media_mount_ok() {
  case "$1" in
    /mnt/?*|/media/?*) ;;
    *) return 1 ;;
  esac
  case "$1" in
    *[!A-Za-z0-9/._-]*|*/../*|*/..|*/./*|*//*) return 1 ;;
  esac
}
media_what() {
  case "$1" in *:*) say "[$1]:/" ;; *) say "$1:/" ;; esac
}
# The systemd unit name of a mount point (/mnt/nifelheim -> mnt-nifelheim).
media_unit() {
  if [ -z "${NIRUX_TEST_AS_ROOT:-}" ] && command -v systemd-escape >/dev/null 2>&1; then
    systemd-escape --path "$1"
    return
  fi
  # systemd-escape --path for the characters media_mount_ok allows.
  say "${1#/}" | sed -e 's/-/\\x2d/g' -e 's|/|-|g'
}
media_init() {
  if [ -n "${NIRUX_MEDIA_INIT:-}" ]; then say "$NIRUX_MEDIA_INIT"; return 0; fi
  if [ -d /run/systemd/system ]; then say systemd
  elif [ "${OS:-}" = void ] || [ -d "$ROOT/etc/sv" ]; then say runit
  else say other
  fi
}
media_state_file() { say "$STATE/media"; }
media_state() { sed -n "s/^$1=//p" "$(media_state_file)" 2>/dev/null | tail -1; }
media_state_set() {
  mkdir -p "$STATE" 2>/dev/null || return 0
  { grep -v "^$1=" "$(media_state_file)" 2>/dev/null || :; say "$1=$2"; } > "$(media_state_file).$$" &&
    mv -f "$(media_state_file).$$" "$(media_state_file)" || rm -f "$(media_state_file).$$"
}

media_have() {
  for mh in "$@"; do
    for mh_d in /usr/sbin /sbin /usr/bin /bin; do
      [ -x "$ROOT$mh_d/$mh" ] && return 0
    done
  done
  return 1
}
# The NFS client (and autofs on runit). Returns 1 when they are missing and
# could not be installed now (the nightly update asks for them).
media_packages() {
  mp_missing=
  case "$OS" in
    debian) media_have mount.nfs4 || mp_missing=nfs-common ;;
    arch) media_have mount.nfs4 || mp_missing=nfs-utils ;;
    void)
      media_have mount.nfs4 || mp_missing=nfs-utils
      media_have automount || mp_missing="${mp_missing:+$mp_missing }autofs" ;;
    *) media_have mount.nfs4 || { say "nirux: install the NFS client (mount.nfs4) for the media share"; return 1; } ;;
  esac
  [ -n "$mp_missing" ] || return 0
  if [ "$NIRUX_AUTO" = 1 ]; then
    # shellcheck disable=SC2086 # fixed package names, one per word
    auto_want_packages $mp_missing
    return 1
  fi
  install_packages "$mp_missing" || { say "nirux: could not install $mp_missing; the media share waits for the next nirux update" >&2; return 1; }
  # Debian enables rpcbind with nfs-common; NFSv4 does not use it.
  if [ "$OS" = debian ] && [ "$(media_init)" = systemd ] &&
     systemctl is-enabled --quiet rpcbind.socket 2>/dev/null; then
    as_root systemctl disable --now rpcbind.socket rpcbind.service >/dev/null 2>&1 || :
    media_state_set rpcbind disabled
  fi
  return 0
}

media_mount_unit_text() {
  say "$MEDIA_MARK"
  say '[Unit]'
  say "Description=Photos and music from $1"
  say 'Documentation=man:nirux(1)'
  # No network-online wait: a missing server must never hold up anything.
  say 'DefaultDependencies=no'
  say 'After=network.target'
  say 'Conflicts=umount.target'
  say 'Before=umount.target'
  say ''
  say '[Mount]'
  say "What=$(media_what "$1")"
  say "Where=$2"
  say 'Type=nfs4'
  say "Options=$MEDIA_OPTIONS"
  say 'TimeoutSec=15'
}
media_automount_unit_text() {
  say "$MEDIA_MARK"
  say '[Unit]'
  say "Description=Photos and music from $1 (mounted on first use)"
  say ''
  say '[Automount]'
  say "Where=$2"
  say "TimeoutIdleSec=$MEDIA_IDLE"
  say 'DirectoryMode=0755'
  say ''
  say '[Install]'
  say 'WantedBy=remote-fs.target'
}
media_units_ours() {
  for mo_f in "$ROOT"/etc/systemd/system/*.automount "$ROOT"/etc/systemd/system/*.mount; do
    [ -f "$mo_f" ] || continue
    head -n 1 "$mo_f" 2>/dev/null | grep -qxF "$MEDIA_MARK" && say "$mo_f"
  done
  return 0
}
# Remove NIRUX's units except those of UNIT (none: all of them).
media_systemd_remove() {
  mr_changed=1
  for mr_f in $(media_units_ours); do
    mr_name=${mr_f##*/}
    [ "${mr_name%.*}" != "${1:-}" ] || continue
    case "$mr_name" in
      *.automount) as_root systemctl disable --now "$mr_name" >/dev/null 2>&1 || : ;;
      *.mount) as_root systemctl stop "$mr_name" >/dev/null 2>&1 || : ;;
    esac
    as_root rm -f "$mr_f" && mr_changed=0
  done
  [ "$mr_changed" = 1 ] || as_root systemctl daemon-reload >/dev/null 2>&1 || :
  return "$mr_changed"
}
media_systemd_apply() {
  ms_unit=$(media_unit "$2")
  media_systemd_remove "$ms_unit" || :
  media_mount_unit_text "$1" "$2" > "$WORK/media.mount"
  media_automount_unit_text "$1" "$2" > "$WORK/media.automount"
  ms_changed=0
  for ms_kind in mount automount; do
    ms_dst=$ROOT/etc/systemd/system/$ms_unit.$ms_kind
    cmp -s "$WORK/media.$ms_kind" "$ms_dst" 2>/dev/null && continue
    as_root install -D -m 644 "$WORK/media.$ms_kind" "$ms_dst" || { say "nirux: could not write $ms_dst" >&2; return 1; }
    ms_changed=1
  done
  if [ "$ms_changed" = 1 ]; then
    as_root systemctl daemon-reload >/dev/null 2>&1 || :
    # A mount from the old setting goes; the next look mounts the new one.
    as_root systemctl stop "$ms_unit.mount" >/dev/null 2>&1 || :
    as_root systemctl restart "$ms_unit.automount" >/dev/null 2>&1 || :
    [ "$NIRUX_AUTO" = 1 ] || say "Media share: $(media_what "$1") at $2, mounted on first use."
  fi
  as_root systemctl enable --now "$ms_unit.automount" >/dev/null 2>&1 ||
    say "nirux: could not start $ms_unit.automount" >&2
  return 0
}

# Void: autofs with a direct map, the runit service autofs.
media_autofs_master() {
  for ma_f in "$ROOT/etc/autofs/auto.master" "$ROOT/etc/auto.master"; do
    [ -f "$ma_f" ] && { say "$ma_f"; return 0; }
  done
  say "$ROOT/etc/autofs/auto.master"
}
media_autofs_line() { say "/- $MEDIA_AUTOFS_MAP --timeout=$MEDIA_IDLE"; }
media_autofs_map_text() {
  say "$MEDIA_MARK"
  say "$2 -fstype=nfs4,$MEDIA_OPTIONS $(media_what "$1")"
}
media_autofs_reload() {
  [ -z "$ROOT" ] || [ -n "${NIRUX_TEST_SV:-}" ] || return 0
  if [ -e "$ROOT/var/service/autofs" ]; then
    as_root "${NIRUX_TEST_SV:-sv}" restart autofs >/dev/null 2>&1 || :
  fi
}
media_autofs_remove() {
  ma_changed=1
  ma_master=$(media_autofs_master)
  if grep -qxF "$MEDIA_MARK" "$ma_master" 2>/dev/null; then
    awk -v m="$MEDIA_MARK" '$0 == m { skip = 2 } skip > 0 { skip--; next } { print }' "$ma_master" > "$WORK/media-master" &&
      as_root install -m 644 "$WORK/media-master" "$ma_master" && ma_changed=0
  fi
  if [ -f "$ROOT$MEDIA_AUTOFS_MAP" ]; then as_root rm -f "$ROOT$MEDIA_AUTOFS_MAP" && ma_changed=0; fi
  if [ "$(media_state autofs)" = nirux ] && [ -L "$ROOT/var/service/autofs" ]; then
    as_root rm -f "$ROOT/var/service/autofs" && ma_changed=0
    media_state_set autofs ''
  elif [ "$ma_changed" = 0 ]; then
    media_autofs_reload
  fi
  return "$ma_changed"
}
media_autofs_apply() {
  ma_master=$(media_autofs_master)
  ma_changed=0
  media_autofs_map_text "$1" "$2" > "$WORK/media-map"
  if ! cmp -s "$WORK/media-map" "$ROOT$MEDIA_AUTOFS_MAP" 2>/dev/null; then
    as_root install -D -m 644 "$WORK/media-map" "$ROOT$MEDIA_AUTOFS_MAP" || return 1
    ma_changed=1
  fi
  if ! grep -qxF "$MEDIA_MARK" "$ma_master" 2>/dev/null; then
    { cat "$ma_master" 2>/dev/null || :; say "$MEDIA_MARK"; media_autofs_line; } > "$WORK/media-master"
    as_root install -D -m 644 "$WORK/media-master" "$ma_master" || return 1
    ma_changed=1
  fi
  as_root mkdir -p "$ROOT$2" || :
  if [ ! -e "$ROOT/var/service/autofs" ] && [ ! -L "$ROOT/var/service/autofs" ]; then
    as_root mkdir -p "$ROOT/var/service"
    as_root ln -s /etc/sv/autofs "$ROOT/var/service/autofs" && media_state_set autofs nirux
    # runit starts the new service with the new map: no reload.
    [ "$ma_changed" = 0 ] || ma_changed=2
  fi
  [ "$ma_changed" != 1 ] || media_autofs_reload
  [ "$ma_changed" = 0 ] || [ "$NIRUX_AUTO" = 1 ] || say "Media share: $(media_what "$1") at $2, mounted on first use (autofs)."
  return 0
}

# Everything NIRUX set up for a media share goes.
media_unset() {
  mu_done=1
  case "$(media_init)" in
    systemd) media_systemd_remove '' && mu_done=0 ;;
    runit) media_autofs_remove && mu_done=0 ;;
  esac
  if [ "$mu_done" = 0 ] && [ "$NIRUX_AUTO" != 1 ]; then say "Media share: NIRUX's mount removed ($1)."; fi
  return 0
}

# install/update: the mount for the server in media.toml, or none. Never
# stops the update.
media_apply() {
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  ma_server=$(media_server)
  if [ -z "$ma_server" ]; then media_unset 'no [media] server'; return 0; fi
  ma_where=$(media_mount "$ma_server")
  if ! media_server_ok "$ma_server"; then
    say "nirux: [media] server = \"$ma_server\" is not a host name or address; the media share is left as it is" >&2
    return 0
  fi
  if ! media_mount_ok "$ma_where"; then
    say "nirux: [media] mount = \"$ma_where\" must be a plain path under /mnt or /media; the media share is left as it is" >&2
    return 0
  fi
  media_packages || return 0
  case "$(media_init)" in
    systemd) media_systemd_apply "$ma_server" "$ma_where" || : ;;
    runit) media_autofs_apply "$ma_server" "$ma_where" || say 'nirux: could not set up autofs for the media share' >&2 ;;
    *) say 'nirux: the media share needs systemd or runit with autofs; not set up' >&2 ;;
  esac
  return 0
}
media_remove() {
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  media_unset 'NIRUX removed'
}

# Is PATH a mounted NFS filesystem now? (Reads /proc, never touches PATH.)
media_mounted() {
  awk -v p="$1" '$2 == p && ($3 == "nfs4" || $3 == "nfs") { f = 1 } END { exit !f }' "${NIRUX_PROC_MOUNTS:-/proc/mounts}" 2>/dev/null
}
# Does the server answer on the NFS port? At most 3 seconds.
media_reachable() {
  [ "${NIRUX_MEDIA_PROBE:-1}" = 1 ] || return 1
  command -v timeout >/dev/null 2>&1 || return 2
  mr_host=$1
  timeout 3 bash -c "exec 3<>/dev/tcp/$mr_host/2049" >/dev/null 2>&1
}
media_status() {
  ms_server=$(media_server)
  if [ -z "$ms_server" ]; then
    say 'media share: off (no [media] server in ~/.config/nirux/media.toml; nirux media set SERVER turns it on)'
    return 0
  fi
  ms_where=$(media_mount "$ms_server")
  say "media share: $(media_what "$ms_server") at $ms_where"
  if media_mounted "$ms_where"; then say '  mounted now'
  else say '  not mounted now (it mounts when a program looks inside)'
  fi
  if media_reachable "$ms_server"; then say "  $ms_server answers on the NFS port (2049)"
  else say "  $ms_server does not answer on the NFS port now (offline or away)"
  fi
  case "$(media_init)" in
    systemd)
      ms_unit=$(media_unit "$ms_where")
      if systemctl is-active --quiet "$ms_unit.automount" 2>/dev/null; then say "  automount: $ms_unit.automount active"
      else say "  automount: $ms_unit.automount not active (nirux update or nirux media set sets it up)"
      fi ;;
    runit)
      if [ -f "$MEDIA_AUTOFS_MAP" ]; then say "  autofs: $MEDIA_AUTOFS_MAP"
      else say '  autofs: not set up yet (nirux update sets it up)'
      fi ;;
  esac
  for ms_kind in photos music; do
    ms_list=$(media_list "$ms_kind")
    [ -z "$ms_list" ] || say "  $ms_kind: $(printf '%s\n' "$ms_list" | sed "s|^|$ms_where/|" | tr '\n' ' ' | sed 's/ $//')"
  done
}
# The folders of a kind (photos, music) below the mount, one per line.
media_list() {
  ml_v=$(toml_value "$(media_config)" media "$1")
  if [ -z "$ml_v" ]; then say "$1"; return 0; fi
  printf '%s\n' "$ml_v" | tr -d '[]"' | tr ',' '\n' | sed 's/^ *//; s/ *$//' | grep -v '^$' || :
}
# nirux doctor: one line when a server is set.
media_doctor() {
  md_server=$(media_server)
  [ -n "$md_server" ] || return 0
  md_where=$(media_mount "$md_server")
  case "$(media_init)" in
    systemd)
      if systemctl is-active --quiet "$(media_unit "$md_where").automount" 2>/dev/null; then
        say "media share: $md_server at $md_where (mounted on first use)"
      else
        say "media share: $md_server is set but $md_where is not set up; nirux update sets it up"
        return 1
      fi ;;
    runit)
      if [ -f "$MEDIA_AUTOFS_MAP" ]; then say "media share: $md_server at $md_where (autofs)"
      else say "media share: $md_server is set but autofs is not set up; nirux update sets it up"; return 1
      fi ;;
  esac
  return 0
}
media_write_config() {
  mkdir -p "$NIRUX_CONFIG" || return 1
  mw_tmp=$(media_config).$$
  if [ -f "$(media_config)" ]; then
    # Keep the other keys; replace server (and mount when given).
    awk -v s="$1" -v m="$2" '
      /^[[:space:]]*\[/ { sec = $0; gsub(/[][[:space:]]/, "", sec) }
      sec == "media" && /^[[:space:]]*server[[:space:]]*=/ { print "server = \"" s "\""; ds = 1; next }
      sec == "media" && m != "" && /^[[:space:]]*mount[[:space:]]*=/ { print "mount = \"" m "\""; dm = 1; next }
      { print }
      /^[[:space:]]*\[media\][[:space:]]*$/ { inm = 1 }
      END { if (!inm) { print "[media]"; } if (!ds) print "server = \"" s "\""; if (m != "" && !dm) print "mount = \"" m "\"" }' \
      "$(media_config)" > "$mw_tmp"
  else
    {
      say '# Photos and music from a home server (nirux media; manual chapter 12).'
      say '[media]'
      say "server = \"$1\""
      if [ -n "$2" ]; then say "mount = \"$2\""; fi
      say '# photos = ["photos"]'
      say '# music = ["music"]'
    } > "$mw_tmp"
  fi
  mv -f "$mw_tmp" "$(media_config)"
}
media_command() {
  case "${1:-status}" in
    status) media_status ;;
    set)
      shift
      [ "$#" -ge 1 ] || die 'usage: nirux media set SERVER [--mount PATH]'
      mc_server=$1; shift; mc_mount=
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --mount) [ "$#" -ge 2 ] || die '--mount needs a path'; mc_mount=${2%/}; shift 2 ;;
          *) die "unknown option: $1" ;;
        esac
      done
      media_server_ok "$mc_server" || die "not a host name or address: $mc_server"
      [ -z "$mc_mount" ] || media_mount_ok "$mc_mount" || die 'the mount point must be a plain path under /mnt or /media'
      media_write_config "$mc_server" "$mc_mount" || die "could not write $(media_config)"
      media_command_apply ;;
    off)
      if [ -f "$(media_config)" ]; then
        awk '/^[[:space:]]*\[/ { sec = $0; gsub(/[][[:space:]]/, "", sec) }
          sec == "media" && /^[[:space:]]*server[[:space:]]*=/ { print "server = \"\""; next } { print }' \
          "$(media_config)" > "$(media_config).$$" && mv -f "$(media_config).$$" "$(media_config)"
      fi
      media_command_apply ;;
    -h|--help) say 'usage: nirux media [status] | media set SERVER [--mount PATH] | media off' ;;
    *) die 'usage: nirux media [status] | media set SERVER [--mount PATH] | media off' ;;
  esac
}
media_command_apply() {
  OS=${OS:-$(distro)}
  WORK=$(mktemp -d "${TMPDIR:-/tmp}/nirux-media.XXXXXX") || die 'no temporary folder'
  media_apply
  mca_rc=$?
  rm -rf "$WORK"
  media_status
  return "$mca_rc"
}
