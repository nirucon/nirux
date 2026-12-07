#!/bin/sh
# Variables read by the sourced nirux library:
# shellcheck disable=SC2034
# The btrfs snapshot before package changes (system_snapshot in
# src/10-packages.sh): only on a root file system niruboot made (btrfs with
# @snapshots at /.snapshots, no snapper), once per run, the newest three
# NIRUX snapshots kept. findmnt and btrfs are fakes; nothing real is touched.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export NIRUX_SNAPSHOT_ROOT=$TEST/root LOG=$TEST/log FS=btrfs OPTS='rw,noatime,compress=zstd:3,subvolid=258,subvol=/@snapshots'
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin" "$NIRUX_SNAPSHOT_ROOT/.snapshots"
cat > "$TEST/bin/findmnt" <<'EOF'
#!/bin/sh
case "$*" in
  *"-o FSTYPE --mountpoint $NIRUX_SNAPSHOT_ROOT") printf '%s\n' "$FS" ;;
  *"-o FSTYPE --mountpoint ${NIRUX_SNAPSHOT_ROOT%/}/.snapshots") printf 'btrfs\n' ;;
  *"-o OPTIONS --mountpoint ${NIRUX_SNAPSHOT_ROOT%/}/.snapshots") printf '%s\n' "$OPTS" ;;
  *) exit 1 ;;
esac
EOF
cat > "$TEST/bin/btrfs" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$LOG"
[ "${BTRFS_FAIL:-0}" = 0 ] || exit 1
case "$1 $2" in
  'subvolume snapshot') mkdir "$5" ;;
  'subvolume delete') rmdir "$3" ;;
esac
EOF
chmod +x "$TEST/bin/findmnt" "$TEST/bin/btrfs"
export PATH="$TEST/bin:$PATH"
NIRUX_LIBRARY=1
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
S=$NIRUX_SNAPSHOT_ROOT/.snapshots
count() { find "$S" -mindepth 1 -maxdepth 1 -name 'nirux-*' | wc -l; }
again() { SYSTEM_SNAPSHOT_TAKEN=0; : > "$LOG"; }

# Older NIRUX snapshots, and one snapper made (never touched).
for t in 20260101-000001 20260102-000001 20260103-000001; do mkdir "$S/nirux-$t-packages"; done
mkdir "$S/1"
again
system_snapshot packages > "$TEST/out"
grep -q '^subvolume snapshot -r ' "$LOG" || fail 'no snapshot taken'
grep -q "Snapshot of the system before the package change: $S/nirux-" "$TEST/out" || fail 'not reported'
[ "$(count)" = 3 ] || fail "expected the newest 3 NIRUX snapshots, found $(count)"
[ ! -e "$S/nirux-20260101-000001-packages" ] || fail 'the oldest was kept'
[ -d "$S/nirux-20260103-000001-packages" ] || fail 'a newer one was removed'
[ -d "$S/1" ] || fail 'a snapshot NIRUX did not make was removed'
printf 'PASS: a snapshot before the change, the newest three kept\n'

: > "$LOG"
system_snapshot packages >/dev/null
[ ! -s "$LOG" ] || fail 'a second snapshot in the same run'
printf 'PASS: once per run\n'

again; (export FS=ext4; system_snapshot packages >/dev/null)
[ ! -s "$LOG" ] || fail 'a snapshot on ext4'
again; (export OPTS='rw,subvolid=5,subvol=/'; system_snapshot packages >/dev/null)
[ ! -s "$LOG" ] || fail 'a snapshot without @snapshots'
again; mkdir -p "$NIRUX_SYSTEM_ROOT/etc/snapper/configs"; : > "$NIRUX_SYSTEM_ROOT/etc/snapper/configs/root"
system_snapshot packages >/dev/null
[ ! -s "$LOG" ] || fail 'a snapshot beside snapper'
rm -rf "$NIRUX_SYSTEM_ROOT/etc/snapper"
again; (export NIRUX_SYSTEM_SNAPSHOT=0; system_snapshot packages >/dev/null)
[ ! -s "$LOG" ] || fail 'NIRUX_SYSTEM_SNAPSHOT=0 still took one'
again; (NIRUX_AUTO=1; system_snapshot packages >/dev/null)
[ ! -s "$LOG" ] || fail 'the nightly user step took one (it changes no packages)'
printf 'PASS: nothing elsewhere, beside snapper, or when turned off\n'

again
(export BTRFS_FAIL=1; system_snapshot packages) > "$TEST/out" 2> "$TEST/err" || fail 'a failed snapshot stopped the change'
grep -q 'no btrfs snapshot could be taken' "$TEST/err" || fail 'a failed snapshot did not warn'
printf 'PASS: a failed snapshot warns and the change goes on\n'
echo 'system-snapshot: ok'
