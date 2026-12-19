#!/bin/sh
# Persistent XInput translation profile for the verified sntool build.
# The profile is stored on NAND; all executable images are generated in /tmp.
# Never overwrite an active or firmware inode.
set -eu
umask 077
STOCK_MD5=0c39e15f037e90e6db46d905dd46c7f0
FIX_MD5=2dcdf82ec8c3ef9d26b89e8229efd429
TARGET=/bin/sntool
DIR=/tmp/m2controllers
STATE=/var/lib/m2controllers
PROFILE=$STATE/xinput.map
DEFAULT=ABCXYZLR
BASE=$DIR/baseline
NAMES="A B C X Y Z L R"
REC1=$((0x92248))
REC2=$((0x970ac))
say() { printf '%s\n' "M2XINPUT: $*"; }
die() { say "ERROR: $*" >&2; exit 1; }
hash() { h=$(md5sum "$1") || return 1; printf '%s\n' "${h%% *}"; }
hex_at() { hexdump -v -e '1/1 "%02x"' -s "$2" -n "$3" "$1"; }
# Each descriptor maps a physical event to a named virtual output slot.
# Slot 14 is deliberately untouched, as are all other controls.
slot() {
    case "$1" in
        A) echo 44;; B) echo 36;; C) echo 32;; X) echo 48;;
        Y) echo 40;; Z) echo 60;; L) echo 52;; R) echo 64;;
        *) return 1;;
    esac
}
valid_map() {
    [ "${#1}" -eq 8 ] || return 1
    for k in $NAMES; do case "$1" in *"$k"*) ;; *) return 1;; esac; done
}
copy_four() (
    if ! dd if="$1" of="$2" bs=1 skip="$3" seek="$4" count=4 conv=notrunc 2>/dev/null; then
        return 1
    fi
    a=$(hex_at "$1" "$3" 4) || return 1
    [ "${#a}" -eq 8 ] && [ "$a" = "$(hex_at "$2" "$4" 4)" ]
)
# Verify that the current image is EXACTLY the trigger-fixed baseline,
# except for the same permutation of the eight allowed descriptors in
# both records. No other bytes are permitted to differ.
verify_image() (
    base=$1; active=$2
    [ "$(hash "$base")" = "$FIX_MD5" ] || die "unsupported baseline"
    [ -f "$active" ] || die "missing active image"
    [ "$(wc -c < "$active" | tr -d '[:space:]')" = 793728 ] || die "wrong image size"
    [ "$(hash "$active")" != "$FIX_MD5" ] || exit 0
    t=$(mktemp /tmp/m2xinput-verify.XXXXXX) || exit 1
    trap 'rm -f "$t"' 0
    cp "$active" "$t" || exit 1
    seen=
    for k in $NAMES; do
        o=$(slot "$k") || exit 1
        v=$(hex_at "$active" "$((REC1+o))" 4) || exit 1
        [ "${#v}" -eq 8 ] && [ "$v" = "$(hex_at "$active" "$((REC2+o))" 4)" ] || die "record mismatch at $k"
        found=
        for old in $NAMES; do
            oldo=$(slot "$old") || exit 1
            [ "$v" != "$(hex_at "$base" "$((REC1+oldo))" 4)" ] || found=$old
        done
        [ -n "$found" ] || die "unknown descriptor at $k"
        case "$seen" in *"$found"*) die "duplicate descriptor at $k";; esac
        seen=$seen$found
        for rec in "$REC1" "$REC2"; do
            copy_four "$base" "$t" "$((rec+o))" "$((rec+o))" || die "verification copy failed"
        done
    done
    [ "$(hash "$t")" = "$FIX_MD5" ] || die "unowned executable changes"
)
# A requested map is target -> CURRENT virtual source, in ABCXYZLR order.
# Copy from active but start a new image from the immutable fixed baseline.
# RESET uses the baseline itself, not an identity permutation of active.
build_image() (
    base=$1; active=$2; map=$3; out=$4
    [ "$map" = RESET ] || valid_map "$map" || die "invalid permutation"
    verify_image "$base" "$active" || die "invalid active image"
    [ ! -e "$out" ] && [ ! -L "$out" ] || die "output already exists"
    tmp=$(mktemp "$out.XXXXXX") || exit 1
    trap 'rm -f "$tmp"' 0
    trap 'exit 1' HUP INT TERM
    cp "$base" "$tmp" || die "baseline copy failed"
    if [ "$map" != RESET ]; then
        i=1
        for k in $NAMES; do
            src=$(printf '%s' "$map" | cut -c "$i")
            a=$(slot "$src") || exit 1
            o=$(slot "$k") || exit 1
            for rec in "$REC1" "$REC2"; do
                copy_four "$active" "$tmp" "$((REC1+a))" "$((rec+o))" || die "patch write failed ($k)"
            done
            i=$((i+1))
        done
    fi
    verify_image "$base" "$tmp" || die "output verification failed"
    chmod 755 "$tmp" || exit 1
    mv "$tmp" "$out" || exit 1
    say "Generated mapping $map: $(hash "$out")"
)
ours() {
    for f in "$DIR/active-a" "$DIR/active-b"; do
        [ -f "$f" ] && [ ! -L "$f" ] || continue
        if [ "$(stat -c '%d:%i' "$f")" = "$(stat -c '%d:%i' "$TARGET")" ]; then
            printf '%s\n' "$f"
            return 0
        fi
    done
    return 1
}
mount_count() { awk -v p="$TARGET" '$5==p {n++} END {print n+0}' /proc/self/mountinfo; }
# Read the absolute profile. A missing file means the original Xbox layout.
read_profile() {
    if [ ! -e "$PROFILE" ] && [ ! -L "$PROFILE" ]; then
        printf '%s\n' "$DEFAULT"; return 0
    fi
    [ -f "$PROFILE" ] && [ ! -L "$PROFILE" ] || die "invalid profile path"
    [ "$(wc -c < "$PROFILE" | tr -d '[:space:]')" = 9 ] || die "invalid profile length"
    map=$(cat "$PROFILE") || return 1
    valid_map "$map" || die "invalid saved profile"
    printf '%s\n' "$map"
}
# Return the mapping relative to the immutable trigger-fixed baseline.
absolute_map() (
    image=$1; result=
    for k in $NAMES; do
        o=$(slot "$k") || exit 1
        v=$(hex_at "$image" "$((REC1+o))" 4) || exit 1
        found=
        for old in $NAMES; do
            oldo=$(slot "$old") || exit 1
            if [ "$v" = "$(hex_at "$BASE" "$((REC1+oldo))" 4)" ]; then found=$old; break; fi
        done
        [ -n "$found" ] || die "unrecognized descriptor"
        result=$result$found
    done
    valid_map "$result" || die "not a permutation"
    printf '%s\n' "$result"
)
prepare_boot() {
    [ -d "$DIR" ] && [ ! -L "$DIR" ] && [ -d "$STATE" ] && [ ! -L "$STATE" ] ||
        die "invalid state directory"
    [ "$(mount_count)" = 0 ] || die "foreign sntool mount"
    [ "$(hash "$TARGET")" = "$STOCK_MD5" ] || die "unsupported sntool version"
    [ ! -e "$BASE" ] && [ ! -L "$BASE" ] || die "baseline already exists"
    cp "$TARGET" "$BASE" || die "cannot copy stock sntool"
    printf '\002\170\000\057\030\277\001\052\076\321\223\106\224\106\102\210\273\361\001\017\255\370\032\040\255\370\030\300' |
        dd of="$BASE" bs=1 seek=$((0x326a)) conv=notrunc 2>/dev/null || die "trigger fix write failed"
    [ "$(hash "$BASE")" = "$FIX_MD5" ] || die "trigger fix verification failed"
    chmod 500 "$BASE" || exit 1
    map=$(read_profile) || exit 1
    build_image "$BASE" "$BASE" "$map" "$DIR/active-a"
}
check_active() {
    [ "$(mount_count)" = 1 ] && ours >/dev/null || die "missing or foreign active sntool mount"
    [ -f "$BASE" ] && [ ! -L "$BASE" ] || die "missing baseline"
    verify_image "$BASE" "$TARGET" || die "active image verification failed"
    profile=$(read_profile) || exit 1
    absolute=$(absolute_map "$TARGET") || exit 1
    [ "$profile" = "$absolute" ] || die "active mapping does not match saved profile"
}
# A clean exit of the top-level process can precede the termination
# of its children. Ignore zombies, which cannot use the old mapping.
live_pids() {
    for p in $(pidof m2engage 2>/dev/null || :) $(pidof sntool 2>/dev/null || :); do
        case "$p" in ''|*[!0-9]*) continue;; esac
        if awk '{ sub(/^.*\) /, ""); if (NF && $1 != "Z" && $1 != "X") live=1 }
                END { exit !live }' "/proc/$p/stat" 2>/dev/null; then
            printf '%s ' "$p"
        fi
    done
}
stopped() { [ -z "$(live_pids)" ]; }
not_stopping() { [ ! -e /tmp/.game.exit ]; }
wait_stopped() {
    n=0
    while :; do
        not_stopping || die "frontend stop in progress"
        pids=$(live_pids)
        [ -n "$pids" ] || return 0
        [ "$n" -lt 10 ] || die "processes still running after 10 seconds: $pids"
        if [ "$n" = 0 ]; then say "Waiting for process cleanup: $pids"; fi
        sleep 1
        n=$((n+1))
    done
}
rollback() {
    old=$1
    mount --bind "$old" "$TARGET" || die "cannot restore previous mount; reboot"
    [ "$(mount_count)" = 1 ] && [ "$(ours || :)" = "$old" ] || die "previous mount not restored; reboot"
}
apply() (
    map=$1
    [ "$map" = RESET ] || valid_map "$map" || die "invalid permutation"
    wait_stopped
    check_active
    old=$(ours) || exit 1
    case "$old" in
        "$DIR/active-a") next=$DIR/active-b;;
        "$DIR/active-b") next=$DIR/active-a;;
        *) die "unexpected active path";;
    esac
    [ ! -L "$next" ] || die "unexpected symlink"
    rm -f "$next" || die "cannot clear inactive image"
    build_image "$BASE" "$TARGET" "$map" "$next" || die "could not build mapping"
    stopped && not_stopping || die "process or stop operation appeared"
    wanted=$(hash "$next") || die "cannot hash candidate"
    current=$(hash "$TARGET") || die "cannot hash current"
    if [ "$wanted" = "$current" ]; then
        say "Mapping unchanged"
        rm -f "$next"
        return 0
    fi
    absolute=$(absolute_map "$next") || die "cannot derive absolute profile"
    [ ! -L "$PROFILE" ] || die "invalid profile path"
    t=$(mktemp "$STATE/.profile.XXXXXX") || die "cannot stage saved profile"
    trap 'rm -f "$t"' 0
    printf '%s\n' "$absolute" > "$t" || die "cannot write profile"
    sync
    stopped && not_stopping || die "process or stop operation appeared"
    [ "$(mount_count)" = 1 ] && [ "$(ours || :)" = "$old" ] || die "active mount changed"
    umount "$TARGET" || die "could not remove owned sntool mount"
    if [ "$(mount_count)" != 0 ] || [ "$(hash "$TARGET")" != "$STOCK_MD5" ]; then
        rollback "$old"
        die "underlying stock sntool not found"
    fi
    if ! mount --bind "$next" "$TARGET"; then
        rollback "$old"
        die "candidate bind failed; rolled back"
    fi
    if [ "$(mount_count)" != 1 ] || [ "$(ours || :)" != "$next" ] ||
       [ "$(hash "$TARGET")" != "$wanted" ]; then
        umount "$TARGET" || die "candidate verification failed; reboot"
        rollback "$old"
        die "candidate verification failed; rolled back"
    fi
    # Publish the absolute profile only after verifying the new mount.
    if ! mv -f "$t" "$PROFILE"; then
        umount "$TARGET" || die "profile write failed; reboot"
        rollback "$old"
        die "profile write failed; rolled back"
    fi
    sync
    say "Activated: $wanted (saved $absolute)"
)
case "${1:-}" in
    --prepare-boot) [ "$#" = 1 ] || die "usage: --prepare-boot"; prepare_boot;;
    --check-active) [ "$#" = 1 ] || die "usage: --check-active"; stopped && check_active;;
    --apply) [ "$#" = 2 ] || die "usage: --apply MAP"; apply "$2";;
    --build) [ "$#" = 5 ] || die "usage: --build BASE ACTIVE MAP OUTPUT"; build_image "$2" "$3" "$4" "$5";;
    *) die "usage: --prepare-boot | --check-active | --apply MAP | --build BASE ACTIVE MAP OUTPUT";;
esac
