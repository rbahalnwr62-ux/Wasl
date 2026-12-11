#!/usr/bin/env python3
import math
import os
import struct
import zlib


SIZE = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "assets")
os.makedirs(OUT, exist_ok=True)


def inside_polygon(x, y, points):
    inside = False
    j = len(points) - 1
    for i, (xi, yi) in enumerate(points):
        xj, yj = points[j]
        if (yi > y) != (yj > y):
            crossing = (xj - xi) * (y - yi) / (yj - yi) + xi
            if x < crossing:
                inside = not inside
        j = i
    return inside


def png(path, pixels):
    raw = b"".join(b"\x00" + bytes(channel for pixel in row for channel in pixel) for row in pixels)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    header = struct.pack(">2I5B", SIZE, SIZE, 8, 6, 0, 0, 0)
    with open(path, "wb") as file:
        file.write(b"\x89PNG\r\n\x1a\n")
        file.write(chunk(b"IHDR", header))
        file.write(chunk(b"IDAT", zlib.compress(raw, 9)))
        file.write(chunk(b"IEND", b""))


mark = [
    (145, 128), (214, 128), (300, 274), (300, 128), (367, 128),
    (367, 384), (299, 384), (212, 236), (212, 384), (145, 384),
]
icon_rows = []
foreground_rows = []
for y in range(SIZE):
    icon_row = []
    foreground_row = []
    for x in range(SIZE):
        t = (x + y * 0.45) / (SIZE * 1.45)
        color = (
            int(103 + (159 - 103) * t),
            int(83 + (119 - 83) * t),
            int(220 + (255 - 220) * t),
            255,
        )
        rounded = True
        radius = 108
        if x < radius and y < radius:
            rounded = (x - radius) ** 2 + (y - radius) ** 2 <= radius ** 2
        elif x >= SIZE - radius and y < radius:
            rounded = (x - SIZE + radius) ** 2 + (y - radius) ** 2 <= radius ** 2
        elif x < radius and y >= SIZE - radius:
            rounded = (x - radius) ** 2 + (y - SIZE + radius) ** 2 <= radius ** 2
        elif x >= SIZE - radius and y >= SIZE - radius:
            rounded = (x - SIZE + radius) ** 2 + (y - SIZE + radius) ** 2 <= radius ** 2

        glyph = inside_polygon(x, y, mark)
        if rounded:
            icon_row.append((255, 255, 255, 255) if glyph else color)
        else:
            icon_row.append((11, 12, 16, 0))
        foreground_row.append((255, 255, 255, 255) if glyph else (0, 0, 0, 0))
    icon_rows.append(icon_row)
    foreground_rows.append(foreground_row)

png(os.path.join(OUT, "nova_icon.png"), icon_rows)
png(os.path.join(OUT, "nova_foreground.png"), foreground_rows)
