#!/bin/sh
# Temporary test of the existing Squirrel logFileWrite -> Linux file bridge.
# No persistent modifications; stop M2 before activating or disabling.
set -eu
umask 077
TARGET=/var/squashfs/usr/game/m2engage
DIR=/tmp/m2bridge-probe
OUT=$DIR/m2engage
HEADER=7f454c46010101000000000000000000020028000100000011460100340000005c3040000204000534002000080028001b001a00
NOTE=040000001400000003000000474e5500a38e11d18dcc529c6638ee45b4e1d7e06dd4e81f
ORIG_PH=01000000000000000080000000800000c0cb3f00c0cb3f000500000000800000
PATCH_PH=0100000000000000008000000080000068cc3f0068cc3f000500000000800000
HOOK_ORIG=704700bf
HOOK_PATCH=cef3e2bc
PAYLOAD_HEX=70b5002920d00c4620461049082207f434ed002805d020460d4908f454ea002812d1204608f4c4e9ff280dd809480a4908f4a2ea002807d005462046294608f4f8ea284608f4d4e970bd00bf1c4c4000254c40004a4c4000664c40004d3252454d41503a00617070207374617274203d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d3d002f746d702f6d326272696467652d70726f62652f72657175657374007700
PAYLOAD_LEN=168
say() { printf '%s\n' "M2BRIDGE: $*"; }
die() { say "ERROR: $*" >&2; exit 1; }
hex_at() { hexdump -v -e '1/1 "%02x"' -s "$2" -n "$3" "$1"; }
all_zero() {
    data=$(hex_at "$1" "$2" "$3") || return 1
    [ "${#data}" -eq "$(($3 * 2))" ] || return 1
    case "$data" in *[!0]*) return 1;; esac
}
inspect() {
    [ -f "$1" ] && [ -x "$1" ] || return 1
    [ "$(wc -c < "$1" | tr -d '[:space:]')" = 4207764 ] || return 1
    [ "$(hex_at "$1" 0 52)" = "$HEADER" ] || return 1
    [ "$(hex_at "$1" 368 36)" = "$NOTE" ] || return 1
    ph=$(hex_at "$1" $((0x94)) 32) || return 1
    hook=$(hex_at "$1" $((0x2e1f8)) 4) || return 1
    if [ "$ph" = "$ORIG_PH" ] && [ "$hook" = "$HOOK_ORIG" ]; then
        all_zero "$1" $((0x3fcbc0)) $((0x3fd000-0x3fcbc0)) || return 1
        printf 'original\n'
    elif [ "$ph" = "$PATCH_PH" ] && [ "$hook" = "$HOOK_PATCH" ]; then
        [ "$(hex_at "$1" $((0x3fcbc0)) "$PAYLOAD_LEN")" = "$PAYLOAD_HEX" ] || return 1
        all_zero "$1" $((0x3fcbc0+PAYLOAD_LEN)) $((0x3fd000-0x3fcbc0-PAYLOAD_LEN)) || return 1
        printf 'patched\n'
    else
        return 1
    fi
}
patch() (
    src=$1; dst=$2
    [ "$(inspect "$src")" = original ] || die "unsupported/conflicting executable"
    [ ! -e "$dst" ] && [ ! -L "$dst" ] || die "output already exists: $dst"
    temp=$(mktemp "$dst.XXXXXX") || die "cannot create staging file"
    trap 'rm -f "$temp"' 0
    trap 'exit 1' HUP INT TERM
    cp -p "$src" "$temp" || die "copy failed"
    printf '\150\314\077\000\150\314\077\000' | dd of="$temp" bs=1 seek=$((0xa4)) conv=notrunc 2>/dev/null || die "patch write failed"
    printf '\316\363\342\274' | dd of="$temp" bs=1 seek=$((0x2e1f8)) conv=notrunc 2>/dev/null || die "patch write failed"
    printf '\160\265\000\051\040\320\014\106\040\106\020\111\010\042\007\364\064\355\000\050\005\320\040\106\015\111\010\364\124\352\000\050\022\321\040\106\010\364\304\351\377\050\015\330\011\110\012\111\010\364\242\352\000\050\007\320\005\106\040\106\051\106\010\364\370\352\050\106\010\364\324\351\160\275\000\277\034\114\100\000\045\114\100\000\112\114\100\000\146\114\100\000\115\062\122\105\115\101\120\072\000\141\160\160\040\163\164\141\162\164\040\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\075\000\057\164\155\160\057\155\062\142\162\151\144\147\145\055\160\162\157\142\145\057\162\145\161\165\145\163\164\000\167\000' | dd of="$temp" bs=1 seek=$((0x3fcbc0)) conv=notrunc 2>/dev/null || die "patch write failed"
    chmod +x "$temp" || die "chmod failed"
    [ "$(inspect "$temp")" = patched ] || die "output verification failed"
    mv "$temp" "$dst" || die "publish failed"
    say "Bridge prepared: $(md5sum "$dst")"
)
stopped() {
    [ -z "$(pidof m2engage 2>/dev/null || :)" ] || die "stop M2 using /root/m2-stop.sh first"
}
top_is_ours() {
    [ -f "$OUT" ] && [ ! -L "$OUT" ] &&
    [ "$(stat -c '%d:%i' "$OUT")" = "$(stat -c '%d:%i' "$TARGET")" ]
}
case "${1:-}" in
    --check)
        [ "$#" = 2 ] || die "usage: $0 --check INPUT"
        inspect "$2" || die "unsupported/conflicting executable"
        ;;
    --activate)
        [ "$#" = 1 ] || die "usage: $0 --activate"
        stopped
        [ ! -e "$DIR" ] && [ ! -L "$DIR" ] || die "$DIR already exists; remove only after undoing any test mount"
        [ "$(inspect "$TARGET")" = original ] || die "unsupported/conflicting active executable"
        mkdir -m 700 "$DIR"
        if ! patch "$TARGET" "$OUT"; then rm -f "$OUT"; rmdir "$DIR"; exit 1; fi
        # A deliberate temporary top bind of the CURRENT active executable.
        # The Extended Buttons / Debug Support bind mount below remains intact.
        if ! mount --bind "$OUT" "$TARGET"; then
            rm -f "$OUT"; rmdir "$DIR"; die "bind mount failed"
        fi
        if ! top_is_ours || [ "$(inspect "$TARGET")" != patched ]; then
            umount "$TARGET" || die "mount check failed; could not roll back"
            rm -f "$OUT"; rmdir "$DIR"; die "mount check failed"
        fi
        say "Temporary probe active. Start M2 and read $DIR/request"
        ;;
    --disable)
        [ "$#" = 1 ] || die "usage: $0 --disable"
        stopped
        top_is_ours || die "not our top mount; refusing to unmount anything"
        umount "$TARGET" || die "unmount failed"
        if top_is_ours; then die "our executable is still mounted"; fi
        rm -f "$OUT" "$DIR/request"
        rmdir "$DIR"
        say "Probe removed; previous executable mount restored"
        ;;
    *)
        [ "$#" = 2 ] || die "usage: $0 INPUT OUTPUT | --check INPUT | --activate | --disable"
        patch "$1" "$2"
        ;;
esac
