#!/bin/sh
# The tips catalogue (docs/manual/tips.toml, `niructl tip`) names only things
# that exist, so no tip goes stale: every {key:ACTION} is a NIRUWM action with
# a default key (tools/manual-inputs/keys.tsv), every {cmd:...} a niructl or
# nirux command, every setting a key of the component's example file, every
# manual link a heading. Also the format: the TOML subset the runner and this
# test read, unique ids, the required fields. Offline; run by tests/manual.sh.
#
#   tests/tips.sh [TIPS-FILE]
set -eu
SOURCE=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
MANUAL=$SOURCE/docs/manual
INPUTS=$SOURCE/tools/manual-inputs
TIPS=${1:-$MANUAL/tips.toml}
TEST=$(mktemp -d)
trap 'rm -rf "$TEST"' EXIT HUP INT TERM
failures=0
problem() { printf 'FAIL: tips: %s\n' "$1" >&2; failures=$((failures + 1)); }

[ -f "$TIPS" ] || { problem "$TIPS is missing"; exit 1; }
[ -f "$INPUTS/keys.tsv" ] || { problem 'tools/manual-inputs/keys.tsv is missing (tools/manual-gen.sh --refresh)'; exit 1; }

# What exists.
# shellcheck disable=SC1091
NIRUX_LIBRARY=1 . "$SOURCE/nirux"
manual_headings "$MANUAL" > "$TEST/headings"
cut -f 2 "$INPUTS/keys.tsv" | sort -u > "$TEST/actions"
tr '\n' ' ' < "$INPUTS/niructl-usage.txt" | sed 's/^ *Usage: niructl //; s/  */ /g' |
  awk 'BEGIN { RS = " [|] " } { split($0, w, " "); if (w[1] != "") print w[1] }' | sort -u > "$TEST/niructl"
sed -n '/^main() {/,/^}/p' "$SOURCE/nirux" |
  sed -n 's/^    \([a-z|-]*\))[ ].*/\1/p; s/^    \([a-z|-]*\))$/\1/p' | tr '|' '\n' | sort -u > "$TEST/nirux"
[ "$(wc -l < "$TEST/niructl")" -ge 50 ] || problem 'could not read the niructl commands'
[ "$(wc -l < "$TEST/nirux")" -ge 20 ] || problem 'could not read the nirux commands'
[ "$(wc -l < "$TEST/actions")" -ge 50 ] || problem 'could not read the key actions'

example_of() { # NAME -> example file
  case "$1" in
    niruwm) printf '%s\n' "$SOURCE/config.example.toml" ;;
    appearance) printf '%s\n' "$SOURCE/appearance.example.toml" ;;
    sounds) printf '%s\n' "$SOURCE/sounds.example.toml" ;;
    nirulock|niruscreensaver|nirunotify|nirulauncher) printf '%s\n' "$INPUTS/config/$1/config.example.toml" ;;
    *) return 1 ;;
  esac
}
# Whether the example FILE sets or shows (commented) the dotted KEY.
example_has() { # FILE KEY
  awk -v want="$2" '
    /^\[\[?[A-Za-z0-9_.-]+\]\]?[ \t]*(#.*)?$/ { s = $0; sub(/[ \t]*#.*$/, "", s); gsub(/[][]/, "", s); section = s; next }
    /^#[ \t]*\[\[?[A-Za-z0-9_.-]+\]\]?[ \t]*$/ { s = $0; sub(/^#[ \t]*/, "", s); gsub(/[][ \t]/, "", s); section = s; next }
    /^#?[ \t]?[A-Za-z0-9_-]+[ \t]*=/ {
      k = $0; sub(/^#[ \t]?/, "", k); sub(/[ \t]*=.*/, "", k)
      full = section == "" ? k : section "." k
      if (full == want) { found = 1; exit }
    }
    END { exit !found }
  ' "$1"
}

# The catalogue, one check per line: KIND<TAB>ID<TAB>VALUE.
awk '
  function emit(kind, value) { printf "%s\t%s\t%s\n", kind, id, value }
  function strings(v,   n, i, parts, s) {
    # ["a", "b"] -> the strings, one emit each
    if (v !~ /^\[.*\]$/) { emit("BAD", "not a one-line array: " v); return }
    v = substr(v, 2, length(v) - 2)
    n = split(v, parts, /"[ \t]*,[ \t]*"/)
    for (i = 1; i <= n; i++) {
      s = parts[i]; gsub(/^[ \t]*"|"[ \t]*$/, "", s)
      if (s != "") emit(field == "config" ? "CONF" : "USED", s)
    }
  }
  function finish() {
    if (id == "") return
    if (!("title" in have)) emit("BAD", "no title")
    if (!("text" in have)) emit("BAD", "no text")
    if (!("since" in have)) emit("BAD", "no since")
    if (!("manual" in have)) emit("BAD", "no manual")
    delete have
  }
  /^[ \t]*(#|$)/ { next }
  /^\[\[tip\]\][ \t]*$/ { finish(); id = ""; tips++; started = 1; next }
  {
    if (!started) { id = "(top)"; emit("BAD", "line outside a [[tip]]: " $0); next }
    if ($0 !~ /^[a-z]+ = /) { emit("BAD", "not key = value: " $0); next }
    field = $0; sub(/ = .*/, "", field)
    value = $0; sub(/^[a-z]+ = /, "", value)
    if (field in have) emit("BAD", "repeated " field)
    have[field] = 1
    if (field == "config" || field == "used") { strings(value); next }
    if (value !~ /^"[^"\\]*"$/) { emit("BAD", field " is not a plain string: " value); next }
    value = substr(value, 2, length(value) - 2)
    if (field == "id") {
      id = value
      if (id !~ /^[a-z0-9-]+$/) emit("BAD", "bad id")
      emit("ID", id)
    } else if (id == "") {
      id = "(no id)"; emit("BAD", "id must come first")
    } else if (field == "since") {
      if (value !~ /^[0-9]+\.[0-9]+\.[0-9]+$/) emit("BAD", "bad since: " value)
    } else if (field == "manual") {
      emit("MANUAL", value)
    } else if (field == "text") {
      rest = value
      while (match(rest, /\{[^}]*\}/)) {
        ref = substr(rest, RSTART + 1, RLENGTH - 2)
        rest = substr(rest, RSTART + RLENGTH)
        if (ref ~ /^key:/) emit("KEY", substr(ref, 5))
        else if (ref ~ /^cmd:/) emit("CMD", substr(ref, 5))
        else emit("BAD", "unknown placeholder {" ref "}")
      }
      if (rest ~ /[{}]/ || value ~ /\{[^}]*$/) emit("BAD", "unbalanced braces")
    } else if (field != "title") {
      emit("BAD", "unknown field " field)
    }
  }
  END { finish(); if (tips < 40) { id = "(file)"; emit("BAD", "only " tips + 0 " tips") } }
' "$TIPS" > "$TEST/checks"

tab=$(printf '\t')
while IFS=$tab read -r kind id value; do
  case "$kind" in
    BAD) problem "$id: $value" ;;
    ID) ;;
    KEY) grep -qxF -- "$value" "$TEST/actions" || problem "$id: no default key runs the action '$value'" ;;
    CMD)
      set -f
      # shellcheck disable=SC2086 # split the command line into words
      set -- $value
      set +f
      case "${1:-}" in
        niructl) grep -qxF -- "${2:-}" "$TEST/niructl" || problem "$id: niructl has no command '${2:-}'" ;;
        nirux) grep -qxF -- "${2:-}" "$TEST/nirux" || problem "$id: nirux has no command '${2:-}'" ;;
        *) problem "$id: {cmd:} must be a niructl or nirux command: $value" ;;
      esac
      ;;
    MANUAL)
      file=${value%%#*}
      anchor=${value#*#}
      [ "$anchor" != "$value" ] || { problem "$id: manual link has no #anchor: $value"; continue; }
      awk -F '\t' -v f="$file" -v a="$anchor" '$1 == f && $4 == a { found = 1 } END { exit !found }' \
        "$TEST/headings" || problem "$id: no such manual heading: $value"
      ;;
    CONF|USED)
      case "$kind:$value" in
        USED:state:*)
          case "${value#state:}" in ''|/*|*..*) problem "$id: bad state path: $value" ;; esac
          continue
          ;;
        USED:config:*) value=${value#config:} ;;
        USED:*) problem "$id: used must be config:... or state:...: $value"; continue ;;
      esac
      name=${value%%:*}
      key=${value#*:}
      key=${key%%!=*}
      key=${key%%=*}
      example=$(example_of "$name") || { problem "$id: unknown settings file '$name' in $value"; continue; }
      [ -f "$example" ] || { problem "$id: example missing: $example"; continue; }
      example_has "$example" "$key" || problem "$id: $name has no setting $key (${example#"$SOURCE"/})"
      ;;
  esac
done < "$TEST/checks"

ids=$(awk -F '\t' '$1 == "ID" { print $2 }' "$TEST/checks")
dupes=$(printf '%s\n' "$ids" | sort | uniq -d)
[ -z "$dupes" ] || problem "repeated ids: $dupes"
if grep -n "$(printf '\342\200\224')\|$(printf '\342\200\223')" "$TIPS" > "$TEST/dashes"; then
  problem "long dashes: $(head -n 3 "$TEST/dashes")"
fi

[ "$failures" = 0 ] || { printf '%s tips check(s) failed\n' "$failures" >&2; exit 1; }
printf 'tips: ok (%s tips)\n' "$(printf '%s\n' "$ids" | wc -l | tr -d ' ')"
