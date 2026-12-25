"""Paints the three pictures of the bricks in examples/materials."""
import struct
import sys
import zlib

import numpy as np

SIZE, ROWS, COLUMNS, GAP = 256, 8, 4, 4
chance = np.random.default_rng(7)
y, x = np.mgrid[0:SIZE, 0:SIZE]
high, wide = SIZE // ROWS, SIZE // COLUMNS
row = y // high
shifted = (x + (row % 2) * wide // 2) % SIZE
column = shifted // wide
rim = np.minimum.reduce([shifted % wide, wide - 1 - shifted % wide, y % high, high - 1 - y % high])
height = np.clip((rim - GAP / 2) / 6, 0, 1)
grain = chance.normal(0, 1, (SIZE, SIZE))
grain = sum(np.roll(grain, (i, j), (0, 1)) for i in range(3) for j in range(3)) / 9
tone = chance.uniform(0.75, 1.1, (ROWS, COLUMNS))[row, column]
brick = np.array([165, 74, 52]) * (tone + grain * 0.12)[..., None]
mortar = np.array([176, 168, 156]) * (0.95 + grain * 0.1)[..., None]
colour = mortar + (brick - mortar) * height[..., None]
bumps = height * 5 + grain * 0.7
across = (np.roll(bumps, -1, 1) - np.roll(bumps, 1, 1)) / 2
down = (np.roll(bumps, -1, 0) - np.roll(bumps, 1, 0)) / 2
normal = np.dstack([-across, down, np.ones_like(bumps)])
normal /= np.linalg.norm(normal, axis=2, keepdims=True)
orm = np.dstack([(0.55 + 0.45 * height) * 255, (0.95 - 0.35 * height + grain * 0.05) * 255, np.zeros_like(height)])


def chunk(kind, body):
    return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))


for name, pixels in (("bricks", colour), ("bricks_normal", normal * 127.5 + 127.5), ("bricks_orm", orm)):
    rows = np.clip(pixels, 0, 255).astype(np.uint8).reshape(SIZE, SIZE * 3)
    lines = b"".join(b"\0" + line.tobytes() for line in rows)
    with open(f"{sys.argv[1]}/{name}.png", "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(lines, 9)) + chunk(b"IEND", b""))
