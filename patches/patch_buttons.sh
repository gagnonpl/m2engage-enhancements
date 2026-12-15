#!/bin/sh
# M2Engage Extended Button Support (Genesis / Mega Drive Mini).
# POSIX shell + BusyBox. Never modifies the input executable in place.
# Usage: patch_buttons.sh INPUT OUTPUT | patch_buttons.sh --check INPUT
set -eu

fail() { printf '%s\n' "ERROR: $*" >&2; exit 1; }
usage() { printf '%s\n' "Usage: $0 INPUT OUTPUT" "       $0 --check INPUT" >&2; exit 2; }
[ "$#" -eq 2 ] || usage
check_only=0
if [ "$1" = --check ]; then
    check_only=1
    src=$2
else
    src=$1
    dst=$2
fi
case "$src" in /*) ;; *) src=./$src ;; esac
[ -f "$src" ] && [ -r "$src" ] || fail "not a readable executable: $src"

# Fixed-offset patch for the known stock ELF layout. The build ID is a
# layout identifier, NOT a checksum of a possibly already patched file.
elf_header=7f454c46010101000000000000000000020028000100000011460100340000005c3040000204000534002000080028001b001a00
build_note=040000001400000003000000474e5500a38e11d18dcc529c6638ee45b4e1d7e06dd4e81f
table_offset=$((0x3F8690))
patch_offset=$((0x3F86A8))
original=00080000020000000100000000040000008000000040000000000000000000000400000008000000
patched=00080000020000000100000000040000008000000040000000020000000100000400000008000000

hex_at() { hexdump -v -e '1/1 "%02x"' -s "$2" -n "$3" "$1"; }
inspect() {
    [ "$(hex_at "$1" 0 52)" = "$elf_header" ] || fail "unexpected ELF header: $1"
    [ "$(hex_at "$1" $((0x170)) 36)" = "$build_note" ] || fail "unsupported M2 build: $1"
    table=$(hex_at "$1" "$table_offset" 40) || fail "cannot read controller table"
    case "$table" in
        "$original") state=original ;;
        "$patched") state=patched ;;
        *) fail "unexpected controller table (conflicting patch or unsupported binary): $table" ;;
    esac
}
inspect "$src"
printf '%s\n' "Input button table: $state"
[ "$check_only" -eq 0 ] || exit 0

# New output only: prevents accidentally overwriting firmware, an existing
# payload, or a bind-mount target. Use a writable directory (NAND or /tmp).
case "$dst" in /*) ;; *) dst=./$dst ;; esac
[ ! -e "$dst" ] && [ ! -L "$dst" ] || fail "output already exists: $dst"
tmp=$(mktemp "${dst}.tmp.XXXXXX") || fail "cannot create temporary executable"
trap 'rm -f "$tmp"' 0
trap 'exit 1' HUP INT TERM
cp -p "$src" "$tmp" || fail "cannot copy executable"
# Check the staged copy too, then patch only the two DWORDs.
inspect "$tmp"
if [ "$state" = original ]; then
    printf '\000\002\000\000\000\001\000\000' |
        dd of="$tmp" bs=1 seek="$patch_offset" conv=notrunc 2>/dev/null || fail "patch write failed"
fi
inspect "$tmp"
[ "$state" = patched ] || fail "patch verification failed"
# Publish the completed file without replacing any existing destination.
# Hard links are supported on the Mini's ext4 NAND and tmpfs.
[ ! -e "$dst" ] && [ ! -L "$dst" ] || fail "output appeared during patching: $dst"
ln "$tmp" "$dst" || fail "cannot publish output (use ext4 or tmpfs)"
printf '%s\n' "Extended button support enabled: $dst"
md5sum "$dst"
