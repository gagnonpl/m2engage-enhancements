#!/bin/sh
# Shared development helpers. Source from start/stop only.
SRC=/var/lib/m2dev
BIN=/usr/game/alldata.bin
PSB=/usr/game/alldata.psb.m
LOCK=/tmp/m2dev-operation.lock
PIDFILE=/tmp/m2dev-launch.pid
LOG=/tmp/.game.log
RUNLOG=/tmp/m2dev-launch.log

say() { printf '%s\n' "M2DEV: $*"; }
die() { say "ERROR: $*" >&2; exit 1; }
lock_operation() {
    mkdir "$LOCK" 2>/dev/null || die "operation locked ($LOCK); check its owner before removing it"
    trap 'rm -f "$LOCK/pid"; rmdir "$LOCK"' 0
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "$$" > "$LOCK/pid" || die "cannot record lock owner"
}

# Match exact argv entries, not substrings in grep/pkill command lines.
find_argv() {
    for proc in /proc/[0-9]*; do
        [ -r "$proc/cmdline" ] || continue
        if tr '\000' '\n' < "$proc/cmdline" 2>/dev/null | awk -v a="$1" -v b="${2:-}" '
            $0 == a { x=1 } $0 == b { y=1 }
            END { exit !(x && (b == "" || y)) }'; then
            printf '%s\n' "${proc##*/}"
        fi
    done
}
stock_launchers() { find_argv /etc/init.d/moon-game start; }
shutdown_pids() { find_argv shutdown-detection; find_argv /usr/bin/shutdown-detection; find_argv /var/squashfs/usr/bin/shutdown-detection; }
# Ignore zombies: they cannot execute shutdown-detection or touch the archive.
alive() {
    [ -r "/proc/$1/stat" ] && awk '{ sub(/^.*\) /, ""); exit ($1 == "Z" || $1 == "X") }' "/proc/$1/stat" 2>/dev/null
}
launcher_pid() {
    [ -r "$PIDFILE" ] || return 1
    read -r p < "$PIDFILE" || return 1
    case "$p" in ''|*[!0-9]*) return 1;; esac
    alive "$p" || return 1
    tr '\000' '\n' < "/proc/$p/cmdline" 2>/dev/null | grep -Fxq "$SCRIPT_DIR/m2-launch.sh" || return 1
    printf '%s\n' "$p"
}
m2_pids() { for p in $(pidof m2engage 2>/dev/null); do if alive "$p"; then printf '%s\n' "$p"; fi; done; }

mount_count() { awk -v p="$1" '$5 == p { n++ } END { print n+0 }' /proc/self/mountinfo; }
mount_device() { awk '$5 == "/var/lib" { d=$3 } END { print d }' /proc/self/mountinfo; }
owned_mount() {
    dev=$(mount_device)
    [ -n "$dev" ] || return 1
    awk -v p="$2" -v r="/m2dev/$1" -v d="$dev" '
        $5 == p { n++; if ($4 == r && $3 == d) good++ }
        END { exit !(n == 1 && good == 1) }' /proc/self/mountinfo
}
verify_mount() {
    owned_mount "$1" "$2" || return 1
    # Detect a stale mount to an old inode even if the source pathname matches.
    s=$(stat -c '%d:%i' "$SRC/$1") || return 1
    t=$(stat -c '%d:%i' "$2") || return 1
    [ "$s" = "$t" ]
}
check_target() {
    [ "$(mount_count "$2")" = 0 ] || owned_mount "$1" "$2" || die "unexpected or stacked mount at $2"
}
check_targets() {
    check_target alldata.bin "$BIN"
    check_target alldata.psb.m "$PSB"
}
check_payload() {
    [ -s "$SRC/alldata.bin" ] && [ -s "$SRC/alldata.psb.m" ] || die "missing archive"
    [ -s "$SRC/payload.md5" ] || die "missing payload.md5"
    awk 'NF != 2 { bad=1 } $2 == "alldata.bin" { b++ } $2 == "alldata.psb.m" { c++ } END { exit (bad || NR != 2 || b != 1 || c != 1) }' "$SRC/payload.md5" || die "invalid payload manifest"
    (cd "$SRC" && md5sum -c payload.md5) || die "payload checksum mismatch"
}
show_mounts() { awk -v b="$BIN" -v c="$PSB" '$5 == b || $5 == c' /proc/self/mountinfo; }
