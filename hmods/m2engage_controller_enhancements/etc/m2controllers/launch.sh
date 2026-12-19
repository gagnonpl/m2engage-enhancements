#!/bin/sh
# Invoked only by the normal Hakchi moon-game start function.
# Preserve its environment, cwd, resource limits, stdout/stderr and exit status.
[ "$#" = 1 ] || exit 2
PROC=$1
RUN=/tmp/m2controllers
REQUEST=$RUN/request
HELPER=/etc/m2controllers/xinput.sh
LOG=/tmp/m2controllers-launch.log
log() { printf '%s M2CONTROLLERS: %s\n' "$(date)" "$*" >> "$LOG"; }
while :; do
    # moon-game clears this marker before the initial start and sets it on stop.
    [ ! -e /tmp/.game.exit ] || exit 0
    if [ -L "$REQUEST" ]; then log "Refusing symlink request"; exit 1; fi
    rm -f "$REQUEST" || exit 1
    log "Starting $PROC"
    if "$PROC"; then rc=0; else rc=$?; fi
    log "Frontend exit code: $rc"
    [ "$rc" = 0 ] || exit "$rc"
    [ ! -e /tmp/.game.exit ] || exit 0
    [ -f "$REQUEST" ] && [ ! -L "$REQUEST" ] || exit 0
    n=$(wc -c < "$REQUEST" | tr -d '[:space:]') || exit 1
    case "$n" in 20|23) ;; *) log "Invalid request size"; exit 0;; esac
    req=$(cat "$REQUEST") || exit 1
    [ "${#req}" -eq "$n" ] || exit 0
    case "$req" in
        M2REMAP:XINPUT:RESET|M2REMAP:XINPUT:????????) map=${req#M2REMAP:XINPUT:};;
        *) exit 0;;
    esac
    rm -f "$REQUEST" || exit 1
    log "XInput request: $map"
    if /bin/sh "$HELPER" --apply "$map" >> "$LOG" 2>&1; then
        log "Mapping applied; relaunching"
    else
        log "Mapping failed; checking previous profile"
        [ ! -e /tmp/.game.exit ] || exit 0
        # Restart only if no live M2/sntool process remains and the previous
        # mounted binary and profile are still verified. Never spawn a second
        # frontend after a shutdown timeout or failed rollback.
        if /bin/sh "$HELPER" --check-active >> "$LOG" 2>&1; then
            log "Previous profile intact; relaunching"
        else
            log "Cannot safely relaunch; reboot to recover"
            exit 1
        fi
    fi
done
