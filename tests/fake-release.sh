# shellcheck shell=sh
# A fake GitHub for the extras tests, sourced after hermetic.sh: a `curl`
# first on PATH serves
#   .../nirucon/REPO/archive/refs/tags/vVERSION.tar.gz  from $FAKE_RELEASES/REPO/archive/VERSION.tar.gz
#   .../nirucon/REPO/releases/download/vVERSION/FILE    from $FAKE_RELEASES/REPO/VERSION/FILE
# and logs every URL it is asked for (query dropped) to $FAKE_RELEASE_LOG.
# Anything else fails like an HTTP error. nirux-core and the shell both
# download through curl, so neither reaches the network.
#   fake_release_server DIR
#   fake_extra DIR NAME VERSION [BUNDLE]: a source tree whose install.sh puts
#     a NAME program that reports VERSION in ~/.local/bin and logs to
#     ~/installs; uninstall.sh removes it and logs its arguments.
fake_release_server() {
  FAKE_RELEASES=$1/releases FAKE_RELEASE_LOG=$1/fetched
  export FAKE_RELEASES FAKE_RELEASE_LOG NIRUX_MIRROR=none NIRUX_FETCH_ATTEMPTS=1 NIRUX_FETCH_BACKOFF=0
  mkdir -p "$1/bin" "$FAKE_RELEASES"
  : > "$FAKE_RELEASE_LOG"
  cat > "$1/bin/curl" <<'CURL'
#!/bin/sh
out=; url=
while [ "$#" -gt 0 ]; do
  case "$1" in -o) out=$2; shift 2 ;; -C|-w|--connect-timeout|--max-time|--retry) shift 2 ;; -*) shift ;; *) url=$1; shift ;; esac
done
[ -n "$url" ] || exit 2
url=${url%%\?*}
printf '%s\n' "$url" >> "$FAKE_RELEASE_LOG"
case "$url" in
  */nirucon/*/archive/refs/tags/v*.tar.gz)
    rest=${url#*/nirucon/}; repo=${rest%%/*}; ver=${rest##*/v}; f=$FAKE_RELEASES/$repo/archive/${ver%.tar.gz}.tar.gz ;;
  */nirucon/*/releases/download/v*/*)
    rest=${url#*/nirucon/}; repo=${rest%%/*}; rest=${rest#*/releases/download/v}; f=$FAKE_RELEASES/$repo/${rest%%/*}/${rest#*/} ;;
  *) exit 22 ;;
esac
[ -f "$f" ] || exit 22
cp "$f" "$out"
CURL
  chmod +x "$1/bin/curl"
  PATH=$1/bin:$PATH
  export PATH
}
fake_extra() { # DIR NAME VERSION: the source archive of NAME VERSION
  fe_tree=$1/tree/$2-$3
  mkdir -p "$fe_tree" "$FAKE_RELEASES/$2/archive"
  cat > "$fe_tree/install.sh" <<EOS
mkdir -p "\$HOME/.local/bin"
printf '#!/bin/sh\necho "$2 $3"\n' > "\$HOME/.local/bin/$2"; chmod +x "\$HOME/.local/bin/$2"
echo "$2 $3 source consent=\${NIRUX_ASSUME_YES:-unset} \$*" >> "\$HOME/installs"
EOS
  cat > "$fe_tree/uninstall.sh" <<EOS
rm -f "\$HOME/.local/bin/$2"
echo "$2 uninstall args=\$*" >> "\$HOME/installs"
EOS
  tar -czf "$FAKE_RELEASES/$2/archive/$3.tar.gz" -C "$1/tree" "$2-$3"
  sha256sum "$FAKE_RELEASES/$2/archive/$3.tar.gz" | cut -d ' ' -f1
}
