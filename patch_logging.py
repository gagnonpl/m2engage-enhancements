from pathlib import Path
import hashlib

data = bytearray(Path("original/m2engage").read_bytes())

assert hashlib.md5(data).hexdigest() == \
    "c9ca272ecd5f79e458aa456edab2ef2d", \
    "Unexpected executable version"

patches = {
    # Normal print callback
    0xEC314: (
        "002840f31780024642f20f739a4288bf"
        "1a4602a9022020f74eee00f00bb8"
    ),

    # Error print callback
    0xEC3F8: (
        "002840f31780024642f20f739a4288bf"
        "1a4602a9022020f7dced00f00bb8"
    ),
}

for address, patch in patches.items():
    offset = address - 0x8000
    patch = bytes.fromhex(patch)
    data[offset:offset + len(patch)] = patch
    print(f"Patched 0x{address:08X}")

Path("build/m2engage_debug").write_bytes(data)

print("MD5:", hashlib.md5(data).hexdigest())
