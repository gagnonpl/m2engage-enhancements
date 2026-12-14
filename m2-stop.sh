#!/bin/sh
set -e

mounted()
{
    awk -v p="$1" '
        $5 == p { found = 1 }
        END { exit !found }
    ' /proc/self/mountinfo
}

echo "Stopping M2..."
/etc/init.d/moon-game stop || true

# Allow processes to terminate.
i=0
while [ -n "$(pidof m2engage)" ]; do
    if [ "$i" -ge 10 ]; then
        echo "ERROR: M2 is still running:"
        pidof m2engage
        exit 1
    fi
    sleep 1
    i=$((i + 1))
done

echo "M2 stopped."

for f in alldata.bin alldata.psb.m; do
    target="/usr/game/$f"

    if mounted "$target"; then
        echo "Unmounting $target"
        umount "$target"
    fi

    if mounted "$target"; then
        echo "ERROR: $target is still mounted."
        exit 1
    fi
done

echo "SUCCESS: Both development mounts are removed."

