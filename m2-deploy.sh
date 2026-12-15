#!/usr/bin/env bash
# Run from the project root in WSL. Repack by default; --no-repack reuses build/.
set -euo pipefail
host=${M2_HOST:-root@169.254.13.37}
remote=/var/lib/m2dev
case ${1:-} in
  '') ./m2-unpacker.exe --repack original/alldata.psb.m replacements build ;;
  --no-repack) ;;
  *) echo "Usage: $0 [--no-repack]" >&2; exit 2 ;;
esac
# Hash the intended build on the PC, NOT whatever happens to be on NAND.
(cd build && md5sum m2engage_debug alldata.bin alldata.psb.m > payload.md5)
# Block another development start throughout the upload.
# Deliberately leave this marker if any later step fails.
ssh "$host" "mkdir /tmp/m2dev-upload.lock"
# Remote stop must succeed before SCP can truncate the old files.
ssh "$host" '"$HOME/m2-stop.sh"'
scp -O build/m2engage_debug build/alldata.bin build/alldata.psb.m build/payload.md5 "$host:$remote/"
ssh "$host" "cd $remote && chmod +x m2engage_debug && md5sum -c payload.md5 && rmdir /tmp/m2dev-upload.lock && \"\$HOME/m2-start.sh\""
