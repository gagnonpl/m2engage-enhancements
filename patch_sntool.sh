#!/bin/sh
# Hakchi sntool, verified build 5833d00 (2020-03-29).
# Fix missing opposite-direction EV_KEY releases for axes.
# No controller table changes. No writes to the installed executable.
set -eu

STOCK_MD5=0c39e15f037e90e6db46d905dd46c7f0
PATCHED_MD5=2dcdf82ec8c3ef9d26b89e8229efd429
OFFSET=$((0x326a))
TEST=/tmp/sntool-xinput-test

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
hash() { h=$(md5sum "$1") || return 1; printf '%s\n' "${h%% *}"; }
classify() {
    [ -f "$1" ] || die "not a regular file: $1"
    case "$(hash "$1")" in
        "$STOCK_MD5") echo original ;;
        "$PATCHED_MD5") echo patched ;;
        *) die "unsupported sntool binary: $1 (MD5 $(hash "$1"))" ;;
    esac
}

patch_copy() (
    src=$1; dst=$2
    state=$(classify "$src") || exit 1
    [ "$state" = original ] || die "source is already patched"
    [ ! -e "$dst" ] && [ ! -L "$dst" ] || die "output already exists: $dst"
    tmp=$(mktemp "$dst.tmp.XXXXXX") || die "cannot create staging file"
    trap 'rm -f "$tmp"' 0
    trap 'exit 1' HUP INT TERM
    cp "$src" "$tmp"
    [ "$(hash "$tmp")" = "$STOCK_MD5" ] || die "source changed during copy"
    # In-place Thumb-2 rewrite of 28 bytes at file offset / VA 0x326a.
    # if (direction != 0 && opposite->type != EV_KEY) skip opposite.
    # EV_KEY release and EV_ABS neutral paths otherwise remain intact.
    printf '\002\170\000\057\030\277\001\052\076\321\223\106\224\106\102\210\273\361\001\017\255\370\032\040\255\370\030\300' |
        dd of="$tmp" bs=1 seek="$OFFSET" conv=notrunc 2>/dev/null
    [ "$(hash "$tmp")" = "$PATCHED_MD5" ] || die "patched checksum mismatch"
    chmod 755 "$tmp"
    mv "$tmp" "$dst"
    printf 'Trigger fix enabled: %s\n' "$dst"
    md5sum "$dst"
)

mount_test() {
    [ "$(id -u)" = 0 ] || die "run as root on the Mini"
    target=$(readlink -f /bin/sntool) || die "cannot resolve /bin/sntool"
    [ -f "$target" ] || die "sntool not found: $target"
    [ -r /proc/self/mountinfo ] || die "cannot inspect mounts"
    if awk -v t="$target" '$5 == t {found=1} END {exit !found}' /proc/self/mountinfo; then
        die "a mount already exists at $target; reboot or investigate before testing"
    fi
    [ -z "$(pidof m2engage 2>/dev/null || :)" ] || die "stop M2 with m2-stop.sh first"
    [ -z "$(pidof sntool 2>/dev/null || :)" ] || die "sntool still running; stop and inspect the remaining processes first"
    state=$(classify "$target") || exit 1
    [ "$state" = original ] || die "the active sntool is not original"
    if [ -e "$TEST" ] || [ -L "$TEST" ]; then
        [ ! -L "$TEST" ] && [ -f "$TEST" ] && [ -x "$TEST" ] || die "unexpected test file: $TEST"
        state=$(classify "$TEST") || exit 1
        [ "$state" = patched ] || die "unexpected test file: $TEST"
    else
        patch_copy "$target" "$TEST"
    fi
    [ -z "$(pidof m2engage 2>/dev/null || :)" ] &&
        [ -z "$(pidof sntool 2>/dev/null || :)" ] || die "a game or sntool process appeared; refusing to mount"
    mount --bind "$TEST" "$target" || die "bind mount failed"
    if [ "$(hash "$target")" != "$PATCHED_MD5" ] ||
       [ "$(stat -c '%d:%i' "$TEST")" != "$(stat -c '%d:%i' "$target")" ]; then
        umount "$target" || die "verification failed and unmount failed; reboot"
        die "mount verification failed; rolled back"
    fi
    printf 'Temporary test mount active: %s -> %s\n' "$TEST" "$target"
    md5sum /bin/sntool
    echo 'Start M2 normally with m2-start.sh. Reboot to revert.'
}

case "${1:-}" in
    --check)
        [ "$#" -le 2 ] || die "usage: $0 --check [FILE]"
        file=${2:-/bin/sntool}
        state=$(classify "$file") || exit 1
        printf 'sntool: %s\n' "$state"
        md5sum "$file"
        ;;
    --mount-test)
        [ "$#" = 1 ] || die "usage: $0 --mount-test"
        mount_test
        ;;
    *)
        [ "$#" = 2 ] || die "usage: $0 --check [FILE] | --mount-test | INPUT OUTPUT"
        patch_copy "$1" "$2"
        ;;
esac
