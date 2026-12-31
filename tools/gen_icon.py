#!/usr/bin/env python3
"""Generate a placeholder 86x86 launcher icon (pure Python, no PIL).

The Sailfish app-icon shape is a rounded square; this draws a squircle base
with a teal 45deg gradient (matching the mockup palette) and a white
terminal ">" prompt glyph. Placeholder until the author supplies a real
Sailfish-shaped icon.
"""
import struct
import zlib
import os

SIZE = 86
OUT = os.path.join("icons", "86x86", "harbour-shortqts.png")


def lerp(a, b, t):
    return a + (b - a) * t


def color_at(dx, dy):
    """dx,dy in [-1,1] relative to centre. Returns (r,g,b) or None if outside."""
    # squircle: superellipse n=3
    v = (abs(dx) ** 3 + abs(dy) ** 3)
    if v > 1.0:
        return None
    # diagonal gradient: light (#6FECFE) top-left -> dark (#006973) bottom-right
    t = (dx + dy + 2.0) / 4.0  # 0..1
    r = int(round(lerp(0x6F, 0x00, t)))
    g = int(round(lerp(0xEC, 0x69, t)))
    b = int(round(lerp(0xFE, 0x73, t)))
    return (r, g, b)


def in_chevron(x, y):
    """A right-pointing '>' glyph centred around x=42, y=43."""
    # triangle: (29,30)-(45,43)-(29,56)
    def side(ax, ay, bx, by, px, py):
        return (px - ax) * (by - ay) - (py - ay) * (bx - ax)
    d1 = side(29, 30, 45, 43, x, y)
    d2 = side(45, 43, 29, 56, x, y)
    d3 = side(29, 56, 29, 30, x, y)
    has_neg = (d1 < 0) or (d2 < 0) or (d3 < 0)
    has_pos = (d1 > 0) or (d2 > 0) or (d3 > 0)
    return not (has_neg and has_pos)


def in_prompt_line(x, y):
    """A short underscore under the chevron."""
    return 52 <= x <= 63 and 54 <= y <= 57


def sample(x, y):
    """Return (r,g,b,a) with 2x2 supersampling for antialiasing."""
    cx = SIZE / 2.0 - 0.5
    cy = SIZE / 2.0 - 0.5
    acc = [0.0, 0.0, 0.0, 0.0]
    for sx in (0.25, 0.75):
        for sy in (0.25, 0.75):
            px = x + sx
            py = y + sy
            dx = (px - cx) / (SIZE / 2.0 - 3.0)
            dy = (py - cy) / (SIZE / 2.0 - 3.0)
            if in_chevron(px, py) or in_prompt_line(px, py):
                acc[0] += 1.0
                acc[1] += 1.0
                acc[2] += 1.0
                acc[3] += 1.0
            else:
                c = color_at(dx, dy)
                if c is not None:
                    acc[0] += c[0]
                    acc[1] += c[1]
                    acc[2] += c[2]
                    acc[3] += 1.0
    a = acc[3] / 4.0
    if a <= 0:
        return (0, 0, 0, 0)
    r = acc[0] / acc[3]
    g = acc[1] / acc[3]
    b = acc[2] / acc[3]
    return (int(round(r)), int(round(g)), int(round(b)), int(round(a * 255)))


def main():
    rows = []
    for y in range(SIZE):
        row = bytearray([0])  # filter type 0
        for x in range(SIZE):
            r, g, b, a = sample(x, y)
            row += bytes((r, g, b, a))
        rows.append(bytes(row))

    raw = b"".join(rows)

    def chunk(tag, data):
        c = tag + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xffffffff)

    ihdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", ihdr)
           + chunk(b"IDAT", zlib.compress(raw, 9))
           + chunk(b"IEND", b""))

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "wb") as f:
        f.write(png)
    print("wrote", OUT, len(png), "bytes")


if __name__ == "__main__":
    main()
