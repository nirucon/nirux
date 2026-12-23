# NIRUGREET (NIRUTERM 0.7): the login banner and the terminal greeting
# (docs: manual chapter 1, "The login banner and the terminal greeting").
# nirugreet comes with the niruterm component. Its copy in /usr/local/bin is
# what the login shells of every user run: /etc/profile.d (sh, bash),
# /etc/fish/conf.d (fish) and a marked block in /etc/zsh/zlogin (zsh). A
# timer (runit: a sleeping service) notes failed services for the banner in
# /run/nirux/greet-state.
#
# The machine's settings live in /etc/nirux/greet.toml, which nirux sync and
# NIRUVAULT never copy. NIRUSETTINGS edits ~/.config/nirux/greet.toml and
# runs `nirux banner sync --no-password`, which writes the system file
# through one exact sudo grant (tee to that path), as for the login screen.
GREET_BIN=/usr/local/bin/nirugreet
GREET_SYSTEM=/etc/nirux/greet.toml
GREET_STYLES='retro runes text'
greet_config() { say "${XDG_CONFIG_HOME:-$HOME/.config}/nirux/greet.toml"; }

# The nirugreet of the release being installed, else the installed one.
greet_source() {
  for gs in "$WORK/generation/bin/nirugreet" "$WORK/download/niruterm/nirugreet" "$STATE/current/bin/nirugreet"; do
    [ -f "$gs" ] && { say "$gs"; return 0; }
  done
  return 1
}

greet_init() {
  if [ -n "${NIRUX_GREET_INIT:-}" ]; then say "$NIRUX_GREET_INIT"
  elif [ "${OS:-$(distro)}" = void ]; then say runit
  elif [ -d /run/systemd/system ] || [ -n "$ROOT" ]; then say systemd
  else say other
  fi
}

greet_profile_hook() {
  say "# NIRUX owner: $PREFIX"
  say '# NIRUGREET: the NIRUX login banner, once per interactive login on the'
  say '# console or over SSH. nirugreet decides: it prints nothing without a'
  say '# terminal, so scp, sftp, rsync, git and `ssh host command` stay quiet, and'
  say '# nothing in tmux or a sub-shell. Settings: /etc/nirux/greet.toml.'
  say 'case $- in'
  say '  *i*)'
  say '    if [ -z "${NIRUGREET_SHOWN-}" ] && [ -x /usr/local/bin/nirugreet ]; then'
  say '      /usr/local/bin/nirugreet auto --login'
  say '    fi'
  say '    NIRUGREET_SHOWN=1'
  say '    export NIRUGREET_SHOWN'
  say '    ;;'
  say 'esac'
}

greet_fish_hook() {
  say "# NIRUX owner: $PREFIX"
  say '# NIRUGREET: the NIRUX login banner (a login on the console or over SSH)'
  say '# and the greeting of a new kitty window, once. Nothing for scripts and'
  say '# commands over SSH (not interactive), nothing in tmux or a sub-shell.'
  say 'if status is-interactive'
  say '    if not set -q NIRUGREET_SHOWN; and test -x /usr/local/bin/nirugreet'
  say '        if status is-login'
  say '            /usr/local/bin/nirugreet auto --login'
  say '        else'
  say '            /usr/local/bin/nirugreet auto'
  say '        end'
  say '    end'
  say '    set -gx NIRUGREET_SHOWN 1'
  say 'end'
}

# The system file from the user's settings: known keys with checked values
# only, the tagline without quotes, backslashes or control characters.
greet_system_file() {
  gf_user=$(greet_config)
  gf_style=$(toml_value "$gf_user" '' style | tr '[:upper:]' '[:lower:]')
  case " $GREET_STYLES " in *" $gf_style "*) ;; *) gf_style=retro ;; esac
  gf_colors=$(toml_value "$gf_user" '' retro_colors)
  [ "$gf_colors" = classic ] || gf_colors=theme
  gf_type=$(toml_value "$gf_user" '' type | tr '[:upper:]' '[:lower:]')
  case "$gf_type" in workstation|laptop|server) ;; *) gf_type=auto ;; esac
  gf_tag=$(toml_value "$gf_user" '' tagline | tr -d '"\\' | tr -d '\000-\037\177' | cut -c1-60)
  gf_login=$(toml_value "$gf_user" '' login_banner)
  [ "$gf_login" = false ] || gf_login=true
  gf_warn=$(toml_value "$gf_user" '' warnings)
  [ "$gf_warn" = false ] || gf_warn=true
  say '# NIRUGREET settings of this machine: the login banner and the terminal'
  say '# greeting (nirux banner, NIRUSETTINGS > Terminal & login). Written by'
  say "# nirux banner sync from $gf_user; never synced between machines."
  say "style = \"$gf_style\""
  say "retro_colors = \"$gf_colors\""
  say "type = \"$gf_type\""
  say "tagline = \"$gf_tag\""
  say "login_banner = $gf_login"
  say "warnings = $gf_warn"
}

# Install or update the system file now. Root (install, update) writes it;
# with --no-password only the named grant is used.
greet_sync_system() {
  gs_quiet=${1:-0}
  gs_target=$ROOT$GREET_SYSTEM
  GREET_WROTE=0
  if [ ! -f "$(greet_config)" ]; then
    # No settings of the user: a hand-edited system file stays as it is.
    [ ! -f "$gs_target" ] || return 0
  fi
  gs_tmp=$(mktemp)
  greet_system_file > "$gs_tmp"
  if cmp -s "$gs_tmp" "$gs_target"; then rm -f "$gs_tmp"; return 0; fi
  gs_rc=0
  if [ "$gs_quiet" = 1 ] && [ "$(id -u)" != 0 ] && [ "${NIRUX_TEST_AS_ROOT:-0}" != 1 ]; then
    # shellcheck disable=SC2024 # the user reads the source; root only writes stdin
    sudo -n /usr/bin/tee "$GREET_SYSTEM" < "$gs_tmp" > /dev/null 2>&1 || gs_rc=1
  else
    as_root install -d -m 755 "$(dirname "$gs_target")" && as_root install -m 644 "$gs_tmp" "$gs_target" || gs_rc=1
  fi
  rm -f "$gs_tmp"
  [ "$gs_rc" != 0 ] || GREET_WROTE=1
  return "$gs_rc"
}

greet_sudoers() {
  [ -n "${rule_user:-}" ] || return 0
  {
    say "# NIRUX owner: $PREFIX"
    say '# NIRUGREET: NIRUSETTINGS writes the banner settings of this machine'
    say '# (nirux banner sync --no-password). /usr/bin/tee to one path: root only'
    say '# writes what it is given on stdin there; nirugreet reads known keys only.'
    say "$rule_user ALL=(root) NOPASSWD: /usr/bin/tee $GREET_SYSTEM"
  } > "$WORK/greet-sudoers"
  if command -v visudo >/dev/null 2>&1; then
    gv_out=$(visudo -cf "$WORK/greet-sudoers" 2>&1) || { say "nirux: the banner settings grant is invalid, not installed: $gv_out" >&2; return 0; }
  fi
  gs_file=$ROOT/etc/sudoers.d/zz-nirux-greet
  if ! { [ -f "$gs_file" ] && [ "$(as_root cat "$gs_file" 2>/dev/null)" = "$(cat "$WORK/greet-sudoers")" ]; }; then
    write_system "$gs_file" "$WORK/greet-sudoers"
  fi
  as_root chmod 0440 "$gs_file" || :
}

greet_zsh_apply() {
  zl=$ROOT/etc/zsh/zlogin
  command -v zsh >/dev/null 2>&1 || [ -n "${NIRUX_GREET_ZSH:-}" ] || return 0
  if [ -f "$zl" ] && grep -q '^# >>> NIRUGREET >>>' "$zl" 2>/dev/null; then return 0; fi
  as_root install -d -m 755 "$(dirname "$zl")"
  {
    [ ! -f "$zl" ] || cat "$zl"
    say '# >>> NIRUGREET >>> (NIRUX: the login banner for zsh logins)'
    say '[ -r /etc/profile.d/nirugreet.sh ] && . /etc/profile.d/nirugreet.sh'
    say '# <<< NIRUGREET <<<'
  } > "$WORK/zlogin"
  as_root install -m 644 "$WORK/zlogin" "$zl"
}
greet_zsh_remove() {
  zl=$ROOT/etc/zsh/zlogin
  [ -f "$zl" ] && grep -q '^# >>> NIRUGREET >>>' "$zl" 2>/dev/null || return 0
  sed '/^# >>> NIRUGREET >>>/,/^# <<< NIRUGREET <<</d' "$zl" > "$WORK/zlogin"
  if [ -s "$WORK/zlogin" ]; then as_root install -m 644 "$WORK/zlogin" "$zl"; else as_root rm -f "$zl"; fi
}

greet_timer_apply() {
  case "$(greet_init)" in
    systemd)
      {
        say "# NIRUX owner: $PREFIX"
        say '[Unit]'
        say 'Description=NIRUGREET: failed services for the login banner'
        say '[Service]'
        say 'Type=oneshot'
        say "ExecStart=$GREET_BIN refresh"
        say 'Nice=19'
        say 'IOSchedulingClass=idle'
        say 'LogLevelMax=notice'
      } > "$WORK/greet-service"
      {
        say "# NIRUX owner: $PREFIX"
        say '[Unit]'
        say 'Description=NIRUGREET: failed services for the login banner (every 10 minutes)'
        say '[Timer]'
        say 'OnBootSec=1min'
        say 'OnUnitActiveSec=10min'
        say 'AccuracySec=1min'
        say '[Install]'
        say 'WantedBy=timers.target'
      } > "$WORK/greet-timer"
      write_system "$ROOT/etc/systemd/system/nirugreet-refresh.service" "$WORK/greet-service"
      write_system "$ROOT/etc/systemd/system/nirugreet-refresh.timer" "$WORK/greet-timer"
      if [ -z "$ROOT" ] && command -v systemctl >/dev/null 2>&1; then
        as_root systemctl daemon-reload >/dev/null 2>&1 || :
        as_root systemctl enable --now nirugreet-refresh.timer >/dev/null 2>&1 || :
        as_root systemctl start --no-block nirugreet-refresh.service >/dev/null 2>&1 || :
      fi
      ;;
    runit)
      {
        say '#!/bin/sh'
        say "# NIRUX owner: $PREFIX"
        say '# NIRUGREET: failed services for the login banner, every 10 minutes.'
        say 'exec 2>&1'
        say "exec chpst -n 19 $GREET_BIN refresh --loop 600"
      } > "$WORK/greet-run"
      write_system "$ROOT/etc/sv/nirugreet-refresh/run" "$WORK/greet-run"
      as_root chmod 0755 "$ROOT/etc/sv/nirugreet-refresh/run"
      if [ ! -e "$ROOT/var/service/nirugreet-refresh" ] && [ -z "$ROOT" ]; then
        as_root ln -s /etc/sv/nirugreet-refresh /var/service/nirugreet-refresh || :
      fi
      ;;
  esac
}
greet_timer_remove() {
  if [ -z "$ROOT" ] && command -v systemctl >/dev/null 2>&1 && [ -f /etc/systemd/system/nirugreet-refresh.timer ]; then
    as_root systemctl disable --now nirugreet-refresh.timer >/dev/null 2>&1 || :
  fi
  if [ -L "$ROOT/var/service/nirugreet-refresh" ]; then as_root rm -f "$ROOT/var/service/nirugreet-refresh"; fi
  remove_system "$ROOT/etc/sv/nirugreet-refresh/run"
  as_root rmdir "$ROOT/etc/sv/nirugreet-refresh" 2>/dev/null || :
  remove_system "$ROOT/etc/systemd/system/nirugreet-refresh.timer"
  remove_system "$ROOT/etc/systemd/system/nirugreet-refresh.service"
}

# install/update: the program, the hooks, the timer and the settings. A
# NIRUTERM older than 0.7 has no nirugreet: nothing is set up then. Never
# stops the update.
greet_apply() {
  ga_src=$(greet_source) || return 0
  # The program is readable by all: compare as this user, so the nightly
  # update reports only a real change as pending. install replaces the file
  # (a new inode), so a banner drawing at that moment keeps the old one.
  if ! cmp -s "$ga_src" "$ROOT$GREET_BIN" 2>/dev/null; then
    as_root install -d -m 755 "$ROOT/usr/local/bin"
    as_root install -m 755 "$ga_src" "$ROOT$GREET_BIN" ||
      { say 'nirux: could not install nirugreet; the login banner is unchanged' >&2; return 0; }
  fi
  greet_profile_hook > "$WORK/greet-profile"
  write_system "$ROOT/etc/profile.d/nirugreet.sh" "$WORK/greet-profile"
  if [ -d "$ROOT/etc/fish" ] || command -v fish >/dev/null 2>&1; then
    greet_fish_hook > "$WORK/greet-fish"
    write_system "$ROOT/etc/fish/conf.d/nirugreet.fish" "$WORK/greet-fish"
  fi
  greet_zsh_apply || :
  greet_timer_apply || :
  greet_sync_system 0 || say 'nirux: could not write the banner settings' >&2
  greet_sudoers || :
  return 0
}
greet_remove() {
  greet_timer_remove
  greet_zsh_remove || :
  remove_system "$ROOT/etc/profile.d/nirugreet.sh"
  remove_system "$ROOT/etc/fish/conf.d/nirugreet.fish"
  remove_system "$ROOT/etc/sudoers.d/zz-nirux-greet"
  if [ -f "$ROOT$GREET_BIN" ]; then as_root rm -f "$ROOT$GREET_BIN"; fi
  # The settings stay for a later install; the state goes.
  as_root rm -f "$ROOT/run/nirux/greet-state" 2>/dev/null || :
}

greet_program() {
  for gp in "$BIN/nirugreet" "$GREET_BIN"; do [ -x "$gp" ] && { say "$gp"; return 0; }; done
  die 'nirugreet is not installed (NIRUTERM 0.7 or newer); run nirux update'
}

greet_usage() {
  say 'usage: nirux banner [--full|--compact] [--style retro|runes|text] [--colors theme|classic]'
  say '       nirux banner preview     every style, full and compact'
  say '       nirux banner status      the settings of this machine'
  say '       nirux banner set KEY VALUE   style, retro_colors, type, tagline, login_banner, warnings'
  say '       nirux banner sync [--no-password]   write them to /etc/nirux/greet.toml'
}

greet_status() {
  say "Settings:  $GREET_SYSTEM (this machine; never synced)"
  if [ -f "$ROOT$GREET_SYSTEM" ]; then
    grep -E '^[a-z_]+ *=' "$ROOT$GREET_SYSTEM" | sed 's/^/  /'
  else
    say '  (none yet: RETRO, type auto, login banner on, warnings on)'
  fi
  say "Edited in: $(greet_config) (NIRUSETTINGS > Terminal & login, nirux banner set)"
  if [ -x "$ROOT$GREET_BIN" ]; then say "Program:   $GREET_BIN ($("$ROOT$GREET_BIN" --version 2>/dev/null | awk '{print $2}'))"
  else say "Program:   not installed (NIRUTERM 0.7 or newer)"; fi
}

greet_set() {
  [ "$#" = 2 ] || die 'usage: nirux banner set KEY VALUE'
  gs_key=$1 gs_val=$2
  case "$gs_key" in
    style) case " $GREET_STYLES " in *" $gs_val "*) ;; *) die "unknown style: $gs_val (retro, runes, text)" ;; esac; gs_val="\"$gs_val\"" ;;
    retro_colors) case "$gs_val" in theme|classic) ;; *) die 'retro_colors is theme or classic' ;; esac; gs_val="\"$gs_val\"" ;;
    type) case "$gs_val" in auto|workstation|laptop|server) ;; *) die 'type is auto, workstation, laptop or server' ;; esac; gs_val="\"$gs_val\"" ;;
    tagline) gs_val="\"$(printf '%s' "$gs_val" | tr -d '"\\' | tr -d '\000-\037\177' | cut -c1-60)\"" ;;
    login_banner|warnings) case "$gs_val" in true|on|yes) gs_val=true ;; false|off|no) gs_val=false ;; *) die "$gs_key is on or off" ;; esac ;;
    *) die "unknown setting: $gs_key" ;;
  esac
  gs_file=$(greet_config)
  mkdir -p "$(dirname "$gs_file")"
  if [ -f "$gs_file" ] && grep -q "^[[:space:]]*${gs_key}[[:space:]]*=" "$gs_file"; then
    awk -v k="$gs_key" -v v="$gs_val" '$0 ~ "^[[:space:]]*" k "[[:space:]]*=" { print k " = " v; next } { print }' "$gs_file" > "$gs_file.tmp.$$"
  else
    { if [ -f "$gs_file" ]; then cat "$gs_file"; else say '# NIRUGREET settings of this machine (nirux banner, NIRUSETTINGS). Not synced.'; fi
      say "$gs_key = $gs_val"; } > "$gs_file.tmp.$$"
  fi
  mv -f "$gs_file.tmp.$$" "$gs_file"
  greet_sync_command
}

greet_sync_command() {
  gc_quiet=0
  [ "${1:-}" = --no-password ] && gc_quiet=1
  if greet_sync_system "$gc_quiet"; then
    # Said once, and only when the file changed: NIRUSETTINGS runs set and
    # sync one after the other.
    if [ "$GREET_WROTE" = 1 ]; then say "Banner settings of this machine written to $GREET_SYSTEM"
    else say "Banner settings of this machine already in $GREET_SYSTEM"; fi
  else
    say "Banner settings saved in $(greet_config); the next nirux update writes them to $GREET_SYSTEM."
  fi
}

greet_command() {
  case "${1:-}" in
    -h|--help|help) greet_usage ;;
    status) greet_status ;;
    preview) shift; exec "$(greet_program)" preview "$@" ;;
    set) shift; greet_set "$@" ;;
    sync) shift; greet_sync_command "$@" ;;
    ''|-*) exec "$(greet_program)" "$@" ;;
    *) greet_usage; die "unknown banner command: $1" ;;
  esac
}
