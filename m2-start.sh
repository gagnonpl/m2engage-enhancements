#!/bin/sh
set -e

SRC=/var/lib/m2dev
DST=/usr/game

mounted()
{
    awk -v p="$1" '
        $5 == p { found = 1 }
        END { exit !found }
    ' /proc/self/mountinfo
}

verify_mount()
{
    awk -v p="$DST/$1" -v r="/m2dev/$1" -v d="$DEV" '
        $5 == p && $4 == r && $3 == d { found = 1 }
        END { exit !found }
    ' /proc/self/mountinfo
}

if [ -n "$(pidof m2engage)" ]; then
    echo "ERROR: M2 is still running."
    exit 1
fi

DEV=$(awk '$5 == "/var/lib" { print $3; exit }' \
    /proc/self/mountinfo)

[ -n "$DEV" ] || {
    echo "ERROR: /var/lib mount not found."
    exit 1
}

for f in alldata.bin alldata.psb.m; do
    if [ ! -s "$SRC/$f" ]; then
        echo "ERROR: Missing or empty $SRC/$f"
        exit 1
    fi

    if mounted "$DST/$f"; then
        echo "ERROR: $DST/$f is already mounted."
        exit 1
    fi
done

cleanup()
{
    for f in alldata.bin alldata.psb.m; do
        if mounted "$DST/$f"; then
            umount "$DST/$f" || true
        fi
    done
    exit 1
}

echo "Mounting development archives..."

mount --bind "$SRC/alldata.bin" \
    "$DST/alldata.bin" || cleanup

mount --bind "$SRC/alldata.psb.m" \
    "$DST/alldata.psb.m" || cleanup

for f in alldata.bin alldata.psb.m; do
    if ! verify_mount "$f"; then
        echo "ERROR: Mount verification failed: $f"
        cleanup
    fi
done

echo "SUCCESS: Both bind mounts verified."
mount | grep alldata

rm -f /tmp/.game.log
sync

echo "Starting M2..."
/etc/init.d/moon-game start

