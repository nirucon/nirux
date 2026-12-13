#!/bin/sh
# shellcheck disable=SC2034 # variables are read by the sourced nirux functions
# The opt-in ddc extra (external monitor brightness over DDC/CI): nirux extras
# install ddc installs ddcutil, loads i2c-dev now and at boot, creates the i2c
# group, adds the user and writes a udev rule (or reuses the one ddcutil
# ships); uninstall undoes only what NIRUX added; doctor only hints until the
# user opted in, and doctor --fix repairs a half-done setup but never installs
# ddcutil by itself. Offline: the package manager, the group tools, modprobe,
# udevadm, /sys and /dev are fakes; nothing on the computer changes.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT
export HOME=$TEST/home NIRUX_PREFIX=$TEST/prefix NIRUX_SYSTEM_ROOT=$TEST/system NIRUX_TEST_AS_ROOT=1
export XDG_CONFIG_HOME=$HOME/.config XDG_STATE_HOME=$HOME/.local/state NIRUX_LIBRARY=1
export NIRUX_SYSFS_DRM=$TEST/sys/class/drm NIRUX_SYSFS_MODULE=$TEST/sys/module NIRUX_DEV=$TEST/dev
export NIRUX_SYSTEM_SNAPSHOT=0
mkdir -p "$HOME" "$NIRUX_SYSTEM_ROOT" "$TEST/bin" "$TEST/work" "$NIRUX_SYSFS_DRM" "$NIRUX_SYSFS_MODULE" "$NIRUX_DEV"
. "$SOURCE/nirux"
unset NIRUX_LIBRARY
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
WORK=$TEST/work
LOCKED=1
OS=debian
NIRUX_AUTO=0
SUDO_USER=alice
LOG=$TEST/log
: > "$LOG"
export LOG

# The group database: lines NAME:x:GID:MEMBERS in $TEST/group.
printf 'root:x:0:\nvideo:x:44:alice\n' > "$TEST/group"
cat > "$TEST/bin/getent" <<EOF
#!/bin/sh
[ "\$1" = group ] || exit 2
awk -F: -v g="\$2" '\$1 == g { print; f = 1 } END { exit !f }' "$TEST/group"
EOF
cat > "$TEST/bin/groupadd" <<EOF
#!/bin/sh
echo "groupadd \$*" >> "\$LOG"
for g; do :; done
echo "\$g:x:900:" >> "$TEST/group"
EOF
cat > "$TEST/bin/usermod" <<EOF
#!/bin/sh
echo "usermod \$*" >> "\$LOG"
awk -F: -v OFS=: -v g="\$2" -v u="\$3" '\$1 == g { \$4 = (\$4 == "" ? u : \$4 "," u) } { print }' "$TEST/group" > "$TEST/group.new"
mv "$TEST/group.new" "$TEST/group"
EOF
cat > "$TEST/bin/gpasswd" <<EOF
#!/bin/sh
echo "gpasswd \$*" >> "\$LOG"
awk -F: -v OFS=: -v g="\$3" -v u="\$2" '\$1 == g { n = split(\$4, m, ","); s = ""; for (i = 1; i <= n; i++) if (m[i] != u) s = s (s == "" ? "" : ",") m[i]; \$4 = s } { print }' "$TEST/group" > "$TEST/group.new"
mv "$TEST/group.new" "$TEST/group"
EOF
cat > "$TEST/bin/groupdel" <<EOF
#!/bin/sh
echo "groupdel \$*" >> "\$LOG"
awk -F: -v g="\$1" '\$1 != g' "$TEST/group" > "$TEST/group.new"
mv "$TEST/group.new" "$TEST/group"
EOF
cat > "$TEST/bin/modprobe" <<EOF
#!/bin/sh
echo "modprobe \$*" >> "\$LOG"
mkdir -p "$NIRUX_SYSFS_MODULE/i2c_dev"
EOF
cat > "$TEST/bin/udevadm" <<'EOF'
#!/bin/sh
echo "udevadm $*" >> "$LOG"
EOF
cat > "$TEST/bin/apt-get" <<EOF
#!/bin/sh
echo "apt-get \$*" >> "\$LOG"
case "\$*" in *'remove -y ddcutil'*) rm -f "$TEST/bin/ddcutil" ;; esac
EOF
chmod +x "$TEST/bin/"*
PATH=$TEST/bin:$PATH
# The package install NIRUX runs: ddcutil appears.
install_packages() {
  echo "install_packages $*" >> "$LOG"
  printf '#!/bin/sh\necho "ddcutil 2.1.4"\n' > "$TEST/bin/ddcutil"
  chmod +x "$TEST/bin/ddcutil"
}
screen() { mkdir -p "$NIRUX_SYSFS_DRM/$1"; printf '%s\n' "$2" > "$NIRUX_SYSFS_DRM/$1/status"; }
rule=$NIRUX_SYSTEM_ROOT/etc/udev/rules.d/60-nirux-i2c.rules
modules=$NIRUX_SYSTEM_ROOT/etc/modules-load.d/nirux-i2c-dev.conf

# 1. A laptop with only its own panel: doctor says nothing about DDC.
screen card0-eDP-1 connected
screen card0-HDMI-A-1 disconnected
[ -z "$(ddc_external_screens)" ] || fail 'a built-in or disconnected screen counted as external'
DOCTOR_FIXES=
ddc_doctor > "$TEST/out" || fail 'doctor failed without external screens'
[ ! -s "$TEST/out" ] || { cat "$TEST/out"; fail 'doctor spoke about DDC without an external screen'; }

# 2. An external monitor, nothing set up: a hint, no failure, nothing offered
# for doctor --fix (DDC is opt-in), and nothing installed.
screen card0-DP-2 connected
[ "$(ddc_external_screens)" = DP-2 ] || fail 'the external screen was not found'
ddc_doctor > "$TEST/out" || fail 'the DDC hint failed doctor'
grep -qx 'external monitor (DP-2): brightness over DDC/CI is off; opt in with nirux extras install ddc' "$TEST/out" ||
  { cat "$TEST/out"; fail 'the opt-in hint is missing'; }
[ -z "$DOCTOR_FIXES" ] || fail "doctor offered a fix without the opt-in: $DOCTOR_FIXES"
doctor_fix_one ddc > /dev/null 2>&1 && fail 'doctor --fix set up DDC without the opt-in'
[ ! -s "$LOG" ] || { cat "$LOG"; fail 'something was installed without the opt-in'; }
[ ! -e "$rule" ] && [ ! -e "$modules" ] && [ ! -e "$STATE/ddc" ] || fail 'files were written without the opt-in'
ddc_list_row | grep -q '^ddc  *distro  *-  *no$' || { ddc_list_row; fail 'the list row before the install'; }

# 3. Select is not how ddc is chosen.
(extras_command select ddc) > "$TEST/out" 2>&1 && fail 'extras select ddc succeeded'
grep -q 'nirux extras install ddc' "$TEST/out" || fail 'select ddc did not say how to install it'

# 4. nirux extras install ddc (no other extra: no nirux-core needed).
extras_command install ddc > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail 'extras install ddc failed'; }
grep -qx 'install_packages ddcutil' "$LOG" || fail 'ddcutil was not installed'
grep -qx 'modprobe i2c-dev' "$LOG" || fail 'i2c-dev was not loaded now'
grep -qx 'groupadd --system i2c' "$LOG" || fail 'the i2c group was not created'
grep -qx 'usermod -aG i2c alice' "$LOG" || fail 'the user was not added to the group'
grep -q 'udevadm control --reload-rules' "$LOG" || fail 'udev was not reloaded'
grep -qx 'i2c-dev' "$modules" && grep -q '^# NIRUX owner: ' "$modules" || fail 'the modules-load.d file is wrong'
grep -qx 'KERNEL=="i2c-\[0-9\]\*", GROUP="i2c", MODE="0660"' "$rule" && grep -q '^# NIRUX owner: ' "$rule" ||
  { cat "$rule"; fail 'the udev rule is wrong'; }
for item in 'package ddcutil' 'group i2c' 'member alice' modules rule; do
  grep -qxF "$item" "$STATE/ddc" || fail "the state does not record: $item"
done
grep -q 'is set up: ddcutil 2.1.4' "$TEST/out" || { cat "$TEST/out"; fail 'the install did not report'; }
grep -q 'Log out and in once so the i2c group applies' "$TEST/out" || fail 'the relogin note is missing'
ddc_list_row | grep -q '^ddc  *distro  *2.1.4  *yes$' || { ddc_list_row; fail 'the list row after the install'; }

# 5. Doctor after the install: ready once a node is accessible; a second
# install changes nothing.
: > "$NIRUX_DEV/i2c-3"; chmod 600 "$NIRUX_DEV/i2c-3"
DOCTOR_FIXES=
ddc_doctor > "$TEST/out" || { cat "$TEST/out"; fail 'doctor failed after the install'; }
grep -qx 'external monitor brightness (DDC/CI): ready (ddcutil 2.1.4)' "$TEST/out" || { cat "$TEST/out"; fail 'doctor ready line'; }
: > "$LOG"
before=$(cat "$STATE/ddc" "$rule" "$modules" | sha256sum)
extras_command install ddc > "$TEST/out" 2>&1 || fail 'a second install failed'
[ "$(cat "$STATE/ddc" "$rule" "$modules" | sha256sum)" = "$before" ] || fail 'a second install changed the files'
! grep -q 'install_packages\|groupadd\|usermod\|modprobe' "$LOG" || { cat "$LOG"; fail 'a second install repeated a step'; }
! grep -q 'Log out and in' "$TEST/out" || fail 'a second install asked for a relogin'

# 6. Half done (the rule removed, the module not loaded after a kernel
# change): doctor fails, offers ddc, and doctor --fix repairs it.
rm -f "$rule"; rm -rf "$NIRUX_SYSFS_MODULE/i2c_dev"
DOCTOR_FIXES=
ddc_doctor > "$TEST/out" && fail 'doctor passed a half-done setup'
grep -qx 'external monitor brightness (DDC/CI): set up incomplete, missing: module rule' "$TEST/out" || { cat "$TEST/out"; fail 'doctor missing line'; }
[ "$DOCTOR_FIXES" = ddc ] || fail "doctor did not offer the repair: $DOCTOR_FIXES"
doctor_fix_text ddc | grep -q 'module rule' || fail 'the fix text does not name what is missing'
distro() { say debian; }
: > "$LOG"
doctor_fix_one ddc > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail 'doctor --fix could not repair'; }
[ -f "$rule" ] && [ -d "$NIRUX_SYSFS_MODULE/i2c_dev" ] || fail 'the repair left something missing'
! grep -q install_packages "$LOG" || fail 'the repair reinstalled a present package'
[ -z "$(ddc_missing)" ] || fail "still missing after the repair: $(ddc_missing)"

# 7. The nightly update never sets it up.
NIRUX_AUTO=1
ddc_apply | grep -q 'does not set up DDC/CI' || fail 'the nightly update did not refuse'
NIRUX_AUTO=0

# 8. uninstall undoes what NIRUX added: files, membership, the group it made
# (now empty) and the package it installed. --purge alone is accepted.
: > "$LOG"
extras_command uninstall ddc --purge > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail 'extras uninstall ddc failed'; }
[ ! -e "$rule" ] && [ ! -e "$modules" ] && [ ! -e "$STATE/ddc" ] || fail 'uninstall left files'
grep -qx 'gpasswd -d alice i2c' "$LOG" || fail 'the user stayed in the group'
grep -qx 'groupdel i2c' "$LOG" || fail 'the group NIRUX created stayed'
grep -q 'apt-get remove -y ddcutil' "$LOG" || fail 'the package NIRUX installed stayed'
! grep -q '^i2c:' "$TEST/group" || fail 'the group is still there'
extras_command uninstall ddc | grep -q 'nothing to remove' || fail 'a second uninstall did not say there is nothing'

# 9. What was there before stays: ddcutil installed, an i2c group with other
# members, and the rule ddcutil ships (60-ddcutil-i2c.rules) reused.
printf '#!/bin/sh\necho "ddcutil 1.4.1"\n' > "$TEST/bin/ddcutil"; chmod +x "$TEST/bin/ddcutil"
printf 'i2c:x:901:bob\n' >> "$TEST/group"
mkdir -p "$NIRUX_SYSTEM_ROOT/usr/lib/udev/rules.d"
printf 'KERNEL=="i2c-[0-9]*", GROUP="i2c", MODE="0660"\n' > "$NIRUX_SYSTEM_ROOT/usr/lib/udev/rules.d/60-ddcutil-i2c.rules"
: > "$LOG"
extras_command install ddc > "$TEST/out" 2>&1 || { cat "$TEST/out"; fail 'install over an existing setup failed'; }
grep -q 'using the i2c rule the system ships' "$TEST/out" || fail 'the shipped rule was not reused'
[ ! -e "$rule" ] || fail 'a NIRUX rule was written beside the shipped one'
! grep -q 'install_packages\|groupadd' "$LOG" || { cat "$LOG"; fail 'an existing package or group was installed again'; }
! grep -qx 'package ddcutil' "$STATE/ddc" && ! grep -qx 'group i2c' "$STATE/ddc" || fail 'the state claims what was there before'
grep -qx 'member alice' "$STATE/ddc" || fail 'the membership was not recorded'
: > "$LOG"
extras_command uninstall ddc > "$TEST/out" 2>&1 || fail 'uninstall over an existing setup failed'
! grep -q 'groupdel\|apt-get' "$LOG" || { cat "$LOG"; fail 'uninstall removed what was there before'; }
[ -x "$TEST/bin/ddcutil" ] || fail 'the earlier ddcutil was removed'
grep -q '^i2c:x:901:bob$' "$TEST/group" || fail 'the earlier group or its members changed'
[ -f "$NIRUX_SYSTEM_ROOT/usr/lib/udev/rules.d/60-ddcutil-i2c.rules" ] || fail 'the shipped rule was removed'

# 10. Set up outside NIRUX: doctor says ready, without the opt-in.
DOCTOR_FIXES=
ddc_doctor > "$TEST/out"
grep -qx 'external monitor brightness (DDC/CI): ready (DP-2; set up outside NIRUX)' "$TEST/out" || { cat "$TEST/out"; fail 'outside setup line'; }
[ -z "$DOCTOR_FIXES" ] || fail 'doctor offered a fix for a setup outside NIRUX'

echo 'ddc: ok (opt-in extra, doctor hint and repair, uninstall keeps what was there)'
