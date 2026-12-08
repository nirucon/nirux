#!/bin/sh
# Build the base image of the performance gate: Void Linux installed by
# niruboot (laptop, unencrypted, the NIRUX boot look) into a 24 GiB disk, a
# small boot service that runs the gate's job from a host share, and the
# released NIRUX installed on it (so a gate run only updates to the
# candidate). Kept in $NIRUX_PERF_DIR (default /var/tmp/nirux-perf).
#
#   tools/perf/base-image.sh [--force] [--release vX.Y.Z]
#
# Needs docker (the installer runs privileged in the Void container, the same
# way niruboot's own VM test does), qemu-system-x86_64, OVMF, KVM and network.
# niruboot comes from ~/Projects/niruboot or NIRUX_PERF_NIRUBOOT, else from
# GitHub.
set -eu
# shellcheck source=tools/perf/lib.sh
. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"
FORCE=0 RELEASE=
while [ $# -gt 0 ]; do
  case "$1" in
    --force) FORCE=1 ;;
    --release) RELEASE=${2:?--release needs a tag}; shift ;;
    *) perf_die "unknown argument: $1" ;;
  esac
  shift
done
perf_need docker qemu-system-x86_64 qemu-img systemd-run git curl
[ "$FORCE" = 1 ] || [ ! -f "$PERF_BASE" ] || { perf_say "base image exists: $PERF_BASE (--force builds it again)"; exit 0; }
mkdir -p "$PERF_DIR"
W=$(mktemp -d "$PERF_DIR/base-build.XXXXXX")
KEEP_W=0
trap '[ "$KEEP_W" = 1 ] || rm -rf "$W"' EXIT INT TERM
mkdir -p "$W/share"

# Every image has its own throwaway password; the gate types it at the login.
[ -s "$PERF_DIR/pw" ] || { tr -dc 'a-z0-9' < /dev/urandom | head -c 12 > "$PERF_DIR/pw"; chmod 600 "$PERF_DIR/pw"; }
cp "$PERF_DIR/pw" "$W/pw"

nb=${NIRUX_PERF_NIRUBOOT:-$HOME/Projects/niruboot/niruboot}
if [ -f "$nb" ]; then cp "$nb" "$W/niruboot"
else curl -fsSL https://raw.githubusercontent.com/nirucon/niruboot/main/niruboot -o "$W/niruboot"; fi
# /proc/swaps is not namespaced: a privileged container's swapoff -a would
# switch off the swap of the machine running the gate.
sed -i 's/swapoff -a/: swapoff -a/' "$W/niruboot"

cat > "$W/perf-service" <<'EOF'
#!/bin/sh
# NIRUX performance gate (tools/perf in the nirux repo): run the job on the
# host share when the VM has one, then stay up so runit does not repeat it.
exec 2>&1
modprobe -q 9pnet_virtio 2>/dev/null || :
modprobe -q 9p 2>/dev/null || :
mkdir -p /run/nirux-perf
if mount -t 9p -o trans=virtio,version=9p2000.L,msize=524288 perf /run/nirux-perf 2>/dev/null &&
   [ -f /run/nirux-perf/guest.sh ]; then
  sh /run/nirux-perf/guest.sh >> /run/nirux-perf/guest.log 2>&1
fi
exec sleep infinity
EOF

perf_say 'installing Void with niruboot (privileged Void container, 10 to 20 min)'
truncate -s 24G "$W/disk.img"
docker run --rm --privileged --network host -v /dev:/dev -v "$W:/w" \
  -e NIRUBOOT_FORM=laptop -e NIRUBOOT_HOSTNAME=x240 -e NIRUBOOT_ENCRYPT=no \
  -e NIRUBOOT_PASSWORD_FILE=/w/pw -e NIRUBOOT_LUKS_PASSWORD_FILE=/w/pw \
  -e NIRUBOOT_YES=1 -e NIRUBOOT_NO_NVRAM=1 -e NIRUBOOT_SPLASH=yes -e NIRUBOOT_SCREEN=1366x768 \
  ghcr.io/void-linux/void-glibc-full:latest sh -c '
    exec > /w/container.log 2>&1
    set -ex
    xbps-install -Syu xbps >/dev/null && xbps-install -Syu >/dev/null && xbps-install -y bash curl util-linux btrfs-progs >/dev/null
    loop=$(losetup -fP --show /w/disk.img)
    trap "set +e; umount -R /mnt 2>/dev/null; losetup -d $loop" EXIT
    rc=0; NIRUBOOT_DISK=$loop bash /w/niruboot > /w/niruboot.out 2>&1 < /dev/null || rc=$?
    echo "niruboot exit $rc"
    cp /tmp/niruboot.log /w/install.log 2>/dev/null || :
    [ "$rc" = 0 ] || exit "$rc"
    mount -o subvol=@ "${loop}p3" /mnt
    mkdir -p /mnt/etc/sv/nirux-perf
    install -m 755 /w/perf-service /mnt/etc/sv/nirux-perf/run
    ln -sf /etc/sv/nirux-perf /mnt/etc/runit/runsvdir/default/nirux-perf
    umount /mnt' ||
  { KEEP_W=1; tail -n 40 "$W/container.log" "$W/install.log" 2>/dev/null || :; perf_die "niruboot failed (see $W)"; }

perf_say 'converting to qcow2'
qemu-img convert -O qcow2 "$W/disk.img" "$W/base.qcow2"
rm -f "$W/disk.img"

# NIRUX: the newest release, from its git tag, the way ~/install-nirux does it.
NIRUX_GIT=https://github.com/nirucon/nirux
if [ -z "$RELEASE" ]; then
  RELEASE=$(git ls-remote --tags --refs --sort=-v:refname "$NIRUX_GIT" 'v[0-9]*' | head -n 1 | sed 's|.*refs/tags/||')
fi
[ -n "$RELEASE" ] || perf_die 'no NIRUX release tag found'
perf_say "installing NIRUX $RELEASE in the image"
git clone -q --depth 1 --branch "$RELEASE" "$NIRUX_GIT" "$W/share/nirux" 2>/dev/null ||
  perf_die "could not clone NIRUX $RELEASE"
rm -rf "$W/share/nirux/.git"
cp "$PERF_HERE/guest.sh" "$W/share/guest.sh"
cp "$W/pw" "$W/share/pw"
echo install > "$W/share/mode"
perf_boot "$W/base.qcow2" "$W/share" user 3600 || :
[ "$(cat "$W/share/install.rc" 2>/dev/null)" = 0 ] ||
  { tail -30 "$W/share/install.log" 2>/dev/null; tail -20 "$W/share/guest.log" 2>/dev/null; perf_die 'NIRUX did not install in the image'; }
mv -f "$W/base.qcow2" "$PERF_BASE"
echo "$RELEASE $(date -u +%Y-%m-%dT%H:%MZ)" > "$PERF_DIR/base.info"
perf_say "base image ready: $PERF_BASE (NIRUX $RELEASE)"
