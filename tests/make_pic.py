#!/usr/bin/env python3
"""Write test files for the PETSCII Editor tests.

    make_pic.py picture OUT      a known 2002-byte picture (write it as SEQ)
    make_pic.py decoy OUT        an 8-block PRG: right size, wrong type
"""
import sys


def picture():
    screen = bytearray()
    colors = bytearray()
    for row in range(25):
        for col in range(40):
            screen.append(0xA0)                  # reverse space: solid cell
            colors.append((row + col) % 16)      # diagonal rainbow stripes
    text = "LOADED OK"
    start = 12 * 40 + 15
    for i, ch in enumerate(text):
        screen[start + i] = ord(ch) - 0x40 if ch.isalpha() else 0x20
        colors[start + i] = 1
    return bytes(screen) + bytes(colors) + bytes([2, 0])


def decoy():
    return bytes([0x01, 0x08]) + bytes(2000)


kind, out = sys.argv[1], sys.argv[2]
data = picture() if kind == "picture" else decoy()
with open(out, "wb") as f:
    f.write(data)
