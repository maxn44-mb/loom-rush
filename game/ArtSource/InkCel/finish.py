"""Bake the optional still optical falloff into a small translucent plate."""
from pathlib import Path
import math
import random
import struct
import zlib

width = 384
rng = random.Random(1934)
rows = bytearray()
for y in range(width):
    rows.append(0)
    for x in range(width):
        distance = math.hypot(2 * x / (width - 1) - 1, 2 * y / (width - 1) - 1)
        rim = max(0, distance - 0.56) ** 1.8
        rows.extend((57, 33, 51, round(30 * rim + rng.uniform(0, 2))))

def chunk(name, body):
    return struct.pack(">I", len(body)) + name + body + struct.pack(">I", zlib.crc32(name + body))

png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, width, 8, 6, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b"")
(Path(__file__).resolve().parents[2] / "App/Art/RoomArt/cel_paper_finish.png").write_bytes(png)
