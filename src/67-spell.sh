# ── Spell checking dictionaries: nirux spell (docs: chapter 12, NIRUNOTE) ───
# NIRUNOTE 1.4 checks spelling itself and needs only a Hunspell dictionary
# (the .aff and .dic files), not the hunspell program. NIRUX installs Swedish
# and English with the desktop packages: hunspell-sv and the English
# dictionary on Debian and Void (distribution_packages_for). Arch packages no
# Swedish Hunspell dictionary, so there install/update puts the pinned
# LibreOffice dictionary, checked by SHA-256, in /usr/share/hunspell; NIRUX
# owns those files through a sidecar record (write_binary) and leaves a
# dictionary it did not write alone.
#
#   nirux spell [status]            the dictionaries NIRUNOTE finds
#   nirux spell install [sv|en]     the distribution's package (sudo); on
#                                   Arch the pinned Swedish download
#   nirux spell install LANG --user the pinned download into
#                                   ~/.local/share/nirunote/dictionaries, no sudo
#
# NIRUNOTE offers the same from its status line with a graphical password
# prompt (pkexec), also where NIRUX is older than this command.
SPELL_DICT_TAG=libreoffice-25.8.3.2
SPELL_HUNSPELL_DIR=/usr/share/hunspell

spell_dict_url() {
  say "${NIRUX_SPELL_DICT_URL:-https://raw.githubusercontent.com/LibreOffice/dictionaries/$SPELL_DICT_TAG}"
}
# The pinned files of a language: PATH-IN-THE-REPOSITORY NAME SHA256.
spell_pinned() {
  case "$1" in
    sv)
      say 'sv_SE/sv_SE.aff sv_SE.aff b721c9d44bee912feb182b601a1bc2ae3e7dffef660f4130cf2751867488a9dd'
      say 'sv_SE/sv_SE.dic sv_SE.dic 8bf485a6b0be30bd901d7acbdc1a8ee9c70471885b476f2e42eeba6fe2959bee'
      say 'sv_SE/LICENSE_sv_SE.txt LICENSE_sv_SE.txt 19a8bb060a50a0946aa33124608faf95ab215259b8b96b9f797b18a5ffa41599'
      ;;
    en)
      say 'en/en_US.aff en_US.aff e746c882dd6f303c2c46e7452804b9201115a6942cfeb15f18f8edf774d2e24e'
      say 'en/en_US.dic en_US.dic f0b1a234bd178bdd01875b2a392a9647f888b8fe879f79c52aae62c2759b3647'
      ;;
  esac
}
# The distribution's packages for a language; empty where there is none.
spell_packages_for() {
  case "$1:$2" in
    debian:sv|void:sv) say 'hunspell hunspell-sv' ;;
    debian:en) say 'hunspell hunspell-en-us' ;;
    void:en) say 'hunspell hunspell-en' ;;
    arch:en) say 'hunspell hunspell-en_us' ;;
  esac
}
spell_language_name() {
  case "$1" in sv) say Swedish ;; en) say English ;; *) say "$1" ;; esac
}
spell_user_dir() { say "${XDG_DATA_HOME:-$HOME/.local/share}/nirunote/dictionaries"; }
spell_system_dirs() {
  say "$ROOT$SPELL_HUNSPELL_DIR"
  say "$ROOT/usr/share/myspell/dicts"
  say "$ROOT/usr/share/myspell"
}
# Every dictionary of a language (sv: sv_SE, sv_FI, ...), one PATH-WITHOUT-
# EXTENSION per line; the user's folder first, as NIRUNOTE reads them.
spell_found() {
  { spell_user_dir; spell_system_dirs; } | while read -r sf_dir; do
    for sf_dic in "$sf_dir/$1"_*.dic "$sf_dir/$1".dic; do
      if [ -s "$sf_dic" ] && [ -s "${sf_dic%.dic}.aff" ]; then say "${sf_dic%.dic}"; fi
    done
  done
}
spell_found_system() {
  spell_system_dirs | while read -r sf_dir; do
    for sf_dic in "$sf_dir/$1"_*.dic "$sf_dir/$1".dic; do
      if [ -s "$sf_dic" ] && [ -s "${sf_dic%.dic}.aff" ]; then say "${sf_dic%.dic}"; fi
    done
  done
}
# Download the pinned files of a language into DIR and check them; nothing is
# kept when one fails.
spell_fetch_pinned() {
  sp_lang=$1; sp_dir=$2
  mkdir -p "$sp_dir" || return 1
  sp_list=$(spell_pinned "$sp_lang")
  [ -n "$sp_list" ] || return 1
  printf '%s\n' "$sp_list" | while read -r sp_rel sp_name sp_sum; do
    if ! fetch "$(spell_dict_url)/$sp_rel" "$sp_dir/$sp_name"; then
      say "nirux: could not download $sp_name" >&2
      return 1
    fi
    if [ "$(sha256sum "$sp_dir/$sp_name" | cut -d ' ' -f1)" != "$sp_sum" ]; then
      say "nirux: $sp_name does not match its pinned SHA-256; nothing was installed" >&2
      rm -f "$sp_dir/$sp_name"
      return 1
    fi
  done || { printf '%s\n' "$sp_list" | while read -r _ sp_name _; do rm -f "$sp_dir/$sp_name"; done; return 1; }
}
# The pinned dictionary into /usr/share/hunspell, owned by NIRUX.
spell_install_pinned_system() {
  spell_fetch_pinned "$1" "$WORK/spell-$1" || return 1
  spell_pinned "$1" | while read -r _ sp_name _; do
    write_binary "$ROOT$SPELL_HUNSPELL_DIR/$sp_name" "$WORK/spell-$1/$sp_name" || return 1
  done
}
spell_remove_pinned_system() {
  for sp_lang in sv en; do
    spell_pinned "$sp_lang" | while read -r _ sp_name _; do
      remove_binary "$ROOT$SPELL_HUNSPELL_DIR/$sp_name"
    done
  done
}
spell_pinned_ours() {
  sp_first=$(spell_pinned "$1" | awk 'NR == 2 {print $2}')
  sp_target=$ROOT$SPELL_HUNSPELL_DIR/$sp_first
  # The record's place as write_binary names it.
  own_record=$ROOT$(dirname "$sp_target").nirux-owned/$sp_first.sha256
  owned_binary "$sp_target"
}

# install/update: Swedish on Arch, where no package has it. Never stops the
# update; a Swedish dictionary from elsewhere is left as it is.
spell_apply() {
  [ "${NIRUX_SPELL_APPLY:-1}" = 1 ] || return 0
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  [ "${OS:-}" = arch ] || return 0
  if [ -n "$(spell_found_system sv)" ] && ! spell_pinned_ours sv; then return 0; fi
  if [ "$NIRUX_AUTO" = 1 ] && ! spell_pinned_ours sv; then
    auto_pending 'install the Swedish spelling dictionary (Arch has no package for it)'
    return 0
  fi
  if spell_install_pinned_system sv; then
    say "Spell checking: the Swedish dictionary ($SPELL_DICT_TAG) is in $SPELL_HUNSPELL_DIR."
  else
    say 'nirux: warning: the Swedish spelling dictionary was not installed; run nirux spell install sv later.' >&2
  fi
  return 0
}
spell_remove() {
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  spell_remove_pinned_system
}

spell_status() {
  ss_rc=0
  for ss_lang in sv en; do
    ss_found=$(spell_found "$ss_lang")
    if [ -n "$ss_found" ]; then
      printf '%s\n' "$ss_found" | while read -r ss_path; do
        printf '%-8s %-8s %s\n' "$(spell_language_name "$ss_lang")" "${ss_path##*/}" "$ss_path"
      done
    else
      printf '%-8s missing  (nirux spell install %s)\n' "$(spell_language_name "$ss_lang")" "$ss_lang"
      [ "$ss_lang" = sv ] && ss_rc=1
    fi
  done
  return "$ss_rc"
}

spell_install() {
  si_lang=$1; si_user=$2
  case "$si_lang" in sv|en) ;; *) die "spell install takes sv or en" ;; esac
  si_name=$(spell_language_name "$si_lang")
  if [ "$si_user" = 1 ]; then
    si_dir=$(spell_user_dir)
    si_tmp=$(mktemp -d "${TMPDIR:-/tmp}/nirux-spell.XXXXXX") || return 1
    if spell_fetch_pinned "$si_lang" "$si_tmp"; then
      mkdir -p "$si_dir" && cp "$si_tmp"/* "$si_dir"/ && rm -rf "$si_tmp" &&
        say "$si_name spell checking: the dictionary is in $si_dir (for you only)."
      return $?
    fi
    rm -rf "$si_tmp"
    return 1
  fi
  OS=${OS:-$(distro)}
  lock
  si_pkgs=$(spell_packages_for "$OS" "$si_lang")
  if [ -n "$si_pkgs" ]; then
    install_packages "$si_pkgs" || die "the $si_name dictionary package could not be installed"
  elif [ "$OS" = arch ] && [ "$si_lang" = sv ]; then
    as_root true || die 'installing for the whole system needs sudo; try: nirux spell install sv --user'
    if [ -n "$(spell_found_system sv)" ] && ! spell_pinned_ours sv; then
      say "$si_name spell checking: a dictionary is already installed."
    else
      spell_install_pinned_system sv || die 'the Swedish dictionary was not installed'
    fi
  fi
  if [ -n "$(spell_found "$si_lang")" ]; then
    say "$si_name spell checking is ready. NIRUNOTE uses it for notes in $si_name (automatic per note, or chosen in its spelling menu)."
  else
    die "no $si_name dictionary was found after the install"
  fi
}

spell_command() {
  case "${1:-status}" in
    status) [ "$#" -le 1 ] || die 'spell status takes no arguments'; spell_status ;;
    install)
      shift
      si_lang=sv; si_user=0
      for si_arg in "$@"; do
        case "$si_arg" in
          --user) si_user=1 ;;
          sv|en) si_lang=$si_arg ;;
          *) die "spell install takes sv or en, and --user" ;;
        esac
      done
      spell_install "$si_lang" "$si_user"
      ;;
    -h|--help) say 'Usage: nirux spell [status] | spell install [sv|en] [--user]' ;;
    *) die 'spell takes status or install [sv|en] [--user]' ;;
  esac
}
