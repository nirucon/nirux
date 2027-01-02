# ── nirux samples: the sample library, shared through a server ───────────
# The owner's sample packs live on a server (nifelheim, /srv/samples) and on
# the DAW machines, one folder per collection (a category: drum samples,
# sampled instruments) with one folder per pack:
#
#   server  /srv/samples/NIRU Drum Samples/NIRU-DS-FUNERALDOOM/...
#   here    ~/Music/Drum-machines/NIRU Drum Samples/NIRU-DS-FUNERALDOOM/...
#   server  /srv/samples/NIRU Instruments/NIRU-INST-JUNO/...
#   here    ~/Music/Instruments/NIRU Instruments/NIRU-INST-JUNO/...
#
# A sync only ever adds, in both directions, and never deletes or replaces a
# file anywhere:
#   - a pack only this machine has goes to the server once nothing in it has
#     changed for settle_minutes (10): first into the server's .incoming
#     folder, then renamed into place in one step, so other machines never
#     see half a pack;
#   - files a pack here has and the server's copy lacks are added to it (same
#     wait), and the other way round;
#   - a pack only the server has is fetched (into a folder of its own in the
#     state folder, then renamed into place);
#   - a pack with the same name but different content (a file of the same
#     path differs) keeps both: this machine's goes to the server as
#     "NAME (HOST)", the server's comes here as "NAME (SERVER)", the pairing
#     is remembered in the state folder, and a notification says so.
# Files compare by size and modification time; a file of the same size with
# another time is hashed once on both sides (sha256) and the answer kept.
#
#   ~/.config/nirux/samples.toml
#   [samples]
#   # enabled = true            # missing: on for the machines in `hosts`
#   hosts = ["othala", "studio", "void3", "niruxwork"]
#   server = "nifelheim"        # SSH destination (user@host works)
#   remote = "/srv/samples"
#   collections = ["NIRU Drum Samples", "NIRU Instruments"]
#   settle_minutes = 10
#   interval_minutes = 20
#   exclude = []                # pack names (or "COLLECTION/PACK") never synced here
#   [samples.local]             # where each collection is here (these two are
#                               # the defaults; any other: ~/Music/NAME)
#   "NIRU Drum Samples" = "~/Music/Drum-machines/NIRU Drum Samples"
#   "NIRU Instruments" = "~/Music/Instruments/NIRU Instruments"
#   "CC0 Instruments" = "~/Music/Instruments/CC0 Instruments"
#
#   nirux samples [status]      the setting, the last sync, what a sync would do
#   nirux samples sync [--now] [--dry-run] [--anyway]
#   nirux samples add PATH [--collection NAME] [--name NAME]
#   nirux samples on|off        enabled = true/false for this machine
#
# The session runs `nirux samples watch` (XDG autostart, written by install
# and update on a machine where it is on): a sync a minute after login, then
# every interval_minutes, sooner while a changed pack waits to settle. A sync
# with nothing new costs one find here and one SSH round trip. The samples go
# nowhere but this machine and the server: rsync over SSH, no other copy.
SAMPLES_HOSTS_DEFAULT='othala studio void3 niruxwork'
SAMPLES_COLLECTION_DEFAULT='NIRU Drum Samples
NIRU Instruments'
SAMPLES_MARK=nirux-samples
SAMPLES_NOW=
samples_config() { say "$NIRUX_CONFIG/samples.toml"; }
samples_dir() { say "${XDG_STATE_HOME:-$HOME/.local/state}/nirux/samples"; }
samples_autostart() { say "${XDG_CONFIG_HOME:-$HOME/.config}/autostart/nirux-samples.desktop"; }
samples_host() {
  sh_h=${NIRUX_SAMPLES_HOST:-$(uname -n 2>/dev/null || say unknown)}
  say "${sh_h%%.*}"
}
samples_get() {
  sg_v=$(toml_value "$(samples_config)" samples "$1")
  say "${sg_v:-$2}"
}
samples_server() { samples_get server nifelheim; }
# The server's short name, for "NAME (SERVER)".
samples_server_name() {
  ssn=$(samples_server); ssn=${ssn#*@}; ssn=${ssn%%.*}
  say "$ssn"
}
samples_remote() { samples_get remote /srv/samples; }
# Where collection NAME is on this machine: its key in [samples.local], else
# the built-in place of the two NIRU collections, else ~/Music/NAME.
samples_local_dir() {
  sld_p=$(awk -v want="$1" '
    { line = $0; sub(/^[[:space:]]+/, "", line) }
    line ~ /^\[/ { sec = line; gsub(/[][[:space:]]/, "", sec); next }
    sec != "samples.local" || line !~ /^"/ { next }
    {
      rest = substr(line, 2); q = index(rest, "\""); if (q == 0) next
      key = substr(rest, 1, q - 1); rest = substr(rest, q + 1)
      if (key != want || rest !~ /^[[:space:]]*=[[:space:]]*"/) next
      sub(/^[[:space:]]*=[[:space:]]*"/, "", rest); q = index(rest, "\""); if (q == 0) next
      print substr(rest, 1, q - 1); exit
    }' "$(samples_config)" 2>/dev/null || :)
  if [ -z "$sld_p" ]; then
    case "$1" in
      'NIRU Drum Samples') sld_p="$HOME/Music/Drum-machines/NIRU Drum Samples" ;;
      'NIRU Instruments') sld_p="$HOME/Music/Instruments/NIRU Instruments" ;;
      # The NIRU CC0 packs (NIRUDAW 1.21): where NIRUDDS looks for them.
      'CC0 Instruments') sld_p="$HOME/Music/Instruments/CC0 Instruments" ;;
      *) sld_p="$HOME/Music/$1" ;;
    esac
  fi
  # shellcheck disable=SC2088 # matching the text, not expanding it
  case "$sld_p" in
    '~') say "$HOME" ;;
    '~/'*) say "$HOME/${sld_p#'~/'}" ;;
    *) say "$sld_p" ;;
  esac
}
# The collections, one per line.
samples_collections() {
  sc_l=$(toml_list "$(samples_config)" samples collections)
  if [ -n "$sc_l" ]; then say "$sc_l"; else say "$SAMPLES_COLLECTION_DEFAULT"; fi
}
samples_hosts() {
  sh_l=$(toml_list "$(samples_config)" samples hosts)
  if [ -n "$sh_l" ]; then say "$sh_l"; else say "$SAMPLES_HOSTS_DEFAULT" | tr ' ' '\n'; fi
}
# Whole minutes of KEY, DEFAULT when missing or not a number in MIN..MAX.
samples_minutes() {
  sm_v=$(samples_get "$1" "$2")
  case "$sm_v" in ''|*[!0-9]*) say "$2"; return 0 ;; esac
  if [ "$sm_v" -lt "$3" ] || [ "$sm_v" -gt "$4" ]; then say "$2"; else say "$sm_v"; fi
}
samples_settle() {
  if [ -n "${NIRUX_SAMPLES_SETTLE:-}" ]; then say "$NIRUX_SAMPLES_SETTLE"
  else say $(( $(samples_minutes settle_minutes 10 0 1440) * 60 ))
  fi
}
samples_interval() { say $(( $(samples_minutes interval_minutes 20 5 1440) * 60 )); }
# 0 when the sync is on for this machine: enabled = true, or no enabled
# key and this machine is in hosts.
samples_enabled() {
  case "$(samples_get enabled '')" in
    true) return 0 ;;
    false) return 1 ;;
  esac
  samples_hosts | grep -qxF -- "$(samples_host)"
}
samples_why() {
  case "$(samples_get enabled '')" in
    true) say "on (enabled = true in $(samples_config))" ;;
    false) say "off (enabled = false in $(samples_config); nirux samples on turns it on)" ;;
    *)
      if samples_enabled; then say "on ($(samples_host) is one of the sample machines: $(samples_hosts | tr '\n' ' ' | sed 's/ $//'))"
      else say "off ($(samples_host) is not one of the sample machines; nirux samples on turns it on here)"
      fi ;;
  esac
}
# The settings must be safe to use: a plain SSH destination, absolute
# folders, collection names without a slash.
samples_check() {
  fleet_valid_host "$(samples_server)" || { say "nirux samples: server = \"$(samples_server)\" is not an SSH destination" >&2; return 1; }
  case "$(samples_remote)" in
    /?*) ;;
    *) say "nirux samples: remote = \"$(samples_remote)\" must be an absolute folder" >&2; return 1 ;;
  esac
  sck_bad=$(samples_collections | grep -E '^$|^\.|/' || :)
  [ -z "$sck_bad" ] || { say "nirux samples: a collection name must not be empty, start with a dot or hold a slash: $sck_bad" >&2; return 1; }
  sck_bad=$(samples_collections | while IFS= read -r sck_c; do
    case "$(samples_local_dir "$sck_c")" in /?*) ;; *) say "$sck_c" ;; esac
  done)
  [ -z "$sck_bad" ] || { say "nirux samples: the folder of $sck_bad in [samples.local] must be absolute or start with ~/" >&2; return 1; }
  command -v rsync >/dev/null 2>&1 || { say 'nirux samples: rsync is missing (install the rsync package)' >&2; return 1; }
  return 0
}
# A word in single quotes for sh.
samples_q() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
samples_ssh_cmd() {
  say "${NIRUX_SAMPLES_SSH:-ssh} -o BatchMode=yes -o ConnectTimeout=${NIRUX_SAMPLES_TIMEOUT:-10} -o StrictHostKeyChecking=accept-new"
}
# Run the sh script on standard input on the server. Nothing goes through
# the server's login shell but `sh -s`, so its shell (fish) does not matter.
samples_on_server() {
  # shellcheck disable=SC2046 # the command words are plain options
  $(samples_ssh_cmd) "$(samples_server)" sh -s
}
samples_rsync() {
  rsync -rt --protect-args --timeout="${NIRUX_SAMPLES_IO_TIMEOUT:-120}" -e "$(samples_ssh_cmd)" "$@"
}
# A listing of the collections, one line per folder and file:
# "TYPE<TAB>COLLECTION/PATH<TAB>SIZE<TAB>MTIME<TAB>CTIME". SIDE local: each
# collection's folder here; remote: ROOT ($2)/COLLECTION, and exit 3 when
# ROOT is missing. Hidden names (rsync's temporary files, .incoming) are
# left out.
samples_list_script() {
  if [ "$1" = remote ]; then printf '[ -d %s ] || exit 3\n' "$(samples_q "$2")"; fi
  printf 'set --'
  samples_collections | while IFS= read -r sls_c; do
    if [ "$1" = remote ]; then sls_d=$2/$sls_c; else sls_d=$(samples_local_dir "$sls_c"); fi
    printf ' %s %s' "$(samples_q "$sls_d")" "$(samples_q "$sls_c")"
  done
  printf '\n'
  cat <<'EOS'
while [ "$#" -ge 2 ]; do
  d=$1; c=$2; shift 2
  [ -d "$d" ] || continue
  ( cd "$d" && find . -mindepth 1 -name '.*' -prune -o \( -type f -o -type d \) -printf '%y\t%P\t%s\t%T@\t%C@\n' ) |
    C=$c awk 'BEGIN { FS = OFS = "\t" } { $2 = ENVIRON["C"] "/" $2; print }'
done
EOS
}
# sha256 of each file named on the lines of $2, below ROOT $1, one hash (or
# -) per line, in order.
samples_hash_script() {
  printf 'cd %s || exit 3\n' "$(samples_q "$1")"
  cat <<'EOS'
while IFS= read -r f; do h=$(sha256sum < "$f" 2>/dev/null) || h=-; printf '%s\n' "${h%% *}"; done <<'NIRUX_SAMPLES_EOF'
EOS
  cat "$2"
  printf 'NIRUX_SAMPLES_EOF\n'
}
# The plan: pairs local packs with the server's, compares their files and
# says what to do. Phase "hash" prints only the files that need a hash.
samples_plan_awk() {
  cat <<'EOA'
BEGIN { FS = OFS = "\t"; now += 0; settle += 0; n = 0 }
FILENAME == Mf { if (NF >= 3) ml[$1, $2] = $3; next }
FILENAME == Ef { if (NF >= 4) eq[$1, $2, $3, $4] = 1; next }
FILENAME == Df { if (NF >= 3) dif[$1, $2, $3] = 1; next }
FILENAME == Xf { if ($0 != "") ex[$0] = 1; next }
FILENAME == Nf { if ($0 != "") nowp[$0] = 1; next }
FILENAME == Lf || FILENAME == Rf {
  if (NF != 5) next
  loc = FILENAME == Lf
  i = index($2, "/"); if (i == 0) next
  c = substr($2, 1, i - 1); rest = substr($2, i + 1)
  j = index(rest, "/")
  if (j == 0) { p = rest; rel = "" } else { p = substr(rest, 1, j - 1); rel = substr(rest, j + 1) }
  if (p == "" || (rel == "" && $1 != "d")) next
  if (loc) {
    lp[c, p] = 1
    t = int($4); if (int($5) > t) t = int($5)
    if (!((c, p) in newest) || t > newest[c, p]) newest[c, p] = t
  } else rp[c, p] = 1
  if ($1 != "f" || rel == "") next
  if (loc) { lf[c, p, rel] = $3 SUBSEP int($4); lc[c, p]++; lb[c, p] += $3 }
  else { rf[c, p, rel] = $3 SUBSEP int($4); rc[c, p]++; rb[c, p] += $3 }
  next
}
function taken(side, c, name) {
  if (side == "L") return ((c, name) in lp) || ((c, name) in pl) || ((c, name) in newl)
  return ((c, name) in rp) || ((c, name) in pr) || ((c, name) in newr)
}
function uniq(side, c, base, tag,   name, k) {
  name = base " (" tag ")"; k = 2
  while (taken(side, c, name)) { name = base " (" tag " " k ")"; k++ }
  return name
}
function excluded(c, name) { return (name in ex) || ((c "/" name) in ex) }
function list(kind, items,   f) {
  f = dir "/" kind "." (++n); printf "%s", items > f; close(f); return f
}
END {
  # Pairs: remembered ones first, then the server's packs, then ours.
  for (k in ml) {
    split(k, a, SUBSEP); c = a[1]; l = a[2]; r = ml[k]
    if (((c, l) in pl) || ((c, r) in pr)) continue
    pl[c, l] = r; pr[c, r] = l
  }
  for (k in rp) {
    split(k, a, SUBSEP); c = a[1]; r = a[2]
    if ((c, r) in pr) continue
    l = ((c, r) in pl) ? uniq("L", c, r, srv) : r
    pl[c, l] = r; pr[c, r] = l
  }
  for (k in lp) {
    split(k, a, SUBSEP); c = a[1]; l = a[2]
    if ((c, l) in pl) continue
    r = ((c, l) in pr) ? uniq("R", c, l, host) : l
    pl[c, l] = r; pr[c, r] = l
  }
  # Files of packs both sides have.
  for (k in lf) {
    split(k, a, SUBSEP); c = a[1]; l = a[2]; rel = a[3]; r = pl[c, l]
    if (!((c, r) in rp)) continue
    if ((c, r, rel) in rf) {
      split(lf[k], x, SUBSEP); split(rf[c, r, rel], y, SUBSEP)
      if (x[1] != y[1]) { bad[c, l] = 1; continue }
      if (x[2] == y[2] || ((c "/" l "/" rel, x[1], x[2], y[2]) in eq)) continue
      if ((c, l, rel) in dif) { bad[c, l] = 1; continue }
      if (phase == "hash") print "HASH", c, l, r, rel, x[1], x[2], y[2]
      else unk[c, l] = 1
    } else { onlyl[c, l] = onlyl[c, l] rel "\n"; nl[c, l]++ }
  }
  if (phase == "hash") exit
  for (k in rf) {
    split(k, a, SUBSEP); c = a[1]; r = a[2]; rel = a[3]; l = pr[c, r]
    if (!((c, l) in lp) || ((c, l, rel) in lf)) continue
    onlyr[c, r] = onlyr[c, r] rel "\n"; nr[c, r]++
  }
  for (k in pl) {
    split(k, a, SUBSEP); c = a[1]; l = a[2]; r = pl[k]
    if (excluded(c, l) || excluded(c, r)) { print "SKIP", c, l; continue }
    hl = (c, l) in lp; hr = (c, r) in rp
    st = (now - newest[c, l] >= settle) || ((c "/" l) in nowp)
    wait = newest[c, l] + settle - now
    if (hl && !hr) {
      if (lc[c, l] + 0 == 0) continue
      if (st) print "UPNEW", c, l, r, lc[c, l] + 0, lb[c, l] + 0
      else print "WAIT", c, l, wait
      continue
    }
    if (!hl) {
      if (hr && rc[c, r] + 0 > 0) print "GETNEW", c, r, l, rc[c, r] + 0, rb[c, r] + 0
      continue
    }
    if ((c, l) in unk) { print "UNKNOWN", c, l; continue }
    if ((c, l) in bad) {
      if (!st) { print "WAIT", c, l, wait; continue }
      newr2 = uniq("R", c, l, host); newr[c, newr2] = 1
      newl2 = uniq("L", c, r, srv); newl[c, newl2] = 1
      print "CONFLICT", c, l, r, newr2, newl2
      print "UPNEW", c, l, newr2, lc[c, l] + 0, lb[c, l] + 0
      print "GETNEW", c, r, newl2, rc[c, r] + 0, rb[c, r] + 0
      moved[c, l] = newr2; extra[c, newl2] = r
      continue
    }
    if (nr[c, r] + 0 > 0) print "GETF", c, r, l, nr[c, r], list("get", onlyr[c, r])
    if (nl[c, l] + 0 > 0) {
      if (st) print "UPF", c, l, r, nl[c, l], list("up", onlyl[c, l])
      else print "WAIT", c, l, wait
    }
    if (nr[c, r] + nl[c, l] == 0) print "OK", c, l, r
  }
  # The pairs to remember: every pair whose names differ.
  for (k in pl) {
    split(k, a, SUBSEP); c = a[1]; l = a[2]; r = pl[k]
    if ((c, l) in moved) r = moved[c, l]
    if (l != r) print "MAP", c, l, r
  }
  for (k in extra) { split(k, a, SUBSEP); print "MAP", a[1], a[2], extra[k] }
}
EOA
}
samples_log() {
  sl_f=$(samples_dir)/log
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$sl_f" 2>/dev/null || return 0
  if [ "$(wc -l < "$sl_f")" -gt 1000 ]; then
    tail -n 500 "$sl_f" > "$sl_f.tmp" && mv -f "$sl_f.tmp" "$sl_f"
  fi
}
samples_notify() {
  [ "${NIRUX_SAMPLES_NOTIFY:-1}" = 1 ] || return 0
  [ -n "${DISPLAY:-}" ] || report_session_env
  if [ -n "${NIRUX_SAMPLES_NOTIFY_CMD:-}" ]; then "$NIRUX_SAMPLES_NOTIFY_CMD" "$1" "$2"; return 0; fi
  [ -n "${DISPLAY:-}" ] && command -v notify-send >/dev/null 2>&1 || return 0
  notify-send -a NIRUX -i folder-music "$1" "$2" >/dev/null 2>&1 || :
}
samples_human() {
  awk -v b="$1" 'BEGIN { split("B KB MB GB TB", u, " "); i = 1; while (b >= 1024 && i < 5) { b /= 1024; i++ }
    if (i == 1) printf "%d %s\n", b, u[i]; else printf "%.1f %s\n", b, u[i] }'
}
# Free bytes where FOLDER (or the nearest folder above it that exists) is.
samples_free() {
  sf_d=$1
  while [ ! -d "$sf_d" ] && [ "$sf_d" != / ]; do sf_d=$(dirname "$sf_d"); done
  df -Pk "$sf_d" 2>/dev/null | awk 'NR == 2 { printf "%.0f\n", $4 * 1024 }'
}
# One sync (MODE run: do it; dry: only say what it would do). Sets
# SAMPLES_RESULT and writes the state file of the last run (run only).
samples_sync_once() {
  ss_mode=$1
  SAMPLES_RESULT=error
  samples_check || return 1
  ss_sd=$(samples_dir)
  mkdir -p "$ss_sd"
  ss_t=$(mktemp -d "${TMPDIR:-/tmp}/nirux-samples.XXXXXX") || return 1
  ss_remote=$(samples_remote); ss_host=$(samples_host)
  ss_srv=$(samples_server_name); ss_dest=$(samples_server)
  # Each collection's folder here, by name.
  samples_collections | while IFS= read -r ss_c; do printf '%s\t%s\n' "$ss_c" "$(samples_local_dir "$ss_c")"; done > "$ss_t/C"
  # This machine's side.
  samples_list_script local | sh -s > "$ss_t/L" 2>/dev/null || :
  # The server's side: one SSH round trip.
  ss_rc=0
  samples_list_script remote "$ss_remote" | samples_on_server > "$ss_t/R" 2> "$ss_t/R.err" || ss_rc=$?
  if [ "$ss_rc" = 3 ]; then
    say "nirux samples: $ss_dest has no $ss_remote (create it there, owned by you)" >&2
    SAMPLES_RESULT=error; rm -rf "$ss_t"; return 1
  elif [ "$ss_rc" != 0 ]; then
    SAMPLES_RESULT=offline
    [ "$ss_mode" = quiet ] || say "nirux samples: $ss_dest does not answer over SSH now ($(head -n 1 "$ss_t/R.err" 2>/dev/null))"
    rm -rf "$ss_t"; return 0
  fi
  for ss_f in map equal; do [ -f "$ss_sd/$ss_f" ] || : > "$ss_sd/$ss_f"; done
  : > "$ss_t/D"
  toml_list "$(samples_config)" samples exclude > "$ss_t/X"
  printf '%s\n' "$SAMPLES_NOW" > "$ss_t/N"
  ss_settle=$(samples_settle)
  ss_now=$(date +%s)
  samples_plan_awk > "$ss_t/plan.awk"
  ss_plan() {
    awk -v phase="$1" -v now="$ss_now" -v settle="$ss_settle" -v host="$ss_host" -v srv="$ss_srv" -v dir="$ss_t" \
      -v Mf="$ss_sd/map" -v Ef="$ss_sd/equal" -v Df="$ss_t/D" -v Xf="$ss_t/X" -v Nf="$ss_t/N" -v Lf="$ss_t/L" -v Rf="$ss_t/R" \
      -f "$ss_t/plan.awk" "$ss_sd/map" "$ss_sd/equal" "$ss_t/D" "$ss_t/X" "$ss_t/N" "$ss_t/L" "$ss_t/R"
  }
  # Files of the same size with another time: hash both sides once.
  ss_plan hash > "$ss_t/H"
  if [ -s "$ss_t/H" ]; then
    awk -F'\t' 'FNR == NR { d[$1] = $2; next } { print d[$2] "/" $3 "/" $5 }' "$ss_t/C" "$ss_t/H" > "$ss_t/H.l"
    cut -f2,4,5 "$ss_t/H" | awk -F'\t' '{ print $1 "/" $2 "/" $3 }' > "$ss_t/H.r"
    samples_hash_script / "$ss_t/H.l" | sh -s > "$ss_t/H.lh" 2>/dev/null || :
    samples_hash_script "$ss_remote" "$ss_t/H.r" | samples_on_server > "$ss_t/H.rh" 2>/dev/null || :
    if [ "$(wc -l < "$ss_t/H.lh")" = "$(wc -l < "$ss_t/H")" ] && [ "$(wc -l < "$ss_t/H.rh")" = "$(wc -l < "$ss_t/H")" ]; then
      paste "$ss_t/H" "$ss_t/H.lh" "$ss_t/H.rh" | awk -F'\t' -v E="$ss_t/E.new" -v D="$ss_t/D" '
        $9 != "-" && $9 == $10 { print $2 "/" $3 "/" $5 "\t" $6 "\t" $7 "\t" $8 >> E; next }
        $9 != "-" && $10 != "-" { print $2 "\t" $3 "\t" $5 >> D }'
      [ ! -s "$ss_t/E.new" ] || cat "$ss_t/E.new" >> "$ss_sd/equal"
    fi
  fi
  ss_plan plan > "$ss_t/P"
  ss_up=0; ss_get=0; ss_wait=0; ss_conf=0; ss_ok=0; ss_fail=0; ss_waitmin=
  # Remember new pairs before anything moves.
  grep "^MAP$TAB" "$ss_t/P" | cut -f2- | sort > "$ss_t/map.new" || :
  if [ "$ss_mode" != dry ] && ! cmp -s "$ss_t/map.new" "$ss_sd/map"; then
    cp "$ss_t/map.new" "$ss_sd/map.tmp" && mv -f "$ss_sd/map.tmp" "$ss_sd/map"
  fi
  while IFS="$TAB" read -r sp_kind sp_c sp_a sp_b sp_d sp_e; do
    sp_dir=$(awk -F'\t' -v c="$sp_c" '$1 == c { print $2; exit }' "$ss_t/C")
    case "$sp_kind" in
      OK) ss_ok=$((ss_ok + 1)) ;;
      WAIT)
        ss_wait=$((ss_wait + 1))
        if [ -z "$ss_waitmin" ] || [ "$sp_b" -lt "$ss_waitmin" ]; then ss_waitmin=$sp_b; fi
        [ "$ss_mode" != dry ] || say "  waiting: $sp_c/$sp_a changed less than $(( $(samples_settle) / 60 )) minutes ago (goes in $(( (sp_b + 59) / 60 )) min)" ;;
      UNKNOWN) [ "$ss_mode" = quiet ] || say "  could not compare $sp_c/$sp_a (a file could not be read); tried again next time" ;;
      SKIP) [ "$ss_mode" != dry ] || say "  excluded: $sp_c/$sp_a" ;;
      CONFLICT)
        ss_conf=$((ss_conf + 1))
        ss_msg="\"$sp_a\" ($sp_c) is not the same here and on $ss_srv. Both are kept: this machine's goes to $ss_srv as \"$sp_d\", $ss_srv's comes here as \"$sp_e\"."
        if [ "$ss_mode" = dry ]; then say "  differs: $ss_msg"
        else
          samples_log "conflict: $ss_msg"
          [ "$ss_mode" = quiet ] || say "  $ss_msg"
          samples_notify 'Sample packs: both versions kept' "$ss_msg"
        fi ;;
      UPNEW)
        if [ "$ss_mode" = dry ]; then say "  to send: $sp_c/$sp_a -> $sp_b ($sp_d files, $(samples_human "$sp_e"))"; ss_up=$((ss_up + 1)); continue; fi
        ss_stage=".incoming/$ss_host/$sp_c/$sp_b"
        if printf 'mkdir -p %s\n' "$(samples_q "$ss_remote/$ss_stage")" | samples_on_server >/dev/null 2>&1 &&
           samples_rsync "$sp_dir/$sp_a/" "$ss_dest:$ss_remote/$ss_stage/" </dev/null >/dev/null 2>"$ss_t/rsync.err" &&
           ss_done=$(printf 'cd %s || exit 1\nmkdir -p %s\nif [ -e %s ]; then rm -rf %s; echo exists; else mv -T %s %s && echo moved; fi\n' \
             "$(samples_q "$ss_remote")" "$(samples_q "$sp_c")" "$(samples_q "$sp_c/$sp_b")" "$(samples_q "$ss_stage")" \
             "$(samples_q "$ss_stage")" "$(samples_q "$sp_c/$sp_b")" | samples_on_server 2>/dev/null) &&
           [ "$ss_done" = moved ]; then
          ss_up=$((ss_up + 1)); samples_log "sent $sp_c/$sp_a to $sp_b ($sp_d files)"
          if [ "$ss_mode" != quiet ]; then
            if [ "$sp_a" = "$sp_b" ]; then say "  sent: $sp_c/$sp_a ($sp_d files)"; else say "  sent: $sp_c/$sp_a as $sp_b ($sp_d files)"; fi
          fi
        else
          ss_fail=$((ss_fail + 1)); samples_log "could not send $sp_c/$sp_a: ${ss_done:-$(head -n 1 "$ss_t/rsync.err" 2>/dev/null)}"
          [ "$ss_mode" = quiet ] || say "  could not send $sp_c/$sp_a now; tried again next time"
        fi ;;
      GETNEW)
        if [ "$ss_mode" = dry ]; then say "  to fetch: $sp_c/$sp_a -> $sp_b ($sp_d files, $(samples_human "$sp_e"))"; ss_get=$((ss_get + 1)); continue; fi
        ss_free=$(samples_free "$sp_dir")
        if [ -n "$ss_free" ] && [ "$ss_free" -lt $((sp_e + 1073741824)) ]; then
          ss_fail=$((ss_fail + 1)); samples_log "not fetched $sp_c/$sp_a: $(samples_human "$sp_e") does not fit"
          [ "$ss_mode" = quiet ] || say "  not fetched: $sp_c/$sp_a needs $(samples_human "$sp_e") and 1 GB to spare"
          continue
        fi
        ss_stage=$ss_sd/incoming/$sp_c/$sp_b
        mkdir -p "$ss_stage" "$sp_dir"
        if samples_rsync "$ss_dest:$ss_remote/$sp_c/$sp_a/" "$ss_stage/" </dev/null >/dev/null 2>"$ss_t/rsync.err" &&
           [ ! -e "$sp_dir/$sp_b" ] && mv -T "$ss_stage" "$sp_dir/$sp_b"; then
          ss_get=$((ss_get + 1)); samples_log "fetched $sp_c/$sp_a to $sp_b ($sp_d files)"
          [ "$ss_mode" = quiet ] || say "  fetched: $sp_c/$sp_b ($sp_d files)"
        else
          ss_fail=$((ss_fail + 1)); samples_log "could not fetch $sp_c/$sp_a: $(head -n 1 "$ss_t/rsync.err" 2>/dev/null)"
          [ "$ss_mode" = quiet ] || say "  could not fetch $sp_c/$sp_a now; tried again next time"
        fi ;;
      UPF|GETF)
        if [ "$sp_kind" = UPF ]; then ss_word='to send'; else ss_word='to fetch'; fi
        if [ "$ss_mode" = dry ]; then
          say "  $ss_word: $sp_d new files in $sp_c/$sp_a"
          if [ "$sp_kind" = UPF ]; then ss_up=$((ss_up + 1)); else ss_get=$((ss_get + 1)); fi
          continue
        fi
        if [ "$sp_kind" = UPF ]; then
          set -- "$sp_dir/$sp_a/" "$ss_dest:$ss_remote/$sp_c/$sp_b/"
        else
          set -- "$ss_dest:$ss_remote/$sp_c/$sp_a/" "$sp_dir/$sp_b/"
        fi
        # --ignore-existing: a file that appeared meanwhile is never replaced.
        if samples_rsync --ignore-existing --files-from="$sp_e" "$@" </dev/null >/dev/null 2>"$ss_t/rsync.err"; then
          if [ "$sp_kind" = UPF ]; then ss_up=$((ss_up + 1)); else ss_get=$((ss_get + 1)); fi
          samples_log "$sp_kind $sp_c/$sp_a: $sp_d files"
          [ "$ss_mode" = quiet ] || say "  ${ss_word#to }: $sp_d new files in $sp_c/$sp_a"
        else
          ss_fail=$((ss_fail + 1)); samples_log "$sp_kind $sp_c/$sp_a failed: $(head -n 1 "$ss_t/rsync.err" 2>/dev/null)"
          [ "$ss_mode" = quiet ] || say "  could not copy the new files of $sp_c/$sp_a now; tried again next time"
        fi ;;
    esac
  done < "$ss_t/P"
  SAMPLES_RESULT=ok
  [ "$ss_fail" = 0 ] || SAMPLES_RESULT=partial
  SAMPLES_SUMMARY="$ss_ok in sync, $ss_up sent, $ss_get fetched, $ss_wait waiting, $ss_conf kept twice, $ss_fail failed"
  [ "$ss_mode" != dry ] || SAMPLES_SUMMARY="$ss_ok in sync, $ss_up to send, $ss_get to fetch, $ss_wait waiting, $ss_conf differ"
  ss_next=$(samples_interval)
  if [ -n "$ss_waitmin" ] && [ $((ss_waitmin + 30)) -lt "$ss_next" ]; then ss_next=$((ss_waitmin + 30)); fi
  [ "$ss_next" -ge 60 ] || ss_next=60
  SAMPLES_NEXT=$ss_next
  rm -rf "$ss_t"
  return 0
}
samples_state_write() {
  sw_f=$(samples_dir)/last
  mkdir -p "$(samples_dir)"
  { say "time=$(date +%s)"; say "result=$SAMPLES_RESULT"; say "summary=${SAMPLES_SUMMARY:-}"; say "next=${SAMPLES_NEXT:-$(samples_interval)}"; } > "$sw_f.tmp" &&
    mv -f "$sw_f.tmp" "$sw_f"
}
samples_state() { sed -n "s/^$1=//p" "$(samples_dir)/last" 2>/dev/null | head -n 1; }
# sync [--now] [--dry-run] [--auto]
samples_sync() {
  sy_mode=run; sy_auto=0
  for sy_a in "$@"; do
    case "$sy_a" in
      --now) NIRUX_SAMPLES_SETTLE=0 ;;
      --dry-run) sy_mode=dry ;;
      --auto) sy_auto=1; sy_mode=quiet ;;
      --anyway) NIRUX_GENTLE=0 ;;
      *) die "nirux samples sync: unknown option $sy_a (--now, --dry-run, --anyway)" ;;
    esac
  done
  if ! samples_enabled; then
    [ "$sy_auto" = 1 ] && return 0
    die "sample sync is $(samples_why)"
  fi
  mkdir -p "$(samples_dir)"
  if [ "$sy_mode" != dry ]; then
    exec 7> "$(samples_dir)/lock"
    if command -v flock >/dev/null 2>&1 && ! flock -n 7; then
      [ "$sy_auto" = 1 ] || say 'A sample sync is running already.'
      return 0
    fi
  fi
  # A sync of the watcher waits while studio mode is on (a recording
  # session); one started by hand starts and pauses there (gentle_begin).
  if [ "$sy_auto" = 1 ] && [ "${NIRUX_GENTLE:-1}" != 0 ] && gentle_studio_busy; then
    SAMPLES_RESULT=waiting; SAMPLES_SUMMARY='studio mode is on'; SAMPLES_NEXT=${NIRUX_SAMPLES_BUSY_RETRY:-300}
    samples_state_write
    return 0
  fi
  [ "$sy_mode" = quiet ] || say "Samples: this machine <-> $(samples_server):$(samples_remote)"
  sy_rc=0
  [ "$sy_mode" = dry ] || gentle_begin 'The sample sync'
  samples_sync_once "$sy_mode" || sy_rc=$?
  gentle_end
  [ "$sy_mode" = dry ] || samples_state_write
  [ "$sy_mode" = quiet ] || say "${SAMPLES_SUMMARY:-$SAMPLES_RESULT}"
  return "$sy_rc"
}
samples_status() {
  say "sample sync: $(samples_why)"
  say "  server: $(samples_server):$(samples_remote)"
  samples_collections | while IFS= read -r st_c; do say "  $st_c: $(samples_local_dir "$st_c") <-> $(samples_remote)/$st_c"; done
  say "  settle: $(( $(samples_settle) / 60 )) min, every $(( $(samples_interval) / 60 )) min and at login"
  st_ex=$(toml_list "$(samples_config)" samples exclude | tr '\n' ',' | sed 's/,$//')
  [ -z "$st_ex" ] || say "  excluded here: $st_ex"
  st_t=$(samples_state time)
  if [ -n "$st_t" ]; then
    say "  last sync: $(date -d "@$st_t" '+%Y-%m-%d %H:%M' 2>/dev/null || say "$st_t"): $(samples_state result) ($(samples_state summary))"
  else say '  last sync: never'
  fi
  if samples_watch_running; then say "  watcher: running (pid $(cat "$(samples_dir)/watch.pid"))"
  else say '  watcher: not running'
  fi
  st_c=$(grep -ci 'conflict' "$(samples_dir)/log" 2>/dev/null || :)
  [ "${st_c:-0}" = 0 ] || say "  packs kept twice so far: $st_c (see $(samples_dir)/log)"
  if [ -s "$(samples_dir)/map" ]; then
    say '  paired under other names:'
    awk -F'\t' '{ print "    " $1 "/" $2 " (here) = " $3 " (server)" }' "$(samples_dir)/map"
  fi
  samples_enabled || return 0
  say 'Now:'
  samples_sync_once dry || return 0
  if [ "$SAMPLES_RESULT" = offline ]; then return 0; fi
  say "  $SAMPLES_SUMMARY"
}
# Turn the sync on or off on this machine (enabled = VALUE in samples.toml).
samples_set_enabled() {
  se_f=$(samples_config)
  mkdir -p "$(dirname "$se_f")"
  if [ ! -f "$se_f" ]; then
    { say '# nirux samples: the sample library, shared through a server (nirux samples).'
      say '# See the NIRUX manual for every key; missing keys take the defaults.'
      say '[samples]'
      say "enabled = $1"; } > "$se_f"
    return 0
  fi
  awk -v v="$1" '
    function out() { if (!done) { print "enabled = " v; done = 1 } }
    /^[[:space:]]*\[/ { if (in_s) out(); in_s = ($0 ~ /^[[:space:]]*\[samples\][[:space:]]*(#.*)?$/); print; if (in_s) seen = 1; next }
    in_s && /^[[:space:]]*enabled[[:space:]]*=/ { out(); next }
    { print }
    END { if (in_s) out(); else if (!seen) { print ""; print "[samples]"; print "enabled = " v } }' "$se_f" > "$se_f.tmp" &&
    mv -f "$se_f.tmp" "$se_f"
}
samples_watch_running() {
  swr_p=$(cat "$(samples_dir)/watch.pid" 2>/dev/null) || return 1
  [ -n "$swr_p" ] && kill -0 "$swr_p" 2>/dev/null && grep -q 'samples' "/proc/$swr_p/cmdline" 2>/dev/null
}
samples_watch_stop() {
  samples_watch_running || return 0
  kill "$(cat "$(samples_dir)/watch.pid")" 2>/dev/null || :
  rm -f "$(samples_dir)/watch.pid"
}
samples_self() {
  if [ -n "${NIRUX_SAMPLES_SELF:-}" ]; then say "$NIRUX_SAMPLES_SELF"
  elif [ -x "$BIN/nirux" ]; then say "$BIN/nirux"
  else command -v nirux || say "$0"
  fi
}
# The session's watcher: a sync a minute after login, then on the interval
# the last sync asked for. Sleeps in steps of a minute against the clock, so
# a machine that wakes from suspend syncs soon after. Leaves when the sync is
# turned off or the session (NIRUWM) is gone.
samples_watch() {
  [ "${1:-}" != --replace ] || samples_watch_stop
  samples_enabled || return 0
  sw_sd=$(samples_dir)
  mkdir -p "$sw_sd"
  exec 8> "$sw_sd/watch.lock"
  if command -v flock >/dev/null 2>&1 && ! flock -n 8; then return 0; fi
  say "$$" > "$sw_sd/watch.pid"
  sw_self=$(samples_self)
  sw_next=$(( $(date +%s) + ${NIRUX_SAMPLES_DELAY:-60} ))
  while :; do
    while sw_left=$(( sw_next - $(date +%s) )); [ "$sw_left" -gt 0 ]; do
      [ "$sw_left" -le "${NIRUX_SAMPLES_TICK:-60}" ] || sw_left=${NIRUX_SAMPLES_TICK:-60}
      sleep "$sw_left"
    done
    samples_enabled || break
    if [ "${NIRUX_SAMPLES_ANY_SESSION:-0}" != 1 ] && ! pgrep -u "$(id -u)" -x niruwm >/dev/null 2>&1; then break; fi
    "$sw_self" samples sync --auto </dev/null >/dev/null 2>&1 || :
    sw_in=$(samples_state next)
    case "$sw_in" in ''|*[!0-9]*) sw_in=$(samples_interval) ;; esac
    sw_next=$(( $(date +%s) + sw_in ))
    [ "${NIRUX_SAMPLES_ONCE:-0}" != 1 ] || break
  done
  rm -f "$sw_sd/watch.pid"
}
# install/update, on and off: the autostart entry where the sync is on, none
# (of NIRUX's) where it is off. An entry the user wrote is left alone.
samples_autostart_apply() {
  sa_f=$(samples_autostart)
  if [ -f "$sa_f" ] && ! grep -q "^X-NIRUX-Managed=$SAMPLES_MARK" "$sa_f"; then return 0; fi
  if samples_enabled; then
    sa_entry=$(printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=NIRUX samples' \
      'Comment=Shares the sample library through the server (nirux samples)' 'Exec=nirux samples watch' \
      'TryExec=nirux' 'NoDisplay=true' "X-NIRUX-Managed=$SAMPLES_MARK")
    [ "$(cat "$sa_f" 2>/dev/null)" = "$sa_entry" ] && return 0
    mkdir -p "$(dirname "$sa_f")" && printf '%s\n' "$sa_entry" > "$sa_f" ||
      say 'nirux samples: could not write the autostart entry'
  else
    rm -f "$sa_f"
  fi
}
# install/update: the entry, and the watcher in a running session. Never
# stops the update.
samples_apply() {
  [ -z "${NIRUX_SYSTEM_ROOT:-}" ] || return 0
  samples_autostart_apply || :
  samples_enabled || { samples_watch_stop; return 0; }
  samples_watch_running && return 0
  [ "${NIRUX_SAMPLES_SPAWN:-1}" = 1 ] || return 0
  [ "${NIRUX_SAMPLES_ANY_SESSION:-0}" = 1 ] || pgrep -u "$(id -u)" -x niruwm >/dev/null 2>&1 || return 0
  session_spawn "$(samples_self)" samples watch || :
}
# add PATH [--collection NAME] [--name NAME]: a pack folder or a .zip into
# the collection, never over an existing pack, then sent right away.
samples_add() {
  sa_src=; sa_col=; sa_name=
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --collection) [ "$#" -ge 2 ] || die 'nirux samples add: --collection needs a name'; sa_col=$2; shift 2 ;;
      --name) [ "$#" -ge 2 ] || die 'nirux samples add: --name needs a name'; sa_name=$2; shift 2 ;;
      -*) die "nirux samples add: unknown option $1" ;;
      *) [ -z "$sa_src" ] || die 'nirux samples add takes one folder or .zip'; sa_src=$1; shift ;;
    esac
  done
  [ -n "$sa_src" ] || die 'usage: nirux samples add PATH [--collection NAME] [--name NAME]'
  samples_check || exit 1
  [ -n "$sa_col" ] || sa_col=$(samples_collections | head -n 1)
  samples_collections | grep -qxF -- "$sa_col" || die "no collection \"$sa_col\" in $(samples_config) (collections = [...])"
  sa_dir=$(samples_local_dir "$sa_col")
  sa_t=
  case "$sa_src" in
    *.zip|*.ZIP)
      [ -f "$sa_src" ] || die "no file $sa_src"
      command -v unzip >/dev/null 2>&1 || die 'unzip is missing'
      sa_t=$(mktemp -d "${TMPDIR:-/tmp}/nirux-samples-add.XXXXXX")
      unzip -q -n "$sa_src" -d "$sa_t/x" || { rm -rf "$sa_t"; die "could not unpack $sa_src"; }
      rm -rf "$sa_t/x/__MACOSX"
      # One folder at the top is the pack; loose files make a pack of the zip's name.
      sa_top=$(find "$sa_t/x" -mindepth 1 -maxdepth 1 | head -n 2)
      if [ "$(printf '%s\n' "$sa_top" | wc -l)" = 1 ] && [ -d "$sa_top" ]; then sa_from=$sa_top; sa_def=${sa_top##*/}
      else sa_from=$sa_t/x; sa_def=$(basename "$sa_src"); sa_def=${sa_def%.*}
      fi ;;
    *)
      [ -d "$sa_src" ] || die "no folder or .zip $sa_src"
      sa_from=${sa_src%/}; sa_def=${sa_from##*/} ;;
  esac
  [ -n "$sa_name" ] || sa_name=$sa_def
  case "$sa_name" in ''|.*|*/*) [ -z "$sa_t" ] || rm -rf "$sa_t"; die "\"$sa_name\" cannot be a pack name (--name NAME)" ;; esac
  if [ -e "$sa_dir/$sa_name" ]; then
    [ -z "$sa_t" ] || rm -rf "$sa_t"
    die "$sa_dir/$sa_name exists already; nothing is replaced (--name NAME gives the new pack another name)"
  fi
  mkdir -p "$sa_dir"
  if [ -n "$sa_t" ]; then
    mv -T "$sa_from" "$sa_dir/$sa_name" 2>/dev/null || cp -Rp "$sa_from" "$sa_dir/$sa_name" || { rm -rf "$sa_t"; die 'could not place the pack'; }
    rm -rf "$sa_t"
  else
    cp -Rp "$sa_from" "$sa_dir/$sa_name" || die 'could not copy the pack'
  fi
  say "Added $sa_dir/$sa_name ($(find "$sa_dir/$sa_name" -type f | wc -l) files)."
  if ! samples_enabled; then say "Sample sync is $(samples_why)"; return 0; fi
  SAMPLES_NOW="$sa_col/$sa_name"
  samples_sync
}
samples_usage() {
  say 'Usage: nirux samples [status]'
  say '       nirux samples sync [--now] [--dry-run] [--anyway]   --now: do not wait for changed packs to settle'
  say '                                                --anyway: do not pause while studio mode is on'
  say '       nirux samples add PATH [--collection NAME] [--name NAME]   a pack folder or .zip'
  say '       nirux samples on|off                     the sync on this machine'
  say "Settings: $(samples_config) ([samples]); log and state: $(samples_dir)"
  say 'Only adds: nothing is ever deleted or replaced, here or on the server.'
}
samples_command() {
  sc_a=${1:-status}
  [ "$#" = 0 ] || shift
  case "$sc_a" in
    status) [ "$#" = 0 ] || die 'nirux samples status takes no arguments'; samples_status ;;
    sync) samples_sync "$@" ;;
    add) samples_add "$@" ;;
    on)
      [ "$#" = 0 ] || die 'nirux samples on takes no arguments'
      samples_set_enabled true
      samples_autostart_apply
      samples_check || exit 1
      say "Sample sync is on here; it runs at login and every $(( $(samples_interval) / 60 )) minutes."
      if [ "${NIRUX_SAMPLES_SPAWN:-1}" = 1 ] && ! samples_watch_running && { [ "${NIRUX_SAMPLES_ANY_SESSION:-0}" = 1 ] || pgrep -u "$(id -u)" -x niruwm >/dev/null 2>&1; }; then
        NIRUX_SAMPLES_DELAY=5 session_spawn "$(samples_self)" samples watch || :
      fi ;;
    off)
      [ "$#" = 0 ] || die 'nirux samples off takes no arguments'
      samples_set_enabled false
      samples_autostart_apply
      samples_watch_stop
      say 'Sample sync is off here. No file was touched; nirux samples on turns it on again.' ;;
    watch) samples_watch "$@" ;;
    help|--help|-h) samples_usage ;;
    *) die "unknown samples command: $sc_a (status, sync, add, on, off)" ;;
  esac
}
# nirux doctor: one line where the sync is on.
samples_doctor() {
  samples_enabled || return 0
  sd_t=$(samples_state time)
  if [ -z "$sd_t" ]; then say 'sample sync: on, no sync yet'; return 0; fi
  sd_age=$(( ($(date +%s) - sd_t) / 60 ))
  say "sample sync: last $(samples_state result) $sd_age min ago ($(samples_state summary))"
  return 0
}
