#!/bin/sh
# The NIRUX performance gate: install this checkout in the x240-class VM,
# boot it RUNS times (after one warm-up boot), and compare the median of each
# metric with tools/perf/baseline.json. Exit 0 passed, 1 regressed, 2 broken.
#
#   tools/perf/gate.sh [--runs N] [--update-baseline] [--keep] [--no-compare]
#                      [--before SCRIPT] [--after SCRIPT]
# --before runs SCRIPT as root in the VM after the install, before the
# measurements (to try a change of an installed program; never for a
# release); --after runs SCRIPT as root after each measurement (diagnostics).
# Their output is in the work folder, which is then kept.
#
# Run it on othala (KVM, docker); nirurel suite --perf runs it there over SSH.
# The first run builds the base image (tools/perf/base-image.sh, 20 to 30
# min); later runs take 10 to 15 min. See docs/manual/17-development-and-maintenance.md.
set -eu
# shellcheck source=tools/perf/lib.sh
. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"
RUNS=3 UPDATE=0 KEEP=0 COMPARE=1 AFTER='' BEFORE=''
while [ $# -gt 0 ]; do
  case "$1" in
    --runs) RUNS=${2:?--runs needs a number}; shift ;;
    --update-baseline) UPDATE=1 ;;
    --keep) KEEP=1 ;;
    --no-compare) COMPARE=0 ;;
    --after) AFTER=${2:?--after needs a script}; KEEP=1; shift ;;
    --before) BEFORE=${2:?--before needs a script}; KEEP=1; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
# Until the comparison, any failure (set -e included) is a broken setup, not
# a regression: exit 2, so nirurel does not report "regressed".
PHASE=setup
trap 'rc=$?; [ "$PHASE" = compare ] || [ "$rc" = 0 ] || exit 2' EXIT
trap 'exit 2' INT TERM
perf_need qemu-system-x86_64 qemu-img systemd-run git cargo
BASELINE=$PERF_HERE/baseline.json
SUITE=$(sed -n 's/^suite //p' "$PERF_REPO/manifest")
sh "$PERF_REPO/tools/build.sh" --check >/dev/null || { echo 'run tools/build.sh first' >&2; exit 2; }
PROBE=$(perf_probe) || exit 2
# The base image and its login password belong together: without the
# password the gate cannot log in, so a lone image is built again.
if [ ! -f "$PERF_BASE" ]; then
  sh "$PERF_HERE/base-image.sh" || exit 2
elif [ ! -s "$PERF_DIR/pw" ]; then
  perf_say "$PERF_DIR/pw is missing; building the base image again"
  sh "$PERF_HERE/base-image.sh" --force || exit 2
fi

W=$(mktemp -d "$PERF_DIR/run.XXXXXX")
# shellcheck disable=SC2317 # called from the traps
cleanup() { [ "$KEEP" = 1 ] || rm -rf "$W"; }
trap 'cleanup; exit 2' INT TERM
trap 'rc=$?; cleanup; [ "$PHASE" = compare ] || [ "$rc" = 0 ] || exit 2' EXIT
S=$W/share
mkdir -p "$S/nirux" "$W/runs"
perf_say "NIRUX $SUITE from $PERF_REPO (work dir $W)"
# The checkout as it is: tracked and new files, with uncommitted changes (a
# copy that nirurel sent from another host is not a git work tree).
if git -C "$PERF_REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  (cd "$PERF_REPO" && git ls-files -z -c -o --exclude-standard | grep -zv '^tools/perf/probe/target/' |
    xargs -0 tar -cf - --no-recursion) | tar -xf - -C "$S/nirux"
else
  tar -C "$PERF_REPO" --exclude=./tools/perf/probe/target -cf - . | tar -xf - -C "$S/nirux"
fi
sh "$PERF_HERE/candidate.sh" "$S/release" || exit 2
cp "$PERF_HERE/guest.sh" "$S/guest.sh"
cp "$PROBE" "$S/nirux-perf"
cp "$PERF_DIR/pw" "$S/pw"
[ -z "$AFTER" ] || cp "$AFTER" "$S/after.sh"
[ -z "$BEFORE" ] || cp "$BEFORE" "$S/before.sh"
qemu-img create -q -f qcow2 -b "$PERF_BASE" -F qcow2 "$W/disk.qcow2"

perf_say 'installing the checkout in the VM'
echo install > "$S/mode"
start=$(date +%s)
perf_boot "$W/disk.qcow2" "$S" user 2400 || :
if [ "$(cat "$S/install.rc" 2>/dev/null)" != 0 ]; then
  tail -30 "$S/install.log" 2>/dev/null; tail -10 "$S/guest.log" 2>/dev/null
  echo 'performance gate: the checkout did not install in the VM' >&2; KEEP=1; exit 2
fi
perf_say "installed in $(( $(date +%s) - start )) s"

i=0
while [ "$i" -le "$RUNS" ]; do
  what="run $i of $RUNS"; [ "$i" = 0 ] && what='warm-up boot'
  perf_say "$what"
  echo measure > "$S/mode"
  perf_boot "$W/disk.qcow2" "$S" none 900 || :
  if [ "$(cat "$S/probe.rc" 2>/dev/null)" != 0 ] || [ ! -s "$S/result.json" ]; then
    tail -20 "$S/probe.log" 2>/dev/null
    echo "performance gate: the probe failed ($what); see $W" >&2; KEEP=1; exit 2
  fi
  [ "$i" = 0 ] || mv "$S/result.json" "$W/runs/$i.json"
  cp "$S/probe.log" "$W/runs/probe-$i.log"
  [ ! -f "$S/after.log" ] || mv "$S/after.log" "$W/runs/after-$i.log"
  i=$((i + 1))
done

"$S/nirux-perf" summarize "$W"/runs/[0-9]*.json > "$W/result.json"
mkdir -p "$PERF_DIR/results"
cp "$W/result.json" "$PERF_DIR/results/$SUITE-$(date +%Y%m%d-%H%M).json"
cp "$W/result.json" "$PERF_DIR/last-result.json"
if [ "$UPDATE" = 1 ] && [ -n "$BEFORE" ]; then
  echo 'performance gate: no baseline from a run with --before' >&2; exit 2
fi
if [ "$UPDATE" = 1 ]; then
  old=; [ -f "$BASELINE" ] && old="--old $BASELINE"
  # shellcheck disable=SC2086
  "$S/nirux-perf" baseline "$W/result.json" --suite "$SUITE" $old > "$W/baseline.json"
  mv -f "$W/baseline.json" "$BASELINE"
  perf_say "baseline written: $BASELINE"
fi
if [ "$COMPARE" != 1 ] || [ ! -f "$BASELINE" ]; then cat "$W/result.json"; exit 0; fi
rc=0
PHASE=compare
"$S/nirux-perf" compare "$BASELINE" "$W/result.json" || rc=$?
perf_say "result: $PERF_DIR/last-result.json"
exit "$rc"
