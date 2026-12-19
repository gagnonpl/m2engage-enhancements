#!/bin/sh
# Development supervisor for the Hakchi entry point. No shutdown-detection.
# Relaunch only after a clean exit with a validated, one-shot XInput request.
trap '' HUP
SCRIPT_DIR=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 1
RUNLOG=/tmp/m2dev-launch.log
LOG=/tmp/.game.log
BRIDGE=/tmp/m2bridge-probe
REQUEST=$BRIDGE/request
HELPER=$SCRIPT_DIR/m2-xinput.sh
trap 'rc=$?; printf "%s M2DEV: launcher exit code: %s\n" "$(date)" "$rc" >> "$RUNLOG"' 0
. /etc/preinit || exit 1
script_init || exit 1
ulimit -s 1024 || exit 1
cd /usr/game || exit 1
export PATH="/usr/game:$PATH"
log() { printf '%s M2DEV: %s\n' "$(date)" "$*" >> "$RUNLOG"; }
# Ensure the known temporary file bridge is actually mounted, rather than
# letting the menu exit normally on a missing native bridge.
if ! [ -d "$BRIDGE" ] || [ -L "$BRIDGE" ] || ! [ -f "$BRIDGE/m2engage" ] ||
   [ "$(stat -c '%d:%i' "$BRIDGE/m2engage")" != "$(stat -c '%d:%i' /var/squashfs/usr/game/m2engage)" ]; then
    log "File bridge is not active; reactivate the tested bridge patch"
    exit 1
fi
if ! /bin/sh "$HELPER" --prepare >> "$RUNLOG" 2>&1; then
    log "XInput preparation failed"
    exit 1
fi
while :; do
    # Clear stale test/startup markers and any previous pending request.
    if [ -L "$REQUEST" ]; then log "Refusing symlink request"; exit 1; fi
    rm -f "$REQUEST" /tmp/.game.exit || exit 1
    log "starting m2engage (launcher PID $$)"
    if m2engage >> "$LOG" 2>&1; then rc=0; else rc=$?; fi
    log "m2engage exit code: $rc"

    # m2-stop.sh / m2-deploy.sh must be able to stop without an accidental
    # relaunch, even if there happened to be a pending remap.
    [ "$rc" = 0 ] || exit "$rc"
    [ ! -d /tmp/m2dev-operation.lock ] && [ ! -d /tmp/m2dev-upload.lock ] || exit 0
    [ -f "$REQUEST" ] && [ ! -L "$REQUEST" ] || exit 0
    n=$(wc -c < "$REQUEST" | tr -d '[:space:]') || exit 1
    case "$n" in 20|23) ;; *) exit 0;; esac
    req=$(cat "$REQUEST") || exit 1
    [ "${#req}" -eq "$n" ] || exit 0
    case "$req" in
        M2REMAP:XINPUT:RESET|M2REMAP:XINPUT:????????) map=${req#M2REMAP:XINPUT:};;
        *) exit 0;;
    esac
    # Consume before processing; never retry a failed/conflicting request.
    rm -f "$REQUEST" || exit 1
    log "XInput request: $map"
    if ! /bin/sh "$HELPER" --apply "$map" >> "$RUNLOG" 2>&1; then
        log "Mapping failed; previous image retained/rolled back where possible. Inspect log before restart."
        exit 1
    fi
    [ ! -d /tmp/m2dev-operation.lock ] && [ ! -d /tmp/m2dev-upload.lock ] || exit 0
    log "XInput mapping applied; relaunching"
done
