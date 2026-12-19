#!/usr/bin/env bash
# Resource-only development deployment. Native hmods remain active.
# Run from the WSL project root; --no-repack reuses build/.
set -euo pipefail
host=${M2_HOST:-root@169.254.13.37}
remote=/var/lib/m2dev
case ${1:-} in
  '') ./m2-unpacker.exe --repack original/alldata.psb.m replacements build ;;
  --no-repack) ;;
  *) echo "Usage: $0 [--no-repack]" >&2; exit 2 ;;
esac
(cd build && md5sum alldata.bin alldata.psb.m > payload.md5)
bytes=$(($(wc -c < build/alldata.bin) + $(wc -c < build/alldata.psb.m)))
need=$(( (bytes + 1023) / 1024 + 4096 ))
# Never compete with the installed resource module. Uninstall it once first.
ssh "$host" 'test ! -e /etc/init.d/S02m2enhancements && test ! -e /var/lib/m2enhancements/cache/alldata.bin' || {
    echo "Uninstall Quick Save/Load Shortcut (resource hmod) first; keep the native hmods." >&2; exit 1;
}
# Leave upload marker on any failure; never launch a partial payload.
ssh "$host" 'mkdir /tmp/m2dev-upload.lock'
ssh "$host" '"$HOME/m2-stop.sh"'
ssh "$host" /bin/sh -s -- "$need" <<'REMOTE'
set -eu
src=/var/lib/m2dev
[ ! -L "$src" ]
mkdir -p "$src"
# Stop has verified both targets are unmounted. Reclaim the previous dev
# payload only; never touch stock files or the installed native modules.
for f in alldata.bin alldata.psb.m payload.md5; do
    [ ! -L "$src/$f" ]
    if [ -e "$src/$f" ]; then [ -f "$src/$f" ]; fi
done
rm -f "$src/alldata.bin" "$src/alldata.psb.m" "$src/payload.md5"
free=$(df -Pk "$src" | awk 'END {print $4}')
case "$free" in ''|*[!0-9]*) exit 1;; esac
[ "$free" -ge "$1" ] || { echo "Insufficient NAND space: need $1 KiB; have $free KiB" >&2; exit 1; }
REMOTE
scp -O build/alldata.bin build/alldata.psb.m build/payload.md5 "$host:$remote/"
ssh "$host" "cd $remote && md5sum -c payload.md5 && rmdir /tmp/m2dev-upload.lock && \"\$HOME/m2-start.sh\""
