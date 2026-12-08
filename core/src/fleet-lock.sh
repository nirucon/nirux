fleet_lock_set() {
  f=${XDG_CONFIG_HOME:-$HOME/.config}/niruui/lock.toml
  mkdir -p "${f%/*}" || return 1
  [ -f "$f" ] || : > "$f"
  cp -p "$f" "$f.fleet-old" || return 1
  NX_KEY=$1 NX_LINE="$1 = $2" awk '
    BEGIN { k = ENVIRON["NX_KEY"]; line = ENVIRON["NX_LINE"] }
    /^[[:space:]]*\[/ { if (!done) { print line; done = 1 } table = 1; print; next }
    !table && $0 ~ "^[[:space:]]*" k "[[:space:]]*=" { if (!done) { print line; done = 1 } next }
    { print }
    END { if (!done) print line }' "$f.fleet-old" > "$f.fleet-new" && mv -f "$f.fleet-new" "$f" || { mv -f "$f.fleet-old" "$f"; return 1; }
  err=$("$HOME/.local/bin/nirulock" --config 2>&1 >/dev/null)
  if [ -n "$err" ]; then
    mv -f "$f.fleet-old" "$f"
    printf '%s\n' "$err" >&2
    return 1
  fi
  rm -f "$f.fleet-old"
}
