#!/usr/bin/env python3
"""Check a picture file (SEQ, 2002 bytes) saved by the PETSCII Editor.

    check_pic.py FILE.prg TEXT COLOR    FILE starts with TEXT in COLOR
    check_pic.py FILE.prg --same OTHER  FILE has the same bytes as OTHER
"""
import sys

data = open(sys.argv[1], "rb").read()
problems = []
if len(data) != 2002:
    problems.append(f"length {len(data)}, expected 2002")
if sys.argv[2] == "--same":
    if data != open(sys.argv[3], "rb").read():
        problems.append(f"differs from {sys.argv[3]}")
else:
    text, color = sys.argv[2], int(sys.argv[3])
    for i, ch in enumerate(text):
        code = ord(ch) - 0x40 if ch.isalpha() else ord(ch)
        if data[i] != code:
            problems.append(f"char {i}: {data[i]:02x}, expected {code:02x}")
        if data[1000 + i] != color:
            problems.append(f"color {i}: {data[1000 + i]}, expected {color}")
print("; ".join(problems) if problems else "ok")
sys.exit(1 if problems else 0)
