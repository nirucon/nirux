#!/bin/sh
# The sudo password file and the askpass helpers: made 0600/0700 in the
# user's runtime folder (never in /tmp), and gone after every exit path of
# the running installer and of the staged target installer it starts: a
# failing sudo (wrong or missing password) under set -e, die, and a signal.
# sudo is a fake that always refuses.
# shellcheck source=tests/hermetic.sh
. "$(dirname "$0")/hermetic.sh"
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fail() { echo "FAIL: $1" >&2; exit 1; }
RUN=$T/run
mkdir -p "$T/bin" "$T/tmp" "$T/work" "$RUN" "$HOME"
chmod 700 "$RUN"
export XDG_RUNTIME_DIR=$RUN TMPDIR=$T/tmp NIRUX_PREFIX=$T/prefix NIRUX_SYSTEM_ROOT=$T/root
unset NIRUX_SUDO_PASSWORD NIRUX_SUDO_SECRET_FILE SUDO_SECRET_FILE SUDO_ASKPASS 2>/dev/null || :
# The fake sudo: `-n` fails (no cached credential), every other call reads
# what askpass or stdin gives and refuses it. It notes where the askpass
# helper and the password file were and their modes. With FAKE_SUDO_TERM it
# sends TERM to the installer first, as if the user stopped the update.
cat > "$T/bin/sudo" <<'EOF'
#!/bin/sh
[ "${1:-}" = -n ] && exit 1
if [ -n "${SUDO_ASKPASS:-}" ]; then
  printf 'askpass=%s %s\n' "$SUDO_ASKPASS" "$(stat -c %a "$SUDO_ASKPASS")" >> "$FAKE_SUDO_LOG"
  secret=$(sed -n 's/^cat "\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' "$SUDO_ASKPASS")
  [ -z "$secret" ] || printf 'secret=%s %s\n' "$secret" "$(stat -c %a "$secret")" >> "$FAKE_SUDO_LOG"
fi
case " $* " in *' -S '*) cat > /dev/null 2>&1 || : ;; esac
[ -z "${FAKE_SUDO_TERM:-}" ] || kill -TERM "$PPID"
echo 'Sorry, try again.' >&2
exit 1
EOF
chmod 755 "$T/bin/sudo"
export PATH="$T/bin:/usr/bin:/bin" FAKE_SUDO_LOG=$T/sudo.log
: > "$FAKE_SUDO_LOG"

leftovers() {
  find "$RUN" "$T/tmp" -name '.nirux-*' 2>/dev/null
  find /tmp -maxdepth 1 -user "$(id -u)" \( -name '.nirux-secret.*' -o -name '.nirux-askpass.*' -o -name '.nirux-sudo.*' \) -newer "$T/started" 2>/dev/null
}
: > "$T/started"

# A driver: the installer as a library, then STEPS. Run as its own process,
# as the running installer and the target installer are.
driver() { # STEPS
  cat > "$T/driver.sh" <<EOF
set -eu
NIRUX_LIBRARY=1
. "$SOURCE/nirux"
STATE=$T/prefix/share/nirux
WORK=$T/work
$1
EOF
  sh "$T/driver.sh"
}

# 1. Where the files are made: the runtime folder, 0600, not /tmp.
out=$(driver 'sudo_secret_keep hunter2; printf "%s %s\n" "$SUDO_SECRET_FILE" "$(stat -c %a "$SUDO_SECRET_FILE")"; sudo_secret_forget') ||
  fail 'keeping the password failed'
case "$out" in "$RUN/.nirux-secret."*" 600") ;; *) fail "password file not 0600 in the runtime folder: $out" ;; esac
[ -z "$(leftovers)" ] || fail "left after forget: $(leftovers)"

# 2. A runtime folder that is not private is not used; never /tmp.
chmod 755 "$RUN"
out=$(driver 'sudo_secret_keep hunter2; printf "%s %s\n" "$SUDO_SECRET_FILE" "$(stat -c %a "$SUDO_SECRET_FILE")"; sudo_secret_forget')
chmod 700 "$RUN"
case "$out" in "$RUN"/*|/tmp/*|"$T/tmp"/*) fail "a shared runtime folder or /tmp was used: $out" ;; *" 600") ;; *) fail "mode: $out" ;; esac
[ ! -e "${out% *}" ] || fail "left after forget: ${out% *}"
out=$(XDG_RUNTIME_DIR='' driver 'sudo_secret_keep hunter2; printf "%s\n" "$SUDO_SECRET_FILE"; sudo_secret_forget')
case "$out" in /tmp/*|"$T/tmp"/*|'') fail "without XDG_RUNTIME_DIR: $out" ;; esac

# 3. The running installer: a held password and sudo refusing it under set -e.
: > "$FAKE_SUDO_LOG"
rc=0; driver 'secret_traps; sudo_secret_keep hunter2; as_root true' 2>/dev/null || rc=$?
[ "$rc" != 0 ] || fail 'a refused sudo did not fail'
grep -q "^askpass=$RUN/.nirux-askpass.* 700$" "$FAKE_SUDO_LOG" || fail "askpass not private: $(cat "$FAKE_SUDO_LOG")"
grep -q "^secret=$RUN/.nirux-secret.* 600$" "$FAKE_SUDO_LOG" || fail "password file not private: $(cat "$FAKE_SUDO_LOG")"
[ -z "$(leftovers)" ] || fail "left after a refused sudo: $(leftovers)"

# 4. The password typed on stdin when there is no terminal, refused.
rc=0; printf 'wrong\n' | driver 'secret_traps; as_root true' 2>/dev/null || rc=$?
[ "$rc" != 0 ] || fail 'a wrong password did not fail'
[ -z "$(leftovers)" ] || fail "left after a wrong password: $(leftovers)"

# 5. No password at all: die, nothing left.
rc=0; driver 'secret_traps; as_root true' < /dev/null 2>/dev/null || rc=$?
[ "$rc" != 0 ] || fail 'a missing password did not fail'
[ -z "$(leftovers)" ] || fail "left after a missing password: $(leftovers)"

# 6. The staged target installer (nirux _apply), which asked for the
# password itself and whose sudo then fails: its apply traps remove it.
: > "$FAKE_SUDO_LOG"
rc=0; driver 'APPLY_OK=0; apply_traps; sudo_secret_keep hunter2; as_root true' > /dev/null 2>&1 || rc=$?
[ "$rc" != 0 ] || fail 'a refused sudo in the target installer did not fail'
grep -q "^askpass=$RUN/" "$FAKE_SUDO_LOG" || fail 'the target installer did not use askpass'
[ -z "$(leftovers)" ] || fail "left by the target installer: $(leftovers)"

# 7. The same after a successful apply (the traps after APPLY_OK).
rc=0; driver 'APPLY_OK=1; secret_traps; sudo_secret_keep hunter2; as_root true' > /dev/null 2>&1 || rc=$?
[ "$rc" != 0 ] && [ -z "$(leftovers)" ] || fail "left after the apply: $(leftovers)"

# 8. A password file handed over by the caller (the running installer or a
# rollout) stays for the caller; the target's own helpers go.
handed=$RUN/handed-secret
( umask 077; printf 'hunter2\n' > "$handed" )
rc=0; NIRUX_SUDO_SECRET_FILE=$handed driver 'APPLY_OK=0; apply_traps; sudo_secret_adopt; sudo_secret_file; as_root true' > /dev/null 2>&1 || rc=$?
[ "$rc" != 0 ] || fail 'a refused sudo with a handed password did not fail'
[ -f "$handed" ] || fail 'the target installer removed the password file its caller handed it'
rm -f "$handed"
[ -z "$(leftovers)" ] || fail "left with a handed password: $(leftovers)"

# 9. TERM while sudo runs (the user stops the update): exit 143, nothing left.
rc=0; FAKE_SUDO_TERM=1 driver 'APPLY_OK=0; apply_traps; sudo_secret_keep hunter2; as_root true' > /dev/null 2>&1 || rc=$?
[ "$rc" = 143 ] || fail "TERM during sudo: exit $rc"
[ -z "$(leftovers)" ] || fail "left after TERM: $(leftovers)"
rc=0; FAKE_SUDO_TERM=1 driver 'secret_traps; sudo_secret_keep hunter2; as_root true' > /dev/null 2>&1 || rc=$?
[ "$rc" = 143 ] && [ -z "$(leftovers)" ] || fail "left after TERM in the running installer (exit $rc): $(leftovers)"

# 10. The real command line: NIRUX_SUDO_PASSWORD, a command that fails.
rc=0; NIRUX_SUDO_PASSWORD=hunter2 sh "$SOURCE/nirux" rollback extra-argument > /dev/null 2>&1 < /dev/null || rc=$?
[ "$rc" != 0 ] || fail 'nirux rollback extra-argument succeeded'
[ -z "$(leftovers)" ] || fail "left by nirux: $(leftovers)"

echo 'secret-cleanup: ok'
