# ── AMD laptop panels: Panel Self Refresh off (docs: chapter 9) ─────────────
# With the amdgpu driver, an internal eDP panel that supports Panel Self
# Refresh (PSR) makes Xorg animations stutter: the lock screen, the
# screensaver's rain and even typing in an editor run in uneven steps, because
# the panel keeps showing its own copy of the picture between updates. Seen on
# a Radeon 890M with a PSR 2 panel (NIRUX 0.15.49); turning PSR off made them
# smooth at once. NIRUX turns PSR off (amdgpu.dcdebugmask bit 0x10,
# DC_DISABLE_PSR) on such machines only, on the kernel command line, so it
# applies from the next boot. Nothing else in the driver changes; the cost is
# a little more power while the picture stands still.
#
# ~/.config/nirux/display.toml, [display] amd_psr:
#   auto  turn PSR off where amdgpu drives an eDP panel that supports it
#         (the default, also without the file)
#   keep  leave the driver's default (PSR on); NIRUX removes its own setting
#
# GRUB only (every machine niruboot makes). Debian's grub-mkconfig reads
# /etc/default/grub.d/*.cfg, where NIRUX writes one file; elsewhere (Arch,
# Void) a marked block at the end of /etc/default/grub. Another boot loader
# is reported and left alone. An amdgpu.dcdebugmask set elsewhere keeps its
# bits: NIRUX writes the value with 0x10 added, and nothing when it is there.
AMD_PSR_DROPIN=/etc/default/grub.d/60-nirux-amdgpu-psr.cfg
AMD_PSR_BEGIN='# NIRUX amd_psr begin: [display] amd_psr in ~/.config/nirux/display.toml'
AMD_PSR_END='# NIRUX amd_psr end'
AMD_PSR_BIT=16

amd_psr_config() { say "$NIRUX_CONFIG/display.toml"; }
amd_psr_mode() {
  ap_value=$(toml_value "$(amd_psr_config)" display amd_psr)
  case "$ap_value" in
    ''|auto) say auto ;;
    keep) say keep ;;
    *) say "nirux: [display] amd_psr = \"$ap_value\" is not auto or keep; using auto" >&2; say auto ;;
  esac
}
amd_psr_state_file() { say "$STATE/amd-psr"; }
amd_psr_state() { sed -n "s/^$1=//p" "$(amd_psr_state_file)" 2>/dev/null | tail -1; }
amd_psr_state_set() {
  mkdir -p "$STATE" 2>/dev/null || return 0
  { grep -v "^$1=" "$(amd_psr_state_file)" 2>/dev/null || :; say "$1=$2"; } > "$(amd_psr_state_file).$$" &&
    mv -f "$(amd_psr_state_file).$$" "$(amd_psr_state_file)" || rm -f "$(amd_psr_state_file).$$"
}

# The internal panels amdgpu drives, one "CONNECTOR PCI" per line (eDP-1
# 0000:c4:00.0). NIRUX_SYSFS_DRM replaces /sys/class/drm in tests.
amd_psr_panels() {
  for ap_conn in "${NIRUX_SYSFS_DRM:-/sys/class/drm}"/card*-eDP-*; do
    [ -e "$ap_conn" ] || continue
    ap_card=${ap_conn##*/}; ap_card=${ap_card%%-*}
    ap_dev="${NIRUX_SYSFS_DRM:-/sys/class/drm}/$ap_card/device"
    ap_driver=$(readlink "$ap_dev/driver" 2>/dev/null) || continue
    [ "${ap_driver##*/}" = amdgpu ] || continue
    ap_pci=$(readlink -f "$ap_dev" 2>/dev/null) || ap_pci=
    ap_name=${ap_conn##*/}
    say "${ap_name#*-} ${ap_pci##*/}"
  done
}

# Does an internal panel support PSR? yes, no or unknown. Asks the driver's
# debugfs file psr_capability ("Sink support: yes [0x03]"), then the kernel
# log ("eDP-1: PSR support 0, DC PSR ver 0, sink PSR ver 3 ..."), both as
# root where a password-free path exists; the nightly update reads only what
# this user can and otherwise uses the last answer, kept in $STATE/amd-psr.
amd_psr_log() {
  { dmesg 2>/dev/null; journalctl -k -b --no-pager -q 2>/dev/null; } | grep -F 'PSR support' || :
  [ "$NIRUX_AUTO" = 1 ] && return 0
  { as_root dmesg 2>/dev/null; as_root journalctl -k -b --no-pager -q 2>/dev/null; } | grep -F 'PSR support' || :
}
amd_psr_sink() {
  ap_panels=$(amd_psr_panels)
  [ -n "$ap_panels" ] || { say no; return 0; }
  ap_answer=unknown
  ap_debugfs=${NIRUX_DEBUGFS_DRI:-/sys/kernel/debug/dri}
  ap_log=
  ap_log_read=0
  while read -r ap_c ap_p; do
    [ -n "$ap_c" ] || continue
    ap_cap=
    ap_file="$ap_debugfs/$ap_p/$ap_c/psr_capability"
    ap_cap=$(cat "$ap_file" 2>/dev/null) || ap_cap=
    if [ -z "$ap_cap" ] && [ "$NIRUX_AUTO" != 1 ]; then ap_cap=$(as_root cat "$ap_file" 2>/dev/null) || ap_cap=; fi
    case "$ap_cap" in
      *'Sink support: yes'*) say yes; return 0 ;;
      *'Sink support: no'*) ap_answer=no; continue ;;
    esac
    if [ "$ap_log_read" = 0 ]; then ap_log=$(amd_psr_log); ap_log_read=1; fi
    ap_ver=$(printf '%s\n' "$ap_log" | sed -n "s/.* $ap_c: PSR support .*sink PSR ver \(-\{0,1\}[0-9][0-9]*\).*/\1/p" | tail -1)
    case "$ap_ver" in
      '') ;;
      -*|0) ap_answer=no ;;
      *) say yes; return 0 ;;
    esac
  done <<EOF
$ap_panels
EOF
  if [ "$ap_answer" = unknown ]; then
    ap_cached=$(amd_psr_state sink)
    case "$ap_cached" in yes|no) ap_answer=$ap_cached ;; esac
  fi
  say "$ap_answer"
}

# Values of amdgpu.dcdebugmask set outside NIRUX, combined (OR), or nothing:
# GRUB's settings, the drop-ins of others and /etc/modprobe.d.
amd_psr_number() {
  case "$1" in
    0[xX][0-9a-fA-F]*) case "${1#0[xX]}" in *[!0-9a-fA-F]*) return 1 ;; esac ;;
    [0-9]*) case "$1" in *[!0-9]*) return 1 ;; esac ;;
    *) return 1 ;;
  esac
  say "$(($1))"
}
amd_psr_other_mask() {
  ap_mask=
  ap_values=$(
    for ap_f in "$ROOT/etc/default/grub" "$ROOT"/etc/default/grub.d/*.cfg "$ROOT/etc/kernel/cmdline"; do
      [ -f "$ap_f" ] || continue
      [ "$ap_f" != "$ROOT$AMD_PSR_DROPIN" ] || continue
      awk -v b="$AMD_PSR_BEGIN" -v e="$AMD_PSR_END" '
        $0 == b { skip = 1; next } $0 == e { skip = 0; next }
        skip || /^[[:space:]]*#/ { next } { print }' "$ap_f" 2>/dev/null |
        grep -o 'amdgpu\.dcdebugmask=[0-9a-fA-FxX]*' | sed 's/.*=//'
    done
    for ap_f in "$ROOT"/etc/modprobe.d/*.conf; do
      [ -f "$ap_f" ] || continue
      grep -E '^[[:space:]]*options[[:space:]]+amdgpu[[:space:]]' "$ap_f" 2>/dev/null |
        grep -o 'dcdebugmask=[0-9a-fA-FxX]*' | sed 's/.*=//'
    done)
  for ap_v in $ap_values; do
    ap_n=$(amd_psr_number "$ap_v") || continue
    ap_mask=$(( ${ap_mask:-0} | ap_n ))
  done
  say "$ap_mask"
}

# The line NIRUX puts in front of GRUB, for a mask value.
amd_psr_line() { printf 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT amdgpu.dcdebugmask=%s"\n' "$1"; }
# The setting lines of a file, without comments and blank lines.
amd_psr_effective() {
  { cat "$1" 2>/dev/null || as_root cat "$1" 2>/dev/null; } | grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' || :
}
# Is the drop-in NIRUX's (written by NIRUX or by hand in the same form)?
amd_psr_dropin_ours() {
  [ -f "$ROOT$AMD_PSR_DROPIN" ] || return 1
  amd_psr_effective "$ROOT$AMD_PSR_DROPIN" |
    grep -qxE 'GRUB_CMDLINE_LINUX_DEFAULT="\$GRUB_CMDLINE_LINUX_DEFAULT amdgpu\.dcdebugmask=(0x[0-9a-fA-F]+|[0-9]+)"' &&
    [ "$(amd_psr_effective "$ROOT$AMD_PSR_DROPIN" | wc -l)" -eq 1 ]
}
amd_psr_block_present() { grep -qxF "$AMD_PSR_BEGIN" "$ROOT/etc/default/grub" 2>/dev/null; }
amd_psr_block_line() {
  awk -v b="$AMD_PSR_BEGIN" -v e="$AMD_PSR_END" '$0 == b { on = 1; next } $0 == e { on = 0 } on && !/^#/' "$ROOT/etc/default/grub" 2>/dev/null
}
# Writes /etc/default/grub with the NIRUX block replaced by LINE (or removed
# when LINE is empty). The rest of the file is kept byte for byte.
amd_psr_block_write() {
  awk -v b="$AMD_PSR_BEGIN" -v e="$AMD_PSR_END" '$0 == b { skip = 1; next } $0 == e { skip = 0; next } !skip' \
    "$ROOT/etc/default/grub" > "$WORK/amd-psr-grub" || return 1
  if [ -n "$1" ]; then
    { say "$AMD_PSR_BEGIN"; say '# amdgpu Panel Self Refresh off (0x10): smooth animations on this laptop screen.'
      say "$1"; say "$AMD_PSR_END"; } >> "$WORK/amd-psr-grub"
  fi
  as_root install -m 644 "$WORK/amd-psr-grub" "$ROOT/etc/default/grub"
}

# The GRUB generator, and whether it reads /etc/default/grub.d.
amd_psr_mkconfig() {
  if [ -n "${NIRUX_GRUB_MKCONFIG:-}" ]; then say "$NIRUX_GRUB_MKCONFIG"; return 0; fi
  for ap_m in grub-mkconfig /usr/sbin/grub-mkconfig /usr/bin/grub-mkconfig /sbin/grub-mkconfig; do
    ap_p=$(command -v "$ap_m" 2>/dev/null) || continue
    say "$ap_p"; return 0
  done
  return 1
}
amd_psr_grub() { [ -f "$ROOT/boot/grub/grub.cfg" ] || as_root test -f "$ROOT/boot/grub/grub.cfg"; }
# Write /boot/grub/grub.cfg again. Tests name a stub; a test root never runs
# the real generator.
amd_psr_regenerate() {
  # The nightly update leaves it for the next nirux update, with the file.
  if [ "$NIRUX_AUTO" = 1 ]; then auto_pending 'update-grub (Panel Self Refresh setting)'; return 0; fi
  if [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ]; then
    [ -n "${NIRUX_TEST_GRUB_UPDATE:-}" ] || return 0
    "$NIRUX_TEST_GRUB_UPDATE"
    return
  fi
  if command -v update-grub >/dev/null 2>&1 || [ -x /usr/sbin/update-grub ] || [ -x /sbin/update-grub ]; then
    # sudo finds it in its own path (/usr/sbin) when this user's PATH has not.
    as_root update-grub >/dev/null 2>&1
  else
    ap_m=$(amd_psr_mkconfig) || return 1
    as_root "$ap_m" -o /boot/grub/grub.cfg >/dev/null 2>&1
  fi
}

# Remove what NIRUX set (the drop-in in its form, the block). Prints nothing
# when nothing was set; returns 0 when something changed.
amd_psr_unset_files() {
  ap_changed=1
  if amd_psr_dropin_ours; then as_root rm -f "$ROOT$AMD_PSR_DROPIN" && ap_changed=0; fi
  if amd_psr_block_present; then amd_psr_block_write '' && ap_changed=0; fi
  return "$ap_changed"
}
amd_psr_unset() {
  if amd_psr_unset_files; then
    amd_psr_regenerate || say 'nirux: could not write the GRUB menu again; run update-grub (or grub-mkconfig) by hand' >&2
    say "Panel Self Refresh (amdgpu): NIRUX's setting removed ($1); the driver's default applies from the next boot."
  fi
  amd_psr_state_set mask ''
}

# install/update: turn PSR off where it makes animations stutter. Never stops
# the update.
amd_psr_apply() {
  # Never on another system root (a chroot, an image); tests name their own.
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  ap_mode=$(amd_psr_mode)
  if [ "$ap_mode" = keep ]; then amd_psr_unset '[display] amd_psr = "keep"'; return 0; fi
  if [ -z "$(amd_psr_panels)" ]; then amd_psr_unset 'no amdgpu laptop panel'; return 0; fi
  ap_sink=$(amd_psr_sink)
  case "$ap_sink" in
    no)
      amd_psr_state_set sink no
      amd_psr_unset 'the panel has no Panel Self Refresh'
      return 0 ;;
    unknown)
      # Without an answer, whatever is set stays as it is.
      if [ "$NIRUX_AUTO" = 1 ] && ! amd_psr_dropin_ours && ! amd_psr_block_present; then
        auto_pending 'check the laptop panel for Panel Self Refresh (amdgpu)'
      else
        amd_psr_state_set sink unknown
        say 'Panel Self Refresh (amdgpu): could not tell whether the laptop panel supports it; left as it is.'
      fi
      return 0 ;;
  esac
  amd_psr_state_set sink yes
  ap_other=$(amd_psr_other_mask)
  if [ -n "$ap_other" ] && [ $(( ap_other & AMD_PSR_BIT )) -ne 0 ]; then
    amd_psr_unset_files >/dev/null 2>&1 && { amd_psr_regenerate || :; }
    amd_psr_state_set mask "$(printf '0x%x' "$ap_other")"
    return 0
  fi
  ap_want=$(printf '0x%x' $(( ${ap_other:-0} | AMD_PSR_BIT )))
  ap_line=$(amd_psr_line "$ap_want")
  if ! amd_psr_grub; then
    if [ "$(amd_psr_state boot)" != other ]; then
      say "Panel Self Refresh (amdgpu): this computer does not start with GRUB; add amdgpu.dcdebugmask=$ap_want to the kernel command line by hand for smooth animations."
    fi
    amd_psr_state_set boot other
    return 0
  fi
  amd_psr_state_set boot grub
  ap_mk=$(amd_psr_mkconfig) || ap_mk=
  ap_dropin=0
  if [ -n "$ap_mk" ] && grep -q 'default/grub\.d' "$ap_mk" 2>/dev/null; then ap_dropin=1; fi
  ap_changed=0
  if [ "$ap_dropin" = 1 ]; then
    # A drop-in that already says this, NIRUX's or one written by hand in the
    # same form, is kept as it is.
    if ! amd_psr_dropin_ours || [ "$(amd_psr_effective "$ROOT$AMD_PSR_DROPIN")" != "$ap_line" ]; then
      if [ -f "$ROOT$AMD_PSR_DROPIN" ] && ! amd_psr_dropin_ours; then
        say "Panel Self Refresh (amdgpu): $AMD_PSR_DROPIN holds other settings; left as it is."
        return 0
      fi
      {
        say '# NIRUX: amdgpu Panel Self Refresh off (DC_DISABLE_PSR = 0x10), for smooth animations'
        say '# on this laptop screen. [display] amd_psr = "keep" in ~/.config/nirux/display.toml removes it.'
        say "$ap_line"
      } > "$WORK/amd-psr.cfg"
      if ! as_root install -d -m 755 "$ROOT/etc/default/grub.d" ||
         ! as_root install -m 644 "$WORK/amd-psr.cfg" "$ROOT$AMD_PSR_DROPIN"; then
        say "nirux: could not write $AMD_PSR_DROPIN; Panel Self Refresh left as it is" >&2
        return 0
      fi
      ap_changed=1
    fi
    if amd_psr_block_present; then amd_psr_block_write '' || :; ap_changed=1; fi
  else
    if [ ! -f "$ROOT/etc/default/grub" ]; then
      say 'Panel Self Refresh (amdgpu): /etc/default/grub is missing; left as it is.'
      return 0
    fi
    if [ "$(amd_psr_block_line)" != "$ap_line" ]; then
      if ! amd_psr_block_write "$ap_line"; then
        say 'nirux: could not change /etc/default/grub; Panel Self Refresh left as it is' >&2
        return 0
      fi
      ap_changed=1
    fi
  fi
  ap_cfg_has=1
  if [ "$NIRUX_AUTO" != 1 ] && [ "$ap_changed" = 0 ]; then
    # Written earlier (or by hand) but GRUB's menu never made again.
    { grep -qF "amdgpu.dcdebugmask=$ap_want" "$ROOT/boot/grub/grub.cfg" 2>/dev/null ||
      as_root grep -qF "amdgpu.dcdebugmask=$ap_want" "$ROOT/boot/grub/grub.cfg" 2>/dev/null; } || ap_cfg_has=0
  fi
  if [ "$ap_changed" = 1 ] || [ "$ap_cfg_has" = 0 ]; then
    if amd_psr_regenerate; then
      [ "$NIRUX_AUTO" = 1 ] || say "Panel Self Refresh (amdgpu): off from the next boot (amdgpu.dcdebugmask=$ap_want), for smooth animations on this laptop screen."
    else
      say 'nirux: could not write the GRUB menu again; run update-grub (or grub-mkconfig -o /boot/grub/grub.cfg) by hand' >&2
    fi
  fi
  amd_psr_state_set mask "$ap_want"
}

# uninstall: the driver's default comes back with the next boot.
amd_psr_remove() {
  [ -z "${ROOT:-}" ] || [ "${NIRUX_TEST_AS_ROOT:-0}" = 1 ] || return 0
  amd_psr_unset 'NIRUX removed'
}

# nirux doctor: one line, only on computers with an amdgpu laptop panel. As
# this user: the running driver's mask, the files and the last answer.
amd_psr_running_mask() {
  ap_r=$(cat "${NIRUX_SYSFS_MODULE:-/sys/module}/amdgpu/parameters/dcdebugmask" 2>/dev/null) || return 1
  amd_psr_number "$ap_r"
}
amd_psr_doctor() {
  [ -n "$(amd_psr_panels)" ] || return 0
  ap_mode=$(amd_psr_mode 2>/dev/null)
  ap_run=$(amd_psr_running_mask) || ap_run=
  ap_off_now=0
  [ -z "$ap_run" ] || [ $(( ap_run & AMD_PSR_BIT )) -eq 0 ] || ap_off_now=1
  ap_set=0
  if amd_psr_dropin_ours || amd_psr_block_present; then ap_set=1; fi
  ap_sink=$(amd_psr_state sink)
  if [ "$ap_mode" = keep ]; then
    if [ "$ap_off_now" = 1 ]; then say 'panel self refresh (amdgpu): off ([display] amd_psr = "keep"; set outside NIRUX)'
    else say 'panel self refresh (amdgpu): on, as the driver ships it ([display] amd_psr = "keep")'
    fi
    return 0
  fi
  if [ "$ap_off_now" = 1 ]; then
    say "panel self refresh (amdgpu): off (dcdebugmask $(printf '0x%x' "$ap_run")); animations stay smooth"
  elif [ "$ap_set" = 1 ]; then
    say 'panel self refresh (amdgpu): off from the next boot (set in the GRUB settings)'
  elif [ "$ap_sink" = yes ]; then
    if [ "$(amd_psr_state boot)" = other ]; then
      say 'panel self refresh (amdgpu): on and the panel supports it; not GRUB, so add amdgpu.dcdebugmask=0x10 to the kernel command line by hand'
    else
      say 'panel self refresh (amdgpu): on, which makes animations stutter on this panel; nirux doctor --fix turns it off'
      doctor_offer psr
      return 1
    fi
  elif [ "$ap_sink" = no ]; then
    say 'panel self refresh (amdgpu): the laptop panel does not use it; nothing to do'
  elif [ "$ap_sink" = unknown ]; then
    say 'panel self refresh (amdgpu): the driver did not say whether the laptop panel supports it; left on'
  else
    say 'panel self refresh (amdgpu): not checked yet; nirux update or nirux doctor --fix checks it'
    doctor_offer psr
  fi
  return 0
}
