#!/usr/bin/env python3
"""Count the Soul Laser Base screen's drawn pixels in a screenshot.

The screen draws each element in one ARGB colour (see `src/lib.rs`), so an exact
pixel count names one element:

    python3 tools/parse_gui.py SHOT.png      ->  TANK PROG HEAD MARKER BG
    python3 tools/parse_gui.py SHOT.png --particles  ->  the particle pixel count

- TANK   the soul tank's fill (0xFF22AAFF)
- PROG   the progress arrow's shaft (0xFF22BB22)
- HEAD   the arrow's head (0xFF33CC33)
- MARKER the 4x4 scale marker (0xFF445566): MARKER = 16 x GUI-scale^2
- BG     both bars' background (0xFF102030)

`--particles` counts the pixels of the SCULK_SOUL sprite's bright palette (the
teal/cyan texels of `assets/minecraft/textures/particle/sculk_soul_*.png`), with
a tolerance for the renderer's filtering. It is the differential the pipe's
particle leg is asserted with: the same pipe at chance 1.0 must draw some, at
0.0 none.

It reads only a non-interlaced 8-bit RGB/RGBA PNG, which is what the game writes,
and needs no third-party module (`zlib` is the stdlib).
"""
from __future__ import annotations

import struct
import sys
import zlib

COLOURS = {
    "TANK": (0x22, 0xAA, 0xFF),
    "PROG": (0x22, 0xBB, 0x22),
    "HEAD": (0x33, 0xCC, 0x33),
    "MARKER": (0x44, 0x55, 0x66),
    "BG": (0x10, 0x20, 0x30),
}

# The two brightest texels of the 26.3 sculk_soul sprite frames. The pipe's own
# textures are darker (their brightest is 41,223,235 and 0,146,149), so a tight
# tolerance keeps them out: the dark teal 11,135,138 was dropped because
# 0,146,149 is within 12 of it.
PARTICLE_COLOURS = ((96, 245, 250), (1, 167, 172))
PARTICLE_TOLERANCE = 8


def read_png(path: str) -> tuple[int, int, int, bytes]:
    """(width, height, channels, unfiltered pixels) of an 8-bit non-interlaced PNG."""
    data = open(path, "rb").read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{path}: not a PNG")
    pos, width, height, depth, kind, interlace, idat = 8, 0, 0, 0, 0, 0, b""
    while pos < len(data):
        (length,) = struct.unpack(">I", data[pos : pos + 4])
        ctype = data[pos + 4 : pos + 8]
        body = data[pos + 8 : pos + 8 + length]
        if ctype == b"IHDR":
            width, height, depth, kind, _compression, _filter, interlace = struct.unpack(
                ">IIBBBBB", body[:13]
            )
        elif ctype == b"IDAT":
            idat += body
        elif ctype == b"IEND":
            break
        pos += 12 + length
    if depth != 8 or interlace != 0 or kind not in (2, 6):
        raise SystemExit(
            f"{path}: unsupported PNG (depth {depth}, colour type {kind}, interlace {interlace});"
            " expected 8-bit RGB/RGBA, non-interlaced"
        )
    channels = 3 if kind == 2 else 4
    raw = zlib.decompress(idat)
    stride = width * channels
    out = bytearray()
    prev = bytearray(stride)
    pos = 0
    for _ in range(height):
        ftype = raw[pos]
        line = bytearray(raw[pos + 1 : pos + 1 + stride])
        pos += 1 + stride
        if ftype == 1:  # Sub
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 0xFF
        elif ftype == 2:  # Up
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 0xFF
        elif ftype == 3:  # Average
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + prev[i]) >> 1)) & 0xFF
        elif ftype == 4:  # Paeth
            for i in range(stride):
                a = line[i - channels] if i >= channels else 0
                b = prev[i]
                c = prev[i - channels] if i >= channels else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pred = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pred) & 0xFF
        elif ftype != 0:
            raise SystemExit(f"{path}: bad filter {ftype}")
        out += line
        prev = line
    return width, height, channels, bytes(out)


def count_particles(pixels: bytes, channels: int) -> int:
    """Pixels matching the sculk-soul palette within `PARTICLE_TOLERANCE`."""
    total = 0
    for i in range(0, len(pixels), channels):
        rgb = (pixels[i], pixels[i + 1], pixels[i + 2])
        if any(
            all(abs(a - b) <= PARTICLE_TOLERANCE for a, b in zip(rgb, colour))
            for colour in PARTICLE_COLOURS
        ):
            total += 1
    return total


def main() -> int:
    args = [arg for arg in sys.argv[1:] if not arg.startswith("--")]
    flags = {arg for arg in sys.argv[1:] if arg.startswith("--")}
    if len(args) != 1 or flags - {"--particles"}:
        raise SystemExit(__doc__)
    width, height, channels, pixels = read_png(args[0])
    if "--particles" in flags:
        print(count_particles(pixels, channels))
        print(f"# {width}x{height} px, {channels} channels", file=sys.stderr)
        return 0
    counts = dict.fromkeys(COLOURS, 0)
    for i in range(0, len(pixels), channels):
        rgb = (pixels[i], pixels[i + 1], pixels[i + 2])
        for name, colour in COLOURS.items():
            if rgb == colour:
                counts[name] += 1
                break
    print(" ".join(str(counts[name]) for name in ("TANK", "PROG", "HEAD", "MARKER", "BG")))
    print(f"# {width}x{height} px, {channels} channels", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
