from pathlib import Path
import struct
import hashlib

p = Path("build/m2engage_debug")
data = bytearray(p.read_bytes())

assert hashlib.md5(data).hexdigest() == \
    "8c8a26456f274435883928e5f253afc5"

offset = 0x4006A8 - 0x8000

assert data[offset:offset+8] == bytes(8)

struct.pack_into("<II", data, offset, 0x200, 0x100)

p.write_bytes(data)

print("MD5:", hashlib.md5(data).hexdigest())