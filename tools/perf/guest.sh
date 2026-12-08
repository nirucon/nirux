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
    env=
    if [ -f "$S/release/.suite" ]; then
      # The candidate's release files (tools/perf/candidate.sh) stand in for
      # the published release of its version: a curl first on PATH serves
      # them and passes every other URL to the real curl. They are not
      # signed, and the update core would download past curl.
      # (Not under /run: a tmpfs that may be mounted noexec.)
      mkdir -p /var/lib/nirux-perf/bin
      cat > /var/lib/nirux-perf/bin/curl <<'CURL'
#!/bin/sh
url= out= prev=
for a in "$@"; do
  case "$prev" in -o|--output) out=$a ;; esac
  case "$a" in https://github.com/nirucon/nirux/releases/download/v*) url=$a ;; esac
  prev=$a
done
if [ -n "$url" ]; then
  u=${url%%\?*}; f=${u##*/}; v=${u#*/releases/download/v}; v=${v%%/*}
  if [ "$v" = "$(cat /run/nirux-perf/release/.suite)" ]; then
    echo "$f" >> /run/nirux-perf/served.log
    [ -f "/run/nirux-perf/release/$f" ] || exit 22
    if [ -n "$out" ]; then cp "/run/nirux-perf/release/$f" "$out"; else cat "/run/nirux-perf/release/$f"; fi
    exit 0
  fi
fi
exec /usr/bin/curl "$@"
CURL
      chmod 755 /var/lib/nirux-perf/bin/curl
      env='PATH=/var/lib/nirux-perf/bin:$PATH NIRUX_SIGNATURES=warn NIRUX_CORE=off NIRUX_MIRROR=none'
    fi
    su - niru -c "cd ~/Git/nirux && $env NIRUX_SUDO_PASSWORD='$pw' ./nirux install --browser none --localsend no" \
      < /dev/null > "$S/install.log" 2>&1
    echo $? > "$S/install.rc"
    # Experiments (tools/perf/gate.sh --before FILE): change the installed
    # system before it is measured, as root.
    [ ! -f "$S/before.sh" ] || sh "$S/before.sh" > "$S/before.log" 2>&1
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
