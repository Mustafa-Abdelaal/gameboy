#!/usr/bin/env python3
"""List a Godot 4.x PCK (format v2-v4, unencrypted directory) and sum its sizes.
Usage: python3 -I pck_list.py game.pck [project_dir] [top_n]
With project_dir, imported files (.godot/imported/...) are charged to the source
file's folder by reading the project's *.import files."""
import struct, sys, collections, re, os

def read(path):
    with open(path, 'rb') as f:
        magic, ver, ma, mi, pa, flags = struct.unpack('<IIIIII', f.read(24))
        assert magic == 0x43504447, 'not a pck'
        f.read(8)  # file_base
        if ver >= 3:
            dir_off, = struct.unpack('<Q', f.read(8)); f.seek(dir_off)
        else:
            f.read(64)
        n, = struct.unpack('<I', f.read(4)); out = []
        for _ in range(n):
            sl, = struct.unpack('<I', f.read(4)); p = f.read(sl).rstrip(b'\0').decode()
            ofs, size = struct.unpack('<QQ', f.read(16)); f.read(16); f.read(4)
            out.append((p.removeprefix('res://'), size))
    return (ver, ma, mi, pa), out

def import_map(proj):
    m = {}
    for root, dirs, files in os.walk(proj):
        dirs[:] = [d for d in dirs if not d.startswith('.')]
        for fn in files:
            if fn.endswith('.import'):
                src = os.path.relpath(os.path.join(root, fn[:-7]), proj)
                for line in open(os.path.join(root, fn), errors='replace'):
                    mm = re.match(r'(?:path|path\.\w+)="res://(\.godot/imported/[^"]+)"', line)
                    if mm: m[mm.group(1)] = src
    return m

def main():
    ver, files = read(sys.argv[1])
    proj = sys.argv[2] if len(sys.argv) > 2 else None
    top = int(sys.argv[3]) if len(sys.argv) > 3 else 15
    imap = import_map(proj) if proj else {}
    tot = sum(s for _, s in files)
    print(f'pck format {ver[0]}, engine {ver[1]}.{ver[2]}.{ver[3]}: {len(files)} files, {tot/1e6:.1f} MB')
    by_dir, by_kind, named = collections.Counter(), collections.Counter(), []
    for p, s in files:
        src = imap.get(p, p)
        kind = p.rsplit('.', 1)[-1]
        parts = src.split('/')
        d = '/'.join(parts[:2]) if len(parts) > 2 else parts[0]
        by_dir[d] += s; by_kind[kind] += s; named.append((s, src, kind))
    print('-- by folder (source folder for imported files) --')
    for k, v in by_dir.most_common(25): print(f'{v/1e6:8.1f} MB  {k}')
    print('-- by stored kind --')
    for k, v in by_kind.most_common(12): print(f'{v/1e6:8.1f} MB  .{k}')
    print('-- largest files --')
    for s, src, kind in sorted(named, reverse=True)[:top]: print(f'{s/1e6:8.1f} MB  {src}  (.{kind})')

if __name__ == '__main__':
    main()
