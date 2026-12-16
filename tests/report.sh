#!/bin/sh
# `nirux report`: the weekly report from fixture state (events, power samples,
# a fake battery), its JSON, the Monday tick and the fallback post. Offline:
# ssh and curl are fakes that record what they were given; the webhook address
# must reach curl on standard input only, never in its arguments.
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
failures=0
fail() { printf 'FAIL: report: %s\n' "$1" >&2; failures=$((failures + 1)); }
check() { # NAME FILE PATTERN
  grep -q -- "$3" "$2" || { fail "$1: no '$3' in $(cat "$2")"; }
}

H=$TEST/home
mkdir -p "$H/.local/state/nirux/power" "$H/.config/nirux" "$TEST/sys/BAT0" "$TEST/bin"
printf 'Battery\n' > "$TEST/sys/BAT0/type"
printf '43500000\n' > "$TEST/sys/BAT0/energy_full"
printf '50000000\n' > "$TEST/sys/BAT0/energy_full_design"
printf '312\n' > "$TEST/sys/BAT0/cycle_count"
NOW=$(date -d '2026-12-21 08:05' +%s)
B=$(( $(date -d '2026-12-14 07:00' +%s) ))
cat > "$H/.local/state/nirux/events.log" <<EOF
$((B + 40)) wm start:$B
$((B + 41)) mode default
$((B + 3600)) mode meeting
$((B + 5400)) mode default
$((B + 10800)) mode focus
$((B + 18000)) slept 3600
$((B + 21600)) mode default
$((B + 25200)) bar crash
$((B + 28800)) wm restart
$((B + 32400)) wm stop
EOF
P=$H/.local/state/nirux/power
printf '# program\tcpu_seconds\twakeups\tsampled_seconds\nhelium\t1200\t50000\t3600\nkitty "x"\t30\t100\t3600\n' > "$P/2026-12-15.tsv"
printf '# program\tcpu_seconds\twakeups\tsampled_seconds\nhelium\t600\t50000\t1800\nreaper\t900\t10\t1800\n' > "$P/2026-12-20.tsv"
# The day after the week: not counted.
printf '# program\tcpu_seconds\twakeups\tsampled_seconds\nhelium\t99999\t1\t1\n' > "$P/2026-12-21.tsv"
# A battery value from more than six days ago.
mkdir -p "$H/.local/state/nirux/report"
printf '%s 89 300\n' "$((NOW - 8 * 86400))" > "$H/.local/state/nirux/report/battery.tsv"

# Fakes: ssh answers like yggdrasil (FAKE_SSH = 0 posted, 1 not posted,
# 255 unreachable); curl keeps its arguments, its standard input and the body.
cat > "$TEST/bin/ssh" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE_LOG/ssh.args"
exit "${FAKE_SSH:-255}"
EOF
cat > "$TEST/bin/curl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$FAKE_LOG/curl.args"
cat >> "$FAKE_LOG/curl.stdin"
for a in "$@"; do case "$a" in @*) cat "${a#@}" >> "$FAKE_LOG/curl.body" ;; esac; done
printf '%s' "${FAKE_HTTP:-204}"
EOF
chmod 755 "$TEST/bin/ssh" "$TEST/bin/curl"

run() {
  env HOME="$H" XDG_STATE_HOME="$H/.local/state" XDG_CONFIG_HOME="$H/.config" XDG_CACHE_HOME="$H/.cache" \
    PATH="$TEST/bin:$PATH" DISPLAY='' NIRUX_REPORT_SYS="$TEST/sys" NIRUX_REPORT_CHECKUP="$TEST/none" \
    NIRUX_REPORT_NOW="${RNOW:-$NOW}" FAKE_LOG="$TEST" sh "$SOURCE/nirux" report "$@"
}

# The text and the JSON of the week before.
run week --last > "$TEST/text"
check text "$TEST/text" '2026-W51'
check text "$TEST/text" 'Battery: 87% of design (-2 since last week), 312 cycles'
check text "$TEST/text" 'helium 30m CPU, reaper 15m CPU'
check text "$TEST/text" 'Modes: focus 2h 00m, meeting 30m'
check text "$TEST/text" 'WM restarts 1, WM crashes 0, bar crashes 1'
check text "$TEST/text" 'boot to desktop 40s'
if grep -q 99999 "$TEST/text"; then fail 'a day after the week was counted'; fi
run week --last --json > "$TEST/json"
python3 - "$TEST/json" <<'EOF' || fail 'the JSON is not what was expected'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["week"] == "2026-W51", d["week"]
assert d["battery"] == {"health_percent": 87, "change": -2, "cycles": 312}, d["battery"]
assert d["modes"] == {"focus": 7200, "meeting": 1800}, d["modes"]
assert d["power"]["top"][0] == {"program": "helium", "cpu_seconds": 1800, "wakeups": 100000}
assert d["power"]["top"][2]["program"] == "kitty__x_"
assert d["session"]["login_seconds"] == 40 and d["session"]["bar_crashes"] == 1
assert d["discord"] is True and len(d["lines"]) == 6
EOF
[ -f "$H/.local/state/nirux/report/week-2026-W51.json" ] || fail '--last did not keep the report'

# report.toml: discord = false is in the JSON, and stops the fallback post.
printf '[report]\nenabled = true\ndiscord = false # not this host\n' > "$H/.config/nirux/report.toml"
run week --last --json | grep -q '"discord":false' || fail 'discord = false is not in the JSON'
printf 'https://discord.invalid/api/webhooks/1/secret-token\n' > "$H/.config/nirux/weekly-report-webhook"
FAKE_SSH=255 run tick > "$TEST/out" 2>&1 || fail "tick failed: $(cat "$TEST/out")"
[ ! -e "$TEST/curl.args" ] || fail 'discord = false still posted'
rm -f "$H/.config/nirux/report.toml"

# Before Monday 09:30 a tick prepares the report but never posts.
RNOW=$(date -d '2026-12-21 08:30' +%s) FAKE_SSH=255 run tick > "$TEST/out" 2>&1 || fail "early tick failed: $(cat "$TEST/out")"
[ ! -e "$TEST/curl.args" ] || fail 'posted before 09:30'
# yggdrasil posted: silent, and remembered.
RNOW=$(date -d '2026-12-21 09:40' +%s) FAKE_SSH=0 run tick > "$TEST/out" 2>&1 || fail "tick failed: $(cat "$TEST/out")"
[ ! -e "$TEST/curl.args" ] || fail 'posted although yggdrasil did'
check ssh-args "$TEST/ssh.args" 'weekly-posted-2026-W52'
[ -e "$H/.local/state/nirux/report/posted-2026-W52" ] || fail 'the yggdrasil post was not remembered'
rm -f "$H/.local/state/nirux/report/posted-2026-W52"
# yggdrasil unreachable: this host posts its own report, once.
RNOW=$(date -d '2026-12-21 09:40' +%s) FAKE_SSH=255 run tick > "$TEST/out" 2>&1 || fail "fallback tick failed: $(cat "$TEST/out")"
check curl-body "$TEST/curl.body" 'fallback from .*yggdrasil unreachable'
check curl-body "$TEST/curl.body" 'Modes: focus 2h 00m'
check curl-stdin "$TEST/curl.stdin" 'url = "https://discord.invalid/api/webhooks/1/secret-token"'
if grep -q 'secret-token' "$TEST/curl.args"; then fail 'the webhook address was in the curl arguments'; fi
RNOW=$(date -d '2026-12-22 10:00' +%s) FAKE_SSH=255 run tick > "$TEST/out" 2>&1 || :
[ "$(grep -c . "$TEST/curl.args")" = 1 ] || fail 'the fallback posted twice in one week'
# yggdrasil up but did not post.
rm -f "$TEST/curl.args" "$TEST/curl.body"
RNOW=$(date -d '2026-12-28 09:45' +%s) FAKE_SSH=1 run tick > "$TEST/out" 2>&1 || fail "tick failed: $(cat "$TEST/out")"
check curl-body "$TEST/curl.body" 'yggdrasil did not post'
# A failed post is tried again later.
rm -f "$TEST/curl.args" "$H/.local/state/nirux/report/posted-2026-W53"
RNOW=$(date -d '2026-12-28 09:50' +%s) FAKE_SSH=255 FAKE_HTTP=500 run tick > "$TEST/out" 2>&1 || :
[ ! -e "$H/.local/state/nirux/report/posted-2026-W53" ] || fail 'a failed post was marked as posted'
# A test post uses its own marker, so it never stops the real one.
rm -f "$TEST/curl.args" "$TEST/curl.body" "$H/.local/state/nirux/report/posted-2026-W52"
FAKE_SSH=0 run fallback --test > "$TEST/out" 2>&1 || fail "fallback --test failed: $(cat "$TEST/out")"
check ssh-args "$TEST/ssh.args" 'weekly-posted-test-2026-W52'
[ ! -e "$H/.local/state/nirux/report/posted-2026-W52" ] || fail 'the test touched the real marker'
# Off: nothing at all.
printf '[report]\nenabled = false\n' > "$H/.config/nirux/report.toml"
rm -f "$TEST/curl.args"
RNOW=$(date -d '2027-01-04 10:00' +%s) FAKE_SSH=255 run tick > "$TEST/out" 2>&1 || :
[ ! -e "$TEST/curl.args" ] || fail 'enabled = false still posted'
[ ! -e "$H/.local/state/nirux/report/week-2027-W01.json" ] || fail 'enabled = false still made a report'

# No events, no samples, no battery: still a report.
rm -rf "$H/.local/state/nirux/events.log" "$P" "$TEST/sys/BAT0" "$H/.config/nirux/report.toml"
run week > "$TEST/empty" || fail 'a report without data failed'
check empty "$TEST/empty" 'Battery: none'
check empty "$TEST/empty" 'nothing sampled on battery'
check empty "$TEST/empty" 'no events recorded yet'

# Both install paths (a fresh install and the target installer of an update)
# write the Monday timer; 0.15.34 only had it in the first.
for f in src/71-lifecycle.sh src/50-release.sh; do
  grep -q '^  install_report_timer$' "$SOURCE/$f" || fail "$f does not install the report timer"
done

[ "$failures" = 0 ] || exit 1
echo 'report: ok'
