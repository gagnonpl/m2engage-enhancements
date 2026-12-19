#!/bin/sh
SCRIPT_DIR=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 1
. "$SCRIPT_DIR/m2-common.sh" || exit 1
lock_operation
[ ! -d /tmp/m2dev-upload.lock ] || die "upload in progress or interrupted; verify transfer before clearing /tmp/m2dev-upload.lock"
[ ! -e "$SRC/disabled" ] || die "module disabled; remove $SRC/disabled first"
[ -z "$(m2_pids)" ] && [ -z "$(stock_launchers)" ] && [ -z "$(shutdown_pids)" ] || die "game or shutdown process running; stop first"
if launcher_pid >/dev/null; then die "development launcher already running"; fi
[ -r "$SCRIPT_DIR/m2-launch.sh" ] || die "missing m2-launch.sh"
check_targets
check_payload
# Pre-existing mounts must be valid; don't stack or replace them.
for item in "alldata.bin:$BIN" "alldata.psb.m:$PSB"; do
    name=${item%%:*}; target=${item#*:}
    if [ "$(mount_count "$target")" != 0 ]; then
        verify_mount "$name" "$target" || die "stale bind mount at $target; stop first"
    fi
done
made=
rollback() {
    for target in $made; do umount "$target" || say "rollback failed for $target"; done
}
bind_one() {
    if [ "$(mount_count "$2")" = 0 ]; then
        mount --bind "$SRC/$1" "$2" || return 1
        made="$2 $made"
    fi
    verify_mount "$1" "$2"
}
if ! ( [ -f "$BIN" ] && [ -f "$PSB" ] ); then die "missing original mount targets"; fi
if ! bind_one alldata.bin "$BIN" || ! bind_one alldata.psb.m "$PSB"; then
    rollback
    die "mount verification failed"
fi
show_mounts
rm -f "$PIDFILE"
: > "$LOG" || die "cannot open game log"
sync
# No nohup dependency; ignore HUP and detach all three terminal FDs.
(
    trap '' HUP
    exec /bin/sh "$SCRIPT_DIR/m2-launch.sh"
) </dev/null >> "$RUNLOG" 2>&1 &
launcher=$!
printf '%s\n' "$launcher" > "$PIDFILE" || die "cannot record launcher PID"
sleep 1
if ! launcher_pid >/dev/null; then
    say "Launcher exited early; mounts left intact"
    tail -n 20 "$RUNLOG"
    exit 1
fi
say "Development launcher started (PID $launcher). See $LOG and $RUNLOG."
