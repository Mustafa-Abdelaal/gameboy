#!/usr/bin/env python3
"""Which blocks does a block need? Reads the exporter's CABMap (maps/<label>.bin).  gi_deps.py <map.bin> <block.blk> [depth]"""
import collections, struct, sys

def read(path):
    d = open(path, "rb").read()
    pos = 0
    def num(fmt):
        nonlocal pos
        v = struct.unpack_from(fmt, d, pos)[0]
        pos += struct.calcsize(fmt)
        return v
    def text():
        nonlocal pos
        n = shift = 0
        while True:
            b = d[pos]; pos += 1
            n |= (b & 0x7F) << shift; shift += 7
            if b < 128: break
        s = d[pos:pos + n].decode("utf-8", "replace"); pos += n
        return s
    base, cabs = text(), {}
    for _ in range(num("<i")):
        name, rel, _offset = text(), text(), num("<q")
        cabs[name.lower()] = (rel, [text().lower() for _ in range(num("<i"))])
    return base, cabs

def needed(cabs, block, depth):
    """Blocks reached from any file in `block`, with how many files each holds that are needed."""
    seen = {n for n, (rel, _) in cabs.items() if rel.endswith(block)}
    front = set(seen)
    for _ in range(depth):
        front = {x for n in front for x in cabs.get(n, ("", []))[1]} - seen
        seen |= front
    return collections.Counter(cabs[n][0] for n in seen if n in cabs)

if __name__ == "__main__":
    base, cabs = read(sys.argv[1])
    found = needed(cabs, sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 9)
    for rel, n in found.most_common():
        print(rel, n)
