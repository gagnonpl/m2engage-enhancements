#!/bin/sh
SCRIPT_DIR=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 1
. "$SCRIPT_DIR/m2-common.sh" || exit 1
lock_operation
check_targets
[ -z "$(shutdown_pids)" ] || die "shutdown-detection is already running; do not deploy during shutdown"

# Kill stock start shells FIRST, without letting their exit handlers run.
# Never invoke the stock moon-game stop script (which has the suspected race).
stock=$(stock_launchers)
if [ -n "$stock" ]; then
    say "Removing stock moon-game launcher(s): $stock"
    for p in $stock; do kill -STOP "$p" 2>/dev/null || :; done
    for p in $stock; do kill -KILL "$p" 2>/dev/null || :; done
    for p in $stock; do
        n=0
        while alive "$p"; do
            [ "$n" -lt 5 ] || die "stock launcher $p did not terminate"
            sleep 1; n=$((n+1))
        done
    done
fi
[ -z "$(stock_launchers)" ] || die "another stock launcher appeared"
[ -z "$(shutdown_pids)" ] || die "shutdown-detection started; aborting"

# The stock stop script also stops these userspace monitors. Do not touch
# kernel watchdogs or alter any watchdog files / boot-time settings.
for name in /tmp/wait_for_moon_game_start.sh /usr/bin/game_hangup_detect.sh; do
    for p in $(find_argv "$name"); do kill -KILL "$p" 2>/dev/null || :; done
done

# Keep our own launcher alive so it can log M2's actual exit code.
# M2/Hakchi may expose several processes with this name.
pids=$(m2_pids)
if [ -n "$pids" ]; then
    say "Stopping M2: $pids"
    kill -TERM $pids 2>/dev/null || :
fi
n=0
while [ -n "$(m2_pids)" ]; do
    if [ "$n" -ge 5 ]; then
        pids=$(m2_pids)
        [ -z "$pids" ] || kill -KILL $pids 2>/dev/null || :
    fi
    [ "$n" -lt 10 ] || die "M2 still running; mounts left intact"
    sleep 1; n=$((n+1))
done
n=0
while launcher_pid >/dev/null; do
    [ "$n" -lt 10 ] || die "development launcher has not exited; mounts left intact"
    sleep 1; n=$((n+1))
done
sleep 1
[ -z "$(m2_pids)" ] && [ -z "$(stock_launchers)" ] && [ -z "$(shutdown_pids)" ] || die "game or shutdown process appeared; mounts left intact"
rm -f "$PIDFILE"

unmount_one() {
    [ "$(mount_count "$2")" != 0 ] || return 0
    owned_mount "$1" "$2" || die "refusing to unmount unexpected target $2"
    umount "$2" || die "could not unmount $2"
    [ "$(mount_count "$2")" = 0 ] || die "mount still present: $2"
}
unmount_one alldata.psb.m "$PSB"
unmount_one alldata.bin "$BIN"
sync
say "M2 stopped; both development archive targets unmounted. Safe to upload."
