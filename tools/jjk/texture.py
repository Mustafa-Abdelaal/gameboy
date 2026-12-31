#!/usr/bin/env python3
"""A 4096x4096 BC7 colour texture with one stored size (retoc unpack) to .dds, which Blender and Godot read.

python3 -I tools/jjk/texture.py <T_*.uasset> <out.dds>
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from uasset_common import read  # noqa: E402

b = read(sys.argv[1])
TAIL = 24                                  # width, height, depth and 12 more bytes after the pixels
width, height = struct.unpack_from('<2I', b, len(b) - TAIL)
size = width * height                      # BC7 is one byte per pixel
if b'PF_BC7\0' not in b[:600] or len(b) < size + TAIL:
    sys.exit('not a one-size BC7 texture')
head = struct.pack('<4s7I44x', b'DDS ', 124, 0x1 | 0x2 | 0x4 | 0x1000 | 0x80000, height, width, size, 0, 1)
head += struct.pack('<2I4s5I', 32, 0x4, b'DX10', 0, 0, 0, 0, 0)
head += struct.pack('<5I', 0x1000, 0, 0, 0, 0) + struct.pack('<5I', 99, 3, 0, 1, 0)   # 99 = BC7 sRGB
Path(sys.argv[2]).write_bytes(head + b[len(b) - TAIL - size:len(b) - TAIL])
