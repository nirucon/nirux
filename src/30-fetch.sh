existing_dm() {
  dm_unit=$ROOT/etc/systemd/system/display-manager.service
  if [ -L "$dm_unit" ]; then basename "$(readlink "$dm_unit")" .service; return; fi
  for candidate in sddm lightdm greetd gdm lxdm xdm ly; do
    if [ -e "$ROOT/var/service/$candidate" ] || command -v "$candidate" >/dev/null 2>&1; then
      say "$candidate"; return
    fi
  done
}
choose_dm() {
  EXISTING_DM=$(existing_dm)
  if [ "$DM" = auto ]; then
    if [ -n "$EXISTING_DM" ]; then DM=keep
    elif [ -t 0 ]; then
      say "No display manager found. Choose: 1) NIRU Login (default) 2) startx 3) SDDM 4) LightDM"
      printf 'Choice [1]: '
      IFS= read -r answer || answer=1
      case "$answer" in ''|1|nirulogin) DM=nirulogin ;; 2|startx) DM=startx ;; 3|sddm) DM=sddm ;; 4|lightdm) DM=lightdm ;; *) die "invalid display-manager choice" ;; esac
    else DM=nirulogin
    fi
  fi
  case "$DM" in
    startx|keep) ;;
    nirulogin)
      [ -z "$EXISTING_DM" ] || [ "$EXISTING_DM" = "$DM" ] || die "existing display manager is $EXISTING_DM; disable it explicitly before choosing nirulogin"
      ;;
    sddm|lightdm)
      [ -z "$EXISTING_DM" ] || [ "$EXISTING_DM" = "$DM" ] || die "existing display manager is $EXISTING_DM; disable it explicitly before choosing $DM"
      ;;
    *) die "display manager must be auto, startx, nirulogin, sddm or lightdm" ;;
  esac
  say "Session entry: $DM${EXISTING_DM:+ (existing: $EXISTING_DM)}"
}
# The public backup mirror of the NIRUX suite on GitLab.com. When GitHub fails
# for a NIRUX release asset or the latest-release lookup, the same file comes
# from there (the checksums in SHA256SUMS still have to match).
# NIRUX_MIRROR=none turns the fallback off.
NIRUX_MIRROR_GITLAB=${NIRUX_MIRROR_GITLAB:-rudolfsson}
fetch_mirror_url() {
  [ "${NIRUX_MIRROR:-gitlab}" != none ] || return 1
  case "$1" in
    https://github.com/nirucon/*/releases/download/*/*)
      fm_rest=${1#https://github.com/nirucon/}
      fm_repo=${fm_rest%%/*}
      fm_rest=${fm_rest#*/releases/download/}
      fm_tag=${fm_rest%%/*}
      fm_file=${fm_rest#*/}
      case "$fm_tag" in v[0-9]*) fm_version=${fm_tag#v} ;; *) fm_version=$fm_tag ;; esac
      printf 'https://gitlab.com/api/v4/projects/%s%%2F%s/packages/generic/%s/%s/%s\n' \
        "$NIRUX_MIRROR_GITLAB" "$fm_repo" "$fm_repo" "$fm_version" "$fm_file"
      ;;
    https://api.github.com/repos/nirucon/*/releases/latest)
      fm_repo=${1#https://api.github.com/repos/nirucon/}
      fm_repo=${fm_repo%%/*}
      printf 'https://gitlab.com/api/v4/projects/%s%%2F%s/releases/permalink/latest\n' \
        "$NIRUX_MIRROR_GITLAB" "$fm_repo"
      ;;
    *) return 1 ;;
  esac
}
fetch() {
  if command -v curl >/dev/null 2>&1; then
    fetch_attempts "$1" "$2" "${NIRUX_FETCH_ATTEMPTS:-8}" && return 0
    fetch_mirror=$(fetch_mirror_url "$1") || return 1
    printf 'nirux: GitHub failed; trying the GitLab mirror: %s\n' "${1##*/}" >&2
    fetch_attempts "$fetch_mirror" "$2" "${NIRUX_MIRROR_ATTEMPTS:-3}"
  elif command -v wget >/dev/null 2>&1; then
    if [ -t 2 ]; then wget --show-progress -T 60 -t 3 -O "$2" "$1"
    else wget -q -T 60 -t 3 -O "$2" "$1"; fi
  else die "install curl or wget and ca-certificates first"
  fi
}
fetch_attempts() {
  fetch_try=1
  while :; do
    case "$1" in
      *api.github.com*|*github.com/*/releases/download/*|*github.com/*/archive/*)
        # GitHub's API and CDN cache a response per URL: a stale asset when
        # a release is republished within the cache window, and also a 504
        # from an overloaded edge, so retrying the same URL gets the same
        # failure for minutes. Every attempt asks with its own query; the
        # path, and so the asset and its checksum, stay the same.
        fetch_url="$1?nirux=$(date +%s)-$$-$fetch_try"
        fetch_quiet=1
        ;;
      *)
        fetch_url=$1
        if [ -t 2 ]; then fetch_quiet=; else fetch_quiet=1; fi
        ;;
    esac
    if [ -n "$fetch_quiet" ]; then
      curl -fsSL --connect-timeout 20 --max-time 300 -o "$2" "$fetch_url" && return 0
    else
      curl -fL --progress-bar --connect-timeout 20 --max-time 300 -o "$2" "$fetch_url" && return 0
    fi
    if [ "$fetch_try" -ge "$3" ]; then
      printf 'nirux: download failed after %s attempts: %s\n' "$fetch_try" "$1" >&2
      rm -f "$2"
      return 1
    fi
    printf 'nirux: download failed (attempt %s), retrying: %s\n' "$fetch_try" "${1##*/}" >&2
    sleep $((fetch_try < 5 ? fetch_try * 2 : 10))
    fetch_try=$((fetch_try + 1))
  done
}
valid_version() {
  case "$1" in ''|*[!0-9.]*|.*|*.) return 1 ;; *) return 0 ;; esac
}
verify() {
  expected=$(awk -v n="$2" '$2 == n {print $1}' "$1/SHA256SUMS")
  [ "${#expected}" = 64 ] || die "missing or ambiguous checksum for $2"
  case "$expected" in *[!0-9a-fA-F]*) die "invalid checksum for $2" ;; esac
  actual=$(sha256sum "$1/$2" | cut -d ' ' -f1)
  [ "$actual" = "$expected" ] || die "checksum mismatch for $2; current installation kept"
}
# A program already in an installed generation is copied from there when it
# matches the checksum of the release being installed, so an update downloads
# only what changed. The checksum list is always fetched fresh from the
# release, so a local copy is trusted exactly as much as a download.
local_release_file() {
  lr_expected=$(awk -v n="$2" '$2 == n {print $1}' "$1/SHA256SUMS")
  [ "${#lr_expected}" = 64 ] || return 1
  for lr_candidate in "$STATE"/generations/*/bin/"$2"; do
    [ -f "$lr_candidate" ] && [ ! -L "$lr_candidate" ] || continue
    [ "$(sha256sum "$lr_candidate" | cut -d ' ' -f1)" = "$lr_expected" ] || continue
    cp "$lr_candidate" "$1/$2" && verify "$1" "$2" && return 0
    rm -f "$1/$2"
  done
  return 1
}
# Release assets that are not programs (wallpapers, sounds, the NIRUDEMO music)
# rarely change between releases. They are kept by checksum in a small cache,
# so an update downloads one only when its content changed. A cached copy is
# trusted exactly as much as a download: it must match the checksum list that
# was just fetched from the release. Entries unused for 60 days are dropped.
ASSET_CACHE=$STATE/cache/assets
# Put DIR/FILE in place from the cache, or accept the copy already there.
# Returns 1 when it still has to be downloaded.
asset_cache_take() {
  ac_expected=$(awk -v n="$2" '$2 == n {print $1}' "$1/SHA256SUMS")
  [ "${#ac_expected}" = 64 ] || return 1
  case "$ac_expected" in *[!0-9a-f]*) return 1 ;; esac
  if [ -f "$1/$2" ] && [ "$(sha256sum "$1/$2" | cut -d ' ' -f1)" = "$ac_expected" ]; then
    return 0
  fi
  [ -f "$ASSET_CACHE/$ac_expected" ] || return 1
  if cp "$ASSET_CACHE/$ac_expected" "$1/$2" 2>/dev/null &&
     [ "$(sha256sum "$1/$2" | cut -d ' ' -f1)" = "$ac_expected" ]; then
    touch "$ASSET_CACHE/$ac_expected" 2>/dev/null || :
    return 0
  fi
  rm -f "$1/$2" "$ASSET_CACHE/$ac_expected"
  return 1
}
# Keep a verified download of DIR/FILE in the cache. Never fails the caller.
asset_cache_keep() {
  ak_sum=$(sha256sum "$1/$2" | cut -d ' ' -f1)
  mkdir -p "$ASSET_CACHE" 2>/dev/null || return 0
  if [ ! -f "$ASSET_CACHE/$ak_sum" ]; then
    if cp "$1/$2" "$ASSET_CACHE/.$ak_sum.part" 2>/dev/null; then
      mv -f "$ASSET_CACHE/.$ak_sum.part" "$ASSET_CACHE/$ak_sum" 2>/dev/null || rm -f "$ASSET_CACHE/.$ak_sum.part"
    else
      rm -f "$ASSET_CACHE/.$ak_sum.part"
    fi
  fi
  find "$ASSET_CACHE" -type f -mtime +60 -delete 2>/dev/null || :
}
# ── Release signatures ──────────────────────────────────────────────────────
# Every release's SHA256SUMS is signed with minisign (Ed25519) on the release
# machine after CI (nirurel); the signature is the asset SHA256SUMS.minisig.
# This is the public key it is checked with. Its trusted comment names the
# release ("release:REPO VERSION"), so a signed list of one release cannot
# be served as another's. A release without a valid signature is refused
# (NIRUX_SIGNATURES=warn accepts an unsigned one with a warning); an invalid
# signature is always refused.
# docs/design/update-pipeline.md
NIRUX_SIGN_KEY='RWT7TCSW92jNNjVh3oqwgGI+Vp81AP2/nVKU9IMlSkb+jwOhdZXWK3pW'
NIRUX_SIGNATURES_DEFAULT=require
signature_policy() {
  case "${NIRUX_SIGNATURES:-$NIRUX_SIGNATURES_DEFAULT}" in
    warn) say warn ;;
    *) say require ;;
  esac
}
# 0: valid, 1: not valid, 2: no tool on this computer can check it.
minisig_verify() { # PUBLIC_KEY FILE SIGNATURE
  if command -v minisign >/dev/null 2>&1; then
    minisign -Vq -P "$1" -m "$2" -x "$3" >/dev/null 2>&1 || return 1
    return 0
  fi
  command -v openssl >/dev/null 2>&1 && command -v base64 >/dev/null 2>&1 || return 2
  minisig_verify_openssl "$@"
}
# The same check with OpenSSL 3 (Ed25519 and BLAKE2b-512), for a computer
# without minisign. Prehashed signatures only, as nirurel makes them.
minisig_verify_openssl() {
  mo_dir=$(mktemp -d "${TMPDIR:-/tmp}/nirux-sig.XXXXXX") || return 2
  mo_rc=1
  minisig_openssl_check "$1" "$2" "$3" "$mo_dir" && mo_rc=0
  rm -rf "$mo_dir"
  return "$mo_rc"
}
minisig_openssl_check() {
  printf '%s' "$1" | base64 -d > "$4/pk" 2>/dev/null || return 1
  sed -n 2p "$3" | base64 -d > "$4/sig" 2>/dev/null || return 1
  sed -n 4p "$3" | base64 -d > "$4/global" 2>/dev/null || return 1
  [ "$(wc -c < "$4/pk")" -eq 42 ] && [ "$(wc -c < "$4/sig")" -eq 74 ] && [ "$(wc -c < "$4/global")" -eq 64 ] || return 1
  [ "$(head -c 2 "$4/pk")" = Ed ] && [ "$(head -c 2 "$4/sig")" = ED ] || return 1
  [ "$(head -c 10 "$4/pk" | tail -c 8 | od -An -tx1)" = "$(head -c 10 "$4/sig" | tail -c 8 | od -An -tx1)" ] || return 1
  mo_tc=$(sed -n 3p "$3")
  case "$mo_tc" in 'trusted comment: '*) mo_tc=${mo_tc#trusted comment: } ;; *) return 1 ;; esac
  # SubjectPublicKeyInfo of an Ed25519 key, then the 32 key bytes.
  printf '\060\052\060\005\006\003\053\145\160\003\041\000' > "$4/pub.der"
  tail -c 32 "$4/pk" >> "$4/pub.der"
  tail -c 64 "$4/sig" > "$4/s"
  openssl dgst -blake2b512 -binary "$2" > "$4/hash" 2>/dev/null || return 1
  { cat "$4/s"; printf '%s' "$mo_tc"; } > "$4/signed-comment"
  openssl pkeyutl -verify -pubin -keyform DER -inkey "$4/pub.der" -rawin \
    -in "$4/hash" -sigfile "$4/s" >/dev/null 2>&1 || return 1
  openssl pkeyutl -verify -pubin -keyform DER -inkey "$4/pub.der" -rawin \
    -in "$4/signed-comment" -sigfile "$4/global" >/dev/null 2>&1
}
# The trusted comment of a checked signature names REPO VERSION.
minisig_names() { # SIGNATURE REPO VERSION
  sed -n 3p "$1" | sed 's/^trusted comment: //' | tr '\t' '\n' | grep -qxF "release:$2 $3"
}
# Check DIR/SHA256SUMS of release REPO VERSION (assets under URL BASE) against
# its signature, once per list: before the first file of it is downloaded.
# RS_STATE tells what happened: signed (checked now), cached (checked
# before), unsigned (accepted under warn), unchecked (no tool), nokey.
release_signature() { # DIR BASE REPO VERSION
  RS_STATE=nokey
  [ -n "$NIRUX_SIGN_KEY" ] || return 0
  rs_sum=$(sha256sum "$1/SHA256SUMS" | cut -d ' ' -f1)
  RS_STATE=cached
  [ "$(cat "$1/.signature-checked" 2>/dev/null || :)" != "$rs_sum" ] || return 0
  rs_policy=$(signature_policy)
  rm -f "$1/SHA256SUMS.minisig"
  # One quiet try: an unsigned release must not cost minutes of retries.
  if ! fetch_attempts "$2/SHA256SUMS.minisig" "$1/SHA256SUMS.minisig" 1 2>/dev/null; then
    if [ "$rs_policy" = require ]; then
      fetch "$2/SHA256SUMS.minisig" "$1/SHA256SUMS.minisig" ||
        die "$3 $4 is not signed (no SHA256SUMS.minisig); current installation kept"
    else
      say "nirux: warning: $3 $4 is not signed; accepted (NIRUX_SIGNATURES=warn)" >&2
      say "$rs_sum" > "$1/.signature-checked"
      RS_STATE=unsigned
      return 0
    fi
  fi
  rs_rc=0
  minisig_verify "$NIRUX_SIGN_KEY" "$1/SHA256SUMS" "$1/SHA256SUMS.minisig" || rs_rc=$?
  case "$rs_rc" in
    0) minisig_names "$1/SHA256SUMS.minisig" "$3" "$4" ||
         die "the signature of $3 $4 belongs to another release; current installation kept"
       RS_STATE=signed ;;
    2) [ "$rs_policy" != require ] ||
         die "cannot check the signature of $3 $4: install minisign (or OpenSSL 3)"
       say "nirux: warning: cannot check the signature of $3 $4 (install minisign)" >&2
       RS_STATE=unchecked ;;
    *) die "the signature of $3 $4 is not valid; current installation kept" ;;
  esac
  say "$rs_sum" > "$1/.signature-checked"
}

# ── Release downloads: deltas, zstd copies, whole files ─────────────────────
sums_lookup() { # SUMSFILE NAME
  awk -v n="$2" '{ f = $2; sub(/^\*/, "", f) } f == n { print $1; exit }' "$1"
}
# A file with checksum SUM that this computer already has: in the asset cache,
# or named NAME in a program generation (the active one first).
local_file_with_sum() { # SUM NAME
  if [ -f "$ASSET_CACHE/$1" ] && [ "$(sha256sum "$ASSET_CACHE/$1" | cut -d ' ' -f1)" = "$1" ]; then
    say "$ASSET_CACHE/$1"
    return 0
  fi
  for lf_c in "$STATE/current/bin/$2" "$STATE/current/$2" "$STATE"/generations/*/bin/"$2" "$STATE"/generations/*/"$2"; do
    [ -f "$lf_c" ] || continue
    [ "$(sha256sum "$lf_c" | cut -d ' ' -f1)" = "$1" ] || continue
    say "$lf_c"
    return 0
  done
  return 1
}
# Rebuild FILE from a delta "FILE.from-<sha256 of the old file>.zst" that
# DIR/SHA256SUMS lists, against the old file when this computer has it. The
# result must have checksum SUM; otherwise nothing is left behind.
release_fetch_delta() { # DIR BASE FILE OUT SUM
  for rd_name in $(awk -v p="$3.from-" '{ f = $2; sub(/^\*/, "", f) } index(f, p) == 1 && f ~ /\.zst$/ { print f }' "$1/SHA256SUMS"); do
    rd_base_sum=${rd_name#"$3.from-"}; rd_base_sum=${rd_base_sum%.zst}
    case "$rd_base_sum" in *[!0-9a-f]*) continue ;; esac
    [ "${#rd_base_sum}" = 64 ] || continue
    rd_old=$(local_file_with_sum "$rd_base_sum" "$3") || continue
    rd_ok=0
    if fetch "$2/$rd_name" "$1/.$rd_name" 2>/dev/null &&
       [ "$(sha256sum "$1/.$rd_name" | cut -d ' ' -f1)" = "$(sums_lookup "$1/SHA256SUMS" "$rd_name")" ] &&
       zstd -q -d -f --long=31 --patch-from="$rd_old" -o "$4.part" "$1/.$rd_name" 2>/dev/null &&
       [ "$(sha256sum "$4.part" | cut -d ' ' -f1)" = "$5" ]; then
      mv -f "$4.part" "$4" && rd_ok=1
    fi
    rm -f "$1/.$rd_name" "$4.part"
    [ "$rd_ok" = 0 ] || return 0
    say "nirux: the update delta for $3 did not apply; downloading the whole file" >&2
    return 1
  done
  return 1
}
# The whole file, zstd compressed, when the release lists FILE.zst.
release_fetch_zst() { # DIR BASE FILE OUT SUM
  rz_sum=$(sums_lookup "$1/SHA256SUMS" "$3.zst")
  [ "${#rz_sum}" = 64 ] || return 1
  rz_ok=0
  if fetch "$2/$3.zst" "$1/.$3.zst" 2>/dev/null &&
     [ "$(sha256sum "$1/.$3.zst" | cut -d ' ' -f1)" = "$rz_sum" ] &&
     zstd -q -d -f --long=31 -o "$4.part" "$1/.$3.zst" 2>/dev/null &&
     [ "$(sha256sum "$4.part" | cut -d ' ' -f1)" = "$5" ]; then
    mv -f "$4.part" "$4" && rz_ok=1
  fi
  rm -f "$1/.$3.zst" "$4.part"
  [ "$rz_ok" = 1 ]
}
# Download FILE of a release (URL BASE, checksum list in DIR) to OUT the
# cheapest way the release offers: a delta against a file this computer has,
# the zstd copy, or the whole file. SUM is FILE's checksum; the caller checks
# the result against it, as for every download.
release_fetch() { # DIR BASE FILE OUT SUM
  # A NIRUX host on the tailnet that has the file already (NIRUX_MIRROR=peer:HOST).
  peer_cache_fetch "$5" "$4" && return 0
  if [ "${#5}" = 64 ] && [ "${NIRUX_DELTAS:-1}" != 0 ] && command -v zstd >/dev/null 2>&1; then
    release_fetch_delta "$@" && return 0
    release_fetch_zst "$@" && return 0
  fi
  fetch "$2/$3" "$4"
}
release_files() {
  download_repo=$1; download_version=$2; shift 2
  valid_version "$download_version" || die "invalid version: $download_version"
  download_dir=$WORK/download/$download_repo
  mkdir -p "$download_dir"
  core_fetched "$download_dir" "$download_version" "$@" && return 0
  core_fetch --dir "$download_dir" --repo "$download_repo" --version "$download_version" "$@" && return 0
  download_base=https://github.com/nirucon/$download_repo/releases/download/v$download_version
  fetch "$download_base/SHA256SUMS" "$download_dir/SHA256SUMS"
  download_said=0
  for download_file in "$@"; do
    local_release_file "$download_dir" "$download_file" && continue
    case "$download_file" in
      *.tar|*.tar.*) asset_cache_take "$download_dir" "$download_file" && continue ;;
    esac
    if [ "$download_said" = 0 ]; then
      release_signature "$download_dir" "$download_base" "$download_repo" "$download_version"
      say "Downloading $download_repo $download_version..."
      download_said=1
    fi
    release_fetch "$download_dir" "$download_base" "$download_file" "$download_dir/$download_file" \
      "$(sums_lookup "$download_dir/SHA256SUMS" "$download_file")"
    verify "$download_dir" "$download_file"
    case "$download_file" in
      *.tar|*.tar.*) asset_cache_keep "$download_dir" "$download_file" ;;
    esac
  done
  [ "$download_said" = 1 ] || say "$download_repo $download_version is already on this computer."
}
release_optional_file() {
  download_repo=$1; download_version=$2; download_file=$3
  download_dir=$WORK/download/$download_repo
  [ -f "$download_dir/SHA256SUMS" ] || return 0
  awk -v n="$download_file" '$2 == n {found = 1} END {exit !found}' \
    "$download_dir/SHA256SUMS" || return 0
  # The target apply runs this again in the staging directory; a file staged
  # there, or one with the same content in the cache, is not downloaded again.
  core_fetch --optional --dir "$download_dir" --repo "$download_repo" --version "$download_version" "$download_file" && return 0
  asset_cache_take "$download_dir" "$download_file" && return 0
  download_base=https://github.com/nirucon/$download_repo/releases/download/v$download_version
  release_signature "$download_dir" "$download_base" "$download_repo" "$download_version"
  release_fetch "$download_dir" "$download_base" "$download_file" "$download_dir/$download_file" \
    "$(sums_lookup "$download_dir/SHA256SUMS" "$download_file")"
  verify "$download_dir" "$download_file"
  asset_cache_keep "$download_dir" "$download_file"
}

# ── Managed Helium browser ──────────────────────────────────────────────────
# The browser is not part of a program generation: it is a large external
# application with its own release cadence. Its verified files live under the
# NIRUX state directory, one stable link is exposed in BIN, and the persistent
# policy file records whether the user selected it or opted out.
BROWSER_ADDON_BONJOURR_ID=dlnejlppicbjfcfcedcflplfjajinajd
BROWSER_ADDON_POLICY=$ROOT/etc/chromium/policies/managed/nirux-bonjourr.json

