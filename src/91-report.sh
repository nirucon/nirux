# ── nirux report (docs: manual chapter 11, "The weekly report") ─────────────
# A local weekly report: battery health and its change, the programs that used
# the most power on battery (NIRUBAR's powerhog sampler writes
# ~/.local/state/nirux/power/DAY.tsv), time in meeting and focus mode, WM/bar
# crashes and restarts, boot to desktop, disk space and waiting updates.
# NIRUWM 0.51.1 and later write the session events to
# ~/.local/state/nirux/events.log. Only numbers, mode names and program names:
# never window titles, file names or meeting names.
#
# Monday morning the report of the week before is shown as a notification
# (systemd user timer nirux-report.timer, and on every host the login and
# wake-up hooks of NIRUWM). yggdrasil, the control plane, collects every
# host's report over SSH and posts one combined message to Discord; a host
# with ~/.config/nirux/weekly-report-webhook posts its own report only when
# yggdrasil cannot be reached or did not post that week (fallback).
# Settings: ~/.config/nirux/report.toml, [report] enabled, notify, discord.
REPORT_STATE=${XDG_STATE_HOME:-$HOME/.local/state}/nirux
REPORT_DIR=$REPORT_STATE/report
REPORT_EVENTS=$REPORT_STATE/events.log
REPORT_POWER=$REPORT_STATE/power
REPORT_CONFIG=$NIRUX_CONFIG/report.toml
REPORT_WEBHOOK=$NIRUX_CONFIG/weekly-report-webhook
REPORT_CONTROL=${NIRUX_REPORT_CONTROL:-yggdrasil}
REPORT_SYS=${NIRUX_REPORT_SYS:-/sys/class/power_supply}
REPORT_CHECKUP=${NIRUX_REPORT_CHECKUP:-/var/lib/nirux/checkup/latest}
# Monday 08:00 the report is ready (and shown); from 09:30 a host may post
# its own when yggdrasil did not.
REPORT_READY_MINUTE=${NIRUX_REPORT_READY:-480}
REPORT_FALLBACK_MINUTE=${NIRUX_REPORT_FALLBACK:-570}

# report_conf KEY DEFAULT: true or false from [report] in report.toml.
report_conf() {
  rc_v=$(awk -v k="$1" '
    /^[[:space:]]*\[/ { s = ($0 ~ /^[[:space:]]*\[report\][[:space:]]*(#.*)?$/); next }
    s && $0 ~ "^[[:space:]]*" k "[[:space:]]*=" {
      v = $0; sub(/^[^=]*=[[:space:]]*/, "", v); sub(/[[:space:]]*(#.*)?$/, "", v); print v; exit
    }' "$REPORT_CONFIG" 2>/dev/null || :)
  case "$rc_v" in true|false) say "$rc_v" ;; *) say "$2" ;; esac
}
report_dur() { # SECONDS -> 3h 10m | 42m | 35s
  awk -v s="${1:-0}" 'BEGIN { s = int(s); h = int(s / 3600); m = int((s % 3600) / 60)
    if (h > 0) printf "%dh %02dm\n", h, m; else if (m > 0) printf "%dm\n", m; else printf "%ds\n", s }'
}
report_json_str() { # escape for a JSON string (no quotes around)
  printf '%s' "$1" | awk 'BEGIN { ORS = "" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, " "); if (NR > 1) print "\\n"; print }'
}
# report_week_bounds MODE: sets RW_FROM RW_TO RW_LABEL. MODE last = the
# previous ISO week (Monday 00:00 to Monday 00:00); MODE recent = the last
# 7 days up to now.
report_week_bounds() {
  rw_now=${NIRUX_REPORT_NOW:-$(date +%s)}
  rw_dow=$(date -d "@$rw_now" +%u)
  rw_monday=$(date -d "$(date -d "@$((rw_now - (rw_dow - 1) * 86400))" +%F) 00:00" +%s)
  case "$1" in
    last) RW_TO=$rw_monday; RW_FROM=$(date -d "$(date -d "@$((rw_monday - 6 * 86400 - 43200))" +%F) 00:00" +%s)
      RW_LABEL=$(date -d "@$((RW_FROM + 43200))" +%G-W%V) ;;
    *) RW_TO=$rw_now; RW_FROM=$((rw_now - 7 * 86400)); RW_LABEL=$(date -d "@$rw_now" +%G-W%V) ;;
  esac
}
# The ISO week a post belongs to (the week it is posted in), and the minute
# of that week (Monday 00:00 = 0) now.
report_post_week() { date -d "@${NIRUX_REPORT_NOW:-$(date +%s)}" +%G-W%V; }
report_week_minute() {
  rp_now=${NIRUX_REPORT_NOW:-$(date +%s)}
  say $(( ($(date -d "@$rp_now" +%u) - 1) * 1440 + $(date -d "@$rp_now" +%H | sed 's/^0//') * 60 + $(date -d "@$rp_now" +%M | sed 's/^0//') ))
}

# Battery: "percent cycles" of all packs together (design capacity), or nothing.
report_battery_now() {
  for rb_p in "$REPORT_SYS"/*; do
    [ "$(cat "$rb_p/type" 2>/dev/null)" = Battery ] || continue
    for rb_k in energy charge; do
      if [ -r "$rb_p/${rb_k}_full" ] && [ -r "$rb_p/${rb_k}_full_design" ]; then
        printf '%s %s %s %s\n' "$rb_k" "$(cat "$rb_p/${rb_k}_full")" "$(cat "$rb_p/${rb_k}_full_design")" "$(cat "$rb_p/cycle_count" 2>/dev/null || echo 0)"
        break
      fi
    done
  done | awk '$3 > 0 { f[$1] += $2; d[$1] += $3; if ($4 > c) c = $4 }
    END { k = ("energy" in d) ? "energy" : "charge"; if (d[k] > 0) printf "%d %d\n", int(100 * f[k] / d[k] + 0.5), c }'
}
# report_battery NOW: sets RB_PCT RB_CYCLES RB_CHANGE (empty when unknown) and
# keeps one value a day in report/battery.tsv (about a year).
report_battery() {
  RB_PCT='' RB_CYCLES='' RB_CHANGE=''
  rb_now_v=$(report_battery_now)
  [ -n "$rb_now_v" ] || return 0
  RB_PCT=${rb_now_v% *}; RB_CYCLES=${rb_now_v#* }
  [ "$RB_CYCLES" != 0 ] || RB_CYCLES=''
  rb_file=$REPORT_DIR/battery.tsv
  rb_old=$(awk -v t="$(( $1 - 6 * 86400 ))" '$1 <= t { v = $2 } END { print v }' "$rb_file" 2>/dev/null || :)
  [ -z "$rb_old" ] || RB_CHANGE=$((RB_PCT - rb_old))
  rb_last=$(tail -n 1 "$rb_file" 2>/dev/null | cut -d ' ' -f 1)
  if [ -z "$rb_last" ] || [ $(( $1 - rb_last )) -ge 72000 ]; then
    mkdir -p "$REPORT_DIR" 2>/dev/null || return 0
    { tail -n 399 "$rb_file" 2>/dev/null || :; say "$1 $RB_PCT ${RB_CYCLES:-0}"; } > "$rb_file.$$" 2>/dev/null &&
      mv -f "$rb_file.$$" "$rb_file" 2>/dev/null || rm -f "$rb_file.$$"
  fi
}
# Power hogs FROM TO: "program cpu_seconds wakeups" (top 5) and RP_SAMPLED.
report_power() {
  RP_SAMPLED=0 RP_TOP=''
  rp_files=''
  rp_t=$(( $1 + 43200 ))
  while [ "$rp_t" -lt "$2" ]; do
    rp_f=$REPORT_POWER/$(date -d "@$rp_t" +%F).tsv
    [ -f "$rp_f" ] && rp_files="$rp_files $rp_f"
    rp_t=$((rp_t + 86400))
  done
  [ -n "$rp_files" ] || return 0
  # shellcheck disable=SC2086 # the list is built above from fixed names
  RP_SAMPLED=$(awk -F '\t' '/^#/ { next } FNR == 1 { m = 0 } NF >= 4 { if ($4 + 0 > m) m = $4 + 0; mx[FILENAME] = m }
    END { for (f in mx) s += mx[f]; print int(s) }' $rp_files)
  # shellcheck disable=SC2086
  RP_TOP=$(awk -F '\t' '/^#/ || NF < 2 { next } { p = $1; gsub(/[^A-Za-z0-9._+-]/, "_", p); if (p == "") next
      c[p] += $2; w[p] += $3 } END { for (p in c) printf "%s %d %d\n", p, c[p], w[p] }' $rp_files |
    sort -k2,2nr | head -n "${NIRUX_REPORT_TOP:-5}")
}
# Session events FROM TO NOW: sets RS_* from events.log.
report_session() {
  RS_OUT=$(awk -v from="$1" -v to="$2" -v now="$3" '
    function add(m, a, b) { if (m == "") return; if (a < from) a = from; if (b > to) b = to; if (b > a) secs[m] += b - a }
    NF < 2 || $1 !~ /^[0-9]+$/ { next }
    { t = $1; k = $2; v = $3; if (first == "") first = t }
    k == "mode" { if (!off) add(cur, start, t); cur = v; start = t; off = 0; next }
    k == "slept" { if (!off) { add(cur, start, t - v); start = t }; next }
    k == "bar" && v == "crash" { if (t >= from && t < to) barc++; next }
    k == "wm" && v == "stop" { if (!off) add(cur, start, t); off = 1; next }
    k == "wm" && v == "restart" { if (t >= from && t < to) rest++; next }
    k == "wm" && v == "crash" { if (t >= from && t < to) crash++; next }
    k == "wm" && v ~ /^start:/ {
      b = substr(v, 7) + 0
      if (!off) add(cur, start, (b > start && b < t) ? b : t)
      off = 0; start = t
      if (t >= from && t < to) { starts++; d = t - b; if (b > 0 && d > 0 && d < 1800) print "login", d }
      next }
    END {
      if (!off) add(cur, start, now < to ? now : to)
      for (m in secs) if (m != "default") print "mode", m, secs[m]
      printf "count %d %d %d %d %s\n", starts, rest, crash, barc, (first == "" ? 0 : first)
    }' "$REPORT_EVENTS" 2>/dev/null || :)
  RS_MODES=$(printf '%s\n' "$RS_OUT" | awk '$1 == "mode" && $3 > 0 { print $2, $3 }' | sort -k2,2nr)
  # shellcheck disable=SC2046 # five numbers
  set -- $(printf '%s\n' "$RS_OUT" | awk '$1 == "count" { print $2, $3, $4, $5, $6 }')
  RS_STARTS=${1:-0} RS_RESTARTS=${2:-0} RS_CRASHES=${3:-0} RS_BAR=${4:-0} RS_SINCE=${5:-0}
  RS_LOGIN=$(printf '%s\n' "$RS_OUT" | awk '$1 == "login" { print $2 }' | sort -n |
    awk '{ v[NR] = $1 } END { if (NR) print v[int((NR + 1) / 2)] }')
}
report_disk() { # sets RD_ROOT_PCT RD_ROOT_FREE (GB) RD_HOME_PCT RD_HOME_FREE
  # shellcheck disable=SC2046 # three words
  set -- $(df -Pk / 2>/dev/null | awk 'NR == 2 { sub(/%/, "", $5); printf "%s %.1f %s\n", $5, $4 / 1048576, $1 }')
  RD_ROOT_PCT=${1:-} RD_ROOT_FREE=${2:-} rd_dev=${3:-}
  RD_HOME_PCT='' RD_HOME_FREE=''
  # shellcheck disable=SC2046 # three words
  set -- $(df -Pk "$HOME" 2>/dev/null | awk 'NR == 2 { sub(/%/, "", $5); printf "%s %.1f %s\n", $5, $4 / 1048576, $1 }')
  if [ -n "${3:-}" ] && [ "${3:-}" != "$rd_dev" ]; then RD_HOME_PCT=$1 RD_HOME_FREE=$2; fi
}
report_updates() { # no network: what nirux, the extras and the checkup already know
  RU_LATEST=$(head -n 1 "$UPDATE_CHECK_CACHE" 2>/dev/null || :)
  RU_BEHIND=false
  if [ -n "$RU_LATEST" ] && fleet_older "$VERSION" "$RU_LATEST"; then RU_BEHIND=true; fi
  RU_EXTRAS=0
  if [ -f "$EXTRAS_SELECTED" ] && command -v timeout >/dev/null 2>&1; then
    RU_EXTRAS=$( (timeout 5 "$0" __report_extras 2>/dev/null || :) | grep -c . || :)
  fi
  RU_PENDING=$(pending_lines 2>/dev/null | grep -c . || :)
  RU_PACKAGES=''
  if [ -r "$REPORT_CHECKUP" ] && [ $(( $(date +%s) - $(stat -L -c %Y "$REPORT_CHECKUP" 2>/dev/null || echo 0) )) -lt 691200 ]; then
    RU_PACKAGES=$(sed -n 's/^Updates[[:space:]]*\([0-9][0-9]*\) package.*/\1/p' "$REPORT_CHECKUP" | head -n 1)
  fi
}

# report_build MODE: everything into RJ (JSON) and RL (the short lines).
report_build() {
  report_week_bounds "$1"
  rb_now=${NIRUX_REPORT_NOW:-$(date +%s)}
  report_battery "$rb_now"
  report_power "$RW_FROM" "$RW_TO"
  report_session "$RW_FROM" "$RW_TO" "$rb_now"
  report_disk
  report_updates
  rb_host=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo unknown)
  # The short lines: Discord and the notification use these.
  if [ -n "$RB_PCT" ]; then
    rl_bat="Battery: ${RB_PCT}% of design"
    if [ -n "$RB_CHANGE" ]; then rl_bat="$rl_bat ($(printf '%+d' "$RB_CHANGE") since last week)"; else rl_bat="$rl_bat (no value from last week yet)"; fi
    [ -z "$RB_CYCLES" ] || rl_bat="$rl_bat, $RB_CYCLES cycles"
  else rl_bat='Battery: none'; fi
  if [ -n "$RP_TOP" ]; then
    rl_pow="Power hogs (sampled on battery, $(report_dur "$RP_SAMPLED")): $(printf '%s\n' "$RP_TOP" | while read -r p c _; do
      printf '%s %s CPU, ' "$p" "$(report_dur "$c")"; done | sed 's/, $//')"
  else rl_pow='Power hogs: nothing sampled on battery'; fi
  if [ -n "$RS_MODES" ]; then
    rl_mode="Modes: $(printf '%s\n' "$RS_MODES" | while read -r m s; do printf '%s %s, ' "$m" "$(report_dur "$s")"; done | sed 's/, $//')"
  else rl_mode='Modes: meeting 0m, focus 0m'; fi
  rl_ses="Session: logins $RS_STARTS"
  [ -z "$RS_LOGIN" ] || rl_ses="$rl_ses (boot to desktop $(report_dur "$RS_LOGIN"))"
  rl_ses="$rl_ses, WM restarts $RS_RESTARTS, WM crashes $RS_CRASHES, bar crashes $RS_BAR"
  if [ "$RS_SINCE" = 0 ]; then rl_ses='Session: no events recorded yet (NIRUWM 0.51.1 or later)'
  elif [ "$RS_SINCE" -gt "$RW_FROM" ]; then rl_ses="$rl_ses (recorded since $(date -d "@$RS_SINCE" '+%a %d %b'))"; fi
  rl_disk="Disk: / ${RD_ROOT_PCT:-?}% used, ${RD_ROOT_FREE:-?} GB free"
  [ -z "$RD_HOME_PCT" ] || rl_disk="$rl_disk; home ${RD_HOME_PCT}% used, ${RD_HOME_FREE} GB free"
  if [ "$RU_BEHIND" = true ]; then rl_upd="Updates: NIRUX $RU_LATEST waiting (has $VERSION)"; else rl_upd="Updates: NIRUX $VERSION current"; fi
  rl_upd="$rl_upd, $RU_EXTRAS extras"
  [ -z "$RU_PACKAGES" ] || rl_upd="$rl_upd, $RU_PACKAGES packages"
  [ "$RU_PENDING" = 0 ] || rl_upd="$rl_upd, $RU_PENDING system changes"
  RL="$rl_bat
$rl_pow
$rl_mode
$rl_ses
$rl_disk
$rl_upd"
  # JSON
  rj_top=$(printf '%s\n' "$RP_TOP" | awk 'NF == 3 { printf "%s{\"program\":\"%s\",\"cpu_seconds\":%d,\"wakeups\":%d}", (n++ ? "," : ""), $1, $2, $3 }')
  rj_modes=$(printf '%s\n' "$RS_MODES" | awk 'NF == 2 { printf "%s\"%s\":%d", (n++ ? "," : ""), $1, $2 }')
  rj_lines=$(printf '%s\n' "$RL" | while IFS= read -r l; do printf '"%s",' "$(report_json_str "$l")"; done | sed 's/,$//')
  rj_bat=null
  [ -z "$RB_PCT" ] || rj_bat="{\"health_percent\":$RB_PCT,\"change\":${RB_CHANGE:-null},\"cycles\":${RB_CYCLES:-null}}"
  RJ="{\"version\":1,\"host\":\"$(report_json_str "$rb_host")\",\"nirux\":\"$VERSION\",\"week\":\"$RW_LABEL\",\"from\":$RW_FROM,\"to\":$RW_TO,\"generated\":$rb_now,\"discord\":$(report_conf discord true),\"battery\":$rj_bat,\"power\":{\"sampled_seconds\":$RP_SAMPLED,\"top\":[$rj_top]},\"modes\":{$rj_modes},\"session\":{\"logins\":$RS_STARTS,\"login_seconds\":${RS_LOGIN:-null},\"wm_restarts\":$RS_RESTARTS,\"wm_crashes\":$RS_CRASHES,\"bar_crashes\":$RS_BAR,\"recorded_since\":$RS_SINCE},\"disk\":{\"root_used_percent\":${RD_ROOT_PCT:-null},\"root_free_gb\":${RD_ROOT_FREE:-null},\"home_used_percent\":${RD_HOME_PCT:-null},\"home_free_gb\":${RD_HOME_FREE:-null}},\"updates\":{\"nirux_latest\":\"$RU_LATEST\",\"nirux_behind\":$RU_BEHIND,\"extras\":$RU_EXTRAS,\"packages\":${RU_PACKAGES:-null},\"system_changes\":$RU_PENDING},\"lines\":[$rj_lines]}"
}
report_text() {
  say "NIRUX weekly report for $rb_host, $(date -d "@$RW_FROM" '+%a %d %b') to $(date -d "@$((RW_TO - 1))" '+%a %d %b') ($RW_LABEL)"
  printf '%s\n' "$RL" | sed 's/^/  /'
}
# Keep the report of the week before in report/week-LABEL.{json,md}.
report_save() {
  mkdir -p "$REPORT_DIR" 2>/dev/null || return 0
  printf '%s\n' "$RJ" > "$REPORT_DIR/week-$RW_LABEL.json"
  { say "# NIRUX weekly report, $rb_host, $RW_LABEL"; say
    say "$(date -d "@$RW_FROM" '+%A %d %B') to $(date -d "@$((RW_TO - 1))" '+%A %d %B %Y')."; say
    printf '%s\n' "$RL" | sed 's/^/- /'; say
    say 'Only numbers, mode names and program names are kept; never window titles,'
    say 'file names or meeting names. Settings: ~/.config/nirux/report.toml.'; } > "$REPORT_DIR/week-$RW_LABEL.md"
  # Twelve weeks are plenty.
  ls -1 "$REPORT_DIR"/week-*.json 2>/dev/null | sort | head -n -12 | while read -r rs_old; do
    rm -f "$rs_old" "${rs_old%.json}.md"; done
}

# A session's display from the running NIRUWM, for a timer outside it.
report_session_env() {
  [ -z "${DISPLAY:-}" ] || return 0
  rse_pid=$(pgrep -u "$(id -u)" -x niruwm 2>/dev/null | head -n 1)
  [ -n "$rse_pid" ] && [ -r "/proc/$rse_pid/environ" ] || return 0
  for rse_k in DISPLAY XAUTHORITY DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR; do
    rse_v=$(tr '\0' '\n' < "/proc/$rse_pid/environ" | sed -n "s/^$rse_k=//p" | head -n 1)
    [ -z "$rse_v" ] || export "$rse_k=$rse_v"
  done
}
report_notify() {
  report_session_env
  [ -n "${DISPLAY:-}" ] && command -v notify-send >/dev/null 2>&1 || return 1
  rn_md=$REPORT_DIR/week-$RW_LABEL.md
  rn_body=$(printf '%s\n' "$RL" | sed 's/^/• /')
  ( rn_answer=$(timeout 3600 notify-send -a NIRUX --action=open='Open the report' --wait \
      "Your week on $rb_host ($RW_LABEL)" "$rn_body" 2>/dev/null) || exit 0
    [ "$rn_answer" != open ] || manual_open "$rn_md" 1 '' ) </dev/null >/dev/null 2>&1 &
  return 0
}

# report_post TITLE: post RL with TITLE to the webhook in REPORT_WEBHOOK.
# The address never leaves the file: curl reads it from its config on stdin.
report_post() {
  [ -r "$REPORT_WEBHOOK" ] || { say 'nirux report: no webhook here' >&2; return 1; }
  rp_body=$(mktemp "${TMPDIR:-/tmp}/nirux-report.XXXXXX") || return 1
  rp_text=$(printf '**%s**\n%s\n' "$1" "$(printf '%s\n' "$RL" | sed 's/^/- /')" | head -c 1900)
  printf '{"username":"NIRUX weekly","content":"%s","allowed_mentions":{"parse":[]}}' "$(report_json_str "$rp_text")" > "$rp_body"
  rp_code=$( { printf 'url = "'; tr -d ' \t\r\n' < "$REPORT_WEBHOOK"; printf '"\n'; } |
    curl -sS -o /dev/null -w '%{http_code}' --max-time 20 -K - -H 'Content-Type: application/json' --data-binary "@$rp_body" 2>/dev/null || :)
  rm -f "$rp_body"
  say "$rp_code"
  case "$rp_code" in 2??) return 0 ;; *) return 1 ;; esac
}
# Did yggdrasil post this week? 0 yes, 1 no, 2 unreachable.
report_control_posted() {
  ssh -o BatchMode=yes -o ConnectTimeout=5 -o ConnectionAttempts=1 "$REPORT_CONTROL" \
    test -e ".local/state/nirux/weekly-posted-$1" </dev/null >/dev/null 2>&1
  case $? in 0) return 0 ;; 1) return 1 ;; *) return 2 ;; esac
}
# report_fallback [--test]: post this host's report when yggdrasil did not.
report_fallback() {
  rf_test=${1:-}
  rf_week=$(report_post_week)
  [ -z "$rf_test" ] || rf_week="test-$rf_week"
  [ "$(report_conf enabled true)" = true ] && [ "$(report_conf discord true)" = true ] || return 0
  [ -r "$REPORT_WEBHOOK" ] || return 0
  [ ! -e "$REPORT_DIR/posted-$rf_week" ] || return 0
  if [ -z "$rf_test" ] && [ "$(report_week_minute)" -lt "$REPORT_FALLBACK_MINUTE" ]; then return 0; fi
  mkdir -p "$REPORT_DIR" 2>/dev/null || return 0
  rf_why=''
  if report_control_posted "$rf_week"; then
    say "yggdrasil $(date +%s)" > "$REPORT_DIR/posted-$rf_week"
    say "nirux report: $REPORT_CONTROL posted the report of $rf_week; nothing to do"
    return 0
  else
    case $? in 1) rf_why="$REPORT_CONTROL did not post" ;; *) rf_why="$REPORT_CONTROL unreachable" ;; esac
  fi
  report_build last
  rf_title="NIRUX weekly report $RW_LABEL (fallback from $rb_host: $rf_why)"
  [ -z "$rf_test" ] || rf_title="TEST: $rf_title. First full week: Monday 2026-12-28 at the earliest"
  if rf_code=$(report_post "$rf_title"); then
    say "self $(date +%s)" > "$REPORT_DIR/posted-$rf_week"
    say "nirux report: posted this host's report ($rf_why), HTTP $rf_code"
  else
    say "nirux report: the fallback post failed (HTTP ${rf_code:-none}); trying again later" >&2
    return 1
  fi
}
# report_tick: what the timer and the login/wake hooks run. Cheap when
# nothing is due: a config read and two file tests.
report_tick() {
  [ "$(report_conf enabled true)" = true ] || return 0
  rt_min=$(report_week_minute)
  [ "$rt_min" -ge "$REPORT_READY_MINUTE" ] || return 0
  report_week_bounds last
  if [ ! -e "$REPORT_DIR/notified-$RW_LABEL" ]; then
    report_build last
    report_save
    if [ "$(report_conf notify true)" = false ]; then
      : > "$REPORT_DIR/notified-$RW_LABEL"
    elif report_notify; then
      : > "$REPORT_DIR/notified-$RW_LABEL"
    fi
    ls -1 "$REPORT_DIR"/notified-* "$REPORT_DIR"/posted-* 2>/dev/null | sort | head -n -12 | xargs -r rm -f
  fi
  report_fallback || :
}
report_background() {
  rbg_self=$HOME/.local/bin/nirux
  [ -x "$rbg_self" ] || return 0
  (cd / && "$rbg_self" report tick >/dev/null 2>&1 < /dev/null 9>&- &) || :
}

# The systemd user timer (Monday 08:00 and 09:30, a few minutes' random
# delay, caught up after sleep or a power-off). Without a systemd user
# manager (Void) the NIRUWM login and wake-up hooks run the same tick.
install_report_timer() {
  rit_dir=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
  # A staged system root (the tests) gets no user timer.
  [ -z "$ROOT" ] || return 0
  command -v systemctl >/dev/null 2>&1 || return 0
  [ -n "${XDG_RUNTIME_DIR:-}" ] || XDG_RUNTIME_DIR=/run/user/$(id -u)
  export XDG_RUNTIME_DIR
  [ -d "$XDG_RUNTIME_DIR" ] || return 0
  mkdir -p "$rit_dir" 2>/dev/null || return 0
  rit_changed=0
  rit_svc="[Unit]
Description=NIRUX weekly report (notification, fallback post)

[Service]
Type=oneshot
ExecStart=%h/.local/bin/nirux report tick
Nice=10"
  rit_tmr="[Unit]
Description=NIRUX weekly report on Monday morning

[Timer]
OnCalendar=Mon *-*-* 08:00:00
OnCalendar=Mon *-*-* 09:30:00
RandomizedDelaySec=900
Persistent=true

[Install]
WantedBy=timers.target"
  if [ "$(cat "$rit_dir/nirux-report.service" 2>/dev/null)" != "$rit_svc" ]; then say "$rit_svc" > "$rit_dir/nirux-report.service"; rit_changed=1; fi
  if [ "$(cat "$rit_dir/nirux-report.timer" 2>/dev/null)" != "$rit_tmr" ]; then say "$rit_tmr" > "$rit_dir/nirux-report.timer"; rit_changed=1; fi
  if [ "$rit_changed" = 1 ]; then timeout 10 systemctl --user daemon-reload >/dev/null 2>&1 || :; fi
  timeout 10 systemctl --user is-enabled nirux-report.timer >/dev/null 2>&1 ||
    timeout 10 systemctl --user enable --now nirux-report.timer >/dev/null 2>&1 || :
}
remove_report_timer() {
  rrt_dir=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
  [ -z "$ROOT" ] || return 0
  [ -f "$rrt_dir/nirux-report.timer" ] || return 0
  timeout 10 systemctl --user disable --now nirux-report.timer >/dev/null 2>&1 || :
  rm -f "$rrt_dir/nirux-report.timer" "$rrt_dir/nirux-report.service"
}

report_usage() {
  say 'usage: nirux report week [--json] [--last] [--notify]'
  say '       nirux report status | tick | fallback [--test]'
}
report_command() {
  case "${1:-week}" in
    week)
      [ "$#" = 0 ] || shift
      rc_json=0 rc_mode=recent rc_notify=0
      for rc_a in "$@"; do
        case "$rc_a" in
          --json) rc_json=1 ;;
          --last) rc_mode=last ;;
          --notify) rc_notify=1; rc_mode=last ;;
          -h|--help) report_usage; return 0 ;;
          *) die "unknown report option: $rc_a" ;;
        esac
      done
      report_build "$rc_mode"
      [ "$rc_mode" != last ] || report_save
      if [ "$rc_json" = 1 ]; then say "$RJ"; else report_text; fi
      if [ "$rc_notify" = 1 ]; then report_notify || say 'nirux report: no graphical session for the notification' >&2; fi
      ;;
    tick) report_tick ;;
    fallback)
      shift
      case "${1:-}" in ''|--test) report_fallback "${1:-}" ;; *) die "unknown fallback option: $1" ;; esac ;;
    status)
      say "Weekly report: $( [ "$(report_conf enabled true)" = true ] && echo on || echo off ), notification $( [ "$(report_conf notify true)" = true ] && echo on || echo off ), Discord $( [ "$(report_conf discord true)" = true ] && echo on || echo off )"
      say "Settings: $REPORT_CONFIG"
      say "Webhook for the fallback post: $( [ -r "$REPORT_WEBHOOK" ] && echo present || echo none )"
      say "Events: $( [ -f "$REPORT_EVENTS" ] && wc -l < "$REPORT_EVENTS" || echo 0 ) lines; power samples: $(ls "$REPORT_POWER"/*.tsv 2>/dev/null | wc -l) days"
      ls -1 "$REPORT_DIR"/week-*.json 2>/dev/null | tail -n 3 | sed 's/^/Kept: /'
      if command -v systemctl >/dev/null 2>&1 && [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/nirux-report.timer" ]; then
        timeout 5 systemctl --user list-timers nirux-report.timer --no-pager 2>/dev/null | sed -n '2p' | awk 'NF { print "Next run: " $1, $2, $3 }'
      fi ;;
    -h|--help|help) report_usage ;;
    *) report_usage >&2; return 2 ;;
  esac
}
