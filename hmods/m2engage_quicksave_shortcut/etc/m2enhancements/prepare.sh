#!/bin/sh
# Build a local resource pair, using only the console's verified stock archive.
# Usage: prepare.sh STOCK_DIRECTORY STATE_DIRECTORY PAYLOAD_DIRECTORY
set -eu
[ "$#" = 3 ] || exit 2
stock=$1
state=$2
payload=$3
cache=$state/cache
say() { printf 'M2ENHANCEMENTS: %s\n' "$*"; }
fail() { say "$*" >&2; exit 1; }
verify() { (cd "$1" && md5sum -c "$2"); }
for f in stock.md5 output.md5 payload.md5 append.bin alldata.psb.m; do
    [ -f "$payload/$f" ] && [ ! -L "$payload/$f" ] || fail "Missing payload: $f"
done
verify "$stock" "$payload/stock.md5" || fail 'Unsupported stock resource archives; no changes made'
verify "$payload" "$payload/payload.md5" || fail 'Module payload damaged'
[ ! -L "$state" ] || fail 'Unexpected state symlink'
mkdir -p "$state" || fail 'Cannot create state directory'
if [ -e "$cache" ] || [ -L "$cache" ]; then
    [ -d "$cache" ] && [ ! -L "$cache" ] || fail 'Unexpected cache path'
    for f in alldata.bin alldata.psb.m; do
        [ -f "$cache/$f" ] && [ ! -L "$cache/$f" ] || fail 'Incomplete cache; uninstall and reinstall'
    done
    verify "$cache" "$payload/output.md5" || fail 'Cache is not valid for this version; uninstall and reinstall'
    say 'Verified existing local archives'
    exit 0
fi
# Allow 4 MiB of headroom beyond actual archive and append sizes.
bytes=$(wc -c < "$stock/alldata.bin")
tailbytes=$(wc -c < "$payload/append.bin")
manifestbytes=$(wc -c < "$payload/alldata.psb.m")
need=$(( (bytes + tailbytes + manifestbytes + 1023) / 1024 + 4096 ))
free=$(df -Pk "$state" | awk 'END {print $4}')
case "$free" in ''|*[!0-9]*) fail 'Cannot determine free NAND space' ;; esac
[ "$free" -ge "$need" ] || fail "Insufficient storage: need $need KiB free; have $free KiB. Remove unused development archives first."
# Stage on the same filesystem; publish the two files together only after checks.
tmp=$(mktemp -d "$state/.build.XXXXXX") || fail 'Cannot create staging directory'
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
say 'Creating local resource archives'
cat "$stock/alldata.bin" "$payload/append.bin" > "$tmp/alldata.bin" || fail 'Archive write failed'
cp "$payload/alldata.psb.m" "$tmp/alldata.psb.m" || fail 'Manifest write failed'
chmod 644 "$tmp/alldata.bin" "$tmp/alldata.psb.m"
verify "$tmp" "$payload/output.md5" || fail 'Generated archive verification failed'
sync
[ ! -e "$cache" ] && [ ! -L "$cache" ] || fail 'Cache appeared during build'
mv "$tmp" "$cache" || fail 'Cannot publish cache'
sync
say 'Local archives ready'
