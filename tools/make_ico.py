#!/usr/bin/env python3
"""Packs PNG images into a Windows .ico (each kept as PNG, which Windows reads since Vista).
   python3 tools/make_ico.py out.ico a16.png a32.png a48.png a256.png
The sizes are read from each PNG's header. The Windows app's icon, src/qt/app.ico, is made this way from
assets/AppIcon.png (scaled with sips on the Mac)."""
import struct
import sys


def size(png):
    if png[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit("not a PNG")
    return struct.unpack(">II", png[16:24])


def main():
    out, files = sys.argv[1], sys.argv[2:]
    images = [open(f, "rb").read() for f in files]
    head = struct.pack("<HHH", 0, 1, len(images))
    entries, offset = b"", 6 + 16 * len(images)
    for png in images:
        w, h = size(png)
        entries += struct.pack("<BBBBHHII", w % 256, h % 256, 0, 0, 1, 32, len(png), offset)
        offset += len(png)
    with open(out, "wb") as f:
        f.write(head + entries + b"".join(images))


main()
