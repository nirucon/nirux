# ── nirux kvm: a monitor's built-in KVM switch (NIRUWM 0.57, niructl kvm) ─
# The work is niructl's: ~/.config/niruwm/kvm.toml maps the monitor (by its
# EDID) to its VCP 0x60 input values and the computer on each, and
# Super+Ctrl+Alt+N switches the input while that monitor is connected. This
# is the way in from nirux, with the DDC/CI setup (nirux extras install ddc)
# checked first.
#
#   nirux kvm [list]           the monitors, connected or not, and their inputs
#   nirux kvm switch N|HOST    the monitor to that input now
#   nirux kvm setup [...]      learn this computer's input (run on each computer)
kvm_niructl() {
  if [ -x "$BIN/niructl" ]; then say "$BIN/niructl"; else command -v niructl 2>/dev/null; fi
}
kvm_command() {
  kc_ctl=$(kvm_niructl) || kc_ctl=
  [ -n "$kc_ctl" ] || die 'niructl is missing (NIRUWM is not installed)'
  "$kc_ctl" kvm help >/dev/null 2>&1 || die 'this NIRUWM has no niructl kvm yet (NIRUWM 0.57 or later; nirux update)'
  case "${1:-list}" in
    setup|switch)
      if ! command -v ddcutil >/dev/null 2>&1; then
        die 'the monitor KVM switches inputs over DDC/CI: run nirux extras install ddc first (then log out and in once)'
      fi ;;
  esac
  exec "$kc_ctl" kvm "$@"
}
