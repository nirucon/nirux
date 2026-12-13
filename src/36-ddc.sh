# ── ddc: external monitor brightness over DDC/CI (an opt-in extra) ────────
# `nirux extras install ddc` sets up what niructl brightness needs to dim an
# external monitor: the distribution's ddcutil, the i2c-dev kernel module
# (now and at every boot) and read/write access to /dev/i2c-* for the user
# (the i2c group and a udev rule, unless the ddcutil package already ships a
# rule for that group). Nothing of this is installed by default, not by
# nirux install, nirux update or a plain nirux doctor --fix: only once the
# user asked for it, and then doctor --fix may repair a half-done setup.
#
# ddc is a distribution package, not a NIRUX release, so the manifest pins
# nothing and nirux-core does not know it: the shell handles the name before
# the extras commands reach the core. $STATE/ddc remembers what NIRUX added,
# one item per line, so uninstall undoes exactly that:
#   package ddcutil   NIRUX installed the package (it was not there before)
#   group i2c         NIRUX created the group
#   member USER       NIRUX added USER to the group
#   modules           NIRUX wrote the modules-load.d file
#   rule              NIRUX wrote its udev rule
# The file existing is the opt-in.
DDC_PACKAGE=ddcutil
DDC_GROUP=i2c
DDC_MODULES_FILE=/etc/modules-load.d/nirux-i2c-dev.conf
DDC_RULE_FILE=/etc/udev/rules.d/60-nirux-i2c.rules
ddc_state() { say "$STATE/ddc"; }
ddc_opted_in() { [ -f "$(ddc_state)" ]; }
ddc_recorded() { [ -f "$(ddc_state)" ] && grep -qxF "$1" "$(ddc_state)"; }
ddc_user() { say "${SUDO_USER:-$(id -un)}"; }
# The connected screens that are not built in (eDP, LVDS, DSI), by
# connector name. NIRUX_SYSFS_DRM replaces /sys/class/drm in tests.
ddc_external_screens() {
  for des_conn in "${NIRUX_SYSFS_DRM:-/sys/class/drm}"/card*-*; do
    [ -f "$des_conn/status" ] || continue
    [ "$(cat "$des_conn/status" 2>/dev/null)" = connected ] || continue
    des_name=${des_conn##*/}
    des_name=${des_name#card*-}
    case "$des_name" in eDP*|LVDS*|DSI*|Writeback*|Virtual*) continue ;; esac
    say "$des_name"
  done
}
ddc_package_present() {
  if [ -n "$NIRUX_PACKAGE_QUERY" ]; then "$NIRUX_PACKAGE_QUERY" "$DDC_PACKAGE"; return; fi
  command -v ddcutil >/dev/null 2>&1
}
ddc_version() {
  command -v ddcutil >/dev/null 2>&1 || return 1
  ddcutil --version 2>/dev/null | awk 'NF {print $NF; exit}'
}
# Loaded as a module or built into the kernel; NIRUX_SYSFS_MODULE replaces
# /sys/module in tests.
ddc_module_loaded() { [ -d "${NIRUX_SYSFS_MODULE:-/sys/module}/i2c_dev" ]; }
# The i2c device nodes; NIRUX_DEV replaces /dev in tests.
ddc_nodes() {
  for dn_node in "${NIRUX_DEV:-/dev}"/i2c-*; do [ -e "$dn_node" ] && say "$dn_node"; done
  return 0
}
# This process may open an i2c node for reading and writing.
ddc_access() {
  for da_node in $(ddc_nodes); do
    [ -r "$da_node" ] && [ -w "$da_node" ] && return 0
  done
  return 1
}
ddc_group_exists() { getent group "$DDC_GROUP" >/dev/null 2>&1; }
ddc_member() {
  getent group "$DDC_GROUP" 2>/dev/null | awk -F: -v u="$1" '{ n = split($4, m, ","); for (i = 1; i <= n; i++) if (m[i] == u) f = 1 } END { exit !f }'
}
# A udev rule the distribution or the ddcutil package ships that already
# gives the i2c group the device nodes (ddcutil's 60-ddcutil-i2c.rules on
# some distributions). Prints the first; NIRUX's own rule does not count.
ddc_shipped_rule() {
  for dsr_dir in "$ROOT/etc/udev/rules.d" "$ROOT/usr/lib/udev/rules.d" "$ROOT/lib/udev/rules.d"; do
    for dsr_file in "$dsr_dir"/*.rules; do
      [ -f "$dsr_file" ] || continue
      [ "$dsr_file" != "$ROOT$DDC_RULE_FILE" ] || continue
      grep -q 'i2c-' "$dsr_file" 2>/dev/null && grep -q "GROUP=\"$DDC_GROUP\"" "$dsr_file" 2>/dev/null || continue
      say "$dsr_file"
      return 0
    done
  done
  return 1
}
# What is missing from a setup the user opted in to, as words (empty: done).
ddc_missing() {
  dm_missing=
  ddc_package_present || dm_missing="$dm_missing ddcutil"
  [ -f "$ROOT$DDC_MODULES_FILE" ] || dm_missing="$dm_missing boot-module"
  ddc_module_loaded || dm_missing="$dm_missing module"
  ddc_group_exists || dm_missing="$dm_missing group"
  ddc_group_exists && ! ddc_member "$(ddc_user)" && dm_missing="$dm_missing membership"
  if [ ! -f "$ROOT$DDC_RULE_FILE" ] && ! ddc_shipped_rule >/dev/null; then dm_missing="$dm_missing rule"; fi
  say "${dm_missing# }"
}
ddc_record() {
  dr_state=$(ddc_state)
  mkdir -p "$STATE"
  [ -f "$dr_state" ] || : > "$dr_state"
  grep -qxF "$1" "$dr_state" || say "$1" >> "$dr_state"
}
# Set up (or repair) the extra. Idempotent: a second run changes nothing.
ddc_apply() {
  [ "$NIRUX_AUTO" != 1 ] || { say 'ddc: the nightly update does not set up DDC/CI; run nirux extras install ddc'; return 0; }
  [ -n "${OS:-}" ] || OS=$(distro)
  [ "${LOCKED:-0}" = 1 ] || lock
  # The opt-in is written first: an interrupted setup is one doctor --fix
  # can finish.
  ddc_record "# nirux extras: ddc"
  da_user=$(ddc_user)
  if ! ddc_package_present; then
    install_packages "$DDC_PACKAGE" || die 'ddcutil could not be installed'
    ddc_package_present || die 'ddcutil is still missing after the package install'
    ddc_record "package $DDC_PACKAGE"
  fi
  { say "# NIRUX owner: $PREFIX"; say '# i2c-dev gives ddcutil the /dev/i2c-* nodes (nirux extras install ddc)'; say 'i2c-dev'; } > "$WORK/ddc-modules"
  write_system "$ROOT$DDC_MODULES_FILE" "$WORK/ddc-modules"
  ddc_record modules
  if ! ddc_module_loaded; then
    as_root modprobe i2c-dev 2>/dev/null || say 'ddc: could not load i2c-dev now; it loads at the next start'
  fi
  if ! ddc_group_exists; then
    as_root groupadd --system "$DDC_GROUP" || die "could not create the $DDC_GROUP group"
    ddc_record "group $DDC_GROUP"
  fi
  da_relogin=0
  if [ -n "$da_user" ] && [ "$da_user" != root ] && ! ddc_member "$da_user"; then
    as_root usermod -aG "$DDC_GROUP" "$da_user" || die "could not add $da_user to the $DDC_GROUP group"
    ddc_record "member $da_user"
    da_relogin=1
  fi
  if da_shipped=$(ddc_shipped_rule); then
    say "ddc: using the i2c rule the system ships ($da_shipped)"
    remove_system "$ROOT$DDC_RULE_FILE"
  else
    { say "# NIRUX owner: $PREFIX"; say "# The $DDC_GROUP group may read and write the i2c nodes for DDC/CI (nirux extras install ddc)"
      say "KERNEL==\"i2c-[0-9]*\", GROUP=\"$DDC_GROUP\", MODE=\"0660\""; } > "$WORK/ddc-rule"
    write_system "$ROOT$DDC_RULE_FILE" "$WORK/ddc-rule"
    ddc_record rule
  fi
  as_root udevadm control --reload-rules >/dev/null 2>&1 || :
  as_root udevadm trigger --subsystem-match=i2c-dev --action=change >/dev/null 2>&1 || :
  say "External monitor brightness (DDC/CI) is set up: ddcutil $(ddc_version || :), i2c-dev now and at boot, $DDC_GROUP access for ${da_user:-you}."
  if ! ddc_access; then
    if [ "$da_relogin" = 1 ] || ! id -nG 2>/dev/null | tr ' ' '\n' | grep -qx "$DDC_GROUP"; then
      say "Log out and in once so the $DDC_GROUP group applies; until then niructl brightness lists only the built-in screen."
    fi
  fi
  say 'Check it with: ddcutil detect; niructl brightness list'
}
# Undo what NIRUX added; a package that was there before stays.
ddc_remove() {
  if ! ddc_opted_in; then
    say 'ddc is not set up by NIRUX; nothing to remove.'
    return 0
  fi
  [ -n "${OS:-}" ] || OS=$( (distro) 2>/dev/null || :)
  [ "${LOCKED:-0}" = 1 ] || lock
  remove_system "$ROOT$DDC_RULE_FILE"
  remove_system "$ROOT$DDC_MODULES_FILE"
  for drm_user in $(sed -n 's/^member //p' "$(ddc_state)"); do
    ! ddc_member "$drm_user" || as_root gpasswd -d "$drm_user" "$DDC_GROUP" >/dev/null 2>&1 ||
      say "ddc: could not take $drm_user out of the $DDC_GROUP group"
  done
  if ddc_recorded "group $DDC_GROUP" && ddc_group_exists &&
     [ -z "$(getent group "$DDC_GROUP" 2>/dev/null | cut -d: -f4)" ]; then
    as_root groupdel "$DDC_GROUP" >/dev/null 2>&1 || say "ddc: could not remove the $DDC_GROUP group"
  fi
  if ddc_recorded "package $DDC_PACKAGE" && ddc_package_present; then
    say "Removing $DDC_PACKAGE (NIRUX installed it)."
    case "$OS" in
      debian) as_root env DEBIAN_FRONTEND=noninteractive apt-get remove -y "$DDC_PACKAGE" ;;
      arch) as_root pacman -R --noconfirm "$DDC_PACKAGE" ;;
      void) as_root xbps-remove -y "$DDC_PACKAGE" ;;
    esac || say "ddc: could not remove $DDC_PACKAGE; remove it with the package manager"
  fi
  as_root udevadm control --reload-rules >/dev/null 2>&1 || :
  rm -f "$(ddc_state)"
  say 'Removed the DDC/CI setup NIRUX added; i2c-dev stays loaded until the next start.'
}
# The row in nirux extras list: NAME PINNED INSTALLED SELECTED.
ddc_list_row() {
  dlr_version=$(ddc_version 2>/dev/null || :)
  dlr_selected=no
  ! ddc_opted_in || dlr_selected=yes
  printf '%-12s %-9s %-12s %s\n' ddc distro "${dlr_version:--}" "$dlr_selected"
}
# nirux doctor: informational unless the user opted in.
ddc_doctor() {
  dd_screens=$(ddc_external_screens | tr '\n' ' ' | sed 's/ $//')
  if ddc_opted_in; then
    dd_missing=$(ddc_missing)
    if [ -n "$dd_missing" ]; then
      say "external monitor brightness (DDC/CI): set up incomplete, missing: $dd_missing"
      doctor_offer ddc
      return 1
    fi
    if ddc_access; then
      say "external monitor brightness (DDC/CI): ready (ddcutil $(ddc_version || say '?'))"
    elif [ -z "$(ddc_nodes)" ]; then
      say 'external monitor brightness (DDC/CI): set up; no i2c device nodes yet (no graphics driver with DDC, or none connected)'
    else
      say "external monitor brightness (DDC/CI): set up; log out and in once so the $DDC_GROUP group applies"
    fi
    return 0
  fi
  [ -n "$dd_screens" ] || return 0
  if ddc_package_present && ddc_access; then
    say "external monitor brightness (DDC/CI): ready ($dd_screens; set up outside NIRUX)"
  else
    say "external monitor ($dd_screens): brightness over DDC/CI is off; opt in with nirux extras install ddc"
  fi
  return 0
}
