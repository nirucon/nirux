#!/bin/sh
# Runs inside the performance VM at boot, as root, from the host share
# (/run/nirux-perf). The host writes the job into mode:
#   install  copy the nirux tree in the share to ~niru/Git/nirux and run
#            nirux install from it (needs the VM's network)
#   measure  run the probe: greeter, login, session, idle, launcher, panel
# Either way the machine powers off at the end, which ends the host's boot.
S=/run/nirux-perf
mode=$(cat "$S/mode" 2>/dev/null)
echo "== $(date -u +%H:%M:%S) boot $(cut -d' ' -f1 /proc/uptime) s, job: ${mode:-none}"
case "$mode" in
  install)
    rm -f "$S/install.rc"
    rm -rf /home/niru/Git/nirux
    mkdir -p /home/niru/Git
    cp -R "$S/nirux" /home/niru/Git/nirux
    chown -R niru:niru /home/niru/Git
    i=0
    while ! ip route 2>/dev/null | grep -q '^default'; do
      i=$((i + 1)); [ "$i" -gt 90 ] && break; sleep 1
    done
    pw=$(cat "$S/pw")
    su - niru -c "cd ~/Git/nirux && NIRUX_SUDO_PASSWORD='$pw' ./nirux install --browser none --localsend no" \
      < /dev/null > "$S/install.log" 2>&1
    echo $? > "$S/install.rc"
    ;;
  measure)
    rm -f "$S/probe.rc" "$S/result.json"
    "$S/nirux-perf" probe --password-file "$S/pw" --out "$S/result.json" > "$S/probe.log" 2>&1
    echo $? > "$S/probe.rc"
    # Diagnostics (tools/perf/gate.sh --after FILE): run in the settled
    # session after the measurement, as root.
    [ ! -f "$S/after.sh" ] || sh "$S/after.sh" > "$S/after.log" 2>&1
    ;;
  shell)
    # Debugging: leave the machine running.
    exit 0 ;;
esac
sync
poweroff
